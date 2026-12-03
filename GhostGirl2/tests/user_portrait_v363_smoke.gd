extends SceneTree
const ART=preload("res://scripts/ui/user_portrait_v363.gd")
func _initialize() -> void:
	assert(ART.idle_index(0.0)==0)
	assert(ART.idle_index(0.29)==1)
	assert(ART.idle_index(1.70)==0)
	assert(ART.blink_index(0.0)==0 and ART.blink_index(0.375)==7)
	assert(ART.blink_index(0.39)==-1)
	var sheet: Texture2D=ART.load_sheet()
	if sheet!=null:
		assert(FileAccess.get_sha256(ART.PATH)=="1ed8f9b5f015fed68e29626ca83a69fc4f24e896de7a9bbe88ccec333b1194c2")
		var total: int=0
		for row in range(9):
			var frames: Array[Texture2D]=ART.row_frames(sheet,row)
			assert(frames.size()==ART.ROW_COUNTS[row])
			for frame in frames:
				assert(frame.get_size()==Vector2(192,208))
			total+=frames.size()
		assert(total==57)
	elif "--require-user-portrait" in OS.get_cmdline_user_args():
		push_error("Install the original user portrait PNG.")
		quit(1)
		return
	print("User portrait idle and blink checks complete")
	quit()
