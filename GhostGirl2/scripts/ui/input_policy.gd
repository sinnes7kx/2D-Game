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
