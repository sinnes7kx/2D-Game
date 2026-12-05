extends SceneTree
const PRESSURE=preload("res://scripts/combat/enemy_pressure.gd")
const MOTION=preload("res://scripts/combat/grounded_motion.gd")
const CREATURE=preload("res://scripts/moor_creature_v129.gd")
const DARK=preload("res://scripts/world/catacomb_darkness_v365.gd")
const AWARENESS=preload("res://scripts/combat/human_awareness_v351.gd")
const HUNTER=preload("res://scripts/gothic_hunter.gd")
const WRAITH=preload("res://scripts/rose_wraith.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	_verify_directional_openings()
	_verify_enemy_pressure()
	assert(is_equal_approx(DARK.exposure_from_distance(0.0,180.0),1.0))
	assert(is_zero_approx(DARK.exposure_from_distance(180.0,180.0)))
	assert(DARK.exposure_from_distance(60.0,180.0)>DARK.exposure_from_distance(150.0,180.0))
	assert(is_equal_approx(DARK.detection_reach(300.0,1.0),300.0))
	assert(is_equal_approx(DARK.detection_reach(300.0,0.0),114.0))
	assert(is_equal_approx(DARK.detection_reach(100.0,0.0),80.0))
	assert(is_equal_approx(DARK.detection_reach(50.0,0.0),50.0))
	assert(is_equal_approx(DARK.sight_strength(0.0,25.0),1.0))
	assert(DARK.sight_strength(0.0,150.0)<DARK.sight_strength(1.0,150.0))
	var packed: PackedScene=load("res://scenes/rooms/catacomb_ashen_entry.tscn")
	assert(packed!=null)
	var room: Node=packed.instantiate()
	var gate: Node=room.get_node("Gameplay/CatacombDevicesV353/GalleryGateV365")
	gate.call("enable_catacomb_shadow_v366")
	var shadow: LightOccluder2D=gate.get_node("BarrierShadowV366") as LightOccluder2D
	assert(shadow!=null and shadow.visible and shadow.occluder.polygon.size()==4)
	gate.call("enable_catacomb_shadow_v366")
	assert(gate.get_node("BarrierShadowV366")==shadow)
	gate.call("_open_immediate")
	assert(not shadow.visible)
	room.free()
	_verify_gallery_map()
	print("Catacomb light exposure and barrier occlusion checks complete")
	quit()

func _verify_gallery_map() -> void:
	var map := preload("res://scripts/ui/room_minimap.gd").new()
	root.add_child(map)
	map.size = Vector2(430.0, 270.0)
	var actor := Node2D.new()
	root.add_child(actor)
	var entry: Node2D = load("res://scenes/rooms/catacomb_ashen_entry.tscn").instantiate()
	root.add_child(entry)
	map.bind_room(entry, actor)
	assert(map.stairs.size() == 1 and map.stairs[0].stair_direction == 2)
	var gate := entry.get_node("Gameplay/CatacombDevicesV353/GalleryGateV365")
	var pilgrim_gate := entry.get_node("Gameplay/CatacombDevicesV353/PilgrimStairGate")
	var gallery_index: int = map.stair_gates.find(gate)
	var pilgrim_index: int = map.stair_gates.find(pilgrim_gate)
	assert(gallery_index >= 0 and pilgrim_index >= 0 and gallery_index != pilgrim_index)
	assert(map.stair_states[gallery_index] == 0 and map.stair_states[pilgrim_index] == 0)
	assert(not map.wall_faces.is_empty())
	gate._open_immediate()
	map._refresh_stair_states()
	assert(map.stair_states[gallery_index] == 1 and map.stair_states[pilgrim_index] == 0)
	assert(entry.get_node("GalleryStairTreads").texture != null)
	assert(entry.get_node("Gameplay/Effects/GalleryLandingLantern").is_in_group("arrow_fire_source_v272"))
	var cistern: Node2D = load("res://scenes/rooms/catacomb_ashen_cistern.tscn").instantiate()
	root.add_child(cistern)
	map.bind_room(cistern, actor)
	assert(map.stairs.size() == 1 and map.stairs[0].stair_direction == 1)
	assert(map.stair_gates.is_empty() and not map.wall_faces.is_empty())
	map.free()
	actor.free()
	entry.free()
	cistern.free()


func _verify_directional_openings() -> void:
	assert(AWARENESS.sight_sector(20.0, 300.0, -1.0) == 0)
	assert(AWARENESS.sight_sector(20.0, 300.0, 0.0) == 0)
	assert(AWARENESS.sight_sector(80.0, 300.0, 0.5) == 1)
	assert(AWARENESS.sight_sector(200.0, 300.0, 0.5) == 0)
	assert(AWARENESS.sight_sector(200.0, 300.0, 0.95) == 2)
	assert(AWARENESS.sight_sector(301.0, 300.0, 1.0) == 0)
	assert(is_zero_approx(AWARENESS.sight_gain(1.0, 300.0, -1.0, false)))
	assert(AWARENESS.sight_gain(80.0, 300.0, 1.0, false) > AWARENESS.sight_gain(80.0, 300.0, 0.5, false))
	assert(AWARENESS.sight_gain(80.0, 300.0, 1.0, true) < AWARENESS.sight_gain(80.0, 300.0, 1.0, false))
	var actor: Node2D = Node2D.new()
	root.add_child(actor)
	actor.add_to_group("ghost_girl_player")
	var hunter = HUNTER.new()
	assert(hunter.sneak_attack_eligible())
	assert(is_equal_approx(AWARENESS.opening_damage(hunter, 8.0, actor), hunter.hp))
	hunter.awareness_v351 = 1.0
	assert(is_equal_approx(AWARENESS.opening_damage(hunter, 8.0, actor), 8.0))
	hunter.awareness_v351 = 0.0
	hunter.is_elite = true
	assert(not hunter.sneak_attack_eligible())
	hunter.is_elite = false
	hunter.warden_role_v352 = 1
	assert(not hunter.sneak_attack_eligible())
	hunter.warden_role_v352 = 0
	hunter.maximum_health = AWARENESS.STRONG_HEALTH
	assert(not hunter.sneak_attack_eligible())
	hunter.maximum_health = 56.0
	hunter.state = HUNTER.WARN
	assert(not hunter.sneak_attack_eligible())
	hunter.state = HUNTER.REST
	assert(is_equal_approx(AWARENESS.opening_damage(hunter, 8.0, null), 8.0))
	hunter.free()
	var wraith = WRAITH.new()
	assert(wraith.sneak_attack_eligible())
	assert(is_equal_approx(AWARENESS.opening_damage(wraith, 8.0, actor), wraith.health))
	wraith.awareness_v351 = 1.0
	assert(not wraith.sneak_attack_eligible())
	wraith.awareness_v351 = 0.0
	wraith.windup_left = 0.2
	assert(not wraith.sneak_attack_eligible())
	wraith.free()
	actor.free()


func _verify_enemy_pressure() -> void:
	assert(PRESSURE.pursuit(80.0, "graveguard", 420.0) > 420.0)
	assert(PRESSURE.memory_left(0.1, true, 0.5) == 10.0)
	assert(is_equal_approx(PRESSURE.memory_left(10.0, false, 9.9), 0.1))
	assert(PRESSURE.memory_left(10.0, false, 10.0) == 0.0)
	assert(PRESSURE.pursuit(95.0) == 285.0)
	assert(PRESSURE.pursuit(90.0, "rose_wraith") == 320.0)
	assert(PRESSURE.pursuit(102.0, "boss") > MOTION.SPRINT_SPEED)
	for role in ["mourner", "warder", "graveguard", "blade_hunter", "occultist", "hush_moth", "gloom_lantern"]:
		assert(PRESSURE.pursuit(80.0, role) > MOTION.SPRINT_SPEED)
	assert(PRESSURE.pursuit(999.0) == PRESSURE.MAX_PURSUIT)
	assert(PRESSURE.windup(0.70) < 0.70)
	assert(PRESSURE.windup(0.10) >= 0.34)
	assert(PRESSURE.windup(0.10, true) >= 0.52)
	assert(PRESSURE.recovery(1.0, true) > PRESSURE.recovery(1.0))
	assert(PRESSURE.damage(10.0) == 15.0)
	assert(PRESSURE.lunge(95.0, false) > 95.0 * 3.4)
	var hunter = HUNTER.new()
	assert(hunter.alerted_speed() > MOTION.SPRINT_SPEED)
	assert(hunter.move_speed == 95.0)
	hunter.free()
	var creature = CREATURE.new()
	assert(creature.sneak_attack_eligible())
	creature.awareness_v351 = 1.0
	assert(not creature.sneak_attack_eligible())
	creature.free()
