extends RefCounted
## Remap gameplay actions, not UI/debug shortcuts. Preserve controller events.
const FILE = "user://ghost_girl_keybindings_v351.cfg"
const ACTIONS = ["left","right","up","down","sprint","sneak","dodge","jump","interact","drop","throw","hook_object","hook_anchor","attack_light","attack_heavy","parry","use_dew","target_lock","skill_special","corpse_drag","lantern_toggle","cast_rain"]
const LABELS = {"left":"Move left","right":"Move right","up":"Move up","down":"Move down","sprint":"Sprint","sneak":"Sneak (hold)","dodge":"Backstep","jump":"Jump","interact":"Interact","drop":"Drop object","throw":"Throw object","hook_object":"Rose-hook pull","hook_anchor":"Rose-hook traverse","attack_light":"Light attack","attack_heavy":"Heavy attack","parry":"Parry","use_dew":"Heal","target_lock":"Target lock","skill_special":"Unique skill","corpse_drag":"Drag / release body","lantern_toggle":"Dungeon lantern","cast_rain":"Rain"}
static var defaults: Dictionary = {}
static var installed: bool = false

static func clean(event: InputEvent) -> InputEvent:
	var result: InputEvent
	if event is InputEventKey:
		var key := InputEventKey.new()
		key.physical_keycode = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		key.shift_pressed = event.shift_pressed and key.physical_keycode != KEY_SHIFT
		key.ctrl_pressed = event.ctrl_pressed and key.physical_keycode != KEY_CTRL
		key.alt_pressed = event.alt_pressed and key.physical_keycode != KEY_ALT
		key.meta_pressed = event.meta_pressed
		result = key
	elif event is InputEventMouseButton:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = event.button_index
		mouse.shift_pressed = event.shift_pressed
		mouse.ctrl_pressed = event.ctrl_pressed
		mouse.alt_pressed = event.alt_pressed
		mouse.meta_pressed = event.meta_pressed
		result = mouse
	if result != null:
		result.device = -1
	return result

static func keyboard_events(action: String) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			events.append(event)
	return events

static func replace_events(action: String, events: Array) -> void:
	for event in keyboard_events(action):
		InputMap.action_erase_event(action, event)
	for event in events:
		if event is InputEventKey or event is InputEventMouseButton:
			var normalized: InputEvent = clean(event)
			if normalized != null:
				InputMap.action_add_event(action, normalized)

static func install() -> void:
	if not InputMap.has_action("sneak"):
		InputMap.add_action("sneak")
		var ctrl := InputEventKey.new()
		ctrl.physical_keycode = KEY_CTRL
		InputMap.action_add_event("sneak", ctrl)
	if not InputMap.has_action("corpse_drag"):
		InputMap.add_action("corpse_drag")
		var key := InputEventKey.new()
		key.physical_keycode = KEY_V
		InputMap.action_add_event("corpse_drag", key)
	if not InputMap.has_action("lantern_toggle"):
		InputMap.add_action("lantern_toggle")
		var lantern_key:=InputEventKey.new()
		lantern_key.physical_keycode=KEY_J
		InputMap.action_add_event("lantern_toggle",lantern_key)
	if not InputMap.has_action("cast_rain"):
		InputMap.add_action("cast_rain")
		var rain_key := InputEventKey.new()
		rain_key.physical_keycode = KEY_K
		InputMap.action_add_event("cast_rain", rain_key)
	if not installed:
		for action in ACTIONS:
			if InputMap.has_action(action):
				defaults[action] = keyboard_events(action).duplicate(true)
		installed = true
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	for action in defaults:
		var events: Variant = cfg.get_value("bindings", action, defaults[action])
		replace_events(action, events if events is Array and not events.is_empty() else defaults[action])

static func conflict(action: String, event: InputEvent) -> String:
	for other in ACTIONS:
		if other == action or not InputMap.has_action(other):
			continue
		for existing in keyboard_events(other):
			if existing.is_match(event, true):
				return str(LABELS.get(other, other))
	return ""

static func set_binding(action: String, event: InputEvent) -> String:
	if not defaults.has(action):
		return "Unknown action"
	var normalized: InputEvent = clean(event)
	if normalized == null:
		return "Unsupported input"
	if normalized is InputEventKey and normalized.physical_keycode in [KEY_ESCAPE, KEY_TAB, KEY_H, KEY_I, KEY_B, KEY_M]:
		return "Reserved menu key"
	if normalized is InputEventMouseButton and normalized.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
		return "Wheel is reserved for target cycling and menus"
	var other: String = conflict(action, normalized)
	if not other.is_empty():
		return "Already used by " + other
	var before: Array[InputEvent] = keyboard_events(action)
	replace_events(action, [normalized])
	if not save():
		replace_events(action, before)
		return "Could not save bindings"
	return ""

static func save() -> bool:
	var cfg := ConfigFile.new()
	for action in defaults:
		cfg.set_value("bindings", action, keyboard_events(action))
	return cfg.save(FILE) == OK

static func reset() -> bool:
	var before: Dictionary = {}
	for action in defaults:
		before[action] = keyboard_events(action)
		replace_events(action, defaults[action])
	if save():
		return true
	for action in before:
		replace_events(action, before[action])
	return false

static func label(action: String) -> String:
	var parts: PackedStringArray = []
	for event in keyboard_events(action):
		parts.append(event.as_text().trim_suffix(" (Physical)").trim_suffix(" - Physical"))
	return " / ".join(parts)
