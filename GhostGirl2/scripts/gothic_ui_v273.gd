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
		t.set_stylebox("normal",kind,MATERIAL.plate(Color("22242b"),Color("996b83"),7))
		t.set_stylebox("hover",kind,MATERIAL.plate(Color("424650"),Color("e1b4c8"),7))
		t.set_stylebox("pressed",kind,MATERIAL.plate(Color("30333d"),Color("e8bacf"),7))
		t.set_stylebox("disabled",kind,MATERIAL.plate(Color("111218"),Color("554451"),7))
		t.set_stylebox("focus",kind,plate(Color(0,0,0,0),Color("d1a0b7")))
		t.set_color("font_color",kind,Color("e3d8e1"))
		t.set_color("font_hover_color",kind,Color("fff0f8"))
		t.set_color("font_disabled_color",kind,Color("786d78"))
	t.set_stylebox("normal","LineEdit",MATERIAL.plate(Color("100d14"),Color("845e75"),8,true))
	t.set_stylebox("focus","LineEdit",plate(Color.TRANSPARENT,Color("d9a8bf")))
	t.set_color("font_color","LineEdit",Color("eadde8"))
	t.set_stylebox("panel","ItemList",MATERIAL.plate(Color("100d14"),Color("845e75"),9,true))
	t.set_stylebox("selected","ItemList",MATERIAL.plate(Color("3b2836"),Color("ac7594"),5))
	t.set_stylebox("selected_focus","ItemList",MATERIAL.plate(Color("49303d"),Color("edbfd3"),5))
	t.set_constant("v_separation","ItemList",7)
	t.set_constant("h_separation","ItemList",12)
	t.set_color("font_selected_color","ItemList",Color("f7e3ed"))
	t.set_stylebox("panel","PopupMenu",MATERIAL.plate(Color("100c13"),Color("aa748f"),9,true))
	t.set_stylebox("hover","PopupMenu",MATERIAL.plate(Color("30202a"),Color("c28ca8"),5))
	t.set_color("font_color","PopupMenu",Color("e3d3de"))
	t.set_stylebox("panel","TooltipPanel",MATERIAL.plate(Color("0d0a11"),Color("996b83"),9,true))
	t.set_color("font_color","TooltipLabel",Color("e7dce5"))
	t.set_stylebox("panel","PanelContainer",MATERIAL.plate(Color("17111b"),Color("a87a93"),9,true))
	t.set_stylebox("panel","Panel",MATERIAL.plate(Color("17111b"),Color("a87a93"),9,true))
	t.set_stylebox("panel","AcceptDialog",MATERIAL.panel_style(Color("14151b"),Color("a87a93"),12))
	t.set_color("font_color","Label",Color("ded9dc"))
	t.set_color("default_color","RichTextLabel",Color("ded9dc"))
	t.set_color("font_placeholder_color","LineEdit",Color("9b9099"))
	t.set_color("selection_color","LineEdit",Color("5b4964"))
	for kind in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",kind,MATERIAL.slot_style(Color("887184"),0.0))
		t.set_stylebox("scroll_focus",kind,MATERIAL.slot_style(Color("bea2b5"),0.0))
		t.set_stylebox("grabber",kind,MATERIAL.plate(Color("332a2e"),Color("9d718b"),3))
		t.set_stylebox("grabber_highlight",kind,MATERIAL.plate(Color("48353b"),Color("d0a1bc"),3))
		t.set_stylebox("grabber_pressed",kind,MATERIAL.plate(Color("48353b"),Color("e2b2cb"),3))
	t.set_stylebox("slider","HSlider",MATERIAL.slot_style(Color("a38ba2"),0.0))
	t.set_stylebox("grabber_area","HSlider",plate(Color("76516e"),Color("b787a4"),0,2))
	t.set_stylebox("grabber_area_highlight","HSlider",plate(Color("a16c8c"),Color("ddb0cb"),0,2))
	_shared_theme=t
	return t

static func apply(target: Control) -> void:
	target.theme=shared_theme()
	if target is PanelContainer:
		target.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("17111b"),Color("a87a93"),18))

static func title(label: Label) -> void:
	label.add_theme_font_override("font",title_font())
	label.add_theme_color_override("font_color",Color("e5dbe8"))

static func frame(target: Control) -> void:
	var trim: Control = preload("res://scripts/gothic_frame_v241.gd").new()
	trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	target.add_child(trim)
	trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
