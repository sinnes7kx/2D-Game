extends PanelContainer
signal item_hovered(item: Variant, equipped: Variant)
signal item_hover_cleared
signal edit_eyes_requested(item: GhostItemInstance)
signal equipment_action_failed(message: String)
signal equipped_inspection_requested(item: GhostItemInstance)
## Nine equipment slots including the permanently bound Moonrose Hook; eight transferable slots (legacy wings key remains head accessories); sword and wand are mutually exclusive.
var inventory
@onready var slots: Control = $Layout/EquipmentSlots
@onready var summary: RichTextLabel = $Layout/Details
const UI = preload("res://scripts/gothic_ui_v273.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const SLOT_FRAME=preload("res://scripts/ui/prismatic_slot_frame.gd")
const PREVIEW = preload("res://scripts/equipment_preview_v1924.gd")
var live_preview: SubViewportContainer
var eye_edit_button: Button
var stats_toggle: Button
var stats_window: PanelContainer
var tools_toggle: Button
var tools_body: VBoxContainer
var tools_scroll: ScrollContainer
var tools_heading: Label
var tool_labels: Dictionary={}
var tool_buttons: Dictionary={}
var tool_materials: Label
const SLOT_NAMES = ["dress", "wings", "helm", "trinket", "charm", "wand", "sword", "companion", "hook"]

func _display_icon(item: Variant) -> Texture2D:
	if item == null or item.definition == null:
		return null
	# Keep the authored icon intact in equipment slots. The mythic badge stays
	# in the details UI instead of swapping the slot icon for a flipped texture.
	var source: Texture2D=preload("res://scripts/ui/weapon_icon_v357.gd").texture(item.definition)
	if source==null:
		return null
	var icon: AtlasTexture=AtlasTexture.new()
	icon.atlas=source
	icon.region=MATERIAL.icon_region(source)
	icon.filter_clip=true
	return icon


func _ready() -> void:
	UI.apply(self)
	var panel_ink: StyleBoxFlat=StyleBoxFlat.new()
	panel_ink.bg_color=Color("151218f5")
	panel_ink.border_color=Color("574a43")
	panel_ink.set_border_width_all(1)
	panel_ink.set_corner_radius_all(3)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		panel_ink.set_content_margin(side,8.0)
	add_theme_stylebox_override("panel",panel_ink)
	UI.title($Layout/Title)
	$Layout/Title.add_theme_font_size_override("font_size",18)
	# Minimal quiet equipment surface: no extra decorative frame overlay.

	visible = false
	_install_live_preview()
	_install_stats_toggle()
	_install_tools_menu()
	visibility_changed.connect(_close_auxiliary_if_hidden)
	for i in range(SLOT_NAMES.size()):
		var button: Button = slots.get_node(SLOT_NAMES[i].capitalize()) as Button
		button.add_theme_stylebox_override("normal",MATERIAL.slot_style(Color.WHITE,1.5))
		button.add_theme_stylebox_override("hover",MATERIAL.slot_style(Color("f3d9b8")))
		button.add_theme_stylebox_override("pressed",MATERIAL.slot_style(Color("d5b79b")))
		button.add_theme_stylebox_override("disabled",MATERIAL.slot_style(Color("a59a98")))
		button.focus_mode=Control.FOCUS_NONE
		button.text=""
		button.tooltip_text=empty_slot_hint(SLOT_NAMES[i])
		button.disabled=true
		button.gui_input.connect(_on_slot_input.bind(SLOT_NAMES[i]))
		button.mouse_entered.connect(_on_slot_hovered.bind(SLOT_NAMES[i]))
		button.mouse_exited.connect(_on_slot_hover_cleared)
		button.resized.connect(_resize_prismatic_slot.bind(button))
		if SLOT_NAMES[i]=="hook":
			var bound: Label=Label.new()
			bound.name="BoundMark"
			bound.text="BOUND"
			bound.mouse_filter=Control.MOUSE_FILTER_IGNORE
			bound.add_theme_font_size_override("font_size",10)
			bound.add_theme_color_override("font_color",Color("eadcc8"))
			bound.add_theme_color_override("font_shadow_color",Color("160e16"))
			bound.add_theme_constant_override("shadow_offset_y",1)
			bound.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			button.add_child(bound)
			bound.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			bound.offset_top=-15.0
			bound.offset_bottom=-2.0

# Empty slots stay visually silent, but retain contextual identification.
static func empty_slot_hint(key: String) -> String:
	match key:
		"wings": return "Head accessory"
		"helm": return "Tiara / Diadem"
		"trinket": return "Headgear"
		"charm": return "Ring / Charm"
		"companion": return "Familiar"
		"hook": return "Moonrose Hook · Bound"
		"sword": return "Weapon"
		_: return key.capitalize()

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
	if not inventory.contents_changed.is_connected(_refresh_tools):
		inventory.contents_changed.connect(_refresh_tools)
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
		button.text = ""
		button.tooltip_text = empty_slot_hint(key) if item==null else ""
		button.disabled = item == null
		button.modulate = Color.WHITE
		if key=="hook":
			button.modulate=inventory.hook_finish_color()
			button.tooltip_text="BOUND · "+inventory.hook_finish_name()+" · Click to open tools"
		SLOT_FRAME.bind(button,"PrismaticSlot",Rect2(Vector2(2,2),button.size-Vector2(4,4)),item)
		button.add_theme_stylebox_override("normal",MATERIAL.slot_style(Color.WHITE if item==null else Color.WHITE.lerp(item.quality_color(),0.20),2.0))
		# Full item details use the HUD's cursor-following tooltip. Prevent a
		# second Godot-native button tooltip from overlapping it.
		if item != null:
			var label: String = "Head Accessory" if key == "wings" else empty_slot_hint(key)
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
	_refresh_tools()

func _on_slot_input(event: InputEvent,slot: String) -> void:
	if inventory==null or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var item: GhostItemInstance = inventory.get_equipped(slot)
	if item == null:
		return
	if slot=="hook":
		if event.ctrl_pressed:
			equipment_action_failed.emit("MOONROSE HOOK IS PERMANENTLY BOUND")
		else:
			_open_tools(true)
		(slots.get_node("Hook") as Control).accept_event()
		return
	if event.ctrl_pressed:
		if not inventory.unequip(slot):
			equipment_action_failed.emit(inventory.last_add_failure)
	else:
		equipped_inspection_requested.emit(item)
	(slots.get_node(slot.capitalize()) as Control).accept_event()

func _on_slot_hovered(slot: String) -> void:
	if inventory == null:
		return
	var item: Variant = inventory.get_equipped(slot)
	if slot=="hook":
		# Native tooltip explains bound state and live finish control.
		item_hover_cleared.emit()
		return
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
	layout.add_theme_constant_override("separation", 4)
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
	stats_toggle.custom_minimum_size=Vector2(50,24)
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
	tools_heading=heading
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
	_set_appearance_expanded(false)
	custom_minimum_size.y=0.0
	$Layout/Subtitle.hide()
	stats_toggle.add_theme_font_size_override("font_size",12)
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


func _set_stats_expanded(expanded: bool) -> void:
	if is_instance_valid(tools_toggle):
		tools_toggle.set_pressed_no_signal(false)
		tools_scroll.hide()
		summary.show()
		tools_heading.text="Character statistics"
	stats_window.visible=expanded
	if expanded:
		refresh()
		_place_stats()

func _install_tools_menu() -> void:
	tools_toggle=Button.new()
	tools_toggle.name="BoundToolsToggle"
	tools_toggle.text="Tools"
	tools_toggle.toggle_mode=true
	tools_toggle.focus_mode=Control.FOCUS_NONE
	$Layout/EquipmentHeader.add_child(tools_toggle)
	tools_toggle.toggled.connect(_open_tools)
	tools_body=VBoxContainer.new()
	tools_body.name="BoundToolEquipment"
	tools_scroll=ScrollContainer.new()
	tools_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	tools_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	stats_window.get_child(0).add_child(tools_scroll)
	tools_scroll.add_child(tools_body)
	tools_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tool_materials=Label.new()
	tools_body.add_child(tool_materials)
	for key in ["lantern","hook"]:
		var well:=PanelContainer.new()
		well.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("1d1720"),Color("786045"),8))
		tools_body.add_child(well)
		var column:=VBoxContainer.new()
		well.add_child(column)
		var line:=HBoxContainer.new()
		column.add_child(line)
		var icon:=TextureRect.new()
		icon.name="LockedToolIcon"
		icon.texture=preload("res://assets/ui/reliquary/lantern.png") if key=="lantern" else preload("res://assets/ui/reliquary/rose_hook.png")
		icon.custom_minimum_size=Vector2(48,48)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.add_child(icon)
		var label:=Label.new()
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		line.add_child(label)
		tool_labels[key]=label
		var upgrade:=Button.new()
		upgrade.pressed.connect(_upgrade_tool.bind(key))
		column.add_child(upgrade)
		tool_buttons[key]=upgrade
	var finish:=Button.new()
	finish.text="Change hook finish"
	finish.pressed.connect(func():
		if inventory!=null and not inventory.cycle_hook_finish():
			equipment_action_failed.emit(inventory.last_add_failure)
	)
	tools_body.add_child(finish)
	tools_scroll.hide()

func _open_tools(expanded: bool) -> void:
	stats_toggle.set_pressed_no_signal(false)
	tools_toggle.set_pressed_no_signal(expanded)
	stats_window.visible=expanded
	summary.visible=not expanded
	tools_scroll.visible=expanded
	tools_heading.text="Bound equipment" if expanded else "Character statistics"
	if expanded:
		_refresh_tools()
		_place_stats()

func _refresh_tools() -> void:
	if inventory==null or not is_instance_valid(tools_body):
		return
	tool_materials.text="Crafting materials: %d iron · %d ash"%[inventory.iron_v340,inventory.ash_v340]
	(tool_labels["lantern"] as Label).text="LANTERN · BOUND · Rank %d/3\nLight radius: %.0f units"%[inventory.lantern_rank,inventory.lantern_diameter()*0.5]
	var reach: float=450.0*(1.0+inventory.get_stat_total("hook_range_pct")/100.0)
	var pull: float=520.0*(1.0+inventory.get_stat_total("hook_pull_pct")/100.0)
	(tool_labels["hook"] as Label).text="MOONROSE HOOK · BOUND · Rank %d/3\nReach: %.0f · Reel speed: %.0f/s\n%s"%[inventory.hook_rank,reach,pull,inventory.hook_finish_name()]
	for key in tool_buttons:
		var button: Button=tool_buttons[key]
		var cost: Vector2i=inventory.tool_upgrade_cost(key)
		button.text="Fully upgraded" if cost==Vector2i.ZERO else "Upgrade · %d iron + %d ash"%[cost.x,cost.y]
		button.disabled=cost==Vector2i.ZERO or inventory.iron_v340<cost.x or inventory.ash_v340<cost.y

func _upgrade_tool(key: String) -> void:
	if inventory==null or not inventory.upgrade_bound_tool(key):
		equipment_action_failed.emit("UPGRADE UNAVAILABLE · TOOL UNCHANGED")
	_refresh_tools()

func _place_stats() -> void:
	if not is_instance_valid(stats_window) or not stats_window.visible:
		return
	var transform: Transform2D=slots.get_global_transform_with_canvas()
	var screen: Vector2=get_viewport_rect().size
	var scale_x: float=maxf(0.01,transform.x.length())
	var scale_y: float=maxf(0.01,transform.y.length())
	var anchor: Button=tools_toggle if is_instance_valid(tools_toggle) and tools_toggle.button_pressed else stats_toggle
	var button_transform: Transform2D=anchor.get_global_transform_with_canvas()
	var below: Vector2=button_transform*Vector2(0,anchor.size.y+6.0)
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
