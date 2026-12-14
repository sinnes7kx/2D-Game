extends RefCounted
## Dedicated body-only stealth clips. Cache one atlas per gait for the entire
## process. The source poses are the original clean directional artwork.
const FALLBACK = preload("res://scripts/animation/animation_fallback.gd")
const CELL := Vector2i(256, 220)
const FACES: Array[String] = ["right", "front_right", "front", "front_left", "left", "back_left", "back", "back_right"]
const ANGLED: Array[String] = ["front_right", "front_left", "back_left", "back_right"]
const CARDINAL_ROOT: String = "res://assets/ghost/weapon_body_v110/"
const DIAGONAL: Texture2D = preload("res://assets/ghost/skins/ghost_diagonal_v249.png")
const WALK_DROPS: Array[int] = [17, 18, 19, 18, 17, 18, 19, 18]
const IDLE_DROPS: Array[int] = [18, 18, 19, 19, 19, 18, 17, 17]
const SPLIT: int = 102
# Preserve the actual painted ankle/foot band instead of vertically squashing
# the entire lower body. This remains a shallow stealth fallback, not new art.
const FOOT_BAND: int = 181
const DIAGONAL_GUIDES = preload("res://scripts/ghost_diagonal_art_v247.gd")
const CARDINAL_GUIDES = preload("res://scripts/cardinal_paired_carry_v296.gd")
const LAYERS: Array[String] = ["BowCarryV166", "BowPaletteV139", "WeaponPoseV172", "DualDaggersV173", "DualSwordsV174", "EquippedPrestigeFX", "WeaponLayers", "WandVisual", "WandHeldLight", "SwordVisual", "ScytheRigV190", "WeaponTipExtensionV198", "WeaponSweepTrail"]
static var _atlases: Dictionary = {}
static var _northeast_transforms: Dictionary = {}

static func is_clip(clip: String) -> bool:
	return clip.begins_with("sneak_idle_") or clip.begins_with("sneak_walk_")

static func clip_name(face: String, moving: bool) -> String:
	return ("sneak_walk_" if moving else "sneak_idle_") + (face if face in FACES else "front")

static func drop_for(clip: String, frame: int) -> float:
	if not is_clip(clip):
		return 0.0
	return float(WALK_DROPS[clampi(frame, 0, 7)] if clip.begins_with("sneak_walk_") else IDLE_DROPS[clampi(frame, 0, 7)])

# The visible ring follows the same clean source wrist and exact vertical
# pose transform; no change to the physical gameplay hand or hit origins.
static func wrist_local(body: AnimatedSprite2D) -> Vector2:
	if body == null or not is_clip(str(body.animation)):
		return Vector2.INF
	var clip: String = str(body.animation)
	var source: String = clip.trim_prefix("sneak_")
	var point: Vector2 = DIAGONAL_GUIDES.wrist(source, body.frame) if not DIAGONAL_GUIDES.diagonal_name(source).is_empty() else CARDINAL_GUIDES.lead_grip(source, body.frame)
	if not point.is_finite():
		return Vector2.INF
	if source.ends_with("_back_right") and _northeast_transforms.has(clip):
		var raw: Array = DIAGONAL_GUIDES.WRISTS[source][clampi(body.frame, 0, 7)]
		var tr: Vector3 = _northeast_transforms[clip][clampi(body.frame, 0, 7)]
		point = Vector2(float(raw[0]), float(raw[1])) * tr.x + Vector2(tr.y, tr.z) - Vector2(CELL) * 0.5
	var y: float = point.y + CELL.y * 0.5
	var drop: float = drop_for(clip, body.frame)
	point.y = mapped_y(y,drop)
	point.y -= CELL.y * 0.5
	if body.flip_h:
		point.x = -point.x
	if body.flip_v:
		point.y = -point.y
	return point + body.offset

static func _rgba(texture: Texture2D) -> Image:
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed() and image.decompress() != OK:
		return null
	image.convert(Image.FORMAT_RGBA8)
	return image

# Shared piecewise coordinate map for art and accessory wrist guides.
static func mapped_y(y: float,drop: float) -> float:
	var shift: float=clampf(drop,0.0,float(FOOT_BAND-SPLIT-1))
	if y<SPLIT:
		return y+shift
	if y>=FOOT_BAND:
		return y
	return lerpf(float(SPLIT)+shift,float(FOOT_BAND),(y-float(SPLIT))/float(FOOT_BAND-SPLIT))

# Shallow stealth fallback: preserve original head proportions and exact
# pixels in the lowest band, lower the upper silhouette modestly, and
# compress the intervening painted fabric. Dedicated authored knee poses
# are still required; this must not be presented as a finished crouch.
static func _crouched(source: Image, drop: int) -> Image:
	var shift: int=clampi(drop,0,FOOT_BAND-SPLIT-1)
	var result := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var upper: Image = source.get_region(Rect2i(0,0,CELL.x,SPLIT))
	result.blit_rect(upper,Rect2i(Vector2i.ZERO,upper.get_size()),Vector2i(0,shift))
	var middle: Image=source.get_region(Rect2i(0,SPLIT,CELL.x,FOOT_BAND-SPLIT))
	middle.resize(CELL.x,FOOT_BAND-SPLIT-shift,Image.INTERPOLATE_CUBIC)
	result.blit_rect(middle,Rect2i(Vector2i.ZERO,middle.get_size()),Vector2i(0,SPLIT+shift))
	var feet: Image=source.get_region(Rect2i(0,FOOT_BAND,CELL.x,CELL.y-FOOT_BAND))
	result.blit_rect(feet,Rect2i(Vector2i.ZERO,feet.get_size()),Vector2i(0,FOOT_BAND))
	return result

## Normalize the undersized northeast source against the opposite rear view
## before crouching. Uniform scaling preserves face and hair proportions.
static func northeast_transform(bounds: Rect2i, reference: Rect2i) -> Vector3:
	if not bounds.has_area() or not reference.has_area():
		return Vector3(1,0,0)
	# Match this beat to the opposite rear pose, not an averaged height.
	# Clamp to actual available canvas width and height instead of a
	# blanket 20% cap which could leave this row visibly undersized.
	var factor: float = clampf(float(reference.size.y)/float(bounds.size.y),0.90,1.50)
	var left: float = maxf(1.0,128.0-float(bounds.position.x))
	var right: float = maxf(1.0,float(bounds.end.x)-128.0)
	factor = minf(factor,minf(126.0/left,126.0/right))
	factor = minf(factor,200.0/maxf(1.0,float(bounds.size.y-1)))
	return Vector3(factor,roundi(128.0*(1.0-factor)),roundi(202.0-float(bounds.end.y-1)*factor))

static func _normalize_northeast(source: Image, reference: Image, clip: String) -> Image:
	var bounds: Rect2i = DIAGONAL_GUIDES.walk_bounds(source)
	var tr: Vector3 = northeast_transform(bounds,DIAGONAL_GUIDES.walk_bounds(reference))
	var mapped := Rect2(Vector2(bounds.position) * tr.x + Vector2(tr.y, tr.z), Vector2(bounds.size) * tr.x)
	if not bounds.has_area() or mapped.position.x < 1 or mapped.position.y < 1 or mapped.end.x > 255 or mapped.end.y > 219:
		tr = Vector3(1, 0, 0)
	var transforms: Array = _northeast_transforms.get(clip, [])
	transforms.append(tr)
	_northeast_transforms[clip] = transforms
	var corrected := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var tile: Image = source.duplicate() as Image
	if not is_equal_approx(tr.x, 1.0):
		tile.resize(roundi(CELL.x * tr.x), roundi(CELL.y * tr.x), Image.INTERPOLATE_LANCZOS)
	corrected.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i(roundi(tr.y), roundi(tr.z)))
	return corrected

static func _atlas(moving: bool) -> Texture2D:
	var key: String = "walk" if moving else "idle"
	if _atlases.has(key):
		return _atlases[key] as Texture2D
	var diagonal_image: Image = _rgba(DIAGONAL)
	if diagonal_image == null or diagonal_image.get_size() != CELL * 8:
		return null
	var sheet := Image.create_empty(CELL.x * 8, CELL.y * 8, false, Image.FORMAT_RGBA8)
	var rear_row: int = ANGLED.find("back_left") + (4 if moving else 0)
	_northeast_transforms[clip_name("back_right", moving)] = []
	for row in range(FACES.size()):
		var face: String = FACES[row]
		for frame in range(8):
			var source: Image
			if face in ANGLED:
				var source_row: int = ANGLED.find(face) + (4 if moving else 0)
				source = diagonal_image.get_region(Rect2i(Vector2i(frame, source_row) * CELL, CELL))
			else:
				var path: String = CARDINAL_ROOT + "%s_%s_%02d.png" % [key, face, frame]
				source = _rgba(load(path) as Texture2D) if ResourceLoader.exists(path, "Texture2D") else null
			if source == null or source.get_size() != CELL:
				return null
			if face == "back_right":
				var reference: Image = diagonal_image.get_region(Rect2i(Vector2i(frame, rear_row) * CELL, CELL))
				source = _normalize_northeast(source, reference, clip_name(face, moving))
			var pose: Image = _crouched(source, WALK_DROPS[frame] if moving else IDLE_DROPS[frame])
			sheet.blit_rect(pose, Rect2i(Vector2i.ZERO, CELL), Vector2i(frame, row) * CELL)
	var atlas: Texture2D = ImageTexture.create_from_image(sheet)
	_atlases[key] = atlas
	return atlas

static func install(frames: SpriteFrames) -> bool:
	if frames == null:
		return false
	if bool(frames.get_meta("sneak_body_v1", false)):
		return true
	var idle: Texture2D = _atlas(false)
	var walk: Texture2D = _atlas(true)
	if idle == null or walk == null:
		return false
	for moving: bool in [false, true]:
		for row in range(FACES.size()):
			var name: String = clip_name(FACES[row], moving)
			if frames.has_animation(name):
				frames.remove_animation(name)
			frames.add_animation(name)
			if frames.has_method("set_animation_loop_mode"):
				frames.call("set_animation_loop_mode", name, 1)
			else:
				frames.set_animation_loop(name, true)
			frames.set_animation_speed(name, 10.0 if moving else 4.0)
			for col in range(8):
				var tile := AtlasTexture.new()
				tile.atlas = walk if moving else idle
				tile.region = Rect2(Vector2i(col, row) * CELL, CELL)
				tile.filter_clip = true
				frames.add_frame(name, tile)
	frames.set_meta("sneak_body_v1", true)
	return true

static func play(body: AnimatedSprite2D, face: String, moving: bool, speed: float) -> void:
	if body==null or body.sprite_frames==null:
		return
	var requested: String = clip_name(face, moving)
	var clip: String = FALLBACK.same_family(body.sprite_frames,requested,face)
	if clip.is_empty():
		clip=FALLBACK.same_family(body.sprite_frames,clip_name(face, false),face)
	if clip.is_empty():
		clip=FALLBACK.neutral(body.sprite_frames,face)
		# Emergency neutral is clean artwork; the explicit gate still hides equipment.
	FALLBACK.warn_once(body.sprite_frames,requested,clip)
	body.set_meta("sneak_fallback_active",true)
	if body.has_meta("sneak_gate_sync"):
		var sync: Callable = body.get_meta("sneak_gate_sync")
		sync.call()
	if clip.is_empty():
		return
	var current: String = str(body.animation)
	if current != clip:
		var carry_phase: bool = FALLBACK.valid(body.sprite_frames,current) and ((current.begins_with("sneak_walk_") and clip.begins_with("sneak_walk_")) or (current.begins_with("sneak_idle_") and clip.begins_with("sneak_idle_")))
		var frame: int = body.frame
		var progress: float = body.frame_progress
		body.play(clip)
		if carry_phase:
			body.set_frame_and_progress(clampi(frame, 0, body.sprite_frames.get_frame_count(clip)-1), progress)
	elif not body.is_playing():
		var frame: int = body.frame
		var progress: float = body.frame_progress
		body.play(clip)
		body.set_frame_and_progress(frame, progress)
	# A missing crouch-walk row must not accelerate its stationary fallback.
	body.speed_scale = clampf(speed / 84.0, 0.10, 1.35) if clip.begins_with("sneak_walk_") and moving else 1.0

# Only weapon presentation layers are suppressed. Save the original parent
# modulation, not equipment or self_modulate (owned by cosmetic renderers).
# Includes the prestige layer even when reparented under the bow mask.
static func attach_weapon_gate(body: AnimatedSprite2D) -> void:
	var layers: Array[CanvasItem] = []
	var actor: Node = body.get_parent()
	for layer_name in LAYERS:
		var node: CanvasItem = actor.find_child(layer_name, true, false) as CanvasItem
		if node != null:
			layers.append(node)
	var previous: Dictionary = {}
	var sync: Callable = func() -> void:
		var hidden: bool = is_clip(str(body.animation)) or bool(body.get_meta("sneak_fallback_active",false))
		for layer: CanvasItem in layers:
			if not is_instance_valid(layer):
				continue
			if hidden:
				if not previous.has(layer):
					previous[layer] = layer.modulate.a
				layer.modulate.a = 0.0
			elif previous.has(layer):
				layer.modulate.a = float(previous[layer])
				previous.erase(layer)
	body.set_meta("sneak_gate_sync",sync)
	body.animation_changed.connect(sync)
	sync.call()

static func leave(body: AnimatedSprite2D) -> void:
	if body==null or not bool(body.get_meta("sneak_fallback_active",false)):
		return
	body.set_meta("sneak_fallback_active",false)
	if body.has_meta("sneak_gate_sync"):
		var sync: Callable = body.get_meta("sneak_gate_sync")
		sync.call()
