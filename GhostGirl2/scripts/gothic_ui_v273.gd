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
		t.set_stylebox("normal",kind,MATERIAL.plate(Color("22242b"),Color("a18b98"),7))
		t.set_stylebox("hover",kind,MATERIAL.plate(Color("424650"),Color("e0c3ce"),7))
		t.set_stylebox("pressed",kind,MATERIAL.plate(Color("30333d"),Color("cfafbd"),7))
		t.set_stylebox("disabled",kind,MATERIAL.plate(Color("111218"),Color("61545e"),7))
		t.set_stylebox("focus",kind,plate(Color(0,0,0,0),Color("c4a5b4")))
		t.set_color("font_color",kind,Color("f2ecee"))
		t.set_color("font_hover_color",kind,Color("fff9fc"))
		t.set_color("font_disabled_color",kind,Color("ada0a9"))
	t.set_stylebox("normal","LineEdit",MATERIAL.plate(Color("100d14"),Color("8f7e89"),8,true))
	t.set_stylebox("focus","LineEdit",plate(Color.TRANSPARENT,Color("c3a6b4")))
	t.set_color("font_color","LineEdit",Color("f2ecee"))
	t.set_stylebox("panel","ItemList",MATERIAL.plate(Color("100d14"),Color("8f7e89"),9,true))
	t.set_stylebox("selected","ItemList",MATERIAL.plate(Color("3b2836"),Color("a38a98"),5))
	t.set_stylebox("selected_focus","ItemList",MATERIAL.plate(Color("49303d"),Color("d9b8c5"),5))
	t.set_constant("v_separation","ItemList",7)
	t.set_constant("h_separation","ItemList",12)
	t.set_color("font_selected_color","ItemList",Color("f7e3ed"))
	t.set_stylebox("panel","PopupMenu",MATERIAL.plate(Color("100c13"),Color("aa929f"),9,true))
	t.set_stylebox("hover","PopupMenu",MATERIAL.plate(Color("30202a"),Color("bca0ad"),5))
	t.set_color("font_color","PopupMenu",Color("eee6ea"))
	t.set_stylebox("panel","TooltipPanel",MATERIAL.compact_panel_style(10))
	t.set_color("font_color","TooltipLabel",Color("f0eaed"))
	t.set_stylebox("panel","PanelContainer",MATERIAL.compact_panel_style(9))
	t.set_stylebox("panel","Panel",MATERIAL.compact_panel_style(9))
	t.set_stylebox("panel","AcceptDialog",MATERIAL.panel_style(Color("14151b"),Color("a8959e"),12))
	t.set_color("font_color","Label",Color("eee8eb"))
	t.set_color("default_color","RichTextLabel",Color("eee8eb"))
	t.set_color("font_placeholder_color","LineEdit",Color("b7aab2"))
	t.set_color("selection_color","LineEdit",Color("54434e"))
	for kind in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",kind,MATERIAL.slot_style(Color("91818b"),0.0))
		t.set_stylebox("scroll_focus",kind,MATERIAL.slot_style(Color("c4b1bd"),0.0))
		t.set_stylebox("grabber",kind,MATERIAL.plate(Color("332a2e"),Color("a08a99"),3))
		t.set_stylebox("grabber_highlight",kind,MATERIAL.plate(Color("48353b"),Color("c3a6b5"),3))
		t.set_stylebox("grabber_pressed",kind,MATERIAL.plate(Color("48353b"),Color("d6b9c5"),3))
	t.set_stylebox("slider","HSlider",MATERIAL.slot_style(Color("ad9fa9"),0.0))
	t.set_stylebox("grabber_area","HSlider",plate(Color("886775"),Color("c3a3b1"),0,2))
	t.set_stylebox("grabber_area_highlight","HSlider",plate(Color("a08090"),Color("e0c2cf"),0,2))
	t.set_stylebox("panel","TabContainer",MATERIAL.compact_panel_style(8))
	t.set_stylebox("tab_selected","TabContainer",MATERIAL.plate(Color("4a3a43"),Color("d4b8c4"),8))
	t.set_stylebox("tab_unselected","TabContainer",MATERIAL.plate(Color("252028"),Color("a18b98"),8))
	t.set_stylebox("tab_hovered","TabContainer",MATERIAL.plate(Color("38303a"),Color("c3a6b4"),8))
	t.set_stylebox("tab_disabled","TabContainer",MATERIAL.plate(Color("151219"),Color("61545e"),8))
	t.set_color("font_selected_color","TabContainer",Color("fff9fc"))
	t.set_color("font_unselected_color","TabContainer",Color("d1c5cd"))
	t.set_color("font_hovered_color","TabContainer",Color("fff9fc"))
	t.set_stylebox("background","ProgressBar",plate(Color("1d1921"),Color("74636f"),1,2))
	t.set_stylebox("fill","ProgressBar",plate(Color("a88999"),Color("d9c2ce"),1,2))
	t.set_stylebox("panel","ConfirmationDialog",MATERIAL.panel_style(Color("17131b"),Color("a8959e"),16))
	t.set_stylebox("embedded_border","Window",MATERIAL.compact_panel_style(8))
	t.set_stylebox("embedded_unfocused_border","Window",MATERIAL.compact_panel_style(8))
	t.set_color("title_color","Window",Color("eee6eb"))
	t.set_font("title_font","Window",title_font())
	t.set_font_size("title_font_size","Window",17)
	t.set_constant("title_height","Window",30)
	for kind in ["Button","OptionButton","MenuButton"]:
		t.set_color("font_pressed_color",kind,Color("fff9fc"))
		t.set_color("font_focus_color",kind,Color("fff9fc"))
		t.set_stylebox("hover_pressed",kind,MATERIAL.plate(Color("4a3a43"),Color("d4b8c4"),7))
	_shared_theme=t
	return t

static func apply(target: Control) -> void:
	target.theme=shared_theme()
	if target is PanelContainer:
		target.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("17111b"),Color("a8959e"),18))

static func title(label: Label) -> void:
	label.add_theme_font_override("font",title_font())
	label.add_theme_color_override("font_color",Color("f0e5e9"))

static func frame(target: Control) -> void:
	if target.has_node("GothicEngraving"):
		return
	var trim: Control=preload("res://scripts/gothic_frame_v241.gd").new()
	trim.name="GothicEngraving"
	trim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	target.add_child(trim)
	trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func style_close(button: Button) -> void:
	button.text="×"
	button.tooltip_text="Close"
	button.custom_minimum_size=Vector2(30,30)
	button.focus_mode=Control.FOCUS_NONE
	button.add_theme_font_override("font",title_font())
	button.add_theme_font_size_override("font_size",22)
	for state in ["normal","hover","pressed","disabled"]:
		var ink: Color=Color("d5bdc9") if state=="hover" else Color("96848e")
		var fill: Color=Color("3b303b") if state=="hover" else Color("252028")
		var style: StyleBoxFlat=plate(fill,ink,1,3)
		style.set_corner_radius_all(15)
		button.add_theme_stylebox_override(state,style)
