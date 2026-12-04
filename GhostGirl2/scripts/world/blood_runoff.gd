extends Node
## Room-authored runoff. Gameplay does not depend on weather quality.
const INPUT_POLICY := preload("res://scripts/ui/input_policy.gd")
const INTERVAL := 0.25
const EVIDENCE_GROUPS := [&"blood_evidence_v352", &"v149_blood_pools"]

@export_range(1.0, 30.0, 0.5) var wash_seconds := 8.0
@export var room_wide := false

var elapsed := 0.0

func _physics_process(delta: float) -> void:
	var game := get_tree().current_scene
	if game == null:
		return
	var room := game.get_node_or_null("Room")
	if room == null or not room.is_ancestor_of(self):
		return
	var hud := game.get_node_or_null("HUD")
	if hud != null and INPUT_POLICY.world_paused(hud):
		return
	elapsed += delta
	if elapsed < INTERVAL:
		return
	var fraction := elapsed / wash_seconds
	elapsed = 0.0
	var water := get_parent() as GhostWaterBody
	wash_in_room(game, room, fraction, func(point: Vector2) -> bool:
		return room_wide or (water != null and water.contains_world_point(point) and not water.is_frozen_at(point)))

static func wash_in_room(game: Node, room: Node, fraction: float, covers: Callable) -> void:
	for group in EVIDENCE_GROUPS:
		for node in game.get_tree().get_nodes_in_group(group):
			var stain := node as Node2D
			if stain == null or stain.is_queued_for_deletion():
				continue
			# Evidence lives either under the active room or under the game
			# as a tracked room effect. Ignore unrelated scene fixtures.
			if not room.is_ancestor_of(stain) and stain.get_parent() != game:
				continue
			if not covers.call(stain.global_position):
				continue
			if group == &"blood_evidence_v352":
				stain.call("wash_blood", fraction)
			else:
				# Cosmetic pools have no tracking state. Their existing draw
				# lifetime still applies if they dry before runoff reaches them.
				stain.modulate.a = maxf(0.0, stain.modulate.a - fraction)
				if is_zero_approx(stain.modulate.a):
					stain.hide()
					stain.queue_free()
