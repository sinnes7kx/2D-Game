extends RefCounted
## Presentation only: one entry point for selecting body clips and applying
## their timing. Combat clocks, input and weapon hit logic remain in player.
const ART = preload("res://scripts/ghost_diagonal_art_v247.gd")
const SKIN = preload("res://scripts/rose_nocturne_skin_v246.gd")
const MOTION = preload("res://scripts/gentle_weapon_motion_v191.gd")
const CARRY = preload("res://scripts/cardinal_paired_carry_v296.gd")
const SOUTH_MELEE = preload("res://scripts/cardinal_melee_frames_v298.gd")

const FALLBACK = preload("res://scripts/animation/animation_fallback.gd")
const MOTION_FPS: float = 20.0
const EMERGENCY_ACTION: String = "presentation_emergency_action"
const ACTION_SERIAL: String = "presentation_action_serial"
const COMMITTED_DURATION: String = "committed_melee_pose_duration"

# Run once after all body installers, before building weighted phase tables.
# Walking uses a genuine 20 samples/second baseline on eight-frame loops;
# keep relative gait accents. Timed attacks keep their previous per-pose
# seconds and combat clocks. Longer or incomplete walk rows are not padded,
# truncated, or silently accelerated. Stealth/idle/guard remain deliberate.
static func install_motion_standard(frames: SpriteFrames) -> Dictionary:
	var report: Dictionary = {"walk_eight": 0, "walk_other": 0, "attacks": 0, "short": PackedStringArray()}
	if frames==null:
		return report
	for value in frames.get_animation_names():
		var clip: String = str(value)
		var walk: bool = not clip.begins_with("sneak_") and (clip.begins_with("walk_") or clip.contains("_walk_")) and frames.get_animation_loop(clip)
		var attack: bool = clip.begins_with("attack_") or clip.begins_with("wand_cast_")
		if not walk and not attack:
			continue
		var count: int = frames.get_frame_count(clip)
		if not FALLBACK.valid(frames,clip):
			continue
		if count<8:
			var short: PackedStringArray = report["short"]
			short.append(clip)
			report["short"] = short
		var speed: float = frames.get_animation_speed(clip)
		if speed<=0.0:
			continue
		var scale: float = MOTION_FPS/speed
		if walk and count==8:
			var sum: float = 0.0
			for i in range(count):
				sum+=frames.get_frame_duration(clip,i)
			scale=float(count)/maxf(0.001,sum)
			report["walk_eight"]+=1
		elif walk:
			report["walk_other"]+=1
		else:
			report["attacks"]+=1
		# Godot's frame durations are relative weights, not seconds.
		if not is_equal_approx(scale,1.0):
			for i in range(count):
				frames.set_frame(clip,i,frames.get_frame_texture(clip,i),frames.get_frame_duration(clip,i)*scale)
		if not is_equal_approx(speed,MOTION_FPS):
			frames.set_animation_speed(clip,MOTION_FPS)
	return report

static func has_clip(frames: SpriteFrames, clip: String) -> bool:
	return FALLBACK.valid(frames,clip)

static func locomotion_clip(requested: String,eight: String,cardinal: String,armed: bool,frames: SpriteFrames) -> String:
	var selected: String = _preferred_locomotion(requested,eight,cardinal,armed,frames)
	if has_clip(frames,selected):
		return selected
	var safe: String = FALLBACK.same_family(frames,requested,eight)
	FALLBACK.warn_once(frames,requested,safe)
	return safe if not safe.is_empty() else requested

static func _preferred_locomotion(requested: String,eight: String,cardinal: String,armed: bool,frames: SpriteFrames) -> String:
	if requested.begins_with("throw_empty_"):
		var empty: String = requested.trim_prefix("throw_empty_")
		var diagonal: String = ART.resolve(empty,eight,cardinal,false,frames)
		return diagonal if diagonal!=empty else requested
	if armed:
		return ART.armed_clip(requested,eight,cardinal,frames)
	if SKIN.current()==SKIN.NOCTURNE:
		var skin_clip: String = SKIN.resolve(requested,eight,cardinal,false,frames)
		if skin_clip!=requested and has_clip(frames,skin_clip):
			return skin_clip
		# Missing alternate skin rows fall back to the original angled art.
	return ART.resolve(requested,eight,cardinal,false,frames)

static func gesture_clip(action: String,fallback: String,eight: String,cardinal: String,walk_prefix: String,armed: bool,thrown: bool,frames: SpriteFrames) -> String:
	var selected: String = _preferred_gesture(action,fallback,eight,cardinal,walk_prefix,armed,thrown,frames)
	if has_clip(frames,selected):
		return selected
	var safe: String = FALLBACK.same_family(frames,fallback,eight)
	FALLBACK.warn_once(frames,fallback,safe)
	return safe if not safe.is_empty() else fallback

static func _preferred_gesture(action: String,fallback: String,eight: String,cardinal: String,walk_prefix: String,armed: bool,thrown: bool,frames: SpriteFrames) -> String:
	if thrown:
		var empty_gesture: String = "throw_empty_"+action+"_"+cardinal
		var safe: String = empty_gesture if CARRY.managed_gesture(frames,empty_gesture) else fallback
		return ART.action_clip(action,eight,safe,frames)
	if not armed and SKIN.current()!=SKIN.ORIGINAL:
		return fallback
	if armed:
		var safe: String = ART.armed_jump_carry(fallback,eight,cardinal,frames) if action=="jump" else fallback
		var gesture: String = walk_prefix.trim_suffix("walk_")+action+"_"+cardinal
		if CARRY.managed_gesture(frames,gesture):
			safe=gesture
		return ART.armed_action_clip(action,walk_prefix,eight,safe,frames)
	var gesture: String = ("clean_" if action=="dodge" else "")+action+"_"+cardinal
	var safe: String = gesture if CARRY.managed_gesture(frames,gesture) else fallback
	return ART.action_clip(action,eight,safe,frames)

static func action_clip(requested: String,eight: String,frames: SpriteFrames) -> String:
	var clip: String = ART.combat_clip_v294(requested,eight,frames)
	if frames!=null and eight in ART.DIRECTIONS and ART.bow_family(requested) and requested.begins_with("attack_"):
		var angled: String=retarget_request(requested,eight)
		var side: String=retarget_request(requested,ART.bow_side_face(eight))
		# Forged heavy bows have a measured staged diagonal wrist even before
		# bespoke painted rows exist. Do not send that hold back to a side body.
		if has_clip(frames,angled) and (not bool(frames.get_meta("v294_reused_"+angled,false)) or (requested.contains("forge_bow_heavy_") and ART.staged_ranged(angled))):
			return angled
		if has_clip(frames,side) and frames.get_frame_count(side)>=8:
			return side
	if has_clip(frames,clip) and bool(frames.get_meta("v330_light_pair_"+clip,false)):
		return clip
	# Grounded southern aliases made from dodge cells cannot express a real
	# melee swing. Use the genuine south attack and its matching weapon rig.
	# Never replace authored diagonal rows or change the eight-way combat aim.
	if frames!=null and ART.diagonal_name(clip) in ["front_left","front_right"] and bool(frames.get_meta("v294_reused_"+clip,false)) and not bool(frames.get_meta("authored_combat_"+clip,false)):
		var south: String = retarget_request(clip,"front")
		if not clip.contains("_air_") and (SOUTH_MELEE.face_for(south)=="front" or south in ["attack_sword_light_front","attack_sword_heavy_front"]) and has_clip(frames,south):
			return south
	if has_clip(frames,clip):
		return clip
	var safe: String = FALLBACK.same_family(frames,requested,eight)
	FALLBACK.warn_once(frames,requested,safe)
	return safe if not safe.is_empty() else requested

# Only suffixes actually present are rewritten. Never replace a weapon
# family substring or choose a direction merely because its name is similar.
static func retarget_request(current: String,cardinal: String) -> String:
	var suffix: String = ART.diagonal_name(current)
	if suffix.is_empty():
		suffix = ART.cardinal_for_clip(current,"")
	if suffix.is_empty():
		return current
	return current.trim_suffix(suffix)+cardinal

static func play_locomotion(body: AnimatedSprite2D,clip: String) -> void:
	if body==null:
		return
	release_committed_pose(body)
	body.set_meta(EMERGENCY_ACTION,false)
	if not has_clip(body.sprite_frames,clip):
		var requested: String = clip
		clip=FALLBACK.same_family(body.sprite_frames,clip)
		if clip.is_empty():
			clip=FALLBACK.locomotion_gait(body.sprite_frames,requested)
		if clip.is_empty():
			clip=FALLBACK.locomotion_idle(body.sprite_frames,requested)
		if clip.is_empty():
			clip=FALLBACK.neutral(body.sprite_frames,FALLBACK.face_of(requested))
		FALLBACK.warn_once(body.sprite_frames,requested,clip)
		if clip.is_empty():
			# Keep the last valid presentation rather than restarting an invalid clip.
			if has_clip(body.sprite_frames,str(body.animation)):
				body.pause()
			return
	if str(body.animation)==clip:
		# Recover paused looping locomotion, but never restart completed one-shots.
		if not body.is_playing() and body.sprite_frames.get_animation_loop(clip):
			resume_action(body,1.0)
		return
	var phase: float = MOTION.phase_of(body) if has_clip(body.sprite_frames,str(body.animation)) and MOTION.same_locomotion_family(str(body.animation),clip) else -1.0
	body.play(clip)
	if phase>=0.0:
		MOTION.seek_phase(body,phase)

# Return the exact custom playback rate for later hitstop/menu resume.
static func play_action(body: AnimatedSprite2D,requested: String,eight: String,cardinal: String,seconds: float,compatible_idle: String="") -> float:
	if body==null:
		return 1.0
	release_committed_pose(body)
	body.speed_scale=1.0
	var clip: String = action_clip(requested,eight,body.sprite_frames)
	if not has_clip(body.sprite_frames,clip):
		body.set_meta(EMERGENCY_ACTION,true)
		var idle: String = FALLBACK.same_family(body.sprite_frames,compatible_idle,eight)
		if idle.is_empty():
			idle = FALLBACK.neutral(body.sprite_frames,cardinal)
		FALLBACK.warn_once(body.sprite_frames,requested,idle)
		if not idle.is_empty():
			body.play(idle)
			body.pause()
		elif has_clip(body.sprite_frames,str(body.animation)):
			body.pause()
		return 1.0
	body.set_meta(EMERGENCY_ACTION,false)
	var rate: float = MOTION.playback_rate(body.sprite_frames,clip,seconds)
	# AnimatedSprite2D.play on the same clip may resume an old pose. A new
	# committed action must always start at its first authored frame.
	body.set_meta(ACTION_SERIAL,int(body.get_meta(ACTION_SERIAL,0))+1)
	body.play(clip,rate)
	body.set_frame_and_progress(0,0.0)
	return rate

# Ordinary committed melee uses the same elapsed clock for its visual pose
# and hit threshold. Other actions retain their presentation controllers.
static func sync_committed_pose(body: AnimatedSprite2D,remaining: float,duration: float) -> bool:
	if body==null or emergency_action(body) or not is_finite(remaining) or not is_finite(duration) or duration<=0.0:
		return false
	var clip: String=str(body.animation)
	if not clip.begins_with("attack_") or not has_clip(body.sprite_frames,clip):
		return false
	body.set_meta(COMMITTED_DURATION,duration)
	body.speed_scale=0.0
	MOTION.seek_phase(body,clampf(1.0-remaining/duration,0.0,1.0),false)
	return true

static func release_committed_pose(body: AnimatedSprite2D) -> void:
	if body!=null and body.has_meta(COMMITTED_DURATION):
		body.remove_meta(COMMITTED_DURATION)
		body.speed_scale=1.0

static func committed_frame_seconds(body: AnimatedSprite2D,frame: int) -> float:
	if body==null or not body.has_meta(COMMITTED_DURATION) or not has_clip(body.sprite_frames,str(body.animation)):
		return 0.0
	var frames: SpriteFrames=body.sprite_frames
	var count: int=frames.get_frame_count(body.animation)
	if frame<0 or frame>=count:
		return 0.0
	var weight: float=0.0
	for i in range(count):
		weight+=frames.get_frame_duration(body.animation,i)
	return float(body.get_meta(COMMITTED_DURATION))*frames.get_frame_duration(body.animation,frame)/maxf(0.001,weight)

static func emergency_action(body: AnimatedSprite2D) -> bool:
	return body != null and bool(body.get_meta(EMERGENCY_ACTION,false))

static func resume_action(body: AnimatedSprite2D,rate: float) -> void:
	if body==null or emergency_action(body) or not has_clip(body.sprite_frames,str(body.animation)):
		return
	var index: int = body.frame
	var progress: float = body.frame_progress
	body.play(body.animation,rate)
	body.set_frame_and_progress(index,progress)
	if body.has_meta(COMMITTED_DURATION):
		body.speed_scale=0.0

# Stable weighted phase for a held action, including a completed charge.
# A missing directional variant leaves the current pose undisturbed.
static func retarget_action(body: AnimatedSprite2D,cardinal: String,eight: String,seconds: float,previous_rate: float) -> float:
	if body==null or emergency_action(body) or not has_clip(body.sprite_frames,str(body.animation)):
		return previous_rate
	var requested: String = retarget_request(str(body.animation),cardinal)
	var resolved: String = action_clip(requested,eight,body.sprite_frames)
	if not has_clip(body.sprite_frames,resolved) or resolved==str(body.animation):
		return previous_rate
	var phase: float = MOTION.phase_of(body)
	var paused: bool = not body.is_playing()
	# Retargeting is the same committed action, not a new attack. Keep its
	# serial and manual clock; a different clip still breaks weapon trail joins.
	var rate: float = MOTION.playback_rate(body.sprite_frames,resolved,seconds)
	body.play(resolved,rate)
	MOTION.seek_phase(body,phase,false)
	body.speed_scale=0.0 if body.has_meta(COMMITTED_DURATION) else 1.0
	if paused:
		body.pause()
	return rate

# Bows reserve the first six authored beats for draw and the next for
# release. Clamp for shorter fallback clips; do not sample nonexistent cells.
static func bow_draw_frame(fraction: float,count: int) -> int:
	return mini(maxi(0,count-1),mini(5,floori(clampf(fraction,0.0,1.0)*5.0)))

static func apply_bow_draw(body: AnimatedSprite2D,fraction: float) -> void:
	if body==null or emergency_action(body) or not has_clip(body.sprite_frames,str(body.animation)):
		return
	body.set_frame_and_progress(bow_draw_frame(fraction,body.sprite_frames.get_frame_count(body.animation)),0.0)
	body.pause()

static func apply_bow_release(body: AnimatedSprite2D,rate: float) -> void:
	if body==null or emergency_action(body) or not has_clip(body.sprite_frames,str(body.animation)):
		return
	body.set_frame_and_progress(mini(6,body.sprite_frames.get_frame_count(body.animation)-1),0.0)
	resume_action(body,rate)


# An immediate diagonal light shot should not play its windup after the
# arrow has already left the bow. Start at the real release beat and give
# the remaining recovery poses the existing action window.
static func play_quick_bow_release(body: AnimatedSprite2D,seconds: float) -> float:
	if body==null or emergency_action(body) or not has_clip(body.sprite_frames,str(body.animation)):
		return 1.0
	var frames: SpriteFrames=body.sprite_frames
	var clip: String=str(body.animation)
	var count: int=frames.get_frame_count(clip)
	var start: int=mini(6,count-1)
	var weight: float=0.0
	for i in range(start,count):
		weight+=frames.get_frame_duration(clip,i)
	var rate: float=maxf(0.01,weight/maxf(0.01,frames.get_animation_speed(clip))/maxf(0.01,seconds))
	body.play(clip,rate)
	body.set_frame_and_progress(start,0.0)
	return rate
