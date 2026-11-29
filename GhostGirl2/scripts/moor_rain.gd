@tool
extends Node2D
const PERF_V230 = preload("res://scripts/performance_profiles_v230.gd")
const WEATHER=preload("res://scripts/world/textured_weather_v311.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
var batch: MultiMeshInstance2D
var last_settings: int=-1
var last_intensity: float=-1.0
var last_wind: float=INF
var last_preview: bool=false
var last_profile_revision: int = -1
var followed_player: Node2D = null
## Local, camera-adjacent drizzle. Keeping only nearby streaks alive avoids
## expensive whole-map particles in the 10,368 x 6,912 wilderness.
@export_range(0.0, 1.0, 0.05) var intensity: float = 0.38
@export_range(-160.0, 160.0, 5.0) var wind: float = 42.0
@export_range(40, 260, 5) var streak_count: int = 140
@export var editor_preview: bool = false
const VIEW_SIZE := Vector2(2900.0, 1850.0)

func _ready() -> void:
    z_index=42
    _populate_drops()

func _populate_drops() -> void:
    if is_instance_valid(batch):
        batch.hide()
        batch.queue_free()
    batch=WEATHER.make_batch(self,0,clampi(streak_count,40,260),Rect2(-VIEW_SIZE*0.5-Vector2(40,40),VIEW_SIZE+Vector2(80,80)))
    var rng: RandomNumberGenerator=RandomNumberGenerator.new()
    rng.seed=121601
    for i in range(batch.multimesh.instance_count):
        WEATHER.seed_instance(batch,i,Vector2.ZERO,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    _refresh()

static func visible_count(capacity: int,amount: float,density: float) -> int:
    return clampi(roundi(float(capacity)*clampf(amount,0.0,1.0)*clampf(density,0.0,1.0)),0,capacity)

func _refresh() -> void:
    last_profile_revision=PERF_V230.revision
    last_settings=SETTINGS.revision
    last_intensity=intensity
    last_wind=wind
    last_preview=editor_preview
    var density: float=1.0 if Engine.is_editor_hint() else PERF_V230.rain_density()
    var amount: float=intensity if Engine.is_editor_hint() else intensity*SETTINGS.strength()
    var count: int=visible_count(batch.multimesh.instance_count,amount,density)
    WEATHER.show_count(batch,0 if Engine.is_editor_hint() and not editor_preview else count)
    var mat: ShaderMaterial=batch.material as ShaderMaterial
    mat.set_shader_parameter("strength",amount)
    mat.set_shader_parameter("wind",wind)
    mat.set_shader_parameter("view_extent",VIEW_SIZE)

func _process(_delta: float) -> void:
    if not Engine.is_editor_hint():
        if not is_instance_valid(followed_player) or not followed_player.is_inside_tree() or followed_player.is_queued_for_deletion():
            followed_player=get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
        if not is_instance_valid(followed_player):
            batch.hide()
            return
        global_position=followed_player.global_position
    if batch.multimesh.instance_count!=clampi(streak_count,40,260):
        _populate_drops()
    elif last_profile_revision!=PERF_V230.revision or last_settings!=SETTINGS.revision or last_intensity!=intensity or last_wind!=wind or last_preview!=editor_preview or (not Engine.is_editor_hint() and batch.multimesh.visible_instance_count>0 and not batch.visible):
        _refresh()
