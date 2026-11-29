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
	t.set_font_size("font_size","PopupMenu",18)
	t.set_constant("v_separation","PopupMenu",9)
	for kind in ["Button","OptionButton","CheckButton","MenuButton","CheckBox"]:
		t.set_stylebox("normal",kind,MATERIAL.plate(Color("22242b"),Color("8b6a48"),7))
		t.set_stylebox("hover",kind,MATERIAL.plate(Color("424650"),Color("c7a477"),7))
		t.set_stylebox("pressed",kind,MATERIAL.plate(Color("30333d"),Color("d4ae79"),7))
		t.set_stylebox("disabled",kind,MATERIAL.plate(Color("111218"),Color("50443e"),7))
		t.set_stylebox("focus",kind,plate(Color(0,0,0,0),Color("bc9776")))
		t.set_color("font_color",kind,Color("d9c7bc"))
		t.set_color("font_hover_color",kind,Color("fff0d3"))
		t.set_color("font_disabled_color",kind,Color("786d78"))
	t.set_stylebox("normal","LineEdit",MATERIAL.plate(Color("100d14"),Color("806446"),8,true))
	t.set_stylebox("focus","LineEdit",plate(Color.TRANSPARENT,Color("c0a078")))
	t.set_color("font_color","LineEdit",Color("ead8cd"))
	t.set_stylebox("panel","ItemList",MATERIAL.plate(Color("100d14"),Color("806446"),9,true))
	t.set_stylebox("selected","ItemList",MATERIAL.plate(Color("3b2836"),Color("a8865f"),5))
	t.set_stylebox("selected_focus","ItemList",MATERIAL.plate(Color("49303d"),Color("dfbd88"),5))
	t.set_constant("v_separation","ItemList",7)
	t.set_constant("h_separation","ItemList",12)
	t.set_color("font_selected_color","ItemList",Color("f4d8ac"))
	t.set_stylebox("panel","PopupMenu",MATERIAL.plate(Color("100c13"),Color("96714b"),9,true))
	t.set_stylebox("hover","PopupMenu",MATERIAL.plate(Color("30202a"),Color("a98655"),5))
	t.set_color("font_color","PopupMenu",Color("e0cbbb"))
	t.set_stylebox("panel","TooltipPanel",MATERIAL.plate(Color("0d0a11"),Color("8b6a48"),9,true))
	t.set_color("font_color","TooltipLabel",Color("e7d8c6"))
	t.set_stylebox("panel","PanelContainer",MATERIAL.plate(Color("17111b"),Color("947650"),9,true))
	t.set_stylebox("panel","Panel",MATERIAL.plate(Color("17111b"),Color("947650"),9,true))
	t.set_stylebox("panel","AcceptDialog",MATERIAL.panel_style(Color("14151b"),Color("947650"),12))
	t.set_color("font_color","Label",Color("ded9dc"))
	t.set_color("default_color","RichTextLabel",Color("ded9dc"))
	t.set_color("font_placeholder_color","LineEdit",Color("9b9099"))
	t.set_color("selection_color","LineEdit",Color("5b4964"))
	for kind in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",kind,MATERIAL.slot_style(Color("82766f"),0.0))
		t.set_stylebox("scroll_focus",kind,MATERIAL.slot_style(Color("b2a08c"),0.0))
		t.set_stylebox("grabber",kind,MATERIAL.plate(Color("332a2e"),Color("927552"),3))
		t.set_stylebox("grabber_highlight",kind,MATERIAL.plate(Color("48353b"),Color("bd9b70"),3))
		t.set_stylebox("grabber_pressed",kind,MATERIAL.plate(Color("48353b"),Color("d2ac76"),3))
	t.set_stylebox("slider","HSlider",MATERIAL.slot_style(Color("9a8b7b"),0.0))
	t.set_stylebox("grabber_area","HSlider",plate(Color("735642"),Color("a98b63"),0,2))
	t.set_stylebox("grabber_area_highlight","HSlider",plate(Color("927252"),Color("c4a372"),0,2))
	_shared_theme=t
	return t

static func apply(target: Control) -> void:
	target.theme=shared_theme()
	if target is PanelContainer:
		target.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("17111b"),Color("947650"),18))

static func title(label: Label) -> void:
	label.add_theme_font_override("font",title_font())
	label.add_theme_color_override("font_color",Color("e0c3a0"))

static func frame(target: Control) -> void:
	var trim: Control = preload("res://scripts/gothic_frame_v241.gd").new()
	trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	target.add_child(trim)
	trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
