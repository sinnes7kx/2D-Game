extends SceneTree
# Run with isolated XDG data and config directories.
const FOLEY := preload("res://scripts/combat/recorded_impact_foley.gd")
const FX := preload("res://scripts/fx_intensity_v1924.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	assert(game._enter_room("catacomb_ashen_entry"))
	var player: CharacterBody2D = game.player
	player.set_physics_process(false)
	var gallery: Node2D = game.room_view.get_node("Gameplay/GalleryFootsteps")
	var sentry: CharacterBody2D = game.room_view.get_node("Gameplay/Enemies/GallerySentry")
	for enemy in get_nodes_in_group("enemies"):
		if enemy != sentry:
			enemy.set_physics_process(false)
	var samples := FOLEY.streams()
	assert(samples["heavy_step"] != samples["overhead_step"] and samples["hook_seat"] is AudioStreamWAV)
	player.global_position = Vector2(2200, 504)
	assert(not gallery.accept_step(sentry.global_position, player))
	player.global_position = Vector2(2200, 944)
	assert(not gallery.accept_step(Vector2(2300, 944), player))
	var start := sentry.global_position
	for frame in range(330):
		await physics_frame
		if gallery.get_child_count() > 0:
			break
	assert(sentry.global_position.distance_to(start) >= 40.0)
	assert(gallery.get_node_or_null("CeilingDust") is CPUParticles2D, "The upper sentry's steps should shed dust below")
	assert(player.camera_kick > 0.0, "The listener beneath the gallery should feel the step")
	var count := gallery.get_children().filter(func(child: Node) -> bool: return child is CPUParticles2D).size()
	var strength := FX.intensity
	FX.intensity = 0.0
	assert(gallery.accept_step(sentry.global_position, player))
	assert(gallery.get_children().filter(func(child: Node) -> bool: return child is CPUParticles2D).size() == count)
	FX.intensity = strength
	game._cross_room("catacomb_ashen_cistern")
	assert(game.crossing_room and game.room == "catacomb_ashen_entry")
	game._cross_room("lanternhaven")
	while game.crossing_room:
		await process_frame
	assert(game.room == "catacomb_ashen_cistern" and is_zero_approx(game.room_fade.color.a))
	assert(not is_instance_valid(gallery))
	game.queue_free()
	await process_frame
	print("PASS: actual upper patrol, dust and camera response below, muted particles, exclusive room fade and cleanup")
	quit()
