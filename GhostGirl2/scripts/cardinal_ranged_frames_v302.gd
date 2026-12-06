extends RefCounted
## Source-qualified cardinal cast/fire/reload body selection. Keep the existing
## weapon art and action clock, but never show the purple baked melee crescent
## during a ranged attack. Restore the existing clean impact body with its
## measured wrist; retain the old hold when the optional art is unavailable.
## Authored, diagonal and airborne motion is untouched by this restoration.
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const FACES: Array[String] = ["front","back","left","right"]
const STEMS: Array[String] = ["wand_cast_","attack_wand_heavy_","attack_crossbow_fire_","attack_crossbow_reload_","attack_forge_bow_light_","attack_forge_bow_heavy_"]
const ROOT: String = "res://assets/ghost/combat_v14/attack_unarmed_light_"
const META: String = "v302_ranged_body_samples"
const CLEAN_IMPACT: int = 8
const CLEAN_ROOT: String = "res://assets/ghost/cardinal_actions_v299/light_impact_"

static func face_for(clip: String) -> String:
	# Air bow frames use the same clean source with distinct time weights.
	var canonical: String=clip.replace("_air_","_") if clip.contains("forge_bow_") else clip
	for face in FACES:
		for stem in STEMS:
			if canonical==stem+face:
				return face
	return ""

static func path_for(face: String,sample: int) -> String:
	return CLEAN_ROOT+"%s_04.png" % face if sample==CLEAN_IMPACT else ROOT+"%s_%02d.png" % [face,sample]

static func sample_of(tile: Texture2D,face: String) -> int:
	if tile==null or tile.get_size()!=Vector2(256,220):
		return -1
	for sample in range(CLEAN_IMPACT+1):
		if tile.resource_path==path_for(face,sample):
			return sample
	return -1

static func install(frames: SpriteFrames) -> int:
	if frames==null:
		return 0
	var installed: Dictionary = {}
	var changed: int = 0
	for name in frames.get_animation_names():
		var clip: String = str(name)
		var face: String = face_for(clip)
		if face.is_empty() or frames.get_frame_count(clip)!=8 or bool(frames.get_meta("authored_combat_"+clip,false)):
			continue
		var samples: Array[int] = []
		for i in range(8):
			var sample: int = sample_of(frames.get_frame_texture(clip,i),face)
			if sample<0:
				break
			samples.append(sample)
		if samples.size()!=8:
			continue
		var modified: bool = false
		# Only the exact known full rows and their previously repaired form
		# qualify for a new extension beat; other action-specific holds stay.
		var restore: bool = not clip.contains("_air_") and (samples==[0,1,2,3,4,5,6,7] or samples==[0,1,2,3,5,5,6,7])
		var target: int = 5
		if restore and ResourceLoader.exists(path_for(face,CLEAN_IMPACT),"Texture2D"):
			var impact: Texture2D = load(path_for(face,CLEAN_IMPACT)) as Texture2D
			if sample_of(impact,face)==CLEAN_IMPACT:
				target=CLEAN_IMPACT
		if samples.has(4) or (restore and target==CLEAN_IMPACT and samples[4]==5):
			var clean: Texture2D = load(path_for(face,target)) as Texture2D if ResourceLoader.exists(path_for(face,target),"Texture2D") else null
			if sample_of(clean,face)!=target:
				continue
			for i in range(8):
				if samples[i]==4 or (restore and target==CLEAN_IMPACT and i==4 and samples[i]==5):
					frames.set_frame(clip,i,clean,frames.get_frame_duration(clip,i))
					samples[i]=target
					modified=true
		installed[clip]=samples
		if modified:
			changed+=1
	frames.set_meta(META,installed)
	return changed

static func sample_for(body: AnimatedSprite2D,clip: String,frame: int) -> int:
	if not is_instance_valid(body) or body.sprite_frames==null:
		return -1
	var frames: SpriteFrames = body.sprite_frames
	var installed: Dictionary = frames.get_meta(META,{})
	if not installed.has(clip) or not frames.has_animation(clip) or frames.get_frame_count(clip)!=8 or bool(frames.get_meta("authored_combat_"+clip,false)):
		return -1
	var index: int = clampi(frame,0,7)
	var sample: int = int(installed[clip][index])
	return sample if sample_of(frames.get_frame_texture(clip,index),face_for(clip))==sample else -1

static func applies(body: AnimatedSprite2D,clip: String,frame: int) -> bool:
	return sample_for(body,clip,frame)>=0

static func wrist(body: AnimatedSprite2D,clip: String,frame: int,hand: int) -> Vector2:
	var sample: int = sample_for(body,clip,frame)
	return HAND.hand_anchor(face_for(clip),4 if sample==CLEAN_IMPACT else sample,hand) if sample>=0 and hand in [0,1] else Vector2.INF

# Retain the weapon's existing length/axis (including player aim), but move
# its grip to the hand on the exact body sample. Hidden hands stay hidden.
static func retarget(body: AnimatedSprite2D,clip: String,frame: int,legacy: PackedVector2Array,hand: int,axis: Vector2,length: float) -> PackedVector2Array:
	if not applies(body,clip,frame):
		return legacy
	var grip: Vector2 = wrist(body,clip,frame,hand)
	if grip==Vector2.INF:
		return PackedVector2Array()
	var offset: Vector2 = legacy[1]-legacy[0] if legacy.size()==2 else axis.normalized()*length
	if offset.is_zero_approx():
		return PackedVector2Array()
	return PackedVector2Array([grip,grip+offset])
