@tool
extends "res://scripts/rose_gate.gd"
## Imported original painted ironwork; existing gate still owns collision
## and treasure access. The sprite's bottom aligns to the collision strip.
const ART_PATH: String="res://assets/world/drowned_rose_gate.webp"
const ART_SIZE: Vector2i=Vector2i(1060,354)

func prepare_art() -> bool:
	var sprite: Sprite2D=get_node_or_null("GateArt") as Sprite2D
	if sprite==null:
		return false
	if sprite.texture==null and ResourceLoader.exists(ART_PATH,"Texture2D"):
		sprite.texture=ResourceLoader.load(ART_PATH,"Texture2D") as Texture2D
	if sprite.texture==null or Vector2i(sprite.texture.get_size())!=ART_SIZE:
		return false
	sprite.scale=Vector2.ONE*(gate_width/float(ART_SIZE.x))
	sprite.position=Vector2(0,gate_height*0.5-float(ART_SIZE.y)*sprite.scale.y*0.5)
	sprite.visible=not open
	return true

func _ready() -> void:
	var painted: bool=prepare_art()
	super._ready()
	if painted:
		set_process(false)

func set_open(value: bool) -> void:
	super.set_open(value)
	var sprite: Sprite2D=get_node_or_null("GateArt") as Sprite2D
	if sprite!=null:
		sprite.visible=not value

func _draw() -> void:
	var sprite: Sprite2D=get_node_or_null("GateArt") as Sprite2D
	if sprite==null or sprite.texture==null:
		super._draw()
