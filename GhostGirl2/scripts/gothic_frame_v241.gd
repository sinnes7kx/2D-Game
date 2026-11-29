@tool
extends Control
## Painted rose ornament from the approved raster concept.
const ROSE = preload("res://assets/ui/gothic/painted_rose_trim.png")
func _ready() -> void:
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    resized.connect(queue_redraw)
func _draw() -> void:
    if size.x<120.0 or size.y<60.0:
        return
    var w: float=minf(66.0,size.x*0.17)
    var h: float=w*54.0/96.0
    draw_texture_rect(ROSE,Rect2(size.x*0.5-w*0.5,-h*0.51,w,h),false,Color(1,1,1,0.86))
