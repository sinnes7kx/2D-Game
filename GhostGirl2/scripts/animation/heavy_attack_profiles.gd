extends RefCounted
## Drawing-only profiles for normal, source-qualified cardinal attacks.
const MELEE = preload("res://scripts/cardinal_melee_frames_v298.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")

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

static func apply(body: AnimatedSprite2D, clip: String, frame: int, span: PackedVector2Array) -> PackedVector2Array:
	if body==null or span.size()!=2 or clip.contains("_air_"):
		return span
	var style: String = family(clip)
	if style.is_empty() or MELEE.sample_for(body,clip,frame)==-2:
		return span
	# Keep measured carry endpoints and hidden wrists. The existing two-hand
	# fit runs AFTER this profile and can constrain the shaft.
	if frame<=0 or frame>=7:
		return span
	var face: String = MELEE.face_for(clip)
	var curve: Array[float] = angles(style,clip.contains("_heavy_"))
	var angle: float = curve[frame]
	# Interpolate only the shaft angle, never the discrete body wrist.
	if frame<6 and body.frame==frame:
		angle=lerpf(angle,curve[frame+1],clampf(body.frame_progress,0.0,1.0))
	var axis: Vector2 = HAND.direction(face).rotated(angle*(-1.0 if face=="left" else 1.0))
	return PackedVector2Array([span[0],span[0]+axis*span[0].distance_to(span[1])])
