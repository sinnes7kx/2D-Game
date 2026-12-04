extends SceneTree
# Run with isolated XDG data and config directories.

const EVIDENCE := preload("res://scripts/world/blood_evidence_v352.gd")
const POOL := preload("res://scripts/blood_pool_v149.gd")
const SETTINGS := preload("res://scripts/atmosphere_settings_v278.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	assert(game._enter_room("catacomb_ashen_cistern"))
	var player: CharacterBody2D = game.player
	player.set_physics_process(false)
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	var devices: Node2D = game.room_view.get_node("Gameplay/CatacombDevicesV353")
	var water: GhostWaterBody = devices.get_node("ConductiveBasin")
	var hunter: Node2D = game.room_view.get_node("Gameplay/Enemies/Encounter2")
	var origin := water.global_position
	hunter.global_position = origin - Vector2(100, 0)
	hunter.set("awareness_facing_v351", Vector2.RIGHT)
	var wet := _spawn_stain(game, origin, 0)
	var dry := _spawn_stain(game, origin + Vector2(0, 62), 1)
	var ice := _spawn_stain(game, origin + Vector2(110, 0), 2)
	assert(water.freeze_near(ice.global_position, 24.0, 20.0))
	var pool := POOL.new()
	water.add_child(pool)
	var corpse: Node2D = preload("res://scripts/world/human_corpse_v351.gd").new()
	game.add_child(corpse)
	corpse.global_position = origin
	corpse.set_physics_process(false)
	game.track_room_effect(corpse)
	await physics_frame
	hunter.call("_inspect_blood_v353")
	assert(hunter.get("last_seen_v351") == origin)
	assert(wet.noticed.has(hunter.get_instance_id()))

	var map: Node = game.ui.painted_hud
	map.call("toggle_map")
	assert(game.ui.is_gameplay_paused())
	await create_timer(0.55).timeout
	assert(wet.washed == 0.0 and pool.modulate.a == 1.0)
	map.call("toggle_map")
	await create_timer(2.0).timeout
	assert(wet.modulate.a < dry.modulate.a and wet.is_in_group("blood_evidence_v352"))
	assert(pool.modulate.a < 1.0 and ice.washed == 0.0)
	await create_timer(6.6).timeout
	assert(not is_instance_valid(wet) and not is_instance_valid(pool))
	assert(is_instance_valid(corpse) and corpse.is_in_group("human_corpse_v351"))
	assert(is_instance_valid(ice) and ice.washed == 0.0)
	assert(hunter.get("last_seen_v351") == origin, "Runoff must leave learned suspicion intact")
	hunter.call("_inspect_blood_v353")
	assert(hunter.get("last_seen_v351") == dry.global_position)

	assert(game._enter_room("hollow_veil_moor"))
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	# Visual quality is optional. Gameplay runoff still advances with it disabled.
	SETTINGS.preset = 0
	SETTINGS.revision += 1
	var moor := _spawn_stain(game, player.global_position, 0)
	await create_timer(2.0).timeout
	assert(moor.washed > 0.0)
	await create_timer(10.6).timeout
	assert(not is_instance_valid(moor))
	assert(not is_instance_valid(dry) and not is_instance_valid(ice) and not is_instance_valid(corpse))
	game.queue_free()
	await process_frame
	print("PASS: Moor rain and Cistern runoff remove evidence, respect dry and frozen ground, and leave bodies and known suspicion intact")
	quit()

func _spawn_stain(game: Node2D, point: Vector2, order: int) -> Node2D:
	var stain := EVIDENCE.new()
	game.add_child(stain)
	stain.global_position = point
	stain.trail_id = 121
	stain.sequence = order
	game.track_room_effect(stain)
	return stain
