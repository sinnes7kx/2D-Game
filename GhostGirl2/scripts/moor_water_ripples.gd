@tool
extends Node2D
## Texture-backed expanding ripples on editable water polygons.
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
const PERF=preload("res://scripts/performance_profiles_v230.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
@export_range(3,24,1) var glint_count: int=11
@export_range(0.0,1.0,0.05) var glint_strength: float=0.45
var local_centers: Array[Vector3]=[]
var batch: MultiMeshInstance2D
var revision: int=-1
var perf_revision: int=-1
var old_strength: float=-1.0
var old_count: int=-1

func _ready() -> void:
    _create_glints()

func _create_glints() -> void:
    old_count=glint_count
    local_centers.clear()
    if is_instance_valid(batch):
        batch.hide()
        batch.queue_free()
        batch=null
    var water: GhostWaterBody=get_parent() as GhostWaterBody
    if water==null:
        return
    var polygon: CollisionPolygon2D=water.get_node_or_null("WaterPolygon") as CollisionPolygon2D
    if polygon==null or polygon.polygon.size()<3:
        return
    var points: PackedVector2Array=PackedVector2Array()
    for point in polygon.polygon:
        points.append(to_local(polygon.to_global(point)))
    var bounds: Rect2=Rect2(points[0],Vector2.ZERO)
    for point in points:
        bounds=bounds.expand(point)
    batch=WEATHER.make_batch(self,1,glint_count,bounds.grow(40.0))
    var rng: RandomNumberGenerator=RandomNumberGenerator.new()
    rng.seed=121202+points.size()*13
    for _i in range(glint_count*16):
        var at: Vector2=Vector2(rng.randf_range(bounds.position.x,bounds.end.x),rng.randf_range(bounds.position.y,bounds.end.y))
        if not Geometry2D.is_point_in_polygon(at,points):
            continue
        var distance: float=INF
        for edge in range(points.size()):
            var nearest: Vector2=Geometry2D.get_closest_point_to_segment(at,points[edge],points[(edge+1)%points.size()])
            distance=minf(distance,at.distance_to(nearest))
        if distance<10.0:
            continue
        var seed: float=rng.randf()
        WEATHER.seed_instance(batch,local_centers.size(),at,Color(seed,rng.randf(),minf(1.0,distance/40.0),0.0))
        local_centers.append(Vector3(at.x,at.y,seed*TAU))
        if local_centers.size()>=glint_count:
            break
    _refresh()

func _refresh() -> void:
    if not is_instance_valid(batch):
        return
    revision=SETTINGS.revision
    perf_revision=PERF.revision
    old_strength=glint_strength
    var amount: float=glint_strength*(1.0 if Engine.is_editor_hint() else SETTINGS.strength())
    var density: float=0.55 if PERF.profile==PERF.Profile.LOW and not Engine.is_editor_hint() else 1.0
    WEATHER.show_count(batch,roundi(local_centers.size()*density) if amount>0.0 else 0)
    var mat: ShaderMaterial=batch.material as ShaderMaterial
    mat.set_shader_parameter("strength",amount)
    mat.set_shader_parameter("ink",Color("b1c6e4"))

func _process(_delta: float) -> void:
    if old_count!=glint_count:
        _create_glints()
    elif revision!=SETTINGS.revision or perf_revision!=PERF.revision or old_strength!=glint_strength:
        _refresh()
