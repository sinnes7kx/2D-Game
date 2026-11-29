@tool
extends Node2D
## Static seeds, render-time drifting motes; no repeated draw commands.
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
var batch: MultiMeshInstance2D
var last_revision: int=-1
var last_perf: int=-1

func _ready() -> void:
	batch=WEATHER.make_batch(self,2,32,Rect2(50,150,1350,800))
	var rng: RandomNumberGenerator=RandomNumberGenerator.new()
	rng.seed=113
	for i in range(32):
		var at: Vector2=Vector2(rng.randf_range(110.0,1330.0),rng.randf_range(285.0,890.0))
		WEATHER.seed_instance(batch,i,at,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	_refresh()

func _refresh() -> void:
	last_revision=SETTINGS.revision
	last_perf=PERF.revision
	var amount: float=1.0 if Engine.is_editor_hint() else SETTINGS.strength()
	var count: int=32 if PERF.profile==PERF.Profile.HIGH else (12 if PERF.profile==PERF.Profile.LOW else 22)
	WEATHER.show_count(batch,count if amount>0.0 else 0)
	var mat: ShaderMaterial=batch.material as ShaderMaterial
	mat.set_shader_parameter("strength",amount*0.62)
	mat.set_shader_parameter("ink",Color("ebc8ff"))

func _process(_delta: float) -> void:
	if last_revision!=SETTINGS.revision or last_perf!=PERF.revision:
		_refresh()
