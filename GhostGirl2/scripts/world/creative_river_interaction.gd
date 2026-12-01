@tool
extends Node2D
@export_enum("rope", "carpenter") var role: String = "rope"
@export var display_title: String = "A quiet discovery"
@export var artwork: Texture2D
@export var artwork_scale: float = 1.0
@export var controller_path: NodePath
func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("creative_river_interaction")

func prompt_text() -> String:
	return "E  SPEAK" if role == "carpenter" else ""

func interact() -> String:
	var controller: Node = get_node_or_null(controller_path)
	if controller == null:
		return ""
	return str(controller.call("ask_carpenter" if role == "carpenter" else "recover_rope"))

func _draw() -> void:
	if artwork != null:
		var size: Vector2 = artwork.get_size() * artwork_scale
		draw_texture_rect(artwork,Rect2(Vector2(-size.x * 0.5,-size.y),size),false)
