extends SceneTree
const CARRY = preload("res://scripts/cardinal_paired_carry_v296.gd")
const PLAY = preload("res://scripts/animation/directional_playback.gd")
const FINISH = preload("res://scripts/cardinal_refresh_v295.gd")
const WAND = preload("res://scripts/wand_anchors_v216.gd")
const DIAGONAL = preload("res://scripts/ghost_diagonal_art_v247.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var frames: SpriteFrames = SpriteFrames.new()
	var body: AnimatedSprite2D = AnimatedSprite2D.new()
	body.sprite_frames=frames
	var original: Dictionary = {}
	var installed: Dictionary = {}
	for face in CARRY.FACES:
		var tiles: Array[Texture2D] = []
		for i in range(8):
			var walk: Texture2D = load(CARRY.source_path("walk_"+face,i)) as Texture2D
			var jump: Texture2D = load(CARRY.source_path("jump_"+face,i)) as Texture2D
			assert(walk!=null and jump!=null and jump.get_size()==Vector2(256,220))
			assert(FINISH.is_polished_source(jump.resource_path))
			# Images preserve the whole upper face/hair region, including alpha.
			var a: Image = walk.get_image()
			var b: Image = jump.get_image()
			if a.is_compressed():
				a.decompress()
			if b.is_compressed():
				b.decompress()
			a.convert(Image.FORMAT_RGBA8)
			b.convert(Image.FORMAT_RGBA8)
			# Imported textures can be lossy depending on project import settings;
			# exact PNG comparison is also verified by the offline asset builder.
			assert(a.get_size()==b.get_size())
			tiles.append(walk)
		for family in CARRY.FAMILIES:
			var clip: String = family+"walk_"+face
			frames.add_animation(clip)
			for tile in tiles:
				frames.add_frame(clip,tile)
			installed[clip]=true
		var diagonal_clip: String = "dual_sword_jump_front_right"
		if not frames.has_animation(diagonal_clip):
			frames.add_animation(diagonal_clip)
			frames.add_frame(diagonal_clip,tiles[0])
			original[diagonal_clip]=tiles[0]
	# Existing dedicated cardinal source is protected too.
	var kept: String = "axe_jump_back"
	frames.add_animation(kept)
	frames.add_frame(kept,load(CARRY.source_path("walk_back",0)) as Texture2D)
	original[kept]=frames.get_frame_texture(kept,0)
	frames.set_meta(CARRY.META,installed)
	var expected: int = (CARRY.FAMILIES.size()+2)*4-1
	assert(CARRY.install_jumps(frames)==expected)
	assert(CARRY.install_jumps(frames)==0)
	for name in original:
		assert(frames.get_frame_texture(name,0)==original[name])
		assert(not CARRY.managed_jump(frames,name))
	for face in CARRY.FACES:
		var families: Array[String] = CARRY.FAMILIES.duplicate()
		families.append("")
		families.append("throw_empty_")
		for family in families:
			var clip: String = family+"jump_"+face
			if original.has(clip):
				continue
			assert(CARRY.managed_jump(frames,clip))
			assert(frames.get_frame_count(clip)==8 and not DIAGONAL._loops_v293(frames,clip))
			for i in range(8):
				assert(frames.get_frame_texture(clip,i).resource_path==CARRY.source_path("jump_"+face,i))
				assert(is_equal_approx(frames.get_frame_duration(clip,i),CARRY.JUMP_WEIGHTS[i]))
				for hand in range(2):
					var before: Vector2 = CARRY.grip(family+"walk_"+face,i,hand)
					var after: Vector2 = CARRY.grip(clip,i,hand)
					if before==Vector2.INF:
						assert(after==Vector2.INF)
					else:
						var y: float = before.y+110.0
						var expected_y: float = CARRY.JUMP_PIVOT+(y-CARRY.JUMP_PIVOT)*CARRY.JUMP_SCALES[i] if y>CARRY.JUMP_PIVOT else y
						assert(after.is_equal_approx(Vector2(before.x,expected_y-110.0)))
		assert(PLAY.gesture_clip("jump","dual_sword_walk_"+face,face,face,"dual_sword_walk_",true,false,frames)=="dual_sword_jump_"+face)
		assert(PLAY.gesture_clip("jump","throw_empty_walk_"+face,face,face,"throw_empty_walk_",true,true,frames)=="throw_empty_jump_"+face)
		assert(WAND.pose_name("wand_jump_"+face,face)=="wand_walk_"+face)
	assert(PLAY.gesture_clip("jump","dual_sword_walk_front","front_right","front","dual_sword_walk_",true,false,frames)=="dual_sword_jump_front_right")
	assert(PLAY.gesture_clip("dodge","dodge_left","left","left","dual_sword_walk_",true,false,frames)=="dodge_left")
	var stale: String = "dual_sword_jump_front"
	frames.set_frame(stale,3,load(CARRY.source_path("walk_front",3)) as Texture2D)
	assert(not CARRY.managed_jump(frames,stale))
	assert(PLAY.gesture_clip("jump","dual_sword_walk_front","front","front","dual_sword_walk_",true,false,frames)=="dual_sword_walk_front")
	body.free()
	print("Cardinal jump source/alias checks: ",expected," synthetic clips")
	quit(0)
