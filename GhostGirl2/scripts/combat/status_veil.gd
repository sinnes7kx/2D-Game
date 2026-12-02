extends Node2D
## Cosmetic-only status layer. Explicit active flags follow the real combat
## states; optional timed cues are for future status producers and previews.
## No damage, movement, RNG, collision, or state machine changes.
const KINDS: Array[String]=["burning","electrocuted","poisoned","frenzied","bleeding","staggered"]
const NODE_NAME: String="StatusVeilV325"
var flags: Dictionary={}
var timed: Dictionary={}
var levels: Dictionary={}
var age: float=0.0
var height_px: float=70.0
var radius_px: float=25.0

static func ensure(actor: Node2D,height: float,radius: float) -> Node2D:
    var fx: Node2D=actor.get_node_or_null(NODE_NAME) as Node2D
    if fx==null:
        fx=load("res://scripts/combat/status_veil.gd").new() as Node2D
        fx.name=NODE_NAME
        fx.z_index=8
        fx.set("height_px",height)
        fx.set("radius_px",radius)
        actor.add_child(fx)
    return fx

static func sync(actor: Node2D,active: Dictionary,height: float,radius: float) -> void:
    if Engine.is_editor_hint() or not is_instance_valid(actor) or actor.is_queued_for_deletion():
        return
    var fx: Node2D=actor.get_node_or_null(NODE_NAME) as Node2D
    if fx==null and not active.values().has(true):
        return
    if fx==null:
        fx=ensure(actor,height,radius)
    fx.set("flags",active)
    if active.values().has(true):
        fx.set_process(true)

# Public presentation hook for actual future poison/bleed/shock/frenzy logic.
# Do not call on unconfirmed hits or substitute it for gameplay state.
static func show_timed(actor: Node2D,kind: String,seconds: float,height: float=70.0,radius: float=25.0) -> bool:
    if not KINDS.has(kind) or seconds<=0.0 or not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
        return false
    var fx: Node2D=ensure(actor,height,radius)
    var durations: Dictionary=fx.get("timed")
    durations[kind]=maxf(float(durations.get(kind,0.0)),seconds)
    fx.set_process(true)
    return true

static func eased_level(current: float,on: bool,delta: float) -> float:
    return move_toward(current,1.0 if on else 0.0,maxf(0.0,delta)*(7.0 if on else 3.2))

func _process(delta: float) -> void:
    age=fmod(age+delta,600.0)
    var any: bool=false
    for kind in KINDS:
        var remaining: float=maxf(0.0,float(timed.get(kind,0.0))-delta)
        timed[kind]=remaining
        var strength: float=eased_level(float(levels.get(kind,0.0)),bool(flags.get(kind,false)) or remaining>0.0,delta)
        levels[kind]=strength
        any=any or strength>0.0 or remaining>0.0 or bool(flags.get(kind,false))
    visible=any
    queue_redraw()
    if not any:
        set_process(false)

func _draw() -> void:
    for kind in KINDS:
        var a: float=smoothstep(0.0,1.0,float(levels.get(kind,0.0)))
        if a<=0.001:
            continue
        var center: Vector2=Vector2(0,-height_px*0.52)
        match kind:
            "burning":
                for i in range(5):
                    var t: float=fposmod(age*(0.62+float(i%2)*0.13)+float(i)*0.23,1.0)
                    var pos: Vector2=Vector2(sin(float(i)*2.4+t*2.8)*radius_px*0.75,-height_px*0.18-t*height_px*0.72)
                    var alpha: float=sin(PI*t)*a
                    draw_circle(pos,2.8*(1.0-t)+0.7,Color(1.0,0.47,0.20,alpha*0.75))
                    draw_circle(pos,1.1,Color(1.0,0.83,0.49,alpha))
            "electrocuted":
                var beat: float=pow(maxf(0.0,sin(age*16.0)),3.0)*a
                for i in range(2):
                    var start: Vector2=center+Vector2(-radius_px if i==0 else radius_px,-height_px*0.19)
                    var end: Vector2=center+Vector2(radius_px if i==0 else -radius_px,height_px*0.22)
                    var points: PackedVector2Array=PackedVector2Array()
                    for j in range(5):
                        points.append(start.lerp(end,float(j)/4.0)+Vector2(0,sin(float(j)*2.4+floorf(age*12.0))*7.0 if j>0 and j<4 else 0.0))
                    draw_polyline(points,Color(0.72,0.86,1.0,beat*0.82),1.6,true)
            "poisoned":
                for i in range(4):
                    var t: float=fposmod(age*0.37+float(i)*0.25,1.0)
                    var pos: Vector2=center+Vector2(sin(float(i)*2.4+t*3.0)*radius_px,-t*height_px*0.55)
                    draw_circle(pos,3.0+t*5.0,Color(0.48,0.66,0.38,sin(PI*t)*a*0.18))
                    draw_circle(pos,1.2,Color(0.72,0.85,0.48,sin(PI*t)*a*0.58))
            "frenzied":
                var pulse: float=(0.45+0.55*pow(maxf(0.0,sin(age*5.5)),2.0))*a
                draw_arc(center,radius_px*1.12,-PI*0.84,PI*0.84,30,Color(0.86,0.26,0.35,pulse*0.50),1.6,true)
                for i in range(3):
                    var pos: Vector2=center+Vector2.from_angle(age*0.7+float(i)*TAU/3.0)*radius_px
                    draw_line(pos,pos+Vector2(0,-10.0),Color(0.91,0.38,0.42,pulse*0.55),1.4,true)
            "bleeding":
                for i in range(4):
                    var t: float=fposmod(age*0.88+float(i)*0.25,1.0)
                    var pos: Vector2=center+Vector2(sin(float(i)*2.4)*radius_px*0.65,t*t*height_px*0.53)
                    draw_line(pos,pos+Vector2(0,3.0+t*3.0),Color(0.65,0.17,0.24,sin(PI*t)*a*0.78),1.8,true)
            "staggered":
                var crown: Vector2=Vector2(0,-height_px-5.0)
                var arc_radius: float=radius_px*0.65
                for i in range(3):
                    var angle: float=age*1.3+float(i)*TAU/3.0
                    draw_arc(crown,arc_radius,angle,angle+0.8,12,Color(0.98,0.88,0.68,a*0.80),1.8,true)
                    var pos: Vector2=crown+Vector2.from_angle(angle+0.86)*arc_radius
                    draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-4),pos+Vector2(2,0),pos+Vector2(0,4),pos+Vector2(-2,0)]),Color(1.0,0.94,0.79,a*0.80))
                draw_arc(Vector2(0,5),radius_px*1.25,PI*0.08,PI*0.92,24,Color(0.87,0.73,0.57,a*0.35),1.2,true)
