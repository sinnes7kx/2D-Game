extends Control
## Collector's Lens: modal inspection and explicitly selected appearance controls.
## Debug palette previews never modify saved rarity, stats or identity.
const UI = preload("res://scripts/gothic_ui_v273.gd")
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
var glow_button: CheckButton
var motion_button: CheckButton
var options_menu: MenuButton
var advanced_info: bool = false
var scythe_glow_choices: OptionButton
var palette_row: HBoxContainer
var palette_menu: OptionButton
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
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.04, 0.025, 0.055, 0.92)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(940, 540)
	center.add_child(panel)
	UI.apply(panel)
	panel.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("100d12"),Color("9a7953"),18))
	prestige_frame=FRAME.new()
	add_child(prestige_frame)
	prestige_frame.call("attach_frame",panel)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var eyebrow: Label = Label.new()
	eyebrow.text = "❦  COLLECTOR'S LENS"
	eyebrow.add_theme_color_override("font_color", Color("d5ad8c"))
	eyebrow.add_theme_font_size_override("font_size", 13)
	layout.add_child(eyebrow)
	heading = Label.new()
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_font_override("font", MARKUP.title_font())
	var header: HBoxContainer = HBoxContainer.new()
	layout.add_child(header)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(heading)
	anomaly_title = Label.new()
	anomaly_title.text = "Prismatic"
	anomaly_title.add_theme_font_size_override("font_size", 22)
	ANOMALY_TITLE.apply(anomaly_title, 3.0)
	layout.add_child(anomaly_title)
	anomaly_title.hide()
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(columns)
	var well: PanelContainer = PanelContainer.new()
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	well.add_theme_stylebox_override("panel",MATERIAL.plate(Color("100d13"),Color("73583f"),10,true))
	columns.add_child(well)
	stage = Control.new()
	stage.custom_minimum_size = Vector2(365, 350)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	well.add_child(stage)
	var backdrop: TextureRect=TextureRect.new()
	backdrop.name="EngravedRelicDisplay"
	backdrop.texture=MATERIAL.kit_texture("stone")
	backdrop.modulate=Color(0.72,0.68,0.74,0.36)
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_SCALE
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stage.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	model = MODEL.new()
	# Painted weapon layers may have negative relative z values; keep the
	# whole display model above the decorative backing.
	model.z_index=4
	stage.add_child(model)
	stage.resized.connect(_position_model)
	stage.gui_input.connect(_stage_input)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	MARKUP.style_body(info)
	info.meta_hover_started.connect(_on_skill_hover)
	info.meta_hover_ended.connect(_on_skill_exit)
	var right: VBoxContainer=VBoxContainer.new()
	right.custom_minimum_size=Vector2(440,350)
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	var page_tabs: HBoxContainer=HBoxContainer.new()
	right.add_child(page_tabs)
	var details_page: Button=Button.new()
	details_page.text="Details"
	details_page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page_tabs.add_child(details_page)
	appearance_page=Button.new()
	appearance_page.text="Appearance"
	appearance_page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	appearance_page.toggle_mode=true
	page_tabs.add_child(appearance_page)
	info.custom_minimum_size=Vector2(0,0)
	info.size_flags_vertical=Control.SIZE_EXPAND_FILL
	right.add_child(info)
	details_page.pressed.connect(func():
		appearance_page.set_pressed_no_signal(false)
		_sync_appearance_page())
	appearance_page.toggled.connect(func(_pressed: bool): _sync_appearance_page())
	var controls: HBoxContainer = HBoxContainer.new()
	controls.add_theme_constant_override("separation", 12)
	layout.add_child(controls)
	glow_button = CheckButton.new()
	glow_button.text = "Illumination"
	glow_button.button_pressed = true
	controls.add_child(glow_button)
	glow_button.toggled.connect(_toggle_glow)
	motion_button = CheckButton.new()
	motion_button.text = "Motion preview"
	controls.add_child(motion_button)
	motion_button.hide()
	var glow_row: HBoxContainer = HBoxContainer.new()
	glow_row.name = "ScytheGlowRowV211"
	layout.add_child(glow_row)
	var glow_caption: Label = Label.new()
	glow_caption.text = "WEAPON GLOW · SAVED STYLE"
	glow_caption.add_theme_font_size_override("font_size", 12)
	glow_row.add_child(glow_caption)
	scythe_glow_choices = OptionButton.new()
	scythe_glow_choices.name = "ScytheGlowPreviewV211"
	scythe_glow_choices.tooltip_text = "Choose Natural, Off or 70% glow; original seed unchanged"
	scythe_glow_choices.add_item("Natural (seeded)")
	scythe_glow_choices.add_item("Off")
	scythe_glow_choices.add_item("70% glow")
	scythe_glow_choices.item_selected.connect(_select_scythe_glow)
	glow_row.add_child(scythe_glow_choices)
	glow_row.hide()
	_install_palette_controls(layout)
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
	var close: Button = Button.new()
	close.text = "Close  ·  Esc"
	controls.add_child(close)
	close.pressed.connect(close_lens)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 12)
	status.add_theme_color_override("font_color", Color("b1a5ba"))
	layout.add_child(status)
	appearance_scroll=ScrollContainer.new()
	appearance_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	appearance_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(appearance_scroll)
	appearance_host=VBoxContainer.new()
	appearance_host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	appearance_scroll.add_child(appearance_host)
	appearance_host.visibility_changed.connect(_sync_appearance_page)
	appearance_scroll.hide()
	hide()

func _sync_appearance_page() -> void:
	if not is_instance_valid(appearance_host) or not is_instance_valid(appearance_page):
		return
	appearance_page.disabled=not appearance_host.visible
	var editing: bool=appearance_host.visible and appearance_page.button_pressed
	appearance_scroll.visible=editing
	info.visible=not editing

func open_item(value: GhostItemInstance) -> void:
	if value == null or value.definition == null:
		return
	inspected = value
	appearance_page.set_pressed_no_signal(false)
	_sync_appearance_page()
	model.call("set_item", value)
	heading.text = value.display_name()
	anomaly_title.hide() # Shared markup displays genuine Prismatic classification once.
	anomaly_title.tooltip_text = "Test appearance — genuine roll unchanged" if ROLL_CODE.debug_active(value) else ""
	heading.add_theme_color_override("font_color", value.quality_color())
	advanced_info = Input.is_key_pressed(KEY_ALT)
	_refresh_info()
	glow_button.disabled = false
	motion_button.disabled = false
	scythe_glow_choices.get_parent().visible = value.get_slot() in ["sword","wand"]
	palette_row.visible=OS.is_debug_build() and _owns_inspected() and value.get_slot()!="none"
	palette_menu.select(0)
	scythe_glow_choices.select(glow_choice_index(value.glow_level_override))
	scythe_glow_choices.disabled = owned_inventory == null or not (owned_inventory.contents.has(value) or owned_inventory.vault.has(value))
	glow_button.set_pressed_no_signal(true)
	motion_button.set_pressed_no_signal(false)
	options_menu.get_popup().set_item_checked(options_menu.get_popup().get_item_index(0), false)
	model.set("glow_enabled", true)
	_reset_view()
	show()
	_position_model()
	status.text = "Drag to rotate · Wheel to zoom · Alt + hover skill for details"
	_refresh_rainbow_option()
	if value.weapon_style() == "scythe":
		status.text = "Curved blade highlights · full-scythe glow %d%% · Natural keeps the original seed" % (SCYTHE_GLOW.rolled_level(value) * 10)

func close_lens() -> void:
	_on_skill_exit(null)
	if is_instance_valid(palette_lab):
		palette_lab.hide()
	hide()
	inspected = null
	prestige_frame.call("bind",null,false)
	model.call("set_item", null)

static func glow_choice_index(level: int) -> int:
	return 0 if level<0 else (1 if level==0 else 2)

func _select_scythe_glow(index: int) -> void:
	if inspected == null or inspected.get_slot() not in ["sword","wand"] or owned_inventory == null:
		return
	# Only an exact owned instance in backpack or vault can be personalized.
	if not (owned_inventory.contents.has(inspected) or owned_inventory.vault.has(inspected)):
		return
	var value: int = [-1,0,7][clampi(index,0,2)]
	var previous: int = inspected.glow_level_override
	inspected.glow_level_override = value
	if not owned_inventory.save_game():
		inspected.glow_level_override = previous
		scythe_glow_choices.select(glow_choice_index(previous))
		status.text = "Could not save glow · original appearance restored"
		return
	model.call("set_glow_preview_override", -1)
	model.queue_redraw()
	owned_inventory.contents_changed.emit()
	owned_inventory.equipment_changed.emit()
	var current: float = CHOICES.effect_scale(inspected)
	status.text = "Saved weapon glow · %d%% · original seed unchanged" % roundi(current*100.0)
	_refresh_info()

func _owns_inspected() -> bool:
	return is_instance_valid(owned_inventory) and inspected!=null and (owned_inventory.contents.has(inspected) or owned_inventory.vault.has(inspected))

func _install_palette_controls(layout: VBoxContainer) -> void:
	palette_row=HBoxContainer.new()
	palette_row.name="InspectPaletteWorkshop"
	layout.add_child(palette_row)
	var label: Label=Label.new()
	label.text="Palette preview · TEST ONLY"
	palette_row.add_child(label)
	var reroll: Button=Button.new()
	reroll.text="Reroll"
	reroll.focus_mode=Control.FOCUS_NONE
	reroll.pressed.connect(_reroll_palette)
	palette_row.add_child(reroll)
	palette_menu=OptionButton.new()
	for name_text in ["Palette…","Six blue · Prismatic","Three blue / three violet","Clear preview","Custom six-color palette…"]:
		palette_menu.add_item(name_text)
	palette_menu.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	palette_menu.item_selected.connect(_palette_selected)
	palette_row.add_child(palette_menu)
	palette_row.hide()

static func preview_tier(item: GhostItemInstance) -> int:
	# A test reroll must show light even on a naturally unlit item.
	return 2 if item!=null else 0

func _reroll_palette() -> void:
	if not OS.is_debug_build() or not _owns_inspected():
		return
	inspected.set_debug_palette_preview(PALETTE_ROLL.palette_code(GhostCosmeticRNGV152.fresh_uid()),preview_tier(inspected))
	_refresh_palette(inspected)

func _palette_selected(index: int) -> void:
	palette_menu.select(0)
	if not OS.is_debug_build() or not _owns_inspected() or index<=0:
		return
	match index:
		1: inspected.set_debug_palette_preview("777777",2)
		2: inspected.set_debug_palette_preview("777888",2)
		3: inspected.set_debug_palette_preview("")
		4:
			if not is_instance_valid(palette_lab):
				palette_lab=preload("res://scripts/ui/debug_item_lab.gd").new()
				add_child(palette_lab)
				palette_lab.connect("palette_applied",_refresh_palette)
			palette_lab.call("open_editor",owned_inventory,inspected)
			return
	_refresh_palette(inspected)

func _refresh_palette(value: GhostItemInstance) -> void:
	if not OS.is_debug_build() or value!=inspected or not _owns_inspected():
		return
	owned_inventory.contents_changed.emit()
	owned_inventory.equipment_changed.emit()
	# The model sees presentation_key change and updates all physical paths.
	_refresh_info()
	model.queue_redraw()
	status.text="Temporary palette · original roll unchanged" if value.has_debug_palette_preview() else "Original palette restored"

func _toggle_glow(active: bool) -> void:
	model.set("glow_enabled", active)
	model.queue_redraw()

func _reset_view() -> void:
	angle = -0.35
	zoom = 1.0
	motion_time = 0.0
	_position_model()

func _position_model() -> void:
	if stage == null or model == null:
		return
	model.position = stage.size * 0.5
	var factor: float = minf(stage.size.x, stage.size.y) / 146.0 * zoom
	model.scale = Vector2.ONE * maxf(0.5, factor)
	model.rotation = angle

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
		model.set("glow_enabled", glow_button.button_pressed)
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

func _on_skill_exit(_meta: Variant) -> void:
	hovered_skill_meta = ""
	_clear_skill_hint()

func _clear_skill_hint() -> void:
	if not skill_hint.is_empty():
		status.text = previous_status
		skill_hint = ""
