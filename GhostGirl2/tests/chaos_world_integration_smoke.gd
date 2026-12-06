extends SceneTree
## Full main-scene integration, isolated test save only. Positions are controlled
## to isolate the world interactions from ordinary enemy combat.
const MAIN = preload("res://scenes/main.tscn")
var game
var actor
var inv
var capture_dir: String = ""

func _initialize() -> void:
	call_deferred("_verify")

func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func _position(point: Vector2, facing: Vector2) -> void:
	actor.global_position = point
	actor.velocity = Vector2.ZERO
	actor.set_facing(facing)
	actor.snap_render_after_teleport()
	await _frames(3)

func _press(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)

func _capture(name: String) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	assert(image.save_png(capture_dir.path_join(name + ".png")) == OK)

func _town_throw(witnessed: bool) -> void:
	# Two genuine authored residents (not stubbed witness functions), arranged
	# around a real wall in a clear section of the existing town.
	game.set_process(false)
	var town_hare = game.room_view.get_node("Gameplay/TownPhysicalHare")
	var residents: Array[Node] = get_nodes_in_group("town_resident_v317")
	var witnesses: Array[Node] = []
	for resident: Node in residents:
		if not game.room_view.is_ancestor_of(resident):
			continue
		resident.set_scheduled_presence_v340(false,true)
		if witnesses.size() < 2:
			witnesses.append(resident)
	assert(witnesses.size() == 2)
	var site := Vector2(3150,3000)
	for i in range(witnesses.size()):
		var resident = witnesses[i]
		resident.set_scheduled_presence_v340(true,true)
		resident.set_physics_process(false)
		resident.global_position = site + Vector2(-110,-65 if i == 0 else 65)
		resident.facing_key = "right" if witnessed else "left"
	town_hare.global_position = site + Vector2(38,0)
	town_hare.rest_anchor = town_hare.global_position
	var wall := StaticBody2D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(14,86)
	shape.shape = rectangle
	wall.add_child(shape)
	game.room_view.get_node("Gameplay").add_child(wall)
	wall.global_position = site + Vector2(108,0)
	await _position(site,Vector2.RIGHT)
	assert(game._choose_target() == town_hare)
	await _press("interact")
	assert(actor.carrying == town_hare)
	for witness: Node in witnesses:
		assert(witness.witnesses_chaos(site + Vector2(90,0),actor) == witnessed)
	if witnessed:
		game.ui.show_town_remark("Mirelle", "Even lost things deserve a home.")
	var before: int = inv.chaos
	var generation: int = inv.chaos_town_cycle
	# Real carryable throw animation and timed release; the wall actually
	# collides with the body. No direct _hard_impact call.
	actor._begin_throw(Vector2.RIGHT)
	for i in range(120):
		await physics_frame
		if inv.chaos_town_cycle == generation + 1:
			break
	assert(inv.chaos_town_cycle == generation + 1)
	assert(inv.chaos == before + (1 if witnessed else 0))
	assert(actor.carrying == null)
	if witnessed:
		assert(game.ui.chaos_indicator.change == 1)
		assert(game.ui.town_remark.visible and game.ui.town_remark.speaker.text == "Mirelle")
		print("PASS: unrelated NPC speech survives reputation boundary")
		game.ui.close_town_remark()
		await _capture("GhostGirl_Witnessed_Karma")
	else:
		assert(game.ui.chaos_indicator.change == 0)
	await _frames(100)
	assert(not is_instance_valid(town_hare))
	game.set_process(true)
	print("PASS: actual wall impact, " + ("two witnesses count once" if witnessed else "unwitnessed death is neutral"))

func _verify() -> void:
	# Never run this fixture against a player's existing save.
	if OS.get_environment("CHAOS_INTEGRATION_TEST") != "1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		push_error("Chaos integration requires an explicit isolated test home")
		quit(2)
		return
	for path: String in ["user://ghost_girl_treasures_v2.json", "user://ghost_girl_treasures_v1.json", "user://ghost_girl_world_v1.json", "user://ghost_girl_ground_loot_v1.json"]:
		if FileAccess.file_exists(path):
			push_error("Chaos integration requires a fresh test save")
			quit(2)
			return
	capture_dir = OS.get_environment("CHAOS_CAPTURE_DIR")
	game = MAIN.instantiate()
	root.add_child(game)
	current_scene = game
	actor = game.get_node("GhostGirl")
	inv = game.get_node("Inventory")
	await _frames(5)
	assert(game._enter_room("westwood_road"))
	await _frames(5)
	# Isolate this integration test from ordinary combat, but retain the
	# authored room, walls, player physics, inventory and real input routing.
	for enemy: Node in game.room_view.get_node("Gameplay/Enemies").get_children():
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var hare = game.room_view.get_node("Gameplay/TrappedHare")
	assert(hare.rescue_pending and hare.generation == 0)
	var origin: Vector2 = hare.trap_origin
	inv.chaos = 30
	assert(inv.save_game())
	game.ui.chaos_indicator.bind_inventory(inv)
	await game._cross_room("lanternhaven")
	assert(game.room == "westwood_road" and not game.crossing_room)
	print("PASS: live town entry denied at +30")
	await _position(origin + Vector2(-40,0), Vector2.RIGHT)
	assert(game._choose_target() == hare)
	await _press("interact")
	assert(actor.carrying == hare and hare.held)
	assert(inv.chaos == 30)
	await game._cross_room("moonthorn_woods")
	assert(game.room == "westwood_road" and actor.carrying == hare)
	print("PASS: real input pickup and held-animal travel protection")
	# Place player near the snare and release away from its center, still
	# inside the 105-unit threshold after ordinary gentle movement.
	await _position(origin + Vector2(-10,0), Vector2.UP)
	await _press("drop")
	assert(actor.carrying == null)
	await _frames(120)
	assert(is_instance_valid(hare) and hare.rescue_pending and inv.chaos == 30)
	print("PASS: incomplete rescue gives no morality credit")
	await _position(hare.global_position + Vector2(-30,0), Vector2.RIGHT)
	assert(game._choose_target() == hare)
	await _press("interact")
	assert(actor.carrying == hare)
	# Real rendered input may derive facing from the cursor. Stand far
	# enough away that every valid release direction clears the snare.
	await _position(origin + Vector2(-190,-95), Vector2.LEFT)
	await _press("drop")
	assert(actor.carrying == null)
	assert(hare.get_parent() == game.room_view.get_node("Gameplay"))
	assert(inv.chaos == 30)
	game.ui.show_town_remark("Lanternhaven Watch", "No entry. Make amends beyond these walls.")
	assert(game.ui.town_remark.visible)
	for i in range(180):
		await physics_frame
		if inv.chaos == 29:
			break
	assert(inv.chaos == 29 and inv.chaos_road_cycle == 1)
	assert(game.ui.chaos_indicator.change == -1)
	assert(game.ui.chaos_indicator.popup_alpha() > 0.0)
	assert(not game.ui.town_remark.visible)
	print("PASS: obsolete watch notice clears when entry status changes")
	print("PASS: real input release, settled rescue, atomic save, gold icon")
	await _capture("GhostGirl_Rescue_Karma")
	await _frames(100)
	assert(game.ui.chaos_indicator.change == 0)
	assert(game.ui.chaos_indicator.popup_alpha() == 0.0)
	await game._cross_room("lanternhaven")
	assert(game.room == "lanternhaven" and not game.crossing_room)
	assert(inv.chaos == 29)
	assert(game.ui.town_remark != null)
	print("PASS: redemption restores live town entry")
	await _frames(3)
	await _capture("GhostGirl_Town_Return")
	await _town_throw(false)
	inv.chaos_town_next_at = 0
	assert(inv.save_game())
	assert(game._enter_room("lanternhaven"))
	await _frames(5)
	await _town_throw(true)
	assert(inv.chaos == 30)
	await game._cross_room("westwood_road")
	assert(game.room == "westwood_road")
	await game._cross_room("lanternhaven")
	assert(game.room == "westwood_road")
	print("PASS: witnessed harm restores town refusal; exits remain available")
	assert(inv.save_game())
	game.queue_free()
	await process_frame
	print("PASS: Chaos main-scene integration")
	quit(0)
