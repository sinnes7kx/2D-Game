extends CharacterBody2D
const PAINTED_V319 = preload("res://scripts/town_resident_frames_v319.gd")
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
var next_remark: int = 0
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
var facing_key: String = "front"
@onready var art: Sprite2D = $Art

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("town_resident_v317")
	home = position
	front_art = art.texture
	dwell_left = initial_dwell
	route_index = 1 if route_offsets.size() > 1 else 0
	_install_painted_art()

func _install_painted_art() -> void:
	var frames: SpriteFrames = PAINTED_V319.load_frames(resident_name)
	if frames == null:
		# Optional art pack: keep v318 visible if it has not been installed.
		return
	painted_sprite = AnimatedSprite2D.new()
	painted_sprite.name = "PaintedArtV319"
	painted_sprite.sprite_frames = frames
	painted_sprite.offset = Vector2(0, -58)
	painted_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(painted_sprite)
	art.hide()
	_sync_painted_art()

func _sync_painted_art() -> void:
	if not is_instance_valid(painted_sprite):
		return
	var desired: StringName = StringName(("walk_" if moving else "idle_") + facing_key)
	painted_sprite.flip_h = facing_key == "left"
	if painted_sprite.animation != desired or not painted_sprite.is_playing():
		painted_sprite.play(desired)

func _physics_process(delta: float) -> void:
	conversation_left = maxf(0.0, conversation_left - delta)
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("town_resident_visitor_v318") as Node2D
	if is_instance_valid(visitor):
		var toward: Vector2 = visitor.global_position - global_position
		visitor_near = toward.length() <= (155.0 if visitor_near else 125.0)
		if visitor_near:
			_face(toward)
	else:
		visitor_near = false
	moving = false
	if not visitor_near and conversation_left <= 0.0:
		_advance_route(delta)
	_animate(delta)

func _advance_route(delta: float) -> void:
	if route_offsets.size() < 2:
		return
	if dwell_left > 0.0:
		dwell_left = maxf(0.0, dwell_left - delta)
		return
	var remaining: Vector2 = home + route_offsets[route_index] - position
	if remaining.length() <= 0.8:
		route_index = (route_index + 1) % route_offsets.size()
		dwell_left = dwell_seconds
		return
	var step: Vector2 = remaining.limit_length(walking_speed * delta)
	_face(step)
	var before: Vector2 = position
	var collision: KinematicCollision2D = move_and_collide(step)
	moving = position.distance_squared_to(before) > 0.0001
	# Wait and retry when blocked. Never teleport through a wall or actor.
	if collision != null:
		dwell_left = 0.75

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

func _animate(delta: float) -> void:
	if is_instance_valid(painted_sprite):
		_sync_painted_art()
		return
	art_clock += delta
	var stretch: float = 1.0 + 0.0075 * (1.0 + sin(art_clock * PI / maxf(idle_seconds, 0.1)))
	var sway: float = 0.0
	if moving:
		stretch = 1.0 + 0.019 * absf(sin(art_clock * 8.5))
		sway = sin(art_clock * 8.5) * 0.018
	art.scale.y = lerpf(art.scale.y, stretch, minf(delta * 12.0, 1.0))
	art.rotation = lerpf(art.rotation, sway, minf(delta * 12.0, 1.0))

func prompt_text() -> String:
	return "E  TALK TO " + resident_name.to_upper() + "  ·  " + occupation.to_upper()

func interact() -> String:
	conversation_left = 4.0
	if remarks.is_empty():
		return ""
	var line: String = remarks[next_remark]
	next_remark = (next_remark + 1) % remarks.size()
	return resident_name + " · " + line
