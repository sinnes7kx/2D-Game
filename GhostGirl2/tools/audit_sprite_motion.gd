extends SceneTree
## Offline source-art diagnostics. No gameplay pixel readback or art mutation.
## Bounds are silhouette proxies, not proof of planted feet or anatomical quality.

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--self-test"):
		_self_test()
		quit(0)
		return
	var path: String = "res://resources/ghost_girl_frames.tres"
	for arg in args:
		if arg.begins_with("--resource="):
			path = arg.trim_prefix("--resource=")
	var frames: SpriteFrames = load(path) as SpriteFrames
	if frames == null:
		push_error("Unable to load SpriteFrames: " + path)
		quit(2)
		return
	var report: Dictionary = {"resource":path,"scope":"source resource only","clips":{}}
	for name in frames.get_animation_names():
		report["clips"][str(name)] = inspect(frames, str(name))
	print(JSON.stringify(report, "\t"))
	quit(0)

static func inspect(frames: SpriteFrames, clip: String) -> Dictionary:
	var report: Dictionary = {"frame_count":0,"unique_pixels":0,"empty_or_unreadable":[],"duplicate_frames":[],"size_mismatches":[],"canvas_edges":[],"bounds":[],"bottom_y_range":0}
	if frames == null or not frames.has_animation(clip):
		return report
	var seen: Array[PackedByteArray] = []
	var first_size := Vector2i.ZERO
	var min_bottom: int = 2147483647
	var max_bottom: int = 0
	var count: int = frames.get_frame_count(clip)
	report["frame_count"] = count
	for i in range(count):
		var texture: Texture2D = frames.get_frame_texture(clip,i)
		var image: Image = texture.get_image() if texture != null else null
		if image == null or image.is_empty():
			report["empty_or_unreadable"].append(i)
			continue
		if image.is_compressed() and image.decompress() != OK:
			report["empty_or_unreadable"].append(i)
			continue
		image.convert(Image.FORMAT_RGBA8)
		var size: Vector2i = image.get_size()
		if first_size == Vector2i.ZERO:
			first_size = size
		elif size != first_size:
			report["size_mismatches"].append(i)
		var bounds: Rect2i = image.get_used_rect()
		if not bounds.has_area():
			report["empty_or_unreadable"].append(i)
			continue
		var pixels: PackedByteArray = image.get_data()
		if seen.has(pixels):
			report["duplicate_frames"].append(i)
		else:
			seen.append(pixels)
		report["bounds"].append([i,bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y])
		if bounds.position.x == 0 or bounds.position.y == 0 or bounds.end.x == size.x or bounds.end.y == size.y:
			report["canvas_edges"].append(i)
		min_bottom = mini(min_bottom,bounds.end.y)
		max_bottom = maxi(max_bottom,bounds.end.y)
	report["unique_pixels"] = seen.size()
	if not report["bounds"].is_empty():
		report["bottom_y_range"] = max_bottom - min_bottom
	return report

func _self_test() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("walk_front")
	var a := Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
	a.fill_rect(Rect2i(4,4,4,8),Color.WHITE)
	var b: Image = a.duplicate() as Image
	b.fill_rect(Rect2i(8,12,2,2),Color.WHITE)
	var empty := Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
	var edge := Image.create_empty(20,16,false,Image.FORMAT_RGBA8)
	edge.fill_rect(Rect2i(0,4,2,8),Color.WHITE)
	for image in [a,a,b,empty,edge]:
		frames.add_frame("walk_front",ImageTexture.create_from_image(image))
	var report: Dictionary = inspect(frames,"walk_front")
	assert(report["frame_count"] == 5)
	assert(report["unique_pixels"] == 3)
	assert(report["duplicate_frames"] == [1])
	assert(report["empty_or_unreadable"] == [3])
	assert(report["size_mismatches"] == [4])
	assert(report["canvas_edges"] == [4])
	assert(report["bottom_y_range"] == 2)
	assert(inspect(frames,"missing")["frame_count"] == 0)
	print("PASS sprite motion audit: 8 checks")
