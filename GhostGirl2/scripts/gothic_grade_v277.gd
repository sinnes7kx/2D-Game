extends CanvasLayer
## Screen-space grading after the world, before HUD layer 20. A single
## texture sample, no blur/glow render targets, works with GL compatibility.
const GRADE = preload("res://assets/effects/gothic_grade_v277.gdshader")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
const ATMOSPHERE=preload("res://scripts/atmosphere_settings_v278.gd")
const CONFIG: String = "user://ghost_girl_grade_v277.cfg"
const NAMES: Array[String] = ["OFF","SOFT","GOTHIC","DEEP GOTHIC"]
const STRENGTH: Array[float] = [0.0,0.42,0.70,0.94]
const VIGNETTE: Array[float] = [0.0,0.07,0.13,0.22]
var preset: int = 2
var screen_rect: ColorRect
var copy: BackBufferCopy
var grade_material: ShaderMaterial
var perf_revision: int=-1
var room_tint: Vector3=Vector3.ONE
var target_tint: Vector3=Vector3.ONE
var room_overlay: Vector3 = Vector3.ZERO
var target_overlay: Vector3 = Vector3.ZERO
var ripple_world: Vector2=Vector2.ZERO
var ripple_age: float=1.0
var room_initialized: bool=false
var room_key: String=""
const RIPPLE_LIFE: float=0.46

func _ready() -> void:
	layer=10
	var config: ConfigFile = ConfigFile.new()
	if config.load(CONFIG)==OK:
		preset=clampi(int(config.get_value("graphics","gothic_grade",2)),0,3)
	copy=BackBufferCopy.new()
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)
	screen_rect=ColorRect.new()
	screen_rect.name="WorldColorGrade"
	screen_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade_material=ShaderMaterial.new()
	grade_material.shader=GRADE
	screen_rect.material=grade_material
	add_child(screen_rect)
	screen_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply()

static func bloom_for(grade_preset: int,quality: int) -> float:
	return float([0.0,0.035,0.065,0.085][clampi(grade_preset,0,3)]) if quality==PERF.Profile.HIGH else 0.0

static func tint_for_room(key: String) -> Vector3:
	match key:
		"lanternhaven","candle_reliquary","ashglass_vault","ashen_causeway": return Vector3(1.055,1.008,0.955)
		"drowned_rose_reliquary","weeping_brook","hollow_veil_moor","lily_pond": return Vector3(0.955,1.006,1.065)
		"observatory","moonwake_crypt","crypt_gallery": return Vector3(0.98,0.975,1.06)
		"garden","garden_bridge","glasshouse": return Vector3(0.99,1.025,1.01)
		_: return Vector3.ONE

# Mist opacity, fire warmth, and shadow temperature.
static func overlay_for_room(key: String) -> Vector3:
	if key == "lanternhaven" or key.begins_with("lanternhaven_"):
		return Vector3(0.0, 0.13, 0.48)
	match key:
		"catacomb_ashen_cistern", "catacomb_ashen_lamplighters", "haven_cistern", "vow_cistern", "ebon_aqueduct":
			return Vector3(0.10, 0.12, -0.80)
		"catacomb_ashen_ossuary", "ironroot_catacombs", "moonwake_crypt", "crypt_gallery", "sepulchre_ossuary":
			return Vector3(0.075, 0.085, -0.54)
		"catacomb_ashen_sanctum", "sanctum", "chapel", "candle_reliquary", "silent_sacristy", "haven_buried_chapel":
			return Vector3(0.026, 0.14, 0.25)
		"weeping_brook", "hollow_veil_moor", "drowned_rose_reliquary", "willowfen_marsh", "alderfall_brook", "lily_pond", "kingdom_glasswater":
			return Vector3(0.088, 0.055, -0.84)
		"observatory", "moonlace_terrace", "sable_archive", "kingdom_thorn_archive":
			return Vector3(0.031, 0.050, -0.93)
		"garden", "garden_arbor", "garden_bridge", "glasshouse", "moonthorn_woods", "westwood_road", "kingdom_astral_garden", "briar_hollow", "veiled_rose_gardens", "silverglass_conservatory", "starless_orchard":
			return Vector3(0.042, 0.067, -0.24)
		"ashen_causeway", "ashglass_vault", "haven_ancient_forge", "kingdom_sootgate":
			return Vector3(0.039, 0.15, 0.56)
	if key.begins_with("catacomb_ashen_"):
		return Vector3(0.047, 0.090, -0.56)
	return Vector3(0.024, 0.070, -0.18)

static func overlay_for_settings(profile: Vector3, quality: int, atmosphere_strength: float) -> Vector3:
	var mist: float = profile.x if quality != PERF.Profile.LOW else 0.0
	return Vector3(mist, profile.y, profile.z) * atmosphere_strength

static func grade_allowed(key: String,quality: int,grade_preset: int) -> bool:
	return grade_preset>0 and not (key=="hollow_veil_moor" and quality==PERF.Profile.LOW)

func set_room(key: String) -> void:
	room_key=key
	target_tint=tint_for_room(key)
	target_overlay = overlay_for_room(key)
	if not room_initialized:
		room_tint=target_tint
		room_overlay = target_overlay
		room_initialized=true
	ripple_age=RIPPLE_LIFE
	if grade_material!=null:
		grade_material.set_shader_parameter("ripple_strength",0.0)
		_apply()

static func ripple_allowed(grade_preset: int,quality: int,atmosphere: float) -> bool:
	return grade_preset>0 and quality==PERF.Profile.HIGH and atmosphere>0.0

func magic_ripple(where: Vector2) -> void:
	if not ripple_allowed(preset,PERF.profile,ATMOSPHERE.strength()):
		return
	if ripple_age<0.18:
		return # bounded: only one soft distortion at a time
	ripple_world=where
	ripple_age=0.0

func _process(delta: float) -> void:
	if perf_revision!=PERF.revision:
		_apply()
	var blend: float = 1.0 - exp(-delta * 2.7)
	room_tint = room_tint.lerp(target_tint, blend)
	room_overlay = room_overlay.lerp(target_overlay, blend)
	if not screen_rect.visible:
		return
	_update_room_uniforms()
	ripple_age=minf(RIPPLE_LIFE,ripple_age+delta)
	if not ripple_allowed(preset,PERF.profile,ATMOSPHERE.strength()) or ripple_age>=RIPPLE_LIFE:
		grade_material.set_shader_parameter("ripple_strength",0.0)
		return
	var vp: Viewport=get_viewport()
	var viewport_size: Vector2=vp.get_visible_rect().size
	if viewport_size.x<=0.0 or viewport_size.y<=0.0:
		return
	var screen: Vector2=vp.get_canvas_transform()*ripple_world
	var u: float=ripple_age/RIPPLE_LIFE
	grade_material.set_shader_parameter("ripple_center",screen/viewport_size)
	grade_material.set_shader_parameter("ripple_phase",u)
	grade_material.set_shader_parameter("ripple_radius",120.0)
	grade_material.set_shader_parameter("ripple_strength",2.4*sin(u*PI)*ATMOSPHERE.strength())

func _update_room_uniforms() -> void:
	var atmosphere_strength: float = ATMOSPHERE.strength()
	grade_material.set_shader_parameter("room_tint", Vector3.ONE.lerp(room_tint, atmosphere_strength))
	grade_material.set_shader_parameter("room_overlay", overlay_for_settings(room_overlay, PERF.profile, atmosphere_strength))

func _apply() -> void:
	perf_revision=PERF.revision
	screen_rect.visible=grade_allowed(room_key,PERF.profile,preset)
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT if screen_rect.visible else BackBufferCopy.COPY_MODE_DISABLED
	grade_material.set_shader_parameter("strength",STRENGTH[preset])
	grade_material.set_shader_parameter("vignette",VIGNETTE[preset])
	grade_material.set_shader_parameter("atmosphere",0.012+float(preset)*0.009)
	grade_material.set_shader_parameter("bloom_amount",bloom_for(preset,PERF.profile))
	grade_material.set_shader_parameter("lens_amount",float(preset)*0.022)
	_update_room_uniforms()

func cycle() -> String:
	preset=(preset+1)%NAMES.size()
	_apply()
	var config: ConfigFile = ConfigFile.new()
	config.set_value("graphics","gothic_grade",preset)
	config.save(CONFIG)
	return NAMES[preset]
