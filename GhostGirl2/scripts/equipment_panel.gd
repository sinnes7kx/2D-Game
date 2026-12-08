extends PanelContainer
signal item_hovered(item: Variant, equipped: Variant)
signal item_hover_cleared
signal edit_eyes_requested(item: GhostItemInstance)
signal equipment_action_failed(message: String)
signal equipped_inspection_requested(item: GhostItemInstance)
## Eight transferable equipment slots plus two permanent tools. Sword and wand remain mutually exclusive.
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
var tools_body: VBoxContainer
var tool_labels: Dictionary[String,Label]={}
var tool_buttons: Dictionary[String,Button]={}
var finish_button: Button
const LANTERN_ICON: Texture2D=preload("res://assets/ui/reliquary/lantern.png")
const BOUND_COLOR: Color=Color("ad8fc5")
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
	add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("242027"),Color("b3a5b0"),12))
	UI.frame(self)
	UI.title($Layout/Title)
	$Layout/Title.add_theme_font_size_override("font_size",18)
	# Minimal quiet equipment surface: no extra decorative frame overlay.

	visible = false
	_install_live_preview()
	_install_stats_toggle()
	_install_inline_tools()
	visibility_changed.connect(_close_auxiliary_if_hidden)
	for i in range(SLOT_NAMES.size()):
		var button: Button = slots.get_node(SLOT_NAMES[i].capitalize()) as Button
		button.add_theme_stylebox_override("normal",MATERIAL.slot_style(Color.WHITE,1.5))
		button.add_theme_stylebox_override("hover",MATERIAL.slot_style(Color("e7d0da")))
		button.add_theme_stylebox_override("pressed",MATERIAL.slot_style(Color("c2a8b5")))
		button.add_theme_stylebox_override("disabled",MATERIAL.slot_style(Color("c2b9c0")))
		button.focus_mode=Control.FOCUS_NONE
		button.text=""
		button.tooltip_text=empty_slot_hint(SLOT_NAMES[i])
		button.disabled=true
		button.gui_input.connect(_on_slot_input.bind(SLOT_NAMES[i]))
		button.mouse_entered.connect(_on_slot_hovered.bind(SLOT_NAMES[i]))
		button.mouse_exited.connect(_on_slot_hover_cleared)
		button.resized.connect(_resize_prismatic_slot.bind(button))
		if SLOT_NAMES[i]=="hook":
			_style_bound_slot(button)
	var lantern: Button=slots.get_node("Lantern")
	lantern.icon=LANTERN_ICON
	lantern.text=""
	lantern.focus_mode=Control.FOCUS_NONE
	lantern.tooltip_text="Permanent lantern"
	lantern.mouse_entered.connect(_on_slot_hover_cleared)
	lantern.gui_input.connect(_on_slot_input.bind("lantern"))
	_style_bound_slot(lantern)

func _style_bound_slot(button: Button) -> void:
	for state in ["normal","hover","pressed","disabled"]:
		var frame: StyleBoxFlat=StyleBoxFlat.new()
		frame.bg_color=Color("211b2b")
		frame.border_color=BOUND_COLOR if state!="hover" else Color("e4cbe9")
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(3)
		frame.shadow_color=Color("60497455")
		frame.shadow_size=2
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			frame.set_content_margin(side,3.0)
		button.add_theme_stylebox_override(state,frame)
	var bound: Label=Label.new()
	bound.name="BoundMark"
	bound.text="BOUND"
	bound.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bound.add_theme_font_size_override("font_size",9)
	bound.add_theme_color_override("font_color",Color("eddbf6"))
	bound.add_theme_color_override("font_shadow_color",Color("160e16"))
	bound.add_theme_constant_override("shadow_offset_y",1)
	bound.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(bound)
	bound.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bound.offset_top=-13.0
	bound.offset_bottom=-1.0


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
			button.tooltip_text="Permanent Moonrose Hook · "+inventory.hook_finish_name()+" · Right-click to change finish"
		else:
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
			totals.append("[cell]%s[/cell][cell][right][color=#e4c5d0]%+.1f%%[/color][/right][/cell]" % [GhostPaletteLibrary.stat_label(str(stat)),value])
	summary.bbcode_enabled = true
	var lines: Array[String] = ["[font_size=15][color=#d9bfc9]CHARACTER BONUSES[/color][/font_size]"]
	lines.append("Level %d · Vigil set %d/4"%[inventory.character_level(),mini(4,inventory.equipped_set_count())])
	var actor: Node=get_tree().get_first_node_in_group("ghost_girl_player")
	if is_instance_valid(actor) and actor.has_method("maximum_health"):
		lines.append("Maximum health: %d"%roundi(float(actor.call("maximum_health"))))
	var weapon: GhostItemInstance=inventory.get_equipped("sword")
	if weapon!=null:
		lines.append("Weapon damage: %.1f"%weapon.weapon_damage())
	if not totals.is_empty():
		lines.append("\n[table=2]"+"".join(totals)+"[/table]")
	if totals.is_empty():
		lines.append("[color=#b8aab4]No bonuses yet[/color]")
	# Equipped relic names already appear in the visible slots and hover details.
	summary.text = "\n".join(lines)
	_refresh_tools()

func _on_slot_input(event: InputEvent,slot: String) -> void:
	if inventory==null or not event is InputEventMouseButton or not event.pressed:
		return
	if slot in ["hook","lantern"]:
		if event.button_index==MOUSE_BUTTON_LEFT and event.ctrl_pressed:
			equipment_action_failed.emit("TOOL IS PERMANENTLY BOUND")
		elif slot=="hook" and event.button_index==MOUSE_BUTTON_RIGHT:
			_cycle_hook_finish()
		(slots.get_node(slot.capitalize()) as Control).accept_event()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var item: GhostItemInstance=inventory.get_equipped(slot)
	if item==null:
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
	zoom_reset.text = "Reset"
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
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var title_balance: Control=Control.new()
	title_balance.custom_minimum_size.x=50.0
	header_row.add_child(title_balance)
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
	var balance: Control=Control.new()
	balance.custom_minimum_size.x=30.0
	header.add_child(balance)
	var heading: Label=Label.new()
	heading.text="Character statistics"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	UI.title(heading)
	header.add_child(heading)
	var close: Button=Button.new()
	UI.style_close(close)
	close.pressed.connect(func():
		stats_toggle.set_pressed_no_signal(false)
		_set_stats_expanded(false)
	)
	header.add_child(close)
	UI.frame(stats_window)
	summary.reparent(stack,false)
	summary.add_theme_color_override("default_color",Color("f0eaed"))
	summary.add_theme_constant_override("line_separation",5)
	summary.add_theme_font_size_override("normal_font_size",15)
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
	stats_window.visible=expanded
	if expanded:
		refresh()
		_place_stats()

# Compact, always-visible controls belong to the equipment layout, not the
# floating character statistics panel.
func _install_inline_tools() -> void:
	tools_body=VBoxContainer.new()
	tools_body.name="BoundToolEquipment"
	tools_body.add_theme_constant_override("separation",2)
	$Layout.add_child(tools_body)
	$Layout.move_child(tools_body,slots.get_index()+1)
	for key in ["lantern","hook"]:
		var row: HBoxContainer=HBoxContainer.new()
		row.add_theme_constant_override("separation",4)
		tools_body.add_child(row)
		var label: Label=Label.new()
		label.add_theme_font_size_override("font_size",11)
		label.add_theme_color_override("font_color",Color("eee7eb"))
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(label)
		tool_labels[key]=label
		var upgrade: Button=Button.new()
		upgrade.custom_minimum_size=Vector2(32,22)
		upgrade.add_theme_font_size_override("font_size",11)
		upgrade.focus_mode=Control.FOCUS_NONE
		upgrade.pressed.connect(_upgrade_tool.bind(key))
		row.add_child(upgrade)
		tool_buttons[key]=upgrade
	finish_button=Button.new()
	finish_button.add_theme_font_size_override("font_size",11)
	finish_button.custom_minimum_size=Vector2(0,22)
	finish_button.focus_mode=Control.FOCUS_NONE
	finish_button.pressed.connect(_cycle_hook_finish)
	tools_body.add_child(finish_button)

func _cycle_hook_finish() -> void:
	if inventory!=null and not inventory.cycle_hook_finish():
		equipment_action_failed.emit(inventory.last_add_failure)
	_refresh_tools()

func _refresh_tools() -> void:
	if inventory==null or not is_instance_valid(tools_body):
		return
	var radius: float=inventory.lantern_diameter()*0.5
	var reach: float=450.0*(1.0+inventory.get_stat_total("hook_range_pct")/100.0)
	var pull: float=520.0*(1.0+inventory.get_stat_total("hook_pull_pct")/100.0)
	tool_labels["lantern"].text="Lantern %d/3 · %.0f radius"%[inventory.lantern_rank,radius]
	tool_labels["hook"].text="Hook %d/3 · %.0f / %.0f/s"%[inventory.hook_rank,reach,pull]
	tool_labels["hook"].tooltip_text="Hook reach / reel speed"
	for key in tool_buttons:
		var button: Button=tool_buttons[key]
		var maxed: bool=inventory.tool_rank(key)>=3
		button.text="Max" if maxed else "+"
		button.tooltip_text="Fully upgraded" if maxed else "Upgrade "+key+" (free)"
		button.disabled=not inventory.can_upgrade_bound_tool(key)
	finish_button.text="Finish: "+inventory.hook_finish_name()+"  ↻"
	var lantern: Button=slots.get_node("Lantern")
	lantern.tooltip_text="Permanent lantern · %.0f radius"%radius
	var hook: Button=slots.get_node("Hook")
	hook.tooltip_text="Permanent hook · %.0f reach · %.0f/s reel · Right-click to change finish"%[reach,pull]
	hook.self_modulate=Color.WHITE
	for state in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:
		hook.add_theme_color_override(state,inventory.hook_finish_color())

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
	var anchor: Button=stats_toggle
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
