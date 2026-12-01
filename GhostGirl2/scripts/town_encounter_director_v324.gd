extends Node2D
## One ambient encounter at a time; no player locks, rewards or persistent flags.
const LIB = preload("res://scripts/town_encounter_library_v324.gd")
@export var residents_path: NodePath
@export_range(0.0, 1.0) var encounter_chance: float = 0.72
@export var encounter_radius: float = 145.0
@export var pair_cooldown: float = 55.0
@export var caption_radius: float = 520.0
@export var captions_enabled: bool = true
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var residents: Node
var visitor: Node2D
var caption: Label
var elapsed: float = 0.0
var scan_left: float = 0.0
var global_cooldown_left: float = 0.0
var cooldowns: Dictionary = {}
var near_pairs: Dictionary = {}
var bonds: Dictionary = {}
# Only two recent starts per pair, including interrupted conversations.
# Room-local and bounded; no persistence or gameplay RNG changes.
var recent_events: Dictionary = {}
const RECENT_LIMIT: int = 2
var celebration_seen: bool = false
var hearth_meeting_rolled: bool = false
var participants: Array[Node2D] = []
var current_event: Dictionary = {}
var line_index: int = 0
var line_left: float = 0.0
var prop_age: float = -1.0
const PROP_SECONDS: float = 0.85

func _ready() -> void:
	residents = get_node_or_null(residents_path)
	rng.randomize()
	caption = Label.new()
	caption.name = "AmbientSpeech"
	caption.z_index = 30
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", Color("e6d5bd"))
	caption.add_theme_color_override("font_outline_color", Color("211b2a"))
	caption.add_theme_constant_override("outline_size", 5)
	caption.hide()
	add_child(caption)

func _physics_process(delta: float) -> void:
	elapsed += delta
	global_cooldown_left = maxf(0.0, global_cooldown_left - delta)
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("town_resident_visitor_v318") as Node2D
	if not current_event.is_empty():
		_tick_encounter(delta)
		return
	scan_left -= delta
	if scan_left > 0.0:
		return
	scan_left = 0.4
	_scan()

func _pair_key(a: Node2D, b: Node2D) -> String:
	var first: String = str(a.name)
	var second: String = str(b.name)
	return first + ":" + second if first < second else second + ":" + first

func _scan() -> void:
	if not is_instance_valid(residents):
		return
	var children: Array[Node] = residents.get_children()
	for i in range(children.size()):
		var a: Node2D = children[i] as Node2D
		if a == null or not a.has_method("can_ambient_encounter"):
			continue
		for j in range(i + 1, children.size()):
			var b: Node2D = children[j] as Node2D
			if b == null or not b.has_method("can_ambient_encounter"):
				continue
			var key: String = _pair_key(a, b)
			var distance: float = a.global_position.distance_to(b.global_position)
			if distance > encounter_radius + 35.0:
				near_pairs.erase(key)
				continue
			var hearth_pair := key == "Edrin:Mirelle"
			var seated := hearth_pair and bool(a.call("is_social_resting")) and bool(b.call("is_social_resting"))
			if hearth_pair and (not bool(a.call("is_at_social_stop")) or not bool(b.call("is_at_social_stop"))):
				hearth_meeting_rolled = false
			if distance > encounter_radius or not current_event.is_empty() or global_cooldown_left > 0.0:
				continue
			if not _eligible(a, b):
				continue
			# Roll when both reach their seats, even if they already passed
			# close enough to roll an ordinary encounter on the way there.
			if seated and not celebration_seen and not hearth_meeting_rolled:
				hearth_meeting_rolled = true
				if rng.randf() < 0.12 and try_begin(a, b, "first_lantern"):
					continue
			if near_pairs.has(key):
				continue
			# One chance per proximity encounter, not a random roll every frame.
			near_pairs[key] = true
			if rng.randf() <= encounter_chance:
				try_begin(a, b)

func _player_close(a: Node2D, b: Node2D) -> bool:
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("town_resident_visitor_v318") as Node2D
	return is_instance_valid(visitor) and (visitor.global_position.distance_to(a.global_position) <= 155.0 or visitor.global_position.distance_to(b.global_position) <= 155.0)

func _line_clear(a: Node2D, b: Node2D) -> bool:
	var ca: CollisionObject2D = a as CollisionObject2D
	var cb: CollisionObject2D = b as CollisionObject2D
	if ca == null or cb == null:
		return false
	var excluded: Array[RID] = [ca.get_rid(), cb.get_rid()]
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(a.global_position, b.global_position, 2, excluded)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _eligible(a: Node2D, b: Node2D) -> bool:
	if not is_instance_valid(a) or not is_instance_valid(b) or a == b or a.get_parent() != residents or b.get_parent() != residents:
		return false
	if not bool(a.call("can_ambient_encounter")) or not bool(b.call("can_ambient_encounter")):
		return false
	if a.global_position.distance_to(b.global_position) > encounter_radius or _player_close(a, b):
		return false
	if float(cooldowns.get(_pair_key(a, b), 0.0)) > elapsed:
		return false
	# Passing residents or two residents actually resting together at the hearth.
	if not (bool(a.get("moving")) or bool(b.get("moving")) or (bool(a.call("is_social_resting")) and bool(b.call("is_social_resting")))):
		return false
	return _line_clear(a, b)

func try_begin(a: Node2D, b: Node2D, requested: String = "") -> bool:
	if not current_event.is_empty() or global_cooldown_left > 0.0 or not _eligible(a, b):
		return false
	var name_a: String = str(a.get("resident_name"))
	var name_b: String = str(b.get("resident_name"))
	var key := _pair_key(a, b)
	var bond := int(bonds.get(key, 1 if key == "Edrin:Mirelle" else (-1 if key == "Edrin:Yselle" else 0)))
	if requested == "first_lantern" and (celebration_seen or not bool(a.call("is_social_resting")) or not bool(b.call("is_social_resting"))):
		return false
	var event: Dictionary = LIB.select(rng, name_a, name_b, requested, bond, recent_events.get(key, []))
	if event.is_empty():
		return false
	var pair: Array = event["pair"]
	if (not pair.is_empty() and str(pair[0]) != name_a) or (pair.is_empty() and rng.randf() < 0.5):
		participants = [b, a]
	else:
		participants = [a, b]
	current_event = event.duplicate(true)
	_remember_event(key, str(event["id"]))
	if event["kind"] == "celebration":
		celebration_seen = true
		var lights := PointLight2D.new()
		lights.name = "FirstLanternLight"
		lights.texture = _celebration_light()
		lights.color = Color("ffc471")
		lights.energy = 0.65
		add_child(lights)
		lights.global_position = (a.global_position + b.global_position) * 0.5
	a.call("begin_ambient_encounter", b)
	b.call("begin_ambient_encounter", a)
	line_index = 0
	near_pairs[_pair_key(a, b)] = true
	_start_line()
	return true

func _remember_event(key: String, id: String) -> void:
	var history: Array = recent_events.get(key, [])
	history.erase(id)
	history.push_front(id)
	if history.size() > RECENT_LIMIT:
		history.resize(RECENT_LIMIT)
	recent_events[key] = history

# Whole-body nods and leans, not authored hand or facial animation frames.
static func gesture_pose(kind: String, speaking: bool, progress: float, toward_x: float) -> Vector2:
	var pulse: float = sin(clampf(progress, 0.0, 1.0) * PI)
	var direction: float = signf(toward_x)
	if not speaking:
		return Vector2(direction * 0.012 * pulse, 0.6 * pulse)
	match kind:
		"argument", "rivalry":
			return Vector2(direction * 0.045 * pulse, -1.2 * pulse)
		"gift", "help":
			return Vector2(direction * 0.032 * pulse, 1.4 * pulse)
		"reconciliation":
			return Vector2(direction * 0.020 * pulse, 1.7 * pulse)
		"celebration":
			return Vector2(direction * 0.018 * pulse, -1.8 * pulse)
		_:
			return Vector2(direction * 0.018 * pulse, 0.8 * pulse)

func _update_gestures() -> void:
	var beat: Array = current_event["lines"][line_index]
	var speaker: int = int(beat[0])
	var progress: float = 1.0 - line_left / maxf(float(beat[2]), 0.01)
	for index in range(2):
		var actor: Node2D = participants[index]
		var partner: Node2D = participants[1 - index]
		if is_instance_valid(actor) and is_instance_valid(partner) and actor.has_method("set_social_pose"):
			actor.call("set_social_pose", gesture_pose(str(current_event["kind"]), index == speaker, progress, partner.global_position.x - actor.global_position.x))

func _start_line() -> void:
	var lines: Array = current_event["lines"]
	var beat: Array = lines[line_index]
	line_left = float(beat[2])
	if int(current_event.get("prop_line", -1)) == line_index:
		prop_age = 0.0
		queue_redraw()
	caption.text = str(beat[1])
	caption.add_theme_color_override("font_color", Color("e9b9a2") if str(current_event["kind"]) == "argument" else Color("e6d5bd"))
	caption.reset_size()
	_update_gestures()
	_update_caption()

func _update_caption() -> void:
	var beat: Array = current_event["lines"][line_index]
	var speaker: Node2D = participants[int(beat[0])]
	if not is_instance_valid(speaker):
		caption.hide()
		return
	caption.global_position = speaker.global_position + Vector2(-caption.size.x * 0.5, -166.0)
	var world: Node = get_tree().current_scene
	var hud: Node = world.get_node_or_null("HUD") if is_instance_valid(world) else null
	var menu_open: bool = is_instance_valid(hud) and hud.has_method("is_menu_open") and bool(hud.call("is_menu_open"))
	caption.visible = captions_enabled and not menu_open and is_instance_valid(visitor) and visitor.global_position.distance_to(speaker.global_position) <= caption_radius

func _tick_encounter(delta: float) -> void:
	if participants.size() != 2 or not is_instance_valid(participants[0]) or not is_instance_valid(participants[1]):
		finish_encounter()
		return
	var a: Node2D = participants[0]
	var b: Node2D = participants[1]
	if _player_close(a, b) or float(a.get("conversation_left")) > 0.0 or float(b.get("conversation_left")) > 0.0 or a.global_position.distance_to(b.global_position) > encounter_radius + 35.0:
		finish_encounter()
		return
	if prop_age >= 0.0:
		prop_age += delta
		if prop_age >= PROP_SECONDS:
			prop_age = -1.0
		queue_redraw()
	line_left -= delta
	if line_left <= 0.0:
		line_index += 1
		var lines: Array = current_event["lines"]
		if line_index >= lines.size():
			finish_encounter(true)
			return
		_start_line()
	else:
		_update_gestures()
		_update_caption()

func finish_encounter(completed: bool = false) -> void:
	if participants.size() == 2 and is_instance_valid(participants[0]) and is_instance_valid(participants[1]):
		var key := _pair_key(participants[0], participants[1])
		cooldowns[key] = elapsed + pair_cooldown
		if completed:
			var kind := str(current_event.get("kind", ""))
			var prior := int(bonds.get(key, 1 if key == "Edrin:Mirelle" else (-1 if key == "Edrin:Yselle" else 0)))
			bonds[key] = LIB.next_bond(prior, kind)
	for resident in participants:
		if is_instance_valid(resident):
			resident.call("end_ambient_encounter")
	participants.clear()
	current_event = {}
	global_cooldown_left = 5.0
	line_left = 0.0
	prop_age = -1.0
	queue_redraw()
	if is_instance_valid(caption):
		caption.hide()
	var lights := get_node_or_null("FirstLanternLight") as PointLight2D
	if lights != null:
		lights.enabled = false
		lights.queue_free()

func _celebration_light() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

func _draw() -> void:
	if prop_age < 0.0 or participants.size() != 2 or current_event.is_empty() or line_index <= 0:
		return
	if not is_instance_valid(participants[0]) or not is_instance_valid(participants[1]):
		return
	var lines: Array = current_event["lines"]
	var from_actor: Node2D = participants[int(lines[line_index - 1][0])]
	var to_actor: Node2D = participants[int(lines[line_index][0])]
	var ratio: float = clampf(prop_age / PROP_SECONDS, 0.0, 1.0)
	var from_point: Vector2 = to_local(from_actor.global_position) + Vector2(0, -57)
	var to_point: Vector2 = to_local(to_actor.global_position) + Vector2(0, -57)
	var at: Vector2 = from_point.lerp(to_point, smoothstep(0.0, 1.0, ratio)) + Vector2(0, -sin(ratio * PI) * 11.0)
	var alpha: float = minf(1.0, minf(ratio * 7.0, (1.0 - ratio) * 7.0))
	if str(current_event.get("prop", "")) == "tea":
		draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 9)), Color(0.75, 0.64, 0.5, alpha))
		draw_arc(at + Vector2(5, -1), 3.0, -PI * 0.5, PI * 0.5, 8, Color(0.78, 0.68, 0.54, alpha), 1.4, true)
	else:
		draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), Color(0.55, 0.4, 0.34, alpha))
		draw_line(at - Vector2(0, 5), at + Vector2(0, 5), Color(0.9, 0.73, 0.47, alpha), 1.5, true)
		draw_line(at - Vector2(6, 0), at + Vector2(6, 0), Color(0.9, 0.73, 0.47, alpha), 1.5, true)

func _exit_tree() -> void:
	# Siblings can leave in either order; never leave a surviving actor locked.
	finish_encounter()
