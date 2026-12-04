extends SceneTree
# Launch with an isolated XDG data and config directory.
const SOUNDS := preload("res://scripts/world/room_soundscape.gd")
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
	var card := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	card.fill(Color.WHITE)
	assert(not DROP.weapon_silhouette(card))
	card.fill(Color.TRANSPARENT)
	card.fill_rect(Rect2i(12, 4, 6, 24), Color.WHITE)
	assert(DROP.weapon_silhouette(card))
	game.queue_free()
	await process_frame
	print("PASS: new crypt, gated hook, reload, geometry, town arrival, forest trunks and transparent weapon check")
	quit()

func _launch() -> Node2D:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	return game
