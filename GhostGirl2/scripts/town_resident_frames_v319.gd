extends RefCounted
## v319 painted NPC atlases: four 128x144 cells per row.
const CELL: Vector2i = Vector2i(128, 144)
const SIZE: Vector2i = Vector2i(512, 864)
const ROWS: Array[String] = ["idle_front", "idle_back", "idle_right", "walk_front", "walk_back", "walk_right"]
const ASSET_DIR: String = "res://assets/world/residents/"

static func atlas_path(resident_id: String) -> String:
	return ASSET_DIR + resident_id.to_lower() + "_v319.png"

static func build(atlas: Texture2D) -> SpriteFrames:
	if atlas == null or atlas.get_size() != Vector2(SIZE):
		return null
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in range(ROWS.size()):
		var animation: StringName = StringName(ROWS[row])
		frames.add_animation(animation)
		frames.set_animation_loop(animation, true)
		frames.set_animation_speed(animation, 2.0 if row < 3 else 6.0)
		var left: StringName = &""
		if row == 2 or row == 5:
			left = &"idle_left" if row == 2 else &"walk_left"
			frames.add_animation(left)
			frames.set_animation_loop(left, true)
			frames.set_animation_speed(left, 2.0 if row < 3 else 6.0)
		for column in range(4):
			var cell: AtlasTexture = AtlasTexture.new()
			cell.atlas = atlas
			cell.region = Rect2(column * CELL.x, row * CELL.y, CELL.x, CELL.y)
			cell.filter_clip = true
			frames.add_frame(animation, cell)
			if left != &"":
				frames.add_frame(left, cell)
	return frames

static func load_frames(resident_id: String) -> SpriteFrames:
	var path: String = atlas_path(resident_id)
	if not ResourceLoader.exists(path, "Texture2D"):
		return null
	return build(load(path) as Texture2D)
