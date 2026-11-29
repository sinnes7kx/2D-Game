@tool
extends Sprite2D
## Optional until the original raster asset is committed. Never substitute
## another room's painting or allow entry to an unpainted room.
const ART_PATH: String="res://assets/world/drowned_rose_reliquary.webp"
const ROOM_SIZE: Vector2i=Vector2i(3344,1882)

static func available() -> bool:
	return ResourceLoader.exists(ART_PATH,"Texture2D") and ResourceLoader.exists("res://assets/world/drowned_rose_gate.webp","Texture2D")

func prepare_art() -> bool:
	if texture!=null:
		return Vector2i(texture.get_size())==ROOM_SIZE
	if not available():
		return false
	var painted: Texture2D=ResourceLoader.load(ART_PATH,"Texture2D") as Texture2D
	if painted==null or Vector2i(painted.get_size())!=ROOM_SIZE:
		return false
	texture=painted
	return true

func _ready() -> void:
	prepare_art()
