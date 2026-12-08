extends RefCounted
## Original engraved iron / velvet theme, no external art or fonts.
static func plate(bg: Color,edge: Color,border: int=1,pad: int=7) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color=bg
	style.border_color=edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(2)
	style.content_margin_left=pad
	style.content_margin_right=pad
	style.content_margin_top=pad
	style.content_margin_bottom=pad
	return style

const MATERIAL = preload("res://scripts/gothic_material_v274.gd")

static var _shared_theme: Theme
static var _serif: SystemFont

static func title_font() -> Font:
	if _serif==null:
		_serif=SystemFont.new()
		_serif.font_names=PackedStringArray(["Georgia","Noto Serif","DejaVu Serif"])
	return _serif

static func shared_theme() -> Theme:
	if _shared_theme!=null:
		return _shared_theme
	var t: Theme = Theme.new()
	t.default_font_size=18
	t.default_font=title_font()
	t.set_font_size("font_size","PopupMenu",18)
	t.set_constant("v_separation","PopupMenu",9)
	for kind in ["Button","OptionButton","CheckButton","MenuButton","CheckBox"]:
		t.set_stylebox("normal",kind,MATERIAL.plate(Color("242424"),Color("919191"),7))
		t.set_stylebox("hover",kind,MATERIAL.plate(Color("464646"),Color("cacaca"),7))
		t.set_stylebox("pressed",kind,MATERIAL.plate(Color("333333"),Color("b7b7b7"),7))
		t.set_stylebox("disabled",kind,MATERIAL.plate(Color("121212"),Color("575757"),7))
		t.set_stylebox("focus",kind,plate(Color(0,0,0,0),Color("adadad")))
		t.set_color("font_color",kind,Color("ededed"))
		t.set_color("font_hover_color",kind,Color("fafafa"))
		t.set_color("font_disabled_color",kind,Color("a3a3a3"))
	t.set_stylebox("normal","LineEdit",MATERIAL.plate(Color("0e0e0e"),Color("828282"),8,true))
	t.set_stylebox("focus","LineEdit",plate(Color.TRANSPARENT,Color("adadad")))
	t.set_color("font_color","LineEdit",Color("ededed"))
	t.set_stylebox("panel","ItemList",MATERIAL.plate(Color("0e0e0e"),Color("828282"),9,true))
	t.set_stylebox("selected","ItemList",MATERIAL.plate(Color("2d2d2d"),Color("909090"),5))
	t.set_stylebox("selected_focus","ItemList",MATERIAL.plate(Color("363636"),Color("c0c0c0"),5))
	t.set_constant("v_separation","ItemList",7)
	t.set_constant("h_separation","ItemList",12)
	t.set_color("font_selected_color","ItemList",Color("e8e8e8"))
	t.set_stylebox("panel","PopupMenu",MATERIAL.plate(Color("0d0d0d"),Color("989898"),9,true))
	t.set_stylebox("hover","PopupMenu",MATERIAL.plate(Color("242424"),Color("a7a7a7"),5))
	t.set_color("font_color","PopupMenu",Color("e8e8e8"))
	t.set_stylebox("panel","TooltipPanel",MATERIAL.compact_panel_style(10))
	t.set_color("font_color","TooltipLabel",Color("ebebeb"))
	t.set_stylebox("panel","PanelContainer",MATERIAL.compact_panel_style(9))
	t.set_stylebox("panel","Panel",MATERIAL.compact_panel_style(9))
	t.set_stylebox("panel","AcceptDialog",MATERIAL.panel_style(Color("151515"),Color("9a9a9a"),12))
	t.set_color("font_color","Label",Color("e9e9e9"))
	t.set_color("default_color","RichTextLabel",Color("e9e9e9"))
	t.set_color("font_placeholder_color","LineEdit",Color("adadad"))
	t.set_color("selection_color","LineEdit",Color("474747"))
	for kind in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",kind,MATERIAL.slot_style(Color("858585"),0.0))
		t.set_stylebox("scroll_focus",kind,MATERIAL.slot_style(Color("b6b6b6"),0.0))
		t.set_stylebox("grabber",kind,MATERIAL.plate(Color("2c2c2c"),Color("909090"),3))
		t.set_stylebox("grabber_highlight",kind,MATERIAL.plate(Color("393939"),Color("adadad"),3))
		t.set_stylebox("grabber_pressed",kind,MATERIAL.plate(Color("393939"),Color("c0c0c0"),3))
	t.set_stylebox("slider","HSlider",MATERIAL.slot_style(Color("a3a3a3"),0.0))
	t.set_stylebox("grabber_area","HSlider",plate(Color("6f6f6f"),Color("ababab"),0,2))
	t.set_stylebox("grabber_area_highlight","HSlider",plate(Color("888888"),Color("c9c9c9"),0,2))
	t.set_stylebox("panel","TabContainer",MATERIAL.compact_panel_style(8))
	t.set_stylebox("tab_selected","TabContainer",MATERIAL.plate(Color("3e3e3e"),Color("bfbfbf"),8))
	t.set_stylebox("tab_unselected","TabContainer",MATERIAL.plate(Color("222222"),Color("919191"),8))
	t.set_stylebox("tab_hovered","TabContainer",MATERIAL.plate(Color("323232"),Color("adadad"),8))
	t.set_stylebox("tab_disabled","TabContainer",MATERIAL.plate(Color("131313"),Color("575757"),8))
	t.set_color("font_selected_color","TabContainer",Color("fafafa"))
	t.set_color("font_unselected_color","TabContainer",Color("c8c8c8"))
	t.set_color("font_hovered_color","TabContainer",Color("fafafa"))
	t.set_stylebox("background","ProgressBar",plate(Color("1a1a1a"),Color("676767"),1,2))
	t.set_stylebox("fill","ProgressBar",plate(Color("a57378"),Color("d3b3b1"),1,2))
	t.set_stylebox("panel","ConfirmationDialog",MATERIAL.panel_style(Color("141414"),Color("9a9a9a"),16))
	t.set_stylebox("embedded_border","Window",MATERIAL.compact_panel_style(8))
	t.set_stylebox("embedded_unfocused_border","Window",MATERIAL.compact_panel_style(8))
	t.set_color("title_color","Window",Color("e8e8e8"))
	t.set_font("title_font","Window",title_font())
	t.set_font_size("title_font_size","Window",17)
	t.set_constant("title_height","Window",30)
	for kind in ["Button","OptionButton","MenuButton"]:
		t.set_color("font_pressed_color",kind,Color("fafafa"))
		t.set_color("font_focus_color",kind,Color("fafafa"))
		t.set_stylebox("hover_pressed",kind,MATERIAL.plate(Color("3e3e3e"),Color("bfbfbf"),7))
	_shared_theme=t
	return t

static func apply(target: Control) -> void:
	target.theme=shared_theme()
	if target is PanelContainer:
		target.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("131313"),Color("9a9a9a"),18))

static func title(label: Label) -> void:
	label.add_theme_font_override("font",title_font())
	label.add_theme_color_override("font_color",Color("e8e8e8"))

static func frame(target: Control) -> void:
	if target.has_node("GothicEngraving"):
		return
	var trim: Control=preload("res://scripts/gothic_frame_v241.gd").new()
	trim.name="GothicEngraving"
	trim.top_level=true
	trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	target.add_child(trim)
	trim.global_position=target.global_position
	trim.size=target.size
	target.item_rect_changed.connect(func():
		if is_instance_valid(trim):
			trim.global_position=target.global_position
			trim.size=target.size
			trim.scale=target.scale)

static func style_close(button: Button) -> void:
	button.text="×"
	button.tooltip_text="Close"
	button.custom_minimum_size=Vector2(30,30)
	button.focus_mode=Control.FOCUS_NONE
	button.add_theme_font_override("font",title_font())
	button.add_theme_font_size_override("font_size",22)
	for state in ["normal","hover","pressed","disabled"]:
		var ink: Color=Color("c3c3c3") if state=="hover" else Color("898989")
		var fill: Color=Color("333333") if state=="hover" else Color("222222")
		var style: StyleBoxFlat=plate(fill,ink,1,3)
		style.set_corner_radius_all(15)
		button.add_theme_stylebox_override(state,style)
