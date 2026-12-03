extends Node2D
## Room-owned darkness; old room removal also removes its CanvasModulate.
const AMBIENT: Color=Color(0.13,0.135,0.18,1.0)
var room_root: Node2D
static var lantern_enabled: bool=true

static func is_catacomb(key: String) -> bool:
	return key.begins_with("catacomb_ashen_")

func _ready() -> void:
	var darkness:=CanvasModulate.new()
	darkness.name="DungeonAmbient"
	darkness.color=AMBIENT
	add_child(darkness)
	if not is_instance_valid(room_root):
		return
	var walls: Node=room_root.get_node_or_null("Collisions/Walls")
	if walls==null:
		return
	for node in walls.get_children():
		var wall: CollisionPolygon2D=node as CollisionPolygon2D
		if wall==null or wall.disabled or wall.polygon.size()<3:
			continue
		var occluder:=LightOccluder2D.new()
		var shape:=OccluderPolygon2D.new()
		shape.polygon=wall.polygon
		shape.closed=true
		occluder.occluder=shape
		add_child(occluder)
		occluder.global_transform=wall.global_transform
