extends SceneTree
const SCORE=preload("res://scripts/world/continuous_score_v315.gd")
const RAW_DB: Dictionary={"town":-24.3646,"exploration":-16.7013,"woods":-16.3165,"depths":-16.5875,"ashen":-19.3223}

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	for key in RAW_DB:
		for level in [0.1,0.25,0.5,1.0]:
			var measured: float=float(RAW_DB[key])+SCORE.score_volume_db_v368(key,level)
			var reference: float=float(RAW_DB["town"])+SCORE.score_volume_db_v368("town",level)
			assert(absf(measured-reference)<0.02)
		assert(SCORE.score_volume_db_v368(key,0.0)<=-92.0)
		assert(SCORE.score_volume_db_v368(key,0.25)<SCORE.score_volume_db_v368(key,0.5))
	assert(SCORE.track_for("lanternhaven_east_house")=="town")
	assert(SCORE.track_for("moonthorn_woods")=="woods")
	assert(SCORE.track_for("moonwake_crypt")=="depths")
	assert(SCORE.track_for("catacomb_ashen_entry")=="ashen")
	assert(SCORE.track_for("catacomb_ashen_sanctum") == "vigil")
	var vigil_active_db := -25.2636 + SCORE.score_volume_db_v368("vigil", 1.0)
	var ashen_active_db := float(RAW_DB["ashen"]) + SCORE.score_volume_db_v368("ashen", 1.0)
	assert(vigil_active_db < ashen_active_db and vigil_active_db > ashen_active_db - 2.0)
	var score := SCORE.new()
	score.set_room("catacomb_ashen_entry")
	root.add_child(score)
	score.set_process(false)
	var ashen: AudioStream = score.stream
	score.set_room("catacomb_ashen_cistern")
	assert(score.stream == ashen and score.requested_track == "ashen")
	score.set_room("catacomb_ashen_sanctum")
	score._process(2.0)
	assert(score.current_track == "vigil" and score.stream != ashen)
	var vigil: AudioStreamWAV = score.stream
	assert(vigil.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	assert(is_equal_approx(vigil.get_length(), 65.4545625))
	assert(vigil.loop_end == 1047273)
	assert(get_nodes_in_group("continuous_score_v315").size() == 1)
	score.set_room("catacomb_ashen_watch")
	score._process(2.0)
	assert(score.current_track == "ashen" and score.stream == ashen)
	score.free()
	print("PASS: score gain, shared dungeon loop and Sanctum reprise transitions")
	quit()
