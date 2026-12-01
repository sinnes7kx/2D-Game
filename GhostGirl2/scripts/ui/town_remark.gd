extends PanelContainer
## Short nonmodal speech, separate from pickup notifications.
const SKIN=preload("res://scripts/gothic_ui_v273.gd")
const MATERIAL=preload("res://scripts/gothic_material_v274.gd")
var speaker: Label
var line: Label
var time_left: float=0.0

func _ready() -> void:
	SKIN.apply(self)
	add_theme_stylebox_override("panel",MATERIAL.plate(Color("17131c"),Color("96714b"),12,true))
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",4)
	add_child(column)
	speaker=Label.new()
	SKIN.title(speaker)
	speaker.add_theme_font_size_override("font_size",18)
	speaker.add_theme_color_override("font_color",Color("e0c3a0"))
	speaker.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	speaker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(speaker)
	line=Label.new()
	line.add_theme_font_size_override("font_size",16)
	line.add_theme_color_override("font_color",Color("ded1c7"))
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	clear()

static func reading_width(screen_width: float) -> float:
	return minf(560.0,maxf(0.0,screen_width-32.0))

func fit_width(screen_width: float) -> void:
	var width: float=reading_width(screen_width)
	anchor_left=0.5
	anchor_right=0.5
	offset_left=-width*0.5
	offset_right=width*0.5

func present(name_value: String,text_value: String) -> void:
	speaker.text=name_value
	line.text=text_value.trim_prefix(name_value+" · ")
	if line.text.strip_edges().is_empty():
		clear()
		return
	time_left=clampf(2.0+float(line.text.length())/19.0,4.0,12.0)
	modulate.a=1.0
	show()
	set_process(true)

func clear() -> void:
	time_left=0.0
	hide()
	set_process(false)

func _process(delta: float) -> void:
	time_left=maxf(0.0,time_left-delta)
	modulate.a=clampf(time_left/0.45,0.0,1.0)
	if time_left<=0.0:
		clear()
