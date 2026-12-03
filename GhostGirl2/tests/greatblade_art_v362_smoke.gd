extends SceneTree
const ART=preload("res://scripts/combat/warden_art_v352.gd")
func _initialize() -> void:
	var missing: PackedStringArray=ART.missing_greatblade_atlases()
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(ART.GREATBLADE_ROOT+"manifest_v362.json"))
	assert(manifest is Dictionary)
	for name in manifest["atlases"]:
		var path: String=ART.GREATBLADE_ROOT+str(name)
		if FileAccess.file_exists(path):
			assert(FileAccess.get_sha256(path)==str(manifest["atlases"][name]["sha256"]))
	if missing.is_empty():
		assert(ART.texture(3)!=null and ART.texture(3)!=ART.texture(1))
		for action in ART.ACTION_FILES:
			assert(ART.action_texture(str(action),3)!=null)
			assert(ART.action_texture(str(action),3)!=ART.action_texture(str(action),1))
	elif "--require-greatblade-art" in OS.get_cmdline_user_args():
		push_error("Missing or invalid Greatblade PNGs: "+str(missing))
		quit(1)
		return
	print("Greatblade asset checks; missing: ",missing.size())
	quit()
