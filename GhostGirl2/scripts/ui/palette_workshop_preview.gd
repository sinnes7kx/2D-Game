extends PanelContainer
## Isolated presentation only. The original owned item is never rendered here
## by reference; callers supply a detached debug preview resource.
const LIVE_GLOW=preload("res://scripts/visual_choices_v216.gd")
const MODEL=preload("res://scripts/collector_lens_model_v179.gd")
const BORDER=preload("res://scripts/special_effect_border_v303.gd")
const MATERIAL=preload("res://scripts/gothic_material_v274.gd")
var art: TextureRect
var viewport: SubViewport
var model: Node2D
var edge: Control
var heading: Label
var palette_row: HBoxContainer
var swatches: Array[ColorRect]=[]
var last_key: String=""

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("100d12"),Color("786553"),12))
	var layout: VBoxContainer=VBoxContainer.new()
	layout.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	heading=Label.new()
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color",Color("d8c4ac"))
	layout.add_child(heading)
	art=TextureRect.new()
	art.custom_minimum_size=Vector2(170,105)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layout.add_child(art)
	edge=BORDER.new()
	heading.add_child(edge)
	edge.call("attach_frame",self)
	palette_row=HBoxContainer.new()
	palette_row.alignment=BoxContainer.ALIGNMENT_CENTER
	palette_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layout.add_child(palette_row)
	for i in range(6):
		var chip: ColorRect=ColorRect.new()
		chip.custom_minimum_size=Vector2(13,9)
		chip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		palette_row.add_child(chip)
		swatches.append(chip)

func _ensure_model() -> void:
	if is_instance_valid(model):
		return
	viewport=SubViewport.new()
	viewport.size=Vector2i(200,120)
	viewport.transparent_bg=true
	viewport.disable_3d=true
	viewport.gui_disable_input=true
	viewport.world_2d=World2D.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	art.add_child(viewport)
	model=MODEL.new()
	viewport.add_child(model)
	model.position=Vector2(100,60)
	model.scale=Vector2.ONE*0.94
	model.set_process(false)

func show_sample(value: GhostItemInstance,label_text: String) -> void:
	heading.text=label_text
	if value==null or value.definition==null:
		clear_sample()
		return
	var colors: Array[Color]=value.glow_gradient_colors()
	palette_row.visible=value.get_slot()!="none" and colors.size()==6
	if palette_row.visible:
		for i in range(6):
			swatches[i].color=colors[i]
	edge.call("bind",value,palette_row.visible)
	if value.get_slot() in ["sword","wand"]:
		_ensure_model()
		var key: String=value.presentation_key()
		if key!=last_key or art.texture==null:
			model.call("set_item",value)
			art.texture=viewport.get_texture()
			viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
			last_key=key
		var animated: bool=LIVE_GLOW.effect_scale(value)>0.0
		model.set_process(animated)
		if animated:
			viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		elif viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS:
			viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	else:
		_suspend_model()
		art.texture=value.definition.icon

func _suspend_model() -> void:
	last_key=""
	if is_instance_valid(viewport):
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		model.set_process(false)
		model.call("set_item",null)

func clear_sample() -> void:
	_suspend_model()
	art.texture=null
	palette_row.hide()
	edge.call("bind",null,false)
