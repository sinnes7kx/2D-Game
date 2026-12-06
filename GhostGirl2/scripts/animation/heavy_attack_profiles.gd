extends RefCounted
## Drawing-only profiles for normal, source-qualified cardinal attacks.
const MELEE = preload("res://scripts/cardinal_melee_frames_v298.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")

const CURVES = preload("res://scripts/animation/heavy_attack_curves.gd")
const MOTION = preload("res://scripts/gentle_weapon_motion_v191.gd")
const DIAGONAL = preload("res://scripts/ghost_diagonal_art_v247.gd")

static func family(clip: String) -> String:
	return CURVES.family(clip)

static func angles(style: String, heavy: bool) -> Array[float]:
	return CURVES.angles(style,heavy)

static func apply(body: AnimatedSprite2D, clip: String, frame: int, span: PackedVector2Array) -> PackedVector2Array:
	if body==null or span.size()!=2:
		return span
	if CURVES.forward_arc(clip) and body.animation==StringName(clip) and body.frame==frame:
		var diagonal: String = DIAGONAL.diagonal_name(clip)
		var qualified: bool = MELEE.sample_for(body,clip,frame)!=-2 or (not diagonal.is_empty() and DIAGONAL.is_modular_combat_v294(clip) and not DIAGONAL.has_guided_pose(clip))
		if qualified:
			var actor: Node = body.get_parent()
			var heading: Vector2 = Vector2.DOWN if diagonal.is_empty() else DIAGONAL.heading_v294(diagonal)
			var style: String = "blade" if CURVES.southern_air_sword(clip) else CURVES.family(clip)
			var impact: float = 0.46
			if actor!=null:
				var aim: Variant = actor.get("jump_strike_direction" if CURVES.southern_air_sword(clip) else "attack_direction")
				if aim is Vector2 and aim.y>0.1:
					heading = body.to_local(body.global_position+aim).normalized()
				var threshold: Variant = actor.get("attack_hit_threshold")
				if not CURVES.southern_air_sword(clip) and threshold is float:
					impact=1.0-float(threshold)
			var phase: float = MOTION.phase_of(body)
			var turn: float = CURVES.swing_angle(style,phase,impact)*(-1.0 if heading.x< -0.1 else 1.0)
			var original: Vector2 = span[1]-span[0]
			var axis: float = lerp_angle(original.angle(),heading.angle()+turn,CURVES.swing_blend(phase))
			return PackedVector2Array([span[0],span[0]+Vector2.from_angle(axis)*original.length()])
	if clip.contains("_air_"):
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
