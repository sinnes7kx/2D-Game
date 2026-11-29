@tool
extends "res://scripts/rose_switch.gd"
## Two separately discovered seals open one physical chapel gate. The
## existing rose-hook targeting and gate presentation remain authoritative.
@export var required_ids: Array[String]=[]
@export var seal_name: String="Rose"

func restore_secret(inventory: Node) -> void:
	save_inventory=inventory
	activated=inventory!=null and inventory.has_collected(discovery_id)
	_refresh_gate()
	queue_redraw()

func _refresh_gate() -> void:
	var gate: Node=get_node_or_null(gate_path)
	if gate==null or not gate.has_method("set_open"):
		return
	var unlocked: bool=save_inventory!=null and required_ids.size()==2
	if unlocked:
		for key in required_ids:
			if not save_inventory.has_collected(key):
				unlocked=false
				break
	gate.call("set_open",unlocked)

func hook_prompt() -> String:
	return "" if activated else "F  RELEASE THE "+seal_name.to_upper()+" SEAL"

func on_hook_latched() -> void:
	if activated or Engine.is_editor_hint() or not is_instance_valid(save_inventory):
		return
	if not save_inventory.commit_discovery(discovery_id):
		_announce("THE SEAL REMAINS CLOSED · SAVE UNAVAILABLE")
		return
	activated=true
	_refresh_gate()
	queue_redraw()
	var gate: Node=get_node_or_null(gate_path)
	_announce("THE DROWNED CHAPEL OPENS" if gate!=null and bool(gate.get("open")) else seal_name.to_upper()+" SEAL RELEASED · SEEK THE OTHER ROSE")

func _announce(message: String) -> void:
	var current: Node=get_tree().current_scene
	if current!=null and current.has_node("HUD"):
		current.get_node("HUD").call("show_pickup",message)
