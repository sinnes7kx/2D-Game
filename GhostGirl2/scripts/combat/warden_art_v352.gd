@tool
extends RefCounted
## Optional lossless painted atlas; absence is safe for source-only checkout.
const ATLAS_PATH = "res://assets/enemies/warden_v352/warden_atlas.png"
const CELL = 256
static var cached: Texture2D
static var attempted: bool = false

static func texture() -> Texture2D:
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

static func crop(facing: Vector2) -> Texture2D:
	var atlas: Texture2D = texture()
	if atlas == null:
		return null
	var region := AtlasTexture.new()
	region.atlas = atlas
	region.region = pose(facing, false, false, 0.0)
	region.filter_clip = true
	return region
