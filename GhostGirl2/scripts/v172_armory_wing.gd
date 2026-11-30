@tool
extends Node2D
## Original textured eastern wing of Moonwake Crypt. Presentation only.
## The local origin, seam overlap, walkable area and collision contract are
## unchanged. The texture is baked offline rather than redrawn as geometry.
@export var room_right_edge: float = 3600.0
const WIDTH: float = 1310.0
const HEIGHT: float = 1590.0
const ART = preload("res://assets/world/moonwake_armory_gothic.png")
const ART_RECT: Rect2 = Rect2(-42.0,0.0,1352.0,1590.0)

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(ART,ART_RECT,false)
