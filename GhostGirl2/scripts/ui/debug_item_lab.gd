extends ConfirmationDialog
## Debug-only item laboratory. No production item or save is minted.
signal item_spawned(item: GhostItemInstance)
signal spawn_failed(message: String)
signal palette_applied(item: GhostItemInstance)
const ROLL=preload("res://scripts/special_effect_roll_v303.gd")
const PREVIEW=preload("res://scripts/ui/palette_workshop_preview.gd")
var original_view: Control
var candidate_view: Control
var sample: GhostItemInstance
var sample_path: String=""
var sample_quality: String=""
var preview_pending: bool=false
var preview_source_key: String=""
var original_sample: GhostItemInstance
var candidate_sample: GhostItemInstance
const COLOR_NAMES: Array[String]=["White","Crimson","Amber","Gold","Green","Jade","Cyan","Blue","Violet","Orchid","Rose","Silver"]
var editing_item: GhostItemInstance
var palette_only_v329: bool=false
var color_fields: Array[OptionButton]=[]
var use_custom: CheckButton
var border_mode: OptionButton
var count_field: SpinBox
var status: Label
var warning: Label
var spawn_options: VBoxContainer
var labels: Dictionary={}
var inventory: Node
var search: LineEdit
var choices: OptionButton
var quality: OptionButton
var equip_choice: CheckBox
var paths: Array[String]=[]
var matches: Array[String]=[]

static func collect_paths(folder: String) -> Array[String]:
	var found: Array[String]=[]
	for name in DirAccess.get_files_at(folder):
		var file: String=name.trim_suffix(".remap")
		if file.ends_with(".tres") and file!="permanent_moonrose_hook.tres" and not found.has(folder+"/"+file):
			found.append(folder+"/"+file)
	for directory in DirAccess.get_directories_at(folder):
		found.append_array(collect_paths(folder+"/"+directory))
	found.sort()
	return found

func _ready() -> void:
	theme=preload("res://scripts/gothic_ui_v273.gd").shared_theme().duplicate() as Theme
	theme.default_font_size=14
	theme.set_font_size("font_size","PopupMenu",14)
	theme.set_constant("v_separation","PopupMenu",4)
	title="Palette laboratory · DEBUG ONLY"
	ok_button_text="Spawn test item"
	dialog_hide_on_ok=false
	var box: VBoxContainer=VBoxContainer.new()
	box.custom_minimum_size=Vector2(344,0)
	box.add_theme_constant_override("separation",5)
	var scroll: ScrollContainer=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size=Vector2(364,240)
	add_child(scroll)
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	warning=Label.new()
	warning.text="TEST ONLY · Overflow drops at your feet. Saving is disabled for this session; relaunch to restore the last save."
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	warning.add_theme_color_override("font_color",Color("e5bd91"))
	box.add_child(warning)
	spawn_options=VBoxContainer.new()
	box.add_child(spawn_options)
	search=LineEdit.new()
	search.placeholder_text="Search item name or ID (e.g. Seraph)"
	spawn_options.add_child(search)
	choices=OptionButton.new()
	choices.fit_to_longest_item=false
	spawn_options.add_child(choices)
	quality=OptionButton.new()
	for name in ["normal","magic","rare","set","unique"]:
		quality.add_item(name.capitalize())
	quality.select(2)
	spawn_options.add_child(quality)
	equip_choice=CheckBox.new()
	equip_choice.text="Equip immediately if wearable"
	equip_choice.button_pressed=true
	spawn_options.add_child(equip_choice)
	var count_row: HBoxContainer=HBoxContainer.new()
	spawn_options.add_child(count_row)
	var quantity: Label=Label.new()
	quantity.text="Copies"
	count_row.add_child(quantity)
	count_field=SpinBox.new()
	count_field.min_value=1
	count_field.max_value=8
	count_field.step=1
	count_field.value=1
	count_row.add_child(count_field)
	use_custom=CheckButton.new()
	use_custom.text="Apply a temporary custom palette"
	box.add_child(use_custom)
	var grid: GridContainer=GridContainer.new()
	grid.columns=3
	box.add_child(grid)
	var swatches: Array[Texture2D]=[]
	for ink in ROLL.PALETTE:
		var icon: GradientTexture2D=GradientTexture2D.new()
		var gradient: Gradient=Gradient.new()
		gradient.set_color(0,ink)
		gradient.set_color(1,ink)
		icon.gradient=gradient
		icon.width=12
		icon.height=12
		swatches.append(icon)
	for i in range(6):
		var choice: OptionButton=OptionButton.new()
		choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for color_index in range(COLOR_NAMES.size()):
			choice.add_icon_item(swatches[color_index],"%d · %s"%[i+1,COLOR_NAMES[color_index]])
		choice.select(7)
		choice.item_selected.connect(func(_index: int):
			use_custom.button_pressed=true
			_queue_preview())
		grid.add_child(choice)
		color_fields.append(choice)
	var presets: HBoxContainer=HBoxContainer.new()
	box.add_child(presets)
	for spec in [["Random",""],["6 blue","777777"],["3 + 3","777888"]]:
		var button: Button=Button.new()
		button.text=spec[0]
		button.pressed.connect(_preset.bind(str(spec[1])))
		presets.add_child(button)
	border_mode=OptionButton.new()
	for name in ["Natural border","Subtle shimmer","Special shimmer","Prismatic preview"]:
		border_mode.add_item(name)
	box.add_child(border_mode)
	border_mode.item_selected.connect(func(index: int):
		if index>0:
			use_custom.button_pressed=true
		_queue_preview())
	var previews: HBoxContainer=HBoxContainer.new()
	box.add_child(previews)
	original_view=PREVIEW.new()
	candidate_view=PREVIEW.new()
	previews.add_child(original_view)
	previews.add_child(candidate_view)
	status=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	search.text_changed.connect(_filter)
	choices.item_selected.connect(func(_index: int): _queue_preview())
	quality.item_selected.connect(func(_index: int): _queue_preview())
	use_custom.toggled.connect(func(_pressed: bool): _queue_preview())
	visibility_changed.connect(_on_visibility_changed)
	confirmed.connect(_spawn)

func open_lab(source: Node) -> void:
	palette_only_v329=false
	if is_instance_valid(border_mode):
		border_mode.show()
	if not OS.is_debug_build() or source==null:
		return
	inventory=source
	editing_item=null
	sample=null
	sample_path=""
	spawn_options.show()
	warning.show()
	ok_button_text="Spawn test item"
	status.text=""
	use_custom.button_pressed=false
	border_mode.select(0)
	if paths.is_empty():
		paths=collect_paths("res://items")
		for path in paths:
			labels[path]=definition_label(path)
	_filter(search.text)
	popup_centered_clamped(Vector2i(420,490),0.90)
	_queue_preview()
	search.grab_focus()

func _filter(query: String) -> void:
	choices.clear()
	matches.clear()
	var tokens: PackedStringArray=query.strip_edges().to_lower().replace("_"," ").replace("'","").split(" ",false)
	for path in paths:
		var label: String=str(labels.get(path,path.get_file().get_basename().replace("_"," ")))
		var normalized: String=(label+" "+path.get_file().get_basename()).to_lower().replace("_"," ").replace("'","")
		var valid: bool=true
		for token in tokens:
			if not normalized.contains(token):
				valid=false
				break
		if valid:
			matches.append(path)
			choices.add_item(label)
	get_ok_button().disabled=matches.is_empty()
	if not matches.is_empty():
		choices.select(0)
	_queue_preview()

# In the editor, read just the resource text; avoid loading every item's
# icon when the workshop opens. Exported resources can use filename fallback.
static func definition_label(path: String) -> String:
	if FileAccess.file_exists(path):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("display_name = "):
				return line.trim_prefix("display_name = ").strip_edges().trim_prefix('"').trim_suffix('"')
	return path.get_file().get_basename().replace("_"," ")

func _preset(code: String) -> void:
	use_custom.button_pressed=true
	var selected_code: String=code if ROLL.valid_code(code) else ROLL.palette_code(GhostCosmeticRNGV152.fresh_uid())
	for i in range(6):
		color_fields[i].select(ROLL.DIGITS.find(selected_code.substr(i,1)))
	_queue_preview()

func _selected_code() -> String:
	if not use_custom.button_pressed:
		return ""
	var result: String=""
	for field in color_fields:
		result+=ROLL.DIGITS.substr(clampi(field.selected,0,11),1)
	return result

func open_editor(source: Node,item: GhostItemInstance,palette_only: bool=false) -> void:
	if not OS.is_debug_build() or source==null or item==null or item.get_slot()=="none":
		return
	inventory=source
	editing_item=item
	palette_only_v329=palette_only
	border_mode.visible=not palette_only
	spawn_options.hide()
	warning.hide()
	ok_button_text="Apply preview"
	status.text="Temporary appearance only · "+item.display_name()
	var code: String=item.debug_palette_code if item.has_debug_palette_preview() else item.effect_palette_code_v303
	_preset(code if ROLL.valid_code(code) else ROLL.palette_code(item.drop_effect_identity()))
	use_custom.button_pressed=true
	border_mode.select(clampi(item.debug_border_tier+1,0,3) if item.has_debug_palette_preview() else 3)
	get_ok_button().disabled=false
	popup_centered_clamped(Vector2i(420,390),0.90)
	_queue_preview()

func _on_visibility_changed() -> void:
	if visible:
		_queue_preview()
	else:
		original_view.call("clear_sample")
		candidate_view.call("clear_sample")
		sample=null
		sample_path=""
		preview_source_key=""
		original_sample=null
		candidate_sample=null

func _queue_preview() -> void:
	if not visible or preview_pending:
		return
	preview_pending=true
	call_deferred("_refresh_preview")

func _ensure_sample() -> GhostItemInstance:
	if editing_item!=null:
		return editing_item
	if choices.selected<0 or choices.selected>=matches.size():
		return null
	var path: String=matches[choices.selected]
	var rank: String=quality.get_item_text(quality.selected).to_lower()
	if sample!=null and path==sample_path and rank==sample_quality:
		return sample
	var definition: GhostItemData=load(path) as GhostItemData
	sample=inventory.make_palette_test_sample(definition,rank)
	sample_path=path
	sample_quality=rank
	return sample

func _refresh_preview() -> void:
	preview_pending=false
	if not visible or not is_instance_valid(inventory):
		return
	var source: GhostItemInstance=_ensure_sample()
	if source==null:
		original_view.call("clear_sample")
		candidate_view.call("clear_sample")
		return
	var source_key: String=source.presentation_key()
	if preview_source_key!=source_key or original_sample==null or candidate_sample==null:
		original_sample=source.debug_preview_copy()
		candidate_sample=source.debug_preview_copy()
		preview_source_key=source_key
	if palette_only_v329:
		candidate_sample.set_admin_palette_v329(_selected_code())
	else:
		candidate_sample.set_debug_palette_preview(_selected_code(),border_mode.selected-1)
	original_view.call("show_sample",original_sample,"CURRENT" if editing_item!=null else "SAMPLE")
	candidate_view.call("show_sample",candidate_sample,"PREVIEW")

func _spawn() -> void:
	if not OS.is_debug_build() or not is_instance_valid(inventory):
		return
	var code: String=_selected_code()
	var tier: int=border_mode.selected-1
	if editing_item!=null:
		if not (inventory.contents.has(editing_item) or inventory.vault.has(editing_item)):
			status.text="Item is no longer owned."
			return
		var applied: bool=editing_item.set_admin_palette_v329(code) if palette_only_v329 else editing_item.set_debug_palette_preview(code,tier)
		if applied:
			palette_applied.emit(editing_item)
			hide()
		return
	if choices.selected<0 or choices.selected>=matches.size():
		return
	var definition: GhostItemData=load(matches[choices.selected]) as GhostItemData
	if definition==null:
		spawn_failed.emit("Not an item definition.")
		return
	var first: GhostItemInstance=_ensure_sample()
	var made: int=0
	var dropped: int=0
	var first_spawned: GhostItemInstance
	var world: Node=get_tree().current_scene
	for i in range(int(count_field.value)):
		var seed_value: int=first.item_seed if i==0 and first!=null else 0
		var uid: String=first.cosmetic_uid if i==0 and first!=null else ""
		var item: GhostItemInstance
		if is_instance_valid(world) and world.has_method("spawn_admin_test_item"):
			item=world.call("spawn_admin_test_item",definition,quality.get_item_text(quality.selected).to_lower(),seed_value,uid,code,tier)
		else:
			item=inventory.spawn_palette_test_item(definition,quality.get_item_text(quality.selected).to_lower(),false,seed_value,uid,"",Vector2.ZERO,code,tier)
		if item==null:
			break
		if inventory.contents.has(item):
			if first_spawned==null:
				first_spawned=item
		else:
			dropped+=1
		made+=1
	if made==0:
		status.text=inventory.last_add_failure if not inventory.last_add_failure.is_empty() else "Test item unavailable."
		spawn_failed.emit(status.text)
		return
	if first_spawned!=null:
		if equip_choice.button_pressed:
			inventory.equip_at(inventory.contents.find(first_spawned))
		inventory.contents_changed.emit()
		inventory.equipment_changed.emit()
		item_spawned.emit(first_spawned)
	status.text="Spawned %d / %d · %d backpack · %d ground · TEST ONLY"%[made,int(count_field.value),made-dropped,dropped]
	sample=null
	sample_path=""
	_queue_preview()
