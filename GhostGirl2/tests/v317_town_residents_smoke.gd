extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")
const FRAMES = preload("res://scripts/town_resident_frames_v319.gd")
const MARKET = preload("res://scripts/town_market_v323.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	if MARKET.offer(100) == MARKET.offer(101) or MARKET.offer(100) != MARKET.offer(104) or MARKET.claim_key(100) == MARKET.claim_key(101) or MARKET.seed_for_day(100) == MARKET.seed_for_day(101):
		_fail("Daily market stock contract")
		return
	var town: Node2D = TOWN.instantiate()
	root.add_child(town)
	var residents: Node2D = town.get_node("Gameplay/ResidentsV317")
	if residents.get_child_count() != 4 or not residents.y_sort_enabled:
		_fail("Resident count or y sorting")
		return
	var names: Array[String] = []
	var textures: Array[String] = []
	var painted_count: int = 0
	# Check the frame contract even if the optional art pack is not installed.
	var mock: ImageTexture = ImageTexture.create_from_image(Image.create(512, 864, false, Image.FORMAT_RGBA8))
	var mock_frames: SpriteFrames = FRAMES.build(mock)
	if mock_frames == null or mock_frames.get_animation_names().size() != 8:
		_fail("Painted frame contract")
		return
	for child in residents.get_children():
		var npc: CharacterBody2D = child as CharacterBody2D
		if npc == null or not npc.is_in_group("interactable") or not npc.is_in_group("town_resident_v317") or npc.is_in_group("enemy"):
			_fail("Friendly interaction registration")
			return
		npc.call("_face", Vector2.DOWN)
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
		var gazes: PackedStringArray = npc.get("stop_directions")
		var stops: PackedFloat32Array = npc.get("stop_seconds")
		if gazes.size() != route.size() or stops.size() != route.size() or float(npc.call("_stop_duration", 0)) != stops[0]:
			_fail("Resident stop schedule")
			return
		if side == null or back == null or side == back or side == art.texture or back == art.texture or side.get_size() != Vector2(128, 144) or back.get_size() != Vector2(128, 144) or route.size() < 3 or route[0] != Vector2.ZERO:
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
		var painted: AnimatedSprite2D = npc.get_node_or_null("PaintedArtV319") as AnimatedSprite2D
		if ResourceLoader.exists(FRAMES.atlas_path(label), "Texture2D"):
			if painted == null or art.visible or painted.sprite_frames.get_animation_names().size() != 8:
				_fail("Installed painted NPC not active")
				return
			painted_count += 1
			for animation in painted.sprite_frames.get_animation_names():
				if painted.sprite_frames.get_frame_count(animation) != 4:
					_fail("Wrong painted animation frame count")
					return
				for frame in range(4):
					if painted.sprite_frames.get_frame_texture(animation, frame).get_size() != Vector2(128, 144):
						_fail("Wrong painted frame size")
						return
			npc.call("_face", Vector2.LEFT)
			npc.set("moving", true)
			npc.call("_sync_painted_art")
			if painted.animation != &"walk_left" or not painted.flip_h:
				_fail("Painted walking direction")
				return
			npc.set("moving", false)
			npc.call("_face", Vector2.DOWN)
			npc.call("_sync_painted_art")
			if painted.animation != &"idle_front" or painted.flip_h:
				_fail("Painted idle transition")
				return
		elif painted != null or not art.visible:
			_fail("Missing atlas fallback")
			return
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
	var workstations: Node2D = town.get_node("Gameplay/WorkstationsV321")
	if workstations.get_child_count() != 4:
		_fail("Missing town work areas")
		return
	for child in workstations.get_children():
		var worker: Node = child.get("resident") as Node
		if worker == null or not worker.is_in_group("town_resident_v317"):
			_fail("Work area is not linked to its resident")
			return
		worker.set("conversation_left", 0.0)
		if not bool(worker.call("is_working_at_stop", 0)):
			_fail("Home activity should be active at rest")
			return
		worker.set("visitor_near", true)
		if bool(worker.call("is_working_at_stop", 0)):
			_fail("Work should pause for a visitor")
			return
		worker.set("visitor_near", false)
	var fletcher: Node = residents.get_node("Yselle")
	if not str(fletcher.call("contextual_remark", true)).contains("Three perfect arrows"):
		_fail("Fletcher does not acknowledge the existing completion flag")
		return
	var mirelle: Node = residents.get_node("Mirelle")
	var edrin: Node = residents.get_node("Edrin")
	if mirelle.get("social_partner") != edrin or edrin.get("social_partner") != mirelle or int(mirelle.get("social_stop")) != 4 or int(edrin.get("social_stop")) != 6:
		_fail("Hearth gathering links")
		return
	if bool(mirelle.call("is_social_resting")) or bool(edrin.call("is_social_resting")):
		_fail("Hearth rest activated away from hearth")
		return
	var cats: Node2D = town.get_node("Gameplay/TownCatsV322")
	if cats.get_child_count() != 2 or get_nodes_in_group("town_cat_v322").size() != 2:
		_fail("Town cats missing")
		return
	for animal in cats.get_children():
		var cat_art: AnimatedSprite2D = animal.get_node_or_null("CatArt") as AnimatedSprite2D
		if cat_art == null or cat_art.sprite_frames.get_animation_names().size() != 3 or animal.is_in_group("interactable") or animal.is_in_group("enemy"):
			_fail("Cat art or safe ambient behavior")
			return
		for anim in cat_art.sprite_frames.get_animation_names():
			if cat_art.sprite_frames.get_frame_count(anim) != 4:
				_fail("Cat frame count")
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
	if OS.get_environment("GHOSTGIRL_REQUIRE_PAINTED_NPCS") == "1" and painted_count != 4:
		_fail("Painted release requires all four real NPC atlases")
		return
	town.free()
	if not get_nodes_in_group("town_resident_v317").is_empty() or not get_nodes_in_group("town_cat_v322").is_empty():
		_fail("Resident group leaked after leaving town")
		return
	print("v3.23 PASS: route, interaction, frame contract; painted atlases installed: %d/4" % painted_count)
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
