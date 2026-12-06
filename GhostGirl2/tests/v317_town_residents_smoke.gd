extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")
const FRAMES = preload("res://scripts/town_resident_frames_v319.gd")
const RESIDENT_ART = preload("res://scripts/town_resident_v317.gd")
const MARKET = preload("res://scripts/town_market_v323.gd")
const ENCOUNTERS = preload("res://scripts/town_encounter_library_v324.gd")
const WORK = preload("res://scripts/town_workstation_v321.gd")
const SOCIAL = preload("res://scripts/town_encounter_director_v324.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	if MARKET.offer(100) == MARKET.offer(101) or MARKET.offer(100) != MARKET.offer(104) or MARKET.claim_key(100) == MARKET.claim_key(101) or MARKET.seed_for_day(100) == MARKET.seed_for_day(101):
		_fail("Daily market stock contract")
		return
	var town: Node2D = TOWN.instantiate()
	root.add_child(town)
	if MARKET.offer(100, true) == MARKET.offer(100) or MARKET.claim_key(100, true) == MARKET.claim_key(100) or MARKET.seed_for_day(100, true) == MARKET.seed_for_day(100):
		_fail("Traveling stock must have independent claims and seeds")
		return
	var travelers: Node = town.get_node("Gameplay/TravelingVisitors")
	var traveler_art: Dictionary = {}
	for npc in travelers.get_children():
		var front: Texture2D = npc.get_node("Art").texture
		for texture in [front, npc.get("side_art"), npc.get("back_art")]:
			if texture == null or texture.get_size() != Vector2(128, 144) or traveler_art.has(texture.resource_path) or not texture.resource_path.ends_with("_visitor.svg"):
				_fail("Traveler needs unique directional art")
				return
			traveler_art[texture.resource_path] = true
		npc.set_physics_process(false)
		if npc.is_in_group("interactable") or npc.collision_layer != 0:
			_fail("Arriving traveler could be interacted with or block the road")
			return
		# Walk the actual scene route, exercising every collision sweep.
		for i in range(260):
			npc.call("_advance_route", 0.25)
			if bool(npc.call("is_visiting")):
				break
		if not bool(npc.call("is_visiting")):
			_fail("Traveler could not reach authored visit stop: " + str(npc.name))
			return
		npc.set("dwell_left", 0.01)
		npc.call("_advance_route", 0.25)
		if bool(npc.call("is_visiting")):
			_fail("Expired visit still accepts interaction")
			return
		for i in range(70):
			npc.call("_advance_route", 0.25)
			if bool(npc.get("visit_finished")):
				break
		if not bool(npc.get("visit_finished")) or npc.visible or npc.is_in_group("interactable"):
			_fail("Traveler could not leave or remained interactable")
			return
	var residents: Node2D = town.get_node("Gameplay/ResidentsV317")
	var director: Node2D = town.get_node("Gameplay/AmbientEncountersV324")
	# Disable chance-driven starts during deterministic regression checks.
	director.set_physics_process(false)
	if residents.get_child_count() != 4 or not residents.y_sort_enabled:
		_fail("Resident count or y sorting")
		return
	var names: Array[String] = []
	var textures: Array[String] = []
	var painted_count: int = 0
	var compact_count: int = 0
	var compact_atlas: Texture2D = load(RESIDENT_ART.COMPACT_PATH) as Texture2D
	if compact_atlas == null or compact_atlas.get_size() != Vector2(192, 162):
		_fail("Missing compact resident raster atlas")
		return
	var compact_image: Image = compact_atlas.get_image()
	for label in RESIDENT_ART.COMPACT_NAMES:
		for direction in ["front", "back", "right"]:
			var crop: Image = compact_image.get_region(Rect2i(RESIDENT_ART.compact_region(label, direction)))
			if crop.get_size() != Vector2i(48, 54) or not crop.get_used_rect().has_area() or crop.get_pixel(0, 0).a > 0.1:
				_fail("Invalid compact resident pose: " + label + " " + direction)
				return
	if RESIDENT_ART.compact_region("Sable", "front").has_area() or RESIDENT_ART.compact_region("Mirelle", "unknown").has_area():
		_fail("Unexpected compact pose mapping")
		return
	# Check the frame contract even if the optional art pack is not installed.
	var mock: ImageTexture = ImageTexture.create_from_image(Image.create(512, 864, false, Image.FORMAT_RGBA8))
	var mock_frames: SpriteFrames = FRAMES.build(mock)
	if mock_frames == null or mock_frames.get_animation_names().size() != 8:
		_fail("Painted frame contract")
		return
	var wide: ImageTexture = ImageTexture.create_from_image(Image.create(1024,864,false,Image.FORMAT_RGBA8))
	var wide_frames: SpriteFrames = FRAMES.build(wide)
	assert(wide_frames!=null and wide_frames.get_animation_names().size()==8)
	for clip in wide_frames.get_animation_names():
		assert(wide_frames.get_frame_count(clip)==8)
		assert(wide_frames.get_animation_speed(clip)==(20.0 if str(clip).begins_with("walk_") else 4.0))
		var last: AtlasTexture = wide_frames.get_frame_texture(clip,7) as AtlasTexture
		assert(last.region.position.x==896.0 and last.region.size==Vector2(128,144))
	assert(FRAMES.frame_columns(Vector2(768,864))==0)
	assert(RESIDENT_ART.resident_clip(mock_frames,"walk_left")=="walk_left")
	mock_frames.clear("walk_left")
	assert(RESIDENT_ART.resident_clip(mock_frames,"walk_left")=="walk_back")
	for face in ["front","back","right"]:
		mock_frames.clear("walk_"+face)
	assert(RESIDENT_ART.resident_clip(mock_frames,"walk_left")=="idle_left")
	for face in ["front","back","right","left"]:
		mock_frames.clear("idle_"+face)
	assert(RESIDENT_ART.resident_clip(mock_frames,"walk_left").is_empty())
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
				if painted.sprite_frames.get_frame_count(animation) not in [4,8]:
					_fail("Wrong painted animation frame count")
					return
				for frame in range(painted.sprite_frames.get_frame_count(animation)):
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
		else:
			var compact: Sprite2D = npc.get_node_or_null("CompactResidentArt") as Sprite2D
			if painted != null or compact == null or art.visible or not compact.visible or compact.texture != compact_atlas:
				_fail("Compact resident art not active")
				return
			compact_count += 1
			for direction in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
				npc.call("_face", direction)
				if compact.region_rect != RESIDENT_ART.compact_region(label, str(npc.get("facing_key"))) or compact.flip_h != (direction == Vector2.LEFT):
					_fail("Compact resident facing")
					return
			npc.call("_face", Vector2.DOWN)
			npc.call("_animate", 0.1)
			if not compact.scale.is_equal_approx(art.scale * RESIDENT_ART.COMPACT_SCALE) or not is_equal_approx(compact.rotation, art.rotation) or not compact.position.is_equal_approx(art.position):
				_fail("Compact resident footprint or movement")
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
	# Put two residents at their real hearth stops for deterministic event tests.
	var left: CharacterBody2D = residents.get_node("Mirelle") as CharacterBody2D
	var right: CharacterBody2D = residents.get_node("Edrin") as CharacterBody2D
	left.position = Vector2(1650, 1390)
	right.position = Vector2(1760, 1390)
	left.set("last_stop", 4)
	right.set("last_stop", 6)
	for npc in [left, right]:
		npc.set("visitor_near", false)
		npc.set("conversation_left", 0.0)
		npc.set("dwell_left", 20.0)
		npc.set("moving", false)
	await physics_frame
	if not bool(director.call("try_begin", left, right, "hearth_story")):
		_fail("Eligible hearth conversation did not start")
		return
	if left.get("ambient_partner") != right or right.get("ambient_partner") != left or bool(left.get("moving")) or bool(left.call("is_working_at_stop", 4)):
		_fail("Encounter lock or work pause")
		return
	var before_event: Vector2 = left.position
	director.call("_physics_process", 0.5)
	if left.get("social_pose") == Vector2.ZERO or right.get("social_pose") == Vector2.ZERO:
		_fail("Conversation must visibly animate both actors")
		return
	for i in range(10):
		await physics_frame
	if left.position.distance_to(before_event) > 0.01:
		_fail("Encounter failed to hold routine")
		return
	# A player interaction preempts the encounter immediately on its next tick.
	left.call("interact")
	director.call("_physics_process", 0.1)
	if left.get("ambient_partner") != null or right.get("ambient_partner") != null or not (director.get("current_event") as Dictionary).is_empty():
		_fail("Encounter failed to release both participants")
		return
	if director.get("recent_events").get("Edrin:Mirelle", []) != ["hearth_story"] or director.get("bonds").has("Edrin:Mirelle"):
		_fail("Interrupted chatter must remember the line without changing the relationship")
		return
	if left.get("social_pose") != Vector2.ZERO or right.get("social_pose") != Vector2.ZERO:
		_fail("Interrupted conversation left a social gesture active")
		return
	if SOCIAL.gesture_pose("argument", true, 0.5, 1.0).x <= SOCIAL.gesture_pose("gift", true, 0.5, 1.0).x or not SOCIAL.gesture_pose("gift", true, 0.0, 1.0).is_zero_approx():
		_fail("Social gesture timing or distinctness")
		return
	left.set("conversation_left", 0.0)
	director.set("global_cooldown_left", 0.0)
	if bool(director.call("try_begin", left, right, "hearth_story")):
		_fail("Pair cooldown failed")
		return
	var event_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if not ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "old_friends", 1).is_empty() or ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "old_friends", 2).is_empty() or ENCOUNTERS.select(event_rng, "Edrin", "Yselle", "same_old_quarrel", -2).is_empty():
		_fail("Relationship scene thresholds")
		return
	director.get("cooldowns").clear()
	if not bool(director.call("try_begin", left, right, "tea_for_friend")):
		_fail("Relationship fixture could not start gift")
		return
	director.call("finish_encounter", true)
	if director.get("bonds").get("Edrin:Mirelle") != 2:
		_fail("Completed kindness did not progress relationship")
		return
	director.get("cooldowns").clear()
	director.set("global_cooldown_left", 0.0)
	if not bool(director.call("try_begin", left, right, "first_lantern")) or director.get_node_or_null("FirstLanternLight") == null:
		_fail("Hearth celebration did not start with its light")
		return
	director.call("finish_encounter")
	director.get("cooldowns").clear()
	director.set("global_cooldown_left", 0.0)
	if bool(director.call("try_begin", left, right, "first_lantern")) or director.get_node("FirstLanternLight").enabled:
		_fail("Celebration repeated or left lighting active")
		return
	# Explicit scripted scenes still work despite recent history; automatic
	# selection must avoid both recent IDs, locked bonds and celebrations.
	if director.get("recent_events").get("Edrin:Mirelle", []) != ["first_lantern", "tea_for_friend"]:
		_fail("Pair history must contain only the last two starts")
		return
	event_rng.seed = 47219
	var history: Array = ["passing_hello", "quiet_nod"]
	var all_ids: Array = []
	for event in ENCOUNTERS.EVENTS:
		all_ids.append(str(event["id"]))
	for i in range(128):
		var chosen: Dictionary = ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "", 0, history)
		if chosen.is_empty() or history.has(str(chosen["id"])) or float(chosen["weight"]) <= 0.0 or int(chosen.get("minimum_bond", -3)) > 0 or int(chosen.get("maximum_bond", 3)) < 0:
			_fail("Random chatter selected a recent, locked, or special event")
			return
	var exhausted: Dictionary = ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "", 0, all_ids)
	if exhausted.is_empty() or float(exhausted["weight"]) <= 0.0 or int(exhausted.get("minimum_bond", -3)) > 0 or int(exhausted.get("maximum_bond", 3)) < 0:
		_fail("Exhausted history must still yield eligible chatter")
		return
	if ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "tea_for_friend", 0, ["tea_for_friend"]).is_empty() or not ENCOUNTERS.select(event_rng, "Yselle", "Edrin", "returned_file", 0).is_empty() or ENCOUNTERS.select(event_rng, "Yselle", "Edrin", "returned_file", -1).is_empty():
		_fail("Explicit request or reconciliation threshold")
		return
	if ENCOUNTERS.next_bond(-3, "reconciliation") != -2 or ENCOUNTERS.next_bond(-1, "reconciliation") != 0 or ENCOUNTERS.next_bond(0, "reconciliation") != 0 or ENCOUNTERS.next_bond(2, "reconciliation") != 2 or ENCOUNTERS.next_bond(3, "gift") != 3 or ENCOUNTERS.next_bond(-3, "argument") != -3:
		_fail("Bounded relationship reconciliation")
		return
	var argument: Dictionary = ENCOUNTERS.select(event_rng, "Edrin", "Yselle", "forge_dispute")
	if argument.is_empty() or str(argument["kind"]) != "argument" or not ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "forge_dispute").is_empty():
		_fail("Character-specific event selection")
		return
	var event_ids: Dictionary = {}
	for event in ENCOUNTERS.EVENTS:
		if event_ids.has(str(event["id"])):
			_fail("Duplicate ambient event ID")
			return
		event_ids[str(event["id"])] = true
		var lines: Array = event["lines"]
		if lines.size() < 2:
			_fail("Event needs alternating lines")
			return
		for beat in lines:
			if int(beat[0]) not in [0, 1] or str(beat[1]).is_empty() or float(beat[2]) <= 0.0:
				_fail("Invalid ambient event beat")
				return
	var gift: Dictionary = ENCOUNTERS.select(event_rng, "Mirelle", "Edrin", "tea_for_friend")
	if gift.is_empty() or str(gift.get("prop", "")) != "tea" or not ENCOUNTERS.select(event_rng, "Yselle", "Vesper", "tea_for_friend").is_empty():
		_fail("Gift selection or pair filtering")
		return
	# Work motion is purely visual and must clear when interaction takes over.
	for kind in ["forge", "ledger", "fletcher", "relic"]:
		var pose: Vector2 = WORK.activity_pose(kind, 0.17)
		if absf(pose.x) > 0.06 or absf(pose.y) > 2.3 or pose.is_zero_approx():
			_fail("Missing or excessive workstation gesture")
			return
	var worker: Node2D = residents.get_node("Mirelle")
	worker.set_physics_process(false)
	worker.position = worker.get("home")
	worker.set("last_stop", 0)
	worker.set("dwell_left", 5.0)
	worker.set("moving", false)
	worker.set("visitor_near", false)
	worker.set("conversation_left", 0.0)
	var worker_at: Vector2 = worker.position
	worker.call("set_work_pose", 0, Vector2(0.02, 1.0))
	worker.call("_animate", 0.1)
	if worker.get("work_pose") != Vector2(0.02, 1.0) or worker.position != worker_at:
		_fail("Work pose must not move collision origin")
		return
	worker.call("interact")
	worker.call("_animate", 0.1)
	if worker.get("work_pose") != Vector2.ZERO:
		_fail("Interaction failed to clear work gesture")
		return
	var fountain: Node2D = town.get_node("Gameplay/Effects/FountainPhenomenonV325")
	fountain.set_process(false)
	if not bool(fountain.call("begin_event")) or bool(fountain.call("begin_event")) or fountain.is_in_group("interactable"):
		_fail("Ambient fountain event must be non-reentrant and non-interactive")
		return
	fountain.call("_process", 14.0)
	if float(fountain.get("active_left")) != 0.0 or float(fountain.get("wait_left")) < 100.0:
		_fail("Fountain event cleanup")
		return
	for mode in ["violet_lights", "silver_ripples", "ember_moths"]:
		if not bool(fountain.call("begin_event", mode)) or fountain.get("mode") != mode or bool(fountain.call("begin_event", mode)):
			_fail("Phenomenon mode or non-reentrancy")
			return
		fountain.call("_process", 14.0)
		if fountain.get("mode") != "" or float(fountain.get("active_left")) != 0.0:
			_fail("Phenomenon cleanup")
			return
	if bool(fountain.call("begin_event", "invalid")):
		_fail("Unknown phenomenon accepted")
		return
	var last_mode: String = str(fountain.get("previous_mode"))
	if not bool(fountain.call("begin_event")) or fountain.get("mode") == last_mode:
		_fail("Automatic phenomenon repeated")
		return
	fountain.call("_process", 14.0)
	var ash: Node2D = cats.get_node("Ash")
	ash.set_physics_process(false)
	var cat_guest: Node2D = Node2D.new()
	root.add_child(cat_guest)
	cat_guest.global_position = ash.global_position + Vector2(0, 65)
	ash.set("visitor", cat_guest)
	await physics_frame
	if not bool(ash.call("begin_attention_v325", cat_guest)):
		_fail("Cat attention did not start")
		return
	var cat_origin: Vector2 = ash.position
	for i in range(10):
		ash.call("_physics_process", 0.1)
	if ash.position.distance_to(cat_origin) < 1.0 or ash.position.distance_to(cat_origin) > 25.1:
		_fail("Cat attention must be a bounded real detour")
		return
	cat_guest.free()
	for i in range(30):
		ash.call("_physics_process", 0.1)
		if float(ash.get("attention_left")) <= 0.0 and not bool(ash.get("attention_returning")):
			break
	if ash.position.distance_to(cat_origin) > 0.6 or bool(ash.get("attention_returning")):
		_fail("Cat did not return to its original path")
		return
	if painted_count + compact_count != 4:
		_fail("All four residents need raster art")
		return
	if OS.get_environment("GHOSTGIRL_REQUIRE_PAINTED_NPCS") == "1" and painted_count != 4:
		_fail("Painted release requires all four real NPC atlases")
		return
	town.free()
	if not get_nodes_in_group("town_resident_v317").is_empty() or not get_nodes_in_group("town_cat_v322").is_empty():
		_fail("Resident group leaked after leaving town")
		return
	print("v3.25 PASS: route, interaction, frame contract; full painted atlases: %d/4; compact raster poses: %d/4" % [painted_count, compact_count])
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
