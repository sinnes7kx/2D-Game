extends PanelContainer
## Codex and presentation settings. No crafting or item mutation.
signal menu_action_requested(action: String)
var settings_scroll: ScrollContainer
var settings_buttons: Dictionary={}
var section_tabs: Dictionary={}
const SETTINGS: Dictionary={
	"graphics":"Graphics profile", "shadows":"Shadow quality", "atmosphere":"World atmosphere",
	"grade":"Gothic filter", "cloth":"Hair / dress motion",
	"shake":"Camera shake", "sound":"Impact sounds", "ambience":"Ambient sound", "music":"Music volume", "fps":"Performance readout"
}
var inventory: Node
var heading: Label
var content: RichTextLabel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -390.0
	offset_right = 390.0
	offset_top = -235.0
	offset_bottom = 235.0
	preload("res://scripts/gothic_ui_v273.gd").apply(self)
	preload("res://scripts/gothic_ui_v273.gd").frame(self)
	var stack: VBoxContainer = VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",10)
	var top: HBoxContainer = HBoxContainer.new()
	stack.add_child(top)
	var balance: Control=Control.new()
	balance.custom_minimum_size.x=30.0
	top.add_child(balance)
	heading = Label.new()
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preload("res://scripts/gothic_ui_v273.gd").title(heading)
	heading.add_theme_font_size_override("font_size",22)
	top.add_child(heading)
	var close: Button = Button.new()
	preload("res://scripts/gothic_ui_v273.gd").style_close(close)
	close.pressed.connect(hide)
	top.add_child(close)
	var tabs: HBoxContainer = HBoxContainer.new()
	stack.add_child(tabs)
	for section in ["Menu","Discoveries","Effects","Combos"]:
		var button: Button = Button.new()
		button.text = section
		button.toggle_mode=true
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		section_tabs[section]=button
		button.pressed.connect(show_section.bind(section))
		tabs.add_child(button)
	content = RichTextLabel.new()
	content.bbcode_enabled = false
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size = Vector2(0,270)
	content.add_theme_font_size_override("normal_font_size",16)
	stack.add_child(content)
	_build_settings(stack)
	hide()

func show_section(section: String) -> void:
	for key in section_tabs:
		section_tabs[key].set_pressed_no_signal(key==section)
	settings_scroll.visible=section=="Menu"
	content.visible=section!="Menu"
	heading.text = "Codex" if section in ["Discoveries","Effects","Combos"] else section
	match section:
		"Discoveries":
			var lines: Array[String] = ["RAREST ORIGINAL FINDS","Ordered by rarest cosmetic channel, then remaining channels. Not combined drop odds.",""]
			var entries: Array = inventory.get("codex_discoveries") if inventory != null else []
			if entries.is_empty():
				lines.append("New local finds will appear here. Earlier finds without a journal record are not retroactively certified.")
			for i in range(entries.size()):
				var entry: Dictionary = entries[i]
				lines.append("%d. %s · %s" % [i+1,str(entry.get("name","Unknown")),str(entry.get("origin","")).replace("_"," ").capitalize()])
				lines.append("    Original roll: "+str(entry.get("code","")))
			content.text = "\n".join(lines)
		"Effects":
			content.text = "WEAPON EFFECTS\n\nMaterial and particle rarity: independent seeded appearance channels.\nSignature: rare additional visual motif.\nGlow and palette: illumination, colors and motion.\nSurface: physical material finish.\nRegional imprint: where a find was born.\n\nCosmetic effects do not automatically increase damage. Owner-selected illumination and rerolls do not change the original discovery record. Inspect an item for its specific roll."
		"Combos":
			content.text = "COMBAT COMBINATIONS\n\nMouse1 × 3 — light attack chain.\nMouse1 × 2 → Mouse2 — heavy finisher.\nBackstep → Mouse2 — lunge during the follow-up window.\nConfirmed evade → attack — precision counter.\nJump → Mouse2 — aerial heavy attack.\nShift + Mouse2 — equipped unique skill, when available.\n\nWeapon type, stamina, timing and actual contact matter."
		"Reliquary":
			content.text = "THE ROSE RELIQUARY\n\nReserved for future item transmutation and recipes.\n\nCrafting is not enabled. No items can be inserted, consumed or rerolled here yet."
		"Menu":
			menu_action_requested.emit("refresh")
		_:
			content.text = ""
	show()

func _build_settings(stack: VBoxContainer) -> void:
	settings_scroll=ScrollContainer.new()
	settings_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(settings_scroll)
	var rows: VBoxContainer=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",5)
	settings_scroll.add_child(rows)
	var note: Label=Label.new()
	note.text="Display, atmosphere and audio"
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(note)
	var grid: GridContainer=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",24)
	grid.add_theme_constant_override("v_separation",12)
	rows.add_child(grid)
	for action in SETTINGS:
		var row: HBoxContainer=HBoxContainer.new()
		row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var setting_plate: PanelContainer=PanelContainer.new()
		setting_plate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		setting_plate.add_theme_stylebox_override("panel",preload("res://scripts/gothic_material_v274.gd").compact_panel_style(6))
		grid.add_child(setting_plate)
		setting_plate.add_child(row)
		var label: Label=Label.new()
		label.text=SETTINGS[action]
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button: Button=Button.new()
		button.custom_minimum_size=Vector2(120,40)
		button.text="—"
		button.pressed.connect(_request_setting.bind(str(action)))
		row.add_child(button)
		settings_buttons[action]=button
	var controls: Button=Button.new()
	controls.text="Controls & combat guide"
	controls.pressed.connect(_request_setting.bind("controls"))
	rows.add_child(controls)
	settings_scroll.hide()

func _request_setting(action: String) -> void:
	menu_action_requested.emit(action)

func refresh_menu_values(values: Dictionary) -> void:
	for action in settings_buttons:
		var button: Button=settings_buttons[action]
		button.text=str(values.get(action,"—"))
		button.disabled=not values.has(action)
