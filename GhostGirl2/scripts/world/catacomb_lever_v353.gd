@tool
extends StaticBody2D
@export var target_path: NodePath
@export var hook_only := false
@export var action_text: String = "PULL LEVER"
var pulled: bool = false
func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	if not Engine.is_editor_hint():
		add_to_group("hook_switch")
		if not hook_only:
			add_to_group("interactable")
			add_to_group("dungeon_lever_v354")
func restore_from_inventory(_value: Node) -> void:
	var target: Node = get_node_or_null(target_path)
	if target != null and target.has_method("pull_open_v353"):
		pulled = bool(target.get("opened"))
	queue_redraw()

func on_hook_latched() -> void:
	var target: Node = get_node_or_null(target_path)
	if target == null:
		return
	if target.has_method("pull_open_v353"):
		pulled = bool(target.call("pull_open_v353")) or pulled
	elif target.has_method("trigger_manual_v354"):
		pulled = bool(target.call("trigger_manual_v354")) or pulled
	queue_redraw()
func hook_prompt() -> String:
	return "PULL THE RUSTED LEVER" if action_text == "PULL LEVER" else action_text
func _draw() -> void:
	if hook_only:
		var drop := Vector2(0, 9.0 if pulled else 0.0)
		for index in range(5):
			var link := drop + Vector2(0.0, -31.0 + index * 6.0)
			draw_arc(link, 4.0, 0.0, TAU, 12, Color("66503d"), 2.4, true)
		draw_circle(drop, 15.0, Color("2a201b"), false, 6.0, true)
		draw_arc(drop, 13.0, 0.0, TAU, 30, Color("c4945d"), 3.0, true)
		draw_arc(drop, 13.0, 3.5, 5.3, 10, Color("f5cb91"), 2.0, true)
		return
	draw_circle(Vector2.ZERO,17.0,Color("3c3033"))
	draw_circle(Vector2.ZERO,13.0,Color("927660"),false,3.0,true)
	draw_line(Vector2.ZERO,Vector2(12,-18) if pulled else Vector2(-12,-18),Color("b8a18a"),5.0,true)
	draw_circle(Vector2(12,-18) if pulled else Vector2(-12,-18),5.0,Color("d1aa80"))
