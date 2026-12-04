extends RefCounted
## Cardinal walk in-betweens for the original Ghost Girl artwork.
## Only the four ordinary walk clips are expanded; weapon/attack frame
## indexes and every original source image stay unchanged.
const STEADY = preload("res://scripts/steady_weapon_idles_v195.gd")
const GUARD = preload("res://scripts/frame_guard_v186.gd")
const META: String = "v223_walk_subframes"
const SUBSTEPS: int = 3
const KEYFRAMES: int = 8
const DENSE_STEPS := 4
const DENSE_META := "v223_dense_walk"
const DENSE_ART := {
	"front": preload("res://assets/ghost/walk_detail/front.png"),
	"right": preload("res://assets/ghost/walk_detail/right.png"),
	"back": preload("res://assets/ghost/walk_detail/back.png"),
	"left": preload("res://assets/ghost/walk_detail/left.png"),
}
static var _cache: Dictionary = {}

static func source_pose_index(frames: SpriteFrames, name: String, frame: int) -> int:
	if frames == null:
		return frame
	# v2.25 uses explicit maps for nonuniform, nonlooping action samples.
	var actions: Dictionary = frames.get_meta("v225_action_sample_sources", {})
	if actions.has(name):
		var mapping: Array = actions[name]
		if not mapping.is_empty():
			return int(mapping[clampi(frame, 0, mapping.size() - 1)])
	var expanded: Dictionary = frames.get_meta(META, {})
	if not expanded.has(name):
		return frame
	# Eye and accessory guides use the same nearest key as each intermediate.
	var steps := DENSE_STEPS if bool(frames.get_meta(DENSE_META, {}).get(name, false)) else SUBSTEPS
	return posmod(floori(float(frame + (steps >> 1)) / steps), int(expanded[name]))

static func install(body: AnimatedSprite2D) -> void:
	if body == null or body.sprite_frames == null:
		return
	var frames: SpriteFrames = body.sprite_frames
	var expanded: Dictionary = frames.get_meta(META, {})
	var dense: Dictionary = frames.get_meta(DENSE_META, {})
	for face in ["front", "back", "left", "right"]:
		var name: String = "walk_" + face
		if expanded.has(name) or not frames.has_animation(name) or not frames.get_animation_loop(name):
			continue
		if frames.get_frame_count(name) != KEYFRAMES:
			continue
		var keys: Array[Texture2D] = []
		var weights: Array[float] = []
		for i in range(KEYFRAMES):
			keys.append(frames.get_frame_texture(name, i))
			weights.append(frames.get_frame_duration(name, i))
		var generated := _dense_walk(keys, face)
		var steps := DENSE_STEPS
		if generated.is_empty():
			generated = _intermediates(keys)
			steps = SUBSTEPS
		if generated.size() != KEYFRAMES * steps:
			continue # A bad or missing image leaves the entire original clip intact.
		var speed: float = frames.get_animation_speed(name)
		frames.remove_animation(name)
		frames.add_animation(name)
		frames.set_animation_loop(name, true)
		frames.set_animation_speed(name, speed * steps)
		for i in range(KEYFRAMES):
			for j in range(steps):
				frames.add_frame(name, generated[i * steps + j], weights[i])
		expanded[name] = KEYFRAMES
		dense[name] = steps == DENSE_STEPS
	frames.set_meta(META, expanded)
	frames.set_meta(DENSE_META, dense)

static func _dense_walk(keys: Array[Texture2D], face: String) -> Array[Texture2D]:
	var size := Vector2i(keys[0].get_size()) if keys[0] != null else Vector2i.ZERO
	for i in range(KEYFRAMES):
		var expected := "res://assets/ghost/weapon_body_v110/walk_%s_%02d.png" % [face, i]
		if keys[i] == null or keys[i].resource_path != expected:
			return []
	var atlas: Texture2D = DENSE_ART[face]
	if atlas == null or Vector2i(atlas.get_size()) != size * Vector2i(KEYFRAMES, DENSE_STEPS - 1):
		return []
	var result: Array[Texture2D] = []
	for column in range(KEYFRAMES):
		result.append(keys[column])
		for row in range(DENSE_STEPS - 1):
			var cell := AtlasTexture.new()
			cell.atlas = atlas
			cell.region = Rect2(Vector2i(column, row) * size, size)
			cell.filter_clip = true
			result.append(cell)
	return result

static func _intermediates(keys: Array[Texture2D]) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	if keys.size() != KEYFRAMES:
		return result
	var ids: PackedStringArray = []
	for texture in keys:
		if texture == null:
			return result
		ids.append(str(texture.get_instance_id()))
	var key: String = ":".join(ids)
	if _cache.has(key):
		var stored: Array[Texture2D] = _cache[key]
		return stored
	var images: Array[Image] = []
	var atlases: Dictionary = {}
	for texture in keys:
		var image: Image = GUARD.frame_image(texture, atlases)
		if image == null or image.is_empty() or image.get_size() != Vector2i(keys[0].get_size()):
			return []
		if image.is_compressed():
			if image.decompress() != OK:
				return []
		image = image.duplicate()
		image.convert(Image.FORMAT_RGBA8)
		images.append(image)
	for i in range(KEYFRAMES):
		var next: int = (i + 1) % KEYFRAMES
		result.append(keys[i]) # The approved keyframe is preserved verbatim.
		result.append(_paint_step(images[i], images[next]))
		result.append(_paint_step(images[next], images[i]))
	# Keep at most four directional cycles. Never allocate textures per frame.
	if _cache.size() >= 4:
		_cache.clear()
	_cache[key] = result
	return result

static func _paint_step(base: Image, other: Image) -> Texture2D:
	# Borrow only overlapping opaque interior color. Alpha, silhouette and
	# exposed edges are taken wholly from one approved pose, never double-exposed.
	var overlap: Rect2i = base.get_used_rect().intersection(other.get_used_rect())
	var data: PackedByteArray = STEADY._mix_rgba(base.get_data(), other.get_data(), 0.18, base.get_width(), overlap)
	var image: Image = Image.create_from_data(base.get_width(), base.get_height(), false, Image.FORMAT_RGBA8, data)
	return ImageTexture.create_from_image(image)
