extends SceneTree
# Run with isolated XDG data and config directories to preserve real saves.

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	assert(game._enter_room("catacomb_ashen_cistern"))
	var pike: Node2D = game.room_view.get_node("Gameplay/Enemies/Encounter2")
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	var player: Node2D = game.player
	player.set_physics_process(false)
	var devices: Node2D = game.room_view.get_node("Gameplay/CatacombDevicesV353")
	var water: GhostWaterBody = devices.get_node("ConductiveBasin")
	var conduit: Node2D = water.get_node("Conduit")
	var lever: Node2D = devices.get_node("ConduitLever")
	player.global_position = lever.global_position + Vector2(-32, 0)
	pike.global_position = water.global_position + Vector2(-95, 14)
	assert(water.contains_world_point(pike.global_position))
	assert(not water.contains_world_point(player.global_position))
	assert(not water.contains_world_point(water.global_position + Vector2(0, 62)))
	var pike_hp: float = pike.get("hp")
	var player_hp: float = player.get("health")
	await physics_frame
	game.interact()
	assert(conduit.get("warning_left") > 0.0, "Manual interaction did not arm conduit")
	assert(not conduit.trigger_manual_v354(), "Warning allowed rearm")
	await create_timer(0.45).timeout
	assert(pike.get("hp") == pike_hp, "Damage before tell completed")
	await create_timer(0.65).timeout
	assert(pike.get("hp") < pike_hp, "Submerged Pike did not take damage")
	assert(player.get("health") == player_hp, "Dry player took damage")
	var damaged_hp: float = pike.get("hp")
	assert(not conduit.trigger_manual_v354(), "Cooldown allowed rearm")
	await create_timer(3.2).timeout
	assert(pike.get("hp") == damaged_hp, "Discharge repeated")
	pike.global_position = water.global_position + Vector2(-75, 0)
	player.global_position = water.global_position + Vector2(110, 0)
	player.set("jump_time_left", 1.0)
	assert(water.freeze_near(pike.global_position, 30, 2.0))
	lever.on_hook_latched()
	assert(conduit.get("warning_left") > 0.0)
	await create_timer(1.05).timeout
	assert(pike.get("hp") == damaged_hp, "Ice did not protect Pike")
	assert(player.get("health") == player_hp, "Jumping player took damage")
	await create_timer(3.2).timeout
	player.set("jump_time_left", 0.0)
	lever.on_hook_latched()
	await create_timer(1.05).timeout
	assert(player.get("health") < player_hp, "Standing in the water caused no damage")
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(6, 40)
	shape.shape = rectangle
	game.room_view.add_child(wall)
	wall.add_child(shape)
	wall.global_position = water.global_position + Vector2(52, 0)
	player.set("invulnerable_time", 0.0)
	var health_after_hit: float = player.get("health")
	await create_timer(3.3).timeout
	assert(conduit.trigger_manual_v354())
	await create_timer(1.05).timeout
	assert(player.get("health") == health_after_hit, "Discharge passed through a wall")
	game.queue_free()
	await process_frame
	print("PASS: normal interaction, hook callback, warning, wet Pike, dry shoulder, one hit, cooldown, ice, jump, vulnerable player and wall occlusion")
	quit()
