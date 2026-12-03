extends SceneTree

class Discoveries extends Node:
	var committed: bool = false

	func commit_discovery(_key: String) -> bool:
		committed = true
		return true

	func has_collected(_key: String) -> bool:
		return committed

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var discoveries := Discoveries.new()
	root.add_child(discoveries)
	for placement in [["entry", "Barrier1"], ["ossuary", "Barrier0"], ["watch", "Barrier1"]]:
		var scene: PackedScene = load("res://scenes/rooms/catacomb_ashen_%s.tscn" % placement[0])
		var room := scene.instantiate()
		var wall = room.get_node("Gameplay/CatacombDevicesV353/" + str(placement[1]))
		wall.get_parent().remove_child(wall)
		room.free()
		root.add_child(wall)
		wall.set_process(false)
		discoveries.committed = false
		wall.restore_from_inventory(discoveries)
		var art: Image = wall.wall_texture.get_image()
		assert(Vector2(art.get_size()) == wall.panel_size and not art.is_invisible())
		var colors: Dictionary = {}
		for y in range(art.get_height()):
			for x in range(art.get_width()):
				colors[art.get_pixel(x, y)] = true
		assert(colors.size() >= 3)
		wall.enable_catacomb_shadow_v366()
		assert(wall.on_melee_contact_v353(false, 1.0))
		wall.set_process(false)
		assert(wall.reveal_sound.playing and wall.reveal_sound.stream.get_length() > 0.8)
		assert(not wall.on_melee_contact_v353(false, 1.0))
		wall._process(0.5)
		assert(wall.alpha > 0.0 and wall.alpha < 1.0)
		assert(wall.collision_layer == 2 and wall.shadow_v366.visible)
		wall._process(0.7)
		await process_frame
		assert(wall.opened and wall.alpha == 0.0 and wall.collision_layer == 0)
		assert(not wall.shadow_v366.visible and discoveries.committed)
		wall.queue_free()
	print("All three hidden walls have patterned masonry, positional audio and a collision-synchronized fade")
	quit()
