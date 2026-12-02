@tool
extends Node2D
const RELIQUARY_ART: Texture2D = preload("res://assets/world/props/frost_reliquary_crystal.png")
const SPARK: Texture2D=preload("res://assets/effects/status_v326/stagger.png")
const HALO: Texture2D=preload("res://assets/effects/status_v326/halo.png")
const SOFT=preload("res://scripts/atmosphere_textures_v278.gd")
## Editable Moonwake Crypt spell-discovery altar; unlock stored with inventory.
@export var discovery_id: String = "v125_moonfall_unlocked"
var learned: bool = false
var clock: float = 0.0

func _ready() -> void:
    if not Engine.is_editor_hint():
        add_to_group("moonfall_shrine")
        add_to_group("interactable")

func restore_from_inventory(inv: Node) -> void:
    learned = inv != null and inv.has_collected(discovery_id)

func _process(delta: float) -> void:
    clock += delta
    queue_redraw()

func _draw() -> void:
    var pearl: Color = Color("c7dbf5")
    var glow: float = 0.5 + 0.5 * sin(clock * 1.7)
    draw_texture_rect(SOFT.dust(),Rect2(-46,-79,92,98),false,Color(0.60,0.70,1.0,0.025 if learned else 0.14*glow))
    # Separate the crystal from the stone so discovery dims only the crystal.
    draw_texture_rect_region(RELIQUARY_ART, Rect2(-44, -82, 88, 63), Rect2(0, 0, 176, 126), Color(1,1,1,0.56 if learned else 1.0))
    draw_texture_rect_region(RELIQUARY_ART, Rect2(-44, -19, 88, 41), Rect2(0, 126, 176, 82))
    draw_texture_rect(HALO,Rect2(-36,-65,72,29),false,Color(0.70,0.82,1.0,0.12 if learned else 0.32))
    if not learned:
        for i in range(6):
            var p: Vector2 = Vector2.from_angle(clock*0.42+float(i)*TAU/6.0)*30.0+Vector2(0,-49)
            var alpha: float=0.25+0.35*(0.5+0.5*sin(clock*2.4+float(i)))
            draw_texture_rect(SPARK,Rect2(p-Vector2(5,5),Vector2(10,10)),false,Color(0.72,0.84,1.0,alpha))
    draw_string(ThemeDB.fallback_font, Vector2(-105,46), "MOONFALL" if learned else "FROST RELIQUARY", HORIZONTAL_ALIGNMENT_CENTER, 210, 13, Color("d7cfe7"))
