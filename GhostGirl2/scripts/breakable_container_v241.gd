@tool
extends StaticBody2D
## Ordinary scenery; no loot minting, save flags or enemy damage.
const FEEL = preload("res://scripts/impact_spawner_v149.gd")
const AUDIO = preload("res://scripts/combat_juice_v194.gd")
const CRATE_ART = preload("res://assets/props/westwood_crate.png")
const BARREL_ART = preload("res://assets/props/westwood_barrel.png")
const RUBBLE_ART = preload("res://assets/props/stone_pile.png")
const URN_ART = preload("res://assets/props/ceramic_urn.svg")
const BOTTLE_ART = preload("res://assets/props/antique_bottle.svg")
@export_enum("crate", "barrel", "rubble", "urn", "bottle") var kind: String = "crate"
@export var durability: float = 8.0
@export var prop_seed: int = 0
var health: float = 8.0
var broken: bool = false
var activated: bool = false
var age: float = 0.0
var burst_direction: Vector2 = Vector2.RIGHT

func _ready() -> void:
    health = durability
    if Engine.is_editor_hint():
        return
    add_to_group("breakable_cover")
    add_to_group("breakable_container")
    add_to_group("hook_switch")
    set_meta("arrow_impact_material", impact_material())
    set_physics_process(false)

func hook_prompt() -> String:
    return "" if broken else "F  BREAK " + kind.to_upper()

func on_hook_latched() -> void:
    receive_damage(durability)

func impact_material() -> String:
    # Projectile material contract accepts wood/stone; shatter presentation is separate.
    return "wood" if kind in ["crate", "barrel"] else "stone"

func debris_kind() -> String:
    if kind == "urn":
        return "ceramic"
    if kind == "bottle":
        return "glass"
    return impact_material()

func break_cue() -> String:
    match kind:
        "urn": return "ceramic_shatter"
        "bottle": return "glass_shatter"
        "rubble": return "masonry_heavy_hit"
        "barrel": return "wood_barrel_break"
        _: return "wood_crate_break"

func ignite_from_environment() -> void:
    # Flame alone cannot destroy masonry; physical contact still can.
    if kind in ["crate", "barrel"]:
        receive_damage(durability)

func receive_damage(amount: float, source: Vector2 = Vector2.ZERO) -> void:
    if Engine.is_editor_hint() or broken or amount <= 0.0:
        return
    health -= amount
    if health <= 0.0:
        broken = true
        activated = true
        burst_direction = (global_position - source).normalized() if source != Vector2.ZERO else Vector2.RIGHT
        remove_from_group("hook_switch")
        remove_from_group("breakable_cover")
        remove_from_group("breakable_container")
        set_deferred("collision_layer", 0)
        FEEL.burst(get_parent(), global_position, debris_kind(), 0.85 if kind == "bottle" else 1.1, burst_direction, prop_seed)
        AUDIO.play(get_parent(), global_position, break_cue(), -17.0 if kind in ["crate","barrel"] else (-16.0 if kind == "bottle" else -13.0))
        set_physics_process(true)
    queue_redraw()

func _physics_process(delta: float) -> void:
    age += delta
    if age >= 0.85:
        queue_free()
    else:
        queue_redraw()

# Keep the visual centered on the existing collider regardless of texture width.
# The shared ground contact stays five logical pixels below the body origin.
static func art_rect(texture: Texture2D) -> Rect2:
    var extent: Vector2 = texture.get_size() * 0.5
    return Rect2(Vector2(-extent.x * 0.5, 5.0 - extent.y), extent)

func _draw() -> void:
    if broken:
        # Shared impact emitter draws all fragile fragments; avoid doubling the FX.
        if kind in ["urn", "bottle"]:
            return
        for i in range(9):
            var a: float = float(i) * 2.4 + prop_seed * 0.13
            var p: Vector2 = (Vector2.from_angle(a) * (18.0 + i * 2.0) + burst_direction * 24.0) * age * 2.0
            if kind == "rubble":
                draw_circle(p, 3.0 + float(i % 3), Color(0.52, 0.50, 0.48, 1.0 - age / 0.85))
            else:
                draw_line(p, p + Vector2.from_angle(a + age * 4.0) * 10.0, Color(0.54, 0.40, 0.30, 1.0 - age / 0.85), 4.0, true)
        return
    draw_set_transform(Vector2(0, 7), 0.0, Vector2(1.0, 0.45))
    draw_circle(Vector2.ZERO, 32.0, Color(0.02, 0.02, 0.03, 0.33))
    draw_set_transform(Vector2.ZERO)
    if kind in ["urn", "bottle"]:
        var vessel: Texture2D = URN_ART if kind == "urn" else BOTTLE_ART
        var vessel_extent: Vector2 = vessel.get_size()
        vessel_extent *= (52.0 if kind == "urn" else 38.0) / vessel_extent.y
        draw_texture_rect(vessel, Rect2(Vector2(-vessel_extent.x * 0.5, 5.0 - vessel_extent.y), vessel_extent), false)
        return
    if kind == "rubble":
        var extent: Vector2 = RUBBLE_ART.get_size()
        extent *= minf(76.0 / extent.x, 44.0 / extent.y)
        draw_texture_rect(RUBBLE_ART, Rect2(Vector2(-extent.x * 0.5, 5.0 - extent.y), extent), false)
        return
    var art: Texture2D = BARREL_ART if kind == "barrel" else CRATE_ART
    draw_texture_rect(art, art_rect(art), false)
    if health < durability:
        draw_polyline(PackedVector2Array([Vector2(-8,-43),Vector2(2,-28),Vector2(-3,-22),Vector2(8,-10)]),Color("cfad87"),1.8,true)
