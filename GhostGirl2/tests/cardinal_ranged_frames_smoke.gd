extends SceneTree
const RANGED = preload("res://scripts/cardinal_ranged_frames_v302.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const CROSSBOW = preload("res://scripts/crossbow_v236.gd")
const FORGE = preload("res://scripts/bow_dagger_forge_v238.gd")
const WAND = preload("res://scripts/wand_anchors_v216.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var frames: SpriteFrames = SpriteFrames.new()
	var body: AnimatedSprite2D = AnimatedSprite2D.new()
	body.sprite_frames=frames
	var untouched: Dictionary = {}
	var expected: int = 0
	for face in RANGED.FACES:
		var tiles: Array[Texture2D] = []
		for i in range(8):
			var tile: Texture2D = load(RANGED.path_for(face,i)) as Texture2D
			assert(tile!=null and RANGED.sample_of(tile,face)==i)
			tiles.append(tile)
		for stem in RANGED.STEMS:
			var clip: String = stem+face
			frames.add_animation(clip)
			frames.set_animation_speed(clip,13.0)
			if frames.has_method("set_animation_loop_mode"):
				frames.call("set_animation_loop_mode",clip,0)
			else:
				frames.call("set_animation_loop",clip,false)
			for i in range(8):
				frames.add_frame(clip,tiles[i],0.5+float(i)*0.125)
			expected+=1
		for stem in ["attack_thornrose_light_","attack_unarmed_light_"]:
			var clip: String = stem+face
			frames.add_animation(clip)
			for tile in tiles:
				frames.add_frame(clip,tile)
			untouched[clip]=tiles[4]
	var airborne: String="attack_forge_bow_light_air_left"
	frames.add_animation(airborne)
	for i in range(8):
		frames.add_frame(airborne,load(RANGED.path_for("left",i)) as Texture2D,0.9)
	expected+=1
	var diagonal: String = "wand_cast_front_left"
	frames.add_animation(diagonal)
	for i in range(8):
		frames.add_frame(diagonal,load(RANGED.path_for("front",i)) as Texture2D)
	untouched[diagonal]=frames.get_frame_texture(diagonal,4)
	var authored: String = "attack_forge_bow_heavy_back"
	frames.set_meta("authored_combat_"+authored,true)
	untouched[authored]=frames.get_frame_texture(authored,4)
	var wrong_source: String = "attack_crossbow_reload_right"
	frames.set_frame(wrong_source,2,load(RANGED.path_for("front",2)) as Texture2D)
	untouched[wrong_source]=frames.get_frame_texture(wrong_source,4)
	assert(RANGED.install(frames)==expected-2)
	assert(RANGED.install(frames)==0)
	assert(RANGED.sample_for(body,airborne,4)==5)
	assert(is_equal_approx(frames.get_frame_duration(airborne,4),0.9))
	for name in untouched:
		assert(frames.get_frame_texture(name,4)==untouched[name])
		assert(RANGED.sample_for(body,name,4)==-1)
	var old_span: PackedVector2Array = PackedVector2Array([Vector2(12,21),Vector2(44,21)])
	for face in RANGED.FACES:
		for stem in RANGED.STEMS:
			var clip: String = stem+face
			if untouched.has(clip):
				continue
			assert(frames.get_frame_count(clip)==8 and frames.get_animation_speed(clip)==13.0)
			for i in range(8):
				var sample: int = RANGED.CLEAN_IMPACT if i==4 else i
				assert(RANGED.sample_for(body,clip,i)==sample)
				assert(is_equal_approx(frames.get_frame_duration(clip,i),0.5+float(i)*0.125))
				for hand in range(2):
					var wrist: Vector2 = HAND.hand_anchor(face,4 if sample==RANGED.CLEAN_IMPACT else sample,hand)
					var span: PackedVector2Array = RANGED.retarget(body,clip,i,old_span,hand,Vector2.RIGHT,32.0)
					assert(span.is_empty() if wrist==Vector2.INF else span.size()==2 and span[0]==wrist and (span[1]-span[0]).is_equal_approx(Vector2(32,0)))
			var pixels_seen: Array[PackedByteArray] = []
			for i in range(8):
				var pixels: PackedByteArray = frames.get_frame_texture(clip,i).get_image().get_data()
				assert(not pixels_seen.has(pixels))
				pixels_seen.append(pixels)
			var hand: int = 0 if face=="left" else 1
			var wrist: Vector2 = HAND.hand_anchor(face,4,hand)
			var span: PackedVector2Array = PackedVector2Array()
			if clip.begins_with("attack_crossbow_"):
				span=CROSSBOW.body_span(body,clip,face,4)
				var off: PackedVector2Array = CROSSBOW.body_offhand_span(body,clip,face,4,Vector2.RIGHT)
				var other: Vector2 = HAND.hand_anchor(face,4,1-hand)
				assert(off.is_empty() if other==Vector2.INF else off.size()==2 and off[0]==other)
			elif clip.begins_with("attack_forge_bow_"):
				span=FORGE.bow_span(body,clip,face,4,Vector2.ZERO)
			else:
				body.animation=clip
				body.set_frame_and_progress(4,0.0)
				assert(WAND.body_grip(body,face,4)==wrist)
				span=WAND.rendered_span(body,face)
			assert(span.is_empty() if wrist==Vector2.INF else span.size()==2 and span[0].is_equal_approx(wrist))
	var stale: String = "attack_crossbow_fire_front"
	frames.set_frame(stale,4,load(RANGED.path_for("front",3)) as Texture2D)
	assert(RANGED.sample_for(body,stale,4)==-1)
	assert(RANGED.retarget(body,stale,4,old_span,1,Vector2.RIGHT,32.0)==old_span)
	body.free()
	# Exercise the real installers too, rather than only synthetic 0..7 rows.
	var actual: AnimatedSprite2D = AnimatedSprite2D.new()
	var base: SpriteFrames = load("res://resources/ghost_girl_frames.tres") as SpriteFrames
	assert(base!=null)
	actual.sprite_frames=base.duplicate(true) as SpriteFrames
	CROSSBOW.install(actual.sprite_frames)
	FORGE.install(actual.sprite_frames)
	WAND.install(actual)
	RANGED.install(actual.sprite_frames)
	var actual_count: int = 0
	for face in RANGED.FACES:
		for stem in ["wand_cast_","attack_crossbow_fire_","attack_crossbow_reload_","attack_forge_bow_light_","attack_forge_bow_heavy_"]:
			var clip: String = stem+face
			assert(actual.sprite_frames.has_animation(clip))
			assert(actual.sprite_frames.get_frame_count(clip)==8)
			for i in range(8):
				var sample: int = RANGED.sample_for(actual,clip,i)
				assert(sample>=0 and sample!=4)
			actual_count+=1
	actual.free()
	print("Cardinal ranged source and wrist fixtures: ",expected-2," synthetic, ",actual_count," original installer clips")
	quit(0)
