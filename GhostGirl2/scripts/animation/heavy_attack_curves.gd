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
