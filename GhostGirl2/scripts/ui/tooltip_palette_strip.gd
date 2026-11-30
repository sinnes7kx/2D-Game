extends Control
## Stable, full-width hover target with the actual rolled colors.
const MARKUP = preload("res://scripts/item_rich_text.gd")
const ROW_HEIGHT: float = 36.0
const CELL_WIDTH: float = 24.0
const DOT_RADIUS: float = 4.5
var colors: Array[Color] = []
var prismatic: bool = false
var interactive: bool = false
var hovered: bool = false
var hovered_index: int = -1

func _ready() -> void:
	custom_minimum_size = Vector2(6.0*CELL_WIDTH,ROW_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_HELP
	mouse_entered.connect(_enter_hover)
	mouse_exited.connect(clear_hover)
	visibility_changed.connect(_visibility_changed)
	resized.connect(queue_redraw)
	hide()

func bind(item: Variant) -> void:
	clear_hover()
	colors = MARKUP.cosmetic_indicator(item)
	prismatic = not MARKUP.special_title(item).is_empty()
	visible = not colors.is_empty()
	queue_redraw()

func set_interactive(active: bool) -> void:
	interactive = active
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	if not active:
		clear_hover()

func _visibility_changed() -> void:
	if not is_visible_in_tree():
		clear_hover()

func _enter_hover() -> void:
	set_hover_at(get_local_mouse_position())

func clear_hover() -> void:
	hovered = false
	hovered_index = -1
	queue_redraw()

func swatch_rect(index: int) -> Rect2:
	if index < 0 or index >= colors.size():
		return Rect2()
	var left: float = (size.x - float(colors.size())*CELL_WIDTH)*0.5
	return Rect2(left+float(index)*CELL_WIDTH,0.0,CELL_WIDTH,size.y)

func set_hover_at(point: Vector2) -> void:
	if not interactive or not is_visible_in_tree() or not Rect2(Vector2.ZERO,size).has_point(point):
		clear_hover()
		return
	hovered = true
	hovered_index = -1
	for i in range(colors.size()):
		if swatch_rect(i).has_point(point):
			hovered_index = i
			break
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		set_hover_at(event.position)

func hover_caption() -> String:
	if not hovered:
		return ""
	var heading: String = "Prismatic" if prismatic else "Palette"
	if hovered_index >= 0 and hovered_index < colors.size():
		return heading+"  ·  #"+colors[hovered_index].to_html(false).to_upper()
	return heading

func _draw() -> void:
	if colors.is_empty():
		return
	# Hover does not move the swatches or change the minimum size.
	for i in range(colors.size()):
		var cell: Rect2=swatch_rect(i)
		var center: Vector2=Vector2(cell.get_center().x,10.0)
		draw_circle(center,DOT_RADIUS,colors[i],true,-1.0,true)
		if hovered and i==hovered_index:
			draw_arc(center,DOT_RADIUS+2.6,0.0,TAU,32,Color("d4c7b9"),1.0,true)
	if not hovered:
		return
	var ink: Color=Color("c0b4a9")
	if prismatic:
		ink=Color("ffeecb")
		if hovered_index>=0:
			ink=colors[hovered_index].lerp(Color.WHITE,0.65)
	draw_string(MARKUP.title_font(),Vector2(0,30),hover_caption(),HORIZONTAL_ALIGNMENT_CENTER,size.x,15 if prismatic else 13,ink)
