extends Node2D
## Pairs the playable upper gallery with the corresponding ceiling below.
const AUDIO := preload("res://scripts/combat_juice_v194.gd")
const FX := preload("res://scripts/fx_intensity_v1924.gd")
const PERF := preload("res://scripts/performance_profiles_v230.gd")
const DUST := preload("res://assets/effects/v311/spectral_mote.png")

@export var upper: Rect2
@export var lower: Rect2

func _ready() -> void:
	add_to_group("overhead_footsteps")

static func report(source: Node2D, listener: Node2D) -> bool:
	for zone in source.get_tree().get_nodes_in_group("overhead_footsteps"):
		if zone.accept_step(source.global_position, listener):
			return true
	return false

func accept_step(point: Vector2, listener: Node2D) -> bool:
	var local := to_local(point)
	if not upper.has_point(local) or not lower.has_point(to_local(listener.global_position)):
		return false
	var projected := to_global(lower.position + ((local - upper.position) / upper.size) * lower.size)
	AUDIO.play(self, projected, "overhead_step", -21.0)
	if listener.has_method("on_world_impact"):
		listener.call("on_world_impact", projected, 1.65)
	if FX.intensity > 0.0 and get_child_count() < 7:
		_falling_dust(projected)
	return true

func _falling_dust(point: Vector2) -> void:
	var dust := CPUParticles2D.new()
	dust.name = "CeilingDust"
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 5 if PERF.profile == PERF.Profile.LOW else 10
	dust.lifetime = 0.84
	dust.explosiveness = 0.72
	dust.texture = DUST
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(26, 5)
	dust.direction = Vector2.DOWN
	dust.spread = 32.0
	dust.gravity = Vector2(5, 65)
	dust.initial_velocity_min = 9.0
	dust.initial_velocity_max = 39.0
	dust.scale_amount_min = 0.10
	dust.scale_amount_max = 0.23
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.66, 0.58, 0.48, 0.54 * FX.intensity))
	ramp.set_color(1, Color(0.52, 0.47, 0.44, 0.0))
	dust.color_ramp = ramp
	dust.z_index = 28
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.global_position = point + Vector2(0, -68)
	dust.emitting = true
