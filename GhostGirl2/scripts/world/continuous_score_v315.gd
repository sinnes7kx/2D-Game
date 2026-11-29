extends AudioStreamPlayer
## One music player for the entire game scene, not one per room.
const AUDIO=preload("res://scripts/world/room_soundscape.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
var gain: float=0.0
const BASE_DB: float=-12.0

func _ready() -> void:
	add_to_group("continuous_score_v315")
	stream=AUDIO.fallback_score()
	volume_db=-60.0
	set_process(stream!=null)
	if stream!=null:
		play()
		stream_paused=SETTINGS.music_strength()<=0.0

func _process(delta: float) -> void:
	var target: float=SETTINGS.music_strength()
	if target>0.0 and stream_paused:
		stream_paused=false
	gain=AUDIO.approach_gain(gain,target,delta)
	volume_db=BASE_DB+linear_to_db(maxf(0.001,gain))
	if target<=0.0 and gain<=0.005:
		stream_paused=true
