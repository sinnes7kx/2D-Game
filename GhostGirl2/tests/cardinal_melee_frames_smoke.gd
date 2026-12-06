extends SceneTree
const MELEE = preload("res://scripts/cardinal_melee_frames_v298.gd")
const CARRY = preload("res://scripts/cardinal_paired_carry_v296.gd")
const RECOVERED = preload("res://scripts/cardinal_heavy_recovery_v301.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const DIAGONAL = preload("res://scripts/ghost_diagonal_art_v247.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify_thrust_recovery() -> void:
	var frames := SpriteFrames.new()
	var body := AnimatedSprite2D.new()
	body.sprite_frames=frames
	for face in CARRY.FACES:
		for stem in ["attack_spear_pierce_","attack_briarwake_spear_heavy_pierce_","attack_dagger_heavy_pierce_","attack_dual_dagger_heavy_pierce_","attack_rapier_heavy_pierce_"]:
			var clip: String = stem+face
			frames.add_animation(clip)
			frames.set_animation_speed(clip,12.0)
			var sequence: Array[int] = [0,1,2,4,4,5,2,0]
			if not stem.contains("spear"):
				sequence=[0,2,2,3,3,5,6,7]
			for i in range(8):
				frames.add_frame(clip,load(MELEE.source_path(face,sequence[i])) as Texture2D,1.0+float(i)*0.1)
	assert(MELEE.install(frames)==20)
	assert(MELEE.install(frames)==0)
	for name in frames.get_animation_names():
		if str(name)=="default":
			continue
		var face: String = MELEE.face_for(name)
		var expected: Array[int] = [-1,1,2,3,MELEE.CLEAN_IMPACT,5,6,MELEE.RECOVERY_IDLE]
		var seen: Array[PackedByteArray] = []
		for i in range(8):
			assert(MELEE.sample_for(body,name,i)==expected[i])
			assert(is_equal_approx(frames.get_frame_duration(name,i),1.0+float(i)*0.1))
			var pixels: PackedByteArray = frames.get_frame_texture(name,i).get_image().get_data()
			assert(not seen.has(pixels))
			seen.append(pixels)
			var grip: Vector2 = CARRY.grip(MELEE.idle_clip(name,face),0,0 if face=="left" else 1) if i==0 else MELEE.sample_wrist(face,expected[i],0 if face=="left" else 1)
			var span: PackedVector2Array = MELEE.single_span(body,name,i,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT*74.0]),74.0)
			assert(span.is_empty() if grip==Vector2.INF else span.size()==2 and span[0]==grip)
		assert(frames.get_animation_speed(name)==12.0)
	body.free()

func _verify() -> void:
	_verify_thrust_recovery()
	var frames: SpriteFrames = SpriteFrames.new()
	var body: AnimatedSprite2D = AnimatedSprite2D.new()
	body.sprite_frames=frames
	var untouched: Dictionary = {}
	var checked: int = 0
	var old_span: PackedVector2Array = PackedVector2Array([Vector2(12,21),Vector2(42,-19)])
	for face in CARRY.FACES:
		var source: String = "attack_unarmed_light_"+face
		frames.add_animation(source)
		for i in range(8):
			var tile: Texture2D = load(MELEE.source_path(face,i)) as Texture2D
			assert(tile!=null and tile.get_size()==Vector2(256,220))
			frames.add_frame(source,tile)
		for stem in MELEE.STEMS:
			var clip: String = stem+face
			frames.add_animation(clip)
			frames.set_animation_speed(clip,13.0)
			for i in range(8):
				var sample: int = 3 if i==4 and stem=="attack_dual_sword_light_a_" else i
				frames.add_frame(clip,frames.get_frame_texture(source,sample),0.5+float(i)*0.125)
			checked+=1
		var ranged: String = "attack_thornrose_light_"+face
		frames.add_animation(ranged)
		for i in range(8):
			frames.add_frame(ranged,frames.get_frame_texture(source,i))
		untouched[ranged]=frames.get_frame_texture(ranged,4)
		var air: String = "attack_dual_sword_light_a_air_"+face
		frames.add_animation(air)
		for i in range(8):
			frames.add_frame(air,frames.get_frame_texture(source,i))
		untouched[air]=frames.get_frame_texture(air,4)
		var heavy_air: String = "attack_dual_sword_heavy_air_"+face
		frames.add_animation(heavy_air)
		frames.set_animation_speed(heavy_air,11.0)
		for i in range(8):
			frames.add_frame(heavy_air,frames.get_frame_texture(source,i),0.7+float(i)*0.1)
		checked+=1
	# A wrong-size or differently sourced frame makes the whole clip ineligible.
	var bad: String = "attack_sword_modular_light_front"
	var fallback: Texture2D = load(MELEE.source_path("back",2)) as Texture2D
	frames.set_frame(bad,2,fallback,0.75)
	untouched[bad]=frames.get_frame_texture(bad,4)
	var authored: String = "attack_sword_modular_heavy_back"
	frames.set_meta("authored_combat_"+authored,true)
	untouched[authored]=frames.get_frame_texture(authored,4)
	var angled: String = "attack_dual_sword_light_a_front_right"
	frames.add_animation(angled)
	for i in range(8):
		frames.add_frame(angled,frames.get_frame_texture("attack_unarmed_light_front",i))
	untouched[angled]=frames.get_frame_texture(angled,4)
	assert(MELEE.install(frames)==checked-2)
	assert(MELEE.install(frames)==0)
	for name in untouched:
		assert(frames.get_frame_texture(name,4)==untouched[name])
		assert(MELEE.sample_for(body,name,4)==-2)
		assert(MELEE.single_span(body,name,4,old_span,60.0)==old_span)
	for face in CARRY.FACES:
		for stem in MELEE.STEMS:
			var clip: String = stem+face
			if untouched.has(clip):
				continue
			assert(frames.get_frame_count(clip)==8 and frames.get_animation_speed(clip)==13.0)
			for i in range(8):
				var expected: int = -1 if i==0 else (MELEE.RECOVERY_IDLE if i==7 else (MELEE.CLEAN_IMPACT if i==4 else i))
				assert(MELEE.sample_for(body,clip,i)==expected)
				assert(frames.get_frame_texture(clip,i).resource_path==MELEE.source_path(face,expected))
				assert(is_equal_approx(frames.get_frame_duration(clip,i),0.5+float(i)*0.125))
				var single: PackedVector2Array = MELEE.single_span(body,clip,i,old_span,60.0)
				var hand: int = 0 if face=="left" else 1
				var idle: String = MELEE.idle_clip(clip,face)
				var grip: Vector2 = CARRY.grip(idle,0,hand) if expected==-1 else MELEE.sample_wrist(face,expected,hand)
				assert(single.is_empty() if grip==Vector2.INF else single.size()==2 and single[0]==grip)
				var paired: Array = MELEE.paired_spans(body,clip,i,[old_span,old_span],60.0)
				assert(paired.size()==2)
				for slot in range(2):
					var wrist: Vector2 = CARRY.grip(idle,0,slot) if expected==-1 else MELEE.sample_wrist(face,expected,slot)
					assert(paired[slot].is_empty() if wrist==Vector2.INF else paired[slot].size()==2 and paired[slot][0]==wrist)
		var heavy_air: String = "attack_dual_sword_heavy_air_"+face
		assert(frames.get_frame_count(heavy_air)==8 and frames.get_animation_speed(heavy_air)==11.0)
		for i in range(8):
			var expected: int = -1 if i in [0,7] else (MELEE.CLEAN_IMPACT if i==4 else i)
			assert(MELEE.sample_for(body,heavy_air,i)==expected)
			assert(is_equal_approx(frames.get_frame_duration(heavy_air,i),0.7+float(i)*0.1))
		var restored: Texture2D = load(MELEE.source_path(face,MELEE.CLEAN_IMPACT)) as Texture2D
		assert(restored!=null and restored.get_size()==Vector2(256,220))
		assert(restored!=frames.get_frame_texture("attack_unarmed_light_"+face,3) and restored!=frames.get_frame_texture("attack_unarmed_light_"+face,4))
		# The original attack source retains its distinct slash frame.
		assert(frames.get_frame_texture("attack_unarmed_light_"+face,4).resource_path==MELEE.source_path(face,4))
	# All original recovered rows fit one complete 256x220 frame. Verify
	# both normal and airborne heavy clips retain their original durations.
	var expected_heavy: int = 0
	var old_weights: Dictionary = {}
	for face in CARRY.FACES:
		assert(RECOVERED.row(face).size()==8)
		for i in range(8):
			assert(RECOVERED.texture(face,i).resource_path==RECOVERED.path_for(face,i))
			assert(RECOVERED.texture(face,i).get_size()==Vector2(256,220))
		for name in frames.get_animation_names():
			var clip: String = str(name)
			if MELEE.face_for(clip)!=face or not clip.contains("_heavy_") or clip.contains("_pierce_") or untouched.has(clip):
				continue
			var weights: Array[float] = []
			for i in range(8):
				weights.append(frames.get_frame_duration(clip,i))
			old_weights[clip]=weights
			expected_heavy+=1
	assert(MELEE.install_recovered_heavy(frames)==expected_heavy)
	assert(MELEE.install_recovered_heavy(frames)==0)
	assert(MELEE.install(frames)==0)
	for name in old_weights:
		var face: String = MELEE.face_for(name)
		for i in range(8):
			var sample: int = -1 if i==0 or (i==7 and str(name).contains("_air_")) else (MELEE.RECOVERY_IDLE if i==7 else 8+i)
			if face=="front":
				sample=MELEE.CLEAN_IMPACT if i==5 else 8+i
			assert(MELEE.sample_for(body,name,i)==sample)
			assert(is_equal_approx(frames.get_frame_duration(name,i),old_weights[name][i]))
			if sample>=8:
				var hand: int = 0 if face=="left" else 1
				var wrist: Vector2 = MELEE.sample_wrist(face,sample,hand)
				var span: PackedVector2Array = MELEE.single_span(body,name,i,old_span,60.0)
				assert(span.is_empty() if wrist==Vector2.INF else span.size()==2 and span[0]==wrist)
	# Actual source pixels, not just frame slots, must be distinct for the
	# representative grounded light and restored heavy rows in each heading.
	for face in CARRY.FACES:
		for stem in ["attack_dual_sword_light_a_","attack_dual_sword_heavy_"]:
			var clip: String = stem+face
			var seen: Array[PackedByteArray] = []
			for i in range(8):
				var tile: Texture2D = frames.get_frame_texture(clip,i)
				var image: Image = tile.get_image()
				assert(image!=null and not image.is_empty())
				var pixels: PackedByteArray = image.get_data()
				assert(not seen.has(pixels))
				seen.append(pixels)
	for name in untouched:
		assert(frames.get_frame_texture(name,4)==untouched[name])
	# A later replacement cannot inherit stale managed guides.
	var stale: String = "attack_dual_sword_light_a_front"
	frames.set_frame(stale,4,fallback)
	assert(MELEE.sample_for(body,stale,4)==-2)
	DIAGONAL.install_guards(frames)
	for face in CARRY.FACES:
		assert(DIAGONAL.guard_clip("throw_empty_idle_",face,face,frames)=="parry_"+face)
		assert(DIAGONAL.guard_source_frame("dual_sword_parry_"+face,3)==3)
		assert(DIAGONAL.guard_source_frame("dual_sword_parry_"+face,6)==6)
		var guard: String = "dual_sword_parry_"+face
		for i in range(8):
			var sample: int = i if i in [0,7] else DIAGONAL.guard_source_frame(guard,i)
			assert(frames.get_frame_texture(guard,i)==RECOVERED.texture(face,sample))
			for hand in range(2):
				assert(DIAGONAL.guard_wrist(guard,i,hand)==RECOVERED.wrist(face,sample,hand))
	for face in DIAGONAL.DIRECTIONS:
		assert(DIAGONAL.guard_source_frame("dual_sword_parry_"+face,6)==DIAGONAL.GUARD_DIAGONAL_SEQUENCE[6])
	body.free()
	print("Cardinal melee source alignment checks: ",checked-2," synthetic clip fixtures")
	quit(0)
