extends PanelContainer
## Short nonmodal speech, separate from pickup notifications.
const SKIN=preload("res://scripts/gothic_ui_v273.gd")
var speaker: Label
var line: Label
var time_left: float=0.0

func _ready() -> void:
	SKIN.apply(self)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer=VBoxContainer.new()
	column.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",4)
	add_child(column)
	speaker=Label.new()
	SKIN.title(speaker)
	speaker.add_theme_font_size_override("font_size",18)
	speaker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	speaker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(speaker)
	line=Label.new()
	line.add_theme_font_size_override("font_size",16)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	clear()

func present(name_value: String,text_value: String) -> void:
	speaker.text=name_value
	line.text=text_value.trim_prefix(name_value+" · ")
	if line.text.strip_edges().is_empty():
		clear()
		return
	time_left=clampf(2.0+float(line.text.length())/19.0,4.0,8.0)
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
