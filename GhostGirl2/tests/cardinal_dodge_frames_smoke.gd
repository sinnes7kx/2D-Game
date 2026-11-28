extends SceneTree
const CARRY = preload("res://scripts/cardinal_paired_carry_v296.gd")
const PLAY = preload("res://scripts/animation/directional_playback.gd")
const FINISH = preload("res://scripts/cardinal_refresh_v295.gd")
const ART = preload("res://scripts/ghost_diagonal_art_v247.gd")
const WAND = preload("res://scripts/wand_anchors_v216.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var frames: SpriteFrames = SpriteFrames.new()
	var installed: Dictionary = {}
	var preserved: Dictionary = {}
	for face in CARRY.FACES:
		var tiles: Array[Texture2D] = []
		for i in range(8):
			var walk: Texture2D = load(CARRY.source_path("walk_"+face,i)) as Texture2D
			var dodge: Texture2D = load(CARRY.source_path("dodge_"+face,i)) as Texture2D
			assert(walk!=null and dodge!=null and dodge.get_size()==Vector2(256,220))
			assert(FINISH.is_polished_source(dodge.resource_path))
			tiles.append(walk)
		for family in CARRY.FAMILIES:
			var clip: String = family+"walk_"+face
			frames.add_animation(clip)
			for tile in tiles:
				frames.add_frame(clip,tile)
			installed[clip]=true
		var legacy: String = "dodge_"+face
		frames.add_animation(legacy)
		for i in range(16):
			frames.add_frame(legacy,tiles[i%8])
		preserved[legacy]=tiles[0]
	var diagonal: String = "dual_dagger_dodge_front_right"
	frames.add_animation(diagonal)
	frames.add_frame(diagonal,load(CARRY.source_path("walk_front",0)) as Texture2D)
	preserved[diagonal]=frames.get_frame_texture(diagonal,0)
	frames.set_meta(CARRY.META,installed)
	var expected: int = (CARRY.FAMILIES.size()+2)*4
	assert(CARRY.install_dodges(frames)==expected)
	assert(CARRY.install_dodges(frames)==0)
	for name in preserved:
		assert(frames.get_frame_texture(name,0)==preserved[name])
		assert(not CARRY.managed_dodge(frames,name))
	for face in CARRY.FACES:
		var families: Array[String] = CARRY.FAMILIES.duplicate()
		families.append("clean_")
		families.append("throw_empty_")
		for family in families:
			var clip: String = family+"dodge_"+face
			assert(CARRY.managed_dodge(frames,clip))
			assert(frames.get_frame_count(clip)==8 and not ART._loops_v293(frames,clip))
			for i in range(8):
				assert(frames.get_frame_texture(clip,i).resource_path==CARRY.source_path("dodge_"+face,i))
				assert(is_equal_approx(frames.get_frame_duration(clip,i),CARRY.DODGE_WEIGHTS[i]))
				for hand in range(2):
					var before: Vector2 = CARRY.grip("walk_"+face,i,hand)
					var after: Vector2 = CARRY.grip(clip,i,hand)
					if before==Vector2.INF:
						assert(after==Vector2.INF)
					else:
						var side: float = -1.0 if face=="left" else (1.0 if face=="right" else 0.0)
						var dy: float = before.y+110.0-CARRY.DODGE_PIVOT
						var expected_grip: Vector2 = Vector2(before.x+side*CARRY.DODGE_LEAN[i]*dy,CARRY.DODGE_PIVOT+dy*CARRY.DODGE_COMPRESS[i]-110.0)
						assert(after.is_equal_approx(expected_grip))
		assert(PLAY.gesture_clip("dodge","dodge_"+face,face,face,"dual_dagger_walk_",true,false,frames)=="dual_dagger_dodge_"+face)
		assert(PLAY.gesture_clip("dodge","dodge_"+face,face,face,"throw_empty_walk_",true,true,frames)=="throw_empty_dodge_"+face)
		assert(WAND.pose_name("wand_dodge_"+face,face)=="wand_walk_"+face)
	assert(PLAY.gesture_clip("dodge","dodge_front","front_right","front","dual_dagger_walk_",true,false,frames)==diagonal)
	# If source identity is lost, the installer must not claim the old guides.
	frames.set_frame("dual_dagger_dodge_front",3,load(CARRY.source_path("walk_front",3)) as Texture2D)
	assert(not CARRY.managed_dodge(frames,"dual_dagger_dodge_front"))
	print("Cardinal backstep fixtures: ",expected)
	quit(0)
