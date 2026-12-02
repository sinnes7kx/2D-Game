@tool
extends Node2D
const ATMOSPHERE = preload("res://scripts/atmosphere_settings_v278.gd")
const SOFT_TEXTURES = preload("res://scripts/atmosphere_textures_v278.gd")
const SHRINE_ART: Texture2D = preload("res://assets/world/props/ember_shrine_stone.png")
const FLAME: Texture2D=preload("res://assets/effects/status_v326/ember.png")
const HALO: Texture2D=preload("res://assets/effects/status_v326/halo.png")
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
	var breath: float=0.84+0.13*sin(clock*2.8)
	draw_texture_rect(SOFT_TEXTURES.shadow(),Rect2(-56,-10,112,46),false,Color(0.035,0.025,0.055,0.62))
	draw_texture_rect(SHRINE_ART,Rect2(-36,-54,72,72),false)
	var glow: float=0.32 if activated else 0.18
	draw_texture_rect(SOFT_TEXTURES.dust(),Rect2(-27,-62,54,54),false,Color(1.0,0.66,0.42,glow*breath))
	var flame_size: Vector2=Vector2(19.0,33.0)*breath
	draw_texture_rect(FLAME,Rect2(Vector2(0,-37)-flame_size*0.5,flame_size),false,Color(1.0,0.93,0.81,0.86))
	if activated:
		draw_texture_rect(HALO,Rect2(-44,-4,88,25),false,Color(1.0,0.89,0.72,0.26+0.08*sin(clock*1.8)))
