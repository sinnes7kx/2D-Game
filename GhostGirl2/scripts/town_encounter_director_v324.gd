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
var participants: Array[Node2D] = []
var current_event: Dictionary = {}
var line_index: int = 0
var line_left: float = 0.0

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
			if distance > encounter_radius or near_pairs.has(key) or not current_event.is_empty() or global_cooldown_left > 0.0:
				continue
			if not _eligible(a, b):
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
	var event: Dictionary = LIB.select(rng, name_a, name_b, requested)
	if event.is_empty():
		return false
	var pair: Array = event["pair"]
	if (not pair.is_empty() and str(pair[0]) != name_a) or (pair.is_empty() and rng.randf() < 0.5):
		participants = [b, a]
	else:
		participants = [a, b]
	current_event = event.duplicate(true)
	a.call("begin_ambient_encounter", b)
	b.call("begin_ambient_encounter", a)
	line_index = 0
	near_pairs[_pair_key(a, b)] = true
	_start_line()
	return true

func _start_line() -> void:
	var lines: Array = current_event["lines"]
	var beat: Array = lines[line_index]
	line_left = float(beat[2])
	caption.text = str(beat[1])
	caption.add_theme_color_override("font_color", Color("e9b9a2") if str(current_event["kind"]) == "argument" else Color("e6d5bd"))
	caption.reset_size()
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
	line_left -= delta
	if line_left <= 0.0:
		line_index += 1
		var lines: Array = current_event["lines"]
		if line_index >= lines.size():
			finish_encounter()
			return
		_start_line()
	else:
		_update_caption()

func finish_encounter() -> void:
	if participants.size() == 2 and is_instance_valid(participants[0]) and is_instance_valid(participants[1]):
		cooldowns[_pair_key(participants[0], participants[1])] = elapsed + pair_cooldown
	for resident in participants:
		if is_instance_valid(resident):
			resident.call("end_ambient_encounter")
	participants.clear()
	current_event = {}
	global_cooldown_left = 5.0
	line_left = 0.0
	if is_instance_valid(caption):
		caption.hide()

func _exit_tree() -> void:
	# Siblings can leave in either order; never leave a surviving actor locked.
	finish_encounter()
