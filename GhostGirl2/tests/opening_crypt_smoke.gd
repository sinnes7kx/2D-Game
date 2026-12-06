extends SceneTree
# Launch with an isolated XDG data and config directory.
const SOUNDS := preload("res://scripts/world/room_soundscape.gd")
const FINISH := preload("res://scripts/world/world_surface_finish.gd")
const PERF := preload("res://scripts/performance_profiles_v230.gd")
const SETTINGS := preload("res://scripts/atmosphere_settings_v278.gd")
const DROP := preload("res://scripts/world_drop.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var game: Node2D = await _launch()
	assert(game.room == "opening_crypt" and not game.rose_hook_available())
	var score: AudioStreamPlayer = game.get_node("ContinuousScoreV315")
	assert(score.get("current_track") == "bell_crypt" and score.stream.loop_end == 667826)
	assert(not game.ui.painted_hud.hook_icon.visible and game.inventory.vault.is_empty())
	assert(SOUNDS.woodland_cue_allowed("opening_crypt") and SOUNDS.cue_stream("opening_crypt", 0) == SOUNDS.BELL_CUE)
	var player: CharacterBody2D = game.player
	assert(player.waking_in_coffin and not player.visible and is_equal_approx(player.crypt_footing(), 0.78))
	var coffin: Node2D = game.room_view.get_node("CoffinAwakening")
	assert(player.global_position.is_equal_approx(coffin.global_position + Vector2(0, 81)))
	await create_timer(2.7).timeout
	assert(not player.waking_in_coffin and player.visible and game.inventory.has_collected("opening_crypt_awakened"))
	assert(player.global_position.is_equal_approx(game.room_view.get_node("SpawnPoints/Default").global_position))
	player.set_physics_process(false)
	var lessons: CanvasLayer = game.room_view.get_node("BellCryptLessons")
	var keeper: CharacterBody2D = game.room_view.get_node("Gameplay/Enemies/TheBellKeeper")
	keeper.set_physics_process(false)
	var sneak_key := InputEventKey.new()
	sneak_key.physical_keycode = KEY_Y
	var bindings := preload("res://scripts/input/keybindings_v351.gd")
	var previous_keys := bindings.keyboard_events("sneak")
	bindings.replace_events("sneak", [sneak_key])
	lessons.set("active", false)
	player.global_position = Vector2(1150, 665)
	await create_timer(0.35).timeout
	assert(lessons.caption.text == "Hold Y to sneak" and lessons.card.visible, "%s / %s / %.3f" % [lessons.caption.text, lessons.card.visible, lessons.age])
	lessons.set("age", 3.19)
	await create_timer(0.07).timeout
	assert(not lessons.card.visible)
	bindings.replace_events("sneak", previous_keys)
	keeper.hit(5.0)
	var contact: Array[Node] = get_nodes_in_group("enemy_contact_fx")
	assert(contact.size() == 1 and contact[0].get_child_count() == 2)
	keeper.awareness_v351 = 1.0
	keeper.search_left_v351 = 10.0
	player.global_position = Vector2(304, 332)
	await physics_frame
	keeper.call("_advance_awareness_v351", player, 9.9)
	assert(keeper.awareness_v351 == 1.0 and is_equal_approx(keeper.search_left_v351, 0.1))
	keeper.call("_advance_awareness_v351", player, 0.11)
	assert(keeper.awareness_v351 < 1.0 and is_zero_approx(keeper.search_left_v351))
	assert(keeper.alerted_speed() > player.pursuit_sprint_speed())
	var fixtures: Node = game.room_view.get_node("Gameplay/TreasureChests")
	assert(fixtures.get_node("BurialArms").loot_data.item_id == "dusk_needle")
	var linen: GhostItemInstance = game.inventory.add_loot(fixtures.get_node("BellKeepersCoffer").loot_data, 66142, "normal")
	assert(linen != null and game.inventory.equip_at(game.inventory.contents.find(linen)))
	assert(is_equal_approx(player.crypt_footing(), 1.0) and game.inventory.get_stat_total("move_speed_pct") >= 8.0)
	var lamp := PointLight2D.new()
	for i in range(3):
		SETTINGS.shadow_quality = i
		SETTINGS.apply_shadow(lamp, true)
		assert(lamp.shadow_enabled and lamp.shadow_filter == i and SETTINGS.shadow_budget() == [1, 3, 8][i])
	SETTINGS.shadow_quality = SETTINGS.ShadowQuality.MEDIUM
	lamp.free()
	var devices: Node2D = game.room_view.get_node("Gameplay/CatacombDevicesV353")
	var gate: Node2D = devices.get_node("SluiceGate")
	var ring: Node2D = devices.get_node("BrassRing")
	assert(not gate.opened and ring.is_in_group("hook_switch") and not ring.is_in_group("interactable"))
	assert(not player.rose_hook.try_cast_object())
	player.global_position = devices.get_node("RoseHook").global_position + Vector2(16, 0)
	await physics_frame
	game.interact()
	assert(game.rose_hook_available() and game.ui.painted_hud.hook_icon.visible)
	game.queue_free()
	await process_frame
	game = await _launch()
	assert(game.room == "opening_crypt" and game.rose_hook_available() and not game.player.waking_in_coffin)
	player = game.player
	player.set_physics_process(false)
	devices = game.room_view.get_node("Gameplay/CatacombDevicesV353")
	gate = devices.get_node("SluiceGate")
	ring = devices.get_node("BrassRing")
	player.global_position = Vector2(920, 694)
	await create_timer(0.35).timeout
	var hand: Vector2 = player.get_node("Hand").global_position
	var ray: Dictionary = player.rose_hook._raycast(hand, ring.global_position)
	assert(ray.get("collider") == ring, "The oblique route must have a clear hook shot")
	assert(player.rose_hook._cast(player.rose_hook.MODE_OBJECT, ring.global_position))
	await create_timer(0.35).timeout
	assert(gate.opening)
	var seat := preload("res://assets/audio/elemental/hook_seat.wav")
	var latch_voices := get_nodes_in_group("ghost_impact_audio")
	assert(latch_voices.any(func(voice: Node) -> bool: return voice is AudioStreamPlayer2D and voice.stream == seat))
	await create_timer(1.25).timeout
	assert(gate.opened and gate.collision_layer == 0)
	player.global_position = game.room_view.get_node("Gameplay/Portals/lanternhaven").global_position
	await physics_frame
	game.interact()
	assert(game.crossing_room and game.room == "opening_crypt")
	game.interact()
	while game.crossing_room:
		await process_frame
	assert(game.room == "lanternhaven" and game.inventory.has_collected("opening_crypt_escaped"))
	assert(is_zero_approx(game.room_fade.color.a))
	assert(game.get_node("ContinuousScoreV315").get("current_track") == "town")
	game.queue_free()
	await process_frame
	game = await _launch()
	assert(game.room == "lanternhaven" and game.rose_hook_available())
	game.inventory.collected_pickups.erase("opening_crypt_started")
	game.inventory.collected_pickups.erase("opening_crypt_escaped")
	assert(game.inventory.save_game())
	game.queue_free()
	await process_frame
	game = await _launch()
	assert(game.room == "lanternhaven" and game.rose_hook_available(), "Existing saves bypass the opening")
	assert(game._enter_room("westwood_road"))
	assert(game.room_view.get_node("Gameplay/PineStand15/Trunk").shape != null)
	var first_position: Vector2 = game.room_view.get_node("Gameplay/Enemies/Wraith0").position
	assert(game._enter_room("lanternhaven") and game._enter_room("westwood_road"))
	assert(first_position != game.room_view.get_node("Gameplay/Enemies/Wraith0").position)
	assert(game.room_view.get_node("Gameplay/Enemies/Wraith0").drop_seed == 240193)
	assert(game._enter_room("lanternhaven"))
	var town: Node2D = game.room_view
	var pine: Sprite2D = town.get_node("Forest/Pine000/Canopy")
	var masonry: Sprite2D = town.get_node("PlazaStonework")
	var plaza_fixture: Sprite2D = town.get_node("PlazaLanternWest")
	assert(pine.material is ShaderMaterial and masonry.material is ShaderMaterial and plaza_fixture.material is ShaderMaterial)
	assert(pine.material != masonry.material and plaza_fixture.material != masonry.material)
	assert(game.player.body_art.material != pine.material)
	assert(FINISH.is_swaying_tree(pine))
	assert(FINISH.wind_amplitude(PERF.Profile.LOW, 1.0) == 0.0)
	assert(FINISH.wind_amplitude(PERF.Profile.HIGH, 0.0) == 0.0)
	assert(FINISH.wind_amplitude(PERF.Profile.BALANCED, 1.0) == 5.0)
	assert(FINISH.wind_amplitude(PERF.Profile.HIGH, 1.0) == 8.0)
	assert(pine.material == FINISH.materials[FINISH.Finish.SWAYING_TREE])
	var doorway: Node2D = town.get_node("Portals/lanternhaven_east_house")
	player = game.player
	player.global_position = doorway.global_position + Vector2(0, 62)
	player.set_facing(Vector2.UP)
	assert(doorway.can_enter_from(player.global_position) and not doorway.can_enter_from(doorway.global_position - Vector2(0, 64)))
	var doorstep: Vector2 = player.global_position
	game.interact()
	assert(game.crossing_room and game.room == "lanternhaven")
	Input.action_press("right")
	await create_timer(0.20).timeout
	Input.action_release("right")
	assert(player.global_position.is_equal_approx(doorstep) and game.room == "lanternhaven")
	while game.crossing_room:
		await process_frame
	assert(game.room == "lanternhaven_east_house")
	assert(game._enter_room("lanternhaven"))
	for road: Array in [
		["westwood_road", "left", Vector2(107, 0), Vector2(525, 2250)],
		["colosseum", "right", Vector2(-107, 0), Vector2(6620, 2480)],
		["moonwake_crypt", "down", Vector2(0, -107), Vector2(3480, 4310)],
	]:
		town = game.room_view
		var exit: Node2D = town.get_node("Portals/" + str(road[0]))
		player.global_position = exit.global_position + Vector2(road[2])
		Input.action_press(road[1])
		await create_timer(0.85).timeout
		Input.action_release(road[1])
		assert(game.room == road[0], "Walking the road should reach " + str(road[0]))
		assert(game._enter_room("lanternhaven"))
		assert(player.global_position.distance_to(road[3]) < 1.0)
	var ember: Node2D = game.room_view.get_node("Gameplay/RestShrines/TownEmber")
	assert(game._legacy_town_point(Vector2(1550, 1450)).distance_to(ember.global_position) <= 1.0)
	var card := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	card.fill(Color.WHITE)
	assert(not DROP.weapon_silhouette(card))
	card.fill(Color.TRANSPARENT)
	card.fill_rect(Rect2i(12, 4, 6, 24), Color.WHITE)
	assert(DROP.weapon_silhouette(card))
	game.queue_free()
	await process_frame
	print("PASS: new crypt, rebound tutorial, hit feedback, ten-second pursuit, gated hook, reload, timed town doors and all three walkable town roads")
	quit()

func _launch() -> Node2D:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	return game
