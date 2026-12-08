extends Control
## Resource presentation driven entirely by the existing Range.
## Legacy painted fill remains available for compatibility.
## No polling, animation clock, shader, or alteration of game health.
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
var source_bar: ProgressBar
var stamina: bool=false
var radial: bool=false

static func dial_sweep(ratio: float) -> float:
	return TAU*clampf(ratio,0.0,1.0)

static func fill_regions(bounds: Rect2,source: Rect2,ratio: float) -> Dictionary:
	var fraction: float=clampf(ratio,0.0,1.0)
	var area: Rect2=bounds.grow(-3.0)
	area.size=area.size.max(Vector2.ZERO)
	return {"dest":Rect2(area.position,Vector2(area.size.x*fraction,area.size.y)),
		"source":Rect2(source.position,Vector2(source.size.x*fraction,source.size.y))}

func bind(bar: ProgressBar,is_stamina: bool,use_radial: bool=false) -> void:
	source_bar=bar
	stamina=is_stamina
	radial=use_radial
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
	if radial:
		_draw_resource_dial()
		return
	var source: Rect2=MATERIAL.KIT_REGIONS["stamina" if stamina else "health"]
	var regions: Dictionary=fill_regions(Rect2(Vector2.ZERO,size),source,source_bar.ratio)
	var dest: Rect2=regions["dest"]
	var crop: Rect2=regions["source"]
	if dest.has_area() and crop.has_area():
		draw_texture_rect_region(MATERIAL.atlas_texture(),dest,crop,Color.WHITE,false,true)

# Small bronze-set jewel with a clockwise depletion ring. Distinct center
# silhouettes and written labels distinguish resources without relying on color.
# All drawing is invalidated by Range changes/resizing, never by a timer.
func _draw_resource_dial() -> void:
	var center: Vector2=Vector2(size.x*0.5,size.y*0.33)
	var radius: float=minf(size.x*0.38,size.y*0.29)
	if radius<2.0:
		return
	var ratio: float=clampf(source_bar.ratio,0.0,1.0)
	var hue: Color=Color("a0bedb") if stamina else Color("cb8190")
	var deep: Color=Color("43546b") if stamina else Color("6c4352")
	draw_circle(center,radius+2.0,Color("171219"),true,-1.0,true)
	draw_circle(center,radius+1.0,Color("c3b0bb"),false,1.5,true)
	draw_circle(center,radius-3.0,Color("241d27"),true,-1.0,true)
	draw_arc(center,radius-5.0,0.0,TAU,64,Color("40313c"),5.0,true)
	if ratio>0.0:
		var sweep: float=dial_sweep(ratio)
		draw_arc(center,radius-5.0,-PI*0.5,-PI*0.5+sweep,64,deep,6.0,true)
		draw_arc(center,radius-5.0,-PI*0.5,-PI*0.5+sweep,64,hue,3.0,true)
	var gem: PackedVector2Array=PackedVector2Array()
	if stamina:
		# Angular moonstone / lightning silhouette.
		gem=PackedVector2Array([Vector2(2,-17),Vector2(-10,1),Vector2(-1,1),Vector2(-5,17),Vector2(12,-5),Vector2(3,-5)])
	else:
		# Pointed bloodstone.
		gem=PackedVector2Array([Vector2(0,-17),Vector2(12,-3),Vector2(9,8),Vector2(0,17),Vector2(-9,8),Vector2(-12,-3)])
	var fit: float=radius/29.0
	for i in range(gem.size()):
		gem[i]=center+gem[i]*fit
	var tone: Color=Color("28232b").lerp(deep,ratio)
	draw_colored_polygon(gem,tone)
	var edge: PackedVector2Array=gem.duplicate()
	edge.append(gem[0])
	draw_polyline(edge,Color("6b555e").lerp(hue,ratio),1.2,true)
	draw_line(center+Vector2(-4,-6)*fit,center+Vector2(0,-12)*fit,Color("4a3b46").lerp(hue,ratio),1.2,true)
