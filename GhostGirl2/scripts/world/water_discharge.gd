class_name WaterDischarge
extends Node2D
const ELEMENTAL_FEEDBACK := preload("res://scripts/combat/elemental_feedback.gd")
## A single room-owned pulse from a confirmed wet electrocution contact.
const GEOMETRY := preload("res://scripts/combat_geometry.gd")
const RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
const AUDIO := preload("res://scripts/combat_juice_v194.gd")
const INPUT_POLICY := preload("res://scripts/ui/input_policy.gd")
const WARN_SECONDS := 0.52
const FLASH_SECONDS := 0.23
const REACH := 150.0

var water: GhostWaterBody
var damage := 0.0
var direct_hits: Array[int] = []
var age := 0.0
var endpoints := PackedVector2Array()

static func at_contact(actor: Node2D, point: Vector2, excluded: Array[int], hit_damage: float) -> bool:
	for node in actor.get_tree().get_nodes_in_group("water_body"):
		var body := node as GhostWaterBody
		if body == null or body.is_queued_for_deletion() or not body.contains_world_point(point) or body.is_frozen_at(point):
			continue
		var pulse := WaterDischarge.new()
		pulse.water = body
		pulse.damage = minf(12.0, hit_damage * 0.24)
		pulse.direct_hits = excluded.duplicate()
		body.add_child(pulse)
		pulse.global_position = point
		AUDIO.play(actor.get_tree().current_scene, point, "bell_chain", -20.0)
		return true
	return false

func _physics_process(delta: float) -> void:
	var scene := get_tree().current_scene
	var hud := scene.get_node_or_null("HUD") if scene != null else null
	if hud != null and INPUT_POLICY.world_paused(hud):
		return
	var before := age
	age += delta
	if before < WARN_SECONDS and age >= WARN_SECONDS:
		_release()
	if age >= WARN_SECONDS + FLASH_SECONDS:
		queue_free()
	else:
		queue_redraw()

func _release() -> void:
	if water.is_frozen_at(global_position):
		queue_free()
		return
	ELEMENTAL_FEEDBACK.impact(self, global_position, ELEMENTAL_FEEDBACK.SHOCK)
	for group in ["enemies", "ghost_girl_player"]:
		for node in get_tree().get_nodes_in_group(group):
			var actor := node as Node2D
			if actor == null or actor.is_queued_for_deletion() or direct_hits.has(actor.get_instance_id()):
				continue
			if group == "ghost_girl_player" and float(actor.get("jump_time_left")) > 0.0:
				continue
			if not _reaches(actor.global_position):
				continue
			endpoints.append(to_local(actor.global_position))
			if group == "ghost_girl_player":
				actor.call("receive_damage", damage, global_position)
			elif actor.has_method("hit_environment_v354"):
				actor.call("hit_environment_v354", damage, global_position)
			elif actor.has_method("hit"):
				actor.call("hit", damage, 0.0)

func _reaches(point: Vector2) -> bool:
	var distance := global_position.distance_squared_to(point)
	if distance > REACH * REACH or not water.contains_water_segment(global_position, point) or water.is_frozen_at(point):
		return false
	if distance < 0.01:
		return true
	var query := PhysicsRayQueryParameters2D.create(global_position, point, GEOMETRY.WORLD_MASK)
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _draw() -> void:
	if age < WARN_SECONDS:
		var charge := age / WARN_SECONDS
		RIBBON.wave(self, Vector2.ZERO, lerpf(5.0, 17.0, charge), 1.8, Color("a6ddff", 0.24 + charge * 0.4))
		return
	var fade := 1.0 - clampf((age - WARN_SECONDS) / FLASH_SECONDS, 0.0, 1.0)
	RIBBON.wave(self, Vector2.ZERO, lerpf(23.0, 12.0, fade), 2.5, Color("b4daff", fade * 0.40))
	for endpoint in endpoints:
		var curve := PackedVector2Array([Vector2.ZERO])
		var across := endpoint.normalized().orthogonal()
		for i in range(1, 16):
			var u := float(i) / 16.0
			var bend := (sin(u * 23.0) * 3.0 + sin(u * 83.0) * 1.6) * sin(u * PI)
			curve.append(endpoint * u + across * bend)
		curve.append(endpoint)
		draw_polyline(curve, Color(0.26, 0.55, 0.97, fade * 0.21), 6.0, true)
		draw_polyline(curve, Color(0.73, 0.92, 1.0, fade * 0.86), 1.25, true)
