@tool
extends Node2D
## Editor-placeable body concealment spot. One corpse per recess, per room visit.
var occupied: bool = false

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("corpse_recess_v351")

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-56,-55),Vector2(-47,-8),Vector2(47,-8),Vector2(56,-55)]),Color("17151c"))
	draw_polyline(PackedVector2Array([Vector2(-62,0),Vector2(-62,-54),Vector2(-42,-81),Vector2(42,-81),Vector2(62,-54),Vector2(62,0)]),Color("5c545b"),6.0,true)
	draw_line(Vector2(-60,0),Vector2(60,0),Color("81716b"),3.0,true)
	if Engine.is_editor_hint():
		draw_arc(Vector2.ZERO,85,0,TAU,32,Color(0.7,0.65,0.4,0.5),1.0,true)
