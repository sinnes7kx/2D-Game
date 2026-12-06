extends RefCounted

const WARDEN_ART := preload("res://scripts/combat/warden_art_v352.gd")
const ROOT := "res://assets/enemies/catacomb_variants/"
const ACTIONS: Array[String] = ["idle", "walk", "windup", "attack", "recover", "hit", "death"]
const WALK_CADENCE := {"pilgrim": 9.0, "jailer": 6.5, "bellbound": 11.0}
const ATTACK_HOLD := 0.22
static var cached: Dictionary = {}

static func sheet(look: String, action: String) -> Texture2D:
	var path: String = ROOT + look + "/" + action + ".png"
	if not cached.has(path):
		var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
		cached[path] = texture if texture!=null and texture.get_size()==Vector2(2048,1024) else null
	return cached[path] as Texture2D

static func crop(look: String, facing: Vector2) -> Texture2D:
	var texture: Texture2D = sheet(look, "idle")
	if texture == null:
		return null
	var region := AtlasTexture.new()
	region.atlas = texture
	region.region = WARDEN_ART.action_region(facing, 0)
	region.filter_clip = true
	return region

static func walk_frame(look: String, time: float) -> int:
	return floori(walk_position(look, time))

static func walk_position(look: String, time: float) -> float:
	return fposmod(time * float(WALK_CADENCE.get(look, 8.0)), 8.0)

static func phase_frame(remaining: float, duration: float) -> int:
	return WARDEN_ART.phase_frame(1.0 - remaining / maxf(duration, 0.01), 0, 7)
