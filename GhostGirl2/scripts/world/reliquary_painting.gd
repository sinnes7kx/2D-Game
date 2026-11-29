@tool
extends Sprite2D
## Optional until the original raster asset is committed. Never substitute
## another room's painting or allow entry to an unpainted room.
const ART_PATH: String="res://assets/world/drowned_rose_reliquary.webp"
const ROOM_SIZE: Vector2i=Vector2i(3344,1882)
const WATER_SHADER=preload("res://assets/effects/painted_water.gdshader")
const WATER_MASK=preload("res://assets/effects/reliquary_water_mask.svg")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
var water_material: ShaderMaterial
var settings_revision: int=-1
var performance_revision: int=-1
var reflection_uv: Vector2=Vector2(-2,-2)
var reflection_color: Color=Color.WHITE
var reflection_amount: float=0.0

static func available() -> bool:
	return ResourceLoader.exists(ART_PATH,"Texture2D") and ResourceLoader.exists("res://assets/world/drowned_rose_gate.webp","Texture2D")

func prepare_art() -> bool:
	if texture!=null:
		return Vector2i(texture.get_size())==ROOM_SIZE
	if not available():
		return false
	var painted: Texture2D=ResourceLoader.load(ART_PATH,"Texture2D") as Texture2D
	if painted==null or Vector2i(painted.get_size())!=ROOM_SIZE:
		return false
	texture=painted
	return true

func _ready() -> void:
	if not prepare_art():
		set_process(false)
		return
	water_material=ShaderMaterial.new()
	water_material.shader=WATER_SHADER
	water_material.set_shader_parameter("water_mask",WATER_MASK)
	_refresh_water()
	set_process(not Engine.is_editor_hint())

func _process(_delta: float) -> void:
	if settings_revision!=SETTINGS.revision or performance_revision!=PERF.revision:
		_refresh_water()

static func motion_strength(visual: float,low: bool) -> float:
	return clampf(visual,0.0,1.0)*(0.65 if low else 1.0)

static func sheen_strength(quality: int) -> float:
	match quality:
		PERF.Profile.HIGH: return 1.0
		PERF.Profile.BALANCED: return 0.55
		_: return 0.0

func set_water_light(where: Vector2,tint: Color,energy: float) -> void:
	if water_material==null or texture==null:
		return
	var bounds: Rect2=get_rect()
	var uv: Vector2=(to_local(where)-bounds.position)/bounds.size
	reflection_uv=uv
	reflection_color=tint
	reflection_amount=clampf(energy,0.0,0.65)
	water_material.set_shader_parameter("reflection_center",reflection_uv)
	water_material.set_shader_parameter("reflection_ink",reflection_color)
	water_material.set_shader_parameter("reflection_energy",reflection_amount)

func _refresh_water() -> void:
	var amount: float=1.0 if Engine.is_editor_hint() else motion_strength(SETTINGS.strength(),PERF.profile==PERF.Profile.LOW)
	settings_revision=SETTINGS.revision
	performance_revision=PERF.revision
	if water_material!=null:
		water_material.set_shader_parameter("strength",amount)
		water_material.set_shader_parameter("sheen",1.0 if Engine.is_editor_hint() else sheen_strength(PERF.profile))
		material=water_material if amount>0.0 else null

