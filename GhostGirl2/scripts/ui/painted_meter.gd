extends Control
## A clipped painted fill, driven entirely by the existing Range.
## No polling, animation clock, shader, or alteration of game health.
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
var source_bar: ProgressBar
var stamina: bool=false

static func fill_regions(bounds: Rect2,source: Rect2,ratio: float) -> Dictionary:
	var fraction: float=clampf(ratio,0.0,1.0)
	var area: Rect2=bounds.grow(-3.0)
	area.size=area.size.max(Vector2.ZERO)
	return {"dest":Rect2(area.position,Vector2(area.size.x*fraction,area.size.y)),
		"source":Rect2(source.position,Vector2(source.size.x*fraction,source.size.y))}

func bind(bar: ProgressBar,is_stamina: bool) -> void:
	source_bar=bar
	stamina=is_stamina
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.value_changed.connect(_value_changed)
	bar.changed.connect(queue_redraw)
	resized.connect(queue_redraw)
	queue_redraw()

func _value_changed(_value: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(source_bar):
		return
	var source: Rect2=MATERIAL.KIT_REGIONS["stamina" if stamina else "health"]
	var regions: Dictionary=fill_regions(Rect2(Vector2.ZERO,size),source,source_bar.ratio)
	var dest: Rect2=regions["dest"]
	var crop: Rect2=regions["source"]
	if dest.has_area() and crop.has_area():
		draw_texture_rect_region(MATERIAL.APPROVED_KIT,dest,crop,Color.WHITE,false,true)
