extends Node2D
## Room-owned opening beat. Movement is restored even if the room exits early.
const LID := preload("res://assets/world/bell_crypt_coffin_lid.webp")
const STONE := preload("res://scripts/world/catacomb_barrier_v353.gd")
const SETTINGS := preload("res://scripts/atmosphere_settings_v278.gd")
const POLICY := preload("res://scripts/ui/input_policy.gd")
const WAKE_FLAG := "opening_crypt_awakened"
const DURATION := 2.45
const LID_TRAVEL := Vector2(-32, -22)
const SHAPE := [Vector2(-16,0), Vector2(16,0), Vector2(36,26), Vector2(36,134), Vector2(16,162), Vector2(-16,162), Vector2(-36,134), Vector2(-36,26)]

var elapsed := 0.0
var actor: CharacterBody2D
var exit_point: Vector2
var lid: Sprite2D
var voice: AudioStreamPlayer2D

func _ready() -> void:
	z_index = -1
	lid = Sprite2D.new()
	lid.texture = LID
	lid.scale = Vector2(2, 2)
	lid.position = Vector2(0, 81)
	lid.z_index = 7
	add_child(lid)
	set_physics_process(false)

func bind(player: CharacterBody2D, inventory: Node) -> void:
	if inventory.has_collected(WAKE_FLAG) or inventory.has_collected("opening_crypt_rose_hook"):
		apply_lid(1.0)
		return
	actor = player
	exit_point = actor.global_position
	actor.global_position = global_position + Vector2(0, 81)
	actor.waking_in_coffin = true
	actor.hide()
	actor.body_art.rotation = -0.22
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	if POLICY.world_paused(actor.world.ui):
		if is_instance_valid(voice):
			voice.stream_paused = true
		return
	if is_instance_valid(voice):
		voice.stream_paused = false
	var previous := elapsed
	elapsed = minf(elapsed + delta, DURATION)
	if previous < 0.30 and elapsed >= 0.30:
		_play_stone()
	apply_lid(smoothstep(0.30, 1.43, elapsed))
	if elapsed >= 0.82:
		actor.show()
	var rise := smoothstep(1.16, DURATION, elapsed)
	actor.global_position = (global_position + Vector2(0, 81)).lerp(exit_point, rise)
	actor.body_art.rotation = lerpf(-0.22, 0.0, rise)
	if elapsed >= DURATION:
		actor.world.inventory.commit_discovery(WAKE_FLAG)
		_release_actor()
		set_physics_process(false)

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array(SHAPE), Color("4a4543"))
	var inner := PackedVector2Array()
	for point in SHAPE:
		inner.append((point - Vector2(0, 81)) * 0.86 + Vector2(0, 81))
	draw_colored_polygon(inner, Color("17151c"))

func apply_lid(progress: float) -> void:
	lid.position = Vector2(0, 81) + LID_TRAVEL * progress
	lid.rotation = -0.15 * progress
	if progress >= 1.0:
		lid.z_index = 0

func _play_stone() -> void:
	var volume := SETTINGS.audio_strength()
	if volume <= 0.0:
		return
	voice = AudioStreamPlayer2D.new()
	voice.stream = STONE._stone_rumble()
	voice.volume_db = -12.0 + linear_to_db(volume)
	voice.max_distance = 520.0
	add_child(voice)
	voice.play()

func _release_actor() -> void:
	if not is_instance_valid(actor):
		return
	actor.body_art.rotation = 0.0
	actor.waking_in_coffin = false
	actor.show()
	actor = null

func _exit_tree() -> void:
	_release_actor()
