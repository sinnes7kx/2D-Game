@tool
extends RefCounted
## Optional lossless painted atlas; absence is safe for source-only checkout.
const ATLAS_PATH = "res://assets/enemies/warden_v352/warden_atlas.png"
const CELL = 256
static var cached: Texture2D
static var attempted: bool = false
const GREATBLADE_ROOT: String = "res://assets/enemies/warden_v352/greatblade/"
static var variant_cache: Dictionary = {}

static func texture(role: int = 0) -> Texture2D:
	if role==3:
		var variant: Texture2D=_variant_texture(GREATBLADE_ROOT+"warden_atlas.png",Vector2(1024,1024))
		if variant!=null:
			return variant
	if not attempted:
		attempted = true
		if ResourceLoader.exists(ATLAS_PATH, "Texture2D"):
			cached = load(ATLAS_PATH) as Texture2D
		if cached != null and cached.get_size() != Vector2(1024, 1024):
			cached = null
	return cached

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
static var action_cache: Dictionary = {}

static func action_texture(action: String,role: int=0) -> Texture2D:
	if not ACTION_FILES.has(action):
		return null
	if role==3 and _variant_texture(GREATBLADE_ROOT+"warden_atlas.png",Vector2(1024,1024))!=null:
		# Never swap to a shield knight mid-attack when a variant sheet is missing.
		return _variant_texture(GREATBLADE_ROOT+str(ACTION_FILES[action]),Vector2(2048,1024))
	if not action_cache.has(action):
		var path: String = ACTION_ROOT + str(ACTION_FILES[action])
		var atlas: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
		if atlas != null and atlas.get_size() != Vector2(2048,1024):
			atlas = null
		action_cache[action] = atlas
	return action_cache[action] as Texture2D

static func action_region(facing: Vector2, frame: int) -> Rect2:
	return Rect2(clampi(frame,0,7)*CELL,direction_row(facing)*CELL,CELL,CELL)

static func phase_frame(progress: float, first: int, last: int) -> int:
	return clampi(first+floori(clampf(progress,0.0,0.99999)*float(last-first+1)),first,last)

# Eight frames: lift the shield, hold it through the active window, lower.
# The displayed defense no longer passes through the exposed final pose
# while the contact window still grants a block.
static func defense_frame(age: float,duration: float) -> int:
	var progress: float=clampf(age/maxf(0.01,duration),0.0,1.0)
	if progress<0.30:
		return phase_frame(progress/0.30,0,2)
	if progress<0.78:
		return phase_frame((progress-0.30)/0.48,3,5)
	return phase_frame((progress-0.78)/0.22,6,7)

static func missing_atlases() -> PackedStringArray:
	var missing:=PackedStringArray()
	if texture()==null:
		missing.append(ATLAS_PATH)
	for action in ACTION_FILES:
		if action_texture(str(action))==null:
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
