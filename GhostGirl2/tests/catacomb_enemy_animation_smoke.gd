extends SceneTree

const VARIANTS := preload("res://scripts/combat/catacomb_enemy_art.gd")
const WARDENS := preload("res://scripts/combat/warden_art_v352.gd")

class CombatRoom extends Node2D:
	var bodies: Array[CharacterBody2D] = []

	func track_room_effect(effect: Node2D) -> void:
		if effect is CharacterBody2D:
			bodies.append(effect)

class CombatTarget extends CharacterBody2D:
	var sneaking_v351: bool = false
	var jump_time_left: float = 0.0
	var hits: int = 0
	var parrying: bool = false

	func try_parry_contact(enemy: Node2D) -> bool:
		if parrying:
			enemy.call("on_parried", true)
		return parrying

	func receive_damage(_amount: float, _origin: Vector2) -> void:
		hits += 1

class PauseHUD extends Node:
	var modal: bool = false

	func is_gameplay_paused() -> bool:
		return modal


func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var hunter = preload("res://scripts/gothic_hunter.gd")
	var safe = preload("res://scripts/animation/animation_fallback.gd")
	var frames := SpriteFrames.new()
	var texture := GradientTexture2D.new()
	texture.gradient=Gradient.new()
	frames.add_animation("idle")
	frames.add_frame("idle",texture)
	frames.add_animation("windup")
	assert(hunter.illustrated_clip(frames,"windup")=="idle")
	frames.add_animation("attack")
	var broken := AtlasTexture.new()
	broken.atlas=texture
	broken.region=Rect2(10000,0,16,16)
	frames.add_frame("attack",broken)
	assert(not safe.valid(frames,"attack"))
	assert(hunter.illustrated_clip(frames,"attack")=="idle")
	assert(hunter.illustrated_clip(frames,"death").is_empty())
	frames.clear("idle")
	assert(hunter.illustrated_clip(frames,"death").is_empty())
	var key: String = VARIANTS.ROOT+"pilgrim/attack.png"
	# Wrong-size resources are rejected on load; simulated cache miss remains
	# a missing action and must not affect the actual idle art.
	var original: Texture2D = VARIANTS.sheet("pilgrim","attack")
	VARIANTS.cached[key]=null
	assert(VARIANTS.sheet("pilgrim","attack")==null)
	assert(VARIANTS.sheet("pilgrim","idle")!=null)
	VARIANTS.cached[key]=original
	for look in VARIANTS.WALK_CADENCE:
		var directory: String = VARIANTS.ROOT + look + "/"
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(directory + "manifest.json"))
		for action in VARIANTS.ACTIONS:
			var texture: Texture2D = VARIANTS.sheet(look, action)
			assert(texture != null and texture.get_size() == Vector2(2048, 1024))
			var path: String = directory + action + ".png"
			assert(FileAccess.get_sha256(path) == manifest["sha256"][action])
			_verify_distinct_frames(path)
			_verify_midpoints(texture, action in ["idle", "walk"])
	for directory in [WARDENS.PIKE_ROOT, WARDENS.BUNDLED_SHIELD_ROOT, WARDENS.BUNDLED_GREATBLADE_ROOT]:
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(directory + "manifest.json"))
		for atlas_name in ["warden_slash_8.png", "warden_death_8.png"]:
			var path: String = directory + atlas_name
			assert(FileAccess.get_sha256(path) == manifest["atlases"][atlas_name]["sha256"])
			_verify_distinct_frames(path)
		for action in ["idle", "walk", "slash", "guard", "evade", "hit", "death"]:
			_verify_midpoints(load(directory + WARDENS.ACTION_FILES[action]), action in ["idle", "walk"])
	assert(is_equal_approx(WARDENS.phase_position(0.125, 0, 3), 0.5))
	assert(is_equal_approx(WARDENS.phase_position(0.99, 0, 3), 3.0))
	assert(is_equal_approx(WARDENS.defense_position(0.05, 1.0), 0.5))
	assert(is_equal_approx(WARDENS.defense_position(0.29, 1.0), 2.0))
	assert(is_equal_approx(WARDENS.defense_position(0.30, 1.0), 3.0))
	assert(is_equal_approx(WARDENS.defense_position(0.77, 1.0), 5.0))
	assert(is_equal_approx(WARDENS.defense_position(0.78, 1.0), 6.0))
	assert(VARIANTS.phase_frame(0.9, 0.9) == 0)
	assert(VARIANTS.phase_frame(0.0, 0.9) == 7)
	assert(VARIANTS.walk_frame("jailer", 0.5) < VARIANTS.walk_frame("bellbound", 0.5))
	_verify_legacy_frames()
	_verify_world_hunter_art()
	_verify_bell_keeper_looks()
	_verify_keyed_world_actions()
	_verify_dense_sprite_and_recorded_audio()
	_verify_ashen_creatures()
	_verify_reliquary_pulse()
	await _verify_attack_playback()
	await _verify_confessor()
	await _verify_death_handoff()
	print("Six catacomb variants passed directional keyframes, in-between poses and combat death handoff checks")
	quit()

func _verify_distinct_frames(path: String) -> void:
	var image: Image = Image.load_from_file(path)
	assert(image != null and image.get_size() == Vector2i(2048, 1024))
	for row in range(4):
		var seen: Dictionary = {}
		for frame_index in range(8):
			var cell: Image = image.get_region(Rect2i(frame_index * 256, row * 256, 256, 256))
			assert(cell.get_used_rect().has_area())
			var fingerprint: int = hash(cell.get_data())
			assert(not seen.has(fingerprint))
			seen[fingerprint] = true

func _verify_midpoints(source: Texture2D, loop: bool) -> void:
	var midpoint := WARDENS.midpoint_texture(source)
	assert(midpoint != null and midpoint.get_size() == source.get_size())
	assert(WARDENS.texture_at_position(source, 0.25) == source)
	assert(WARDENS.texture_at_position(source, 0.75) == midpoint)
	var generated: Image = Image.load_from_file(midpoint.resource_path)
	var original: Image = Image.load_from_file(source.resource_path)
	for row in range(4):
		var midpoint_count: int = 8 if loop else 7
		for index in range(midpoint_count):
			var region := Rect2i(index * 256, row * 256, 256, 256)
			var frame := generated.get_region(region)
			assert(frame.get_used_rect().has_area())
			assert(frame.get_data() != original.get_region(region).get_data())


func _verify_legacy_frames() -> void:
	var durations := {"attack": 3.0, "death": 4.0, "hit": 2.0, "idle": 4.0, "recover": 1.0, "walk": 4.0, "windup": 2.0}
	for look in ["blade_hunter", "occultist"]:
		var frames: SpriteFrames = load("res://assets/enemies/%s/animations.tres" % look)
		assert(frames != null)
		for action in durations:
			var total := 0.0
			for i in range(frames.get_frame_count(action)):
				assert(frames.get_frame_texture(action, i) != null)
				total += frames.get_frame_duration(action, i)
			assert(is_equal_approx(total, durations[action]))
			if action != "recover":
				assert(frames.get_frame_count(action) > int(total))
	for name in ["hush_moth", "gloom_lantern"]:
		var atlas: Texture2D = load("res://assets/enemies/%s_v130_8frames.png" % name)
		assert(atlas != null and atlas.get_size() == Vector2(2048, 256))


func _verify_world_hunter_art() -> void:
	var scene: PackedScene = load("res://scenes/gothic_hunter.tscn")
	for look in ["mourner", "warder", "bell_keeper"]:
		var actor = scene.instantiate()
		actor.archetype = look
		assert(actor.WORLD_HUNTER_ART[look].get_size() == Vector2(2048, 1024))
		actor.state = actor.WARN
		actor.active_warning_duration = 0.8
		actor.remaining = 0.8
		assert(actor._world_hunter_frame() == Vector2i(0, 2))
		actor.remaining = 0.06
		assert(actor._world_hunter_frame() == Vector2i(7, 2))
		actor.state = actor.RECOVER
		actor.attack_visual_hold = VARIANTS.ATTACK_HOLD
		assert(actor._world_hunter_frame() == Vector2i(0, 3))
		actor.attack_visual_hold = 0.0
		actor.remaining = 0.02
		assert(actor._world_hunter_frame() == Vector2i(7, 3))
		actor.state = actor.PURSUE
		actor.velocity = Vector2.RIGHT * 100.0
		assert(actor._world_hunter_frame().y == 1)
		actor.free()


func _verify_bell_keeper_looks() -> void:
	var scene: PackedScene = load("res://scenes/rooms/kingdom_bell_ossuary.tscn")
	var room := scene.instantiate()
	var verdigris = room.get_node("Gameplay/Enemies/Encounter0")
	var cinder = room.get_node("Gameplay/Enemies/CinderCarillon")
	assert(verdigris.archetype == "bell_keeper" and cinder.archetype == "bell_keeper")
	assert(verdigris.bell_keeper_look == "verdigris" and cinder.bell_keeper_look == "cinder")
	assert(verdigris._world_hunter_atlas() != cinder._world_hunter_atlas())
	for actor in [verdigris, cinder]:
		var texture: Texture2D = actor._world_hunter_atlas()
		assert(texture.get_size() == Vector2(2048, 1024))
		actor.state = actor.LUNGE
		actor.remaining = actor.BELL_LUNGE_DURATION
		assert(actor._world_hunter_frame() == Vector2i(0, 3))
	room.free()


func _verify_dense_sprite_and_recorded_audio() -> void:
	var walk := preload("res://scripts/walk_inbetweens_v223.gd")
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load("res://resources/ghost_girl_frames.tres").duplicate()
	var original: Texture2D = sprite.sprite_frames.get_frame_texture("walk_front", 0)
	walk.install(sprite)
	for facing in ["front", "right", "back", "left"]:
		var clip: String = "walk_" + facing
		assert(sprite.sprite_frames.get_frame_count(clip) == 32)
		assert(is_equal_approx(sprite.sprite_frames.get_animation_speed(clip), 32.0))
		assert(walk.source_pose_index(sprite.sprite_frames, clip, 31) == 0)
	assert(sprite.sprite_frames.get_frame_texture("walk_front", 0) == original)
	sprite.free()
	var juice := preload("res://scripts/combat_juice_v194.gd")
	var fixture := Node2D.new()
	root.add_child(fixture)
	for cue in ["armor_light_hit", "armor_heavy_hit", "bell_chain", "stone_heel"]:
		juice.play(fixture, Vector2.ZERO, cue)
	assert(fixture.get_child_count() == 4)
	var alternating := fixture.get_child(0).stream as AudioStreamRandomizer
	assert(alternating != null and alternating.streams_count == 2)
	for index in range(1, 4):
		var voice := fixture.get_child(index) as AudioStreamPlayer2D
		assert(voice.stream is AudioStreamWAV and voice.stream.get_length() > 0.06)
	fixture.free()

func _verify_ashen_creatures() -> void:
	var fixture := Node2D.new()
	root.add_child(fixture)
	current_scene = fixture
	var target := CombatTarget.new()
	fixture.add_child(target)
	target.add_to_group("ghost_girl_player")
	for entry in [["ossuary", "Encounter4", "shroud_weaver"], ["cistern", "Encounter3", "wax_bailiff"]]:
		var scene: PackedScene = load("res://scenes/rooms/catacomb_ashen_%s.tscn" % entry[0])
		var room := scene.instantiate()
		var actor = room.get_node("Gameplay/Enemies/" + str(entry[1]))
		assert(actor.archetype == entry[2])
		var texture: Texture2D = actor._world_hunter_atlas()
		assert(texture.get_size() == Vector2(4096, 1024))
		actor.state = actor.WARN
		actor.active_warning_duration = 0.98
		actor.remaining = 0.01
		assert(actor._world_hunter_frame(16) == Vector2i(15, 2))
		actor.state = actor.RECOVER
		actor.attack_visual_hold = VARIANTS.ATTACK_HOLD
		assert(actor._world_hunter_frame(16) == Vector2i(0, 3))
		actor.get_parent().remove_child(actor)
		room.free()
		actor.position = Vector2.ZERO
		fixture.add_child(actor)
		actor.set_physics_process(false)
		actor.set_process(false)
		target.hits = 0
		target.position = Vector2(90.0, 27.0)
		actor._start_warning(Vector2.RIGHT, 0.07)
		actor._physics_process(0.08)
		assert(target.hits == (1 if entry[2] == "wax_bailiff" else 0))
		target.position = Vector2(90.0, 0.0)
		actor._start_warning(Vector2.RIGHT, 0.07)
		actor._physics_process(0.08)
		assert(target.hits == (2 if entry[2] == "wax_bailiff" else 1))
		actor.free()
	fixture.free()


func _verify_reliquary_pulse() -> void:
	var scene: PackedScene = load("res://scenes/rooms/catacomb_ashen_watch.tscn")
	var watch := scene.instantiate()
	var enemy = watch.get_node("Gameplay/Enemies/KneelingReliquary")
	assert(watch.get_node("Gameplay/DungeonNavigationV354").floor_centers.has(enemy.position))
	assert(enemy.archetype == "kneeling_reliquary")
	assert(enemy._world_hunter_atlas().get_size() == Vector2(4096, 1024))
	enemy.get_parent().remove_child(enemy)
	watch.free()
	var fixture := Node2D.new()
	root.add_child(fixture)
	current_scene = fixture
	var target := CombatTarget.new()
	target.add_to_group("ghost_girl_player")
	fixture.add_child(target)
	enemy.position = Vector2.ZERO
	fixture.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.set_process(false)
	target.position = Vector2(100.0, 0.0)
	target.jump_time_left = 0.25
	enemy._start_warning(Vector2.RIGHT, 0.07)
	enemy._physics_process(0.08)
	assert(enemy.state == enemy.RECOVER and target.hits == 0)
	target.jump_time_left = 0.0
	target.position = Vector2(152.0, 0.0)
	enemy._start_warning(Vector2.RIGHT, 0.07)
	enemy._physics_process(0.08)
	assert(target.hits == 0)
	target.position = Vector2(-100.0, 0.0)
	target.parrying = true
	enemy._start_warning(Vector2.RIGHT, 0.07)
	enemy._physics_process(0.08)
	assert(enemy.state == enemy.RECOVER and target.hits == 1)
	enemy._physics_process(0.12)
	assert(target.hits == 1)
	fixture.free()


func _verify_keyed_world_actions() -> void:
	var scene: PackedScene = load("res://scenes/gothic_hunter.tscn")
	var hunter = scene.instantiate()
	for look in ["confessor", "verdigris", "cinder"]:
		var texture: Texture2D = hunter.WORLD_HUNTER_ACTIONS[look]
		var image := Image.load_from_file(texture.resource_path)
		var rows := 4 if look == "confessor" else 3
		assert(image.get_size() == Vector2i(2048, rows * 256))
		for row in range(rows):
			var seen: Dictionary = {}
			for frame in range(8):
				var tile := image.get_region(Rect2i(frame * 256, row * 256, 256, 256))
				assert(tile.get_used_rect().has_area())
				seen[hash(tile.get_data())] = true
			assert(seen.size() == 8)
	hunter.archetype = "bell_keeper"
	hunter.state = hunter.LUNGE
	hunter.remaining = hunter.BELL_LUNGE_DURATION
	assert(hunter._world_hunter_action_frame() == Vector2i(0, 1))
	hunter.attack_visual_hold = VARIANTS.ATTACK_HOLD
	assert(hunter._world_hunter_action_frame() == Vector2i(3, 1))
	hunter.free()


func _verify_attack_playback() -> void:
	var room := Node2D.new()
	root.add_child(room)
	current_scene = room
	var hud := PauseHUD.new()
	hud.name = "HUD"
	room.add_child(hud)
	var target := CombatTarget.new()
	target.position = Vector2(70, 0)
	room.add_child(target)
	target.add_to_group("ghost_girl_player")
	var rig: PackedScene = load("res://scenes/gothic_hunter.tscn")
	var hunter = rig.instantiate()
	hunter.archetype = "blade_hunter"
	room.add_child(hunter)
	hunter.set_physics_process(false)
	hunter.set_process(false)
	var sprite: AnimatedSprite2D = hunter.illustrated_body
	hunter.velocity = Vector2.LEFT * 100.0
	hunter._update_enemy_animation()
	assert(sprite.animation == &"walk" and not sprite.flip_h)
	hud.modal = true
	hunter._process(0.1)
	assert(not sprite.is_playing())
	hud.modal = false
	hunter._process(0.1)
	assert(sprite.is_playing())
	hunter._start_warning(Vector2.RIGHT, 0.6)
	hunter._physics_process(0.50)
	hunter._update_enemy_animation()
	assert(sprite.animation == &"windup" and sprite.frame > 0 and target.hits == 0)
	hunter._physics_process(0.11)
	hunter._update_enemy_animation()
	assert(sprite.animation == &"attack" and sprite.frame == 0 and target.hits == 0)
	assert(is_equal_approx(hunter.strike_ribbon_left, hunter.STRIKE_RIBBON_DURATION))
	target.position.x = 45.0
	hunter._physics_process(0.14)
	hunter._update_enemy_animation()
	assert(sprite.frame >= 2 and target.hits == 1)
	hunter._physics_process(0.10)
	hunter._update_enemy_animation()
	assert(sprite.animation == &"recover" and target.hits == 1)
	hunter.free()

	var bell = rig.instantiate()
	bell.archetype = "bell_keeper"
	bell.catacomb_look = "bellbound"
	room.add_child(bell)
	bell.set_physics_process(false)
	bell.set_process(false)
	bell._start_warning(Vector2.RIGHT, 0.14)
	bell._physics_process(0.15)
	target.position = Vector2(180, 0)
	bell._physics_process(0.10)
	var before: float = bell._catacomb_attack_progress()
	target.global_position = bell.global_position + Vector2(40, 0)
	bell._physics_process(0.03)
	assert(target.hits == 2 and bell.attack_visual_hold > 0.0)
	assert(bell._catacomb_attack_progress() > before)
	bell._physics_process(0.20)
	assert(target.hits == 2 and bell.state == bell.RECOVER)
	room.queue_free()
	await process_frame


func _verify_confessor() -> void:
	var scene: PackedScene = load("res://scenes/rooms/silent_sacristy.tscn")
	var sacristy := scene.instantiate()
	var confessor = sacristy.get_node("Gameplay/Enemies/TheConfessor")
	assert(confessor.archetype == "confessor")
	assert(confessor._world_hunter_atlas().get_size() == Vector2(2048, 1024))
	assert(confessor.confessor_contact(Vector2(165.0, 22.0), Vector2.RIGHT))
	assert(not confessor.confessor_contact(Vector2(166.0, 0.0), Vector2.RIGHT))
	assert(not confessor.confessor_contact(Vector2(60.0, 23.0), Vector2.RIGHT))
	assert(not confessor.confessor_contact(Vector2(-1.0, 0.0), Vector2.RIGHT))
	confessor.get_parent().remove_child(confessor)
	sacristy.free()
	var room := CombatRoom.new()
	root.add_child(room)
	current_scene = room
	var target := CombatTarget.new()
	room.add_child(target)
	target.add_to_group("ghost_girl_player")
	confessor.position = Vector2.ZERO
	room.add_child(confessor)
	confessor.set_physics_process(false)
	confessor.set_process(false)
	target.position = Vector2(120.0, 0.0)
	confessor._start_warning(Vector2.RIGHT, 0.98)
	confessor._physics_process(0.90)
	assert(confessor.state == confessor.WARN and target.hits == 0)
	target.position.y = 31.0
	confessor._physics_process(0.09)
	assert(confessor.state == confessor.RECOVER and confessor.last_target == Vector2.RIGHT)
	assert(target.hits == 0 and confessor.opening_left > 0.0)
	target.position.y = 0.0
	confessor._start_warning(Vector2.RIGHT, 0.07)
	confessor._physics_process(0.08)
	assert(target.hits == 1 and confessor.state == confessor.RECOVER)
	confessor._physics_process(0.12)
	assert(target.hits == 1 and confessor.state == confessor.RECOVER)
	target.parrying = true
	confessor._start_warning(Vector2.RIGHT, 0.07)
	confessor._physics_process(0.08)
	assert(target.hits == 1 and confessor.state == confessor.STAGGER)
	target.parrying = false

	var wall := StaticBody2D.new()
	wall.position = Vector2(58.0, -20.0)
	wall.collision_layer = 2
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10.0, 115.0)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	wall.add_child(collision)
	room.add_child(wall)
	await physics_frame
	await physics_frame
	confessor._start_warning(Vector2.RIGHT, 0.07)
	confessor._physics_process(0.08)
	assert(target.hits == 1 and confessor.state == confessor.RECOVER)
	confessor.hit(confessor.hp * 2.0)
	assert(room.bodies.size() == 1)
	var body = room.bodies[0]
	assert(body.side_view_death and body.death_atlas_v355.get_size() == Vector2(2048, 256))
	assert(body.collision_layer == 0 and not body.is_in_group("human_corpse_v351"))
	await create_timer(1.0, false, true).timeout
	assert(body.is_in_group("human_corpse_v351") and body.collision_layer == 16)
	room.queue_free()
	await process_frame


func _verify_death_handoff() -> void:
	var room := CombatRoom.new()
	root.add_child(room)
	current_scene = room
	var encounters := [
		["entry", "Encounter2"], ["watch", "Encounter0"], ["cistern", "Encounter2"],
		["entry", "Encounter0"], ["entry", "Encounter3"], ["ossuary", "Encounter1"],
	]
	for index in range(encounters.size()):
		var encounter: Array = encounters[index]
		var scene: PackedScene = load("res://scenes/rooms/catacomb_ashen_%s.tscn" % encounter[0])
		var source_room := scene.instantiate()
		var enemy = source_room.get_node("Gameplay/Enemies/" + str(encounter[1]))
		enemy.get_parent().remove_child(enemy)
		source_room.free()
		enemy.position = Vector2(220 + index * 300, 240)
		room.add_child(enemy)
		enemy.last_target = Vector2.LEFT
		enemy.hit(enemy.hp * 2.0)
		assert(enemy.is_queued_for_deletion() and not enemy.visible)
		assert(room.bodies.size() == index + 1)
		var body = room.bodies.back()
		var expected: Texture2D
		if index < 3:
			expected = WARDENS.action_texture("death", [1, 3, 4][index])
		else:
			expected = VARIANTS.sheet(["pilgrim", "jailer", "bellbound"][index - 3], "death")
		assert(expected != null and body.death_atlas_v355 == expected)
		assert(body.death_facing_v355 == Vector2.LEFT)
		assert(body.collision_layer == 0 and not body.is_in_group("human_corpse_v351"))
		var start: Vector2 = body.global_position
		body.attach_dragger(room)
		body.pull_hook_v352(start + Vector2(100, 0), 400.0, 0.1)
		assert(body.dragger == null and body.global_position == start)
	await create_timer(0.35, false, true).timeout
	for body in room.bodies:
		assert(body.death_age_v355 > 0.0 and body.collision_layer == 0)
	await create_timer(0.65, false, true).timeout
	var dragger := Node2D.new()
	room.add_child(dragger)
	for body in room.bodies:
		assert(body.death_age_v355 == body.DEATH_DURATION_V355)
		assert(body.collision_layer == 16 and body.is_in_group("human_corpse_v351"))
		var start: Vector2 = body.global_position
		dragger.global_position = start + Vector2(80, 0)
		body.attach_dragger(dragger)
		await physics_frame
		await physics_frame
		assert(body.global_position.x > start.x and body.moved_v355)
		body.release_dragger()
	room.queue_free()
