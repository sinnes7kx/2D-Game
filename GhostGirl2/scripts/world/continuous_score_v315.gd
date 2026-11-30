extends AudioStreamPlayer
## Persistent score with a gentle town/exploration transition.
const AUDIO=preload("res://scripts/world/room_soundscape.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const TOWN=preload("res://assets/audio/lanternhaven_home_three_notes.wav")
const BASE_DB: float=-12.0
var gain: float=0.0
var current_town: bool=false
var requested_town: bool=false
var positions: Dictionary={false:0.0,true:0.0}
var exploration: AudioStreamWAV
var town: AudioStreamWAV

static func is_town(key: String) -> bool:
	return key=="lanternhaven"

func _ready() -> void:
	add_to_group("continuous_score_v315")
	exploration=AUDIO.fallback_score()
	town=TOWN.duplicate() as AudioStreamWAV
	town.loop_mode=AudioStreamWAV.LOOP_FORWARD
	town.loop_begin=0
	town.loop_end=roundi(town.get_length()*town.mix_rate)
	stream=exploration
	volume_db=-60.0
	set_process(stream!=null)
	if stream!=null:
		play()
		stream_paused=SETTINGS.music_strength()<=0.0

func set_room(key: String) -> void:
	requested_town=is_town(key)

func _switch_track() -> void:
	if playing:
		positions[current_town]=get_playback_position()
	stop()
	current_town=requested_town
	stream=town if current_town else exploration
	if stream!=null:
		play(float(positions[current_town]))
		stream_paused=SETTINGS.music_strength()<=0.0

func _process(delta: float) -> void:
	var target: float=SETTINGS.music_strength()
	if requested_town!=current_town:
		gain=move_toward(gain,0.0,maxf(0.0,delta)*1.6)
		volume_db=BASE_DB+linear_to_db(maxf(0.001,gain))
		if gain<=0.005:
			_switch_track()
		return
	if target>0.0 and stream_paused:
		stream_paused=false
	gain=AUDIO.approach_gain(gain,target,delta)
	volume_db=BASE_DB+linear_to_db(maxf(0.001,gain))
	if target<=0.0 and gain<=0.005:
		stream_paused=true
