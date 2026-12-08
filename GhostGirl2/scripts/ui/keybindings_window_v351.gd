extends Window
const BINDINGS = preload("res://scripts/input/keybindings_v351.gd")
var buttons: Dictionary = {}
var capture_action: String = ""
var status: Label

func _ready() -> void:
	title = "Controls · Customize keys"
	theme = preload("res://scripts/gothic_ui_v273.gd").shared_theme()
	transient = true
	exclusive = true
	close_requested.connect(_close)
	var surface: Panel=Panel.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_theme_stylebox_override("panel",preload("res://scripts/gothic_material_v274.gd").compact_panel_style(10))
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","top","right","bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 12)
	var stack := VBoxContainer.new()
	margin.add_child(stack)
	var note := Label.new()
	note.text = "Select an action, then press a key or mouse button. Esc cancels."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(note)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for action in BINDINGS.ACTIONS:
		if not InputMap.has_action(action):
			continue
		var line := HBoxContainer.new()
		rows.add_child(line)
		var label := Label.new()
		label.text = str(BINDINGS.LABELS[action])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(label)
		var button := Button.new()
		button.custom_minimum_size.x = 170
		button.pressed.connect(_capture.bind(action))
		line.add_child(button)
		buttons[action] = button
	var bottom := HBoxContainer.new()
	stack.add_child(bottom)
	var reset := Button.new()
	reset.text = "Restore defaults"
	reset.pressed.connect(_reset)
	bottom.add_child(reset)
	var done := Button.new()
	done.text = "Done"
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done.pressed.connect(_close)
	bottom.add_child(done)
	_refresh()

func _capture(action: String) -> void:
	capture_action = action
	status.text = "Press a new binding for " + str(BINDINGS.LABELS[action])
	_refresh()

func _refresh() -> void:
	for action in buttons:
		buttons[action].text = "Press input…" if capture_action == action else BINDINGS.label(action)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if capture_action.is_empty():
			_close()
		else:
			capture_action = ""
			status.text = "Cancelled"
			_refresh()
		set_input_as_handled()
		return
	if capture_action.is_empty():
		return
	if not ((event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed)):
		return
	var error: String = BINDINGS.set_binding(capture_action, event)
	status.text = "Saved" if error.is_empty() else error
	if error.is_empty():
		capture_action = ""
	_refresh()
	set_input_as_handled()

func _reset() -> void:
	capture_action = ""
	status.text = "Defaults restored" if BINDINGS.reset() else "Could not save defaults"
	_refresh()

func _close() -> void:
	capture_action = ""
	hide()
