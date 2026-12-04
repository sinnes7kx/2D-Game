@tool
extends RefCounted
## Optional lossless painted atlas; absence is safe for source-only checkout.
const ATLAS_PATH = "res://assets/enemies/warden_v352/warden_atlas.png"
const CELL = 256
const GREATBLADE_ROOT: String = "res://assets/enemies/warden_v352/greatblade/"
const PIKE_ROOT: String = "res://assets/enemies/warden_v352/pike/"
const BUNDLED_SHIELD_ROOT: String = "res://assets/enemies/warden_v352/bundled_shield/"
const BUNDLED_GREATBLADE_ROOT: String = "res://assets/enemies/warden_v352/bundled_greatblade/"
static var variant_cache: Dictionary = {}

static func _art_root_for_role(role: int) -> String:
	if role == 4:
		return PIKE_ROOT
	if role == 3:
		if _variant_texture(GREATBLADE_ROOT + "warden_atlas.png", Vector2(1024, 1024)) != null:
			return GREATBLADE_ROOT
		if _variant_texture(BUNDLED_GREATBLADE_ROOT + "warden_atlas.png", Vector2(1024, 1024)) != null:
			return BUNDLED_GREATBLADE_ROOT
	if _variant_texture(ATLAS_PATH, Vector2(1024, 1024)) != null:
		return ACTION_ROOT
	return BUNDLED_SHIELD_ROOT

static func texture(role: int = 0) -> Texture2D:
	return _variant_texture(_art_root_for_role(role) + "warden_atlas.png", Vector2(1024, 1024))

static func direction_row(facing: Vector2) -> int:
	if absf(facing.x) > absf(facing.y):
		return 1 if facing.x > 0.0 else 3
	return 0 if facing.y >= 0.0 else 2

static func pose(facing: Vector2, moving: bool, guard: bool, seconds: float) -> Rect2:
	var column: int = 3 if guard else (1 + posmod(floori(seconds * 5.0), 2) if moving else 0)
	return Rect2(column * CELL, direction_row(facing) * CELL, CELL, CELL)

static func crop(facing: Vector2,role: int=0) -> Texture2D:
	var atlas: Texture2D=texture(role)
	if atlas == null:
		return null
	var region := AtlasTexture.new()
	region.atlas = atlas
	region.region = pose(facing, false, false, 0.0)
	region.filter_clip = true
	return region

# The action atlases use 8 columns and 4 cardinal rows; the old atlas remains
# the safe locomotion/guard fallback for source-only installations.
const ACTION_ROOT: String = "res://assets/enemies/warden_v352/"
const ACTION_FILES = {"slash":"warden_slash_8.png","evade":"warden_evade_8.png","death":"warden_death_8.png","guard":"warden_guard_8.png","hit":"warden_hit_8.png","walk":"warden_walk_8.png","idle":"warden_idle_8.png"}
static func action_texture(action: String, role: int = 0) -> Texture2D:
	if not ACTION_FILES.has(action):
		return null
	var art_root := _art_root_for_role(role)
	var filename: String = ACTION_FILES[action]
	var atlas := _variant_texture(art_root + filename, Vector2(2048, 1024))
	if atlas == null and action == "death":
		if art_root == GREATBLADE_ROOT:
			return _variant_texture(BUNDLED_GREATBLADE_ROOT + filename, Vector2(2048, 1024))
		if art_root == ACTION_ROOT:
			var bundled_root := BUNDLED_GREATBLADE_ROOT if role == 3 else BUNDLED_SHIELD_ROOT
			return _variant_texture(bundled_root + filename, Vector2(2048, 1024))
	return atlas

static func action_region(facing: Vector2, frame: int) -> Rect2:
	return Rect2(clampi(frame,0,7)*CELL,direction_row(facing)*CELL,CELL,CELL)

static func phase_position(progress: float, first: int, last: int) -> float:
	return minf(float(last), float(first) + clampf(progress, 0.0, 1.0) * float(last - first + 1))

static func phase_frame(progress: float, first: int, last: int) -> int:
	return floori(phase_position(progress, first, last))

static func midpoint_texture(atlas: Texture2D) -> Texture2D:
	var path := atlas.resource_path
	if not path.ends_with(".png"):
		return null
	return _variant_texture(path.get_basename() + "_mid.png", Vector2(2048, 1024))

static func texture_at_position(atlas: Texture2D, frame: float) -> Texture2D:
	if fposmod(frame, 1.0) >= 0.5:
		var midpoint := midpoint_texture(atlas)
		if midpoint != null:
			return midpoint
	return atlas

# Raising, active defense and lowering keep separate pose ranges. A midpoint
# can smooth a motion inside each range without showing the next phase early.
static func defense_position(age: float, duration: float) -> float:
	var progress: float = clampf(age / maxf(0.01, duration), 0.0, 1.0)
	if progress < 0.30:
		return phase_position(progress / 0.30, 0, 2)
	if progress < 0.78:
		return phase_position((progress - 0.30) / 0.48, 3, 5)
	return phase_position((progress - 0.78) / 0.22, 6, 7)

static func defense_frame(age: float, duration: float) -> int:
	return floori(defense_position(age, duration))

static func missing_atlases() -> PackedStringArray:
	var missing:=PackedStringArray()
	if _variant_texture(ATLAS_PATH, Vector2(1024, 1024)) == null:
		missing.append(ATLAS_PATH)
	for action in ACTION_FILES:
		if _variant_texture(ACTION_ROOT + str(ACTION_FILES[action]), Vector2(2048, 1024)) == null:
			missing.append(ACTION_ROOT+str(ACTION_FILES[action]))
	return missing

static func _variant_texture(path: String,expected: Vector2) -> Texture2D:
	if not variant_cache.has(path):
		var result: Texture2D=load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
		if result!=null and result.get_size()!=expected:
			result=null
		variant_cache[path]=result
	return variant_cache[path] as Texture2D

static func missing_greatblade_atlases() -> PackedStringArray:
	var missing:=PackedStringArray()
	if _variant_texture(GREATBLADE_ROOT+"warden_atlas.png",Vector2(1024,1024))==null:
		missing.append(GREATBLADE_ROOT+"warden_atlas.png")
	for action in ACTION_FILES:
		var path: String=GREATBLADE_ROOT+str(ACTION_FILES[action])
		if _variant_texture(path,Vector2(2048,1024))==null:
			missing.append(path)
	return missing
