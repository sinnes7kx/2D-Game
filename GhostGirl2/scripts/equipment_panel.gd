extends PanelContainer
signal item_hovered(item: Variant, equipped: Variant)
signal item_hover_cleared
signal edit_eyes_requested(item: GhostItemInstance)
## Eight equipment slots (legacy wings key remains head accessories); sword and wand are mutually exclusive.
var inventory
@onready var slots: Control = $Layout/EquipmentSlots
@onready var summary: RichTextLabel = $Layout/Details
const UI = preload("res://scripts/gothic_ui_v273.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const SLOT_FRAME=preload("res://scripts/ui/prismatic_slot_frame.gd")
const PREVIEW = preload("res://scripts/equipment_preview_v1924.gd")
const FX_SETTING = preload("res://scripts/fx_intensity_v1924.gd")
var live_preview: SubViewportContainer
var fx_value: Label
var fx_slider: HSlider
var eye_edit_button: Button
var stats_toggle: Button
var stats_window: PanelContainer
var appearance_toggle: Button
const SLOT_NAMES = ["dress", "wings", "helm", "trinket", "charm", "wand", "sword", "companion"]

func _display_icon(item: Variant) -> Texture2D:
	if item == null or item.definition == null or item.definition.icon == null:
		return null
	# Keep the authored icon intact in equipment slots. The mythic badge stays
	# in the details UI instead of swapping the slot icon for a flipped texture.
	return item.definition.icon


func _ready() -> void:
	UI.apply(self)
	UI.title($Layout/Title)
	var trim: Control = preload("res://scripts/gothic_frame_v241.gd").new()
	trim.name = "GothicEngraving"
	trim.top_level = true
	add_child(trim)
	trim.global_position = global_position
	trim.size = size
	resized.connect(func() -> void: trim.size = size)
	item_rect_changed.connect(func() -> void: trim.global_position = global_position)
	visible = false
	_install_live_preview()
	_install_stats_toggle()
	visibility_changed.connect(_close_auxiliary_if_hidden)
	for i in range(SLOT_NAMES.size()):
		var button: Button = slots.get_node(SLOT_NAMES[i].capitalize()) as Button
		button.add_theme_stylebox_override("normal",MATERIAL.slot_style())
		button.add_theme_stylebox_override("hover",MATERIAL.slot_style(Color("f3d9b8")))
		button.add_theme_stylebox_override("pressed",MATERIAL.slot_style(Color("d5b79b")))
		button.add_theme_stylebox_override("disabled",MATERIAL.slot_style(Color("a59a98")))
		button.focus_mode=Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",15 if SLOT_NAMES[i]=="wings" else 17)
		button.pressed.connect(_on_slot_pressed.bind(SLOT_NAMES[i]))
		button.mouse_entered.connect(_on_slot_hovered.bind(SLOT_NAMES[i]))
		button.mouse_exited.connect(_on_slot_hover_cleared)
		# A real enamel palette chip for equipped equipment, independent from rarity.
		var swatch: ColorRect = ColorRect.new()
		swatch.name = "PaletteSwatch"
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.anchor_left = 1.0
		swatch.anchor_right = 1.0
		swatch.anchor_top = 1.0
		swatch.anchor_bottom = 1.0
		swatch.offset_left = -17.0
		swatch.offset_right = -7.0
		swatch.offset_top = -17.0
		swatch.offset_bottom = -7.0
		swatch.visible = false
		button.add_child(swatch)
		button.resized.connect(_resize_prismatic_slot.bind(button))

func _resize_prismatic_slot(button: Button) -> void:
	var frame: ColorRect=button.get_node_or_null("PrismaticSlot") as ColorRect
	if not is_instance_valid(frame):
		return
	frame.size=(button.size-Vector2(4,4)).max(Vector2.ONE)
	var mat: ShaderMaterial=frame.material as ShaderMaterial
	if mat!=null:
		mat.set_shader_parameter("slot_size",frame.size)

func bind_inventory(value: Node, preview_frames: SpriteFrames = null) -> void:
	inventory = value
	live_preview.call("bind_inventory", value, preview_frames)
	if not inventory.equipment_changed.is_connected(refresh):
		inventory.equipment_changed.connect(refresh)
	refresh()

func toggle() -> void:
	visible = not visible
	if visible:
		refresh()

func refresh() -> void:
	if inventory == null or not is_node_ready():
		return
	live_preview.call("refresh")
	if is_instance_valid(eye_edit_button):
		var eyes: GhostItemInstance = inventory.get_equipped("wings")
		eye_edit_button.visible = false
	var active: Array[String] = []
	for i in range(SLOT_NAMES.size()):
		var key: String = SLOT_NAMES[i]
		var button: Button = slots.get_node(SLOT_NAMES[i].capitalize()) as Button
		var item: Variant = inventory.get_equipped(key)
		button.icon = _display_icon(item) if item != null and item.definition != null else null
		button.text = ("HEAD ACCESSORY" if key == "wings" else ("FAMILIAR" if key=="companion" else key.to_upper())) if item == null else ""
		button.tooltip_text = ""
		button.disabled = item == null
		button.modulate = Color.WHITE
		SLOT_FRAME.bind(button,"PrismaticSlot",Rect2(Vector2(2,2),button.size-Vector2(4,4)),item)
		button.add_theme_stylebox_override("normal",MATERIAL.slot_style(Color.WHITE if item==null else Color.WHITE.lerp(item.quality_color(),0.20)))
		# Full item details use the HUD's cursor-following tooltip. Prevent a
		# second Godot-native button tooltip from overlapping it.
		var swatch: ColorRect = button.get_node_or_null("PaletteSwatch") as ColorRect
		if swatch != null:
			swatch.visible = item != null
			if item != null:
				swatch.color = item.palette_color()
		if item != null:
			var label: String = "Head Accessory" if key == "wings" else ("Tiara / Diadem" if key == "helm" else key.capitalize())
			active.append("%s: %s  ·  %s" % [label, item.display_name(), item.quality.capitalize()])
	var totals: Array[String] = []
	var keys: Dictionary={}
	for stat in ["vitality_pct","melee_power_pct","spell_power_pct","attack_speed_pct","find_bonus_pct","move_speed_pct","stamina_efficiency_pct","stamina_recovery_pct","hook_range_pct","hook_pull_pct","heavy_power_pct","counter_damage_pct","cast_speed_pct","poise_power_pct"]:
		keys[stat]=true
	for slot in SLOT_NAMES:
		var equipped: GhostItemInstance=inventory.get_equipped(slot)
		if equipped!=null:
			for stat in equipped.all_stats():
				keys[stat]=true
	var ordered: Array=keys.keys()
	ordered.sort()
	for stat in ordered:
		var value: float = inventory.get_stat_total(stat)
		if absf(value) >= 0.05:
			totals.append("%+.1f%% %s" % [value, GhostPaletteLibrary.stat_label(str(stat))])
	summary.bbcode_enabled = true
	var lines: Array[String] = ["[font_size=15][color=#e6c59b]CHARACTER BONUSES[/color][/font_size]"]
	var actor: Node=get_tree().get_first_node_in_group("ghost_girl_player")
	if is_instance_valid(actor) and actor.has_method("maximum_health"):
		lines.append("Maximum health: %d"%roundi(float(actor.call("maximum_health"))))
	var weapon: GhostItemInstance=inventory.get_equipped("sword")
	if weapon!=null:
		lines.append("Weapon damage: %.1f"%weapon.weapon_damage())
	for bonus in totals:
		lines.append("[font_size=16][color=#b4d2ff]%s[/color][/font_size]" % bonus)
	if totals.is_empty():
		lines.append("[color=#998f9f]No bonuses yet[/color]")
	# Equipped relic names already appear in the visible slots and hover details.
	summary.text = "\n".join(lines)

func _on_slot_pressed(slot: String) -> void:
	inventory.unequip(slot)

func _on_slot_hovered(slot: String) -> void:
	if inventory == null:
		return
	var item: Variant = inventory.get_equipped(slot)
	if item != null:
		item_hovered.emit(item, null)
	else:
		item_hover_cleared.emit()

func _on_slot_hover_cleared() -> void:
	item_hover_cleared.emit()

const SKIN_V246 = preload("res://scripts/rose_nocturne_skin_v246.gd")

func _install_live_preview() -> void:
	var doll: TextureRect = slots.get_node("Doll")
	live_preview = PREVIEW.new()
	live_preview.name = "LiveEquipmentPreview"
	live_preview.position = doll.position
	live_preview.size = doll.size
	live_preview.mouse_filter = Control.MOUSE_FILTER_STOP
	live_preview.tooltip_text = "Wheel to zoom · Drag to pan · Double-click to reset"
	slots.add_child(live_preview)
	slots.move_child(live_preview, doll.get_index())
	doll.hide()
	var layout: VBoxContainer = $Layout
	layout.add_theme_constant_override("separation", 7)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "PreviewControls"
	layout.add_child(row)
	layout.move_child(row, $Layout/FooterTitle.get_index())
	var direction: OptionButton = OptionButton.new()
	direction.name = "Facing"
	for face in ["Front", "Right", "Back", "Left", "Front-right", "Back-right", "Back-left", "Front-left"]:
		direction.add_item(face)
	direction.tooltip_text = "Eight headings; diagonal original-skin unarmed artwork when installed. Equipped weapons retain their validated cardinal poses."
	direction.item_selected.connect(func(i: int) -> void: live_preview.call("set_direction", i))
	row.add_child(direction)
	var fx_label: Label = Label.new()
	fx_label.text = "FX"
	fx_label.tooltip_text = "Held weapon glow and animated material intensity (session only)"
	row.add_child(fx_label)
	fx_slider = HSlider.new()
	fx_slider.name = "FXIntensity"
	fx_slider.min_value = 0.0
	fx_slider.max_value = 2.0
	fx_slider.step = 0.05
	fx_slider.value = FX_SETTING.intensity
	fx_slider.custom_minimum_size.x = 90
	fx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fx_slider.tooltip_text = "0% hides adjustable light, 100% original strength, 200% stronger"
	row.add_child(fx_slider)
	fx_value = Label.new()
	fx_value.custom_minimum_size.x = 43
	fx_value.text = "%d%%" % roundi(FX_SETTING.intensity * 100.0)
	row.add_child(fx_value)
	fx_slider.value_changed.connect(_set_fx_intensity)
	var reset: Button = Button.new()
	reset.text = "Reset"
	reset.tooltip_text = "Restore 200% effects intensity"
	reset.pressed.connect(func() -> void: fx_slider.value = FX_SETTING.DEFAULT_INTENSITY)
	row.add_child(reset)
	var zoom_reset: Button = Button.new()
	zoom_reset.text = "1×"
	zoom_reset.tooltip_text = "Reset character preview zoom"
	zoom_reset.pressed.connect(func() -> void: live_preview.call("reset_preview_zoom"))
	row.add_child(zoom_reset)
	var skin_row: HBoxContainer = HBoxContainer.new()
	skin_row.name = "SkinControls"
	layout.add_child(skin_row)
	layout.move_child(skin_row, row.get_index() + 1)
	var skin_label: Label = Label.new()
	skin_label.text = "Skin"
	skin_row.add_child(skin_label)
	var skin_choice: OptionButton = OptionButton.new()
	skin_choice.name = "CharacterSkin"
	skin_choice.add_item("Original", SKIN_V246.ORIGINAL)
	skin_choice.add_item("Rose Nocturne", SKIN_V246.NOCTURNE)
	skin_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_choice.set_item_disabled(1, not SKIN_V246.available())
	skin_choice.tooltip_text = "Rose Nocturne: alternate unarmed locomotion artwork. Original poses for equipped weapons and unsupported actions." if SKIN_V246.available() else "Install the optional Rose Nocturne atlas in assets/ghost/skins/ first."
	skin_choice.select(SKIN_V246.current())
	skin_choice.item_selected.connect(func(index: int) -> void:
		if not SKIN_V246.choose(index):
			skin_choice.select(SKIN_V246.current())
		live_preview.call("refresh")
	)
	skin_row.add_child(skin_choice)
	eye_edit_button = Button.new()
	eye_edit_button.name = "EditEyesV215"
	eye_edit_button.text = "Edit eyes"
	eye_edit_button.tooltip_text = "Open eye shape and color editor for equipped luminous eyes"
	eye_edit_button.visible = false
	eye_edit_button.pressed.connect(_edit_equipped_eyes)
	layout.add_child(eye_edit_button)
	layout.move_child(eye_edit_button, row.get_index() + 1)

func _edit_equipped_eyes() -> void:
	if inventory == null:
		return
	var eyes: GhostItemInstance = inventory.get_equipped("wings")
	if eyes != null and eyes.definition != null and str(eyes.definition.item_id) == "v202_luminous_eyes":
		edit_eyes_requested.emit(eyes)

func _set_fx_intensity(value: float) -> void:
	FX_SETTING.set_intensity(value)
	fx_value.text = "%d%%" % roundi(FX_SETTING.intensity * 100.0)
	live_preview.call("refresh")

func _install_stats_toggle() -> void:
	var layout: VBoxContainer = $Layout
	$Layout/FooterTitle.hide()
	$Layout/Help.hide()
	stats_toggle = Button.new()
	stats_toggle.name="EquipmentStatsToggle"
	stats_toggle.toggle_mode=true
	stats_toggle.focus_mode=Control.FOCUS_NONE
	stats_toggle.text="Stats"
	stats_toggle.tooltip_text="Character statistics"
	var title: Label=$Layout/Title
	var header_row: HBoxContainer=HBoxContainer.new()
	header_row.name="EquipmentHeader"
	layout.add_child(header_row)
	layout.move_child(header_row,0)
	stats_toggle.custom_minimum_size=Vector2(122,38)
	header_row.add_child(stats_toggle)
	title.reparent(header_row,false)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stats_toggle.toggled.connect(_set_stats_expanded)
	stats_window=PanelContainer.new()
	stats_window.name="CharacterStatsWindow"
	stats_window.z_index=65
	stats_window.custom_minimum_size=Vector2(320,390)
	stats_window.size=Vector2(320,390)
	stats_window.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("100d12"),Color("9a7953"),12))
	slots.add_child(stats_window)
	var stack: VBoxContainer=VBoxContainer.new()
	stats_window.add_child(stack)
	var header: HBoxContainer=HBoxContainer.new()
	stack.add_child(header)
	var heading: Label=Label.new()
	heading.text="Character statistics"
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	UI.title(heading)
	header.add_child(heading)
	var close: Button=Button.new()
	close.text="×"
	close.focus_mode=Control.FOCUS_NONE
	close.pressed.connect(func():
		stats_toggle.set_pressed_no_signal(false)
		_set_stats_expanded(false)
	)
	header.add_child(close)
	summary.reparent(stack,false)
	summary.custom_minimum_size=Vector2.ZERO
	summary.fit_content=false
	summary.scroll_active=true
	summary.size_flags_vertical=Control.SIZE_EXPAND_FILL
	summary.show()
	stats_window.hide()
	appearance_toggle=Button.new()
	appearance_toggle.text="Appearance"
	appearance_toggle.toggle_mode=true
	appearance_toggle.focus_mode=Control.FOCUS_NONE
	appearance_toggle.custom_minimum_size=Vector2(150,38)
	header_row.add_child(appearance_toggle)
	appearance_toggle.toggled.connect(_set_appearance_expanded)
	_set_appearance_expanded(false)
	custom_minimum_size.y=0.0
	$Layout/Subtitle.hide()
	stats_toggle.add_theme_font_size_override("font_size",18)
	appearance_toggle.add_theme_font_size_override("font_size",18)
	item_rect_changed.connect(_place_stats)
	slots.resized.connect(_place_stats)

func _set_appearance_expanded(expanded: bool) -> void:
	$Layout/PreviewControls.visible=expanded
	$Layout/SkinControls.visible=expanded

func _close_auxiliary_if_hidden() -> void:
	if not visible:
		if is_instance_valid(stats_toggle):
			stats_toggle.set_pressed_no_signal(false)
			_set_stats_expanded(false)
		if is_instance_valid(appearance_toggle):
			appearance_toggle.set_pressed_no_signal(false)
			_set_appearance_expanded(false)

func _set_stats_expanded(expanded: bool) -> void:
	stats_window.visible=expanded
	if expanded:
		refresh()
		_place_stats()

func _place_stats() -> void:
	if not is_instance_valid(stats_window) or not stats_window.visible:
		return
	var transform: Transform2D=slots.get_global_transform_with_canvas()
	var screen: Vector2=get_viewport_rect().size
	var scale_x: float=maxf(0.01,transform.x.length())
	var scale_y: float=maxf(0.01,transform.y.length())
	var button_transform: Transform2D=stats_toggle.get_global_transform_with_canvas()
	var below: Vector2=button_transform*Vector2(0,stats_toggle.size.y+6.0)
	var width: float=minf(420.0,(screen.x-20.0)/scale_x)
	var height: float=minf(540.0,maxf(120.0,screen.y-below.y-12.0)/scale_y)
	stats_window.custom_minimum_size=Vector2(width,height)
	stats_window.size=Vector2(width,height)
	# Align directly below Stats rather than opening a detached window.
	var desired: Vector2=below
	desired=desired.clamp(Vector2(10,10),(screen-Vector2(width*scale_x,height*scale_y)-Vector2(10,10)).max(Vector2(10,10)))
	stats_window.position=transform.affine_inverse()*desired

func owns_stats_point(point: Vector2) -> bool:
	return is_instance_valid(stats_window) and stats_window.is_visible_in_tree() and Rect2(Vector2.ZERO,stats_window.size).has_point(stats_window.get_global_transform_with_canvas().affine_inverse()*point)
