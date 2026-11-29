extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var town: Node2D = TOWN.instantiate()
	root.add_child(town)
	var residents: Node2D = town.get_node("Gameplay/ResidentsV317")
	if residents.get_child_count() != 4 or not residents.y_sort_enabled:
		_fail("Resident count or y sorting")
		return
	var names: Array[String] = []
	var textures: Array[String] = []
	for child in residents.get_children():
		var npc: CharacterBody2D = child as CharacterBody2D
		if npc == null or not npc.is_in_group("interactable") or not npc.is_in_group("town_resident_v317") or npc.is_in_group("enemy"):
			_fail("Friendly interaction registration")
			return
		var art: Sprite2D = npc.get_node("Art") as Sprite2D
		var feet: CollisionShape2D = npc.get_node("Feet") as CollisionShape2D
		var label: String = str(npc.get("resident_name"))
		if art == null or art.texture == null or art.texture.get_size() != Vector2(128, 144) or feet == null or feet.shape == null or npc.collision_layer != 2 or npc.collision_mask != 7:
			_fail("Missing original artwork or foot collision")
			return
		if label.is_empty() or label in names or art.texture.resource_path in textures:
			_fail("Duplicate resident identity or artwork")
			return
		var side: Texture2D = npc.get("side_art") as Texture2D
		var back: Texture2D = npc.get("back_art") as Texture2D
		var route: PackedVector2Array = npc.get("route_offsets")
		if side == null or back == null or side == back or side == art.texture or back == art.texture or side.get_size() != Vector2(128, 144) or back.get_size() != Vector2(128, 144) or route.size() != 3 or route[0] != Vector2.ZERO:
			_fail("Directional artwork or local route missing")
			return
		npc.call("_face", Vector2.UP)
		if art.texture != back:
			_fail("Back-facing art")
			return
		npc.call("_face", Vector2.LEFT)
		if art.texture != side or not art.flip_h:
			_fail("Side-facing art")
			return
		npc.call("_face", Vector2.DOWN)
		names.append(label)
		textures.append(art.texture.resource_path)
		var prompt: String = str(npc.call("prompt_text"))
		var first: String = str(npc.call("interact"))
		var second: String = str(npc.call("interact"))
		if not prompt.begins_with("E  TALK TO ") or not first.begins_with(label + " · ") or first == second or str(npc.call("interact")) != first:
			_fail("Resident interaction or remark cycle")
			return
	if get_nodes_in_group("town_resident_v317").size() != 4 or not get_nodes_in_group("enemy").is_empty():
		_fail("Town must remain safe")
		return
	# Actual movement and approach freeze in the headless physics scene.
	var walker: CharacterBody2D = residents.get_node("Mirelle")
	walker.set("dwell_left", 0.0)
	walker.set("conversation_left", 0.0)
	var origin: Vector2 = walker.position
	for i in range(20):
		await physics_frame
	if walker.position.distance_to(origin) < 1.0:
		_fail("Resident did not walk its local route")
		return
	var guest: Node2D = Node2D.new()
	root.add_child(guest)
	guest.global_position = walker.global_position + Vector2(0, 90)
	guest.add_to_group("town_resident_visitor_v318")
	await physics_frame
	await physics_frame
	var stopped: Vector2 = walker.position
	for i in range(12):
		await physics_frame
	if not bool(walker.get("visitor_near")) or walker.position.distance_to(stopped) > 0.01:
		_fail("Resident did not pause for visitor")
		return
	guest.free()
	town.free()
	if not get_nodes_in_group("town_resident_v317").is_empty():
		_fail("Resident group leaked after leaving town")
		return
	print("v3.18 PASS: four residents, directional art, route movement, approach pause, cleanup")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
