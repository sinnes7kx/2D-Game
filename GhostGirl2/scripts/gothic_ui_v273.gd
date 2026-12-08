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
static var _sans: SystemFont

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
	if _sans==null:
		_sans=SystemFont.new()
		_sans.font_names=PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
	t.default_font=_sans
	t.set_font_size("font_size","PopupMenu",18)
	t.set_constant("v_separation","PopupMenu",9)
	for kind in ["Button","OptionButton","CheckButton","MenuButton","CheckBox"]:
		t.set_stylebox("normal",kind,MATERIAL.plate(Color("242424"),Color("919191"),7))
		t.set_stylebox("hover",kind,MATERIAL.plate(Color("464646"),Color("cacaca"),7))
		t.set_stylebox("pressed",kind,MATERIAL.plate(Color("333333"),Color("b7b7b7"),7))
		t.set_stylebox("disabled",kind,MATERIAL.plate(Color("121212"),Color("575757"),7))
		t.set_stylebox("focus",kind,plate(Color(0,0,0,0),Color("adadad")))
		t.set_font("font",kind,title_font())
		t.set_color("font_color",kind,Color("f4f0e9"))
		t.set_color("font_hover_color",kind,Color("fafafa"))
		t.set_color("font_disabled_color",kind,Color("a3a3a3"))
	t.set_stylebox("normal","LineEdit",MATERIAL.plate(Color("0e0e0e"),Color("828282"),8,true))
	t.set_stylebox("focus","LineEdit",plate(Color.TRANSPARENT,Color("adadad")))
	t.set_color("font_color","LineEdit",Color("ededed"))
	t.set_stylebox("panel","ItemList",MATERIAL.compact_panel_style(9))
	t.set_stylebox("selected","ItemList",MATERIAL.plate(Color("2d2d2d"),Color("909090"),5))
	t.set_stylebox("selected_focus","ItemList",MATERIAL.plate(Color("363636"),Color("c0c0c0"),5))
	t.set_constant("v_separation","ItemList",7)
	t.set_constant("h_separation","ItemList",12)
	t.set_color("font_selected_color","ItemList",Color("e8e8e8"))
	t.set_stylebox("panel","PopupMenu",MATERIAL.compact_panel_style(9))
	t.set_stylebox("hover","PopupMenu",MATERIAL.plate(Color("242424"),Color("a7a7a7"),5))
	t.set_color("font_color","PopupMenu",Color("e8e8e8"))
	t.set_stylebox("panel","TooltipPanel",MATERIAL.compact_panel_style(10))
	t.set_color("font_color","TooltipLabel",Color("ebebeb"))
	t.set_stylebox("panel","PanelContainer",MATERIAL.compact_panel_style(9))
	t.set_stylebox("panel","Panel",MATERIAL.compact_panel_style(9))
	t.set_stylebox("panel","AcceptDialog",MATERIAL.panel_style(Color("151515"),Color("9a9a9a"),12))
	t.set_color("font_color","Label",Color("f0ede7"))
	t.set_color("default_color","RichTextLabel",Color("f0ede7"))
	t.set_color("font_placeholder_color","LineEdit",Color("adadad"))
	t.set_color("selection_color","LineEdit",Color("474747"))
	for kind in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",kind,plate(Color("1d1d1d"),Color("6d6c69"),1,0))
		t.set_stylebox("scroll_focus",kind,plate(Color("252525"),Color("b0adaa"),1,0))
		t.set_stylebox("grabber",kind,MATERIAL.plate(Color("2c2c2c"),Color("909090"),3))
		t.set_stylebox("grabber_highlight",kind,MATERIAL.plate(Color("393939"),Color("adadad"),3))
		t.set_stylebox("grabber_pressed",kind,MATERIAL.plate(Color("393939"),Color("c0c0c0"),3))
	t.set_stylebox("slider","HSlider",plate(Color("1b1b1b"),Color("99958f"),1,3))
	t.set_stylebox("grabber_area","HSlider",plate(Color("926a68"),Color("c4a19a"),0,2))
	t.set_stylebox("grabber_area_highlight","HSlider",plate(Color("b18a84"),Color("dbbab2"),0,2))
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
	var trim: Node2D=preload("res://scripts/gothic_frame_v241.gd").new()
	trim.name="GothicEngraving"
	target.add_child(trim)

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
