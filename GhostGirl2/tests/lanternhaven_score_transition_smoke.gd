extends SceneTree
const SCORE=preload("res://scripts/world/continuous_score_v315.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	SETTINGS.ensure_loaded()
	var saved: int=SETTINGS.music_preset
	SETTINGS.music_preset=4
	var player: AudioStreamPlayer=SCORE.new()
	player.call("set_room","lanternhaven")
	root.add_child(player)
	assert(player.get("current_track")=="town")
	assert(player.stream==player.get("town"))
	assert(player.get("gain")==0.0)
	player.call("_process",1.0)
	assert(is_equal_approx(float(player.get("gain")),0.25))
	assert(is_equal_approx(player.volume_db,SCORE.BASE_DB+linear_to_db(0.25)))
	var town_stream: AudioStream=player.stream
	for room in ["lanternhaven_east_house","lanternhaven_east_loft","lanternhaven_east_cellar","lanternhaven"]:
		player.call("set_room",room)
		assert(player.stream==town_stream and player.get("current_track")=="town")
		assert(is_equal_approx(float(player.get("gain")),0.25))
	for pair in [["westwood_road","exploration"],["hollow_veil_moor","woods"],["moonwake_crypt","depths"]]:
		player.call("set_room",pair[0])
		assert(player.get("current_track")==pair[1])
		assert(player.stream==player.get(pair[1]))
		player.call("_process",1.0)
		player.call("set_room","lanternhaven")
		# No _process tick is required to stop the outgoing score.
		assert(player.get("current_track")=="town" and player.stream==town_stream)
		assert(player.get("gain")==0.0)
	# A room entered while music is muted must still own the correct stream.
	SETTINGS.music_preset=0
	player.call("_process",1.0)
	assert(player.stream_paused)
	player.call("set_room","hollow_veil_moor")
	assert(player.get("current_track")=="woods" and player.stream_paused)
	player.call("set_room","lanternhaven")
	assert(player.stream==town_stream and player.stream_paused)
	SETTINGS.music_preset=4
	player.call("_process",0.1)
	assert(player.stream==town_stream and not player.stream_paused)
	# Keep the ordinary fade policy between non-town regions.
	player.call("set_room","westwood_road")
	player.call("_process",1.0)
	player.call("set_room","hollow_veil_moor")
	assert(player.get("requested_track")=="woods" and player.get("current_track")=="exploration")
	player.call("_process",1.0)
	assert(player.get("current_track")=="woods")
	player.free()
	SETTINGS.music_preset=saved
	print("PASS: immediate town score ownership, quiet fade-in, mute/re-entry and non-town fades")
	quit(0)
