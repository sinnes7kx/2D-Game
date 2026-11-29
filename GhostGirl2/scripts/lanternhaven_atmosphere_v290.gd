extends Node2D
## Room-owned, bounded atmospheric details. No extra screen texture copy.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const VEIL = preload("res://assets/effects/lanternhaven_veil_v290.gdshader")
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
var mote_batch: MultiMeshInstance2D
var last_sources: Array[Vector2]=[]
var last_budget: int=-1
const RATE: int = 16000
const SECONDS: int = 12
static var cached_wind: AudioStreamWAV
var ambience: Node2D
var veil: ColorRect
var sound: AudioStreamPlayer
var clock: float = 0.0
var pending: float = 0.0
var old_revision: int = -1
var old_perf: int = -1

static func mote_budget() -> int:
	if SETTINGS.strength()<=0.0:
		return 0
	match PERF.profile:
		PERF.Profile.HIGH: return 48
		PERF.Profile.LOW: return 12
		_: return 30

static func wind_stream() -> AudioStreamWAV:
	if cached_wind!=null:
		return cached_wind
	var count: int = RATE*SECONDS
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count*2)
	# Integer harmonics over one loop keep the wind bed seamless.
	# Bell envelopes fade to zero well before the loop boundary.
	for i in range(count):
		var t: float = float(i)/float(RATE)
		var phase: float = TAU*t/float(SECONDS)
		var gust: float = 0.58+0.22*sin(phase*2.0)+0.12*sin(phase*5.0)
		var sample: float = (sin(phase*239.0+sin(phase*7.0))*0.028+sin(phase*383.0)*0.022+sin(phase*617.0+sin(phase*11.0))*0.013+sin(phase*1103.0)*0.007)*gust
		for strike in [3.0,6.8]:
			var elapsed: float = t-float(strike)
			if elapsed>=0.0 and elapsed<3.0:
				var envelope: float = minf(elapsed*45.0,1.0)*exp(-elapsed*2.5)*(1.0-smoothstep(2.4,3.0,elapsed))
				sample+=envelope*(sin(TAU*196.0*elapsed)*0.030+sin(TAU*311.0*elapsed)*0.012+sin(TAU*489.0*elapsed)*0.005)
		bytes.encode_s16(i*2,roundi(clampf(sample,-1.0,1.0)*32767.0))
	cached_wind=AudioStreamWAV.new()
	cached_wind.format=AudioStreamWAV.FORMAT_16_BITS
	cached_wind.mix_rate=RATE
	cached_wind.data=bytes
	cached_wind.loop_mode=AudioStreamWAV.LOOP_FORWARD
	cached_wind.loop_begin=0
	cached_wind.loop_end=count
	return cached_wind

func _ready() -> void:
	z_as_relative=false
	z_index=34
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	veil=ColorRect.new()
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader=VEIL
	veil.material=mat
	layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sound=AudioStreamPlayer.new()
	sound.bus="Master"
	sound.volume_db=-30.0
	add_child(sound)
	var bounds: Rect2=ambience.call("_room_bounds") if is_instance_valid(ambience) else Rect2(0,0,2400,1800)
	mote_batch=WEATHER.make_batch(self,2,48,bounds.grow(180.0))
	_refresh()

func _refresh() -> void:
	old_revision=SETTINGS.revision
	old_perf=PERF.revision
	var strength: float = SETTINGS.strength()
	veil.visible=strength>0.0
	(veil.material as ShaderMaterial).set_shader_parameter("strength",strength)
	if strength>0.0:
		if sound.stream==null:
			sound.stream=wind_stream()
		if not sound.playing:
			sound.play()
		sound.volume_db=-23.0+linear_to_db(strength)
	elif sound.playing:
		sound.stop()
	_sync_motes()

func _process(delta: float) -> void:
	clock+=delta
	pending+=delta
	if old_revision!=SETTINGS.revision or old_perf!=PERF.revision:
		_refresh()
	if pending>=0.2:
		pending=0.0
		_sync_motes()

func _sync_motes() -> void:
	if not is_instance_valid(ambience) or not is_instance_valid(mote_batch):
		return
	var sources: Array[Vector2]=[]
	for lamp in ambience.get("lights"):
		if is_instance_valid(lamp) and lamp.enabled:
			sources.append(to_local(lamp.global_position))
	var budget: int=mote_budget() if not sources.is_empty() else 0
	if budget!=last_budget or sources!=last_sources:
		last_budget=budget
		last_sources=sources.duplicate()
		for i in range(budget):
			var at: Vector2=sources[i%sources.size()]+Vector2(cos(float(i)*2.399963)*(22.0+float(i%9)*9.0),35.0)
			WEATHER.seed_instance(mote_batch,i,at,Color(fposmod(float(i)*0.618,1.0),float(i%5)/4.0,float(i%7)/6.0,float(i%3)/2.0))
		WEATHER.show_count(mote_batch,budget)
	var mat: ShaderMaterial=mote_batch.material as ShaderMaterial
	mat.set_shader_parameter("strength",SETTINGS.strength()*0.55)
	mat.set_shader_parameter("ink",Color("ebd1b3"))
