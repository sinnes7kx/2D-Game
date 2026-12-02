@tool
extends Node2D
## World pickup placed as editable scene instance in each room.
@export var item_data: GhostItemData
@export var interaction_name: String = "Collect treasure"
@export var pickup_id: String = ""
@export var item_seed: int = 1
@export_range(0.1, 4.0) var aura_scale: float = 1.0
var pulse: float = 0.0
const SOFT=preload("res://scripts/atmosphere_textures_v278.gd")
const SPARK: Texture2D=preload("res://assets/effects/status_v326/stagger.png")

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("collectible")

func _process(delta: float) -> void:
	pulse += delta
	queue_redraw()
	if has_node("KeyArt"):
		$KeyArt.position.y = sin(pulse * 2.2) * 3.0

func _draw() -> void:
	var strength: float = 0.22 + 0.10 * sin(pulse * 2.0)
	var extent: Vector2=Vector2(64,64)*aura_scale
	draw_texture_rect(SOFT.dust(),Rect2(-extent*0.5,extent),false,Color(0.91,0.71,0.99,strength*0.6))
	for i in range(3):
		var t: float=fposmod(pulse*0.36+float(i)/3.0,1.0)
		var pos: Vector2=Vector2(sin(float(i)*2.4+t*2.0)*20.0,-t*31.0)*aura_scale
		var spark_size: Vector2=Vector2(9,9)*aura_scale
		draw_texture_rect(SPARK,Rect2(pos-spark_size*0.5,spark_size),false,Color(0.88,0.79,1.0,sin(PI*t)*0.55))
