extends Control
## Collector's Lens: modal inspection and explicitly selected appearance controls.
## Debug palette previews never modify saved rarity, stats or identity.
const UI = preload("res://scripts/gothic_ui_v273.gd")
const POPUP_LAYOUT = preload("res://scripts/ui/input_policy.gd")
var popup_panel: PanelContainer
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const MODEL = preload("res://scripts/collector_lens_model_v179.gd")
const ROLL_CODE = preload("res://scripts/collector_roll_code_v1931.gd")
const SCYTHE_GLOW = preload("res://scripts/scythe_glow_layer_v211.gd")
const MARKUP = preload("res://scripts/item_rich_text.gd")
const ANOMALY_TITLE = preload("res://scripts/anomalous_title_v252.gd")
const FRAME=preload("res://scripts/special_effect_border_v303.gd")
var prestige_frame: Control
const SHARE_CARD = preload("res://scripts/v209_collector_share_card.gd")
var model: Node2D
var stage: Control
var heading: Label
var anomaly_title: Label
var info: RichTextLabel
var status: Label
var motion_button: CheckButton
var options_menu: MenuButton
var advanced_info: bool = false
var admin_host: VBoxContainer
var personalize_scroll: ScrollContainer
var personalize_page: Button
var admin_controls: Array[Dictionary]=[]
var palette_dots: Array[ColorRect]=[]
var palette_readout: Label
var previous_palette: String=""
var undo_palette: Button
var admin_chrome: CheckButton
var custom_palette: Button
var random_palette: Button
var admin_status: Label
var admin_reset: Button
var palette_lab: ConfirmationDialog
const PALETTE_ROLL=preload("res://scripts/special_effect_roll_v303.gd")
const CHOICES=preload("res://scripts/visual_choices_v216.gd")
var inspected: GhostItemInstance
var owned_inventory: Node = null
var appearance_host: VBoxContainer
var appearance_scroll: ScrollContainer
var appearance_page: Button

func bind_inventory(value: Node) -> void:
	owned_inventory = value
var angle: float = -0.35
var zoom: float = 1.0
var motion_time: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The world and inventory remain visible. No portrait, scenery or full-screen backdrop.
	var panel: PanelContainer = PanelContainer.new()
	popup_panel=panel
	panel.name="EquipmentInspectPopup"
	panel.custom_minimum_size=Vector2(940,540)
	add_child(panel)
	UI.apply(panel)
	panel.add_theme_stylebox_override("panel",MATERIAL.inspect_popup_frame())
	UI.frame(panel)
	resized.connect(_layout_popup)
	panel.minimum_size_changed.connect(_layout_popup)
	prestige_frame=FRAME.new()
	add_child(prestige_frame)
	prestige_frame.call("attach_frame",panel)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	# Symmetric end controls keep the title centered in the entire popup.
	var header: HBoxContainer=HBoxContainer.new()
	header.add_theme_constant_override("separation",10)
	layout.add_child(header)
	var balance: Control=Control.new()
	balance.custom_minimum_size=Vector2(40,40)
	balance.mouse_filter=Control.MOUSE_FILTER_IGNORE
	header.add_child(balance)
	heading=Label.new()
	heading.name="ItemName"
	heading.add_theme_font_size_override("font_size",28)
	heading.add_theme_font_override("font",MARKUP.title_font())
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var title_plate: PanelContainer=PanelContainer.new()
	title_plate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title_plate.add_theme_stylebox_override("panel",MATERIAL.plate(Color("242027"),Color("b3a5b0"),7))
	header.add_child(title_plate)
	title_plate.add_child(heading)
	var close: Button=Button.new()
	close.name="CloseInspect"
	close.text="×"
	close.tooltip_text="Close"
	close.custom_minimum_size=Vector2(40,40)
	close.focus_mode=Control.FOCUS_NONE
	UI.style_close(close)
	close.custom_minimum_size=Vector2(40,40)
	header.add_child(close)
	close.pressed.connect(close_lens)
	anomaly_title = Label.new()
	anomaly_title.text = "Prismatic"
	anomaly_title.add_theme_font_size_override("font_size", 22)
	ANOMALY_TITLE.apply(anomaly_title, 3.0)
	layout.add_child(anomaly_title)
	anomaly_title.hide()
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(columns)
	var well: PanelContainer = PanelContainer.new()
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	well.add_theme_stylebox_override("panel",MATERIAL.relic_preview_frame())
	columns.add_child(well)
	stage = Control.new()
	stage.custom_minimum_size = Vector2(320, 350)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	well.add_child(stage)
	var backdrop: TextureRect=TextureRect.new()
	backdrop.name="EngravedRelicDisplay"
	backdrop.texture=MATERIAL.DISPLAY_ART
	backdrop.modulate=Color(0.88,0.88,0.88,0.09)
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	model = MODEL.new()
	model.set("preview_effect_strength",0.38)
	model.set("glow_enabled",true)
	# Painted weapon layers may have negative relative z values; keep the
	# whole display model above the decorative backing.
	model.z_index=4
	stage.add_child(model)
	stage.resized.connect(_position_model)
	stage.gui_input.connect(_stage_input)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	MARKUP.style_body(info)
	info.add_theme_font_override("normal_font",MARKUP.body_font())
	info.add_theme_constant_override("line_separation",5)
	info.add_theme_color_override("default_color",Color("f4f0e9"))
	info.scroll_active=true
	info.meta_hover_started.connect(_on_skill_hover)
	info.meta_hover_ended.connect(_on_skill_exit)
	var right: VBoxContainer=VBoxContainer.new()
	right.custom_minimum_size=Vector2(400,350)
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	var page_tabs: HBoxContainer=HBoxContainer.new()
	right.add_child(page_tabs)
	page_tabs.hide()
	var details_page: Button=Button.new()
	details_page.text="Details"
	details_page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page_tabs.add_child(details_page)
	appearance_page=Button.new()
	appearance_page.text="Appearance"
	appearance_page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	appearance_page.toggle_mode=true
	appearance_page.tooltip_text="Admin effect testing · debug builds only"
	page_tabs.add_child(appearance_page)
	personalize_page=Button.new()
	personalize_page.text="Personalize"
	personalize_page.toggle_mode=true
	page_tabs.add_child(personalize_page)
	info.custom_minimum_size=Vector2(0,0)
	info.size_flags_vertical=Control.SIZE_EXPAND_FILL
	right.add_child(info)
	details_page.pressed.connect(func():
		appearance_page.set_pressed_no_signal(false)
		personalize_page.set_pressed_no_signal(false)
		_sync_appearance_page())
	appearance_page.toggled.connect(func(pressed: bool):
		if pressed:
			personalize_page.set_pressed_no_signal(false)
		_sync_appearance_page())
	personalize_page.toggled.connect(func(pressed: bool):
		if pressed:
			appearance_page.set_pressed_no_signal(false)
		_sync_appearance_page())
	var controls: HBoxContainer = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	layout.add_child(controls)
	motion_button = CheckButton.new()
	motion_button.text = "Motion preview"
	controls.add_child(motion_button)
	motion_button.hide()
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)
	options_menu = MenuButton.new()
	options_menu.text = "Options"
	var menu: PopupMenu = options_menu.get_popup()
	menu.add_check_item("Motion preview", 0)
	menu.add_item("Reset view", 1)
	menu.add_separator()
	menu.add_item("Copy look code", 2)
	menu.add_item("Copy roll", 3)
	menu.add_item("Copy collector card (offline)", 4)
	menu.add_separator()
	menu.add_item("Apply Iridescent skin", 5)
	menu.id_pressed.connect(_on_option_selected)
	controls.add_child(options_menu)
	options_menu.hide()
	controls.hide()
	status = Label.new()
	status.add_theme_font_size_override("font_size", 12)
	status.add_theme_color_override("font_color", Color("b1a5ba"))
	layout.add_child(status)
	status.hide()
	appearance_scroll=ScrollContainer.new()
	appearance_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	appearance_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(appearance_scroll)
	admin_host=VBoxContainer.new()
	admin_host.name="AdminEffectControls"
	admin_host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	appearance_scroll.add_child(admin_host)
	_install_admin_controls()
	personalize_scroll=ScrollContainer.new()
	personalize_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	personalize_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(personalize_scroll)
	appearance_host=VBoxContainer.new()
	appearance_host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	personalize_scroll.add_child(appearance_host)
	appearance_host.visibility_changed.connect(_sync_appearance_page)
	personalize_scroll.hide()
	appearance_scroll.hide()
	_layout_popup()
	hide()

func _layout_popup() -> void:
	if not is_instance_valid(popup_panel):
		return
	var natural: Vector2=popup_panel.get_combined_minimum_size().max(Vector2(940,540))
	var fit: Dictionary=POPUP_LAYOUT.centered_panel(size,natural)
	popup_panel.size=natural
	popup_panel.scale=Vector2.ONE*float(fit["scale"])
	popup_panel.position=fit["position"]

func _sync_appearance_page() -> void:
	if not is_instance_valid(appearance_host) or not is_instance_valid(appearance_page):
		return
	# Inspect is a single read-only view. Retain the old control objects for
	# callers that bind auxiliary inventory/debug hosts, but never show tabs.
	appearance_page.hide()
	personalize_page.hide()
	appearance_scroll.hide()
	personalize_scroll.hide()
	info.show()

func _admin_allowed() -> bool:
	return OS.is_debug_build() and _owns_inspected() and inspected.definition!=null and inspected.get_slot() not in ["none","hook"]

func open_item(value: GhostItemInstance) -> void:
	if value == null or value.definition == null:
		return
	inspected = value
	previous_palette=""
	appearance_page.set_pressed_no_signal(false)
	personalize_page.set_pressed_no_signal(false)
	_sync_appearance_page()
	model.call("set_item", value)
	heading.text = value.display_name()
	heading.tooltip_text=value.display_name()
	anomaly_title.hide() # Shared markup displays genuine Prismatic classification once.
	anomaly_title.tooltip_text = "Test appearance — genuine roll unchanged" if ROLL_CODE.debug_active(value) else ""
	heading.add_theme_color_override("font_color", value.quality_color().lerp(Color("f0ece5"),0.18))
	advanced_info = Input.is_key_pressed(KEY_ALT)
	_refresh_info()
	motion_button.disabled = false
	_sync_admin_controls()
	motion_button.set_pressed_no_signal(false)
	options_menu.get_popup().set_item_checked(options_menu.get_popup().get_item_index(0), false)
	model.set("glow_enabled", true)
	_reset_view()
	status.text=""
	status.hide()
	show()
	_layout_popup()
	_position_model()
	_refresh_rainbow_option()

func close_lens() -> void:
	_on_skill_exit(null)
	if is_instance_valid(palette_lab):
		palette_lab.hide()
	hide()
	inspected = null
	prestige_frame.call("bind",null,false)
	model.call("set_item", null)

func _owns_inspected() -> bool:
	return is_instance_valid(owned_inventory) and inspected!=null and (owned_inventory.contents.has(inspected) or owned_inventory.vault.has(inspected))

func _admin_heading(title: String) -> void:
	var label: Label=Label.new()
	label.text=title
	label.add_theme_font_size_override("font_size",13)
	label.add_theme_color_override("font_color",Color("d4b69b"))
	admin_host.add_child(label)

func _admin_group(title: String,field: String,labels: Array,values: Array) -> void:
	_admin_heading(title)
	var grid: GridContainer=GridContainer.new()
	grid.columns=3
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	admin_host.add_child(grid)
	var group: ButtonGroup=ButtonGroup.new()
	for i in range(labels.size()):
		var button: Button=Button.new()
		button.text=str(labels[i])
		button.toggle_mode=true
		button.button_group=group
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",12)
		var value: int=int(values[i])
		button.pressed.connect(_set_admin_choice.bind(field,value))
		grid.add_child(button)
		admin_controls.append({"field":field,"value":value,"button":button})

func _install_admin_controls() -> void:
	var note: Label=Label.new()
	note.text="ADMIN · TEMPORARY VISUAL PREVIEW\nChanges apply to supported item renderers. No saved rolls or stats change. Enable game FX to see glow."
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size",12)
	admin_host.add_child(note)
	_admin_group("Effect","debug_effect_category_v329",["Natural","Off"]+Array(PALETTE_ROLL.EFFECT_NAMES),[-1,0,1,2,3,4,5,6,7,8])
	_admin_heading("Palette · six pigments")
	var swatches: HBoxContainer=HBoxContainer.new()
	admin_host.add_child(swatches)
	for i in range(6):
		var dot: ColorRect=ColorRect.new()
		dot.custom_minimum_size=Vector2(22,16)
		dot.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		swatches.add_child(dot)
		palette_dots.append(dot)
	palette_readout=Label.new()
	palette_readout.add_theme_font_size_override("font_size",12)
	admin_host.add_child(palette_readout)
	var palette_actions: HBoxContainer=HBoxContainer.new()
	admin_host.add_child(palette_actions)
	random_palette=Button.new()
	random_palette.text="Random palette"
	random_palette.pressed.connect(_reroll_palette)
	palette_actions.add_child(random_palette)
	undo_palette=Button.new()
	undo_palette.text="Undo"
	undo_palette.pressed.connect(_undo_palette)
	palette_actions.add_child(undo_palette)
	custom_palette=Button.new()
	custom_palette.text="Edit six colors"
	custom_palette.pressed.connect(_open_palette_editor)
	palette_actions.add_child(custom_palette)
	var presets: HBoxContainer=HBoxContainer.new()
	admin_host.add_child(presets)
	for preset in [["Natural",""],["Moonblue","777777"],["Violet / blue","777888"],["Rose / gold","aa1333"]]:
		var button: Button=Button.new()
		button.text=str(preset[0])
		button.add_theme_font_size_override("font_size",12)
		button.pressed.connect(_apply_palette.bind(str(preset[1])))
		presets.add_child(button)
	_admin_group("Border","debug_lens_border_v329",["Natural","Subtle","Effect","Prismatic"],[-1,0,1,2])
	_admin_group("Color motion","debug_color_mode",["Natural","Static","Pulse","Drift","Iridescent","Phase","Moonwash","Prism"],[-1,0,1,2,3,4,5,6])
	_admin_group("Material / particle tier","debug_collector_tier",["Natural","Common","Uncommon","Rare","Exceptional","Legendary","Exalted","Godlike"],[-1,0,1,2,3,4,5,6])
	_admin_group("Surface · modular weapon art","debug_surface_mode",["Natural"]+Array(preload("res://scripts/living_metal_v187.gd").LABELS),[-1,0,1,2,3,4,5,6])
	admin_chrome=CheckButton.new()
	admin_chrome.text="Chrome finish"
	admin_chrome.toggled.connect(_set_admin_chrome)
	admin_host.add_child(admin_chrome)
	admin_reset=Button.new()
	admin_reset.text="Restore original appearance"
	admin_reset.pressed.connect(_reset_admin)
	admin_host.add_child(admin_reset)
	admin_status=Label.new()
	admin_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	admin_status.add_theme_font_size_override("font_size",12)
	admin_host.add_child(admin_status)

static func preview_tier(item: GhostItemInstance) -> int:
	# Legacy palette-lab API. Random palette now keeps the chosen border.
	return 2 if item!=null else 0

static func coherent_palette(identity: String) -> String:
	# Deliberate two- or three-color families, not six unrelated random hues.
	var themes: Array[String]=["77888b","aa1233","446667","bb0778","112aab","335bb0","77899b","66b077","223333","000bbb","aaa888","777777"]
	var digest: PackedByteArray=PALETTE_ROLL.digest(identity,"admin-coherent-palette")
	var source: String=themes[int(digest[0])%themes.size()]
	var offset: int=int(digest[1])%6
	return source.substr(offset)+source.substr(0,offset)

func _set_admin_choice(field: String,value: int) -> void:
	if not _admin_allowed():
		return
	match field:
		"debug_effect_category_v329":
			inspected.set_debug_effect_category(value)
		"debug_lens_border_v329":
			inspected.debug_lens_border_v329=clampi(value,-1,2)
			inspected.debug_border_tier=-1
		"debug_color_mode","debug_collector_tier","debug_surface_mode":
			inspected.set(field,value)
		_:
			return
	_refresh_palette(inspected)

func _apply_palette(code: String) -> void:
	if not _admin_allowed():
		return
	previous_palette=inspected.debug_palette_code
	inspected.set_admin_palette_v329(code)
	_refresh_palette(inspected)

func _reroll_palette() -> void:
	if not _admin_allowed():
		return
	var code: String=coherent_palette(GhostCosmeticRNGV152.fresh_uid())
	if code==inspected.debug_palette_code:
		code="77888b" if code!="77888b" else "aa1233"
	_apply_palette(code)

func _undo_palette() -> void:
	if not _admin_allowed():
		return
	var code: String=previous_palette
	previous_palette=inspected.debug_palette_code
	inspected.set_admin_palette_v329(code)
	_refresh_palette(inspected)

func _open_palette_editor() -> void:
	if not _admin_allowed():
		return
	previous_palette=inspected.debug_palette_code
	if not is_instance_valid(palette_lab):
		palette_lab=preload("res://scripts/ui/debug_item_lab.gd").new()
		add_child(palette_lab)
		palette_lab.connect("palette_applied",_refresh_palette)
	palette_lab.call("open_editor",owned_inventory,inspected,true)

func _set_admin_chrome(enabled: bool) -> void:
	if _admin_allowed() and inspected.set_debug_chrome_preview(enabled):
		_refresh_palette(inspected)

func _reset_admin() -> void:
	if not _admin_allowed():
		return
	inspected.clear_debug_appearance_v329()
	previous_palette=""
	_refresh_palette(inspected)

func _sync_admin_controls() -> void:
	if not _admin_allowed() or not is_instance_valid(admin_chrome):
		return
	for entry in admin_controls:
		var button: Button=entry["button"]
		var field: String=entry["field"]
		button.set_pressed_no_signal(int(inspected.get(field))==int(entry["value"]))
		button.disabled=field=="debug_surface_mode" and not bool(model.call("is_modular")) and inspected.get_slot()!="wand"
	admin_chrome.disabled=not inspected.supports_chrome_preview()
	admin_chrome.set_pressed_no_signal(inspected.has_debug_chrome_preview())
	var colors: Array[Color]=inspected.glow_gradient_colors()
	for i in range(6):
		palette_dots[i].color=colors[i] if i<colors.size() else Color.TRANSPARENT
	palette_readout.text="Temporary pigment selection" if inspected.has_debug_palette_preview() else "Original pigment selection"
	undo_palette.disabled=previous_palette==inspected.debug_palette_code
	admin_status.text="Temporary preview active · no save writes" if ROLL_CODE.debug_active(inspected) else "Original appearance · select any effect to test"

func _refresh_palette(value: GhostItemInstance) -> void:
	if not _admin_allowed() or value!=inspected:
		return
	owned_inventory.contents_changed.emit()
	owned_inventory.equipment_changed.emit()
	# The model sees presentation_key change and updates all physical paths.
	_refresh_info()
	model.call("set_item",value)
	_sync_admin_controls()
	status.text="Admin preview · original roll and stats unchanged" if ROLL_CODE.debug_active(value) else "Original appearance restored"

func _reset_view() -> void:
	angle = -0.35
	zoom = 1.0
	motion_time = 0.0
	_position_model()

func _position_model() -> void:
	if stage == null or model == null:
		return
	var factor: float=minf(stage.size.x,stage.size.y)/146.0*zoom
	var center: Vector2=Vector2.ZERO
	var bounds: Rect2=model.call("compact_art_bounds")
	if bounds.has_area():
		var turned: Rect2=Transform2D(angle,Vector2.ZERO)*bounds
		var available: Vector2=(stage.size-Vector2(34,34)).max(Vector2.ONE)
		factor=minf(available.x/maxf(1.0,turned.size.x),available.y/maxf(1.0,turned.size.y))*zoom
		center=turned.get_center()
	model.scale=Vector2.ONE*maxf(0.1,factor)
	model.rotation=angle
	model.position=stage.size*0.5-center*model.scale

func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		angle += event.relative.x * 0.012
		_position_model()
		stage.accept_event()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.89), 0.6, 2.5)
			_position_model()
			stage.accept_event()

func _process(delta: float) -> void:
	if not visible:
		return
	var alt: bool = Input.is_key_pressed(KEY_ALT)
	if not alt and not skill_hint.is_empty():
		_clear_skill_hint()
	if alt != advanced_info:
		advanced_info = alt
		_refresh_info()
	if alt and not hovered_skill_meta.is_empty() and skill_hint.is_empty():
		_on_skill_hover(hovered_skill_meta)
	if not motion_button.button_pressed:
		return
	motion_time += delta
	model.rotation = angle + sin(motion_time * 2.0) * 0.75

func _copy_code() -> void:
	if inspected == null:
		return
	var identity: String = inspected.cosmetic_uid if not inspected.cosmetic_uid.is_empty() else "legacy-%d" % inspected.visual_seed()
	DisplayServer.clipboard_set("GG1:%s:%s" % [inspected.definition.item_id, identity])
	status.text = "Base appearance seed copied · saved custom choices and stats not included"

func _copy_roll() -> void:
	if inspected == null:
		return
	var code: String = ROLL_CODE.share(inspected)
	if code.is_empty():
		status.text = "Roll Code unavailable for this item family"
		return
	DisplayServer.clipboard_set(code)
	status.text = "Genuine V1 roll copied · not verified ownership"

# Copies a human-readable offline showcase, not an owned item or minted seed.
func _copy_card() -> void:
	if inspected == null:
		return
	var card: String = SHARE_CARD.compose(inspected)
	if card.is_empty():
		status.text = "Collector card unavailable"
		return
	DisplayServer.clipboard_set(card)
	status.text = "Offline collector card copied · ownership is not verified"

func _refresh_info() -> void:
	if inspected == null:
		return
	prestige_frame.call("bind",inspected,true)
	info.text = MARKUP.item_info(inspected, advanced_info)
	info.scroll_to_line(0)

func _on_option_selected(id: int) -> void:
	match id:
		0:
			motion_button.set_pressed_no_signal(not motion_button.button_pressed)
			var menu: PopupMenu = options_menu.get_popup()
			menu.set_item_checked(menu.get_item_index(0), motion_button.button_pressed)
			if not motion_button.button_pressed:
				_position_model()
		1: _reset_view()
		2: _copy_code()
		3: _copy_roll()
		4: _copy_card()
		5: _apply_rainbow()

func _refresh_rainbow_option() -> void:
	var menu: PopupMenu = options_menu.get_popup()
	var index: int = menu.get_item_index(5)
	var count: int = int(owned_inventory.get("rainbow_balance")) if owned_inventory != null else 0
	var owned: bool = owned_inventory != null and inspected != null and (owned_inventory.contents.has(inspected) or owned_inventory.vault.has(inspected))
	var eligible: bool = owned and inspected.get_slot() in ["sword","wand"] and not inspected.rainbow_skin
	menu.set_item_text(index, "Iridescent skin applied" if inspected != null and inspected.rainbow_skin else "Apply Iridescent skin · 1 / %d" % count)
	menu.set_item_disabled(index, not eligible or count < 1)

func _apply_rainbow() -> void:
	if inspected == null or owned_inventory == null:
		return
	if owned_inventory.spend_rainbow(inspected):
		model.call("set_item", inspected)
		model.set("glow_enabled", true)
		_refresh_info()
		status.text = "Iridescent skin applied · stats and original seed unchanged"
	else:
		status.text = "Iridescent skin unavailable"
	_refresh_rainbow_option()

var skill_hint: String = ""
var previous_status: String = ""
var hovered_skill_meta: String = ""

func _on_skill_hover(meta: Variant) -> void:
	hovered_skill_meta = str(meta)
	if not Input.is_key_pressed(KEY_ALT):
		return
	var message: String = MARKUP.skill_hover_details(inspected, str(meta))
	if message.is_empty():
		return
	previous_status = status.text
	skill_hint = message
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = skill_hint
	status.show()

func _on_skill_exit(_meta: Variant) -> void:
	hovered_skill_meta = ""
	_clear_skill_hint()

func _clear_skill_hint() -> void:
	if not skill_hint.is_empty():
		status.text = previous_status
		status.hide()
		skill_hint = ""
