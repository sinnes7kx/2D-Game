extends RefCounted
## Presentation uses real displacement, never requested velocity.
const STOP_SPEED: float = 6.0
const MOTION = preload("res://scripts/gentle_weapon_motion_v191.gd")
const DISTANCE_DRIVEN: String = "distance_driven_gait"
const GAIT_PHASE: String = "distance_gait_phase"
const GAIT_CLIP: String = "distance_gait_clip"
const GAIT_SIGN: String = "distance_gait_sign"
const FACES = preload("res://scripts/animation/animation_fallback.gd")
const DIR = preload("res://scripts/direction_controller_v245.gd")
const REVERSE_ENTER: float = -0.35
const REVERSE_EXIT: float = -0.15

static func actual_speed(displacement: Vector2, delta: float) -> float:
	if not displacement.is_finite() or not is_finite(delta) or delta <= 0.0:
		return 0.0
	return displacement.length() / delta

static func moving(speed: float) -> bool:
	return is_finite(speed) and speed > STOP_SPEED

static func walk_rate(speed: float, reference_speed: float) -> float:
	if not moving(speed) or not is_finite(reference_speed) or reference_speed <= 0.0:
		return 0.0
	return clampf(speed / reference_speed, 0.10, 1.55)

# Eight-pose reference: alternating support beats at frames 0 and 4.
# Weighted phase boundaries, rather than a separate footstep timer.
static func crossed_contacts(phase: float, advance: float, second_contact: float) -> int:
	if not is_finite(phase) or not is_finite(advance) or not is_finite(second_contact) or advance <= 0.0 or second_contact <= 0.0 or second_contact >= 1.0:
		return 0
	var start: float = fposmod(phase,1.0)
	var end: float = start+advance
	# Sprite frame progress is stored at finite precision. Treat both ends
	# consistently at a contact boundary so a rounded pose cannot retrigger it.
	const EPSILON: float = 0.0000001
	return floori(end+EPSILON)-floori(start+EPSILON)+floori(end-second_contact+EPSILON)-floori(start-second_contact+EPSILON)

# Count arrivals at one weighted beat in either playback direction.
# A reversal must not re-emit the contact being departed.
static func crossed_beat(phase: float, advance: float, beat: float) -> int:
	if not is_finite(phase) or not is_finite(advance) or not is_finite(beat) or is_zero_approx(advance) or beat<0.0 or beat>=1.0:
		return 0
	const EPSILON: float = 0.0000001
	var start: float = fposmod(phase,1.0)-beat
	var end: float = start+advance
	if advance>0.0:
		return maxi(0,floori(end+EPSILON)-floori(start+EPSILON))
	return maxi(0,ceili(start-EPSILON)-ceili(end-EPSILON))

static func travel_sign(displacement: Vector2, visual_heading: Vector2, previous: int=1) -> int:
	if not displacement.is_finite() or not visual_heading.is_finite() or displacement.is_zero_approx() or visual_heading.is_zero_approx():
		return -1 if previous<0 else 1
	var alignment: float = displacement.normalized().dot(visual_heading.normalized())
	var threshold: float = REVERSE_EXIT if previous<0 else REVERSE_ENTER
	return -1 if alignment<threshold else 1

# Use the actual resolved artwork direction, including cardinal fallbacks,
# not the independent logical targeting heading.
static func clip_heading(clip: String) -> Vector2:
	var index: int = DIR.NAMES.find(FACES.face_of(clip))
	return DIR.heading(index) if index>=0 else Vector2.ZERO

static func distance_advance(distance: float, cycle_seconds: float, reference_speed: float) -> float:
	if not is_finite(distance) or not is_finite(cycle_seconds) or not is_finite(reference_speed) or distance <= 0.0 or cycle_seconds <= 0.0 or reference_speed <= 0.0:
		return 0.0
	return distance/(cycle_seconds*reference_speed)

static func is_eight_pose_gait(body: AnimatedSprite2D) -> bool:
	if body==null or body.sprite_frames==null:
		return false
	var frames: SpriteFrames = body.sprite_frames
	var clip: String = str(body.animation)
	return MOTION.is_walk_clip(clip) and frames.has_animation(clip) and frames.get_animation_loop(clip) and frames.get_frame_count(clip)==8

# The ordinary walking controller owns these eight-pose cycles. No extra
# frames, body transforms, weapon interpolation or attack clocks are altered.
# Returns -1 for a legacy/non-walk clip; callers retain their old fallback.
static func drive_gait(body: AnimatedSprite2D, distance: float, reference_speed: float, displacement: Vector2=Vector2.ZERO) -> int:
	if not is_eight_pose_gait(body):
		release_gait(body)
		return -1
	var frames: SpriteFrames = body.sprite_frames
	var clip: String = str(body.animation)
	var fps: float = frames.get_animation_speed(clip)
	if not is_finite(fps) or fps<=0.0:
		release_gait(body)
		return -1
	var weight: float = 0.0
	var half_weight: float = 0.0
	var first_end: float = 0.0
	var fifth_end: float = 0.0
	for i in range(8):
		var duration: float = frames.get_frame_duration(clip,i)
		if not is_finite(duration) or duration<=0.0:
			release_gait(body)
			return -1
		weight+=duration
		if i<4:
			half_weight+=duration
		if i==0:
			first_end=weight
		if i==4:
			fifth_end=weight
	# Keep the authoritative distance phase in double precision rather than
	# reconstructing it from the engine\'s quantized frame_progress each tick.
	# Reuse it across directional turns in the same gait family only.
	var previous_clip: String = str(body.get_meta(GAIT_CLIP,""))
	var phase: float = MOTION.phase_of(body)
	if bool(body.get_meta(DISTANCE_DRIVEN,false)) and (previous_clip==clip or MOTION.same_locomotion_family(previous_clip,clip)):
		phase=float(body.get_meta(GAIT_PHASE,phase))
	var previous_sign: int = int(body.get_meta(GAIT_SIGN,1)) if previous_clip==clip else 1
	var sign_value: int = travel_sign(displacement,clip_heading(clip),previous_sign)
	var advance: float = distance_advance(distance,weight/fps,reference_speed)*float(sign_value)
	# Support poses 0 and 4 are entered at their first weighted boundary
	# when playing forward, and at their opposite boundary in reverse.
	var contacts: int = crossed_contacts(phase,advance,half_weight/weight) if sign_value>0 else crossed_beat(phase,advance,first_end/weight)+crossed_beat(phase,advance,fifth_end/weight)
	var next_phase: float = fposmod(phase+advance,1.0)
	body.set_meta(DISTANCE_DRIVEN,true)
	body.set_meta(GAIT_PHASE,next_phase)
	body.set_meta(GAIT_CLIP,clip)
	body.set_meta(GAIT_SIGN,sign_value)
	body.speed_scale=0.0
	MOTION.seek_phase(body,next_phase)
	return contacts

# Restore automatic playback only for a clip previously owned by the gait
# driver. Called at locomotion/action selection, not during a blocked menu.
static func release_gait(body: AnimatedSprite2D) -> void:
	if body!=null and bool(body.get_meta(DISTANCE_DRIVEN,false)):
		body.remove_meta(DISTANCE_DRIVEN)
		body.remove_meta(GAIT_PHASE)
		body.remove_meta(GAIT_CLIP)
		body.remove_meta(GAIT_SIGN)
		body.speed_scale=1.0
