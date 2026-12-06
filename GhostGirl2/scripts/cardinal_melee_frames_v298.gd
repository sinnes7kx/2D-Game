extends RefCounted
## Only normal cardinal melee clips already using the original clean-body
## source are eligible. Cardinal heavy air variants may share the same exact
## source; no atlas, diagonal, ranged, or special body swap.
## Original sample 4's baked crescent is excluded from modular weapon poses.
## Prefer the separately restored impact body; fall back to source sample 3
## if that asset is missing or invalid. Preserve the existing attack clock.
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const CARRY = preload("res://scripts/cardinal_paired_carry_v296.gd")
const RECOVERED = preload("res://scripts/cardinal_heavy_recovery_v301.gd")
const META: String = "v298_melee_body_samples"
const ROOT: String = "res://assets/ghost/combat_v14/attack_unarmed_light_"
const CLEAN_IMPACT: int = 16
const RECOVERY_IDLE: int = 17 # Distinct approved carry recovery pose (idle 07).
const STEMS: Array[String] = [
	"attack_sword_modular_light_", "attack_sword_modular_heavy_", "attack_sword_modular_counter_",
	"attack_dual_sword_light_a_", "attack_dual_sword_light_b_", "attack_dual_sword_light_c_", "attack_dual_sword_heavy_", "attack_dual_sword_riposte_",
	"attack_dual_dagger_light_a_", "attack_dual_dagger_light_b_", "attack_dual_dagger_light_c_", "attack_dual_dagger_heavy_", "attack_dual_dagger_pierce_", "attack_dual_dagger_heavy_pierce_",
	"attack_dagger_pierce_", "attack_dagger_heavy_pierce_", "attack_nocturne_dagger_pierce_", "attack_nocturne_dagger_heavy_pierce_",
	"attack_spear_pierce_", "attack_spear_heavy_pierce_", "attack_briarwake_spear_pierce_", "attack_briarwake_spear_heavy_pierce_",
	"attack_scythe_light_", "attack_scythe_heavy_", "attack_halberd_light_", "attack_halberd_heavy_", "attack_maul_light_", "attack_maul_heavy_", "attack_ashglass_maul_light_", "attack_ashglass_maul_heavy_",
	"attack_twinblade_light_", "attack_twinblade_heavy_", "attack_rosemirror_twinblade_light_", "attack_rosemirror_twinblade_heavy_",
	"attack_forge_dagger_pierce_", "attack_forge_dagger_heavy_pierce_", "attack_rapier_pierce_", "attack_rapier_heavy_pierce_", "attack_axe_light_", "attack_axe_heavy_"
]

static func face_for(clip: String) -> String:
	var canonical: String = clip
	if clip.contains("_air_"):
		if not clip.contains("_heavy_"):
			return ""
		canonical=clip.replace("_air_","_")
	for face in CARRY.FACES:
		for stem in STEMS:
			if canonical==stem+face:
				return face
	return ""

static func idle_clip(clip: String,face: String) -> String:
	for family in CARRY.FAMILIES:
		if clip.begins_with("attack_"+family):
			# Test exact family against the stem; sword_ must not swallow modular.
			if family=="sword_" and clip.begins_with("attack_sword_modular_"):
				continue
			return family+"idle_"+face
	return ""

static func source_path(face: String,index: int) -> String:
	if index==RECOVERY_IDLE:
		return CARRY.ROOT+"idle_%s_07.png" % face
	if index==CLEAN_IMPACT:
		return RECOVERED.ROOT+"light_impact_%s_04.png" % face
	if index>=8:
		return RECOVERED.path_for(face,index-8)
	return CARRY.ROOT+"idle_%s_00.png" % face if index==-1 else ROOT+"%s_%02d.png" % [face,index]

static func texture_sample(tile: Texture2D,face: String) -> int:
	if tile==null or tile.get_size()!=Vector2(256,220):
		return -2
	for i in range(-1,RECOVERY_IDLE+1):
		if tile.resource_path==source_path(face,i):
			return i
	return -2

static func install(frames: SpriteFrames) -> int:
	if frames==null:
		return 0
	var installed: Dictionary = {}
	var changed: int = 0
	for value in frames.get_animation_names():
		var clip: String = str(value)
		var face: String = face_for(clip)
		if face.is_empty() or frames.get_frame_count(clip)!=8 or bool(frames.get_meta("authored_combat_"+clip,false)):
			continue
		var samples: Array[int] = []
		var original: Array[Texture2D] = []
		for i in range(8):
			var tile: Texture2D = frames.get_frame_texture(clip,i)
			var sample: int = texture_sample(tile,face)
			if sample==-2:
				break
			samples.append(sample)
			original.append(tile)
		if samples.size()!=8:
			continue # Never apply wrist guides to an unrecognized pose.
		var desired: Array[int] = samples.duplicate()
		var impact_path: String = source_path(face,CLEAN_IMPACT)
		var impact: Texture2D = load(impact_path) as Texture2D if ResourceLoader.exists(impact_path,"Texture2D") else null
		var has_impact: bool = texture_sample(impact,face)==CLEAN_IMPACT
		var recovery_path: String = source_path(face,RECOVERY_IDLE)
		var recovery: Texture2D = load(recovery_path) as Texture2D if ResourceLoader.exists(recovery_path,"Texture2D") else null
		var has_recovery: bool = not clip.contains("_air_") and texture_sample(recovery,face)==RECOVERY_IDLE
		for i in range(8):
			# Legacy safe sequences repeated sample 3 at the impact beat.
			# Restore only that known 3,3,5 sequence or an actual sample 4.
			var held_impact: bool = i==4 and samples[3]==3 and samples[4]==3 and samples[5]==5
			if samples[i]==4 or held_impact:
				desired[i]=CLEAN_IMPACT if has_impact else 3
			elif i==7 and samples[i] in [-1,0,7] and has_recovery:
				desired[i]=RECOVERY_IDLE
			elif i in [0,7] and samples[i] in [0,7]:
				desired[i]=-1
		# Legacy polearm thrusts repeat three body samples; heavy dagger
		# thrusts repeat the wind-up. Use the existing clean extension and
		# recovery poses rather than padding, and let sample metadata drive
		# the actual wrist on each changed frame. Only grounded known rows.
		if clip.contains("_pierce_") and not clip.contains("_air_") and has_impact and has_recovery:
			if samples==[0,1,2,4,4,5,2,0] or samples==[-1,1,2,CLEAN_IMPACT,CLEAN_IMPACT,5,2,-1] or samples==[-1,1,2,CLEAN_IMPACT,CLEAN_IMPACT,5,2,RECOVERY_IDLE]:
				desired=[-1,1,2,3,CLEAN_IMPACT,5,6,RECOVERY_IDLE]
			elif samples==[0,2,2,3,3,5,6,7] or samples==[-1,2,2,3,CLEAN_IMPACT,5,6,RECOVERY_IDLE]:
				desired=[-1,1,2,3,CLEAN_IMPACT,5,6,RECOVERY_IDLE]
		var tiles: Array[Texture2D] = []
		for i in range(8):
			var path: String = source_path(face,desired[i])
			var tile: Texture2D = original[i]
			if desired[i]!=samples[i]:
				tile=load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
			if texture_sample(tile,face)!=desired[i]:
				break
			tiles.append(tile)
		if tiles.size()!=8:
			continue
		for i in range(8):
			if tiles[i]!=original[i]:
				frames.set_frame(clip,i,tiles[i],frames.get_frame_duration(clip,i))
		installed[clip]=desired
		if desired!=samples:
			changed+=1
	frames.set_meta(META,installed)
	return changed

# Return the exact displayed source sample, not the nominal attack index.
# A changed texture, missing metadata or authored override must fall back.
static func sample_for(body: AnimatedSprite2D,clip: String,frame: int) -> int:
	if not is_instance_valid(body) or body.sprite_frames==null:
		return -2
	var frames: SpriteFrames = body.sprite_frames
	var installed: Dictionary = frames.get_meta(META,{})
	if not installed.has(clip) or not frames.has_animation(clip) or frames.get_frame_count(clip)!=8 or bool(frames.get_meta("authored_combat_"+clip,false)):
		return -2
	var index: int = clampi(frame,0,7)
	var sample: int = int(installed[clip][index])
	return sample if texture_sample(frames.get_frame_texture(clip,index),face_for(clip))==sample else -2

static func applies(body: AnimatedSprite2D,clip: String) -> bool:
	return is_instance_valid(body) and sample_for(body,clip,body.frame)!=-2

static func sample_wrist(face: String,sample: int,hand: int) -> Vector2:
	if sample==RECOVERY_IDLE:
		return CARRY.grip("idle_"+face,7,hand)
	if sample==CLEAN_IMPACT:
		return HAND.hand_anchor(face,4,hand)
	if sample>=8:
		return RECOVERED.wrist(face,sample-8,hand)
	return HAND.hand_anchor(face,sample,hand)

static func reanchor(legacy: PackedVector2Array,grip: Vector2) -> PackedVector2Array:
	if grip==Vector2.INF or legacy.size()!=2:
		return PackedVector2Array()
	return PackedVector2Array([grip,grip+legacy[1]-legacy[0]])

static func single_span(body: AnimatedSprite2D,clip: String,frame: int,legacy: PackedVector2Array,length: float,upright: bool=false) -> PackedVector2Array:
	var sample: int = sample_for(body,clip,frame)
	if sample==-2:
		return legacy
	var face: String = face_for(clip)
	if sample in [-1,RECOVERY_IDLE]:
		return CARRY.single_span(idle_clip(clip,face),7 if sample==RECOVERY_IDLE else 0,length,upright)
	var hand: int = 0 if face=="left" else 1
	var grip: Vector2 = sample_wrist(face,sample,hand)
	return reanchor(legacy,grip)

static func paired_spans(body: AnimatedSprite2D,clip: String,frame: int,legacy: Array,length: float) -> Array:
	var sample: int = sample_for(body,clip,frame)
	if sample==-2:
		return legacy
	var face: String = face_for(clip)
	if sample in [-1,RECOVERY_IDLE]:
		return CARRY.spans(idle_clip(clip,face),7 if sample==RECOVERY_IDLE else 0,length)
	var spans: Array = []
	for hand in range(2):
		var span: PackedVector2Array = legacy[hand] if hand<legacy.size() else PackedVector2Array()
		var grip: Vector2 = sample_wrist(face,sample,hand)
		spans.append(reanchor(span,grip))
	return spans

# Recovered heavy bodies are eligible only after the clean-source installer
# has verified every current frame. No thrust/charged/ranged/diagonal swap.
# Preserve the eight weights and carry endpoints; grounded recovery uses idle 07.
static func install_recovered_heavy(frames: SpriteFrames) -> int:
	if frames==null:
		return 0
	var installed: Dictionary = frames.get_meta(META,{})
	var changed: int = 0
	for value in installed.keys():
		var clip: String = str(value)
		var face: String = face_for(clip)
		if face.is_empty() or not clip.contains("_heavy_") or clip.contains("_pierce_") or bool(frames.get_meta("authored_combat_"+clip,false)):
			continue
		if not frames.has_animation(clip) or frames.get_frame_count(clip)!=8:
			continue
		var samples: Array = installed[clip]
		var current: bool = samples.size()==8
		for i in range(8):
			if not current or texture_sample(frames.get_frame_texture(clip,i),face)!=int(samples[i]):
				current=false
				break
		if not current:
			continue
		var tiles: Array = RECOVERED.row(face)
		if tiles.size()!=8:
			continue
		var desired: Array[int] = [-1,9,10,11,12,13,14,-1]
		var idle: Texture2D = load(source_path(face,-1)) as Texture2D
		if texture_sample(idle,face)!=-1:
			continue
		var recovery: Texture2D = idle
		var recovery_path: String = source_path(face,RECOVERY_IDLE)
		if not clip.contains("_air_") and ResourceLoader.exists(recovery_path,"Texture2D"):
			var candidate: Texture2D = load(recovery_path) as Texture2D
			if texture_sample(candidate,face)==RECOVERY_IDLE:
				recovery=candidate
				desired[7]=RECOVERY_IDLE
		# Older neutral endpoints switch character proportions. Keep the
		# restored south-heavy body throughout, with matching measured guides.
		# Frames 4 and 5 of that row have identical Git blobs; use the existing
		# restored light impact as a temporary distinct follow-through.
		# This is existing artwork, not newly painted poses.
		var south: bool = face=="front"
		if south:
			desired[0]=8
			desired[7]=15
			var bridge_path: String = source_path(face,CLEAN_IMPACT)
			var bridge: Texture2D = load(bridge_path) as Texture2D if ResourceLoader.exists(bridge_path,"Texture2D") else null
			if texture_sample(bridge,face)==CLEAN_IMPACT:
				desired[5]=CLEAN_IMPACT
		var modified: bool = false
		for i in range(8):
			var tile: Texture2D = idle if i==0 else (recovery if i==7 else tiles[i] as Texture2D)
			if south:
				tile=load(source_path(face,desired[i])) as Texture2D
			if frames.get_frame_texture(clip,i)!=tile:
				frames.set_frame(clip,i,tile,frames.get_frame_duration(clip,i))
				modified=true
		installed[clip]=desired
		if modified:
			changed+=1
	frames.set_meta(META,installed)
	return changed
