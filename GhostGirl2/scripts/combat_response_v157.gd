extends Node2D
## Texture-backed defensive impact sprites. Existing confirmed-contact
## triggers, lifetimes and group budget are preserved.
const STEEL: Texture2D=preload("res://assets/effects/status_v326/steel.png")
const DODGE: Texture2D=preload("res://assets/effects/status_v326/dodge.png")
const HALO: Texture2D=preload("res://assets/effects/status_v326/halo.png")
const SPARK: Texture2D=preload("res://assets/effects/status_v326/stagger.png")
var kind: String = "evade"
var direction: Vector2 = Vector2.RIGHT
var tint: Color = Color("cfb6ec")
var duration: float = 0.38
var time_left: float = 0.38
var layers: Array[Sprite2D]=[]
var luminous: CanvasItemMaterial

func _ready() -> void:
    add_to_group("combat_feedback_v157")
    duration=0.21 if kind=="release" else (0.34 if kind=="evade" else (0.46 if kind=="ready" else 0.52))
    if kind in ["parry","perfect_parry","perfect_dodge"]:
        duration=0.62 if kind=="perfect_parry" else (0.44 if kind=="perfect_dodge" else 0.31)
    time_left=duration
    z_index=45
    luminous=CanvasItemMaterial.new()
    luminous.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
    luminous.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
    match kind:
        "evade","perfect_dodge":
            for i in range(3 if kind=="perfect_dodge" else 1):
                _add_layer(DODGE)
        "parry":
            _add_layer(STEEL)
            _add_layer(SPARK)
        "perfect_parry","riposte":
            _add_layer(STEEL)
            _add_layer(HALO)
            _add_layer(HALO)
            _add_layer(SPARK)
        "ready":
            _add_layer(HALO)
            _add_layer(SPARK)
        _:
            _add_layer(SPARK)
    _present(0.0)

func _add_layer(texture: Texture2D) -> void:
    var sprite: Sprite2D=Sprite2D.new()
    sprite.texture=texture
    sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    sprite.material=luminous
    sprite.self_modulate.a=0.0
    add_child(sprite)
    layers.append(sprite)

static func _pose(sprite: Sprite2D,pos: Vector2,dimensions: Vector2,angle: float,color: Color,opacity: float) -> void:
    sprite.position=pos
    sprite.rotation=angle
    sprite.scale=dimensions/sprite.texture.get_size()
    sprite.self_modulate=Color(color.r,color.g,color.b,clampf(opacity,0.0,1.0))
    sprite.visible=opacity>0.004

func _process(delta: float) -> void:
    time_left-=delta
    if time_left<=0.0:
        queue_free()
        return
    _present(clampf(1.0-time_left/maxf(0.001,duration),0.0,1.0))

func _present(progress: float) -> void:
    var ease: float=1.0-pow(1.0-progress,3.0)
    var fade: float=smoothstep(0.0,0.055,progress)*pow(1.0-progress,1.55)
    var flash: float=smoothstep(0.0,0.025,progress)*pow(1.0-progress,4.0)
    var forward: Vector2=direction.normalized() if direction.length_squared()>0.01 else Vector2.RIGHT
    var angle: float=forward.angle()
    match kind:
        "evade","perfect_dodge":
            for i in range(layers.size()):
                var offset: float=float(i)
                var size_px: float=lerpf(37.0,90.0 if kind=="perfect_dodge" else 70.0,ease)+offset*8.0
                _pose(layers[i],-forward*(offset*11.0+ease*9.0),Vector2(size_px,size_px*0.83),angle,Color.WHITE,fade*(0.88-offset*0.21))
        "parry","perfect_parry","riposte":
            var perfect: bool=kind!="parry"
            var size_px: float=lerpf(40.0,114.0 if perfect else 72.0,ease)
            _pose(layers[0],Vector2.ZERO,Vector2(size_px,size_px),angle+progress*0.15,Color.WHITE,fade*0.93)
            if perfect:
                _pose(layers[1],Vector2.ZERO,Vector2.ONE*lerpf(35.0,118.0,ease),angle+ease*0.18,Color.WHITE,fade*0.79)
                _pose(layers[2],Vector2.ZERO,Vector2.ONE*lerpf(29.0,88.0,ease),-angle-ease*0.28,Color.WHITE,fade*0.56)
                _pose(layers[3],Vector2.ZERO,Vector2.ONE*lerpf(23.0,48.0,ease),angle,Color.WHITE,flash*0.94)
            else:
                _pose(layers[1],Vector2.ZERO,Vector2.ONE*lerpf(18.0,31.0,ease),angle,Color.WHITE,flash*0.80)
        "ready":
            _pose(layers[0],Vector2.ZERO,Vector2.ONE*lerpf(46.0,73.0,ease),angle,Color.WHITE,fade*0.66)
            _pose(layers[1],Vector2(0,-18.0-ease*10.0),Vector2.ONE*15.0,angle,Color.WHITE,fade*0.70)
        _:
            _pose(layers[0],Vector2.ZERO,Vector2(lerpf(20.0,45.0,ease),lerpf(12.0,30.0,ease)),angle,tint,fade*0.74)
