extends RefCounted
## Confirmed-contact presentation. Never applies status or damage.
const AUDIO := preload("res://scripts/combat_juice_v194.gd")
const FX := preload("res://scripts/fx_intensity_v1924.gd")
const PERF := preload("res://scripts/performance_profiles_v230.gd")
const SHOCK := 4
const COLORS := [Color.TRANSPARENT, Color("ff9c45"), Color("a8e9ff"), Color("fff0b0"), Color("a7aaff")]
const SOUNDS := ["", "element_fire", "element_cold", "element_light", "element_shock"]
const TEXTURES := [
	null,
	preload("res://assets/effects/status_v326/ember.png"),
	preload("res://assets/effects/status_v326/steel.png"),
	preload("res://assets/effects/v311/spectral_mote.png"),
	preload("res://assets/effects/status_v326/lightning.png"),
]

static func supports(element: int) -> bool:
	return element > 0 and element < COLORS.size()

static func trail(projectile: Node2D, element: int, axis: Vector2) -> void:
	if not supports(element) or FX.intensity <= 0.0 or projectile.has_node("ElementTrail"):
		return
	var dust := _particles(element, true)
	dust.name = "ElementTrail"
	dust.direction = -axis.normalized()
	dust.position = axis.normalized() * 8.0
	projectile.add_child(dust)
	dust.emitting = true

static func impact(source: Node, point: Vector2, element: int, axis: Vector2 = Vector2.ZERO) -> void:
	if not supports(element):
		return
	var game := source.get_tree().current_scene
	if game == null:
		return
	AUDIO.play(game, point, SOUNDS[element], -17.5)
	if FX.intensity <= 0.0 or game.get_tree().get_nodes_in_group("elemental_impact").size() >= 12:
		return
	var sparks := _particles(element, false)
	sparks.add_to_group("elemental_impact")
	sparks.direction = axis.normalized() if not axis.is_zero_approx() else Vector2.UP
	sparks.finished.connect(sparks.queue_free)
	game.add_child(sparks)
	sparks.global_position = point
	if game.has_method("track_room_effect"):
		game.call("track_room_effect", sparks)
	sparks.emitting = true

static func _particles(element: int, ongoing: bool) -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.emitting = false
	sparks.one_shot = not ongoing
	sparks.amount = (5 if ongoing else 8) if PERF.profile == PERF.Profile.LOW else (9 if ongoing else 16)
	sparks.texture = TEXTURES[element]
	sparks.z_index = 25
	sparks.local_coords = false
	sparks.lifetime = 0.16 if ongoing else 0.39
	sparks.explosiveness = 0.0 if ongoing else 0.88
	sparks.spread = 27.0 if ongoing else (38.0 if element == 2 else 115.0)
	sparks.gravity = Vector2(0, -72.0 if element == 1 else 48.0)
	sparks.initial_velocity_min = 22.0 if ongoing else 70.0
	sparks.initial_velocity_max = 72.0 if ongoing else 183.0
	sparks.angular_velocity_min = -145.0
	sparks.angular_velocity_max = 145.0
	var pixels := float(sparks.texture.get_size().length())
	sparks.scale_amount_min = 5.0 / pixels
	sparks.scale_amount_max = (12.0 if ongoing else 19.0) / pixels
	var ramp := Gradient.new()
	ramp.set_color(0, Color(COLORS[element], minf(1.0, FX.intensity)))
	ramp.set_color(1, Color(COLORS[element], 0.0))
	sparks.color_ramp = ramp
	var material := CanvasItemMaterial.new()
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = material
	return sparks
