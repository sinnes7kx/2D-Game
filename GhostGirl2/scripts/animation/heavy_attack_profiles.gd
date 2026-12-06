extends RefCounted
## Drawing-only profiles for normal, source-qualified cardinal attacks.
const MELEE = preload("res://scripts/cardinal_melee_frames_v298.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")

const CURVES = preload("res://scripts/animation/heavy_attack_curves.gd")

static func family(clip: String) -> String:
	return CURVES.family(clip)

static func angles(style: String, heavy: bool) -> Array[float]:
	return CURVES.angles(style,heavy)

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
