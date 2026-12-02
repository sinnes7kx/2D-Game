@tool
extends Node2D
## Editor-owned treasure cache. Each chest can drop a reproducible roll once.
@export var interaction_name: String = "Open the forgotten coffer"
@export var chest_id: String = ""
@export var loot_data: GhostItemData
@export var loot_seed: int = 101
@export_enum("random", "normal", "magic", "rare", "set", "unique") var guaranteed_quality: String = "random"
@export var opened: bool = false
@export var closed_art: Texture2D
@export var opened_art: Texture2D
var elapsed: float = 0.0
const DEFAULT_CLOSED: Texture2D=preload("res://assets/world/props/briar_rosewood_coffer.png")
const DEFAULT_OPEN: Texture2D=preload("res://assets/world/props/briar_rosewood_coffer_open.png")
const SOFT=preload("res://scripts/atmosphere_textures_v278.gd")

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("treasure_chest")

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func active_art() -> Texture2D:
	var selected: Texture2D=opened_art if opened else closed_art
	return selected if selected!=null else (DEFAULT_OPEN if opened else DEFAULT_CLOSED)

func _draw() -> void:
	var breath: float=0.85+0.15*sin(elapsed*2.0)
	draw_texture_rect(SOFT.shadow(),Rect2(-44,-1,88,30),false,Color(0.035,0.025,0.04,0.58))
	draw_texture_rect(SOFT.dust(),Rect2(-42,-53,84,78),false,Color(0.73,0.51,0.88,(0.045 if opened else 0.13)*breath))
	draw_texture_rect(active_art(),Rect2(-36,-49,72,72),false)
