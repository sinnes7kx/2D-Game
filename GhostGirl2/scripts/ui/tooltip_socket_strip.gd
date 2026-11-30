extends Control
## A padded, read-only hover target. Names are never part of the compact card.
const MARKUP = preload("res://scripts/item_rich_text.gd")
const ROW_HEIGHT: float = 30.0
const CELL_WIDTH: float = 27.0
const ICON_SIZE: float = 23.0
const EMPTY_ART = preload("res://assets/ui/gothic/socket_empty.png")
const FILLED_ART = preload("res://assets/ui/gothic/socket_filled.png")
var socket_count: int = 0
var filled_count: int = 0
var socket_names: Array[String] = []
var interactive: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(0,ROW_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_HELP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(queue_redraw)
	hide()

func bind(item: Variant) -> void:
	socket_names.clear()
	socket_count = 0
	filled_count = 0
	if item != null:
		socket_count = maxi(0,int(item.sockets))
		filled_count = mini(socket_count,item.socketed.size())
		for i in range(filled_count):
			var name_text: String = str(item.socketed[i].get("name","Gem")).strip_edges()
			socket_names.append(name_text if not name_text.is_empty() else "Gem")
	visible = socket_count > 0
	_refresh_tooltip()
	queue_redraw()

func set_interactive(active: bool) -> void:
	interactive = active
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	_refresh_tooltip()

func _refresh_tooltip() -> void:
	tooltip_text = ""
	if not interactive or socket_count <= 0:
		return
	var lines: Array[String] = []
	for name_text in socket_names:
		lines.append("◇ "+name_text)
	if filled_count < socket_count:
		lines.append("Empty socket" if socket_count-filled_count == 1 else "%d empty sockets" % (socket_count-filled_count))
	tooltip_text = "\n".join(lines)

func _make_custom_tooltip(for_text: String) -> Object:
	var panel: PanelContainer = PanelContainer.new()
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Color("18141c")
	frame.border_color = Color("78634c")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(3)
	frame.content_margin_left = 12.0
	frame.content_margin_right = 12.0
	frame.content_margin_top = 8.0
	frame.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel",frame)
	var label: Label = Label.new()
	label.text = for_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",MARKUP.body_font())
	label.add_theme_font_size_override("font_size",13)
	label.add_theme_color_override("font_color",Color("d4c7b9"))
	panel.add_child(label)
	return panel

func _draw() -> void:
	var left: float = (size.x-float(socket_count)*CELL_WIDTH)*0.5
	for i in range(socket_count):
		var center: Vector2 = Vector2(left+(float(i)+0.5)*CELL_WIDTH,size.y*0.5)
		var art: Texture2D = FILLED_ART if i<filled_count else EMPTY_ART
		var extent: Vector2 = Vector2.ONE*ICON_SIZE
		# Blackened bronze: preserve relief and the cool occupied-socket accent.
		var tint: Color = Color(0.82,0.79,0.77) if i<filled_count else Color(0.68,0.65,0.63)
		draw_texture_rect(art,Rect2(center-extent*0.5,extent),false,tint)
