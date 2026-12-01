extends RefCounted

# Keep modal pause and inventory visibility separate. Older/test HUDs
# that only expose is_menu_open retain their original pause behavior.
static func world_paused(ui: Node) -> bool:
	if not is_instance_valid(ui):
		return false
	if ui.has_method("is_gameplay_paused"):
		return bool(ui.call("is_gameplay_paused"))
	return bool(ui.call("is_menu_open")) if ui.has_method("is_menu_open") else false

static func allows_walk(equipment_open: bool, modal: bool, cursor_item: bool, typing: bool) -> bool:
	return equipment_open and not modal and not cursor_item and not typing

# Text editing must own printable keys before inventory/global shortcuts.
# Escape remains available to the existing cancel/close path.
static func text_owns_key(event: InputEvent,typing: bool) -> bool:
	return typing and event is InputEventKey and event.keycode!=KEY_ESCAPE

static func inventory_tab_shortcut(event: InputEvent,compact_open: bool,typing: bool) -> bool:
	return compact_open and not typing and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB and event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed

# Native UI actions are used only when an explicit grid has focus.
static func grid_direction(event: InputEvent) -> Vector2i:
	if event.is_action_pressed("ui_left",true):
		return Vector2i.LEFT
	if event.is_action_pressed("ui_right",true):
		return Vector2i.RIGHT
	if event.is_action_pressed("ui_up",true):
		return Vector2i.UP
	if event.is_action_pressed("ui_down",true):
		return Vector2i.DOWN
	return Vector2i.ZERO

static func clamp_cell(cell: Vector2i,columns: int,rows: int) -> Vector2i:
	return Vector2i(clampi(cell.x,0,columns-1),clampi(cell.y,0,rows-1))

static func centered_panel(screen: Vector2,natural: Vector2) -> Dictionary:
	var available: Vector2=(screen-Vector2(24,24)).max(Vector2.ONE)
	var fit: float=minf(1.0,minf(available.x/maxf(1.0,natural.x),available.y/maxf(1.0,natural.y)))
	return {"scale":fit,"position":(screen-natural*fit)*0.5}

static func window_open(window: Window) -> bool:
	return is_instance_valid(window) and window.visible

# An inspect gesture is read-only and never uses an unrelated stale selection.
static func inspect_gesture(event: InputEvent,typing: bool) -> bool:
	if typing:
		return false
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode==KEY_P and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed
	return event is InputEventMouseButton and event.pressed and event.shift_pressed and event.button_index==MOUSE_BUTTON_RIGHT
