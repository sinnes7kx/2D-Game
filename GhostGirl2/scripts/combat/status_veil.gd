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

const TEXTURES: Dictionary={
    "burning":preload("res://assets/effects/status_v326/ember.png"),
    "electrocuted":preload("res://assets/effects/status_v326/lightning.png"),
    "poisoned":preload("res://assets/effects/status_v326/poison.png"),
    "frenzied":preload("res://assets/effects/status_v326/frenzy.png"),
    "bleeding":preload("res://assets/effects/status_v326/blood.png"),
    "staggered":preload("res://assets/effects/status_v326/stagger.png")
}
const COUNTS: Dictionary={"burning":5,"electrocuted":2,"poisoned":4,"frenzied":3,"bleeding":4,"staggered":3}
const HALO: Texture2D=preload("res://assets/effects/status_v326/halo.png")
var layers: Dictionary={}
var luminous: CanvasItemMaterial

func _sprites(kind: String) -> Array:
    if layers.has(kind):
        return layers[kind]
    var group: Array=[]
    var count: int=int(COUNTS[kind])+(1 if kind=="staggered" else 0)
    for i in range(count):
        var sprite: Sprite2D=Sprite2D.new()
        sprite.name=kind.capitalize()+str(i)
        sprite.texture=HALO if kind=="staggered" and i==0 else TEXTURES[kind]
        sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
        sprite.visible=false
        if kind in ["burning","electrocuted","staggered"]:
            if luminous==null:
                luminous=CanvasItemMaterial.new()
                luminous.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
                luminous.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
            sprite.material=luminous
        add_child(sprite)
        group.append(sprite)
    layers[kind]=group
    return group

# All pixels come from imported transparent textures. Motion and modulation
# never draw polygons, lines or circles, or allocate a texture per frame.
static func _pose(sprite: Sprite2D,pos: Vector2,dimensions: Vector2,angle: float,opacity: float,flip: bool=false) -> void:
    sprite.visible=opacity>0.004
    sprite.position=pos
    sprite.rotation=angle
    sprite.scale=dimensions/sprite.texture.get_size()
    sprite.flip_h=flip
    sprite.self_modulate=Color(1.0,1.0,1.0,clampf(opacity,0.0,1.0))

func _present(kind: String,strength: float) -> void:
    if strength<=0.001:
        if layers.has(kind):
            for sprite in layers[kind]:
                sprite.visible=false
        return
    var a: float=smoothstep(0.0,1.0,strength)
    var center: Vector2=Vector2(0,-height_px*0.52)
    var sprites: Array=_sprites(kind)
    for i in range(sprites.size()):
        var sprite: Sprite2D=sprites[i]
        var offset: float=float(i)
        match kind:
            "burning":
                var t: float=fposmod(age*(0.62+float(i%2)*0.13)+offset*0.23,1.0)
                var pos: Vector2=Vector2(sin(offset*2.4+t*2.8)*radius_px*0.72,-height_px*0.10-t*height_px*0.80)
                var width: float=lerpf(21.0,8.0,t)*clampf(radius_px/26.0,0.75,1.8)
                _pose(sprite,pos,Vector2(width,width*1.65),sin(t*3.0+offset)*0.30,sin(PI*t)*a*0.84,i%2==1)
            "electrocuted":
                var beat: float=pow(maxf(0.0,sin(age*13.0+offset*2.4)),2.0)
                var angle: float=sin(floorf(age*9.0)*2.399963+offset)*0.56
                _pose(sprite,center+Vector2(0,(offset-0.5)*height_px*0.25),Vector2(radius_px*2.8,height_px*0.68),angle,beat*a*0.72,i%2==1)
            "poisoned":
                var t: float=fposmod(age*0.35+offset*0.25,1.0)
                var pos: Vector2=center+Vector2(sin(offset*2.4+t*3.0)*radius_px,-t*height_px*0.53)
                var width: float=lerpf(22.0,48.0,t)*clampf(radius_px/26.0,0.75,1.6)
                _pose(sprite,pos,Vector2(width,width*1.3),sin(t*3.0+offset)*0.42,sin(PI*t)*a*0.52,i%2==1)
            "frenzied":
                var t: float=fposmod(age*0.63+offset/3.0,1.0)
                var pos: Vector2=center+Vector2((offset-1.0)*radius_px*0.75,(0.5-t)*height_px*0.75)
                var width: float=radius_px*lerpf(0.9,1.3,t)
                _pose(sprite,pos,Vector2(width,height_px*0.7),sin(age*3.0+offset)*0.22,sin(PI*t)*a*0.80,i%2==1)
            "bleeding":
                var t: float=fposmod(age*0.86+offset*0.25,1.0)
                var pos: Vector2=center+Vector2(sin(offset*2.4)*radius_px*0.64,t*t*height_px*0.60)
                _pose(sprite,pos,Vector2(10.0,lerpf(11.0,22.0,t)),sin(offset*1.8)*0.24,sin(PI*t)*a*0.92,i%2==1)
            "staggered":
                var crown: Vector2=Vector2(0,-height_px-5.0)
                if i==0:
                    _pose(sprite,crown,Vector2(radius_px*2.0,radius_px*0.83),sin(age*1.6)*0.13,a*0.62)
                else:
                    var angle: float=age*2.2+offset*TAU/3.0
                    var pos: Vector2=crown+Vector2(cos(angle)*radius_px*0.65,sin(angle)*radius_px*0.25)
                    var size_px: float=11.0+4.0*sin(angle+0.3)
                    _pose(sprite,pos,Vector2(size_px,size_px),angle*0.45,a*(0.55+0.35*sin(angle+0.6)))

func _process(delta: float) -> void:
    age=fmod(age+delta,600.0)
    var any: bool=false
    for kind in KINDS:
        var remaining: float=maxf(0.0,float(timed.get(kind,0.0))-delta)
        timed[kind]=remaining
        var strength: float=eased_level(float(levels.get(kind,0.0)),bool(flags.get(kind,false)) or remaining>0.0,delta)
        levels[kind]=strength
        _present(kind,strength)
        any=any or strength>0.0 or remaining>0.0 or bool(flags.get(kind,false))
    visible=any
    if not any:
        set_process(false)
