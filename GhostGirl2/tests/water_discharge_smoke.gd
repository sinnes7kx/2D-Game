extends SceneTree
# Run with isolated XDG data and config directories.

class Target extends Node2D:
	var health := 300.0
	var applications := 0

	func hit(damage: float, _poise: float) -> void:
		health -= damage

	func affliction_health() -> float:
		return health

	func apply_affliction(kind: String, _damage: float) -> bool:
		assert(kind == "electrocuted")
		applications += 1
		return true

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	assert(game._enter_room("weeping_brook"))
	for enemy in get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)
	var player: CharacterBody2D = game.player
	player.set_physics_process(false)
	var water: GhostWaterBody = game.room_view.get_node("Gameplay/WaterBodies/UpperRiver")
	var origin := water.global_position
	var direct := _target(water, Vector2(0, 0))
	var other_direct := _target(water, Vector2(0, 30))
	var secondary := _target(water, Vector2(85, -85))
	var distant := _target(water, Vector2(0, 205))
	var dry := _target(water, Vector2(125, -55))
	var behind_wall := _target(water, Vector2(-60, -55))
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(12, 12)
	shape.shape = rectangle
	wall.add_child(shape)
	water.add_child(wall)
	wall.position = Vector2(-30, -27.5)

	var item: GhostItemData = load("res://items/v203_rosequartz_morningstar.tres")
	var inventory: Node = game.inventory
	var acquired: GhostItemInstance = inventory.add_loot(item, 6904, "unique")
	assert(acquired != null)
	assert(inventory.equip_at(inventory.contents.find(acquired)))
	player.global_position = origin + Vector2(0, -42)
	player.set("attack_direction", Vector2.DOWN)
	player.set("active_attack_style", "maul")
	await physics_frame
	player.set("heavy_attack", false)
	player.call("_strike_nearby_enemies")
	assert(direct.applications == 0 and not _has_pulse(water))
	player.set("heavy_attack", true)
	player.call("_strike_nearby_enemies")
	assert(direct.applications == 1 and other_direct.applications == 1)
	assert(_has_pulse(water) and secondary.health == 300.0)
	var direct_hp := direct.health
	var other_hp := other_direct.health
	var health: float = player.get("health")
	player.set("jump_time_left", 1.0)
	await create_timer(0.7).timeout
	assert(secondary.health < 300.0 and secondary.health >= 288.0)
	assert(direct.health == direct_hp and other_direct.health == other_hp)
	assert(distant.health == 300.0 and dry.health == 300.0 and behind_wall.health == 300.0)
	assert(player.get("health") == health)
	var secondary_hp := secondary.health
	await create_timer(0.35).timeout
	assert(secondary.health == secondary_hp and not _has_pulse(water))
	player.set("jump_time_left", 0.0)
	assert(water.freeze_near(secondary.global_position, 20.0, 2.0))
	assert(WaterDischarge.at_contact(player, origin, [direct.get_instance_id(), other_direct.get_instance_id()], 100.0))
	await create_timer(0.65).timeout
	assert(secondary.health == secondary_hp and player.get("health") < health)

	# One concave water polygon can enclose points on either side of dry land.
	water.water_polygon.polygon = PackedVector2Array([
		Vector2(-90, -90), Vector2(90, -90), Vector2(90, 90), Vector2(30, 90),
		Vector2(30, -30), Vector2(-30, -30), Vector2(-30, 90), Vector2(-90, 90)])
	assert(not water.contains_water_segment(origin + Vector2(-60, 25), origin + Vector2(60, 25)))
	assert(water.contains_water_segment(origin + Vector2(-60, -60), origin + Vector2(60, -60)))
	game.queue_free()
	await process_frame
	print("PASS: Dawn's Sorrow conducts in Weeping Brook with bounded, single-hit damage, bank, wall, jump and ice protection")
	quit()

func _target(parent: Node2D, offset: Vector2) -> Target:
	var actor := Target.new()
	parent.add_child(actor)
	actor.position = offset
	actor.add_to_group("enemies")
	return actor

func _has_pulse(water: GhostWaterBody) -> bool:
	for child in water.get_children():
		if child is WaterDischarge:
			return true
	return false
