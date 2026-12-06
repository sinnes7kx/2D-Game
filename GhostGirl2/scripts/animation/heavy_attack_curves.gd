extends RefCounted
## Shared presentation-only weapon curves, independent of body assets.

static func family(clip: String) -> String:
	for style in ["axe","maul","scythe","halberd"]:
		if clip.begins_with("attack_"+style+"_") or (style=="maul" and clip.begins_with("attack_ashglass_maul_")):
			return style
	return ""

static func angles(style: String, heavy: bool) -> Array[float]:
	var result: Array[float] = []
	match style:
		"axe":
			result.assign([-0.9,-1.45,-1.65,-0.65,0.12,0.92,0.48,-0.5])
			if heavy:
				result.assign([-0.9,-1.65,-2.05,-1.35,0.0,1.05,0.82,-0.5])
		"maul":
			result.assign([-0.75,-1.15,-1.48,-1.0,0.0,0.45,0.25,-0.4])
			if heavy:
				result.assign([-0.75,-1.45,-1.85,-1.65,0.0,0.35,0.18,-0.4])
		"scythe":
			result.assign([-1.0,-1.35,-1.25,-0.45,0.0,1.15,1.4,-0.55])
			if heavy:
				result.assign([-1.0,-1.55,-1.8,-0.95,0.0,1.4,1.65,-0.55])
		"halberd":
			result.assign([-0.55,-0.95,-1.12,-0.42,0.0,0.65,0.38,-0.35])
			if heavy:
				result.assign([-0.55,-1.2,-1.65,-0.85,0.0,0.85,0.55,-0.35])
	return result

static func diagonal_angles(clip: String) -> Array[float]:
	if clip.contains("_air_"):
		return []
	var style: String = family(clip)
	if style.is_empty():
		return []
	return angles(style,clip.contains("_heavy_"))

# Weighted elapsed display phase. Commit earlier while retaining the
# existing impact beat and action duration.
static func southern(clip: String) -> bool:
	return clip.ends_with("_front") or clip.ends_with("_front_left") or clip.ends_with("_front_right")

static func southern_heavy(clip: String) -> bool:
	return southern(clip) and clip.contains("_heavy_") and not clip.contains("_air_") and family(clip) in ["axe","maul","scythe","halberd"]

static func southern_air_sword(clip: String) -> bool:
	return southern(clip) and clip.begins_with("attack_sword_modular_") and clip.contains("_heavy_air_")

static func forward_arc(clip: String) -> bool:
	return southern_heavy(clip) or southern_air_sword(clip)

static func swing_angle(style: String, phase: float, impact: float) -> float:
	var p: float = clampf(phase,0.0,1.0)
	var hit: float = clampf(impact,0.30,0.58)
	var wind: float = -1.65
	var follow: float = 1.22
	match style:
		"maul":
			wind = -1.48
			follow = 0.88
		"scythe":
			wind = -1.90
			follow = 1.52
		"halberd":
			wind = -1.52
			follow = 1.10
		"blade":
			wind = -1.60
			follow = 1.30
	if p < 0.12:
		return lerpf(-0.88,wind,p/0.12)
	if p < hit:
		return lerpf(wind,0.0,(p-0.12)/(hit-0.12))
	if p < hit+0.12:
		return lerpf(0.0,follow,(p-hit)/0.12)
	if p < 0.72:
		return follow
	return lerpf(follow,-0.65,smoothstep(0.72,1.0,p))

static func swing_blend(phase: float) -> float:
	return smoothstep(0.0,0.09,phase)*(1.0-smoothstep(0.78,1.0,phase))
