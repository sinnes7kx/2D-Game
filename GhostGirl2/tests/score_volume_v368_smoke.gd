extends SceneTree
const SCORE=preload("res://scripts/world/continuous_score_v315.gd")
const RAW_DB: Dictionary={"town":-24.3646,"exploration":-16.7013,"woods":-16.3165,"depths":-16.5875,"ashen":-19.3223}

func _initialize() -> void:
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
	print("PASS: score gain calibration and room track routing")
	quit()
