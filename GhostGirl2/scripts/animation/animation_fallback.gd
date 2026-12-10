extends RefCounted
## Pure, cheap resource validation. Never read pixels on the gameplay path.
const FACES: Array[String] = ["right","front_right","front","front_left","left","back_left","back","back_right"]
const WARN_META: String = "animation_fallback_warnings"

# Validate a source rectangle without GPU readback, including atlas boundaries.
static func valid_region(texture: Texture2D, region: Rect2) -> bool:
	if texture==null or not region.has_area():
		return false
	return Rect2(Vector2.ZERO,texture.get_size()).encloses(region)

static func first_valid(frames: SpriteFrames, candidates: Array[String]) -> String:
	for candidate in candidates:
		if valid(frames,candidate):
			return candidate
	return ""

static func valid(frames: SpriteFrames, clip: String) -> bool:
	if frames==null or clip.is_empty() or not frames.has_animation(clip):
		return false
	var count: int = frames.get_frame_count(clip)
	if count<=0 or not is_finite(frames.get_animation_speed(clip)) or frames.get_animation_speed(clip)<=0.0:
		return false
	for i in range(count):
		var duration: float = frames.get_frame_duration(clip,i)
		if not is_finite(duration) or duration<=0.0:
			return false
		var tile: Texture2D = frames.get_frame_texture(clip,i)
		if tile==null:
			return false
		if tile is AtlasTexture:
			var atlas_tile: AtlasTexture = tile as AtlasTexture
			if not valid_region(atlas_tile.atlas,atlas_tile.region):
				return false
		if tile.get_width()<=0 or tile.get_height()<=0:
			return false
	return true

static func face_of(clip: String) -> String:
	for face in ["front_right","front_left","back_left","back_right","front","back","left","right"]:
		if clip.ends_with("_"+face):
			return face
	return ""

static func directions(face: String) -> Array[String]:
	var result: Array[String] = []
	var index: int = FACES.find(face)
	if index<0:
		index=FACES.find("front")
	for offset in [0,1,-1,2,-2,3,-3,4]:
		result.append(FACES[posmod(index+offset,8)])
	return result

static func same_family(frames: SpriteFrames, requested: String, preferred: String="") -> String:
	if valid(frames,requested):
		return requested
	var face: String = face_of(requested)
	if face.is_empty():
		return ""
	var stem: String = requested.trim_suffix(face)
	for direction in directions(preferred if preferred in FACES else face):
		var candidate: String = stem+direction
		if valid(frames,candidate):
			return candidate
	return ""

static func neutral(frames: SpriteFrames, face: String) -> String:
	return same_family(frames,"idle_"+(face if face in FACES else "front"),face)

# Prefer the same equipment's idle when a locomotion row is unavailable.
# Keep the entire prefix (including skin and empty-hand throw state).
# A run/sprint without dedicated art may use the same equipment's walk.
# Never borrow another weapon, skin or crouch family.
static func locomotion_gait(frames: SpriteFrames, requested: String) -> String:
	var face: String = face_of(requested)
	if face.is_empty():
		return ""
	var stem: String = requested.trim_suffix(face)
	for motion in ["sprint_", "run_"]:
		if stem.ends_with(motion):
			return same_family(frames,stem.trim_suffix(motion)+"walk_"+face,face)
	return ""

static func locomotion_idle(frames: SpriteFrames, requested: String) -> String:
	var face: String = face_of(requested)
	if face.is_empty():
		return ""
	var stem: String = requested.trim_suffix(face)
	for motion in ["walk_", "run_", "sprint_"]:
		if stem.ends_with(motion):
			var candidate: String = stem.trim_suffix(motion)+"idle_"+face
			return same_family(frames,candidate,face)
	return ""

static func warn_once(frames: SpriteFrames, requested: String, resolved: String) -> void:
	if frames==null or requested==resolved:
		return
	var warnings: Dictionary = frames.get_meta(WARN_META,{})
	var key: String = requested+" -> "+resolved
	if warnings.has(key):
		return
	warnings[key]=true
	frames.set_meta(WARN_META,warnings)
	push_warning("Animation fallback: "+requested+" -> "+(resolved if not resolved.is_empty() else "no valid clip"))

# Structural report only. Pixel uniqueness needs an offline image audit.
static func audit(frames: SpriteFrames) -> Dictionary:
	var invalid := PackedStringArray()
	var short := PackedStringArray()
	var repeated := PackedStringArray()
	var report: Dictionary = {"invalid":invalid,"short":short,"repeated_texture":repeated}
	if frames==null:
		return report
	for value in frames.get_animation_names():
		var clip: String = str(value)
		if not valid(frames,clip):
			invalid.append(clip)
			continue
		var count: int = frames.get_frame_count(clip)
		if count<8:
			short.append(clip)
		var seen: Dictionary = {}
		for i in range(count):
			var tile: Texture2D = frames.get_frame_texture(clip,i)
			var key: String = str(tile.get_instance_id())
			if tile is AtlasTexture:
				var cell: AtlasTexture = tile as AtlasTexture
				key=str(cell.atlas.get_instance_id())+":"+str(cell.region)
			if seen.has(key):
				repeated.append(clip)
				break
			seen[key]=true
	return {"invalid":invalid,"short":short,"repeated_texture":repeated}
