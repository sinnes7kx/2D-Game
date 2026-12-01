extends Control
## Stable, full-width hover target with the actual rolled colors.
const MARKUP = preload("res://scripts/item_rich_text.gd")
const ROW_HEIGHT: float = 36.0
const CELL_WIDTH: float = 24.0
const DOT_RADIUS: float = 4.5
const PANEL_HEIGHT: float = 112.0
var palette_panel: Control
var preview_palette: bool = false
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
	visibility_changed.connect(_visibility_changed)
	resized.connect(_layout_palette_panel)
	palette_panel = Control.new()
	palette_panel.name = "ExpandedPalette"
	palette_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	palette_panel.mouse_default_cursor_shape = Control.CURSOR_HELP
	palette_panel.z_index = 20
	add_child(palette_panel)
	palette_panel.draw.connect(_draw_palette_panel)
	palette_panel.hide()
	set_process(false)
	hide()

func bind(item: Variant) -> void:
	clear_hover()
	colors = MARKUP.cosmetic_indicator(item)
	prismatic = not MARKUP.special_title(item).is_empty()
	preview_palette = item != null and item.has_debug_palette_preview()
	visible = not colors.is_empty()
	queue_redraw()

func set_interactive(active: bool) -> void:
	interactive = active
	set_process(active and is_visible_in_tree())
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	if not active:
		clear_hover()

func _visibility_changed() -> void:
	set_process(interactive and is_visible_in_tree())
	if not is_visible_in_tree():
		clear_hover()

func _enter_hover() -> void:
	set_hover_at(get_local_mouse_position())

func clear_hover() -> void:
	var changed: bool = hovered or hovered_index != -1
	hovered = false
	hovered_index = -1
	if is_instance_valid(palette_panel):
		palette_panel.hide()
	if changed:
		queue_redraw()

func swatch_rect(index: int) -> Rect2:
	if index < 0 or index >= colors.size():
		return Rect2()
	var left: float = (size.x - float(colors.size())*CELL_WIDTH)*0.5
	return Rect2(left+float(index)*CELL_WIDTH,0.0,CELL_WIDTH,size.y)

# The child overlay sits directly above the row, within the card width.
# The shared edge makes travel from the row to a swatch gap-free.
func _layout_palette_panel() -> void:
	if not is_instance_valid(palette_panel):
		return
	var width: float = minf(size.x, 244.0)
	palette_panel.position = Vector2((size.x-width)*0.5,-PANEL_HEIGHT)
	palette_panel.size = Vector2(width,PANEL_HEIGHT)
	palette_panel.queue_redraw()
	queue_redraw()

func panel_cell(index: int) -> Rect2:
	if not is_instance_valid(palette_panel) or index < 0 or index >= colors.size():
		return Rect2()
	var w: float = (palette_panel.size.x-12.0)*0.5
	return Rect2(6.0+float(index%2)*w,27.0+float(index >> 1)*26.0,w,26.0)

func _process(_delta: float) -> void:
	# Poll only while pinned; moving into the overlay is not a mouse exit.
	set_hover_at(get_local_mouse_position())

func set_hover_at(point: Vector2) -> void:
	if not interactive or not is_visible_in_tree() or colors.is_empty():
		clear_hover()
		return
	var in_row: bool = Rect2(Vector2.ZERO,size).has_point(point)
	var in_panel: bool = hovered and is_instance_valid(palette_panel) and palette_panel.visible and Rect2(palette_panel.position,palette_panel.size).has_point(point)
	if not in_row and not in_panel:
		clear_hover()
		return
	var next_index: int = -1
	for i in range(colors.size()):
		if (in_row and swatch_rect(i).has_point(point)) or (in_panel and panel_cell(i).has_point(point-palette_panel.position)):
			next_index = i
			break
	if hovered and hovered_index == next_index:
		return
	hovered = true
	hovered_index = next_index
	_layout_palette_panel()
	palette_panel.show()
	queue_redraw()

func _draw_palette_panel() -> void:
	var bounds: Rect2 = Rect2(Vector2.ZERO,palette_panel.size)
	palette_panel.draw_rect(bounds,Color("18151b"))
	palette_panel.draw_rect(bounds,Color("c6ab83") if prismatic and not preview_palette else Color("695b55"),false,1.0)
	var heading: String = "Palette preview" if preview_palette else ("Prismatic" if prismatic else "Palette")
	var ink: Color = Color("ffeecb") if prismatic and not preview_palette else Color("c9b9ac")
	palette_panel.draw_string(MARKUP.title_font(),Vector2(0,18),heading,HORIZONTAL_ALIGNMENT_CENTER,bounds.size.x,15 if prismatic and not preview_palette else 13,ink)
	for i in range(colors.size()):
		var cell: Rect2 = panel_cell(i)
		if i == hovered_index:
			palette_panel.draw_rect(cell.grow(-1),Color("393039"))
		var sample: Rect2 = Rect2(cell.position+Vector2(3,5),Vector2(14,15))
		palette_panel.draw_rect(sample,colors[i])
		palette_panel.draw_rect(sample,Color("96867c"),false,1.0)
		palette_panel.draw_string(ThemeDB.fallback_font,cell.position+Vector2(21,17),"#"+colors[i].to_html(false).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,cell.size.x-21.0,11,Color("e1d7cd"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		set_hover_at(event.position)

func hover_caption() -> String:
	if not hovered:
		return ""
	var heading: String = "Palette preview" if preview_palette else ("Prismatic" if prismatic else "Palette")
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
