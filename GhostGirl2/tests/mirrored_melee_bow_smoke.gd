extends SceneTree
const ART=preload("res://scripts/ghost_diagonal_art_v247.gd")
const PLAY=preload("res://scripts/animation/directional_playback.gd")
const FORGE=preload("res://scripts/bow_dagger_forge_v238.gd")
const RANGED=preload("res://scripts/cardinal_ranged_frames_v302.gd")
const MELEE=preload("res://scripts/cardinal_melee_frames_v298.gd")
func _initialize() -> void:
	call_deferred("_verify")
func _add(frames: SpriteFrames,clip: String,tile: Texture2D) -> void:
	frames.add_animation(clip)
	frames.set_animation_speed(clip,8.0)
	for i in range(8):
		frames.add_frame(clip,tile,0.7+float(i)*0.1)
func _verify() -> void:
	var image: Image=Image.create(256,220,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.set_pixel(7,19,Color.RED)
	var tile: ImageTexture=ImageTexture.create_from_image(image)
	var frames: SpriteFrames=SpriteFrames.new()
	for family in ["attack_sword_modular_light_","attack_axe_light_","attack_dual_dagger_light_a_","attack_scythe_light_"]:
		for face in ["front","front_right","front_left"]:
			_add(frames,family+face,tile)
			frames.set_meta("v294_reused_"+family+face,true)
	assert(ART.install_southern_light_mirrors(frames)==4)
	assert(ART.install_southern_light_mirrors(frames)==0)
	for family in ["attack_sword_modular_light_","attack_axe_light_","attack_dual_dagger_light_a_","attack_scythe_light_"]:
		var east: String=family+"front_right"
		var west: String=family+"front_left"
		assert(PLAY.action_clip(family+"front","front_right",frames)==east)
		assert(PLAY.action_clip(family+"front","front_left",frames)==west)
		for i in range(8):
			var mirrored: Image=frames.get_frame_texture(west,i).get_image()
			assert(mirrored.get_pixel(248,19)==Color.RED and mirrored.get_pixel(7,19)==Color.TRANSPARENT)
			assert(is_equal_approx(frames.get_frame_duration(east,i),frames.get_frame_duration(west,i)))
			assert(ART.wrist(west,i)==ART.mirror_point(ART.wrist(east,i)))
			assert(ART.melee_span(west,i,60.0)==ART.mirror_span(ART.melee_span(east,i,60.0)))
		assert(ART.near_hand(west)==1-ART.near_hand(east))
	for face in ["left","right","front","back"]:
		for stem in ["attack_forge_bow_light_","attack_forge_bow_heavy_","attack_forge_bow_heavy_air_","forge_bow_parry_"]:
			_add(frames,stem+face,tile)
	for face in ART.DIRECTIONS:
		var side: String=ART.bow_side_face(face)
		for stem in ["attack_forge_bow_light_","attack_forge_bow_heavy_","attack_forge_bow_heavy_air_"]:
			_add(frames,stem+face,tile)
			frames.set_meta("v294_reused_"+stem+face,true)
			assert(PLAY.action_clip(stem+"front",face,frames)==stem+(face if stem=="attack_forge_bow_heavy_" else side))
			frames.set_meta("v294_reused_"+stem+face,false)
			assert(PLAY.action_clip(stem+"front",face,frames)==stem+face)
		_add(frames,"forge_bow_parry_"+face,tile)
		frames.set_meta("reused_guard_forge_bow_parry_"+face,true)
		assert(ART.guard_clip("forge_bow_idle_",face,"front",frames)=="forge_bow_parry_"+side)
		for motion in ["idle","walk","dodge","jump"]:
			for frame in range(8):
				var clip: String="forge_bow_"+motion+"_"+face
				var grip: Vector2=ART.wrist(clip,frame)
				var span: PackedVector2Array=FORGE.diagonal_bow_carry_span(clip,frame)
				if grip.is_finite():
					assert(span.size()==2 and span[0]==grip)
					var axis: Vector2=(span[1]-span[0]).normalized()
					assert(absf(axis.x)>0.9 and is_equal_approx(span[0].distance_to(span[1]),32.0))
	for face in ["front","back","left","right"]:
		assert(ART.guard_clip("forge_bow_idle_",face,face,frames)=="forge_bow_parry_"+face)
	assert(RANGED.face_for("attack_forge_bow_heavy_air_left")=="left")
	assert(FORGE.bow_behind_body("attack_forge_bow_heavy_left","back_left"))
	assert(not FORGE.bow_behind_body("attack_forge_bow_heavy_left","front_left"))
	assert(FORGE.bow_behind_body("forge_bow_walk_back_right","back_right"))
	assert(not FORGE.bow_behind_body("forge_bow_parry_right","right"))
	var sprite: AnimatedSprite2D=AnimatedSprite2D.new()
	sprite.sprite_frames=frames
	root.add_child(sprite)
	sprite.play("attack_forge_bow_light_right")
	assert(PLAY.play_quick_bow_release(sprite,0.22)>0.0 and sprite.frame==6)
	sprite.free()
	_verify_original_attack_art()
	print("PASS: exact mirrored light pixels and spans, bow side pose fallback and upright carry, cardinal parries")
	quit(0)


func _verify_original_attack_art() -> void:
	var real: SpriteFrames=SpriteFrames.new()
	var stem: String="attack_sword_modular_light_"
	var south: String=stem+"front"
	var east: String=stem+"front_right"
	var west: String=stem+"front_left"
	for clip in [south,east]:
		real.add_animation(clip)
		real.set_animation_speed(clip,12.0)
		for i in range(8):
			var source: Texture2D=load(MELEE.source_path("front",i)) as Texture2D
			assert(source!=null and source.get_size()==Vector2(256,220))
			real.add_frame(clip,source)
	real.set_meta("v294_reused_"+east,true)
	MELEE.install(real)
	assert(real.get_meta(MELEE.META,{}).has(south))
	assert(ART.install_southern_light_mirrors(real)==1)
	for i in range(8):
		assert(real.get_frame_texture(east,i)==real.get_frame_texture(south,i))
		var expected: Image=real.get_frame_texture(east,i).get_image()
		if expected.is_compressed():
			assert(expected.decompress()==OK)
		expected.flip_x()
		var actual: Image=real.get_frame_texture(west,i).get_image()
		assert(actual.get_size()==expected.get_size() and actual.get_data()==expected.get_data())
		assert(ART.wrist(west,i)==ART.mirror_point(ART.wrist(east,i)))
