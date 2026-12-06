@tool
extends RefCounted
## One shared, baked eight-frame atlas; no per-frame texture generation.
const ATLAS_PATH: String = "res://assets/world/wildlife/hare_motion.png"
static var TEXTURE: Texture2D = load(ATLAS_PATH) as Texture2D if ResourceLoader.exists(ATLAS_PATH,"Texture2D") else null
const LEGACY: Texture2D = preload("res://assets/world/wildlife/woodland_poses.webp")
const LEGACY_REGION: Rect2 = Rect2(0,48,48,48)
const FRAMES: int = 8
const CELL: int = 64
const WORLD_SIZE: float = 43.52
const FOOT_Y: float = 58.0
const CENTER_Y: float = (FOOT_Y - CELL * 0.5) * WORLD_SIZE / CELL
enum Pose { REST, ALERT, FORAGE, HOP, RUN, CARRY, AIR }

static func valid_atlas(texture: Texture2D) -> bool:
	return texture!=null and texture.get_size()==Vector2(FRAMES*CELL,(Pose.AIR+1)*CELL)

static func frame_region(pose: int, frame: int) -> Rect2:
	return Rect2(posmod(frame, FRAMES) * CELL, clampi(pose, 0, Pose.AIR) * CELL, CELL, CELL)

static func rate(pose: int, speed: float) -> float:
	match pose:
		Pose.REST: return 5.0
		Pose.ALERT: return 16.0
		Pose.FORAGE: return 8.0
		Pose.HOP: return clampf(speed * 0.25, 7.0, 14.0)
		Pose.RUN: return clampf(speed * 0.16, 16.0, 24.0)
		Pose.CARRY: return 5.0
		_: return 10.0

static func ground_pose(speed: float, fleeing: bool, foraging: bool, alerted: bool) -> int:
	if speed > 1.5:
		return Pose.RUN if fleeing and speed >= 48.0 else Pose.HOP
	if alerted or fleeing:
		return Pose.ALERT
	return Pose.FORAGE if foraging else Pose.REST

static func next_phase(phase: float, delta: float, pose: int, speed: float) -> float:
	return fposmod(phase + maxf(delta, 0.0) * rate(pose, speed), float(FRAMES))
