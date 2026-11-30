extends Node2D
## Invisible, editor-positioned interaction anchors over the existing paintings.
## No new loot, item ownership, save state or permanent HUD markers.
@export_enum("inspect", "rest", "hearth") var action: String = "inspect"
@export var prompt: String = "Examine"
@export var description: String = ""
@export var fireplace_path: NodePath

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("home_interaction")

func prompt_text() -> String:
	if action == "hearth":
		var fire := get_node_or_null(fireplace_path) as Node2D
		if fire != null:
			return "E  DAMPEN FIRE" if fire.visible else "E  LIGHT FIRE"
	return "E  " + prompt.to_upper()

func interact() -> String:
	if action != "hearth":
		return description
	var fire := get_node_or_null(fireplace_path) as Node2D
	if fire == null:
		return "THE HEARTH IS COLD"
	fire.visible = not fire.visible
	# A dark hearth must not ignite arrows through the invisible fire source.
	if fire.visible:
		fire.add_to_group("arrow_fire_source_v272")
	else:
		fire.remove_from_group("arrow_fire_source_v272")
	return "THE HEARTH GLOWS" if fire.visible else "THE HEARTH GROWS QUIET"
