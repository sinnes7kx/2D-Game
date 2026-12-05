extends Node2D
## Standalone walking study. The street is a perspective plate and the
## walkable boundary is traced in normalized plate coordinates.
const MOTION := preload("res://scripts/combat/grounded_motion.gd")
const SHADOW := preload("res://assets/animated/candle_glow.png")
const BASE_ZOOM := 1.48
const CAMERA_RESPONSE := 6.0
const ACTOR_TINT := Color("cec4c4")

@export var walkable := PackedVector2Array()
@export var warm_lights := PackedVector2Array()
@export var start := Vector2(0.52, 0.88)
@export var far_edge := 0.36
@export var near_edge := 0.93

@onready var plate: Sprite2D = $Street
@onready var actor: CharacterBody2D = $GhostGirl
@onready var art: AnimatedSprite2D = $GhostGirl/Art
@onready var shadow: Sprite2D = $GhostGirl/ContactShadow
@onready var camera: Camera2D = $FollowCamera

var extent: Vector2
var facing := "back"

func _ready() -> void:
	extent = plate.texture.get_size()
	var outline := PackedVector2Array()
	for point: Vector2 in walkable:
		outline.append(point * extent)
	$Boundary/Walkable.polygon = outline
	actor.position = start * extent
	art.sprite_frames = _walking_frames()
	shadow.texture = SHADOW
	shadow.modulate = Color(0.025, 0.018, 0.028, 0.66)
	_update_actor(Vector2.ZERO, _depth())
	_update_camera(0.0, true)
	get_viewport().size_changed.connect(_refresh_camera)

func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	direction.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	direction = direction.limit_length(1.0)
	var depth := _depth()
	var stride := direction * Vector2(1.0, 0.72)
	actor.velocity = MOTION.walking_velocity(actor.velocity, stride, lerpf(74.0, 152.0, depth) * stride.length(), delta)
	actor.move_and_slide()
	_update_actor(direction, _depth())
	_update_camera(delta)

func _depth() -> float:
	return clampf(inverse_lerp(far_edge, near_edge, actor.position.y / extent.y), 0.0, 1.0)

func _update_actor(direction: Vector2, depth: float) -> void:
	if not direction.is_zero_approx():
		if absf(direction.x) > absf(direction.y):
			facing = "left" if direction.x < 0.0 else "right"
		else:
			facing = "back" if direction.y < 0.0 else "front"
	var moving := not direction.is_zero_approx() and actor.get_real_velocity().length_squared() > 25.0
	var animation := StringName(("walk_" if moving else "idle_") + facing)
	if art.animation != animation:
		art.play(animation)
	var scale_factor := lerpf(0.36, 0.64, depth)
	art.scale = Vector2.ONE * scale_factor
	shadow.scale = Vector2(0.36, 0.105) * scale_factor
	var warmth := 0.0
	for point: Vector2 in warm_lights:
		var distance := actor.position.distance_to(point * extent)
		warmth = maxf(warmth, 1.0 - smoothstep(25.0, 125.0, distance))
	art.modulate = ACTOR_TINT.lerp(Color("ebceb1"), warmth * 0.80)

func _update_camera(delta: float, snap: bool = false) -> void:
	var viewport_size := get_viewport_rect().size
	var zoom := maxf(BASE_ZOOM, maxf(viewport_size.x / extent.x, viewport_size.y / extent.y))
	camera.zoom = Vector2.ONE * zoom
	var half_view := viewport_size / (2.0 * zoom)
	var lift := half_view.y * 0.40
	var target := (actor.position - Vector2(0.0, lift)).clamp(half_view, extent - half_view)
	camera.position = target if snap else camera.position.lerp(target, 1.0 - exp(-CAMERA_RESPONSE * delta))
	camera.position = camera.position.clamp(half_view, extent - half_view)

func _refresh_camera() -> void:
	_update_camera(0.0, true)

func _walking_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	for direction: String in ["front", "back", "left", "right"]:
		for action: String in ["idle", "walk"]:
			var animation := StringName(action + "_" + direction)
			frames.add_animation(animation)
			frames.set_animation_speed(animation, 7.0 if action == "walk" else 4.0)
			var prefix := ("idle_" if action == "idle" else "") + direction
			for index: int in range(8):
				var frame := load("res://assets/ghost/%s_%02d.png" % [prefix, index]) as Texture2D
				frames.add_frame(animation, frame)
	return frames
