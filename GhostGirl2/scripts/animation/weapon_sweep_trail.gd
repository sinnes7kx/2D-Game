extends Node2D
## A short translucent sweep reconstructed from real on-screen blade movement.
## No collision, hit logic, extra swing, seeded roll, or modified animation art.
const RENDER = preload("res://scripts/animation/weapon_render_contract.gd")
const FX = preload("res://scripts/fx_intensity_v1924.gd")
const SCYTHE = preload("res://scripts/scythe_art_v190.gd")
const LIFE: float = 0.17
const MOTION = preload("res://scripts/gentle_weapon_motion_v191.gd")
const CURVES = preload("res://scripts/animation/heavy_attack_curves.gd")
const PLAYBACK = preload("res://scripts/animation/directional_playback.gd")
const MAX_JOIN_GAP: float = 0.075
const MAX_ORIGIN_JUMP: float = 60.0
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
var previous_local_spans: Array = [PackedVector2Array(), PackedVector2Array()] 
# Scythe cutting-edge trail state.
var scythe_history: Array[Dictionary] = []
var last_scythe_local: PackedVector2Array = PackedVector2Array()
var last_scythe_origin: Vector2 = Vector2.INF
var scythe_life: float = LIFE


func _ready() -> void:
    body = get_parent() as AnimatedSprite2D
    actor = body.get_parent()
    z_index = 7
    use_parent_material = false

static func supports(style: String, clip: String) -> bool:
    # Ranged releases and existing dedicated special sweeps keep their own art.
    return clip.begins_with("attack_") and style in ["blade","dagger","dual_dagger","dual_sword","spear","halberd","maul","scythe","twinblade","rapier","axe"] and not clip.contains("seraph_scythe") and not clip.contains("eclipse")

func _clear() -> void:
    if not paths[0].is_empty() or not paths[1].is_empty() or not scythe_history.is_empty():
        paths = [[],[]]
        queue_redraw()
    _reset_scythe()
    clip_key = ""
    previous_progress = -1.0
    previous_local_spans = [PackedVector2Array(), PackedVector2Array()]

func reset_after_teleport() -> void:
    _clear()

static func valid_span(span: PackedVector2Array) -> bool:
    return span.size()==2 and span[0].is_finite() and span[1].is_finite() and span[0].distance_squared_to(span[1])>=36.0

# Motion is measured in the body frame so carrying a stationary weapon
# across the room does not create a cutting arc.
static func relative_motion(previous: PackedVector2Array, current: PackedVector2Array) -> float:
    if not valid_span(previous) or not valid_span(current):
        return INF
    return maxf(previous[0].distance_to(current[0]), previous[1].distance_to(current[1]))

# Measure the real projected tip displacement relative to the blade axis.
# X is lateral sweep (0 = straight thrust), Y is signed axial travel.
static func motion_shape(previous: PackedVector2Array,current: PackedVector2Array) -> Vector2:
    if not valid_span(previous) or not valid_span(current):
        return Vector2.ZERO
    var travel: Vector2=current[1]-previous[1]
    if travel.length_squared()<0.0001:
        return Vector2.ZERO
    var a: Vector2=(previous[1]-previous[0]).normalized()
    var b: Vector2=(current[1]-current[0]).normalized()
    var axis: Vector2=(a+b).normalized()
    if axis.is_zero_approx():
        axis=b
    var direction: Vector2=travel.normalized()
    return Vector2(absf(direction.cross(axis)),clampf(direction.dot(axis),-1.0,1.0))

static func segment_width(shape: Vector2,maximum: float) -> float:
    return lerpf(minf(0.10,maximum),maximum,smoothstep(0.12,0.82,clampf(shape.x,0.0,1.0)))

static func is_thrust(clip: String) -> bool:
    return clip.contains("_pierce_")

# Segment breaks are based on time and actual root/wrist discontinuity,
# not tip travel: a long blade can legitimately sweep more than 90 pixels.
static func can_join(age: float, origin_distance: float, wrist_distance: float = 0.0, gap: float = MAX_JOIN_GAP) -> bool:
    return is_finite(age) and is_finite(origin_distance) and is_finite(wrist_distance) and is_finite(gap) and age>=0.0 and age<=gap and origin_distance>=0.0 and origin_distance<=MAX_ORIGIN_JUMP and wrist_distance>=0.0 and wrist_distance<=MAX_ORIGIN_JUMP

# A slow, genuinely authored pose can last longer than the ordinary sampling
# gap. Allow its next actual pose to join, but never beyond the fading life.
static func pose_join_gap(pose_seconds: float, life: float) -> float:
    return minf(life,maxf(MAX_JOIN_GAP,pose_seconds+1.0/30.0)) if is_finite(pose_seconds) and pose_seconds>0.0 else MAX_JOIN_GAP

func _join_gap(previous_frame: int, life: float) -> float:
    if body.frame!=previous_frame+1 or not body.is_playing() or previous_frame<0 or previous_frame>=body.sprite_frames.get_frame_count(body.animation):
        return MAX_JOIN_GAP
    var committed_seconds: float=PLAYBACK.committed_frame_seconds(body,previous_frame)
    if committed_seconds>0.0:
        return pose_join_gap(committed_seconds,life)
    var fps: float = body.sprite_frames.get_animation_speed(body.animation)*absf(body.get_playing_speed())
    if fps<=0.0:
        return MAX_JOIN_GAP
    return pose_join_gap(body.sprite_frames.get_frame_duration(body.animation,previous_frame)/fps,life)

func _spans(style: String, clip: String) -> Array:
    if style in ["dual_sword","dual_dagger"]:
        return RENDER.paired_spans(body,style,clip,body.frame)
    if style in ["maul","halberd"]:
        var heavy: Node = body.get_node_or_null("ScytheRigV190")
        if heavy != null:
            var span: PackedVector2Array = heavy.call("rendered_span")
            if span.size()==2:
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
    var key: String = clip+"|"+item.presentation_key()+"|"+str(body.get_meta(PLAYBACK.ACTION_SERIAL,0))
    if key != clip_key:
        _clear()
        clip_key = key
    var style: String = item.weapon_style()
    # Restrict to the active sweep, not the pose's anticipation or recovery.
    forward_sweep = CURVES.forward_arc(clip)
    # Frame duration weights can differ substantially within one action.
    # Use the same elapsed phase as the physical weapon presentation.
    var progress: float = MOTION.phase_of(body)
    if previous_progress >= 0.0 and progress + 0.05 < previous_progress:
        paths = [[],[]]
        previous_local_spans = [PackedVector2Array(), PackedVector2Array()]
        _reset_scythe()
    previous_progress = progress
    var cutting: bool = progress >= (0.12 if forward_sweep else 0.21) and progress <= (0.73 if forward_sweep else 0.82)
    heavy_sweep = clip.contains("_heavy_") and style in CUT_STYLES
    ribbon_width = (0.56 if style=="maul" else 0.76) if forward_sweep else ((0.58 if heavy_sweep else 0.48) if style in CUT_STYLES else (0.25 if style == "maul" else 0.16))
    var spans: Array = _spans(style,clip) if cutting and style != "scythe" else []
    # Seed-derived restrained tint, including ordinary weapons.
    var rolls: Dictionary = item.effect_rolls()
    shade = Color("e6e1ea").lerp(GhostWeaponFXLibrary.color(int(rolls.get("color",3))),0.24)
    if item.has_special_effect():
        var palette: Array[Color] = item.glow_gradient_colors()
        if not palette.is_empty():
            shade = shade.lerp(palette[0],0.35)
    if style == "scythe":
        _update_scythe(delta, cutting, clip)
        return
    z_index = 7
    for hand in range(2):
        var samples: Array = paths[hand]
        for sample in samples:
            sample["age"] = float(sample["age"])+delta
        while not samples.is_empty() and float(samples[0]["age"])>=LIFE:
            samples.pop_front()
        if hand>=spans.size():
            # Fade the previous wake, but do not bridge an occluded weapon.
            if cutting:
                samples.clear()
            previous_local_spans[hand] = PackedVector2Array()
            continue
        var span: PackedVector2Array = spans[hand]
        if not valid_span(span):
            samples.clear()
            previous_local_spans[hand] = PackedVector2Array()
            continue
        var grip: Vector2 = body.to_global(span[0])
        var tip: Vector2 = body.to_global(span[1])
        if not grip.is_finite() or not tip.is_finite():
            samples.clear()
            previous_local_spans[hand] = PackedVector2Array()
            continue
        var prior_local: PackedVector2Array = previous_local_spans[hand]
        if valid_span(prior_local) and relative_motion(prior_local,span)<1.6:
            # Even if the actor translates, a held weapon is not a new cut.
            continue
        var shape: Vector2=motion_shape(prior_local,span)
        var width: float=segment_width(shape,ribbon_width)
        var connected: bool = false
        if not samples.is_empty() and valid_span(prior_local):
            var last: Dictionary = samples[-1]
            var origin: Vector2 = last["origin"]
            connected = can_join(float(last["age"]),origin.distance_to(body.global_position),prior_local[0].distance_to(span[0]),_join_gap(int(last["frame"]),LIFE))
        # A thrust retraction is recovery, not another forward attack streak.
        if is_thrust(clip) and shape.y< -0.15:
            connected=false
        previous_local_spans[hand] = span.duplicate()
        # Only observed rendered blade samples. Legacy rigs already apply their
        # own subframe interpolation; never invent a second rotation here.
        samples.append({"tip":tip,"grip":grip,"width":width,"lateral":shape.x,"age":0.0,"origin":body.global_position,"frame":body.frame,"connected":connected})
        while samples.size()>MAX_SAMPLES:
            samples.pop_front()
    queue_redraw()

# Matches draw_scythe's bevel (the inner contour) including handedness,
# seed-specific curvature and span. No approximation through the handle.
static func cutting_edge(span: PackedVector2Array, profile: Dictionary, side: float) -> PackedVector2Array:
    if not valid_span(span) or profile.is_empty():
        return PackedVector2Array()
    return SCYTHE.contours(span[1],(span[1]-span[0]).normalized(),profile,side)[1]

# Compare points in the rig's local space so merely translating the player
# cannot manufacture an attack trail. Negative means incompatible samples.
static func edge_motion(a: PackedVector2Array, b: PackedVector2Array) -> float:
    if a.is_empty() or a.size()!=b.size():
        return -1.0
    var distance: float = 0.0
    for i in range(a.size()):
        if not a[i].is_finite() or not b[i].is_finite():
            return -1.0
        distance = maxf(distance,a[i].distance_to(b[i]))
    return distance

func _reset_scythe() -> void:
    scythe_history.clear()
    last_scythe_local = PackedVector2Array()
    last_scythe_origin = Vector2.INF

func _update_scythe(delta: float, cutting: bool, clip: String) -> void:
    scythe_life = 0.20 if heavy_sweep else 0.11
    for sample in scythe_history:
        sample["age"] = float(sample["age"])+delta
    while not scythe_history.is_empty() and float(scythe_history[0]["age"])>=scythe_life:
        scythe_history.pop_front()
    if not cutting:
        last_scythe_local = PackedVector2Array()
        last_scythe_origin = Vector2.INF
        queue_redraw()
        return
    var rig: Node2D = body.get_node_or_null("ScytheRigV190") as Node2D
    if rig == null or not rig.is_visible_in_tree() or str(rig.get("style"))!="scythe":
        _reset_scythe()
        queue_redraw()
        return
    z_index = -2 if rig.show_behind_parent else 7
    var span: PackedVector2Array = rig.call("rendered_span")
    var profile: Dictionary = rig.get("profile")
    var edge: PackedVector2Array = cutting_edge(span,profile,-1.0 if clip.ends_with("_left") else 1.0)
    if edge.is_empty():
        _reset_scythe()
        queue_redraw()
        return
    var world_edge: PackedVector2Array = PackedVector2Array()
    for point in edge:
        var world_point: Vector2 = rig.to_global(point)
        if not world_point.is_finite():
            _reset_scythe()
            queue_redraw()
            return
        world_edge.append(world_point)
    var movement: float = edge_motion(last_scythe_local,edge)
    # A long blade may legitimately travel far during a heavy swing. Only
    # an abrupt rig-origin displacement is a discontinuity, not tip travel.
    if movement<0.0 or (last_scythe_origin.is_finite() and last_scythe_origin.distance_to(rig.global_position)>60.0):
        _reset_scythe()
    elif movement<1.6:
        queue_redraw()
        return
    # If old samples expired, start fresh rather than bridging a held pose.
    var connected: bool = not scythe_history.is_empty() and last_scythe_origin.is_finite() and can_join(float(scythe_history[-1]["age"]),last_scythe_origin.distance_to(rig.global_position),0.0,_join_gap(int(scythe_history[-1]["frame"]),scythe_life))
    scythe_history.append({"edge":world_edge,"age":0.0,"frame":body.frame,"connected":connected})
    last_scythe_local = edge
    last_scythe_origin = rig.global_position
    while scythe_history.size()>MAX_SAMPLES:
        scythe_history.pop_front()
    queue_redraw()

func _draw_scythe() -> void:
    for i in range(1,scythe_history.size()):
        var older: Dictionary = scythe_history[i-1]
        var newer: Dictionary = scythe_history[i]
        if not bool(newer.get("connected",false)):
            continue
        var a: PackedVector2Array = older["edge"]
        var b: PackedVector2Array = newer["edge"]
        var fade: float = clampf(1.0-float(older["age"])/scythe_life,0.0,1.0)
        var alpha: float = fade*fade*clampf(FX.intensity,0.0,1.0)
        var tail: Color = Color(shade.r,shade.g,shade.b,0.04*alpha)
        var rim: Color = Color(shade.r,shade.g,shade.b,(0.48 if heavy_sweep else 0.26)*alpha)
        for j in range(a.size()-1):
            var a0: Vector2 = to_local(a[j])
            var a1: Vector2 = to_local(a[j+1])
            var b0: Vector2 = to_local(b[j])
            var b1: Vector2 = to_local(b[j+1])
            if absf((a1-a0).cross(b1-a0))>0.01:
                draw_polygon(PackedVector2Array([a0,a1,b1]),PackedColorArray([tail,tail,rim]))
            if absf((b1-a0).cross(b0-a0))>0.01:
                draw_polygon(PackedVector2Array([a0,b1,b0]),PackedColorArray([tail,rim,rim]))
        # Highlight only the actual moving tip, not an invented shaft arc.
        draw_line(to_local(a[-1]),to_local(b[-1]),Color(shade.r,shade.g,shade.b,0.72*alpha),2.0 if heavy_sweep else 1.0,true)

func _draw() -> void:
    _draw_scythe()
    for samples in paths:
        for i in range(1,samples.size()):
            var a: Dictionary = samples[i-1]
            var b: Dictionary = samples[i]
            if not bool(b.get("connected",false)):
                continue
            var fade: float = clampf(1.0-float(a["age"])/LIFE,0.0,1.0)
            var opacity: float = (fade if forward_sweep else fade*fade) * clampf(FX.intensity,0.0,1.0)
            var edge: Color = Color(shade.r,shade.g,shade.b,(0.96 if forward_sweep else (0.88 if heavy_sweep else 0.76))*opacity)
            var soft: Color = Color(shade.r,shade.g,shade.b,(0.48 if forward_sweep else (0.34 if heavy_sweep else 0.25))*opacity)
            var av: Vector2 = to_local(a["tip"])
            var bv: Vector2 = to_local(b["tip"])
            var width: float=float(b.get("width",ribbon_width))
            var ai: Vector2 = to_local((a["grip"] as Vector2).lerp(a["tip"],1.0-width))
            var bi: Vector2 = to_local((b["grip"] as Vector2).lerp(b["tip"],1.0-width))
            var transparent: Color = Color(soft.r,soft.g,soft.b,0.0)
            # Two explicit triangles avoid invalid crossed quads at fast turns.
            if absf((av-ai).cross(bv-ai))>0.01:
                draw_polygon(PackedVector2Array([ai,av,bv]),PackedColorArray([transparent,soft,edge]))
            if absf((bv-ai).cross(bi-ai))>0.01:
                draw_polygon(PackedVector2Array([ai,bv,bi]),PackedColorArray([transparent,edge,transparent]))
            # A soft outer halo and a slender luminous edge define the arc.
            var lateral: float=float(b.get("lateral",1.0))
            draw_line(av,bv,Color(shade.r,shade.g,shade.b,0.16*opacity),lerpf(2.0,5.0 if heavy_sweep else 4.0,lateral),true)
            draw_line(av,bv,edge,lerpf(0.9,1.6,lateral),true)
            var glint: Color = shade.lerp(Color.WHITE,0.55)
            draw_line(av,bv,Color(glint.r,glint.g,glint.b,0.24*opacity),0.8,true)
