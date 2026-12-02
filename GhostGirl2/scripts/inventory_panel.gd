extends PanelContainer
signal item_hovered(item: Variant, equipped: Variant)
signal item_hover_cleared
signal cursor_pick_requested(index: int)
signal inspect_requested(item: GhostItemInstance)
signal cursor_place_requested(page: int, col: int, row: int)
signal cursor_cancel_requested
signal cursor_drop_requested(index: int)
const ITEM_MARKUP = preload("res://scripts/item_rich_text.gd")
const LOOK_CHOICES_V219 = preload("res://scripts/visual_choices_v216.gd")
## Spatial 10x4 D2-style backpack, 8 pages; all item indices stay save-compatible.
## Ctrl+left-click toggles equipment; drag to move; socketing and destruction use explicit actions.
var inventory
var selected_index: int = -1
var selected_identity: GhostItemInstance
var socket_identity: GhostItemInstance
var finish_dress: GhostItemInstance
var finish_row: HBoxContainer
var finish_picker: OptionButton
var finish_attach: Button
var selected_alt_down: bool = false
var pending_gear_index: int = -1
var active_page: int = 0
var pending_delete_item: Variant = null
var test_looks: OptionButton
var cosmetic_radio_panel: ScrollContainer
var cosmetic_radio_options: Array[Dictionary] = []
var eye_editor: ScrollContainer
var eye_choices: Array[Dictionary] = []
var glow_editor: ScrollContainer
var glow_choices: Array[Dictionary] = []
var debug_layer_switch: CheckButton
var last_recovery_notice: String = ""
var item_menu: PopupMenu
var context_identity: GhostItemInstance
@onready var inspect_button: Button = $Layout/Actions/InspectSelected
@onready var slots: Control = $Layout/SlotsWell/Slots
@onready var description: RichTextLabel = $Layout/DetailsWell/DetailsVBox/ItemDescription
@onready var seed_row: HBoxContainer = $Layout/DetailsWell/DetailsVBox/SeedRow
@onready var seed_display: TextureRect = $Layout/DetailsWell/DetailsVBox/SeedRow/SeedDisplay
@onready var saved_seeds: OptionButton = $Layout/DetailsWell/DetailsVBox/SeedRow/SavedSeeds
var test_mythic: OptionButton
var palette_test: OptionButton
var spawn_lab: ConfirmationDialog
var spawn_button: Button
var inspect_host: VBoxContainer
@onready var equip_button: Button = $Layout/Actions/EquipSelected
@onready var socket_button: Button = $Layout/Actions/SocketSelected
@onready var destroy_button: Button = $Layout/Actions/DestroySelected
@onready var confirmation: ConfirmationDialog = $DestroyConfirm
@onready var notice: Label = $Layout/InventoryNotice
@onready var page_number: Label = $Layout/Header/PageNumber

func _ready() -> void:
	preload("res://scripts/gothic_ui_v273.gd").apply(self)
	preload("res://scripts/gothic_ui_v273.gd").title($Layout/Header/Title)
	$Layout/Header/Title.text="Backpack"
	$Layout/Subheading.text=""
	for control in [$Layout/Header/PreviousPage,page_number,$Layout/Header/NextPage]:
		control.hide()
	var material = preload("res://scripts/gothic_material_v274.gd")
	add_theme_stylebox_override("panel",material.plate(Color("17111b"),Color("947650"),8,false))
	$Layout/Header/Title.add_theme_font_size_override("font_size",19)
	notice.add_theme_font_size_override("font_size",13)
	for well in [$Layout/SlotsWell,$Layout/DetailsWell]:
		well.add_theme_stylebox_override("panel",material.plate(Color("100e15"),Color("6d553c"),12,true))
	$Layout/SlotsWell.add_theme_stylebox_override("panel",material.clean_grid_frame())
	var trim: Control = preload("res://scripts/gothic_frame_v241.gd").new()
	trim.name = "GothicEngraving"
	trim.top_level = true
	add_child(trim)
	trim.global_position = global_position
	trim.size = size
	resized.connect(func() -> void: trim.size = size)
	item_rect_changed.connect(func() -> void: trim.global_position = global_position)
	visible = false
	slots.connect("item_pick_requested", Callable(self, "_on_pick_request"))
	slots.connect("item_place_requested", Callable(self, "_on_place_request"))
	slots.connect("item_cancel_requested", Callable(self, "_on_cancel_cursor"))
	slots.connect("item_activated", Callable(self, "_on_activate_item"))
	slots.connect("item_hovered", Callable(self, "_on_slot_hovered"))
	slots.connect("item_context_requested", _open_item_menu)
	item_menu=PopupMenu.new()
	item_menu.name="ItemContext"
	add_child(item_menu)
	item_menu.id_pressed.connect(_context_action)
	$Layout/Actions.hide()
	$Layout/Header/SortBackpack.pressed.connect(_sort_backpack)
	var nav: Button=Button.new()
	nav.text="↔"
	nav.tooltip_text="Focus backpack · arrows / D-pad, Enter / confirm, Esc / cancel"
	$Layout/Header.add_child(nav)
	nav.pressed.connect(focus_backpack_grid)
	equip_button.pressed.connect(_equip)
	inspect_button.pressed.connect(_inspect_selected)
	socket_button.pressed.connect(_select_socket)
	destroy_button.pressed.connect(_request_delete)
	$Layout/DetailsWell/DetailsVBox/SeedRow/RerollSeed.pressed.connect(_reroll_selected_seed)
	$Layout/DetailsWell/DetailsVBox/SeedRow/RerollSeed.hide()
	if OS.is_debug_build():
		palette_test=OptionButton.new()
		for name_text in ["Palette test","Six blue","Three blue / three violet","Clear preview","Custom six-color palette…","Chrome · TEST ONLY"]:
			palette_test.add_item(name_text)
		palette_test.item_selected.connect(_test_palette_preset)
		seed_row.get_parent().add_child(palette_test)
		palette_test.hide()
		spawn_button=Button.new()
		spawn_button.text="TEST SPAWN"
		spawn_button.focus_mode=Control.FOCUS_NONE
		spawn_button.pressed.connect(_open_spawn_lab)
		$Layout/Actions.add_child(spawn_button)
	$Layout/DetailsWell/DetailsVBox/SeedRow/SaveSeed.pressed.connect(_save_selected_seed)
	saved_seeds.item_selected.connect(_restore_selected_seed)
	# Upgrade older locally saved scenes before assigning the typed reference.
	test_mythic = _ensure_effect_dropdown()
	# Never surface the tester in release exports.
	test_mythic.hide()
	if OS.is_debug_build():
		test_looks = test_mythic
		_setup_effect_menu()
		test_looks.item_selected.connect(_preview_look)
	$Layout/Actions/DropSelected.pressed.connect(_drop_selected)
	description.bbcode_enabled = true
	ITEM_MARKUP.style_body(description)
	# The item information belongs in the hover popup / Collector's Lens.
	# Keep legacy scene nodes for old save/test compatibility, but show a
	# categorized preview lab in the freed panel instead of duplicate stats.
	$Layout/DetailsHeader.hide()
	description.hide()
	_create_cosmetic_radio_panel()
	_create_eye_editor()
	_create_glow_editor()
	finish_row=HBoxContainer.new()
	finish_row.name="DressFinishes"
	finish_picker=OptionButton.new()
	finish_picker.tooltip_text="Switch freely among finishes attached to this dress"
	finish_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	finish_picker.item_selected.connect(_choose_dress_finish)
	finish_row.add_child(finish_picker)
	finish_attach=Button.new()
	finish_attach.pressed.connect(_attach_finish_clicked)
	finish_row.add_child(finish_attach)
	$Layout.add_child(finish_row)
	$Layout.move_child(finish_row,$Layout/Actions.get_index())
	finish_row.hide()
	var details_well: PanelContainer = $Layout/DetailsWell
	if OS.is_debug_build():
		details_well.custom_minimum_size = Vector2(0, 196)
	else:
		# Release inventories show only reroll / saved looks here.
		details_well.custom_minimum_size = Vector2(0, 42)
		details_well.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	details_well.hide()
	$Layout/Subheading.hide()
	confirmation.confirmed.connect(_confirm_delete)
	confirmation.canceled.connect(_cancel_delete)
	confirmation.close_requested.connect(_cancel_delete)
	confirmation.exclusive=true
	confirmation.transient=true
	_clear()

# Reuse the original controls and signals rather than creating duplicate
# cosmetic/save logic. These hosts live outside the backpack.
func install_auxiliary_controls(debug_host: VBoxContainer, lens_host: VBoxContainer) -> void:
	inspect_host=lens_host
	for control in [seed_row,eye_editor,glow_editor,finish_row]:
		if is_instance_valid(control):
			control.reparent(lens_host,false)
	if is_instance_valid(debug_host):
		for control in [spawn_button,test_mythic,debug_layer_switch,cosmetic_radio_panel]:
			if is_instance_valid(control):
				control.reparent(debug_host,false)
	inspect_host.hide()

func focus_backpack_grid() -> void:
	if is_visible_in_tree() and is_instance_valid(slots):
		slots.grab_focus()

func backpack_grid_focused() -> bool:
	return is_visible_in_tree() and is_instance_valid(slots) and slots.has_focus()

func focus_item_for_inspection(item: GhostItemInstance) -> void:
	if not is_instance_valid(inspect_host) or inventory==null:
		return
	var index: int=inventory.contents.find(item)
	inspect_host.visible=index>=0
	if index<0:
		return
	selected_index=index
	selected_identity=item
	_show_details(index)

# Older project copies can still have a Button at the same scene path.
# Replace only that control at runtime, preserving its layout. A valid
# OptionButton is reused unchanged; no scene or save is written to disk.
func _ensure_effect_dropdown() -> OptionButton:
	var header: Control = $Layout/DetailsHeader
	var old: Node = header.get_node_or_null("TestMythic")
	if old is OptionButton:
		return old as OptionButton
	var dropdown: OptionButton = OptionButton.new()
	dropdown.name = "TestMythic"
	dropdown.add_theme_font_size_override("font_size", 12)
	dropdown.tooltip_text = "Debug build only: select visual effects. Nothing is saved."
	dropdown.hide()
	var index: int = header.get_child_count()
	if old != null:
		index = old.get_index()
		if old is Control:
			var control: Control = old as Control
			dropdown.custom_minimum_size = control.custom_minimum_size
			dropdown.size_flags_horizontal = control.size_flags_horizontal
			dropdown.size_flags_vertical = control.size_flags_vertical
			dropdown.size_flags_stretch_ratio = control.size_flags_stretch_ratio
			dropdown.theme = control.theme
			dropdown.focus_mode = control.focus_mode
		header.remove_child(old)
		old.queue_free()
	header.add_child(dropdown)
	header.move_child(dropdown, index)
	return dropdown

func _process(_delta: float) -> void:
	if not visible or inventory == null or selected_index < 0:
		return
	var new_alt: bool = Input.is_key_pressed(KEY_ALT)
	if selected_alt_down != new_alt:
		_show_details(selected_index)

func bind_inventory(value: Node) -> void:
	if is_instance_valid(inventory) and inventory.contents_changed.is_connected(refresh):
		inventory.contents_changed.disconnect(refresh)
	if inventory!=value:
		selected_identity=null
		socket_identity=null
		selected_index=-1
		pending_gear_index=-1
	inventory = value
	slots.call("setup", value)
	if not inventory.contents_changed.is_connected(refresh):
		inventory.contents_changed.connect(refresh)
	refresh()

func toggle() -> void:
	visible = not visible
	if visible:
		refresh()
	else:
		pending_gear_index = -1
		socket_identity=null

func set_cursor_item(index: int) -> void:
	slots.call("set_cursor_item", index)

func show_placement(page: int, col: int, row: int, footprint: Vector2i) -> void:
	slots.call("show_placement", page, col, row, footprint)

func _on_pick_request(index: int) -> void:
	if inventory == null:
		return
	_resolve_selection()
	var item: Variant = inventory.get_item(index)
	if item == null:
		return
	if is_instance_valid(finish_dress) and GhostItemInstance.dress_finish_for(item.definition)>0:
		_apply_finish_material(index)
		return
	if pending_gear_index >= 0 and item.definition.item_class in ["gem", "rune"]:
		_on_slot_pressed(index)
		return
	_on_slot_pressed(index)
	cursor_pick_requested.emit(index)

func _on_place_request(page: int, col: int, row: int) -> void:
	cursor_place_requested.emit(page, col, row)

func _on_cancel_cursor() -> void:
	cursor_cancel_requested.emit()

func _drop_selected() -> void:
	_resolve_selection()
	if selected_index >= 0:
		cursor_drop_requested.emit(selected_index)

func _change_page(_direction: int) -> void:
	active_page = 0
	slots.call("set_page",0)

func _sort_backpack() -> void:
	if inventory == null:
		return
	cursor_cancel_requested.emit()
	if inventory.sort_backpack():
		notice.text = "Backpack organized — equipped items unchanged"
		slots.call("set_page", 0)
		active_page = 0
		page_number.text = ""
		_clear()
		refresh()
	else:
		notice.text = "Cannot organize or save; original layout preserved"

# Resolve exact owned objects again whenever item indices may have shifted.
static func index_for_identity(items: Array, item: GhostItemInstance) -> int:
	return items.find(item) if item!=null else -1

func _resolve_selection() -> void:
	if inventory==null:
		selected_index=-1
		pending_gear_index=-1
		return
	selected_index=index_for_identity(inventory.contents,selected_identity)
	pending_gear_index=index_for_identity(inventory.contents,socket_identity)
	if pending_gear_index<0:
		socket_identity=null

func refresh() -> void:
	if inventory == null or not is_node_ready():
		return
	_resolve_selection()
	slots.call("set_selected", selected_index)
	slots.queue_redraw()
	if selected_index >= 0 and inventory.get_item(selected_index) != null:
		_show_details(selected_index)
	else:
		_clear()
	var recovery: String = inventory.recovery_notice()
	page_number.tooltip_text = recovery
	if not recovery.is_empty():
		notice.text = recovery
	elif not last_recovery_notice.is_empty() and notice.text == last_recovery_notice:
		notice.text = ""
	last_recovery_notice = recovery

func _on_slot_pressed(index: int) -> void:
	_resolve_selection()
	var item: Variant = inventory.get_item(index)
	if item == null:
		return
	if pending_gear_index >= 0 and item.definition.item_class in ["gem", "rune"]:
		var gear: Variant = inventory.get_item(pending_gear_index)
		var socketed_name: String = str(item.definition.display_name)
		var gear_name: String = str(gear.display_name()) if gear != null else "equipment"
		if inventory.socket_at(pending_gear_index, index):
			pending_gear_index = -1
			socket_identity=null
			_clear()
			refresh()
			notice.text = "%s socketed into %s" % [socketed_name, gear_name]
		elif not inventory.last_add_failure.is_empty():
			notice.text=inventory.last_add_failure
		return
	selected_index = index
	selected_identity=item
	slots.call("set_selected", index)
	_show_details(index)

func _on_activate_item(index: int) -> void:
	if inventory == null:
		return
	var candidate: GhostItemInstance=inventory.get_item(index)
	if candidate!=null and GhostItemInstance.dress_finish_for(candidate.definition)>0:
		if not is_instance_valid(finish_dress):
			finish_dress=inventory.get_equipped("dress")
		_apply_finish_material(index)
		return
	_on_slot_pressed(index)
	var item: Variant = inventory.get_item(index)
	if item != null and item.get_slot() != "none":
		if not inventory.toggle_equipped_at(index):
			notice.text=inventory.last_add_failure if not inventory.last_add_failure.is_empty() else "Equipment change unavailable; item preserved."
		refresh()

func _on_move_item(index: int, page: int, col: int, row: int) -> void:
	if inventory.move_item_at(index, page, col, row):
		notice.text = "Item moved"
	else:
		notice.text = "Not enough free space at that position"
	slots.queue_redraw()

func _refresh_finish_controls(gear: GhostItemInstance) -> void:
	if not is_instance_valid(finish_row):
		return
	var dress: bool=gear.get_slot()=="dress"
	var essence: bool=GhostItemInstance.dress_finish_for(gear.definition)>0
	finish_row.visible=dress or essence
	finish_picker.visible=dress
	finish_attach.visible=dress
	finish_attach.text="Attach essence"
	if dress:
		finish_picker.clear()
		for mode in range(5):
			if gear.has_dress_finish(mode):
				finish_picker.add_item(GhostItemInstance.DRESS_FINISH_NAMES[mode],mode)
				if mode==gear.dress_finish():
					finish_picker.select(finish_picker.item_count-1)

func _choose_dress_finish(choice: int) -> void:
	_resolve_selection()
	if selected_index>=0 and not inventory.select_dress_finish(selected_index,finish_picker.get_item_id(choice)):
		notice.text=inventory.last_add_failure
		refresh()

func _attach_finish_clicked() -> void:
	_resolve_selection()
	var dress: GhostItemInstance=inventory.get_item(selected_index)
	if dress==null or dress.get_slot()!="dress":
		return
	cursor_cancel_requested.emit()
	socket_identity=null
	pending_gear_index=-1
	finish_dress=dress
	notice.text="Click a dress essence to attach it permanently."

func _apply_finish_material(index: int) -> void:
	var target: int=inventory.contents.find(finish_dress) if is_instance_valid(finish_dress) else -1
	if target<0:
		notice.text="Equip or select a dress first."
		return
	var dress: GhostItemInstance=finish_dress
	if inventory.attach_dress_finish(target,index):
		finish_dress=null
		selected_identity=dress
		refresh()
		notice.text="Finish attached · switch freely, including None."
	else:
		notice.text=inventory.last_add_failure

func _show_details(index: int) -> void:
	var item: Variant = inventory.get_item(index)
	if item == null:
		_clear()
		return
	selected_alt_down = Input.is_key_pressed(KEY_ALT)
	var is_named_jewel: bool = item.definition.unique and str(item.definition.item_class) in ["gem", "rune"]
	var title_ink: String = "#dfc38e" if is_named_jewel else ITEM_MARKUP.color_to_tag(item.quality_color())
	description.text = "[font_size=19][color=%s]%s[/color][/font_size]\n" % [title_ink, ITEM_MARKUP.escape(item.display_name())] + ITEM_MARKUP.item_info(item, selected_alt_down)
	description.scroll_to_line(0)
	_refresh_seed_controls(item)
	_refresh_cosmetic_radio_panel(item)
	_refresh_eye_editor(item)
	_refresh_glow_editor(item)
	_refresh_finish_controls(item)
	$Layout/DetailsWell.custom_minimum_size.y = 226.0 if _is_eye_item(item) else (226.0 if _is_glow_item(item) else (196.0 if OS.is_debug_build() else 42.0))
	test_mythic.visible = OS.is_debug_build()
	if test_mythic.visible:
		_update_effect_compatibility(item)
		test_mythic.select(0)
	# Details remain compact; the side-by-side floating compare popup owns long
	# affix differences and never participates in VBox layout calculations.
	var worn: Variant = inventory.get_equipped(item.get_slot()) if item.get_slot() != "none" else null
	if worn != null and worn != item:
		description.text += "\n[font_size=12][color=#c8a98a]HOLD CTRL WHILE HOVERING TO COMPARE[/color][/font_size]"
	inspect_button.visible = true
	equip_button.visible = item.get_slot() != "none"
	if equip_button.visible:
		var equipped: bool = inventory.equipped_index(item.get_slot()) == index
		equip_button.text = "EQUIPPED" if equipped else "EQUIP"
		equip_button.disabled = equipped or item.is_broken()
		if item.is_broken():
			equip_button.text = "BROKEN"
	socket_button.visible = item.get_slot() != "none" and item.sockets > item.socketed.size()
	if socket_button.visible:
		socket_button.text = "SELECT GEM OR RUNE" if pending_gear_index < 0 else "CHOOSE A GEM / RUNE"
	destroy_button.visible = true
	$Layout/Actions/DropSelected.visible = true
	$Layout/Actions/DropSelected.disabled = not inventory.can_drop(index) or inventory.is_equipped_index(index)
	destroy_button.disabled = not inventory.can_destroy(index)
	destroy_button.tooltip_text = "Protected item" if item.collector_locked else ("Unequip first; quest items cannot be destroyed" if destroy_button.disabled else "Permanently destroy selected item")

func _appearance_colors(item: GhostItemInstance, look: Dictionary) -> Array[Color]:
	# Saved full-spectrum colors are derived from THAT look's UID, not the
	# currently equipped look or an old fixed six-color palette.
	if item.get_slot() in ["sword", "wand"]:
		var uid: String = str(look.get("cosmetic_uid", ""))
		if GhostCosmeticRNGV152.is_valid_uid(uid):
			var saved_seed: int = int(look.get("cosmetic_seed", look.get("seed", item.visual_seed())))
			return GhostCosmeticRNGV152.gradient_for_channel(uid, saved_seed, "bow-limbs") if item.weapon_style() == "bow" else GhostCosmeticRNGV152.gradient_colors(uid, saved_seed)
	var main: Color = GhostPaletteLibrary.color_for_slot(item.get_slot(), int(look.get("palette_index", item.palette_index)))
	var middle: Color = main
	var accent: Color = main.lightened(0.3)
	var look_seed: int = int(look.get("seed", item.visual_seed()))
	var fx_fallback: Dictionary = GhostWeaponFXLibrary.roll(look_seed, item.quality)
	var accent_roll: int = int(look.get("weapon_fx_accent_index", item.weapon_fx_accent_index))
	if accent_roll < 0:
		accent_roll = int(fx_fallback["accent"])
	if item.get_slot() == "sword":
		var base_roll: int = int(look.get("weapon_base_index", item.weapon_base_index))
		if base_roll < 0:
			base_roll = int(look.get("palette_index", item.palette_index))
		main = GhostPaletteLibrary.color_for_slot("sword", base_roll)
		middle = GhostPaletteLibrary.weapon_gradient_color(int(look.get("weapon_gradient_index", item.weapon_gradient_index)))
		accent = GhostWeaponFXLibrary.color(accent_roll)
		if item.weapon_style() == "bow":
			var bow_roll: int = int(look.get("bow_element_index", item.bow_element_index))
			if bow_roll < 0:
				bow_roll = int(GhostBowImprintsV138.roll(look_seed, item.quality)["element"])
			main = GhostBowImprintsV138.color_for_element(bow_roll)
	elif item.get_slot() == "wand":
		var main_roll: int = int(look.get("weapon_fx_color_index", item.weapon_fx_color_index))
		if main_roll < 0:
			main_roll = int(fx_fallback["color"])
		main = GhostWeaponFXLibrary.color(main_roll)
		accent = GhostWeaponFXLibrary.color(accent_roll)
		middle = main.lerp(accent, 0.5)
	return [main, middle, accent]

func _appearance_swatch(item: GhostItemInstance, look: Dictionary) -> Texture2D:
	var colors: Array[Color] = _appearance_colors(item, look)
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, colors[0])
	gradient.set_color(1, colors[2])
	gradient.add_point(0.5, colors[1])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.width = 54
	texture.height = 16
	texture.gradient = gradient
	return texture

func _mirrored_icon(item: GhostItemInstance, width: int = 14, height: int = 14) -> Texture2D:
	if item == null or item.definition == null or item.definition.icon == null:
		return null
	var img: Image = item.definition.icon.get_image()
	if img == null:
		return null
	img.flip_x()
	img.resize(width, height, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)

func _look_signature(item: GhostItemInstance, look: Dictionary) -> int:
	if int(look.get("rare_visual_mod", -1)) >= 0:
		return int(look.get("rare_visual_mod", -1))
	return item.signature_of_saved_look(look)

func _appearance_preview(item: GhostItemInstance, look: Dictionary) -> Texture2D:
	var base_tex: Texture2D = _appearance_swatch(item, look)
	if _look_signature(item, look) not in [4, 5]:
		return base_tex
	# Build the rare swatch in memory instead of reading pixels from a
	# GradientTexture2D before Godot has uploaded that texture to the GPU.
	var colors: Array[Color] = _appearance_colors(item, look)
	var canvas: Image = Image.create(54, 16, false, Image.FORMAT_RGBA8)
	for x in range(54):
		var t: float = float(x) / 53.0
		var ink: Color = colors[0].lerp(colors[1], t * 2.0) if t <= 0.5 else colors[1].lerp(colors[2], (t - 0.5) * 2.0)
		for y in range(16):
			canvas.set_pixel(x, y, ink)
	var icon_tex: Texture2D = _mirrored_icon(item, 14, 14)
	if icon_tex != null:
		var icon_img: Image = icon_tex.get_image()
		if icon_img != null:
			canvas.blit_rect(icon_img, Rect2i(Vector2i.ZERO, icon_img.get_size()), Vector2i(39, 1))
	return ImageTexture.create_from_image(canvas)

func _refresh_seed_controls(item: Variant) -> void:
	seed_row.visible = item != null and item.get_slot() != "none"
	if is_instance_valid(palette_test):
		palette_test.hide()
	if not seed_row.visible:
		return
	var current_look: Dictionary = item.cosmetic_snapshot()
	if OS.is_debug_build() and item.debug_visual_override >= 0:
		current_look["rare_visual_mod"] = item.debug_visual_override
	seed_display.texture = _appearance_preview(item, current_look)
	saved_seeds.clear()
	saved_seeds.add_item("FAVORITES")
	saved_seeds.set_item_disabled(0, true)
	for look in item.saved_cosmetic_looks:
		# Icons preserve the true stored appearances, not just generic palette names.
		saved_seeds.add_item("★")
		saved_seeds.set_item_icon(saved_seeds.item_count - 1, _appearance_preview(item, look))
	saved_seeds.select(0)

func _selected_cosmetic_item() -> GhostItemInstance:
	_resolve_selection()
	if inventory == null or selected_index < 0:
		return null
	var item: GhostItemInstance = inventory.get_item(selected_index)
	return item if item != null and item.get_slot() != "none" else null

func _toggle_mythic_preview() -> void:
	if not OS.is_debug_build():
		return
	var item: GhostItemInstance = _selected_cosmetic_item()
	if item == null:
		return
	# No reroll, no save_game(), no mutation of rare_visual_mod, item_seed,
	# UID, item quality, affixes, stats or favorite snapshots.
	item.debug_visual_override = -1 if item.debug_visual_override == 4 else 4
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	_show_details(selected_index)
	notice.text = "PRISMATIC PREVIEW · NOT SAVED" if item.debug_visual_override == 4 else "Prismatic test cleared"

func _ensure_spawn_lab() -> bool:
	if not OS.is_debug_build() or inventory==null:
		return false
	if not is_instance_valid(spawn_lab):
		spawn_lab=preload("res://scripts/ui/debug_item_lab.gd").new()
		add_child(spawn_lab)
		spawn_lab.connect("item_spawned",_select_test_spawn)
		spawn_lab.connect("palette_applied",_on_palette_applied)
		spawn_lab.connect("spawn_failed",func(message: String): notice.text=message)
	return true

func _open_spawn_lab() -> void:
	if _ensure_spawn_lab():
		cursor_cancel_requested.emit()
		var admin: Window=get_node_or_null("../../DebugAdminMenu") as Window
		if is_instance_valid(admin):
			admin.hide()
		spawn_lab.call("open_lab",inventory)

func _on_palette_applied(item: GhostItemInstance) -> void:
	if inventory==null:
		return
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	if inventory.get_item(selected_index)==item:
		_show_details(selected_index)
	notice.text="Palette preview · not saved"

func _select_test_spawn(item: GhostItemInstance) -> void:
	pending_gear_index=-1
	socket_identity=null
	var index: int=inventory.contents.find(item)
	if index<0:
		return
	active_page=0
	slots.call("set_page",active_page)
	page_number.text=""
	_on_slot_pressed(index)
	notice.text="TEST ITEM · UNSAVED SESSION · RELAUNCH TO RESTORE"

func _test_palette_preset(index: int) -> void:
	if not OS.is_debug_build() or index==0:
		return
	var item: GhostItemInstance=_selected_cosmetic_item()
	if item==null:
		return
	if index==4:
		if _ensure_spawn_lab():
			cursor_cancel_requested.emit()
			spawn_lab.call("open_editor",inventory,item)
		palette_test.select(0)
		return
	if index==5:
		if not item.set_debug_chrome_preview(true):
			palette_test.select(0)
			return
	elif index in [1,2,3]:
		item.set_debug_palette_preview(["","777777","777888",""][index],2 if index in [1,2] else -1)
	else:
		return
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	_show_details(selected_index)
	palette_test.select(0)

func _reroll_selected_seed() -> void:
	if not OS.is_debug_build():
		return
	var item: GhostItemInstance = _selected_cosmetic_item()
	if item == null:
		return
	var roll=preload("res://scripts/special_effect_roll_v303.gd")
	item.set_debug_palette_preview(roll.palette_code(GhostCosmeticRNGV152.fresh_uid()),2 if item.debug_border_tier<0 else item.debug_border_tier)
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	notice.text = "Palette preview · not saved"
	_show_details(selected_index)

func _save_selected_seed() -> void:
	var item: GhostItemInstance = _selected_cosmetic_item()
	if item == null:
		return
	var previous: Array[Dictionary]=item.saved_cosmetic_looks.duplicate(true)
	if item.save_cosmetic_look():
		if not inventory.save_game():
			item.saved_cosmetic_looks=previous
			notice.text="Could not save favorite · original list restored"
		else:
			notice.text = "Appearance saved ♥"
	else:
		notice.text = "16 saved looks maximum per item"
	_refresh_seed_controls(item)

func _restore_selected_seed(option_index: int) -> void:
	var item: GhostItemInstance = _selected_cosmetic_item()
	if item == null or option_index <= 0:
		return
	var previous: Dictionary=item.cosmetic_snapshot()
	var preview_code: String=item.debug_palette_code
	var preview_chrome: bool=item.debug_chrome_preview
	var preview_tier: int=item.debug_border_tier
	var preview_mod: int=item.debug_visual_override
	if item.restore_cosmetic_look(option_index - 1):
		var saved: bool=inventory.save_game()
		if not saved:
			item.apply_appearance_snapshot(previous)
			item.debug_palette_code=preview_code
			item.debug_chrome_preview=preview_chrome
			item.debug_border_tier=preview_tier
			item.debug_visual_override=preview_mod
		inventory.contents_changed.emit()
		inventory.equipment_changed.emit()
		notice.text="Favorite appearance restored" if saved else "Could not save favorite · original appearance restored"
		_show_details(selected_index)

func _open_item_menu(index: int) -> void:
	if inventory==null:
		return
	var item: GhostItemInstance=inventory.get_item(index)
	if item==null:
		return
	context_identity=item
	selected_identity=item
	selected_index=index
	slots.call("set_selected",index)
	_show_details(index)
	item_menu.clear()
	item_menu.add_item("Inspect",0)
	if item.get_slot()!="none":
		item_menu.add_item("Equip",1)
		item_menu.set_item_disabled(item_menu.item_count-1,item.is_broken())
	if item.get_slot()!="none" and item.sockets>item.socketed.size():
		item_menu.add_item("Socket gem / rune",2)
	if item.get_slot()=="dress":
		item_menu.add_item("Attach dress essence",5)
		for mode in range(5):
			if item.has_dress_finish(mode):
				item_menu.add_radio_check_item("Finish: "+GhostItemInstance.DRESS_FINISH_NAMES[mode],10+mode)
				item_menu.set_item_checked(item_menu.item_count-1,item.dress_finish()==mode)
	if inventory.can_drop(index) and not inventory.is_equipped_index(index):
		item_menu.add_item("Drop to ground",3)
	if inventory.can_destroy(index):
		item_menu.add_separator()
		item_menu.add_item("Destroy…",4)
	item_menu.position=Vector2i(get_viewport().get_mouse_position())
	item_menu.popup()

func _context_action(action: int) -> void:
	var index: int=index_for_identity(inventory.contents,context_identity) if inventory!=null else -1
	if index<0:
		return
	selected_identity=context_identity
	selected_index=index
	match action:
		0: _inspect_selected()
		1: _equip()
		2: _select_socket()
		3: _drop_selected()
		4: _request_delete()
		5: _attach_finish_clicked()
		_:
			if action>=10 and action<=14 and not inventory.select_dress_finish(index,action-10):
				notice.text=inventory.last_add_failure

func _equip() -> void:
	_resolve_selection()
	if selected_index >= 0:
		if inventory.equip_at(selected_index):
			refresh()
		else:
			notice.text = inventory.last_add_failure if not inventory.last_add_failure.is_empty() else "Equipment change unavailable."

func _select_socket() -> void:
	_resolve_selection()
	if selected_index<0:
		return
	socket_identity=selected_identity
	pending_gear_index = selected_index
	notice.text = "Click a gem or rune on any backpack page to fill one socket"

func has_native_modal() -> bool:
	return (is_instance_valid(item_menu) and item_menu.visible) or (is_instance_valid(confirmation) and confirmation.visible) or (is_instance_valid(spawn_lab) and spawn_lab.visible)

func _request_delete() -> void:
	_resolve_selection()
	if inventory == null or not inventory.can_destroy(selected_index):
		notice.text = "Cannot destroy an equipped or quest item"
		return
	var item: Variant = inventory.get_item(selected_index)
	if item == null:
		return
	cursor_cancel_requested.emit()
	pending_delete_item = item
	confirmation.dialog_text = "Permanently destroy %s? This cannot be undone." % item.display_name()
	confirmation.popup_centered()
	confirmation.get_cancel_button().grab_focus()

func _cancel_delete() -> void:
	pending_delete_item = null

func _confirm_delete() -> void:
	# Confirm the exact item displayed in the dialog, never whatever became
	# selected while the dialog was open.
	if inventory == null or pending_delete_item == null:
		return
	var idx: int = inventory.contents.find(pending_delete_item)
	pending_delete_item = null
	if idx < 0 or not inventory.destroy_item_at(idx):
		notice.text = inventory.last_add_failure if not inventory.last_add_failure.is_empty() else "Could not destroy that item"
		return
	_clear()
	notice.text = "Item destroyed"
	refresh()

func _on_slot_hovered(index: int) -> void:
	if inventory == null or index < 0:
		item_hover_cleared.emit()
		return
	var item: Variant = inventory.get_item(index)
	if item == null:
		item_hover_cleared.emit()
		return
	var worn: Variant = inventory.get_equipped(item.get_slot()) if item.get_slot() != "none" else null
	item_hovered.emit(item, worn if worn != item else null)

func clear_selection() -> void:
	_clear()

func _clear() -> void:
	finish_dress=null
	if is_instance_valid(finish_row):
		finish_row.hide()
	selected_index = -1
	selected_identity=null
	if is_instance_valid(inspect_host):
		inspect_host.hide()
	if is_instance_valid(slots):
		slots.call("set_selected", -1)
	if is_instance_valid(seed_row):
		seed_row.visible = false
	if is_instance_valid(palette_test):
		palette_test.hide()
	if is_instance_valid(cosmetic_radio_panel):
		cosmetic_radio_panel.hide()
	if is_instance_valid(eye_editor):
		eye_editor.hide()
	if is_instance_valid(glow_editor):
		glow_editor.hide()
	if is_instance_valid(debug_layer_switch):
		debug_layer_switch.hide()
	if is_instance_valid(test_mythic):
		test_mythic.visible = false
	if is_instance_valid(test_looks):
		test_looks.hide()
	if is_instance_valid(description):
		description.text = ""
	if is_instance_valid(inspect_button):
		inspect_button.hide()
	if is_instance_valid(equip_button):
		equip_button.visible = false
	if is_instance_valid(socket_button):
		socket_button.visible = false
	if is_instance_valid(destroy_button):
		destroy_button.visible = false
	if has_node("Layout/Actions/DropSelected"):
		$Layout/Actions/DropSelected.visible = false

func _local_stat_label(stat_id: String) -> String:
	match stat_id:
		"move_speed_pct": return "walking speed"
		"hook_range_pct": return "hook reach"
		"hook_pull_pct": return "hook pull"
		"throw_force_pct": return "throwing force"
		"spell_power_pct": return "spell power"
		"vitality_pct": return "vitality"
		"melee_power_pct": return "melee attack damage"
		"heavy_power_pct": return "heavy attack damage"
		"attack_speed_pct": return "attack speed"
		"stamina_efficiency_pct": return "reduced stamina costs"
		"poise_power_pct": return "poise breaking"
		"counter_damage_pct": return "backstep counter damage"
		"rally_power_pct": return "rally healing"
		"cast_speed_pct": return "wand casting speed"
		"charged_spell_pct": return "charged wand damage"
		"backstep_efficiency_pct": return "backstep efficiency"
		"stamina_recovery_pct": return "stamina regeneration"
		"find_bonus_pct": return "item discovery"
		_: return stat_id.replace("_", " ")


# Cosmetic glow controls are available in regular play, without rolling
# a new seed. Radio groups are native CheckBox + ButtonGroup (Godot 4.7).
static func _is_glow_item(item: GhostItemInstance) -> bool:
	return item != null and item.definition != null and item.get_slot() in ["sword", "wand"]

func _create_glow_editor() -> void:
	var host: VBoxContainer = $Layout/DetailsWell/DetailsVBox
	# The original debug layer laboratory remains reachable on a separate
	# tab-like toggle, without obscuring the real saved glow controls.
	debug_layer_switch = CheckButton.new()
	debug_layer_switch.name = "DebugVisualLayersV216"
	debug_layer_switch.text = "Preview other layers · TEST ONLY"
	debug_layer_switch.tooltip_text = "Unsaved, debug-only visual effects · does not mint item rarity"
	debug_layer_switch.visible = false
	host.add_child(debug_layer_switch)
	host.move_child(debug_layer_switch, 0)
	debug_layer_switch.toggled.connect(_switch_debug_layers)
	glow_editor = ScrollContainer.new()
	glow_editor.name = "EditableGlowV216"
	glow_editor.custom_minimum_size=Vector2.ZERO
	glow_editor.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	glow_editor.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(glow_editor)
	host.move_child(glow_editor, 0)
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glow_editor.add_child(content)
	var title: Label = Label.new()
	title.text = "BOW · YOUR COSMETIC STYLE"
	title.add_theme_font_size_override("font_size", 11)
	content.add_child(title)
	var sections: Array[Dictionary] = [
		{"key": "bow_body", "title": "Bow body", "labels": ["Natural", "Off", "Limbs", "Limbs + string", "Full bow"]},
		{"key": "projectile", "title": "Arrow appearance", "labels": ["Natural", "Plain", "Moonthread", "Twin Helix", "Halo Burst", "Petal Drift", "Glass Motes", "Comet Tail", "Starlace", "Wisp Bloom"]}
	]
	for section in sections:
		var heading: Label = Label.new()
		heading.text = str(section["title"])
		heading.add_theme_font_size_override("font_size", 12)
		content.add_child(heading)
		var group: ButtonGroup = ButtonGroup.new()
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(grid)
		var labels: Array = section["labels"]
		for i in range(labels.size()):
			var button: CheckBox = CheckBox.new()
			button.text = str(labels[i])
			button.button_group = group
			button.add_theme_font_size_override("font_size", 14)
			grid.add_child(button)
			var choice_value: int=i-1
			button.toggled.connect(_set_glow_choice.bind(str(section["key"]),choice_value))
			glow_choices.append({"button": button, "key": str(section["key"]), "value": choice_value, "heading": heading, "grid": grid})
	glow_editor.hide()

func _refresh_glow_editor(item: GhostItemInstance) -> void:
	if not is_instance_valid(glow_editor):
		return
	var eligible: bool = _is_glow_item(item)
	if is_instance_valid(debug_layer_switch):
		debug_layer_switch.visible = false # Test controls now have their own host.
	glow_editor.visible = eligible and item.weapon_style()=="bow"
	if not glow_editor.visible:
		return
	var bow: bool = item.weapon_style() == "bow"
	for choice in glow_choices:
		var key: String = str(choice["key"])
		var shown: bool = bow
		var title: Label = choice["heading"] as Label
		var grid: GridContainer = choice["grid"] as GridContainer
		title.visible = shown
		grid.visible = shown
		var option: CheckBox = choice["button"] as CheckBox
		var current: int = item.bow_glow_mode_override if key == "bow_body" else item.bow_projectile_style_override
		option.set_pressed_no_signal(current == int(choice["value"]))
		if bow and key == "projectile" and int(choice["value"]) == -1:
			option.tooltip_text = "Current seed: " + LOOK_CHOICES_V219.projectile_label(LOOK_CHOICES_V219.seeded_projectile_style(item))

func _switch_debug_layers(_pressed: bool) -> void:
	var selected: GhostItemInstance = _selected_cosmetic_item()
	_refresh_cosmetic_radio_panel(selected)
	_refresh_glow_editor(selected)

func _set_glow_choice(pressed: bool, key: String, value: int) -> void:
	if not pressed:
		return
	var item: GhostItemInstance = _selected_cosmetic_item()
	if not _is_glow_item(item):
		return
	if key not in ["bow_body","projectile"] or item.weapon_style() != "bow":
		return
	var field: String = "bow_glow_mode_override" if key == "bow_body" else "bow_projectile_style_override"
	var old_value: int = int(item.get(field))
	item.set(field,clampi(value,-1,3 if key=="bow_body" else 8))
	if not inventory.save_game():
		item.set(field, old_value)
		_refresh_glow_editor(item)
		notice.text = "Could not save cosmetic style · unchanged"
		return
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	notice.text = "Cosmetic glow saved · item roll and stats unchanged"

# Real user personalization of owned luminous eyes. These values are
# separate from the genuine UID, original rarity, loot seed and stats.
static func _is_eye_item(item: GhostItemInstance) -> bool:
	return item != null and item.definition != null and str(item.definition.item_id) == "v202_luminous_eyes"

func _create_eye_editor() -> void:
	var host: VBoxContainer = $Layout/DetailsWell/DetailsVBox
	eye_editor = ScrollContainer.new()
	eye_editor.name = "EyeStyleEditorV215"
	eye_editor.custom_minimum_size=Vector2.ZERO
	eye_editor.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	eye_editor.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(eye_editor)
	host.move_child(eye_editor, 0)
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eye_editor.add_child(content)
	var intro: Label = Label.new()
	intro.text = "EYES · YOUR STYLE (saved separately from rarity)"
	intro.add_theme_font_size_override("font_size", 12)
	content.add_child(intro)
	for section in [
		{"key": "shape", "title": "Shape", "labels": ["Natural", "Moonveil", "Cathedral", "Starborn", "Hollow"]},
		{"key": "palette", "title": "Color", "labels": ["Natural", "Violet", "Rose", "Moonblue", "Jade", "Gold", "Ash"]}
	]:
		var heading: Label = Label.new()
		heading.text = str(section["title"])
		heading.add_theme_font_size_override("font_size", 12)
		content.add_child(heading)
		var group: ButtonGroup = ButtonGroup.new()
		var choices_grid: GridContainer = GridContainer.new()
		choices_grid.columns = 3
		choices_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(choices_grid)
		var labels: Array = section["labels"]
		for n in range(labels.size()):
			var option: CheckBox = CheckBox.new()
			option.text = str(labels[n])
			option.button_group = group
			option.add_theme_font_size_override("font_size", 14)
			choices_grid.add_child(option)
			option.toggled.connect(_set_eye_choice.bind(str(section["key"]), n - 1))
			eye_choices.append({"button": option, "category": str(section["key"]), "value": n - 1})
	eye_editor.hide()

func _refresh_eye_editor(item: GhostItemInstance) -> void:
	if not is_instance_valid(eye_editor):
		return
	eye_editor.visible = _is_eye_item(item)
	if not eye_editor.visible:
		return
	for choice in eye_choices:
		var option: CheckBox = choice["button"]
		var current: int = item.eye_style_override if str(choice["category"]) == "shape" else item.eye_palette_override
		option.set_pressed_no_signal(current == int(choice["value"]))

func _set_eye_choice(pressed: bool, category: String, value: int) -> void:
	if not pressed:
		return
	var item: GhostItemInstance = _selected_cosmetic_item()
	if not _is_eye_item(item):
		return
	var previous_shape: int = item.eye_style_override
	var previous_palette: int = item.eye_palette_override
	if category == "shape":
		item.eye_style_override = clampi(value, -1, 3)
	else:
		item.eye_palette_override = clampi(value, -1, 5)
	if not inventory.save_game():
		# A failed save must never silently leave an unsaved visual edit.
		item.eye_style_override = previous_shape
		item.eye_palette_override = previous_palette
		_refresh_eye_editor(item)
		notice.text = "Could not save eye appearance · unchanged"
		return
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	notice.text = "Eye style saved · original rarity unchanged"

func focus_eye_item(item: GhostItemInstance) -> void:
	if inventory == null or not _is_eye_item(item):
		return
	var index: int = inventory.contents.find(item)
	if index < 0:
		return
	# Equipment stays equipped: this is selection only, no item transfer.
	selected_index = index
	selected_identity=item
	active_page = 0
	slots.call("set_page", active_page)
	page_number.text = ""
	refresh()

# Preview categories use the existing TEST ONLY IDs and debug overrides.
# Nothing in these radio controls writes a cosmetic UID or stat roll.
# Compact debug rarity presets. The granular Test Effects menu remains available.
func _create_cosmetic_radio_panel() -> void:
	var host: VBoxContainer = $Layout/DetailsWell/DetailsVBox
	cosmetic_radio_panel = ScrollContainer.new()
	cosmetic_radio_panel.name = "CosmeticLayersV210"
	cosmetic_radio_panel.custom_minimum_size = Vector2(0, 112)
	cosmetic_radio_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cosmetic_radio_panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.add_child(cosmetic_radio_panel)
	host.move_child(cosmetic_radio_panel, 0)
	var categories: VBoxContainer = VBoxContainer.new()
	categories.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cosmetic_radio_panel.add_child(categories)
	var label: Label = Label.new()
	label.text = "RARITY PRESETS · TEST ONLY"
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("d8bcdb"))
	categories.add_child(label)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	categories.add_child(grid)
	var labels: Array[String] = ["Godlike", "Exalted", "Legendary", "Exceptional", "Rare", "Uncommon", "Common", "Natural"]
	var tiers: Array[int] = [6, 5, 4, 3, 2, 1, 0, -1]
	var odds: Array[String] = ["0.01%", "0.09%", "0.9%", "4%", "10%", "25%", "60%", ""]
	var group: ButtonGroup = ButtonGroup.new()
	for i in range(labels.size()):
		var button: Button = Button.new()
		button.text = labels[i]
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 11)
		var tier: int = tiers[i]
		button.tooltip_text = "Restore genuine appearance" if tier < 0 else ("Preview cosmetic material tier · natural ticket share " + odds[i] + " · not a real drop")
		grid.add_child(button)
		button.pressed.connect(_apply_rarity_preview.bind(tier))
		cosmetic_radio_options.append({"button": button, "id": tier})
	cosmetic_radio_panel.visible = OS.is_debug_build()

func _refresh_cosmetic_radio_panel(item: GhostItemInstance) -> void:
	if not is_instance_valid(cosmetic_radio_panel):
		return
	cosmetic_radio_panel.visible = OS.is_debug_build() and item != null and item.get_slot()!="none"
	if not cosmetic_radio_panel.visible:
		return
	for choice in cosmetic_radio_options:
		var button: Button = choice["button"]
		button.set_pressed_no_signal(int(choice["id"]) == item.debug_collector_tier)

func _apply_rarity_preview(tier: int) -> void:
	if not OS.is_debug_build() or tier < -1 or tier > 6:
		return
	var item: GhostItemInstance = _selected_cosmetic_item()
	if item == null:
		return
	# Clear previous granular overrides so presets show the material tier
	# with the item's own seeded palette and motifs. No UID or save writes.
	item.debug_visual_override = -1
	item.debug_mythic_variant = -1
	item.debug_color_mode = -1
	item.debug_glow_motif = -1
	item.debug_surface_mode = -1
	item.debug_forge_guard = -1
	item.debug_forge_grip = -1
	item.debug_collector_tier = tier
	if tier==6:
		item.set_debug_palette_preview(item.debug_palette_code if item.has_debug_palette_preview() else item.effect_palette_code_v303,2)
	else:
		item.set_debug_palette_preview("",-1)
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	_refresh_cosmetic_radio_panel(item)
	var names: Array[String] = ["Common", "Uncommon", "Rare", "Exceptional", "Legendary", "Exalted", "Godlike"]
	notice.text = "Natural appearance restored" if tier < 0 else ("TEST ONLY · " + names[tier] + " · NOT SAVED")

func _setup_effect_menu() -> void:
	test_looks.clear()
	test_looks.add_item("TEST EFFECTS / MODS", 0)
	test_looks.add_item("Clear all previews", 1)
	test_looks.add_separator("Signatures · weapons / inspect")
	for i in range(6):
		test_looks.add_item(["No signature", "Aether Thorns", "Void Eclipse", "Astral Seraph", "Prismatic Radiance", "Moonfall Halo"][i], 10 + i)
	test_looks.add_separator("Prismatic · preview only")
	for i in range(4):
		test_looks.add_item(["Lightning arcs", "Cinder motes", "Astral pulses", "Spectral petals"][i], 20 + i)
	test_looks.add_separator("Appearance rarity · not stats")
	for i in range(7):
		test_looks.add_item(["Standard", "Unusual", "Enchanted", "Animated", "Celestial", "Ethereal", "Anomaly"][i], 30 + i)
	test_looks.add_separator("Color motion · glow")
	for i in range(7):
		test_looks.add_item(["Static", "Pulse", "Drift", "Iridescent", "Phase", "Moonwash", "Prism"][i], 40 + i)
	test_looks.add_separator("Glow shapes · weapons / inspect")
	for i in range(8):
		test_looks.add_item(["Motes", "Crossbars", "Petals", "Zigzag", "Arcs", "Comets", "Stars", "Wisps"][i], 50 + i)
	test_looks.add_separator("Surface · supported weapon art")
	for i in range(7):
		test_looks.add_item(preload("res://scripts/living_metal_v187.gd").LABELS[i], 60 + i)
	test_looks.add_separator("Guard · modular blades")
	for i in range(8):
		test_looks.add_item(["Straight", "Swept back", "Swept forward", "Winged", "Scroll", "Diamond", "Thorn", "Beaded"][i], 70 + i)
	test_looks.add_separator("Grip · modular weapons")
	for i in range(6):
		test_looks.add_item(["Leather wrap", "Metal collars", "Silk lacing", "Inlaid", "Riveted", "Carved"][i], 80 + i)
	test_looks.add_separator("Unique modifiers · Lanternhaven practice only")
	test_looks.add_item("Restore genuine modifier", 90)
	var a_mode = preload("res://scripts/weapon_mods_v250.gd")
	var keys: Array = a_mode.LABELS.keys()
	for i in range(keys.size()):
		test_looks.add_item(str(a_mode.LABELS[keys[i]]), 100 + i)
	test_looks.select(0)

func _preview_look(index: int) -> void:
	if not OS.is_debug_build():
		return
	var item: GhostItemInstance = selected_item_for_inspection()
	if item == null:
		return
	var id: int = test_looks.get_item_id(index)
	if test_looks.is_item_disabled(index):
		notice.text = "Not supported on this item. See TEST EFFECTS tooltips."
		test_looks.select(0)
		return
	if id == 90:
		item.debug_weapon_mod = ""
	elif id >= 100:
		var keys: Array = preload("res://scripts/weapon_mods_v250.gd").LABELS.keys()
		if id - 100 >= keys.size():
			return
		item.debug_weapon_mod = str(keys[id - 100])
	elif id == 1:
		item.debug_weapon_mod = ""
		item.debug_visual_override = -1
		item.debug_mythic_variant = -1
		item.debug_collector_tier = -1
		item.debug_color_mode = -1
		item.debug_glow_motif = -1
		item.debug_surface_mode = -1
		item.debug_forge_guard = -1
		item.debug_forge_grip = -1
	elif id >= 10 and id <= 15:
		item.debug_visual_override = id - 10
		item.debug_mythic_variant = -1
	elif id >= 20 and id <= 23:
		item.debug_visual_override = 4
		item.debug_mythic_variant = id - 20
	elif id >= 30 and id <= 36:
		item.debug_collector_tier = id - 30
	elif id >= 40 and id <= 46:
		item.debug_color_mode = id - 40
	elif id >= 50 and id <= 57:
		item.debug_glow_motif = id - 50
	elif id >= 60 and id <= 66:
		if item.get_slot() not in ["sword", "wand"]:
			notice.text = "Surface preview requires a supported weapon"
			test_looks.select(0)
			return
		item.debug_surface_mode = id - 60
	elif id >= 70 and id <= 77:
		item.debug_forge_guard = id - 70
	elif id >= 80 and id <= 85:
		item.debug_forge_grip = id - 80
	else:
		return
	var chosen: String = test_looks.get_item_text(index)
	test_looks.select(0)
	inventory.contents_changed.emit()
	inventory.equipment_changed.emit()
	var equipped: bool = inventory.get_equipped(item.get_slot()) == item if item.get_slot() != "none" else false
	notice.text = "TEST ONLY · " + chosen + (" · EQUIPPED" if equipped else " · INSPECT / EQUIP FIRST") + " · NOT SAVED"

func selected_item_for_inspection() -> GhostItemInstance:
	_resolve_selection()
	if inventory == null or selected_index < 0:
		return null
	return inventory.get_item(selected_index)

func selected_weapon_for_inspection() -> GhostItemInstance:
	var item: GhostItemInstance = _selected_cosmetic_item()
	return item if item != null and item.get_slot() in ["sword", "wand"] else null

func _inspect_selected() -> void:
	var item: GhostItemInstance = selected_item_for_inspection()
	if item != null:
		inspect_requested.emit(item)

# Explain dependencies without requiring a particular natural rarity. Debug
# previews bypass natural rarity requirements but never grant actual stats.
func _effect_support(item: GhostItemInstance, id: int) -> Dictionary:
	if item == null or id <= 1:
		return {"enabled": true, "hint": "Restore the item's genuine appearance; all temporary overrides cleared."}
	var slot: String = item.get_slot()
	var weapon: bool = slot in ["sword", "wand"]
	var style: String = item.weapon_style()
	var ident: String = str(item.definition.item_id) if item.definition != null else ""
	var modular_blade: bool = style in ["twinblade", "dual_sword", "dual_dagger", "halberd"] or ident in ["nocturne_stiletto_v171", "moonwarden_spear_v169", "briarwake_trident_v171"]
	var attack_only: bool = style in ["dagger", "spear"]
	var grip: bool = modular_blade or style in ["scythe", "maul"]
	var painted: bool = style == "bow" or slot == "wand"
	var inspect_surface: bool = grip or attack_only or painted
	var equipped: bool = slot != "none" and inventory != null and inventory.get_equipped(slot) == item
	var context: String = " Equipped: compare live character and world." if equipped else " Inspect this item, or equip it to see supported held effects."
	if id == 90:
		return {"enabled": weapon, "hint": "Restore genuine combat modifier."}
	if id >= 100:
		var a_mode = preload("res://scripts/weapon_mods_v250.gd")
		var keys: Array = a_mode.LABELS.keys()
		return {"enabled": id-100 < keys.size() and str(keys[id-100]) in a_mode.allowed(slot,style), "hint": "Unsaved combat test; active only in Lanternhaven."}
	if id >= 10 and id <= 15:
		return {"enabled": true, "hint": ("Weapon signature; no natural rarity required in debug." if weapon else ("Dress aura for Prismatic/Moonfall; other signatures in Inspect." if slot == "dress" else "Inspect preview; accessories have limited in-world effects.")) + " Anomaly rarity can override the signature shape." + context}
	if id >= 20 and id <= 23:
		return {"enabled": true, "hint": ("Forces Prismatic signature automatically. Anomaly takes precedence; clear previews first if needed." if weapon else "Forces Prismatic for inspection; only supported accessory/dress auras appear in-world.") + context}
	if id >= 30 and id <= 36:
		return {"enabled": true, "hint": ("Changes material/particle tier only. Ethereal here is cosmetic, not the transparent durability condition. Anomaly adds fracture motion." if weapon else "Inspection-only cosmetic tier, not item quality or durability.") + context}
	if id >= 40 and id <= 46:
		return {"enabled": true, "hint": ("Changes the existing seeded glow palette motion. Anomaly always animates. FX slider must be above 0%." if weapon else "Inspection glow motion; not a fabric dye.") + context}
	if id >= 50 and id <= 57:
		return {"enabled": true, "hint": ("Changes the moving accents; use FX above 0%. Bow/wand masks use a related painted shimmer." if weapon else "Inspection motif; does not change the actual accessory art.") + context}
	if id >= 60 and id <= 66:
		return {"enabled": inspect_surface, "hint": ("Modular steel and bow/wand masks; legacy dagger/spear may be inspect or attack only. FX above 0%." + context) if inspect_surface else "Unsupported: this item has baked art without a living material surface."}
	if id >= 70 and id <= 77:
		return {"enabled": modular_blade or attack_only, "hint": ("Actual crossguard on modular blades; some dagger/spear models use modular geometry only during attacks or inspection." + context) if modular_blade or attack_only else "Unsupported: bows, wands, mauls, scythes and baked swords have no modular crossguard."}
	if id >= 80 and id <= 85:
		return {"enabled": grip or attack_only, "hint": ("Wrapped handle on modular weapons; some dagger/spear models are inspect or attack only." + context) if grip or attack_only else "Unsupported: this item does not have a modular grip."}
	return {"enabled": true, "hint": ""}

func _update_effect_compatibility(item: GhostItemInstance) -> void:
	if not is_instance_valid(test_looks):
		return
	var popup: PopupMenu = test_looks.get_popup()
	for i in range(test_looks.item_count):
		if popup.is_item_separator(i):
			continue
		var id: int = test_looks.get_item_id(i)
		var support: Dictionary = _effect_support(item, id)
		test_looks.set_item_disabled(i, not bool(support["enabled"]))
		popup.set_item_tooltip(i, str(support["hint"]))
	var slot: String = item.get_slot()
	var equipped: bool = slot != "none" and inventory.get_equipped(slot) == item
	test_looks.tooltip_text = ("Testing equipped " if equipped else "Testing selected ") + item.display_name() + ". Disabled choices are unsupported. Hover a choice for requirements. Debug only; never saved."
