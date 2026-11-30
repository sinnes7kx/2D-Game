extends Node2D
## Shared one-shot light pillar: level gains and successful dew heals are presentation only.
const SHADER = preload("res://assets/effects/levelup.gdshader")
const CHIME = preload("res://assets/audio/level_up_bell.wav")
const HEAL_CHIME = preload("res://assets/audio/healing_glass.wav")
const AUDIO = preload("res://scripts/combat_juice_v194.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const DURATION: float = 1.9
const EFFECT_NAME: String = "LevelUpPresentation"
const HEAL_NAME: String = "HealingPresentation"
const HEAL_DURATION: float = 1.05
var healing: bool = false
var duration: float = DURATION
var age: float = 0.0
var pillar: ColorRect
var visual: ShaderMaterial
var chime: AudioStreamPlayer

static func play_on(actor: Node2D) -> Node2D:
	return _spawn(actor, false)

static func play_heal_on(actor: Node2D, before: float, after: float) -> Node2D:
	if not is_finite(before) or not is_finite(after) or after <= before:
		return null
	return _spawn(actor, true)

static func clear_on(actor: Node2D) -> void:
	if not is_instance_valid(actor):
		return
	for effect_name in [EFFECT_NAME, HEAL_NAME]:
		var effect: Node2D = actor.get_node_or_null(effect_name) as Node2D
		if is_instance_valid(effect):
			effect.hide()
			effect.set_process(false)
			var voice: AudioStreamPlayer = effect.get_node_or_null("LevelUpBell") as AudioStreamPlayer
			if voice != null:
				voice.stop()
			effect.queue_free()

static func _spawn(actor: Node2D, is_healing: bool) -> Node2D:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
		return null
	var effect_name: String = HEAL_NAME if is_healing else EFFECT_NAME
	var existing: Node2D = actor.get_node_or_null(effect_name) as Node2D
	if is_instance_valid(existing):
		return existing
	var effect: Node2D = load("res://scripts/ui/level_up_effect.gd").new()
	effect.name = effect_name
	effect.set("healing", is_healing)
	actor.add_child(effect)
	return effect

func _ready() -> void:
	z_index = 25
	duration = HEAL_DURATION if healing else DURATION
	pillar = ColorRect.new()
	pillar.name = "LightPillar"
	pillar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var low: bool = PERF.profile == PERF.Profile.LOW
	var extent: Vector2 = Vector2(160, 260) if low else Vector2(224, 364)
	if healing:
		extent = Vector2(116, 232) if low else Vector2(160, 320)
	var ground: float = 0.9 if healing else 0.86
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
	if healing:
		# Owner-approved healing material: match the reference inspector.
		visual.set_shader_parameter("color_main", Color("62b991"))
		visual.set_shader_parameter("color_core", Color("fff7db"))
		visual.set_shader_parameter("beam_width", 0.15)
		visual.set_shader_parameter("beam_height", 0.9)
		visual.set_shader_parameter("rect_aspect", 2.0)
		visual.set_shader_parameter("energy", 0.48 if low else 0.65)
		visual.set_shader_parameter("speed", 1.0)
		visual.set_shader_parameter("sparkle_amount", 0.15 if low else 0.42)
		visual.set_shader_parameter("rings", 1 if low else 2)
		visual.set_shader_parameter("ring_perspective", 0.28)
		visual.set_shader_parameter("ground_glow", 1.0)
	else:
		visual.set_shader_parameter("color_main", Color("ffeecb"))
		visual.set_shader_parameter("color_core", Color.WHITE)
	pillar.material = visual
	add_child(pillar)
	chime = AudioStreamPlayer.new()
	chime.name = "LevelUpBell"
	chime.stream = HEAL_CHIME if healing else CHIME
	chime.bus = "Master"
	add_child(chime)
	if AUDIO.sound_level > 0.0:
		chime.volume_db = (-16.0 if healing else -10.0) + linear_to_db(AUDIO.sound_level)
		chime.play()

func _process(delta: float) -> void:
	age = minf(duration, age + maxf(delta, 0.0))
	visual.set_shader_parameter("progress", age / duration)
	if AUDIO.sound_level <= 0.0:
		chime.stop()
	elif chime.playing:
		chime.volume_db = (-16.0 if healing else -10.0) + linear_to_db(AUDIO.sound_level)
	if age >= duration:
		queue_free()
