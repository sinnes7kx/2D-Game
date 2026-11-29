@tool
extends Node2D
## Persistent textured flame and halo. GPU animation replaces per-frame polygons.
const LIGHT=preload("res://assets/animated/candle_glow.png")
const FLAME=preload("res://assets/effects/v311/hearth_flame.png")
const MOTE=preload("res://assets/effects/v311/spectral_mote.png")
const FIRE_SHADER=preload("res://assets/effects/v311/hearth_flame.gdshader")
@export_enum("hearth", "lantern") var kind: String="hearth":
	set(value):
		kind=value
		if is_instance_valid(halo):
			_refresh_visual()
@export var light_seed: int=0:
	set(value):
		light_seed=value
		if is_instance_valid(halo):
			_refresh_visual()
var halo: Sprite2D
var flame_sprite: Sprite2D

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("arrow_fire_source_v272")
	halo=_make_sprite("TexturedHalo",false)
	flame_sprite=_make_sprite("TexturedFlame",true)
	_refresh_visual()

func arrow_fire_center_v272() -> Vector2:
	return to_global(Vector2(0,-32) if kind=="hearth" else Vector2.ZERO)

func _make_sprite(label: String,animated_flame: bool) -> Sprite2D:
	var sprite: Sprite2D=Sprite2D.new()
	sprite.name=label
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var mat: ShaderMaterial=ShaderMaterial.new()
	mat.shader=FIRE_SHADER
	mat.set_shader_parameter("flame",animated_flame)
	sprite.material=mat
	add_child(sprite)
	return sprite

func _refresh_visual() -> void:
	if not is_instance_valid(halo) or not is_instance_valid(flame_sprite):
		return
	var hearth: bool=kind=="hearth"
	halo.texture=LIGHT
	halo.position=Vector2(0,-20) if hearth else Vector2.ZERO
	halo.scale=Vector2.ONE*(440.0 if hearth else 160.0)/LIGHT.get_size()
	halo.modulate=Color(1.0,0.64,0.32,0.36)
	flame_sprite.texture=FLAME if hearth else MOTE
	flame_sprite.position=Vector2(0,-46) if hearth else Vector2.ZERO
	flame_sprite.scale=Vector2(96,96)/FLAME.get_size() if hearth else Vector2(14,14)/MOTE.get_size()
	flame_sprite.modulate=Color.WHITE if hearth else Color(1.0,0.81,0.48,0.8)
	for sprite in [halo,flame_sprite]:
		var mat: ShaderMaterial=sprite.material as ShaderMaterial
		mat.set_shader_parameter("phase_offset",float(light_seed)*0.73)
	(flame_sprite.material as ShaderMaterial).set_shader_parameter("flame",hearth)
