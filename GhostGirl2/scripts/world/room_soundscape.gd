extends Node
## Room-owned soundscape. Imported loops, no runtime synthesis, no gameplay
## RNG, no persistent ownership changes. At most one bed and one local drip.
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const ROOT: String="res://assets/audio/ambience/"
const FALLBACK_SCORE: String="res://assets/audio/lanterns_after_rain_v314.wav"
const WOODLAND_BED=preload("res://assets/audio/wind_in_the_blackwood.wav")
var room_key: String=""
var landmarks: Node2D
var bed: AudioStreamPlayer
var drip: AudioStreamPlayer2D
var gain: float=0.0
var using_fallback_score: bool=false

static func bed_kind(key: String) -> String:
	if key in ["drowned_rose_reliquary","weeping_brook","lily_pond","hollow_veil_moor"]:
		return "flooded"
	if key in ["westwood_road","moonthorn_woods","briar_hollow","garden","garden_bridge","garden_arbor","glasshouse","reliquary_path"]:
		return "woods"
	if key=="lanternhaven":
		return "haven"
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
	if key not in ["westwood_road","hollow_veil_moor","moonthorn_woods","briar_hollow"]:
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

func setup(key: String,root: Node2D) -> void:
	room_key=key
	landmarks=root

func _ready() -> void:
	SETTINGS.ensure_loaded()
	var stream: AudioStream=loop_for(bed_kind(room_key))
	# Keep installed authored ambience. The compact original forest bed
	# fills the gap on a clean checkout where optional Ogg beds are absent.
	if stream==null:
		stream=woodland_bed(room_key)
	if stream==null and not _has_scene_score():
		stream=fallback_score()
		using_fallback_score=stream!=null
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
	set_process(bed!=null or drip!=null)

static func approach_gain(current: float,target: float,delta: float) -> float:
	return move_toward(clampf(current,0.0,1.0),clampf(target,0.0,1.0),maxf(0.0,delta)*1.25)

func _process(delta: float) -> void:
	var target: float=SETTINGS.audio_strength()
	gain=approach_gain(gain,target,delta)
	var audible: bool=gain>0.005 or target>0.0
	var volume: float=linear_to_db(maxf(0.001,gain))
	if bed!=null:
		bed.volume_db=(-12.0 if using_fallback_score else -14.0)+volume
		if audible and not bed.playing:
			bed.play()
		elif not audible and bed.playing:
			bed.stop()
	if drip!=null:
		drip.volume_db=-3.0+volume
		if audible and not drip.playing:
			drip.play()
		elif not audible and drip.playing:
			drip.stop()
