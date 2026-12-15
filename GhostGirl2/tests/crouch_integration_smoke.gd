extends SceneTree
## Actual main-scene crouch input and presentation regression, isolated save.
const MAIN = preload("res://scenes/main.tscn")
const CROUCH = preload("res://scripts/animation/crouch_playback.gd")
const DIR = preload("res://scripts/direction_controller_v245.gd")
const GAIT = preload("res://scripts/animation/grounded_visual_motion.gd")
const PRACTICE = preload("res://scripts/training_dummy_v260.gd")
var game
var actor
var art: AnimatedSprite2D
var capture_dir: String

func _initialize() -> void:
	call_deferred("_verify")

func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func _weapon_gate(expected: bool) -> void:
	assert(CROUCH.is_clip(str(art.animation)) == expected)
	for layer_name in CROUCH.LAYERS:
		var layer: CanvasItem = actor.find_child(layer_name, true, false) as CanvasItem
		assert(layer != null, layer_name)
		assert(is_zero_approx(layer.modulate.a) if expected else layer.modulate.a > 0.0, layer_name)
	assert(art.modulate.a > 0.0)

func _capture(name: String) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(capture_dir.path_join(name + ".png")) == OK)

func _equip(path: String) -> GhostItemInstance:
	var data: GhostItemData = load(path) as GhostItemData
	var item: GhostItemInstance = game.inventory.add_loot(data, 13742, "rare")
	assert(item != null)
	assert(game.inventory.equip_at(game.inventory.contents.find(item)))
	return item

func _verify() -> void:
	if OS.get_environment("CROUCH_INTEGRATION_TEST") != "1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		push_error("Crouch test requires isolated test home")
		quit(2)
		return
	for path in ["user://ghost_girl_treasures_v2.json", "user://ghost_girl_treasures_v1.json", "user://ghost_girl_world_v1.json", "user://ghost_girl_ground_loot_v1.json"]:
		if FileAccess.file_exists(path):
			push_error("Crouch test refuses existing saves")
			quit(2)
			return
	# Preserve the painted foot region exactly in the shallow fallback.
	var source:=Image.create_empty(256,220,false,Image.FORMAT_RGBA8)
	source.fill(Color(0.7,0.6,0.8,1.0))
	for row in range(CROUCH.FOOT_BAND,220):
		source.set_pixel(128,row,Color(float(row-180)/40.0,0.3,0.7,1.0))
	var synthetic_pose: Image=CROUCH._crouched(source,18)
	var rect:=Rect2i(0,CROUCH.FOOT_BAND,256,220-CROUCH.FOOT_BAND)
	assert(synthetic_pose.get_region(rect).get_data()==source.get_region(rect).get_data())
	assert(CROUCH.mapped_y(60.0,18.0)==78.0)
	assert(CROUCH.mapped_y(102.0,18.0)==120.0)
	assert(CROUCH.mapped_y(181.0,18.0)==181.0)
	assert(CROUCH.mapped_y(210.0,18.0)==210.0)
	var tr: Vector3 = CROUCH.northeast_transform(Rect2i(68,63,120,112),Rect2i(55,28,144,168))
	assert(tr.x>1.20 and tr.x<=1.50)
	assert(absf(174.0*tr.x+tr.z-202.0)<=0.5)
	capture_dir = OS.get_environment("CROUCH_CAPTURE_DIR")
	game = MAIN.instantiate()
	root.add_child(game)
	current_scene = game
	actor = game.get_node("GhostGirl")
	art = actor.get_node("Ghost")
	await _frames(5)
	assert(game._enter_room("lanternhaven"))
	await _frames(5)
	for moving: bool in [false, true]:
		var atlas: Texture2D = CROUCH._atlas(moving)
		assert(atlas != null and atlas.get_size() == Vector2(2048, 1760))
		var image: Image = atlas.get_image()
		for row in range(8):
			var clip: String = CROUCH.clip_name(CROUCH.FACES[row], moving)
			assert(art.sprite_frames.has_animation(clip))
			assert(art.sprite_frames.get_frame_count(clip) == 8)
			assert(int(art.sprite_frames.call("get_animation_loop_mode", clip)) == 1 if art.sprite_frames.has_method("get_animation_loop_mode") else art.sprite_frames.get_animation_loop(clip))
			var hashes: Array[int] = []
			for col in range(8):
				var tile: AtlasTexture = art.sprite_frames.get_frame_texture(clip, col) as AtlasTexture
				assert(tile.atlas == atlas and tile.filter_clip)
				var pose: Image = image.get_region(Rect2i(tile.region))
				assert(pose.get_used_rect().has_area())
				assert(pose.get_used_rect().position.y >= 0 and pose.get_used_rect().end.y<=220)
				var digest: int = hash(pose.get_data())
				assert(not hashes.has(digest), clip)
				hashes.append(digest)
	print("PASS: 16 directional crouch clips, 128 distinct nonempty frames within clips")
	var sword: GhostItemInstance = _equip("res://items/vesper_arming_sword_v235.tres")
	var saved: Dictionary = sword.cosmetic_snapshot()
	var stats: Dictionary = sword.all_stats()
	# Controlled clear town location. Use real movement and sneak actions,
	# with the existing controller heading policy to avoid mouse aim drift.
	var keys: Array[String] = ["left", "right", "up", "down"]
	for i in range(8):
		var direction: Vector2 = DIR.heading(i)
		actor.controller_active_v260 = true
		actor.global_position = Vector2(3150, 3000)
		actor.velocity = Vector2.ZERO
		actor.set_facing(direction)
		actor.snap_render_after_teleport()
		Input.action_press("sneak")
		await _frames(4)
		assert(actor.sneaking_v351)
		assert(str(art.animation) == CROUCH.clip_name(DIR.NAMES[i], false), str(art.animation))
		_weapon_gate(true)
		if direction.x > 0.1:
			Input.action_press("right")
		elif direction.x < -0.1:
			Input.action_press("left")
		if direction.y > 0.1:
			Input.action_press("down")
		elif direction.y < -0.1:
			Input.action_press("up")
		await _frames(12)
		assert(str(art.animation) == CROUCH.clip_name(DIR.NAMES[i], true), str(art.animation))
		assert(actor.velocity.length() > 0.0 and actor.velocity.length() < actor.WALK_SPEED)
		_weapon_gate(true)
		if DIR.NAMES[i] == "front_right":
			await _capture("GhostGirl_Crouch_FrontRight")
		elif DIR.NAMES[i] == "back_right":
			await _capture("GhostGirl_Crouch_NorthEast")
		for key in keys:
			Input.action_release(key)
		Input.action_release("sneak")
		await _frames(4)
		_weapon_gate(false)
		assert(game.inventory.get_equipped("sword") == sword)
		if i == 1:
			var rig: Node = actor.get_node("Ghost/WeaponPoseV172")
			assert(rig.get_weapon_span(str(art.animation), art.frame).size() == 2, str(art.animation))
			await _capture("GhostGirl_Standing_FrontRight")
	assert(sword.cosmetic_snapshot() == saved and sword.all_stats() == stats)
	print("PASS: actual input selects all eight idle and walk headings, hides weapon, restores equipment")
	# Grounded render root remains fixed while idle, including authored blinks.
	actor.velocity = Vector2.ZERO
	for key in keys:
		Input.action_release(key)
	await _frames(10)
	for i in range(12):
		await process_frame
		assert(art.position.is_equal_approx(actor.BASE_ART_POS))
		assert(is_zero_approx(art.rotation))
		assert(art.scale.is_equal_approx(Vector2.ONE * actor.BASE_ART_SCALE))
	# Walking poses own their silhouette movement; no whole-body rocking.
	Input.action_press("right")
	await _frames(12)
	for i in range(8):
		await process_frame
		assert(art.position.is_equal_approx(actor.BASE_ART_POS))
		assert(is_zero_approx(art.rotation))
	Input.action_release("right")
	await _frames(8)
	print("PASS: fixed grounded render root for idle and walk")
	# Real locked-on input in the same known-clear town fixture. The target is
	# non-hostile and has no loot, progression or persistent state.
	actor.global_position=Vector2(3150,3000)
	actor.velocity=Vector2.ZERO
	actor.snap_render_after_teleport()
	var practice: StaticBody2D=PRACTICE.new()
	game.add_child(practice)
	practice.global_position=actor.global_position+Vector2(180,0)
	actor.lock_target=practice
	var origin: Vector2=actor.global_position
	Input.action_press("left")
	await _frames(12)
	assert(actor.global_position.x<origin.x)
	assert(actor.facing_eight_name=="right")
	assert(GAIT.is_eight_pose_gait(art) and GAIT.clip_heading(str(art.animation)).is_equal_approx(Vector2.RIGHT))
	assert(int(art.get_meta(GAIT.GAIT_SIGN,0))==-1 and art.speed_scale==0.0)
	Input.action_press("parry")
	await _frames(2)
	Input.action_release("parry")
	Input.action_release("left")
	assert(actor.parry_left>0.0 and not art.has_meta(GAIT.DISTANCE_DRIVEN))
	assert(is_equal_approx(art.speed_scale,1.0))
	actor.clear_lock_target()
	practice.queue_free()
	await _frames(40)
	assert(actor.parry_left<=0.0)
	assert(game.inventory.get_equipped("sword")==sword)
	assert(sword.cosmetic_snapshot()==saved and sword.all_stats()==stats)
	print("PASS: locked-on backpedal and real guard release of gait ownership")
	# Remove every crouch clip temporarily to force the emergency neutral path.
	# Restore the original resource before resuming the ordinary fixture.
	var original_frames: SpriteFrames = art.sprite_frames
	var damaged: SpriteFrames = original_frames.duplicate() as SpriteFrames
	for face in CROUCH.FACES:
		damaged.remove_animation(CROUCH.clip_name(face,true))
		damaged.remove_animation(CROUCH.clip_name(face,false))
	art.sprite_frames=damaged
	CROUCH.play(art,"front_right",true,80.0)
	assert(bool(art.get_meta("sneak_fallback_active",false)))
	for layer_name in CROUCH.LAYERS:
		assert(is_zero_approx((actor.find_child(layer_name,true,false) as CanvasItem).modulate.a))
	CROUCH.leave(art)
	for layer_name in CROUCH.LAYERS:
		assert((actor.find_child(layer_name,true,false) as CanvasItem).modulate.a>0.0)
	art.sprite_frames=original_frames
	# Preserve frame phase on an angled turn within the same gait.
	CROUCH.play(art, "front_right", true, 80.0)
	art.set_frame_and_progress(5, 0.4)
	CROUCH.play(art, "back_right", true, 80.0)
	assert(art.frame == 5 and is_equal_approx(art.frame_progress, 0.4))
	var wrist: Vector2 = CROUCH.wrist_local(art)
	var head = preload("res://scripts/head_cosmetics_v202.gd")
	assert(wrist.is_finite() and head.ring_wrist_local(art, "back") == wrist)
	var roots: PackedVector2Array = preload("res://scripts/horn_anchors_v268.gd").new().frame_roots(art, "back_right")
	assert(roots.size() == 2 and roots[0].y > 40.0)
	Input.action_press("sneak")
	await _frames(4)
	_weapon_gate(true)
	Input.action_press("attack_light")
	await _frames(2)
	Input.action_release("attack_light")
	assert(actor.attack_time_left > 0.0)
	_weapon_gate(false)
	await _capture("GhostGirl_Weapon_Restored")
	Input.action_release("sneak")
	await _frames(90)
	assert(game.inventory.get_equipped("sword") == sword)
	var bow: GhostItemInstance = _equip("res://items/moonveil_bow.tres")
	Input.action_press("sneak")
	await _frames(5)
	_weapon_gate(true)
	assert(game.inventory.get_equipped("sword") == bow)
	Input.action_release("sneak")
	await _frames(5)
	_weapon_gate(false)
	assert(game.inventory.unequip("sword"))
	var wand: GhostItemInstance = _equip("res://items/briar_wand.tres")
	Input.action_press("sneak")
	await _frames(5)
	_weapon_gate(true)
	assert(game.inventory.get_equipped("wand") == wand)
	Input.action_release("sneak")
	await _frames(5)
	_weapon_gate(false)
	print("PASS: attack exits crouch and sword, bow, wand presentation restores")
	game.queue_free()
	await process_frame
	print("PASS: crouch main-scene integration")
	quit(0)
