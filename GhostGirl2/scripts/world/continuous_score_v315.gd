extends AudioStreamPlayer
## Persistent score with gentle town, exploration and dangerous woodland transitions.
const AUDIO=preload("res://scripts/world/room_soundscape.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const TOWN=preload("res://assets/audio/lanternhaven_home_three_notes.wav")
const EXPLORATION=preload("res://assets/audio/where_roses_sleep_piano.wav")
const WOODS=preload("res://assets/audio/a_light_between_trees_piano.wav")
const DEPTHS=preload("res://assets/audio/unremembered_vows_piano.wav")
const ASHEN := preload("res://assets/audio/the_last_lamplight_piano.wav")
const VIGIL := preload("res://assets/audio/the_last_vigil_piano.wav")
const BELL_CRYPT := preload("res://assets/audio/under_the_bell_piano.wav")
const BASE_DB: float=-32.0
# Measured active 400 ms RMS of the actual source PCM, with a relative
# -10 dB gate. Reference: Lanternhaven (-24.36 dBFS). Fixed attenuation
# preserves musical dynamics, avoids clipping and costs nothing per frame.
const TRACK_TRIM_DB_V368: Dictionary={
	"town":0.0,
	"exploration":-7.66,
	"woods":-8.05,
	"depths":-7.78,
	"ashen":-5.04,
	"vigil":-0.60,
	"bell_crypt":-3.0
}

static func score_volume_db_v368(track: String,level: float) -> float:
	return BASE_DB+float(TRACK_TRIM_DB_V368.get(track,0.0))+linear_to_db(maxf(0.001,clampf(level,0.0,1.0)))
var gain: float=0.0
var retired: bool=false
var current_town: bool=false
var requested_town: bool=false
var current_track: String="exploration"
var requested_track: String="exploration"
var positions: Dictionary={"exploration":0.0,"town":0.0,"woods":0.0,"depths":0.0,"ashen":0.0,"vigil":0.0,"bell_crypt":0.0}
var exploration: AudioStreamWAV
var town: AudioStreamWAV
var woods: AudioStreamWAV
var depths: AudioStreamWAV
var ashen: AudioStreamWAV
var vigil: AudioStreamWAV
var bell_crypt: AudioStreamWAV

static func is_town(key: String) -> bool:
	return key=="lanternhaven" or key.begins_with("lanternhaven_")

static func track_for(key: String) -> String:
	if key == "opening_crypt":
		return "bell_crypt"
	if key == "catacomb_ashen_sanctum":
		return "vigil"
	if key.begins_with("catacomb_ashen_"):
		return "ashen"
	if key.begins_with("haven_") or key.begins_with("kingdom_") or key.begins_with("catacomb_"):
		return "depths"
	if is_town(key):
		return "town"
	if key in ["hollow_veil_moor","moonthorn_woods","briar_hollow","willowfen_marsh","starless_orchard","alderfall_brook","briarbound_sanctuary"]:
		return "woods"
	if key in ["moonwake_crypt","crypt_gallery","chapel","cloister","sanctum","hollow_bell_abbey","ebon_aqueduct","ironroot_catacombs","sable_archive","vow_cistern","ashglass_vault","bellwether_court","candle_reliquary","sepulchre_ossuary","sepulchre_thorn","sepulchre_crownless","drowned_rose_reliquary","silent_sacristy"]:
		return "depths"
	return "exploration"

static func looped(source: AudioStreamWAV) -> AudioStreamWAV:
	var owned: AudioStreamWAV=source.duplicate() as AudioStreamWAV
	owned.loop_mode=AudioStreamWAV.LOOP_FORWARD
	owned.loop_begin=0
	owned.loop_end=roundi(owned.get_length()*owned.mix_rate)
	return owned

func _ready() -> void:
	# One score owner per game viewport, even if a second world is loaded.
	for previous in get_tree().get_nodes_in_group("continuous_score_v315"):
		if previous!=self and previous.get_viewport()==get_viewport() and previous.has_method("retire_score"):
			previous.call("retire_score")
	add_to_group("continuous_score_v315")
	max_polyphony=1
	exploration=looped(EXPLORATION)
	town=looped(TOWN)
	woods=looped(WOODS)
	depths=looped(DEPTHS)
	ashen = looped(ASHEN)
	vigil = looped(VIGIL)
	bell_crypt = looped(BELL_CRYPT)
	# The game sets the initial room before this node enters the tree.
	# Never briefly start the exploration song in Lanternhaven.
	_switch_track(false)
	set_process(stream!=null)

func retire_score() -> void:
	retired=true
	volume_db=-80.0
	stop()
	set_process(false)
	remove_from_group("continuous_score_v315")

func _exit_tree() -> void:
	stop()

func track_stream(key: String) -> AudioStreamWAV:
	match key:
		"town": return town
		"woods": return woods
		"depths": return depths
		"ashen": return ashen
		"vigil": return vigil
		"bell_crypt": return bell_crypt
		_: return exploration

func set_room(key: String) -> void:
	requested_track=track_for(key)
	requested_town=requested_track=="town"
	if retired or not is_node_ready():
		return
	# A town boundary is an immediate ownership change, not a pending
	# fade-out request. Silence/stop the old song before the room finishes
	# binding, even if a menu or room transition suspends processing.
	# Town interiors keep the same song and playback position.
	if (requested_track!=current_track and (requested_town or current_town)) or stream!=track_stream(current_track):
		_switch_track()

func _switch_track(remember_previous: bool=true) -> void:
	if remember_previous and playing and stream!=null:
		positions[current_track]=get_playback_position()
	# Mute before stopping and reset the old paused state explicitly.
	# Exactly one AudioStreamPlayer owns the score; never layer songs.
	gain=0.0
	volume_db=score_volume_db_v368(current_track,0.0)
	stop()
	stream_paused=false
	current_track=requested_track
	current_town=current_track=="town"
	volume_db=score_volume_db_v368(current_track,0.0)
	stream=track_stream(current_track)
	if stream!=null:
		var length: float=stream.get_length()
		var start: float=fposmod(float(positions.get(current_track,0.0)),length) if length>0.0 else 0.0
		play(start)
		stream_paused=SETTINGS.music_strength()<=0.0

func _process(delta: float) -> void:
	if retired:
		return
	var target: float=SETTINGS.music_strength()
	# Lower settings (including mute) apply immediately, including while fading.
	gain=minf(gain,target)
	if requested_track!=current_track:
		gain=move_toward(gain,0.0,maxf(0.0,delta)*1.6)
		volume_db=score_volume_db_v368(current_track,gain)
		if gain<=0.005:
			_switch_track()
		return
	if target>0.0 and stream_paused:
		stream_paused=false
	gain=AUDIO.approach_gain(gain,target,delta)
	volume_db=score_volume_db_v368(current_track,gain)
	if target<=0.0 and gain<=0.005:
		stream_paused=true
