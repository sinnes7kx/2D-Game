extends SceneTree
const ART=preload("res://scripts/combat/warden_art_v352.gd")
const TACTICS=preload("res://scripts/combat/warden_tactics_v352.gd")

func _initialize() -> void:
	assert(ART.defense_frame(0.0,0.70)==0)
	assert(ART.defense_frame(0.36,0.70) in [3,4,5])
	assert(ART.defense_frame(0.70,0.70)==7)
	assert(TACTICS.defense_multiplier(TACTICS.GUARD,0.0,true,false)==1.0)
	assert(TACTICS.defense_multiplier(TACTICS.GUARD,0.30,true,false)<1.0)
	assert(TACTICS.defense_multiplier(TACTICS.GUARD,0.69,true,false)==1.0)
	var missing: PackedStringArray=ART.missing_atlases()
	if not missing.is_empty():
		for path in missing:
			print("Missing Warden art: "+path)
		if "--require-warden-art" in OS.get_cmdline_user_args():
			push_error("Install the complete Warden animation pack before the art smoke test.")
			quit(1)
			return
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(ART.ACTION_ROOT+"manifest_v361.json"))
	assert(manifest is Dictionary)
	for name in manifest["atlases"]:
		var path: String=ART.ACTION_ROOT+str(name)
		if FileAccess.file_exists(path):
			assert(FileAccess.get_sha256(path)==str(manifest["atlases"][name]["sha256"]))
	print("Warden timing and asset checks complete. Missing atlases: ",missing.size())
	quit()
