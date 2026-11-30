extends Node2D
## Bounded local shader quads; uses existing room lamp selection.
const SHADER=preload("res://assets/effects/lantern_air_v309.gdshader")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
const MAX_PATCHES: int=4
var patches: Array[ColorRect]=[]

static func patch_budget() -> int:
	if SETTINGS.strength()<=0.0:
		return 0
	match PERF.profile:
		PERF.Profile.HIGH: return 4
		PERF.Profile.BALANCED: return 2
		_: return 0

func _ready() -> void:
	for i in range(MAX_PATCHES):
		var patch: ColorRect=ColorRect.new()
		patch.name="LocalAir%02d"%i
		patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
		patch.z_as_relative=false
		patch.z_index=-42
		var mat: ShaderMaterial=ShaderMaterial.new()
		mat.shader=SHADER
		patch.material=mat
		patch.hide()
		add_child(patch)
		patches.append(patch)

static func room_budget(key: String,quality: int,requested: int) -> int:
	if key=="hollow_veil_moor" and quality!=PERF.Profile.HIGH:
		return 0
	return requested

func sync_sources(candidates: Array[Dictionary],room_key: String) -> void:
	var budget: int=room_budget(room_key,PERF.profile,patch_budget())
	for i in range(patches.size()):
		var patch: ColorRect=patches[i]
		var active: bool=i<budget and i<candidates.size()
		patch.visible=active
		if not active:
			continue
		var entry: Dictionary=candidates[i]
		var source: Node2D=entry["source"]
		var moon: bool=source is Marker2D and str(source.name).begins_with("MoonPool")
		var hearth: bool=false
		var script: Script=source.get_script() as Script
		if script!=null and script.resource_path.get_file()=="hearth_light_v242.gd":
			hearth=str(source.get("kind"))=="hearth"
		# Garden already has authored overlapping moon pools; keep these new
		# shafts especially delicate in those rooms.
		var size: Vector2=Vector2(210,330) if moon else Vector2.ONE*minf(340.0,float(entry["diameter"])*0.72)
		patch.size=size
		if hearth:
			size=Vector2(220,320)
		var point: Vector2=entry["at"]
		patch.global_position=point-Vector2(size.x*0.54,size.y*0.78 if moon or hearth else size.y*0.5)
		var mat: ShaderMaterial=patch.material as ShaderMaterial
		mat.set_shader_parameter("ink",entry["color"])
		mat.set_shader_parameter("phase_offset",float(entry["phase"]))
		mat.set_shader_parameter("moonbeam",1.0 if moon else 0.0)
		mat.set_shader_parameter("ember_amount",1.0 if hearth else 0.0)
		mat.set_shader_parameter("strength",(0.078 if moon else 0.065)*SETTINGS.strength())
		mat.set_shader_parameter("dust_amount",0.48 if room_key in ["hollow_veil_moor","weeping_brook","lily_pond"] else 1.0)
