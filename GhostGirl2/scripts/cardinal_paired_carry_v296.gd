extends RefCounted
## Body-only original v110 art with frame-specific, visually estimated grips.
## Equipped locomotion and clean cardinal jump variants; combat and guard remain on
## their existing measured body sources. Never modify diagonal art.
const ROOT: String = "res://assets/ghost/weapon_body_v110/"
const JUMP_ROOT: String = "res://assets/ghost/cardinal_actions_v299/"
const JUMP_SCALES: Array[float] = [0.92,1.0,0.87,0.72,0.68,0.78,0.96,0.90]
const JUMP_PIVOT: float = 150.0
const DODGE_PIVOT: float = 208.0
const DODGE_COMPRESS: Array[float] = [1.0,0.96,0.88,0.80,0.83,0.91,0.98,1.0]
const DODGE_LEAN: Array[float] = [0,0.015,0.045,0.068,0.060,0.035,0.014,0]
const DODGE_WEIGHTS: Array[float] = [0.8,0.8,0.9,1.1,1.3,1.2,1.0,0.9]
const JUMP_WEIGHTS: Array[float] = [1.05,0.75,0.9,1.15,1.3,1.1,0.85,0.9]
const FACES: Array[String] = ["front","back","left","right"]
const FAMILIES: Array[String] = ["dual_sword_","dual_dagger_","sword_modular_","sword_","dagger_","nocturne_dagger_","forge_dagger_","spear_","briarwake_spear_","twinblade_","rosemirror_twinblade_","scythe_","seraph_scythe_","halberd_","maul_","ashglass_maul_","rapier_","axe_","wand_","crossbow_","forge_bow_","thornrose_","moonveil_"]
const META: String = "v296_clean_pair_carry"
# Full 256x220 cell coordinates, slots 0/1 as in the paired render rigs.
# Empty entries denote an occluded hand; do not attach a floating blade.
# These guides are visual estimates and require in-engine alignment review.
const GUIDES: Dictionary = {
	"idle_front": [
		[[105,146],[170,143]],[[105,146],[170,143]],[[103,146],[170,143]],[[102,146],[170,143]],
		[[103,146],[170,143]],[[103,147],[169,144]],[[106,146],[171,143]],[[107,145],[171,143]]],
	"walk_front": [
		[[103,146],[165,143]],[[100,146],[168,144]],[[98,144],[169,142]],[[95,141],[171,140]],
		[[99,143],[170,142]],[[101,145],[168,144]],[[103,145],[167,144]],[[103,146],[165,143]]],
	"idle_back": [
		[[],[169,144]],[[],[169,145]],[[],[168,145]],[[],[169,145]],
		[[],[170,145]],[[],[170,145]],[[],[169,145]],[[],[170,145]]],
	"walk_back": [
		[[],[165,140]],[[],[163,141]],[[],[162,141]],[[],[163,141]],
		[[],[163,141]],[[],[165,139]],[[],[166,137]],[[],[165,139]]],
	"idle_left": [
		[[90,137],[108,148]],[[90,137],[108,148]],[[90,138],[108,148]],[[90,138],[108,148]],
		[[88,138],[106,148]],[[86,138],[106,148]],[[85,138],[104,149]],[[85,138],[104,149]]],
	"walk_left": [
		[[88,140],[114,152]],[[88,137],[105,150]],[[87,135],[95,141]],[[82,131],[92,138]],
		[[82,137],[92,145]],[[83,139],[95,148]],[[84,140],[103,151]],[[86,141],[112,152]]],
	"idle_right": [
		[[146,149],[166,138]],[[146,149],[167,138]],[[146,149],[168,139]],[[146,150],[168,139]],
		[[147,150],[169,139]],[[148,150],[169,139]],[[148,150],[168,139]],[[148,150],[168,139]]],
	"walk_right": [
		[[140,152],[165,142]],[[151,150],[165,138]],[[164,140],[171,136]],[[169,140],[175,133]],
		[[169,146],[175,138]],[[163,150],[171,142]],[[154,152],[170,146]],[[150,153],[169,145]]]
}

static func valid_key(key: String) -> bool:
	return GUIDES.has(key) or (key.begins_with("jump_") and FACES.has(key.trim_prefix("jump_"))) or (key.begins_with("dodge_") and FACES.has(key.trim_prefix("dodge_")))

static func source_path(key: String,index: int) -> String:
	return (JUMP_ROOT if key.begins_with("jump_") or key.begins_with("dodge_") else ROOT)+"%s_%02d.png" % [key,index]

static func source_key(clip: String) -> String:
	if clip.begins_with("clean_dodge_"):
		var dodge_key: String = clip.trim_prefix("clean_")
		return dodge_key if valid_key(dodge_key) else ""
	if valid_key(clip):
		return clip
	if clip.begins_with("throw_empty_"):
		var empty_key: String = clip.trim_prefix("throw_empty_")
		return empty_key if valid_key(empty_key) else ""
	for family in FAMILIES:
		if clip.begins_with(family):
			var key: String = clip.trim_prefix(family)
			return key if valid_key(key) else ""
	return ""

static func install(frames: SpriteFrames,painted_bows: bool=false) -> int:
	if frames==null:
		return 0
	var installed: Dictionary = frames.get_meta(META,{})
	var count: int = 0
	for key in GUIDES:
		var tiles: Array[Texture2D] = []
		for i in range(8):
			var path: String = ROOT+"%s_%02d.png" % [key,i]
			if not ResourceLoader.exists(path,"Texture2D"):
				break
			var tile: Texture2D = load(path) as Texture2D
			if tile==null or tile.get_size()!=Vector2(256,220):
				break
			tiles.append(tile)
		if tiles.size()!=8:
			continue
		var families: Array[String] = FAMILIES.duplicate()
		families.append("throw_empty_")
		for family in families:
			if family in ["thornrose_","moonveil_"]:
				var style: String = family.trim_suffix("_")
				if not painted_bows or not ResourceLoader.exists("res://assets/equipment/bows_v166/%s_carry_only_2048x1760.png" % style,"Texture2D") or not ResourceLoader.exists("res://assets/ghost/bows_v139/%s_locomotion_mask_2048x1760.png" % style,"Texture2D"):
					continue
			var clip: String = family+key
			if not frames.has_animation(clip) or frames.get_frame_count(clip)==0:
				continue
			if installed.has(clip) and matches_source(frames,clip):
				continue
			var duration_sum: float = 0.0
			var original_count: int = frames.get_frame_count(clip)
			for i in range(original_count):
				duration_sum+=frames.get_frame_duration(clip,i)
			# Preserve the cycle duration. Blinks are short instead of holding
			# closed eyes for a large portion of the slow equipped idle loop.
			var weights: Array[float] = [1,1,1,1,1,1,1,1]
			if key=="idle_front":
				weights.assign([1,1,1,0.24,0.16,0.24,1,1])
			elif key in ["idle_left","idle_right"]:
				weights.assign([1,1,1,1,0.18,0.18,1,1])
			var total: float = 0.0
			for weight in weights:
				total+=weight
			# Retain original loop and FPS even for interpolated legacy clips.
			frames.clear(clip)
			for i in range(8):
				frames.add_frame(clip,tiles[i],weights[i]*duration_sum/total)
			installed[clip]=true
			count+=1
	frames.set_meta(META,installed)
	return count

static func applies(body: AnimatedSprite2D, clip: String) -> bool:
	if not is_instance_valid(body) or body.sprite_frames==null or source_key(clip).is_empty():
		return false
	var installed: Dictionary = body.sprite_frames.get_meta(META,{})
	if not installed.has(clip) or not body.sprite_frames.has_animation(clip) or body.sprite_frames.get_frame_count(clip)!=8:
		return false
	return matches_source(body.sprite_frames,clip)

static func matches_source(frames: SpriteFrames,clip: String) -> bool:
	var key: String = source_key(clip)
	if key.is_empty() or not frames.has_animation(clip) or frames.get_frame_count(clip)!=8:
		return false
	for i in range(8):
		var tile: Texture2D = frames.get_frame_texture(clip,i)
		if tile==null or tile.resource_path!=source_path(key,i):
			return false
	return true

static func grip(clip: String, frame: int, hand: int) -> Vector2:
	var key: String = source_key(clip)
	if key.is_empty() or hand not in [0,1]:
		return Vector2.INF
	var index: int = clampi(frame,0,7)
	var jumping: bool = key.begins_with("jump_")
	var dodging: bool = key.begins_with("dodge_")
	var guide_key: String = "walk_"+key.trim_prefix("jump_").trim_prefix("dodge_") if jumping or dodging else key
	var p: Array = GUIDES[guide_key][index][hand]
	if p.is_empty():
		return Vector2.INF
	var x: float = float(p[0])
	var y: float = float(p[1])
	if jumping and y>JUMP_PIVOT:
		y=JUMP_PIVOT+(y-JUMP_PIVOT)*JUMP_SCALES[index]
	if dodging:
		var side: float = -1.0 if key.ends_with("_left") else (1.0 if key.ends_with("_right") else 0.0)
		var dy: float = y-DODGE_PIVOT
		x+=side*DODGE_LEAN[index]*dy
		y=DODGE_PIVOT+dy*DODGE_COMPRESS[index]
	return Vector2(x-128.0,y-110.0)

static func spans(clip: String, frame: int, length: float) -> Array:
	var result: Array = []
	var key: String = source_key(clip)
	if key.is_empty():
		return result
	for hand in range(2):
		var anchor: Vector2 = grip(clip,frame,hand)
		if anchor==Vector2.INF:
			result.append(PackedVector2Array())
			continue
		var side: float = -1.0 if hand==0 else 1.0
		# Match the downward, relaxed silhouette of the diagonal carry.
		var axis: Vector2 = Vector2(side*0.49,0.87).normalized()
		result.append(PackedVector2Array([anchor,anchor+axis*length]))
	return result

static func lead_hand(clip: String) -> int:
	return 0 if clip.ends_with("_left") else 1

static func lead_grip(clip: String,frame: int) -> Vector2:
	return grip(clip,frame,lead_hand(clip))

# Visual-only geometry: use the same grip for the physical model and light.
static func single_span(clip: String,frame: int,length: float,upright: bool=false) -> PackedVector2Array:
	var anchor: Vector2 = lead_grip(clip,frame)
	if anchor==Vector2.INF:
		return PackedVector2Array()
	var side: float = -1.0 if clip.ends_with("_left") else 1.0
	var axis: Vector2 = Vector2(side*0.50,-0.86 if upright else 0.86).normalized()
	if clip.begins_with("crossbow_"):
		var forward: Vector2 = Vector2.DOWN
		if clip.ends_with("_left"):
			forward=Vector2.LEFT
		elif clip.ends_with("_right"):
			forward=Vector2.RIGHT
		elif clip.ends_with("_back"):
			forward=Vector2.UP
		axis=forward.rotated(0.42 if side<0.0 else -0.42)
	elif clip.begins_with("forge_bow_"):
		axis=Vector2(side*0.70,-0.45 if clip.ends_with("_back") else 0.45).normalized()
	return PackedVector2Array([anchor,anchor+axis*length])

# Each cardinal row is installed as a complete unit. The original diagonal
# aliases and any preexisting dedicated jump art take precedence.
static func install_jumps(frames: SpriteFrames) -> int:
	return install_gestures(frames,"jump")

static func install_dodges(frames: SpriteFrames) -> int:
	return install_gestures(frames,"dodge")

static func install_gestures(frames: SpriteFrames,action: String) -> int:
	if frames==null or action not in ["jump","dodge"]:
		return 0
	var installed: Dictionary = frames.get_meta(META,{})
	var count: int = 0
	for face in FACES:
		var key: String = action+"_"+face
		var tiles: Array[Texture2D] = []
		for i in range(8):
			var path: String = source_path(key,i)
			var tile: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
			if tile==null or tile.get_size()!=Vector2(256,220):
				break
			tiles.append(tile)
		if tiles.size()!=8:
			continue
		var families: Array[String] = FAMILIES.duplicate()
		families.append("")
		families.append("throw_empty_")
		for family in families:
			var clip: String = ("clean_" if family.is_empty() and action=="dodge" else family)+key
			# Only reuse body art with a validated existing modular weapon rig.
			# Bow families therefore inherit the same optional layer gates as walk.
			if not family.is_empty() and family!="throw_empty_" and (not installed.has(family+"walk_"+face) or not matches_source(frames,family+"walk_"+face)):
				continue
			if frames.has_animation(clip):
				continue
			frames.add_animation(clip)
			if frames.has_method("set_animation_loop_mode"):
				frames.call("set_animation_loop_mode",clip,0)
			else:
				frames.call("set_animation_loop",clip,false)
			frames.set_animation_speed(clip,12.0)
			for i in range(8):
				frames.add_frame(clip,tiles[i],JUMP_WEIGHTS[i] if action=="jump" else DODGE_WEIGHTS[i])
			installed[clip]=true
			count+=1
	frames.set_meta(META,installed)
	return count

static func managed_jump(frames: SpriteFrames,clip: String) -> bool:
	if frames==null or not source_key(clip).begins_with("jump_"):
		return false
	var installed: Dictionary = frames.get_meta(META,{})
	return installed.has(clip) and matches_source(frames,clip)

static func managed_dodge(frames: SpriteFrames,clip: String) -> bool:
	if frames==null or not source_key(clip).begins_with("dodge_"):
		return false
	var installed: Dictionary = frames.get_meta(META,{})
	return installed.has(clip) and matches_source(frames,clip)

static func managed_gesture(frames: SpriteFrames,clip: String) -> bool:
	return managed_jump(frames,clip) or managed_dodge(frames,clip)
