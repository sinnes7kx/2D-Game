extends Window
## Presentation only: staged ingredients remain in the backpack until the
## existing atomic inventory transaction succeeds. Paths retain their save IDs.
const RULES = preload("res://scripts/character_progression.gd")
const UI = preload("res://scripts/gothic_ui_v273.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const KEYBINDINGS = preload("res://scripts/input/keybindings_v351.gd")
const CUBE_COLUMNS: int = 3
const CUBE_ROWS: int = 4
const SLOT_COUNT: int = CUBE_COLUMNS * CUBE_ROWS
const INGREDIENT_COUNT: int = 3
const NODE_SIZE: Vector2 = Vector2(70, 70)
const ICONS: Dictionary = {
	"vigil": preload("res://assets/ui/reliquary/lantern.png"),
	"endure": preload("res://assets/ui/reliquary/bloodrose.png"),
	"grace": preload("res://assets/ui/reliquary/moonveil.png"),
	"edge": preload("res://assets/ui/reliquary/roseblade.png"),
	"discipline": preload("res://assets/ui/reliquary/thornlace_gloves.png"),
	"tempo": preload("res://assets/ui/reliquary/moon_pocketwatch.png"),
	"moon": preload("res://assets/ui/reliquary/moon_crest.png"),
	"silence": preload("res://assets/ui/reliquary/moon_grimoire.png"),
	"thread": preload("res://assets/ui/reliquary/rose_hook.png"),
	"rain": preload("res://assets/ui/reliquary/azure_dew.png")
}
const NODE_POSITIONS: Dictionary = {
	"vigil": Vector2(0.15, 0.22), "endure": Vector2(0.15, 0.51), "grace": Vector2(0.15, 0.80),
	"edge": Vector2(0.40, 0.22), "discipline": Vector2(0.40, 0.51), "tempo": Vector2(0.40, 0.80),
	"moon": Vector2(0.69, 0.22), "silence": Vector2(0.65, 0.51), "thread": Vector2(0.65, 0.80),
	"rain": Vector2(0.87, 0.51)
}
const BRANCH_INK: Dictionary = {
	"Resolve": Color("c79898"), "Arms": Color("d2bb9d"), "Mysticism": Color("c6c6c6")
}

class IngredientSlot extends Button:
	var owner_window: Node
	var cell: int
	var in_cube: bool
	var item: GhostItemInstance

	func _get_drag_data(_at: Vector2) -> Variant:
		if item == null or disabled or not is_instance_valid(owner_window):
			return null
		var preview: TextureRect = TextureRect.new()
		preview.texture = item.definition.icon
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size = Vector2(48, 48)
		preview.size = Vector2(48, 48)
		set_drag_preview(preview)
		return {"owner": owner_window.get_instance_id(), "item": item, "from": cell if in_cube else -1}

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return is_instance_valid(owner_window) and owner_window.can_drop_ingredient(self, data)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		if _can_drop_data(_at, data):
			owner_window.drop_ingredient(self, data)

var inventory: Node
var pages: TabContainer
var level_label: Label
var xp_bar: ProgressBar
var tree_canvas: Control
var nodes: Dictionary[String, Button] = {}
var ranks: Dictionary[String, Label] = {}
var connections: Dictionary[String, Line2D] = {}
var branch_labels: Dictionary[String, Label] = {}
var pending_skill: String = ""
var skill_confirm: ConfirmationDialog
var candidates: Array[GhostItemInstance] = []
var staged: Array[GhostItemInstance] = []
var chosen: Array[GhostItemInstance] = []
var cube_slots: Array[IngredientSlot] = []
var bag_slots: Array[IngredientSlot] = []
var cube_grid: GridContainer
var bag_grid: GridContainer
var bag_page: int = 0
var page_label: Label
var previous_page: Button
var next_page: Button
var transmute: Button
var status: Label
var confirm: ConfirmationDialog
var content: PanelContainer
var opening_fade: Tween

func _ready() -> void:
	title = "Paths of the Forgotten · Mourning Crucible"
	borderless=true
	size = Vector2i(640, 590)
	min_size = Vector2i(280, 300)
	theme = UI.shared_theme()
	content = PanelContainer.new()
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_stylebox_override("panel", MATERIAL.panel_style(Color("100d12"), Color("8b6d56"), 10))
	var outer: VBoxContainer = VBoxContainer.new()
	content.add_child(outer)
	outer.add_theme_constant_override("separation",9)
	var header: HBoxContainer=HBoxContainer.new()
	outer.add_child(header)
	var balance: Control=Control.new()
	balance.custom_minimum_size.x=30.0
	header.add_child(balance)
	var heading: Label=Label.new()
	heading.text=title
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	UI.title(heading)
	heading.add_theme_font_size_override("font_size",19)
	header.add_child(heading)
	var close: Button=Button.new()
	UI.style_close(close)
	close.pressed.connect(hide)
	header.add_child(close)
	UI.frame(content)
	pages = TabContainer.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(pages)
	_build_paths()
	_build_cube()
	confirm = ConfirmationDialog.new()
	confirm.title = "Confirm transmutation"
	confirm.dialog_text = "Consume these three Moon Sapphires? This cannot be undone. Protected items cannot be used."
	confirm.get_ok_button().text = "Transmute"
	confirm.confirmed.connect(_commit_transmutation)
	confirm.canceled.connect(func() -> void: chosen.clear())
	add_child(confirm)
	skill_confirm = ConfirmationDialog.new()
	skill_confirm.title = "Commit path point"
	skill_confirm.get_ok_button().text = "Commit point"
	skill_confirm.confirmed.connect(_commit_skill)
	skill_confirm.canceled.connect(_cancel_skill)
	add_child(skill_confirm)
	close_requested.connect(hide)
	visibility_changed.connect(_on_visibility_changed)
	window_input.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			if not confirm.visible and not skill_confirm.visible:
				hide()
				set_input_as_handled())
	hide()

func _page(name_text: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = name_text
	pages.add_child(scroll)
	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	return body

func _center_label(text_value: String, ink: Color = Color("e4e2e0")) -> Label:
	var result: Label = Label.new()
	result.text = text_value
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_color_override("font_color", ink)
	return result

func _build_paths() -> void:
	var body: VBoxContainer = _page("Paths")
	level_label = _center_label("")
	body.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size.y = 12
	xp_bar.show_percentage = false
	body.add_child(xp_bar)
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MATERIAL.relic_well_frame())
	body.add_child(frame)
	tree_canvas = Control.new()
	tree_canvas.custom_minimum_size = Vector2(440, 300)
	frame.add_child(tree_canvas)
	# Connections are built before nodes, so their lines sit underneath.
	for raw_key in RULES.NODES:
		var key: String = str(raw_key)
		var parent: String = str(RULES.NODES[key]["requires"])
		if not parent.is_empty():
			var line: Line2D = Line2D.new()
			line.width = 2.5
			line.antialiased = true
			tree_canvas.add_child(line)
			connections[key] = line
	for branch in BRANCH_INK:
		var label: Label = _center_label(str(branch), BRANCH_INK[branch])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tree_canvas.add_child(label)
		branch_labels[branch] = label
	for raw_key in RULES.NODES:
		var key: String = str(raw_key)
		var button: Button = Button.new()
		button.name = key
		button.icon = ICONS[key]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width", 44)
		button.custom_minimum_size = NODE_SIZE
		button.size = NODE_SIZE
		button.pressed.connect(_learn.bind(key))
		tree_canvas.add_child(button)
		nodes[key] = button
		var rank: Label = _center_label("0/%d" % RULES.max_rank(key))
		rank.add_theme_font_size_override("font_size", 11)
		rank.add_theme_color_override("font_shadow_color", Color.BLACK)
		rank.add_theme_constant_override("shadow_offset_x", 1)
		rank.add_theme_constant_override("shadow_offset_y", 1)
		rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(rank)
		rank.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		rank.offset_top = -19
		rank.offset_bottom = -3
		ranks[key] = rank
	tree_canvas.resized.connect(_layout_tree)
	_layout_tree()
	var hint: Label = _center_label("Inspect an icon · Click to commit one path point", Color("c7c7c7"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(hint)

func _layout_tree() -> void:
	var bounds: Vector2 = tree_canvas.size.max(tree_canvas.custom_minimum_size)
	for key in nodes:
		var at: Vector2 = NODE_POSITIONS[key] * bounds
		nodes[key].position = at - NODE_SIZE * 0.5
	for key in connections:
		var parent: String = str(RULES.NODES[key]["requires"])
		var start: Vector2 = NODE_POSITIONS[parent] * bounds
		var finish: Vector2 = NODE_POSITIONS[key] * bounds
		var mid: float = (start.y + finish.y) * 0.5
		connections[key].points = PackedVector2Array([start, Vector2(start.x, mid), Vector2(finish.x, mid), finish])
	var centers: Dictionary = {"Resolve": 0.15, "Arms": 0.40, "Mysticism": 0.76}
	for branch in branch_labels:
		var label: Label = branch_labels[branch]
		label.size = Vector2(112, 22)
		label.position = Vector2(float(centers[branch]) * bounds.x - 56.0, 0)

func _node_style(ink: Color, fill: Color, glow: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = ink
	style.set_border_width_all(2)
	style.set_corner_radius_all(32)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 10.0)
	if glow:
		style.shadow_color = Color(ink.r, ink.g, ink.b, 0.23)
		style.shadow_size = 3
	return style

func _node_description(key: String) -> String:
	var profile: Dictionary = RULES.NODES[key]
	var rank: int = int(inventory.skill_ranks.get(key, 0))
	var parent: String = str(profile["requires"])
	var text_value: String = "%s · %d/%d" % [profile["name"], rank, RULES.max_rank(key)]
	if key == "rain":
		text_value += "\nWash away blood; cast again nearby to pool water."
		if rank > 0:
			text_value += "\n%s · 22 base stamina · 3 s cooldown" % KEYBINDINGS.label("cast_rain")
	else:
		var stat: String = GhostPaletteLibrary.stat_label(str(profile["stat"]))
		var amount: float = float(profile["amount"])
		text_value += "\n+%.1f%% %s per rank" % [amount, stat]
		if rank < RULES.max_rank(key):
			text_value += "\nNext total: +%.1f%%" % (amount * (rank + 1))
	if not parent.is_empty():
		text_value += "\nRequires %s rank 1" % RULES.NODES[parent]["name"]
	return text_value

func _refresh_paths() -> void:
	if not is_instance_valid(inventory) or not is_instance_valid(level_label) or not visible:
		return
	var xp: int = inventory.character_xp
	var level: int = RULES.level(xp)
	var available: int = RULES.available(xp, inventory.skill_ranks)
	var low: int = RULES.threshold(level)
	var high: int = RULES.threshold(mini(level + 1, RULES.MAX_LEVEL))
	level_label.text = "Level %d · %d unspent points · %d XP" % [level, available, xp]
	xp_bar.max_value = maxi(1, high - low)
	xp_bar.value = xp_bar.max_value if level == RULES.MAX_LEVEL else xp - low
	for key in nodes:
		var profile: Dictionary = RULES.NODES[key]
		var rank: int = int(inventory.skill_ranks.get(key, 0))
		var learnable: bool = RULES.can_learn(key, xp, inventory.skill_ranks) and not inventory.is_palette_lab_active()
		var ink: Color = BRANCH_INK[profile["branch"]]
		var active: bool = rank > 0
		var border: Color = ink if active or learnable else Color("929292")
		var fill: Color = Color("353333") if active else Color("242424")
		var button: Button = nodes[key]
		button.add_theme_stylebox_override("normal", _node_style(border, fill, active))
		button.add_theme_stylebox_override("hover", _node_style(border.lightened(0.22), fill.lightened(0.08), active or learnable))
		button.add_theme_stylebox_override("pressed", _node_style(border, fill.lightened(0.13), active or learnable))
		button.add_theme_stylebox_override("focus", _node_style(Color("ead7a6"), Color(0, 0, 0, 0), false))
		var icon_ink: Color = Color.WHITE if active or learnable else Color("a9a9a9")
		for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(state, icon_ink)
		ranks[key].text = "%d/%d" % [rank, RULES.max_rank(key)]
		ranks[key].add_theme_color_override("font_color", ink if active else Color("d9d9d9"))
		var state_text: String = "Click to spend one point" if learnable else "Not available"
		if rank >= RULES.max_rank(key):
			state_text = "Mastered"
		button.tooltip_text = _node_description(key) + "\n" + state_text
		if connections.has(key):
			var parent: String = str(profile["requires"])
			var parent_rank: int = int(inventory.skill_ranks.get(parent, 0))
			connections[key].default_color = ink if active else (ink.darkened(0.32) if parent_rank > 0 else Color("777777"))

func _learn(key: String) -> void:
	if not is_instance_valid(inventory) or skill_confirm.visible or confirm.visible:
		return
	if inventory.is_palette_lab_active() or not RULES.can_learn(key, inventory.character_xp, inventory.skill_ranks):
		return
	pending_skill = key
	skill_confirm.dialog_text = _node_description(key) + "\n\nSpend one path point? This choice is saved and has no refund here."
	skill_confirm.popup_centered()
	skill_confirm.get_cancel_button().grab_focus()

func _cancel_skill() -> void:
	pending_skill = ""

func _commit_skill() -> void:
	var key: String = pending_skill
	_cancel_skill()
	if key.is_empty() or not is_instance_valid(inventory):
		return
	if not inventory.learn_skill_node(key):
		level_label.text = "Cannot learn · point or save unavailable"
	else:
		_refresh_paths()

func _build_cube() -> void:
	var body: VBoxContainer = _page("Crucible")
	var icon: TextureRect = TextureRect.new()
	icon.texture = preload("res://assets/ui/codex/crucible.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size.y = 56
	body.add_child(icon)
	var wells: HBoxContainer = HBoxContainer.new()
	wells.alignment = BoxContainer.ALIGNMENT_CENTER
	wells.add_theme_constant_override("separation", 16)
	body.add_child(wells)
	staged.resize(SLOT_COUNT)
	var left: VBoxContainer = VBoxContainer.new()
	wells.add_child(left)
	left.add_child(_center_label("Mourning Crucible"))
	cube_grid = _ingredient_grid(left, true)
	var right: VBoxContainer = VBoxContainer.new()
	wells.add_child(right)
	right.add_child(_center_label("Eligible backpack gems"))
	bag_grid = _ingredient_grid(right, false)
	var pager: HBoxContainer = HBoxContainer.new()
	pager.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(pager)
	previous_page = Button.new()
	previous_page.text = "‹"
	previous_page.pressed.connect(_change_page.bind(-1))
	pager.add_child(previous_page)
	page_label = _center_label("1 / 1")
	pager.add_child(page_label)
	next_page = Button.new()
	next_page.text = "›"
	next_page.pressed.connect(_change_page.bind(1))
	pager.add_child(next_page)
	transmute = Button.new()
	transmute.text = "Transmute"
	transmute.custom_minimum_size.y = 37
	transmute.disabled = true
	transmute.pressed.connect(_prepare_transmutation)
	body.add_child(transmute)
	status = _center_label("", Color("d2d2d2"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	var recipe: Label = _center_label("3 Moon Sapphires → 1 Condensed Moon Sapphire · +8% spell power", Color("c3c3c3"))
	recipe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(recipe)

func _ingredient_grid(parent: VBoxContainer, in_cube: bool) -> GridContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MATERIAL.clean_grid_frame())
	parent.add_child(frame)
	var grid: GridContainer = GridContainer.new()
	grid.columns = CUBE_COLUMNS
	grid.add_theme_constant_override("h_separation", 1)
	grid.add_theme_constant_override("v_separation", 1)
	frame.add_child(grid)
	for index in range(SLOT_COUNT):
		var slot: IngredientSlot = IngredientSlot.new()
		slot.owner_window = self
		slot.cell = index
		slot.in_cube = in_cube
		slot.custom_minimum_size = Vector2(52, 52)
		slot.expand_icon = true
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		slot.add_theme_constant_override("icon_max_width", 44)
		grid.add_child(slot)
		if in_cube:
			slot.pressed.connect(_remove_slot.bind(index))
			cube_slots.append(slot)
		else:
			slot.pressed.connect(_click_candidate.bind(index))
			bag_slots.append(slot)
	return grid

func bind_inventory(value: Node) -> void:
	if is_instance_valid(inventory):
		if inventory.progression_changed.is_connected(_refresh_paths):
			inventory.progression_changed.disconnect(_refresh_paths)
		if inventory.contents_changed.is_connected(_refresh_gems):
			inventory.contents_changed.disconnect(_refresh_gems)
	inventory = value
	staged.fill(null)
	chosen.clear()
	bag_page = 0
	_cancel_skill()
	if is_instance_valid(inventory):
		inventory.progression_changed.connect(_refresh_paths)
		inventory.contents_changed.connect(_refresh_gems)

func open_section(section: int) -> void:
	if not is_instance_valid(inventory):
		return
	pages.current_tab = clampi(section, 0, 1)
	popup_centered_clamped(Vector2i(640, 590), 0.90)
	_refresh_paths()
	_populate_gems()
	if opening_fade != null and opening_fade.is_valid():
		opening_fade.kill()
	content.modulate.a = 0.0
	opening_fade = create_tween()
	opening_fade.tween_property(content, "modulate:a", 1.0, 0.18)

func _on_visibility_changed() -> void:
	if visible:
		return
	staged.fill(null)
	chosen.clear()
	bag_page = 0
	_cancel_skill()
	if confirm.visible:
		confirm.hide()
	if skill_confirm.visible:
		skill_confirm.hide()

func _refresh_gems() -> void:
	if is_instance_valid(inventory) and is_instance_valid(cube_grid) and visible:
		_populate_gems()

func _populate_gems() -> void:
	if not is_instance_valid(inventory):
		return
	candidates = inventory.crucible_candidates()
	for index in range(staged.size()):
		if staged[index] != null and not candidates.has(staged[index]):
			staged[index] = null
	_render_gems()

func _page_count() -> int:
	return maxi(1, ceili(float(candidates.size()) / SLOT_COUNT))

func _change_page(delta: int) -> void:
	bag_page = clampi(bag_page + delta, 0, _page_count() - 1)
	_render_gems()

func _selected_count() -> int:
	var count: int = 0
	for item in staged:
		if item != null:
			count += 1
	return count

func _paint_slot(slot: IngredientSlot, item: GhostItemInstance, already_staged: bool) -> void:
	slot.item = item
	slot.icon = item.definition.icon if item != null else null
	var normal: Color = Color("c5c5c5") if slot.in_cube and item != null else Color.WHITE
	slot.add_theme_stylebox_override("normal", MATERIAL.slot_style(normal, 4))
	slot.add_theme_stylebox_override("hover", MATERIAL.slot_style(Color("e4e4e4"), 4))
	slot.add_theme_stylebox_override("pressed", MATERIAL.slot_style(Color("b8b8b8"), 4))
	slot.add_theme_stylebox_override("disabled", MATERIAL.slot_style(Color.WHITE, 4))
	slot.disabled = already_staged
	slot.add_theme_color_override("icon_normal_color", Color.WHITE)
	slot.add_theme_color_override("icon_disabled_color", Color("777777"))
	if item == null:
		slot.tooltip_text = "Empty Crucible slot" if slot.in_cube else "No eligible gem"
	elif already_staged:
		slot.tooltip_text = item.display_name() + " · staged in Crucible"
	else:
		slot.tooltip_text = item.display_name() + ("\nClick to return · drag to move" if slot.in_cube else "\nClick or drag into Crucible")

func _render_gems() -> void:
	bag_page = clampi(bag_page, 0, _page_count() - 1)
	for index in range(SLOT_COUNT):
		_paint_slot(cube_slots[index], staged[index], false)
		var source: int = bag_page * SLOT_COUNT + index
		var item: GhostItemInstance = candidates[source] if source < candidates.size() else null
		_paint_slot(bag_slots[index], item, item != null and staged.has(item))
	page_label.text = "%d / %d" % [bag_page + 1, _page_count()]
	previous_page.disabled = bag_page == 0
	next_page.disabled = bag_page >= _page_count() - 1
	var count: int = _selected_count()
	transmute.disabled = count != INGREDIENT_COUNT or not is_instance_valid(inventory) or inventory.is_palette_lab_active()
	status.text = "%d staged · %d eligible · click or drag to move" % [count, candidates.size()]
	if count > INGREDIENT_COUNT:
		status.text = "Remove %d extra gems to match this recipe." % (count - INGREDIENT_COUNT)

func _click_candidate(index: int) -> void:
	_stage_candidate(bag_slots[index].item)

func _stage_candidate(item: GhostItemInstance, index: int = -1) -> bool:
	if not is_instance_valid(inventory) or item == null or not candidates.has(item) or staged.has(item) or not inventory.crucible_eligible(item):
		return false
	var target: int = staged.find(null) if index < 0 else index
	if target < 0 or target >= SLOT_COUNT or staged[target] != null:
		return false
	staged[target] = item
	_render_gems()
	return true

func _remove_slot(index: int) -> void:
	if index >= 0 and index < SLOT_COUNT:
		staged[index] = null
		_render_gems()

func can_drop_ingredient(slot: IngredientSlot, data: Variant) -> bool:
	if not is_instance_valid(inventory) or not data is Dictionary or data.get("owner") != get_instance_id():
		return false
	var item: GhostItemInstance = data.get("item") as GhostItemInstance
	if item == null or not candidates.has(item) or not inventory.crucible_eligible(item):
		return false
	var origin: int = int(data.get("from", -2))
	if origin < -1 or origin >= SLOT_COUNT:
		return false
	if origin >= 0 and staged[origin] != item:
		return false
	if origin == -1 and staged.has(item):
		return false
	if slot.in_cube:
		return slot.cell >= 0 and slot.cell < SLOT_COUNT and staged[slot.cell] == null
	return origin >= 0

func drop_ingredient(slot: IngredientSlot, data: Variant) -> void:
	if not can_drop_ingredient(slot, data):
		return
	var origin: int = int(data["from"])
	var item: GhostItemInstance = data["item"]
	if not slot.in_cube:
		_remove_slot(origin)
	elif origin == -1:
		_stage_candidate(item, slot.cell)
	else:
		staged[origin] = null
		staged[slot.cell] = item
		_render_gems()

func _prepare_transmutation() -> void:
	if not is_instance_valid(inventory) or confirm.visible or skill_confirm.visible or inventory.is_palette_lab_active():
		return
	_populate_gems()
	if _selected_count() != INGREDIENT_COUNT:
		return
	chosen.clear()
	for item in staged:
		if item != null:
			chosen.append(item)
	confirm.popup_centered()
	confirm.get_cancel_button().grab_focus()

func _commit_transmutation() -> void:
	if not is_instance_valid(inventory) or chosen.size() != INGREDIENT_COUNT:
		chosen.clear()
		return
	var output: GhostItemInstance = inventory.transmute_sapphires(chosen)
	chosen.clear()
	_populate_gems()
	status.text = "Crafted · " + output.display_name() if output != null else inventory.last_add_failure
