extends SceneTree
const ART = preload("res://scripts/ghost_diagonal_art_v247.gd")

func _initialize() -> void:
	var frames: SpriteFrames = SpriteFrames.new()
	for cardinal in ["front", "back"]:
		for action in ["idle", "walk"]:
			var name: String = action + "_" + cardinal
			frames.add_animation(name)
			frames.set_animation_speed(name, 6.0)
			for i in range(8):
				frames.add_frame(name, GradientTexture2D.new())
	var tr: Vector3 = ART.walk_transform(Rect2i(50,30,135,160),180.0,true)
	assert(is_equal_approx(tr.x,180.0/160.0))
	assert(tr.x<=ART.walk_scale_limit(Rect2i(50,30,135,160)))
	assert(absf(189.0*tr.x+tr.z-ART.WALK_TARGET_FOOT)<=0.5)
	# Measured v249 northeast and northwest source silhouette bounds.
	var ne: Array[Rect2i] = [Rect2i(64,41,129,159),Rect2i(61,41,135,159),Rect2i(59,42,137,158),Rect2i(59,43,138,157),Rect2i(61,44,134,157),Rect2i(63,43,130,157),Rect2i(64,43,127,157),Rect2i(64,42,128,158)]
	var nw: Array[Rect2i] = [Rect2i(63,14,129,187),Rect2i(61,14,133,187),Rect2i(58,14,139,187),Rect2i(55,13,145,187),Rect2i(58,15,139,186),Rect2i(64,13,128,187),Rect2i(66,13,123,188),Rect2i(66,15,124,186)]
	var scale: float = ART.northeast_walk_scale(ne,nw)
	assert(is_equal_approx(scale,1495.0/1262.0))
	for bounds in ne:
		var transform: Vector3 = ART.walk_transform(bounds,186.875,true,scale)
		assert(is_equal_approx(transform.x,scale))
		assert(absf(float(bounds.end.y-1)*transform.x+transform.z-ART.WALK_TARGET_FOOT)<=0.5)
		var mapped := Rect2(Vector2(bounds.position)*transform.x+Vector2(transform.y,transform.z),Vector2(bounds.size)*transform.x)
		assert(Rect2(1,1,254,218).encloses(mapped))
	var revised: Texture2D = ART._load_sheet(ART.REVISED_ATLAS)
	if revised!=null:
		var corrected: Image = ART._grounded_revised_walk(revised).get_image()
		var northeast_height: float = 0.0
		var northwest_height: float = 0.0
		for col in range(8):
			var northeast: Rect2i = ART.walk_bounds(corrected.get_region(Rect2i(col*256,7*220,256,220)))
			var northwest: Rect2i = ART.walk_bounds(corrected.get_region(Rect2i(col*256,6*220,256,220)))
			assert(northeast.has_area() and northwest.has_area())
			assert(absf(float(northeast.end.y-1)-ART.WALK_TARGET_FOOT)<=2.0)
			northeast_height += northeast.size.y
			northwest_height += northwest.size.y
		assert(absf(northeast_height/northwest_height-1.0)<=0.03)
	assert(ART._load_sheet("res://missing_diagonal_test_v271.png")==null)
	assert(not ART._valid_dimensions(GradientTexture2D.new()))
	if ART.available():
		assert(ART.install(frames))
		for direction in ART.DIRECTIONS:
			for action in ["idle", "walk"]:
				assert(frames.get_frame_count(action + "_" + direction) == 8)
	else:
		assert(not ART.install(frames))
	# Test resolver even when the optional image has not been installed.
	if not frames.has_animation("idle_front_right"):
		frames.add_animation("idle_front_right")
	assert(ART.resolve("idle_front", "front_right", "front", false, frames) == "idle_front_right")
	assert(ART.resolve("idle_front", "front_right", "front", true, frames) == "idle_front")
	assert(ART.resolve("sword_idle_front", "front_right", "front", false, frames) == "sword_idle_front")
	assert(ART.resolve("attack_front", "front_right", "front", false, frames) == "attack_front")
	assert(ART.resolve("idle_front", "front", "front", false, frames) == "idle_front")
	var controller = preload("res://scripts/direction_controller_v245.gd")
	var inputs: Array[Vector2] = [controller.digital_vector(false,true,true,false),controller.digital_vector(true,false,true,false),controller.digital_vector(false,true,false,true),controller.digital_vector(true,false,false,true)]
	var names: Array[String] = ["back_right","back_left","front_right","front_left"]
	for i in range(4):
		assert(is_equal_approx(inputs[i].length(),1.0))
		assert(controller.NAMES[controller.octant(inputs[i])]==names[i])
	assert(controller.digital_vector(true,true,true,true)==Vector2.ZERO)
	for family in ART.WEAPON_PREFIXES:
		for direction in ART.DIRECTIONS:
			var cardinal: String = "back" if direction.begins_with("back") else "front"
			for motion in ["idle_","walk_"]:
				var clip: String = family+motion+direction
				assert(ART.is_carried_clip(clip))
				if frames.has_animation(clip):
					assert(ART.armed_clip(family+motion+cardinal,direction,cardinal,frames)==clip)
					assert(frames.get_frame_count(clip)==8)
					assert(frames.get_frame_texture(clip,7)==frames.get_frame_texture(motion+direction,7))
	# Opening a live equipment preview reruns these legacy installers on
	# shared SpriteFrames; they must never touch a diagonal alias.
	if ART.available() and frames.has_animation("scythe_idle_front_right"):
		var fixture: AnimatedSprite2D = AnimatedSprite2D.new()
		fixture.sprite_frames=frames
		for face in ["front","back","left","right"]:
			var source: String = "attack_unarmed_light_"+face
			frames.add_animation(source)
			for i in range(8):
				frames.add_frame(source,GradientTexture2D.new())
		var expected_textures: Dictionary = {}
		for clip in frames.get_animation_names():
			if ART.is_carried_clip(str(clip)):
				expected_textures[clip]=frames.get_frame_texture(clip,7)
		preload("res://scripts/v175_hookfree_weapon_body.gd").install(fixture)
		preload("res://scripts/scythe_art_v190.gd").install(fixture)
		preload("res://scripts/heavy_weapon_art_v192.gd").install(fixture)
		preload("res://scripts/gentle_weapon_motion_v191.gd").install(fixture)
		preload("res://scripts/steady_weapon_idles_v195.gd").install(fixture)
		for clip in expected_textures:
			assert(frames.get_frame_count(clip)==8)
			assert(frames.get_frame_texture(clip,7)==expected_textures[clip])
		fixture.free()
	for action in ["jump","dodge"]:
		for direction in ART.DIRECTIONS:
			for family in ART.WEAPON_PREFIXES:
				var clip: String = family+action+"_"+direction
				var fallback: String = action+"_front"
				var resolved: String = ART.armed_action_clip(action,family+"walk_",direction,fallback,frames)
				if frames.has_animation(clip):
					assert(resolved==clip)
					assert(ART.is_carried_clip(clip))
					assert(not frames.get_animation_loop(clip))
					for frame in range(8):
						assert(frames.get_frame_texture(clip,frame)==frames.get_frame_texture(action+"_"+direction,frame))
						assert(ART.wrist(clip,frame)!=Vector2.INF)
						assert(ART.carried_span(clip,frame,67.0)[0]==ART.wrist(clip,frame))
				else:
					assert(resolved==fallback)
	assert(not ART.is_carried_clip("attack_dagger_heavy_front_right"))
	if ART._load_sheet(ART.REVISED_ACTIONS)!=null:
		for face in ART.DIRECTIONS:
			for action in ["pierce","heavy_pierce","light_a","light_b","light_c","heavy"]:
				var attack: String = "attack_dual_dagger_"+action+"_"+face
				for frame in range(8):
					var pair: Array = ART.paired_dagger_attack_spans(attack,frame,50.0)
					assert(pair.size()==2)
					for hand in range(2):
						var wrist: Vector2 = ART.hand_wrist(attack,frame,hand)
						var span: PackedVector2Array = pair[hand]
						if wrist==Vector2.INF:
							assert(span.is_empty())
						else:
							assert(span.size()==2 and span[0]==wrist and is_equal_approx(span[0].distance_to(span[1]),50.0))
	if ART._load_sheet(ART.REVISED_ACTIONS)!=null and ART.available():
		# Synthetic timing fixtures exercise the installer without requiring
		# every weapon resource to load in this targeted regression.
		var heavy_art = preload("res://scripts/heavy_weapon_art_v192.gd")
		var scythe_art = preload("res://scripts/scythe_art_v190.gd")
		var stems: Array[String] = ["attack_sword_light_","attack_dual_sword_light_a_","attack_dual_sword_riposte_","attack_scythe_heavy_","attack_halberd_light_","attack_maul_heavy_","attack_ashglass_maul_heavy_"]
		for stem in stems:
			for cardinal in ["front","back"]:
				var timing: String = stem+cardinal
				frames.add_animation(timing)
				frames.set_animation_speed(timing,16.0)
				for i in range(16):
					frames.add_frame(timing,GradientTexture2D.new(),0.5+float(i)/16.0)
		ART.install(frames)
		for stem in stems:
			for face in ART.DIRECTIONS:
				var clip: String = stem+face
				assert(frames.has_animation(clip) and frames.get_frame_count(clip)==8)
				var duration: float = 0.0
				for i in range(8):
					duration+=frames.get_frame_duration(clip,i)
				assert(is_equal_approx(duration,15.5))
				var expected_clip: String=stem+"front" if ART.prefer_original_heavy(stem+"front",clip,face,frames) else clip
				assert(ART.combat_clip_v294(stem+"front",face,frames)==expected_clip)
				assert(ART.missing_combat_clips_v293(frames).has(clip))
				for i in range(8):
					if stem.contains("dual_sword"):
						var pair: Array = ART.paired_attack_spans(clip,i,66.0)
						assert(pair.size()==2)
						for hand in range(2):
							var wrist: Vector2 = ART.hand_wrist(clip,i,hand)
							var span: PackedVector2Array = pair[hand]
							assert(span.is_empty() if wrist==Vector2.INF else span.size()==2 and span[0]==wrist and is_equal_approx(span[0].distance_to(span[1]),66.0))
					elif stem.contains("scythe") or stem.contains("halberd") or stem.contains("maul"):
						var span: PackedVector2Array = scythe_art.span(clip,i,{}) if stem.contains("scythe") else heavy_art.span(clip,i,{})
						var length: float = 86.0 if stem.contains("scythe") else (82.0 if stem.contains("halberd") else 70.0)
						assert(span.size()==2 and span[0]==ART.wrist(clip,i) and is_equal_approx(span[0].distance_to(span[1]),length))
						if i==(4 if stem.contains("heavy") else 3):
							assert((span[1]-span[0]).normalized().dot(ART.heading_v294(face))>0.999)
	assert(ART.is_painted_bow_carry("moonveil_walk_back_left"))
	if frames.has_animation("sword_modular_idle_front_right"):
		assert(ART.armed_clip("sword_modular_idle_front", "front_right", "front", frames) == "sword_modular_idle_front_right")
	assert(ART.wrist("sword_modular_idle_front_right",0) != Vector2.INF)
	# Actual repaired-atlas near wrist pixel centers. Keep legacy fallback.
	if ResourceLoader.exists(ART.REVISED_ATLAS,"Texture2D"):
		assert(ART.wrist("sword_modular_idle_front_right",0)==Vector2(-3,29))
		assert(ART.wrist("nocturne_dagger_idle_front_left",0)==Vector2(-2,28))
		assert(ART.wrist("wand_walk_front_right",0)==ART.corrected_walk_point("walk_front_right",0,Vector2(128,144))-Vector2(128,110))
		assert(ART.wrist("spear_idle_back_right",0)==Vector2(48,27))
		for frame in range(8):
			var raw: Array = ART.WRISTS["walk_back_right"][frame]
			var corrected_wrist: Vector2 = ART.corrected_walk_point("walk_back_right",frame,Vector2(float(raw[0]),float(raw[1])))-Vector2(128,110)
			assert(ART.wrist("walk_back_right",frame).is_equal_approx(corrected_wrist))
			assert(ART.wrist("sword_modular_walk_back_right",frame).is_equal_approx(corrected_wrist))
			assert(ART.wrist("moonveil_walk_back_right",frame).is_equal_approx(corrected_wrist))
		assert(ART.far_wrist("dual_sword_walk_front_left",0)==Vector2.INF)
		for direction in ART.DIRECTIONS:
			for action in ["idle","walk"]:
				for frame in range(8):
					var clip: String = "sword_modular_"+action+"_"+direction
					var points: PackedVector2Array = ART.carried_span(clip,frame,67.0)
					assert(points.size()==2 and points[0]==ART.wrist(clip,frame))
	assert(ART.cardinal_for_clip("wand_walk_back_left") == "back")
	assert(ART.cardinal_for_clip("sword_modular_idle_front_right") == "front")
	if frames.has_animation("sword_modular_idle_back_left"):
		assert(ART.wrist("sword_modular_idle_back_left",0) != Vector2.INF)
	if frames.has_animation("dodge_back_left"):
		assert(ART.action_clip("dodge","back_left","dodge_back",frames) == "dodge_back_left")
	else:
		assert(ART.action_clip("dodge","back_left","dodge_back",frames) == "dodge_back")
	if frames.has_animation("jump_front_right"):
		assert(frames.get_frame_count("jump_front_right") == 8)
		assert(not frames.get_animation_loop("jump_front_right"))
	for prefix in ["scythe_", "halberd_", "maul_", "ashglass_maul_", "forge_bow_"]:
		var clip: String = prefix + "walk_front_right"
		for i in range(8):
			var points: PackedVector2Array = ART.carried_span(clip,i,70.0,true)
			assert(points.size()==2 and points[0]==ART.wrist(clip,i))
			assert(is_equal_approx(points[0].distance_to(points[1]),70.0))
		if frames.has_animation(clip):
			assert(ART.armed_clip(prefix+"walk_front","front_right","front",frames)==clip)
	for direction in ART.DIRECTIONS:
		for frame in range(8):
			var clip: String = "dual_sword_walk_"+direction
			var pair: Array = ART.paired_spans(clip,frame,70.0)
			assert(pair.size()==2)
			for hand in range(2):
				var span: PackedVector2Array = pair[hand]
				var wrist: Vector2 = ART.hand_wrist(clip,frame,hand)
				if wrist==Vector2.INF:
					assert(span.is_empty())
				else:
					assert(span.size()==2 and span[0]==wrist and is_equal_approx(span[0].distance_to(span[1]),70.0))
			if direction.begins_with("back"):
				assert(pair[1-ART.near_hand(clip)].is_empty())
			var cross: PackedVector2Array = ART.crossbow_span("crossbow_walk_"+direction,frame)
			if not cross.is_empty():
				assert(is_equal_approx(cross[0].distance_to(cross[1]),32.0))
	for prefix in ["spear_", "briarwake_spear_", "nocturne_dagger_"]:
		for direction in ART.DIRECTIONS:
			var clip: String = prefix+"walk_"+direction
			var cardinal: String = "back" if direction.begins_with("back") else "front"
			for i in range(8):
				if prefix != "nocturne_dagger_":
					var shaft: PackedVector2Array = ART.spear_span(clip,i)
					var wrist: Vector2 = ART.wrist(clip,i)
					if wrist == Vector2.INF:
						assert(shaft.is_empty())
					else:
						assert(shaft.size()==2 and shaft[0]==wrist)
						assert(is_equal_approx(shaft[0].distance_to(shaft[1]),74.0))
			var fallback: String = prefix+"walk_"+cardinal
			var expected: String = clip if frames.has_animation(clip) else fallback
			assert(ART.armed_jump_carry(fallback,direction,cardinal,frames)==expected)
			assert(ART.armed_jump_carry("dodge_"+cardinal,direction,cardinal,frames)=="dodge_"+cardinal)
	var wand = preload("res://scripts/wand_anchors_v216.gd")
	var result: PackedVector2Array = wand.transformed_span(PackedVector2Array([Vector2(12,5),Vector2(32,-10)]),Vector2(-20,30),0.17)
	assert(result[0]==Vector2(-20,30))
	assert(result[1].is_equal_approx(Vector2(-20,30)+Vector2(20,-15).rotated(0.17)*wand.VISUAL_SCALE))
	var audio = preload("res://scripts/combat_juice_v194.gd")
	for cue in ["blunt_hit","blade_hit","bow_release","crossbow_fire","crossbow_reload","dagger_swing","polearm_swing"]:
		var stream: AudioStreamWAV = audio._render(cue)
		assert(stream.mix_rate==audio.RATE and stream.data.size()>1000)
	print("v257 diagonal anchors, shared wand transform and audio cue assertions")
	quit(0)
