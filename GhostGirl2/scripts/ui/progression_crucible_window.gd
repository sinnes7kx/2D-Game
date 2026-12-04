extends Window
## Presentation only: inventory owns skill and ingredient transactions.
const RULES=preload("res://scripts/character_progression.gd")
const UI=preload("res://scripts/gothic_ui_v273.gd")
const MATERIAL=preload("res://scripts/gothic_material_v274.gd")
var inventory: Node
var pages: TabContainer
var level_label: Label
var xp_bar: ProgressBar
var nodes: Dictionary[String,Button]={}
var candidates: Array[GhostItemInstance]=[]
var chosen: Array[GhostItemInstance]=[]
var gem_list: ItemList
var transmute: Button
var status: Label
var confirm: ConfirmationDialog
var content: PanelContainer
var opening_fade: Tween

func _ready() -> void:
	title="Paths of the Forgotten · Mourning Crucible"
	size=Vector2i(580,510)
	min_size=Vector2i(280,300)
	theme=UI.shared_theme()
	content=PanelContainer.new()
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("100d12"),Color("8b6d56"),10))
	var outer: VBoxContainer=VBoxContainer.new()
	content.add_child(outer)
	pages=TabContainer.new()
	pages.size_flags_vertical=Control.SIZE_EXPAND_FILL
	outer.add_child(pages)
	var paths: ScrollContainer=ScrollContainer.new()
	paths.name="Paths"
	paths.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	pages.add_child(paths)
	var path_body: VBoxContainer=VBoxContainer.new()
	path_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	paths.add_child(path_body)
	level_label=Label.new()
	level_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	path_body.add_child(level_label)
	xp_bar=ProgressBar.new()
	xp_bar.custom_minimum_size.y=18
	xp_bar.show_percentage=false
	path_body.add_child(xp_bar)
	for branch in ["Resolve","Arms","Mysticism"]:
		var title_label: Label=Label.new()
		title_label.text=branch
		title_label.add_theme_color_override("font_color",Color("d6bc9a"))
		path_body.add_child(title_label)
		for key in RULES.NODES:
			var profile: Dictionary=RULES.NODES[key]
			if profile["branch"]!=branch:
				continue
			var button: Button=Button.new()
			button.alignment=HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size.y=28
			button.pressed.connect(_learn.bind(str(key)))
			path_body.add_child(button)
			nodes[key]=button
	var cube: VBoxContainer=VBoxContainer.new()
	cube.name="Crucible"
	pages.add_child(cube)
	var icon: TextureRect=TextureRect.new()
	icon.texture=preload("res://assets/ui/codex/crucible.svg")
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size.y=64
	cube.add_child(icon)
	var recipe: Label=Label.new()
	recipe.text="3 ordinary Moon Sapphires → 1 Condensed Moon Sapphire\nSocket bonus: +8% spell power. Select three unprotected gems."
	recipe.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	recipe.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cube.add_child(recipe)
	gem_list=ItemList.new()
	gem_list.select_mode=ItemList.SELECT_MULTI
	gem_list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	gem_list.custom_minimum_size.y=110
	gem_list.multi_selected.connect(func(_index: int,_selected: bool): _update_selection())
	cube.add_child(gem_list)
	transmute=Button.new()
	transmute.text="Transmute selected gems"
	transmute.disabled=true
	transmute.pressed.connect(_prepare_transmutation)
	cube.add_child(transmute)
	status=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cube.add_child(status)
	var close: Button=Button.new()
	close.text="Close · Esc"
	close.pressed.connect(hide)
	outer.add_child(close)
	confirm=ConfirmationDialog.new()
	confirm.title="Confirm transmutation"
	confirm.dialog_text="Consume exactly these three selected gems? This cannot be undone. Protected items cannot be used."
	confirm.confirmed.connect(_commit_transmutation)
	add_child(confirm)
	close_requested.connect(hide)
	window_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
			if not confirm.visible:
				hide()
				set_input_as_handled())
	hide()

func bind_inventory(value: Node) -> void:
	if is_instance_valid(inventory):
		if inventory.progression_changed.is_connected(_refresh_paths):
			inventory.progression_changed.disconnect(_refresh_paths)
		if inventory.contents_changed.is_connected(_refresh_gems):
			inventory.contents_changed.disconnect(_refresh_gems)
	inventory=value
	if is_instance_valid(inventory):
		inventory.progression_changed.connect(_refresh_paths)
		inventory.contents_changed.connect(_refresh_gems)

func open_section(section: int) -> void:
	if not is_instance_valid(inventory):
		return
	pages.current_tab=clampi(section,0,1)
	popup_centered_clamped(Vector2i(580,510),0.90)
	_refresh_paths()
	_populate_gems()
	if opening_fade!=null and opening_fade.is_valid():
		opening_fade.kill()
	content.modulate.a=0.0
	opening_fade=create_tween()
	opening_fade.tween_property(content,"modulate:a",1.0,0.18)

func _refresh_paths() -> void:
	if not is_instance_valid(inventory) or not is_instance_valid(level_label) or not visible:
		return
	var xp: int=inventory.character_xp
	var level: int=RULES.level(xp)
	var available: int=RULES.available(xp,inventory.skill_ranks)
	var low: int=RULES.threshold(level)
	var high: int=RULES.threshold(mini(level+1,RULES.MAX_LEVEL))
	level_label.text="Level %d · %d unspent points · %d XP"%[level,available,xp]
	xp_bar.max_value=maxi(1,high-low)
	xp_bar.value=xp_bar.max_value if level==RULES.MAX_LEVEL else xp-low
	for key in nodes:
		var profile: Dictionary=RULES.NODES[key]
		var rank: int=int(inventory.skill_ranks.get(key,0))
		var required: String=str(profile["requires"])
		var button: Button=nodes[key]
		button.text="%s  %d/3 · +%.1f%% %s per rank"%[profile["name"],rank,profile["amount"],GhostPaletteLibrary.stat_label(str(profile["stat"]))]
		if key == "rain":
			button.text = "Rain  %d/1 · Wash away blood, then cast again to pool water" % rank
		button.disabled=not RULES.can_learn(key,xp,inventory.skill_ranks) or inventory.is_palette_lab_active()
		button.tooltip_text="Requires "+str(RULES.NODES[required]["name"])+" rank 1" if not required.is_empty() else "Spend one path point"
		if key == "rain" and rank > 0:
			var binding := preload("res://scripts/input/keybindings_v351.gd").label("cast_rain")
			button.tooltip_text = "Aim at the ground and press %s · 22 base stamina · 3 s cooldown" % binding

func _learn(key: String) -> void:
	if inventory!=null:
		if not inventory.learn_skill_node(key):
			level_label.text="Cannot learn · point or save unavailable"
		else:
			_refresh_paths()

func _refresh_gems() -> void:
	if not is_instance_valid(inventory) or not is_instance_valid(gem_list) or not visible:
		return
	_populate_gems()

func _populate_gems() -> void:
	candidates=inventory.crucible_candidates()
	gem_list.clear()
	for index in range(candidates.size()):
		var item: GhostItemInstance=candidates[index]
		gem_list.add_item("%s · Backpack gem %d"%[item.display_name(),index+1],item.definition.icon)
	status.text="%d eligible gems · no rare or protected items accepted"%candidates.size()
	_update_selection()

func _update_selection() -> void:
	var count: int=gem_list.get_selected_items().size()
	transmute.disabled=count!=3 or inventory==null or inventory.is_palette_lab_active()

func _prepare_transmutation() -> void:
	chosen.clear()
	for index in gem_list.get_selected_items():
		if index>=0 and index<candidates.size():
			chosen.append(candidates[index])
	if chosen.size()==3:
		confirm.popup_centered()

func _commit_transmutation() -> void:
	var output: GhostItemInstance=inventory.transmute_sapphires(chosen)
	chosen.clear()
	_populate_gems()
	status.text="Crafted · "+output.display_name() if output!=null else inventory.last_add_failure
