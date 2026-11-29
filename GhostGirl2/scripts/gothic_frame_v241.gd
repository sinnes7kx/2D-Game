@tool
extends Control
## Painted rose ornament from the approved raster concept.
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
func _ready() -> void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    resized.connect(queue_redraw)
func _draw() -> void:
    if size.x<120.0 or size.y<60.0:
        return
    var w: float=minf(102.0,size.x*0.20)
    var h: float=w*55.0/176.0
    draw_texture_rect(MATERIAL.kit_texture("rose"),Rect2(size.x*0.5-w*0.5,-h*0.44,w,h),false,Color(1,1,1,0.92))
