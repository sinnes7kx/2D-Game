extends RefCounted
## Painted NPC atlases: eight preferred or four legacy 128x144 cells per row.
const CELL: Vector2i = Vector2i(128, 144)
const SIZE: Vector2i = Vector2i(512, 864)
const SIZE_EIGHT: Vector2i = Vector2i(1024, 864)
const ROWS: Array[String] = ["idle_front", "idle_back", "idle_right", "walk_front", "walk_back", "walk_right"]
const ASSET_DIR: String = "res://assets/world/residents/"

static func atlas_path(resident_id: String) -> String:
	return ASSET_DIR + resident_id.to_lower() + "_v319.png"

static func frame_columns(size: Vector2) -> int:
	if size==Vector2(SIZE_EIGHT):
		return 8
	return 4 if size==Vector2(SIZE) else 0

static func build(atlas: Texture2D) -> SpriteFrames:
	if atlas == null:
		return null
	var columns: int = frame_columns(atlas.get_size())
	if columns==0:
		return null
	var idle_rate: float = 4.0 if columns==8 else 2.0
	var walk_rate: float = 20.0 if columns==8 else 6.0
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for row in range(ROWS.size()):
		var animation: StringName = StringName(ROWS[row])
		frames.add_animation(animation)
		frames.set_animation_loop(animation, true)
		frames.set_animation_speed(animation, idle_rate if row < 3 else walk_rate)
		var left: StringName = &""
		if row == 2 or row == 5:
			left = &"idle_left" if row == 2 else &"walk_left"
			frames.add_animation(left)
			frames.set_animation_loop(left, true)
			frames.set_animation_speed(left, idle_rate if row < 3 else walk_rate)
		for column in range(columns):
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
