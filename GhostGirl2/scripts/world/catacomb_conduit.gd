extends Node2D

const WARNING_SECONDS := 0.9
const COOLDOWN_SECONDS := 3.2
const SURFACE := preload("res://assets/effects/cistern_conduit.gdshader")
const STONE := preload("res://assets/world/catacomb_v353/stone_stair_treads.png")
const AUDIO := preload("res://scripts/combat_juice_v194.gd")
const INPUT_POLICY := preload("res://scripts/ui/input_policy.gd")
const NOISE := preload("res://scripts/world/world_noise_v354.gd")

@onready var water: GhostWaterBody = get_parent()
var surface: ShaderMaterial
var warning_left := 0.0
var cooldown_left := 0.0

func _ready() -> void:
	var wet_stone := Polygon2D.new()
	wet_stone.polygon = water.get_node("WaterPolygon").polygon
	wet_stone.texture = STONE
	wet_stone.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	surface = ShaderMaterial.new()
	surface.shader = SURFACE
	wet_stone.material = surface
	add_child(wet_stone)
	set_physics_process(false)

func trigger_manual_v354() -> bool:
	if warning_left > 0.0 or cooldown_left > 0.0:
		return false
	warning_left = WARNING_SECONDS
	AUDIO.play(get_tree().current_scene, global_position, "bell_chain", -13.0)
	set_physics_process(true)
	return true

func _physics_process(delta: float) -> void:
	var root := get_tree().current_scene
	var hud := root.get_node_or_null("HUD") if root != null else null
	if hud != null and INPUT_POLICY.world_paused(hud):
		return
	if warning_left > 0.0:
		warning_left = maxf(0.0, warning_left - delta)
		surface.set_shader_parameter("charge", 1.0 - warning_left / WARNING_SECONDS)
		if warning_left == 0.0:
			_discharge()
			cooldown_left = COOLDOWN_SECONDS
	else:
		cooldown_left = maxf(0.0, cooldown_left - delta)
		surface.set_shader_parameter("charge", 0.0)
		surface.set_shader_parameter("flash", smoothstep(0.0, 0.32, cooldown_left - (COOLDOWN_SECONDS - 0.32)))
		if cooldown_left == 0.0:
			set_physics_process(false)

func _discharge() -> void:
	surface.set_shader_parameter("flash", 1.0)
	NOISE.emit(self, global_position, 325.0, 1.0)
	AUDIO.play(get_tree().current_scene, global_position, "spell_release", -10.0)
	for group in ["ghost_girl_player", "enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var actor := node as Node2D
			if actor == null or actor.is_queued_for_deletion() or not water.contains_world_point(actor.global_position):
				continue
			if water.is_frozen_at(actor.global_position):
				continue # Spell-created ice provides a dry foothold.
			var ray := PhysicsRayQueryParameters2D.create(global_position, actor.global_position, 2)
			if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			if group == "ghost_girl_player":
				if float(actor.get("jump_time_left")) <= 0.0 and actor.has_method("receive_damage"):
					actor.call("receive_damage", 20.0, global_position)
			elif actor.has_method("hit_environment_v354"):
				actor.call("hit_environment_v354", 34.0, global_position)
