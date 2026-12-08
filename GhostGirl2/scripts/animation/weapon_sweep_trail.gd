extends Node2D
## A short translucent sweep reconstructed from real on-screen blade movement.
## No collision, hit logic, extra swing, seeded roll, or modified animation art.
const RENDER = preload("res://scripts/animation/weapon_render_contract.gd")
const FX = preload("res://scripts/fx_intensity_v1924.gd")
const SCYTHE = preload("res://scripts/scythe_art_v190.gd")
const LIFE: float = 0.17
const MOTION = preload("res://scripts/gentle_weapon_motion_v191.gd")
const CURVES = preload("res://scripts/animation/heavy_attack_curves.gd")
const MAX_SAMPLES: int = 12
const CUT_STYLES: Array[String] = ["blade", "dual_sword", "halberd", "scythe", "twinblade", "axe"]
var ribbon_width: float = 0.45
var heavy_sweep: bool = false
var forward_sweep: bool = false
var body: AnimatedSprite2D
var actor: Node
var clip_key: String = ""
var previous_progress: float = -1.0
var paths: Array = [[],[]]
var shade: Color = Color("d5cedf")
var previous_spans: Array = [PackedVector2Array(), PackedVector2Array()]
var previous_local_spans: Array = [PackedVector2Array(), PackedVector2Array()]

func _ready() -> void:
    body = get_parent() as AnimatedSprite2D
    actor = body.get_parent()
    z_index = 7
    use_parent_material = false

static func supports(style: String, clip: String) -> bool:
    # Ranged releases and existing dedicated special sweeps keep their own art.
    return clip.begins_with("attack_") and style in ["blade","dagger","dual_dagger","dual_sword","spear","halberd","maul","scythe","twinblade","rapier","axe"] and not clip.contains("seraph_scythe") and not clip.contains("eclipse")

func _clear() -> void:
    if not paths[0].is_empty() or not paths[1].is_empty():
        paths = [[],[]]
        queue_redraw()
    clip_key = ""
    previous_progress = -1.0
    previous_spans = [PackedVector2Array(), PackedVector2Array()]
    previous_local_spans = [PackedVector2Array(), PackedVector2Array()]

# Motion is measured in the body frame so carrying a stationary weapon
# across the room does not create a cutting arc.
static func relative_motion(previous: PackedVector2Array, current: PackedVector2Array) -> float:
    if previous.size() != 2 or current.size() != 2:
        return INF
    return maxf(previous[0].distance_to(current[0]), previous[1].distance_to(current[1]))

func _spans(style: String, clip: String) -> Array:
    if style in ["dual_sword","dual_dagger"]:
        return RENDER.paired_spans(body,style,clip,body.frame)
    if style in ["scythe","maul","halberd"]:
        var heavy: Node = body.get_node_or_null("ScytheRigV190")
        if heavy != null:
            var span: PackedVector2Array = heavy.call("rendered_span")
            if span.size()==2:
                if style=="scythe":
                    var profile: Dictionary = heavy.get("profile")
                    if not profile.is_empty():
                        var contours: Array[PackedVector2Array] = SCYTHE.contours(span[1],(span[1]-span[0]).normalized(),profile,-1.0 if clip.ends_with("_left") else 1.0)
                        var outer: PackedVector2Array = contours[0]
                        if not outer.is_empty():
                            return [PackedVector2Array([span[0],outer[outer.size()-1]])]
                return [span]
        return []
    return [RENDER.single_span(body,clip,body.frame)]

func _process(delta: float) -> void:
    if body == null or actor == null or FX.intensity <= 0.0 or bool(actor.get("equipment_preview_only")):
        _clear()
        return
    var item: GhostItemInstance = RENDER.equipped(body)
    var clip: String = str(body.animation)
    if item == null or not supports(item.weapon_style(),clip) or not str(actor.get("relic_channel_v288")).is_empty() or not str(actor.get("active_special_v261")).is_empty():
        _clear()
        return
    var key: String = clip+"|"+item.presentation_key()
    if key != clip_key:
        _clear()
        clip_key = key
    var style: String = item.weapon_style()
    # Restrict to the active sweep, not the pose's anticipation or recovery.
    forward_sweep = CURVES.forward_arc(clip)
    # Frame duration weights can differ substantially within one action.
    # Use the same elapsed phase as the physical weapon presentation.
    var progress: float = MOTION.phase_of(body)
    var authored: bool = bool(body.sprite_frames.get_meta("authored_combat_"+clip,false))
    if previous_progress >= 0.0 and progress + 0.05 < previous_progress:
        paths = [[],[]]
        previous_spans = [PackedVector2Array(), PackedVector2Array()]
        previous_local_spans = [PackedVector2Array(), PackedVector2Array()]
    previous_progress = progress
    var cutting: bool = progress >= (0.12 if forward_sweep else 0.21) and progress <= (0.73 if forward_sweep else 0.82)
    heavy_sweep = clip.contains("_heavy_") and style in CUT_STYLES
    ribbon_width = (0.56 if style=="maul" else 0.76) if forward_sweep else ((0.58 if heavy_sweep else 0.48) if style in CUT_STYLES else (0.25 if style == "maul" else 0.16))
    var spans: Array = _spans(style,clip) if cutting else []
    # Seed-derived restrained tint, including ordinary weapons.
    var rolls: Dictionary = item.effect_rolls()
    shade = Color("e6e1ea").lerp(GhostWeaponFXLibrary.color(int(rolls.get("color",3))),0.24)
    if item.has_special_effect():
        var palette: Array[Color] = item.glow_gradient_colors()
        if not palette.is_empty():
            shade = shade.lerp(palette[0],0.35)
    for hand in range(2):
        var samples: Array = paths[hand]
        for sample in samples:
            sample["age"] = float(sample["age"])+delta
        while not samples.is_empty() and float(samples[0]["age"])>=LIFE:
            samples.pop_front()
        if hand>=spans.size():
            # Retain the short fading wake in recovery, but never bridge an
            # occluded weapon during a live swing.
            if cutting:
                samples.clear()
            previous_spans[hand] = PackedVector2Array()
            previous_local_spans[hand] = PackedVector2Array()
            continue
        var span: PackedVector2Array = spans[hand]
        if span.size()!=2 or span[0].distance_squared_to(span[1])<36.0:
            samples.clear()
            previous_spans[hand] = PackedVector2Array()
            previous_local_spans[hand] = PackedVector2Array()
            continue
        var grip: Vector2 = body.to_global(span[0])
        var tip: Vector2 = body.to_global(span[1])
        var inner: Vector2 = grip.lerp(tip,1.0-ribbon_width)
        var prior: PackedVector2Array = previous_spans[hand]
        var prior_local: PackedVector2Array = previous_local_spans[hand]
        if not samples.is_empty():
            var previous: Vector2 = samples[-1]["tip"]
            var distance: float = previous.distance_to(tip)
            if distance>90.0 or (prior.size() == 2 and prior[0].distance_to(grip)>60.0):
                samples.clear() # no teleport/reorientation streak
                prior = PackedVector2Array()
            elif relative_motion(prior_local,span)<1.6:
                continue
        previous_spans[hand] = PackedVector2Array([grip, tip])
        previous_local_spans[hand] = span.duplicate()
        # Legacy sparse rigs retain their previous interpolation. Dedicated
        # authored rows use the observed rendered spans only, not invented
        # intermediate rotations that can disagree with the new pose.
        if not authored and prior.size() == 2 and not samples.is_empty() and (style in CUT_STYLES or forward_sweep):
            var old_axis: Vector2 = prior[1] - prior[0]
            var new_axis: Vector2 = tip - grip
            var turn: float = wrapf(new_axis.angle() - old_axis.angle(), -PI, PI)
            if old_axis.length() > 6.0 and absf(turn) < PI * 0.75:
                var steps: int = clampi(ceili(absf(turn) / 0.18), 1, 5)
                for step in range(1, steps):
                    var t: float = float(step) / float(steps)
                    var center: Vector2 = prior[0].lerp(grip, t)
                    var axis: Vector2 = Vector2.from_angle(old_axis.angle() + turn * t) * lerpf(old_axis.length(), new_axis.length(), t)
                    samples.append({"tip":center + axis,"inner":center + axis * (1.0-ribbon_width),"age":delta * (1.0-t)})
        samples.append({"tip":tip,"inner":inner,"age":0.0})
        while samples.size()>MAX_SAMPLES:
            samples.pop_front()
    queue_redraw()

func _draw() -> void:
    for samples in paths:
        for i in range(1,samples.size()):
            var a: Dictionary = samples[i-1]
            var b: Dictionary = samples[i]
            var fade: float = clampf(1.0-float(a["age"])/LIFE,0.0,1.0)
            var opacity: float = (fade if forward_sweep else fade*fade) * clampf(FX.intensity,0.0,1.0)
            var edge: Color = Color(shade.r,shade.g,shade.b,(0.96 if forward_sweep else (0.88 if heavy_sweep else 0.76))*opacity)
            var soft: Color = Color(shade.r,shade.g,shade.b,(0.48 if forward_sweep else (0.34 if heavy_sweep else 0.25))*opacity)
            var av: Vector2 = to_local(a["tip"])
            var bv: Vector2 = to_local(b["tip"])
            var ai: Vector2 = to_local(a["inner"])
            var bi: Vector2 = to_local(b["inner"])
            var transparent: Color = Color(soft.r,soft.g,soft.b,0.0)
            # Two explicit triangles avoid invalid crossed quads at fast turns.
            if absf((av-ai).cross(bv-ai))>0.01:
                draw_polygon(PackedVector2Array([ai,av,bv]),PackedColorArray([transparent,soft,edge]))
            if absf((bv-ai).cross(bi-ai))>0.01:
                draw_polygon(PackedVector2Array([ai,bv,bi]),PackedColorArray([transparent,edge,transparent]))
            # A soft outer halo and a slender luminous edge define the arc.
            draw_line(av,bv,Color(shade.r,shade.g,shade.b,0.16*opacity),5.0 if heavy_sweep else 4.0,true)
            draw_line(av,bv,edge,1.6,true)
            var glint: Color = shade.lerp(Color.WHITE,0.55)
            draw_line(av,bv,Color(glint.r,glint.g,glint.b,0.24*opacity),0.8,true)
