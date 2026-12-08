@tool
extends Control
## Painted crest from the approved inspection concept. Decorative only.
const MATERIAL=preload("res://scripts/gothic_material_v274.gd")
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	var host: Control=get_parent() as Control
	if is_instance_valid(host):
		host.resized.connect(queue_redraw)
func _draw() -> void:
	var host: Control=get_parent() as Control
	var bounds: Vector2=host.size if is_instance_valid(host) else size
	if bounds.x<120.0 or bounds.y<60.0:
		return
	var origin: Vector2=Vector2.ZERO if top_level else -position
	var w: float=minf(118.0,bounds.x*0.25)
	var h: float=w*55.0/176.0
	draw_texture_rect(MATERIAL.kit_texture("rose"),Rect2(origin+Vector2(bounds.x*0.5-w*0.5,-h*0.40),Vector2(w,h)),false,Color.WHITE)
