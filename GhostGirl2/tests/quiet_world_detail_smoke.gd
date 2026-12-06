extends SceneTree
const DETAIL = preload("res://scripts/world/quiet_world_detail.gd")
const ECHOES = preload("res://scripts/world/quiet_echoes.gd")
const GAME = preload("res://scripts/game.gd")
const SCORE = preload("res://scripts/world/continuous_score_v315.gd")
const SOUND = preload("res://scripts/world/room_soundscape.gd")
const SETTINGS = preload("res://scripts/atmosphere_settings_v278.gd")
const IDS: Array[String] = ["garden_arbor","weeping_brook","willowfen_marsh","hollow_bell_abbey","starless_orchard","ebon_aqueduct","ironroot_catacombs","sable_archive","vow_cistern","ashglass_vault"]

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	assert(DETAIL.reachable(0.0, -1.0))
	assert(DETAIL.reachable(65.0, -1.0))
	assert(not DETAIL.reachable(80.0, -1.0))
	assert(DETAIL.reachable(105.0, 0.5))
	assert(not DETAIL.reachable(106.0, 1.0))
	assert(SCORE.track_for("garden_arbor") == "exploration")
	assert(SCORE.track_for("moonthorn_woods") == "woods")
	assert(SCORE.track_for("ironroot_catacombs") == "depths")
	assert(SCORE.track_for("lanternhaven") == "town")
	for stream in [SCORE.EXPLORATION, SCORE.WOODS, SCORE.DEPTHS]:
		assert(is_equal_approx(stream.get_length(), 32.0))
		assert(stream.mix_rate == 16000 and not stream.stereo)
		assert(SCORE.looped(stream).loop_mode == AudioStreamWAV.LOOP_FORWARD)
	assert(SOUND.cue_stream("ebon_aqueduct", 0) == SOUND.WATER_CUE)
	assert(SOUND.cue_stream("sable_archive", 1) == SOUND.DISTANT_CHIME)
	SETTINGS.ensure_loaded()
	var previous_audio: int = SETTINGS.audio_preset
	SETTINGS.audio_preset = 0
	var count: int = 0
	var echo_keys: Array[String] = []
	for id in IDS:
		var packed: PackedScene = load(GAME.ROOMS[id]) as PackedScene
		assert(packed != null)
		var room: Node2D = packed.instantiate() as Node2D
		root.add_child(room)
		var details: Node = room.get_node("Gameplay/QuietDetails")
		assert(details.get_child_count() == 2)
		for prop in details.get_children():
			assert(prop is Node2D and not prop is CollisionObject2D)
			assert(prop.is_in_group("quiet_world_detail") and prop.is_in_group("interactable"))
			assert(not prop.is_processing())
			var memory_key: String = str(prop.get("memory_key"))
			if not memory_key.is_empty():
				assert(ECHOES.accepts(memory_key) and not echo_keys.has(memory_key))
				echo_keys.append(memory_key)
			assert(not str(prop.call("interact")).is_empty())
			assert(str(prop.call("interact")).is_empty() and prop.get("sound") == null)
			prop.call("_process", 5.0)
			assert(not prop.is_processing() and is_zero_approx(float(prop.get("active_left"))))
			assert(not str(prop.call("interact")).is_empty())
			count += 1
		room.free()
	assert(count == 20 and echo_keys.size() == ECHOES.KEYS.size())
	SETTINGS.audio_preset = previous_audio
	print("PASS: original piano streams, 20 unmarked environmental details, cooldown, cleanup and silent settings")
	quit(0)
