extends ConfirmationDialog
## Debug-only item laboratory. No production item or save is minted.
signal item_spawned(item: GhostItemInstance)
signal spawn_failed(message: String)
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
		if file.ends_with(".tres") and not found.has(folder+"/"+file):
			found.append(folder+"/"+file)
	for directory in DirAccess.get_directories_at(folder):
		found.append_array(collect_paths(folder+"/"+directory))
	found.sort()
	return found

func _ready() -> void:
	title="Palette laboratory · DEBUG ONLY"
	ok_button_text="Spawn test item"
	dialog_hide_on_ok=true
	var box: VBoxContainer=VBoxContainer.new()
	box.custom_minimum_size=Vector2(470,0)
	add_child(box)
	var warning: Label=Label.new()
	warning.text="Testing session: all inventory, ground drops and story changes after spawning are unsaved. Relaunch to restore the last saved collection. Unsaved progress will be lost. Test items are not genuine drops."
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	warning.add_theme_color_override("font_color",Color("e5bd91"))
	box.add_child(warning)
	search=LineEdit.new()
	search.placeholder_text="Search item name or ID (e.g. Seraph)"
	box.add_child(search)
	choices=OptionButton.new()
	choices.fit_to_longest_item=false
	box.add_child(choices)
	quality=OptionButton.new()
	for name in ["normal","magic","rare","set","unique"]:
		quality.add_item(name.capitalize())
	quality.select(2)
	box.add_child(quality)
	equip_choice=CheckBox.new()
	equip_choice.text="Equip immediately if wearable"
	equip_choice.button_pressed=true
	box.add_child(equip_choice)
	search.text_changed.connect(_filter)
	confirmed.connect(_spawn)

func open_lab(source: Node) -> void:
	if not OS.is_debug_build() or source==null:
		return
	inventory=source
	if paths.is_empty():
		paths=collect_paths("res://items")
	_filter(search.text)
	popup_centered(Vector2i(500,280))
	search.grab_focus()

func _filter(query: String) -> void:
	choices.clear()
	matches.clear()
	var tokens: PackedStringArray=query.strip_edges().to_lower().replace("_"," ").split(" ",false)
	for path in paths:
		var label: String=path.get_file().get_basename().replace("_"," ")
		var normalized: String=label.to_lower()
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

func _spawn() -> void:
	if not OS.is_debug_build() or inventory==null or choices.selected<0 or choices.selected>=matches.size():
		return
	var definition: GhostItemData=load(matches[choices.selected]) as GhostItemData
	if definition==null:
		spawn_failed.emit("Not an item definition.")
		return
	var item: GhostItemInstance=inventory.spawn_palette_test_item(definition,quality.get_item_text(quality.selected).to_lower(),equip_choice.button_pressed)
	if item==null:
		spawn_failed.emit("No room for test item. Free a fitting backpack space.")
		return
	item_spawned.emit(item)
