extends Node2D
const WAND_ANCHORS_V216 = preload("res://scripts/wand_anchors_v216.gd")
const CHOICES_V216 = preload("res://scripts/visual_choices_v216.gd")
const FX_LEVEL = preload("res://scripts/fx_intensity_v1924.gd")
const RENDER = preload("res://scripts/animation/weapon_render_contract.gd")
## v1.41 — wand-sized elongated glimmer, never a floating magic circle.
## A quiet material highlight runs along the wand shaft. Cosmetic only.
var inventory: Node = null
var visual_time: float = 0.0
var effect_color: Color = Color("c3b0e5")
var accent_color: Color = Color("efd1ed")
var trail_style: int = 0
var motif: int = 0
var rarity: int = 0
var enabled: bool = false

func bind_inventory(value: Node) -> void:
    inventory = value
    if inventory != null and not inventory.equipment_changed.is_connected(refresh):
        inventory.equipment_changed.connect(refresh)
    refresh()

func refresh() -> void:
    enabled = false
    if inventory == null:
        queue_redraw()
        return
    var wand: GhostItemInstance = inventory.get_equipped("wand")
    if wand == null:
        queue_redraw()
        return
    var rolls: Dictionary = wand.effect_rolls()
    rarity = GhostWeaponFXLibrary.tier(wand.quality)
    effect_color = GhostWeaponFXLibrary.color(int(rolls["color"]))
    accent_color = GhostWeaponFXLibrary.color(int(rolls["accent"]))
    motif = int(rolls["motif"])
    trail_style = int(rolls["trail"])
    enabled = (wand.has_special_effect() or wand.rainbow_skin or wand.glow_level_override > 0) and CHOICES_V216.effect_scale(wand) > 0.0
    queue_redraw()

func _process(delta: float) -> void:
    if not enabled:
        return
    visual_time += delta
    queue_redraw()

func _draw() -> void:
    if not enabled or inventory == null:
        return
    # If a melee weapon is out, let that blade own the visual silhouette.
    var carrying: GhostItemInstance = inventory.get_equipped("sword")
    var girl: Node = get_parent().get_parent()
    if carrying != null and float(girl.get("spell_time_left")) <= 0.0:
        return
    # A prestige wand is rendered already in Ghost's local coordinates.
    # Prevent a second, offset highlight from being drawn at the Hand marker.
    var prestige: Node = girl.get_node_or_null("Ghost/EquippedPrestigeFX")
    if prestige != null and prestige.get("item") == inventory.get_equipped("wand"):
        return
    var body: AnimatedSprite2D = girl.get_node_or_null("Ghost") as AnimatedSprite2D
    if body == null or not WAND_ANCHORS_V216.is_wand_pose(str(body.animation)):
        return
    var held_light: Node2D = body.get_node_or_null("WandHeldLight") as Node2D
    if is_instance_valid(held_light) and held_light.visible:
        return
    var points: PackedVector2Array = WAND_ANCHORS_V216.rendered_span(body, str(girl.get("facing_name")))
    if points.size() != 2:
        return
    # From Ghost-local sprite coordinates to this fallback Hand-local canvas.
    var base: Vector2 = to_local(body.to_global(points[0]))
    var tip: Vector2 = to_local(body.to_global(points[1]))
    var wand: GhostItemInstance = inventory.get_equipped("wand")
    if wand!=null and wand.has_special_effect():
        RENDER.draw_wand_head(self,PackedVector2Array([base,tip]),wand.glow_gradient_colors(),wand.collector_appearance(),visual_time,RENDER.effect_scale(wand))
        return
    var direction: Vector2 = (tip - base).normalized()
    var pulse: float = 0.5 + 0.5 * sin(visual_time * (1.2 + float(trail_style) * 0.12))
    var color: Color = effect_color.lerp(accent_color, pulse)
    var scale: float = CHOICES_V216.effect_scale(inventory.get_equipped("wand")) * FX_LEVEL.intensity
    color.a = (0.09 + 0.05 * pulse) * scale
    draw_line(base, tip, color, 3.0, true)
    color.a = (0.20 + 0.04 * pulse) * scale
    draw_line(base.lerp(tip, 0.25), tip, color, 1.0, true)
    var glint: Vector2 = base.lerp(tip, 0.18 + 0.66 * fposmod(visual_time * 0.16 + float(motif) * 0.13, 1.0))
    var across: Vector2 = Vector2(-direction.y, direction.x) * 1.4
    draw_line(glint - across, glint + across, Color(accent_color.r, accent_color.g, accent_color.b, 0.20), 1.0, true)
