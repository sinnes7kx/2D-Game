extends Node2D
## Room-owned wordless narrative. Uses existing discovery transactions only.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const POLICY = preload("res://scripts/ui/input_policy.gd")
const CHIME = preload("res://assets/audio/quiet_rose_chime.wav")
const HOOK = "opening_crypt_rose_hook"
const GATE = "opening_crypt_brass_gate"
const MEMORY = "opening_crypt_white_rose_memory"
const ROSE = preload("res://assets/world/props/white_rose_memory.svg")
const ROUTES = [
	[Vector2(381,404),Vector2(402,535),Vector2(420,608),Vector2(598,608),Vector2(753,590),Vector2(785,430),Vector2(789,302)],
	[Vector2(789,302),Vector2(803,390),Vector2(836,456),Vector2(862,514)],
	[Vector2(862,514),Vector2(927,590),Vector2(937,724),Vector2(1030,724),Vector2(1164,724),Vector2(1284,688)]
]
var actor: CharacterBody2D
var inventory: Node
var stage: int = -1
var age: float = 0.0
var echo_left: float = 0.0
var memory_seen: bool = false
var audio: AudioStreamPlayer2D

static func route_stage(hook: bool, gate: bool) -> int:
	return 2 if gate else (1 if hook else 0)

func _ready() -> void:
	z_index = 2
	set_process(false)

func bind(player: CharacterBody2D, store: Node) -> void:
	actor = player
	inventory = store
	memory_seen = store.has_collected(MEMORY)
	stage = route_stage(store.has_collected(HOOK),store.has_collected(GATE))
	audio = AudioStreamPlayer2D.new()
	audio.stream = CHIME
	audio.max_distance = 450.0
	add_child(audio)
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(inventory):
		return
	if actor.waking_in_coffin or actor.world.crossing_room or POLICY.world_paused(actor.world.ui):
		audio.stream_paused = true
		return
	audio.stream_paused = false
	age += delta
	echo_left = maxf(0.0,echo_left-delta)
	var next: int = route_stage(inventory.has_collected(HOOK),inventory.has_collected(GATE))
	if next != stage:
		stage = next
		age = 0.0
		_play_echo(ROUTES[stage][0])
	if not memory_seen and actor.global_position.distance_to(to_global(Vector2(381,404))) < 70.0:
		if inventory.commit_discovery(MEMORY):
			memory_seen = true
			_play_echo(Vector2(381,404))
	if SETTINGS.audio_strength() <= 0.0:
		audio.stop()
	queue_redraw()

func _play_echo(at: Vector2) -> void:
	echo_left = 3.4
	audio.position = at
	var strength: float = SETTINGS.audio_strength()
	if strength > 0.0:
		audio.volume_db = -14.0 + linear_to_db(strength)
		audio.play()

static func path_point(points: Array, t: float) -> Vector2:
	var scaled: float = clampf(t,0.0,0.99999)*float(points.size()-1)
	var index: int = floori(scaled)
	var first: Vector2 = points[index]
	var second: Vector2 = points[index+1]
	return first.lerp(second,scaled-float(index))

func _draw() -> void:
	if stage < 0:
		return
	var route: Array = ROUTES[stage]
	# Quiet physical rose remains readable even with decorative effects disabled.
	draw_texture_rect(ROSE,Rect2(Vector2(381,404)-Vector2(16,23),Vector2(32,32)),false,Color(1,1,1,0.92 if memory_seen else 0.65))
	var target: Vector2 = route.back()
	draw_texture_rect(ROSE,Rect2(target-Vector2(12,18),Vector2(24,24)),false,Color(1,1,1,0.78))
	for i in range(7):
		var progress: float = fposmod(age*0.17+float(i)/7.0,1.0)
		var point: Vector2 = path_point(route,progress)
		var opacity: float = sin(progress*PI)*0.68
		draw_set_transform(point+Vector2(sin(progress*19.0+age)*5.0,-5.0),progress*TAU,Vector2.ONE)
		draw_texture_rect(ROSE,Rect2(-3,-3,6,6),false,Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO)
	if echo_left > 0.0:
		var fade: float = smoothstep(0.0,0.55,3.4-echo_left)*smoothstep(0.0,0.8,echo_left)
		var origin: Vector2 = audio.position
		for i in range(12):
			var angle: float = float(i)*TAU/12.0+age*0.18
			var distance: float = 8.0+(3.4-echo_left)*12.0
			var point: Vector2 = origin+Vector2(cos(angle),sin(angle)*0.55)*distance
			draw_texture_rect(ROSE,Rect2(point-Vector2(5,5),Vector2(10,10)),false,Color(1,1,1,fade*0.66))
