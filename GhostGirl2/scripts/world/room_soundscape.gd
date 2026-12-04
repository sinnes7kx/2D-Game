extends Node
## Room-owned soundscape. Imported loops, no runtime synthesis, no gameplay
## RNG, no persistent ownership changes. One bed, one local drip and at
## most one infrequent woodland spatial cue.
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const ROOT: String="res://assets/audio/ambience/"
const AMBIENCE_TRIM_DB: float=-8.0
const FALLBACK_SCORE: String="res://assets/audio/lanterns_after_rain_v314.wav"
const WOODLAND_BED=preload("res://assets/audio/wind_in_the_blackwood.wav")
const WOODLAND_CUE=preload("res://assets/audio/blackwood_distant_branches.wav")
const WATER_CUE=preload("res://assets/audio/quiet_water_ripple.wav")
const PAPER_CUE=preload("res://assets/audio/quiet_paper_whisper.wav")
const BELL_CUE=preload("res://assets/audio/quiet_rose_chime.wav")
const DAMP_ROOMS: Array[String] = ["catacomb_ashen_cistern","ebon_aqueduct","vow_cistern","willowfen_marsh","silverglass_conservatory","moonlace_terrace","alderfall_brook"]
const RUIN_ROOMS: Array[String] = ["hollow_bell_abbey","ironroot_catacombs","sable_archive","ashglass_vault","bellwether_court","thornwake_cemetery","briarbound_sanctuary","silent_sacristy","catacomb_ashen_entry","catacomb_ashen_ossuary","catacomb_ashen_watch","catacomb_ashen_sanctum"]
var room_key: String=""
var landmarks: Node2D
var listener_actor: Node2D
var woodland_cue: AudioStreamPlayer2D
var cue_left: float=0.0
var cue_index: int=0
var bed: AudioStreamPlayer
var drip: AudioStreamPlayer2D
var gain: float=0.0
var fallback_music_gain: float=0.0
var using_fallback_score: bool=false

static func bed_kind(key: String) -> String:
	if key=="catacomb_ashen_sanctum":
		return "ritual"
	if key == "haven_cistern" or key=="catacomb_ashen_cistern":
		return "flooded"
	if key in ["kingdom_glasswater", "kingdom_warden_bridge"]:
		return "flooded"
	if key == "kingdom_astral_garden":
		return "woods"
	if key.begins_with("haven_") or key.begins_with("kingdom_"):
		return "crypt"
	if key in ["silverglass_conservatory","moonlace_terrace"]:
		return "flooded"
	if key in ["veiled_rose_gardens","thornwake_cemetery"]:
		return "woods"
	if key in ["ebon_aqueduct","vow_cistern"]:
		return "flooded"
	if key in ["drowned_rose_reliquary","weeping_brook","lily_pond","hollow_veil_moor","willowfen_marsh","silverglass_conservatory","moonlace_terrace","alderfall_brook"]:
		return "flooded"
	if key in ["westwood_road","moonthorn_woods","briar_hollow","garden","garden_bridge","garden_arbor","glasshouse","reliquary_path","starless_orchard","briarbound_sanctuary"]:
		return "woods"
	if key=="lanternhaven":
		return "haven"
	if key.begins_with("lanternhaven_"):
		return "interior"
	if key in ["colosseum","sepulchre_ossuary","sepulchre_thorn","sepulchre_crownless","ashglass_vault","observatory","sanctum"]:
		return "ritual"
	return "crypt"

static func loop_for(kind: String) -> AudioStreamOggVorbis:
	var path: String=ROOT+kind+".ogg"
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStreamOggVorbis=ResourceLoader.load(path,"AudioStreamOggVorbis") as AudioStreamOggVorbis
	if stream==null:
		return null
	var owned: AudioStreamOggVorbis=stream.duplicate() as AudioStreamOggVorbis
	owned.loop=true
	return owned

# Never replace a supplied room ambience loop. The original, quiet chime
# composition is only used when the room has no imported audio bed.
static func fallback_score() -> AudioStreamWAV:
	if not ResourceLoader.exists(FALLBACK_SCORE,"AudioStreamWAV"):
		return null
	var stream: AudioStreamWAV=load(FALLBACK_SCORE) as AudioStreamWAV
	if stream==null:
		return null
	var owned: AudioStreamWAV=stream.duplicate() as AudioStreamWAV
	owned.loop_mode=AudioStreamWAV.LOOP_FORWARD
	owned.loop_begin=0
	owned.loop_end=roundi(owned.get_length()*owned.mix_rate)
	return owned

static func woodland_bed(key: String) -> AudioStreamWAV:
	if bed_kind(key) not in ["woods","flooded","haven"] and key not in RUIN_ROOMS:
		return null
	var stream: AudioStreamWAV=WOODLAND_BED.duplicate() as AudioStreamWAV
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin=0
	stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
	return stream

func _has_scene_score() -> bool:
	for score in get_tree().get_nodes_in_group("continuous_score_v315"):
		if is_instance_valid(score) and not score.is_queued_for_deletion() and score.get_viewport()==get_viewport():
			return true
	return false

static func woodland_cue_allowed(key: String) -> bool:
	if key=="catacomb_ashen_sanctum":
		return false # Leave the final vigil to the continuous piano score and bed.
	return key == "opening_crypt" or key in DAMP_ROOMS or key in RUIN_ROOMS or key in ["hollow_veil_moor","moonthorn_woods","briar_hollow","westwood_road","weeping_brook","lanternhaven","starless_orchard","veiled_rose_gardens"]

static func cue_stream(key: String,index: int) -> AudioStream:
	# Authored local texture: distant paper and one muted bell in the former guardhouse.
	if key=="catacomb_ashen_ossuary":
		return PAPER_CUE
	if key in ["opening_crypt", "catacomb_ashen_watch"]:
		return BELL_CUE
	if key in DAMP_ROOMS or key in RUIN_ROOMS or key in ["weeping_brook","lanternhaven"]:
		return WATER_CUE
	return WOODLAND_CUE

# No shared random stream: this never affects combat, loot or cosmetic RNG.
static func cue_interval(key: String,index: int) -> float:
	if key=="catacomb_ashen_watch":
		return 43.0+float(posmod(index*7919,19))
	if key=="catacomb_ashen_ossuary":
		return 28.0+float(posmod(index*7919,17))
	return 19.0+float(posmod(key.hash()+index*7919,17))

static func cue_offset(key: String,index: int) -> Vector2:
	var side: float=-1.0 if posmod(index+key.hash(),2)==0 else 1.0
	var vertical: float=float(posmod(index*11+key.hash(),9)-4)*36.0
	return Vector2(side*(350.0+float(posmod(index*53+key.hash(),141))),vertical)

func setup(key: String,root: Node2D,actor: Node2D=null) -> void:
	room_key=key
	landmarks=root
	listener_actor=actor

func _ready() -> void:
	SETTINGS.ensure_loaded()
	var stream: AudioStream=loop_for(bed_kind(room_key))
	# Keep installed authored ambience. The compact original forest bed
	# fills the gap on a clean checkout where optional Ogg beds are absent.
	# The score is exclusively owned by ContinuousScoreV315. A missing
	# optional ambience asset is silence, never a second song. Town uses
	# only localized nature/foley and optional authored nonmusical haven bed.
	if stream==null and not room_key.begins_with("lanternhaven"):
		stream=woodland_bed(room_key)
	if stream!=null:
		bed=AudioStreamPlayer.new()
		bed.name="RoomBed"
		bed.stream=stream
		bed.volume_db=-60.0
		add_child(bed)
	var marker: Marker2D=landmarks.get_node_or_null("AtmosphereAnchors/DripPool") as Marker2D if is_instance_valid(landmarks) else null
	if marker!=null:
		var drops: AudioStreamOggVorbis=loop_for("drips")
		if drops!=null:
			drip=AudioStreamPlayer2D.new()
			drip.name="LocalWaterDrops"
			drip.stream=drops
			drip.volume_db=-60.0
			drip.max_distance=1000.0
			drip.attenuation=1.5
			add_child(drip)
			drip.global_position=marker.global_position
	if woodland_cue_allowed(room_key) and is_instance_valid(listener_actor):
		woodland_cue=AudioStreamPlayer2D.new()
		woodland_cue.name="DistantBranches"
		woodland_cue.stream=WOODLAND_CUE
		woodland_cue.max_distance=900.0
		woodland_cue.attenuation=1.1
		woodland_cue.volume_db=-60.0
		woodland_cue.max_polyphony=1
		add_child(woodland_cue)
		cue_left = 1.15 if room_key == "opening_crypt" else 8.0 + float(posmod(room_key.hash(), 9))
	set_process(bed!=null or drip!=null or woodland_cue!=null)

static func approach_gain(current: float,target: float,delta: float) -> float:
	return move_toward(clampf(current,0.0,1.0),clampf(target,0.0,1.0),maxf(0.0,delta)*1.25)

static func cue_trim_db(stream: AudioStream) -> float:
	if stream==BELL_CUE or stream==PAPER_CUE:
		return -17.0
	return -9.0 if stream==WATER_CUE else -7.0

func _update_woodland_cue(delta: float,target: float,volume: float) -> void:
	if not is_instance_valid(woodland_cue):
		return
	if target<=0.0 or not is_instance_valid(listener_actor):
		woodland_cue.stop()
		return
	woodland_cue.volume_db=cue_trim_db(woodland_cue.stream)+AMBIENCE_TRIM_DB+volume
	cue_left=maxf(0.0,cue_left-maxf(delta,0.0))
	if cue_left > 0.0 or woodland_cue.playing or (room_key == "opening_crypt" and cue_index > 0):
		return
	woodland_cue.stream=cue_stream(room_key,cue_index)
	woodland_cue.volume_db=cue_trim_db(woodland_cue.stream)+AMBIENCE_TRIM_DB+volume
	var landmark: Marker2D=landmarks.get_node_or_null("AtmosphereAnchors/CatacombCue") as Marker2D if is_instance_valid(landmarks) else null
	woodland_cue.global_position=landmark.global_position if is_instance_valid(landmark) else listener_actor.global_position+cue_offset(room_key,cue_index)
	woodland_cue.pitch_scale = 0.72 if room_key == "opening_crypt" else 0.93 + float(posmod(cue_index * 7, 15)) * 0.01
	woodland_cue.play()
	cue_index+=1
	cue_left=cue_interval(room_key,cue_index)

func _exit_tree() -> void:
	for voice in [bed,drip,woodland_cue]:
		if is_instance_valid(voice):
			voice.stop()

func _process(delta: float) -> void:
	var target: float=SETTINGS.audio_strength()
	gain=approach_gain(gain,target,delta)
	var audible: bool=gain>0.005 or target>0.0
	var volume: float=linear_to_db(maxf(0.001,gain))
	_update_woodland_cue(delta,target,volume)
	if bed!=null:
		var bed_audible: bool=audible
		if using_fallback_score:
			var music_target: float=SETTINGS.music_strength() if not _has_scene_score() else 0.0
			fallback_music_gain=approach_gain(minf(fallback_music_gain,music_target),music_target,delta)
			bed.volume_db=-32.0+linear_to_db(maxf(0.001,fallback_music_gain))
			bed_audible=music_target>0.0 and fallback_music_gain>0.001
		else:
			var bed_trim: float=-26.0 if room_key=="catacomb_ashen_sanctum" else (-20.0 if bed_kind(room_key) in ["crypt","ritual"] else -13.0)
			bed.volume_db=bed_trim+AMBIENCE_TRIM_DB+volume
		if bed_audible and not bed.playing:
			bed.play()
		elif not bed_audible and bed.playing:
			bed.stop()
	if drip!=null:
		drip.volume_db=-12.0+AMBIENCE_TRIM_DB+volume
		if audible and not drip.playing:
			drip.play()
		elif not audible and drip.playing:
			drip.stop()
