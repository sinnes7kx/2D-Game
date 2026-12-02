extends Node2D
## Room-owned, bounded atmospheric details. No extra screen texture copy.
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const VEIL = preload("res://assets/effects/lanternhaven_veil_v290.gdshader")
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
var mote_batch: MultiMeshInstance2D
var last_sources: Array[Vector2]=[]
var last_budget: int=-1
var ambience: Node2D
var veil: ColorRect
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
	var bounds: Rect2=ambience.call("_room_bounds") if is_instance_valid(ambience) else Rect2(0,0,2400,1800)
	mote_batch=WEATHER.make_batch(self,2,48,bounds.grow(180.0))
	_refresh()

func _refresh() -> void:
	old_revision=SETTINGS.revision
	old_perf=PERF.revision
	var strength: float = SETTINGS.strength()
	veil.visible=strength>0.0
	(veil.material as ShaderMaterial).set_shader_parameter("strength",strength)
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
