extends Node2D
## Room-owned wordless narrative. Uses existing discovery transactions only.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const PETAL = preload("res://assets/world/props/white_rose_petal.svg")
const POLICY = preload("res://scripts/ui/input_policy.gd")
const CHIME = preload("res://assets/audio/quiet_rose_chime.wav")
const HOOK = "opening_crypt_rose_hook"
const GATE = "opening_crypt_brass_gate"
const MEMORY = "opening_crypt_white_rose_memory"
const ROSE = preload("res://assets/world/props/white_rose_memory.svg")
const ECHO_DURATION: float = 4.2
const PETAL_SPEED: float = 39.0
const MEMORY_AT: Vector2 = Vector2(381,404)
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
var redraw_age: float = 0.0
var retry_left: float = 0.0
var near_memory: float = 0.0
var echo_origin: Vector2 = Vector2.ZERO
var route_length: float = 1.0
var awake: bool = false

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
	route_length = path_length(ROUTES[stage])
	audio = AudioStreamPlayer2D.new()
	audio.stream = CHIME
	audio.max_distance = 450.0
	audio.max_polyphony = 1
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
	awake = true
	age += delta
	retry_left = maxf(0.0,retry_left-delta)
	echo_left = maxf(0.0,echo_left-delta)
	var next: int = route_stage(inventory.has_collected(HOOK),inventory.has_collected(GATE))
	if next != stage:
		stage = next
		age = 0.0
		route_length = path_length(ROUTES[stage])
		_play_echo(ROUTES[stage][0])
	if not memory_seen:
		var distance: float = actor.global_position.distance_to(to_global(MEMORY_AT))
		near_memory = near_memory+delta if distance<70.0 else 0.0
		if near_memory>=0.45 and retry_left<=0.0:
			if inventory.commit_discovery(MEMORY):
				memory_seen = true
				_play_echo(MEMORY_AT)
			else:
				retry_left=2.0
	if SETTINGS.audio_strength() <= 0.0:
		audio.stop()
	redraw_age += delta
	var hz: float = PERF.ambient_hz()
	if PERF.due(redraw_age,hz):
		redraw_age=PERF.remainder(redraw_age,hz)
		queue_redraw()

func _play_echo(at: Vector2) -> void:
	echo_left = ECHO_DURATION
	echo_origin = at
	audio.position = at
	var strength: float = SETTINGS.audio_strength()
	if strength > 0.0:
		audio.volume_db = -14.0 + linear_to_db(strength)
		audio.play()

static func path_length(points: Array) -> float:
	var length: float = 0.0
	for i in range(1,points.size()):
		var first: Vector2 = points[i-1]
		var second: Vector2 = points[i]
		length += first.distance_to(second)
	return length

static func path_point(points: Array, t: float) -> Vector2:
	if points.is_empty():
		return Vector2.ZERO
	var remaining: float = clampf(t,0.0,1.0)*path_length(points)
	for i in range(1,points.size()):
		var first: Vector2 = points[i-1]
		var second: Vector2 = points[i]
		var length: float = first.distance_to(second)
		if length>0.0001 and remaining<=length:
			return first.lerp(second,remaining/length)
		remaining -= length
	return points.back()

static func echo_envelope(elapsed: float) -> float:
	return smoothstep(0.0,0.9,elapsed)*(1.0-smoothstep(2.5,ECHO_DURATION,elapsed))

func _draw() -> void:
	if stage < 0:
		return
	var route: Array = ROUTES[stage]
	var strength: float = SETTINGS.strength()
	# The physical flower remains visible even when atmosphere is off.
	var bloom: float = 1.0
	if memory_seen and echo_origin==MEMORY_AT and echo_left>0.0:
		bloom += 0.13*echo_envelope(ECHO_DURATION-echo_left)
	var flower_size: Vector2 = Vector2(32,32)*bloom
	draw_texture_rect(ROSE,Rect2(MEMORY_AT-flower_size*Vector2(0.5,0.72),flower_size),false,Color(1,1,1,0.92 if memory_seen else 0.65))
	if not awake:
		return
	# Before the first memory, keep guidance local to the flower.
	var target: Vector2 = route.back()
	if stage==0 and not memory_seen:
		target=MEMORY_AT
	var target_distance: float = actor.global_position.distance_to(to_global(target)) if is_instance_valid(actor) else 9999.0
	if target!=MEMORY_AT and target_distance<330.0:
		var reveal: float = 1.0-smoothstep(170.0,330.0,target_distance)
		draw_texture_rect(PETAL,Rect2(target+Vector2(12,-18),Vector2(9,12)),false,Color(1,1,1,0.65*reveal))
	if strength<=0.0:
		return
	var count: int = 4 if PERF.profile==PERF.Profile.LOW else 7
	var local_actor: Vector2 = to_local(actor.global_position) if is_instance_valid(actor) else MEMORY_AT
	if stage!=0 or memory_seen:
		for i in range(count):
			var progress: float = fposmod(age*PETAL_SPEED/maxf(route_length,1.0)+float(i)/float(count),1.0)
			var point: Vector2 = path_point(route,progress)
			var near: float = 1.0-smoothstep(180.0,350.0,point.distance_to(local_actor))
			var opacity: float = sin(progress*PI)*0.55*near*strength
			if opacity<0.015:
				continue
			draw_set_transform(point+Vector2(sin(progress*19.0+age)*3.0,-5.0),sin(age*0.8+float(i))*0.7,Vector2.ONE)
			draw_texture_rect(PETAL,Rect2(-2.5,-4,5,8),false,Color(1,1,1,opacity))
		draw_set_transform(Vector2.ZERO)
	if echo_left>0.0:
		var elapsed: float = ECHO_DURATION-echo_left
		var fade: float = echo_envelope(elapsed)*strength
		var n: int = 6 if PERF.profile==PERF.Profile.LOW else 10
		for i in range(n):
			var angle: float = float(i)*TAU/float(n)+elapsed*0.15
			var distance: float = 5.0+smoothstep(0.0,ECHO_DURATION,elapsed)*39.0
			var point: Vector2 = echo_origin+Vector2(cos(angle),sin(angle)*0.55)*distance
			draw_set_transform(point,angle+elapsed*0.3,Vector2.ONE)
			draw_texture_rect(PETAL,Rect2(-3,-5,6,10),false,Color(1,1,1,fade*0.6))
		draw_set_transform(Vector2.ZERO)
