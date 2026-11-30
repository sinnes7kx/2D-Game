extends Node2D
## Presentation only: invoke after a confirmed level-up, never grant XP or write saves.
const SHADER = preload("res://assets/effects/levelup.gdshader")
const CHIME = preload("res://assets/audio/level_up_bell.wav")
const AUDIO = preload("res://scripts/combat_juice_v194.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const DURATION: float = 1.9
const EFFECT_NAME: String = "LevelUpPresentation"
var age: float = 0.0
var pillar: ColorRect
var visual: ShaderMaterial
var chime: AudioStreamPlayer

static func play_on(actor: Node2D) -> Node2D:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return null
	var existing: Node2D = actor.get_node_or_null(EFFECT_NAME) as Node2D
	if is_instance_valid(existing):
		return existing
	var effect: Node2D = load("res://scripts/ui/level_up_effect.gd").new()
	effect.name = EFFECT_NAME
	actor.add_child(effect)
	return effect

func _ready() -> void:
	z_index = 25
	pillar = ColorRect.new()
	pillar.name = "LightPillar"
	pillar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var low: bool = PERF.profile == PERF.Profile.LOW
	var extent: Vector2 = Vector2(160, 260) if low else Vector2(224, 364)
	var ground: float = 0.86
	pillar.position = Vector2(-extent.x * 0.5, -extent.y * ground)
	pillar.size = extent
	visual = ShaderMaterial.new()
	visual.shader = SHADER
	visual.set_shader_parameter("progress", 0.0)
	visual.set_shader_parameter("ground_y", ground)
	visual.set_shader_parameter("rect_aspect", extent.y / extent.x)
	visual.set_shader_parameter("beam_width", 0.088)
	visual.set_shader_parameter("beam_height", 0.80)
	visual.set_shader_parameter("energy", 0.62 if low else 0.88)
	visual.set_shader_parameter("sparkle_amount", 0.22 if low else 0.42)
	visual.set_shader_parameter("rings", 1 if low else 3)
	pillar.material = visual
	add_child(pillar)
	chime = AudioStreamPlayer.new()
	chime.name = "LevelUpBell"
	chime.stream = CHIME
	chime.bus = "Master"
	add_child(chime)
	if AUDIO.sound_level > 0.0:
		chime.volume_db = -10.0 + linear_to_db(AUDIO.sound_level)
		chime.play()

func _process(delta: float) -> void:
	age = minf(DURATION, age + maxf(delta, 0.0))
	visual.set_shader_parameter("progress", age / DURATION)
	if AUDIO.sound_level <= 0.0:
		chime.stop()
	elif chime.playing:
		chime.volume_db = -10.0 + linear_to_db(AUDIO.sound_level)
	if age >= DURATION:
		queue_free()
