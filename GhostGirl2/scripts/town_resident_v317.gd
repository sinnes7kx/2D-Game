extends CharacterBody2D
const PAINTED_V319 = preload("res://scripts/town_resident_frames_v319.gd")
const COMPACT_PATH: String = "res://assets/world/residents/lanternhaven_poses.webp"
const COMPACT_CELL: Vector2 = Vector2(48, 54)
const COMPACT_SCALE: float = 128.0 / 48.0
const COMPACT_NAMES: Array[String] = ["Mirelle", "Edrin", "Yselle", "Vesper"]
## Small, editor-authored loops. No pathfinder, new save state, or services.
@export var resident_name: String = ""
@export var occupation: String = ""
@export var remarks: PackedStringArray = PackedStringArray()
@export var idle_seconds: float = 2.0
@export var side_art: Texture2D
@export var back_art: Texture2D
@export var route_offsets: PackedVector2Array = PackedVector2Array()
@export var walking_speed: float = 24.0
@export var dwell_seconds: float = 8.0
@export var initial_dwell: float = 4.0
@export var stop_directions: PackedStringArray = PackedStringArray()
@export var stop_seconds: PackedFloat32Array = PackedFloat32Array()
@export var social_stop: int = -1
@export var social_partner_path: NodePath
@export var one_visit: bool = false
@export var offers_stock: bool = false
@export var discovery_key: String = ""
@export_range(0.75, 1.0) var visual_scale: float = 0.94
var scheduled_present_v340: bool = true
var visit_finished: bool = false
var next_remark: int = 0
var heroic_remark_next: bool = true
var wary_remark_next: bool = true
var home: Vector2
var route_index: int = 0
var dwell_left: float = 0.0
var conversation_left: float = 0.0
var visitor_near: bool = false
var visitor: Node2D
var front_art: Texture2D
var art_clock: float = 0.0
var moving: bool = false
var painted_sprite: AnimatedSprite2D
var compact_sprite: Sprite2D
var work_pose: Vector2 = Vector2.ZERO
var social_pose: Vector2 = Vector2.ZERO
var work_stop_index: int = -1
var facing_key: String = "front"
var last_stop: int = 0
var blocked_attempts: int = 0
var route_step: int = 1
var restore_gaze: bool = false
var social_partner: Node2D
var ambient_partner: Node2D
@onready var art: Sprite2D = $Art

const NEUTRAL = preload("res://scripts/combat/neutral_damage_targets.gd")
@export var neutral_max_health: float = 42.0
var neutral_health: float = 0.0
var neutral_hurtbox: Area2D

func affliction_health() -> float:
	return neutral_health if NEUTRAL.is_target(self) else 0.0

func hit(amount: float, _poise: float = 1.0) -> void:
	var before: float = neutral_health
	neutral_health = NEUTRAL.damage(self,neutral_health,amount)
	if before>0.0 and neutral_health<=0.0:
		scheduled_present_v340 = false
		visit_finished = true
		remove_from_group("interactable")
		remove_from_group("town_resident_v317")
		end_ambient_encounter()
		NEUTRAL.die(self,neutral_hurtbox)


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("town_resident_v317")
	neutral_health = neutral_max_health
	neutral_hurtbox = NEUTRAL.install(self,22.0,30.0)
	home = position
	front_art = art.texture
	_scale_art(art)
	dwell_left = initial_dwell
	route_index = 1 if route_offsets.size() > 1 else 0
	_set_stop_gaze(0)
	social_partner = get_node_or_null(social_partner_path) as Node2D
	_install_painted_art()
	if not is_instance_valid(painted_sprite):
		_install_compact_art()
	if one_visit:
		remove_from_group("interactable")
		hide()

func _install_painted_art() -> void:
	var frames: SpriteFrames = PAINTED_V319.load_frames(resident_name)
	if frames == null:
		# Optional full art pack: try compact raster poses next.
		return
	painted_sprite = AnimatedSprite2D.new()
	painted_sprite.name = "PaintedArtV319"
	painted_sprite.sprite_frames = frames
	painted_sprite.offset = Vector2(0, -58)
	painted_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(painted_sprite)
	_scale_art(painted_sprite)
	art.hide()
	_sync_painted_art()

# A lightweight directional pose experiment, not a full walking atlas.
# Unknown residents and missing/malformed resources retain the original SVG.
static func compact_region(label: String, direction: String) -> Rect2:
	var column: int = COMPACT_NAMES.find(label)
	if column < 0:
		return Rect2()
	var row: int = 0
	match direction:
		"front": row = 0
		"back": row = 1
		"left", "right": row = 2
		_: return Rect2()
	return Rect2(Vector2(column, row) * COMPACT_CELL, COMPACT_CELL)

func _install_compact_art() -> void:
	if not compact_region(resident_name, facing_key).has_area() or not ResourceLoader.exists(COMPACT_PATH, "Texture2D"):
		return
	var atlas: Texture2D = load(COMPACT_PATH) as Texture2D
	if atlas == null or atlas.get_size() != Vector2(192, 162):
		return
	compact_sprite = Sprite2D.new()
	compact_sprite.name = "CompactResidentArt"
	compact_sprite.texture = atlas
	compact_sprite.region_enabled = true
	compact_sprite.region_filter_clip_enabled = true
	compact_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	compact_sprite.offset = art.offset / COMPACT_SCALE
	compact_sprite.centered = art.centered
	compact_sprite.modulate = art.modulate
	add_child(compact_sprite)
	_sync_compact_art()
	art.hide()

func _sync_compact_art() -> void:
	if not is_instance_valid(compact_sprite):
		return
	compact_sprite.region_rect = compact_region(resident_name, facing_key)
	compact_sprite.flip_h = art.flip_h
	# Preserve the original footprint, y-sort origin and gentle existing motion.
	compact_sprite.position = art.position
	compact_sprite.scale = art.scale * COMPACT_SCALE
	compact_sprite.rotation = art.rotation

func _scale_art(sprite: Node2D) -> void:
	sprite.scale = Vector2.ONE * visual_scale
	# The bottom of the 144-pixel frame is 14 px below the origin.
	sprite.position.y = 14.0 * (1.0 - visual_scale)

const ANIMATION_SAFE = preload("res://scripts/animation/animation_fallback.gd")

static func resident_clip(frames: SpriteFrames, desired: String) -> String:
	var clip: String = ANIMATION_SAFE.same_family(frames,desired)
	if not clip.is_empty():
		return clip
	return ANIMATION_SAFE.neutral(frames,ANIMATION_SAFE.face_of(desired))

func _sync_painted_art() -> void:
	if not is_instance_valid(painted_sprite):
		return
	var desired: String = ("walk_" if moving else "idle_") + facing_key
	var clip: String = resident_clip(painted_sprite.sprite_frames,desired)
	ANIMATION_SAFE.warn_once(painted_sprite.sprite_frames,desired,clip)
	if clip.is_empty():
		painted_sprite.stop()
		painted_sprite.hide()
		art.show() # Original SVG is already kept in sync by the facing code.
		return
	painted_sprite.show()
	art.hide()
	painted_sprite.flip_h = ANIMATION_SAFE.face_of(clip) == "left"
	if str(painted_sprite.animation) != clip or not painted_sprite.is_playing():
		painted_sprite.play(clip)
	# Gentle resident-specific cadence; frame art is not stretched.
	painted_sprite.speed_scale = clampf(walking_speed / 24.0, 0.75, 1.25) if moving else clampf(2.0 / maxf(idle_seconds, 0.1), 0.7, 1.3)
	painted_sprite.position.y = 14.0 * (1.0 - visual_scale) + work_pose.y + social_pose.y
	painted_sprite.rotation = work_pose.x + social_pose.x

func _physics_process(delta: float) -> void:
	conversation_left = maxf(0.0, conversation_left - delta)
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("town_resident_visitor_v318") as Node2D
	if is_instance_valid(visitor):
		var toward: Vector2 = visitor.global_position - global_position
		visitor_near = toward.length() <= (155.0 if visitor_near else 125.0)
		if visitor_near:
			restore_gaze = true
			_face_visitor(toward)
	else:
		visitor_near = false
	moving = false
	if one_visit and is_in_group("interactable") and (visitor_near or conversation_left > 0.0):
		dwell_left = maxf(0.0, dwell_left - delta)
		if dwell_left <= 0.0:
			remove_from_group("interactable")
	if not visitor_near and conversation_left <= 0.0 and is_instance_valid(ambient_partner):
		_face_visitor(ambient_partner.global_position - global_position)
	elif (not visitor_near and conversation_left <= 0.0) or (one_visit and not is_in_group("interactable")):
		if restore_gaze:
			restore_gaze = false
			if dwell_left > 0.0:
				_set_stop_gaze(last_stop)
		_advance_route(delta)
		_update_social_gaze()
	_animate(delta)

func _advance_route(delta: float) -> void:
	if route_offsets.size() < 2:
		return
	if dwell_left > 0.0:
		dwell_left = maxf(0.0, dwell_left - delta)
		if one_visit and dwell_left <= 0.0 and is_in_group("interactable"):
			remove_from_group("interactable")
		return
	if one_visit and not visible:
		show()
	var remaining: Vector2 = home + route_offsets[route_index] - position
	if remaining.length() <= 0.8:
		moving = false
		last_stop = route_index
		blocked_attempts = 0
		if one_visit:
			if last_stop == route_offsets.size() - 1:
				_depart()
				return
			if last_stop == 1:
				add_to_group("interactable")
		route_index = posmod(route_index + route_step, route_offsets.size())
		dwell_left = _stop_duration(last_stop)
		_set_stop_gaze(last_stop)
		return
	var step: Vector2 = remaining.limit_length(walking_speed * delta)
	_face(step)
	var before: Vector2 = position
	var collision: KinematicCollision2D = move_and_collide(step)
	moving = position.distance_squared_to(before) > 0.0001
	# Wait on obstruction; after three failed attempts, return toward the last stop.
	# Never teleport, and never skip directly through a blocked route segment.
	if collision != null:
		blocked_attempts += 1
		dwell_left = 0.75
		if blocked_attempts >= 3:
			if one_visit:
				# Retry the same segment after the visitor or obstacle moves.
				blocked_attempts = 0
				return
			blocked_attempts = 0
			route_step = -route_step
			route_index = last_stop
	else:
		blocked_attempts = 0

func _depart() -> void:
	visit_finished = true
	remove_from_group("interactable")
	remove_from_group("town_resident_v317")
	hide()
	set_physics_process(false)

func is_visiting() -> bool:
	return one_visit and not visit_finished and is_in_group("interactable") and at_visit_stop()

func at_visit_stop() -> bool:
	return last_stop == 1 and dwell_left > 0.0 and not moving

func _stop_duration(index: int) -> float:
	if index >= 0 and index < stop_seconds.size():
		return maxf(0.0, stop_seconds[index])
	return dwell_seconds

func _set_stop_gaze(index: int) -> void:
	if index < 0 or index >= stop_directions.size():
		return
	match stop_directions[index]:
		"front":
			_face(Vector2.DOWN)
		"back":
			_face(Vector2.UP)
		"left":
			_face(Vector2.LEFT)
		"right":
			_face(Vector2.RIGHT)

func _face_visitor(direction: Vector2) -> void:
	# Keep the current facing near diagonal boundaries so a stationary visitor
	# cannot trigger flicker from tiny movement or interpolation.
	if direction.length_squared() < 0.01:
		return
	var horizontal: bool = facing_key == "left" or facing_key == "right"
	var x: float = absf(direction.x)
	var y: float = absf(direction.y)
	if horizontal and y < x * 1.18:
		_face(Vector2(signf(direction.x), 0.0))
	elif not horizontal and x < y * 1.18:
		_face(Vector2(0.0, signf(direction.y)))
	else:
		_face(direction)

func _face(direction: Vector2) -> void:
	if direction.length_squared() < 0.01:
		return
	if absf(direction.x) > absf(direction.y):
		art.texture = side_art if side_art != null else front_art
		art.flip_h = direction.x < 0.0
		facing_key = "left" if direction.x < 0.0 else "right"
	else:
		art.texture = back_art if direction.y < 0.0 and back_art != null else front_art
		art.flip_h = false
		facing_key = "back" if direction.y < 0.0 else "front"
	_sync_compact_art()

# Small whole-body activity gestures, shared by all art paths. The actual
# feet collision, route position and saved data never move with the gesture.
func set_work_pose(index: int, pose: Vector2) -> void:
	work_stop_index = index
	work_pose = pose if is_working_at_stop(index) else Vector2.ZERO

func set_social_pose(pose: Vector2) -> void:
	social_pose = pose if is_instance_valid(ambient_partner) and not visitor_near and conversation_left <= 0.0 else Vector2.ZERO

func _animate(delta: float) -> void:
	if not is_instance_valid(ambient_partner) or visitor_near or conversation_left > 0.0:
		social_pose = Vector2.ZERO
	if not is_working_at_stop(work_stop_index):
		work_pose = Vector2.ZERO
	if is_instance_valid(painted_sprite):
		_sync_painted_art()
		return
	art_clock += delta
	var stretch: float = 1.0 + 0.0075 * (1.0 + sin(art_clock * PI / maxf(idle_seconds, 0.1)))
	var sway: float = 0.0
	if moving:
		stretch = 1.0 + 0.019 * absf(sin(art_clock * 8.5))
		sway = sin(art_clock * 8.5) * 0.018
	art.scale.y = lerpf(art.scale.y, visual_scale * stretch, minf(delta * 12.0, 1.0))
	art.rotation = lerpf(art.rotation, sway + work_pose.x + social_pose.x, minf(delta * 12.0, 1.0))
	art.position.y = 14.0 * (1.0 - visual_scale) + work_pose.y + social_pose.y
	_sync_compact_art()

func can_ambient_encounter() -> bool:
	return scheduled_present_v340 and is_visible_in_tree() and is_inside_tree() and not visitor_near and conversation_left <= 0.0 and not is_instance_valid(ambient_partner)

func begin_ambient_encounter(partner: Node2D) -> void:
	ambient_partner = partner
	moving = false
	work_pose = Vector2.ZERO
	_face_visitor(partner.global_position - global_position)
	_sync_painted_art()

func end_ambient_encounter() -> void:
	ambient_partner = null
	social_pose = Vector2.ZERO
	restore_gaze = true

func is_social_resting() -> bool:
	return social_stop >= 0 and is_working_at_stop(social_stop)

func is_at_social_stop() -> bool:
	return social_stop >= 0 and social_stop < route_offsets.size() and last_stop == social_stop and position.distance_to(home + route_offsets[social_stop]) <= 2.0

func _update_social_gaze() -> void:
	if not is_social_resting() or not is_instance_valid(social_partner):
		return
	if bool(social_partner.call("is_social_resting")) and global_position.distance_to(social_partner.global_position) <= 165.0:
		_face_visitor(social_partner.global_position - global_position)
	else:
		_set_stop_gaze(social_stop)

func is_working_at_stop(index: int) -> bool:
	if not scheduled_present_v340 or not is_visible_in_tree():
		return false
	if index < 0 or index >= route_offsets.size():
		return false
	return last_stop == index and dwell_left > 0.0 and not moving and not visitor_near and conversation_left <= 0.0 and not is_instance_valid(ambient_partner) and position.distance_to(home + route_offsets[index]) <= 2.0

func contextual_remark(range_completed: bool, chaos_value: int = 0) -> String:
	# Read-only acknowledgement of the existing save-backed range completion.
	if resident_name == "Yselle" and range_completed:
		conversation_left = 4.0
		return "Yselle · Three perfect arrows. You have earned that bow."
	if chaos_value >= 10:
		var wary: bool = wary_remark_next
		wary_remark_next = not wary_remark_next
		if wary:
			conversation_left = 4.0
			return resident_name + " · Keep your distance. Word of your deeds has travelled."
	if chaos_value <= -10:
		var greet: bool = heroic_remark_next
		heroic_remark_next = not heroic_remark_next
		if greet:
			conversation_left = 4.0
			return resident_name + " · The road feels kinder with you upon it."
	return interact()

# Witnesses use the very same facing as their visible resident pose. Both
# the harmed animal and the responsible player must be in unobstructed view.
func witnesses_chaos(point: Vector2, actor: Node2D) -> bool:
	if not scheduled_present_v340 or not is_visible_in_tree() or not is_instance_valid(actor) or not actor.is_inside_tree():
		return false
	var facing: Vector2 = {"front": Vector2.DOWN, "back": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}.get(facing_key, Vector2.DOWN)
	var rules = preload("res://scripts/world/chaos_rules.gd")
	var eye: Vector2 = global_position + Vector2(0, -20)
	for target: Vector2 in [point, actor.global_position]:
		if not rules.witness_sector(global_position, facing, target):
			return false
		var end: Vector2 = target + Vector2(0, -10)
		if eye.distance_squared_to(end) <= 1.0:
			continue
		var excluded: Array[RID] = [get_rid()]
		if actor is PhysicsBody2D:
			excluded.append((actor as PhysicsBody2D).get_rid())
		var query := PhysicsRayQueryParameters2D.create(eye, end, 2, excluded)
		if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			return false
	return true

func prompt_text() -> String:
	if offers_stock:
		return "E  BROWSE " + resident_name.to_upper() + "'S WARES"
	return "E  TALK TO " + resident_name.to_upper() + "  ·  " + occupation.to_upper()

func interact() -> String:
	conversation_left = 4.0
	if remarks.is_empty():
		return ""
	var line: String = remarks[next_remark]
	next_remark = (next_remark + 1) % remarks.size()
	return resident_name + " · " + line

# Hide only outside player interaction range; never remove a conversation mid-line.
func set_scheduled_presence_v340(present: bool, immediate: bool = false) -> void:
	if neutral_health<=0.0 or one_visit or present == scheduled_present_v340:
		return
	if not immediate and (visitor_near or conversation_left > 0.0 or is_instance_valid(ambient_partner)):
		return
	if not immediate and is_instance_valid(visitor) and visitor.global_position.distance_to(global_position) < 280.0:
		return
	scheduled_present_v340 = present
	visible = present
	set_physics_process(present)
	collision_layer = 2 if present else 0
	collision_mask = 7 if present else 0
	if present:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")
		moving = false
		work_pose = Vector2.ZERO
		end_ambient_encounter()
