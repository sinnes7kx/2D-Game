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
var bound_fire_key: String=""
var fire_inventory: Node
var fire_lit: bool=true
var brazier: bool=false

func configure_dungeon_fire(inv: Node,key: String,starts_lit: bool,as_brazier: bool) -> void:
	fire_inventory=inv
	bound_fire_key=key
	brazier=as_brazier
	fire_lit=starts_lit or (is_instance_valid(inv) and bool(inv.call("has_collected",key)))
	_sync_fire()

func is_flame_lit() -> bool:
	return fire_lit

func fire_prompt() -> String:
	return "LIGHT BRAZIER" if brazier else "LIGHT WALL TORCH"

func ignite_dungeon_fire() -> bool:
	if fire_lit or bound_fire_key.is_empty() or not is_instance_valid(fire_inventory):
		return false
	if not bool(fire_inventory.call("commit_discovery",bound_fire_key)):
		return false
	fire_lit=true
	_sync_fire()
	return true

func _sync_fire() -> void:
	if is_instance_valid(halo):
		halo.visible=fire_lit
	if is_instance_valid(flame_sprite):
		flame_sprite.visible=fire_lit
		if brazier:
			flame_sprite.texture=FLAME
			flame_sprite.scale=Vector2(44,44)/FLAME.get_size()
			flame_sprite.position=Vector2(0,-12)
			flame_sprite.modulate=Color.WHITE
			(flame_sprite.material as ShaderMaterial).set_shader_parameter("flame",true)
	if not bound_fire_key.is_empty():
		if fire_lit:
			if is_in_group("interactable"):
				remove_from_group("interactable")
			if is_in_group("dungeon_fire"):
				remove_from_group("dungeon_fire")
			if not is_in_group("arrow_fire_source_v272"):
				add_to_group("arrow_fire_source_v272")
		else:
			if is_in_group("arrow_fire_source_v272"):
				remove_from_group("arrow_fire_source_v272")
			if not is_in_group("interactable"):
				add_to_group("interactable")
			if not is_in_group("dungeon_fire"):
				add_to_group("dungeon_fire")
	queue_redraw()

func _draw() -> void:
	if bound_fire_key.is_empty():
		return
	var iron:=Color("686071")
	var gold:=Color("aa8157")
	if brazier:
		draw_line(Vector2(-9,8),Vector2(-14,21),iron,3.0,true)
		draw_line(Vector2(9,8),Vector2(14,21),iron,3.0,true)
		draw_colored_polygon(PackedVector2Array([Vector2(-15,0),Vector2(15,0),Vector2(9,10),Vector2(-9,10)]),iron)
		draw_line(Vector2(-15,0),Vector2(15,0),gold,2.0,true)
	else:
		draw_line(Vector2(0,1),Vector2(0,22),iron,5.0,true)
		draw_line(Vector2(-6,4),Vector2(6,4),gold,3.0,true)
		draw_line(Vector2(-8,21),Vector2(8,21),iron,3.0,true)
	if not fire_lit:
		draw_circle(Vector2.ZERO,3.5,Color("927259"))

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
