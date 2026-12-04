extends SceneTree
# Run with isolated XDG data and config directories.
const RULES := preload("res://scripts/character_progression.gd")
const KEYS := preload("res://scripts/input/keybindings_v351.gd")
const STAIN := preload("res://scripts/world/blood_evidence_v352.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	assert(game._enter_room("catacomb_ashen_cistern"))
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	var player: CharacterBody2D = game.player
	player.set_physics_process(false)
	player.global_position = Vector2(1224, 1656)
	player.set("controller_active_v260", true)
	player.call("set_facing", Vector2.RIGHT)
	var target := player.global_position + Vector2(110, 0)
	await physics_frame
	assert(KEYS.defaults.has("cast_rain") and KEYS.keyboard_events("cast_rain")[0].physical_keycode == KEY_K)
	assert(not player.call("_begin_rain"))
	var inventory: Node = game.inventory
	inventory.character_xp = RULES.threshold(4)
	assert(not inventory.learn_skill_node("rain"))
	assert(inventory.learn_skill_node("moon") and inventory.learn_skill_node("rain"))
	assert(not inventory.learn_skill_node("rain"))
	inventory.load_game()
	assert(inventory.skill_ranks.get("rain") == 1)
	var stain := STAIN.new()
	game.add_child(stain)
	stain.global_position = target
	game.track_room_effect(stain)
	var stamina: float = player.get("stamina")
	assert(player.call("_begin_rain"), "Learned Rain must start in clear terrain")
	assert(player.get("stamina") < stamina and not player.call("_begin_rain"))
	player.call("_advance_spell", 0.4)
	assert(not stain.is_in_group("blood_evidence_v352"))
	var patch := _patch(game.room_view)
	assert(patch != null and patch.water == null)
	player.call("_advance_spell", 0.25)
	player.set("rain_cooldown", 0.0)
	player.global_position += Vector2(36, 0)
	assert(player.call("_begin_rain"))
	player.call("_advance_spell", 0.4)
	assert(patch.water != null and patch.water.contains_world_point(target))
	assert(patch.water.freeze_near(target, 15.0, 3.0))
	assert(patch.water.is_frozen_at(target))
	patch.remaining = 0.01
	await create_timer(0.1).timeout
	assert(_patch(game.room_view) == null)
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(9, 70)
	shape.shape = rectangle
	wall.add_child(shape)
	game.room_view.add_child(wall)
	wall.global_position = player.global_position + Vector2(50, 0)
	await physics_frame
	player.set("rain_cooldown", 0.0)
	var before_blocked_cast: float = player.get("stamina")
	assert(not player.call("_begin_rain"))
	assert(player.get("stamina") == before_blocked_cast and _patch(game.room_view) == null)
	game.queue_free()
	await process_frame
	print("PASS: Rain unlock and reload, stamina, cooldown, blood removal, overlapping pool, frost, and expiry")
	quit()

func _patch(room: Node) -> TargetedRain:
	for child in room.get_children():
		if child is TargetedRain and not child.is_queued_for_deletion():
			return child
	return null
