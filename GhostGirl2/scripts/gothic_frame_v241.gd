@tool
extends Node2D
## An ornament is not a layout control: it inherits its host window's transform
## and draw order and cannot affect minimum size or intercept mouse input.
const MATERIAL=preload("res://scripts/gothic_material_v274.gd")
func _ready() -> void:
	var host: Control=get_parent() as Control
	if is_instance_valid(host):
		host.resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var host: Control=get_parent() as Control
	if not is_instance_valid(host):
		return
	var bounds: Vector2=host.size
	if bounds.x<120.0 or bounds.y<60.0:
		return
	var w: float=minf(126.0,bounds.x*0.25)
	var h: float=w*55.0/176.0
	draw_texture_rect(MATERIAL.kit_texture("rose"),Rect2(Vector2(bounds.x*0.5-w*0.5,-h*0.43),Vector2(w,h)),false,Color.WHITE)
