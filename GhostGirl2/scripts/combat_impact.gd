extends Node2D
## Short, directional contact flash and fragments for confirmed enemy hits.
const FX := preload("res://scripts/fx_intensity_v1924.gd")
const PERF := preload("res://scripts/performance_profiles_v230.gd")
const GLINT := preload("res://assets/effects/v311/water_glint.png")
const SHARD := preload("res://assets/effects/status_v326/steel.png")
const DURATION := 0.32

var age := 0.0
var strength := 1.0
var axis := Vector2.RIGHT
var tint := Color("f6c0a3")
var flash: Sprite2D

static func spawn(target: Node2D, offset: Vector2, axis_hint: Vector2, force: float, color: Color) -> void:
	if not target.is_inside_tree() or FX.intensity <= 0.0:
		return
	var game := target.get_tree().current_scene
	if game == null or target.get_tree().get_nodes_in_group("enemy_contact_fx").size() >= 12:
		return
	var burst: Node2D = new()
	burst.strength = clampf(force, 0.65, 1.65)
	burst.tint = color
	var source := target.get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	var heading := axis_hint
	if heading.is_zero_approx() and source != null:
		heading = target.global_position - source.global_position
	burst.axis = heading.normalized() if not heading.is_zero_approx() else Vector2.RIGHT
	burst.add_to_group("enemy_contact_fx")
	game.add_child(burst)
	burst.global_position = target.global_position + offset
	if game.has_method("track_room_effect"):
		game.call("track_room_effect", burst)

func _ready() -> void:
	z_index = 14
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flash = Sprite2D.new()
	flash.texture = GLINT
	flash.material = glow
	flash.rotation = axis.angle() + PI * 0.5
	add_child(flash)
	var chips := CPUParticles2D.new()
	chips.texture = SHARD
	chips.material = glow
	chips.emitting = false
	chips.amount = 5 if PERF.profile == PERF.Profile.LOW else 10
	chips.one_shot = true
	chips.explosiveness = 0.95
	chips.lifetime = DURATION
	chips.direction = axis
	chips.spread = 69.0
	chips.gravity = Vector2(0, 130)
	chips.initial_velocity_min = 52.0 * strength
	chips.initial_velocity_max = 154.0 * strength
	chips.angle_min = -145.0
	chips.angle_max = 145.0
	var pixels := float(SHARD.get_size().length())
	chips.scale_amount_min = 8.0 / pixels
	chips.scale_amount_max = 25.0 / pixels
	var falloff := Gradient.new()
	falloff.set_color(0, Color(tint, minf(1.0, FX.intensity)))
	falloff.set_color(1, Color(tint, 0.0))
	chips.color_ramp = falloff
	add_child(chips)
	chips.emitting = true
	_update_flash()

func _process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		queue_free()
	else:
		_update_flash()

func _update_flash() -> void:
	var shine := 1.0 - smoothstep(0.0, 0.105, age)
	var size := Vector2(31, 82) * strength * lerpf(1.0, 1.37, 1.0 - shine)
	flash.scale = size / GLINT.get_size()
	flash.modulate = Color(tint.lerp(Color.WHITE, 0.4), shine * minf(1.0, FX.intensity))
