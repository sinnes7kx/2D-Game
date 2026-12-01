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
