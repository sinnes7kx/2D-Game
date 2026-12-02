@tool
extends StaticBody2D
## Small waist-height barricade: blocks arrows/bolts, hookable and breakable.
const PHYSICAL_FEEL: Script = preload("res://scripts/impact_spawner_v149.gd")
const TIMBER_ART: Texture2D=preload("res://assets/world/props/weathered_barricade_v332.png")
const EMBER: Texture2D=preload("res://assets/effects/status_v326/ember.png")
const SOFT=preload("res://scripts/atmosphere_textures_v278.gd")
## It returns on revisiting the moor; the optional chain rewards remain saved.
@export var display_name: String = "Withered barricade"
@export var durability: float = 22.0
@export var announce_break: bool = true # Disable repetitive HUD prompts for ordinary early-room props.
@export var blast_radius: float = 86.0
@export var blast_damage: float = 9.0
var health: float = 22.0
var broken: bool = false
var age: float = 0.0
var broken_age: float = 0.0
var burning: bool = false
var burn_age: float = 0.0
var fire_spread_sent: bool = false
@export var fire_avoid_radius: float = 175.0

func _ready() -> void:
    health = durability
    remove_from_group("v146_live_fire")
    if Engine.is_editor_hint():
        return
    collision_layer = 2
    collision_mask = 0
    add_to_group("hook_switch")
    add_to_group("breakable_cover")
    add_to_group("v140_flammable")

func hook_prompt() -> String:
    return "F  BREAK " + display_name.to_upper() if not broken else ""

func on_hook_latched() -> void:
    receive_damage(durability + 1.0)

func receive_damage(amount: float, _source: Vector2 = Vector2.ZERO) -> void:
    if broken or amount <= 0.0:
        return
    health -= amount
    if health <= 0.0:
        _break_cover()
    queue_redraw()

func ignite_from_environment() -> void:
    if broken or burning or Engine.is_editor_hint():
        return
    burning = true
    burn_age = 0.0
    fire_spread_sent = false
    add_to_group("v146_live_fire")
    get_tree().call_group("v145_world_response", "report_fire_ignition", global_position, fire_avoid_radius * 1.5)

func _spread_fire_once() -> void:
    if fire_spread_sent:
        return
    fire_spread_sent = true
    for group_name in ["v139_flammable", "v140_flammable"]:
        for neighbor in get_tree().get_nodes_in_group(group_name):
            if neighbor != self and is_instance_valid(neighbor) and neighbor is Node2D:
                if global_position.distance_squared_to(neighbor.global_position) < 150.0 * 150.0 and neighbor.has_method("ignite_from_environment"):
                    neighbor.call("ignite_from_environment")

func _break_cover() -> void:
    broken = true
    burning = false
    PHYSICAL_FEEL.burst(get_parent(), global_position, "wood", 1.45, Vector2.UP, roundi(global_position.x * 13.0))
    PHYSICAL_FEEL.rumble(global_position, 5.5)
    remove_from_group("v146_live_fire")
    get_tree().call_group("v145_world_response", "report_world_change", global_position, "shattered cover")
    collision_layer = 0
    set_deferred("collision_layer", 0)
    remove_from_group("hook_switch")
    # One physical collapse = at most one hit per creature.
    for candidate in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(candidate) or not candidate is Node2D or candidate.is_queued_for_deletion():
            continue
        var enemy: Node2D = candidate as Node2D
        if enemy.global_position.distance_squared_to(global_position) <= blast_radius * blast_radius and enemy.has_method("hit"):
            enemy.call("hit", blast_damage, 0.7)
    var world: Node = get_tree().current_scene
    if announce_break and world != null and world.has_node("HUD"):
        world.get_node("HUD").call("show_pickup", "COVER SPLINTERS · USE THE OPENING", Color("e7c7d8"))

func _process(delta: float) -> void:
    age += delta
    if burning and not broken:
        burn_age += delta
        if burn_age >= 0.55 and not fire_spread_sent:
            _spread_fire_once()
        if burn_age >= 1.30:
            burning = false
            receive_damage(durability + 1.0)
    if broken:
        broken_age += delta
        if broken_age > 1.2:
            queue_free()
    queue_redraw()

func _draw() -> void:
    if broken:
        # The existing impact emitter owns debris; the remaining timber
        # fades into the ground instead of duplicating primitive splinters.
        var fade: float=1.0-smoothstep(0.0,1.2,broken_age)
        draw_texture_rect(TIMBER_ART,Rect2(-60,4,120,24),false,Color(0.70,0.60,0.59,fade*0.85))
        return
    draw_texture_rect(SOFT.shadow(),Rect2(-66,-1,132,44),false,Color(0.025,0.02,0.035,0.55))
    var tint: Color=Color.WHITE.lerp(Color("918079"),clampf(1.0-health/maxf(1.0,durability),0.0,1.0)*0.45)
    draw_texture_rect(TIMBER_ART,Rect2(-60,-44,120,72),false,tint)
    if burning:
        for i in range(5):
            var t: float=fposmod(age*1.1+float(i)*0.23,1.0)
            var pos: Vector2=Vector2(float(i-2)*18.0+sin(age*4.0+float(i))*4.0,-13.0-t*37.0)
            var size_px: Vector2=Vector2(24.0,38.0)*(1.0-t*0.45)
            draw_texture_rect(EMBER,Rect2(pos-size_px*0.5,size_px),false,Color(1.0,0.95,0.86,sin(PI*t)*0.85))
