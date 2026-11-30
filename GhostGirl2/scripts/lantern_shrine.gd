@tool
extends Node2D
const ATMOSPHERE = preload("res://scripts/atmosphere_settings_v278.gd")
const SOFT_TEXTURES = preload("res://scripts/atmosphere_textures_v278.gd")
const SHRINE_ART: Texture2D = preload("res://assets/world/props/ember_shrine_stone.png")
## Editable restful checkpoint. E heals, replenishes dew, and stores the
## current room/position for a safe return on defeat. No dialogue required.
@export var interaction_name: String = "Rest at the ember shrine"
@export var shrine_id: String = "ash_shrine"
@export var activated: bool = false
var clock: float = 0.0

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("rest_shrine")

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var warmth: Color = Color("b59a79") if not activated else Color("d9bca1")
	if Engine.is_editor_hint() or ATMOSPHERE.strength()<=0.0:
		draw_circle(Vector2(0,13),39,Color(0.04,0.035,0.04,0.49))
	else:
		draw_texture_rect(SOFT_TEXTURES.shadow(),Rect2(-56,-10,112,46),false,Color(0.035,0.025,0.055,0.62))
	# Static engraved stone and iron body; flame and activation stay live.
	draw_texture_rect(SHRINE_ART, Rect2(-36, -54, 72, 72), false)
	var breath: float = 0.80 + 0.16 * sin(clock * 3.0)
	draw_circle(Vector2(0,-33), 13 * breath, Color(0.85, 0.54, 0.36, 0.10))
	draw_circle(Vector2(0,-33), 6 * breath, warmth)
	draw_circle(Vector2(0,-34), 3, Color(1, 0.85, 0.68, 0.94))
	if activated:
		draw_arc(Vector2.ZERO, 44, clock * 0.2, clock * 0.2 + PI, 26, Color(0.92,0.74,0.59,0.4), 2.0, true)
