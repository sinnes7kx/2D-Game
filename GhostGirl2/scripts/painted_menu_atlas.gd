extends RefCounted
## Static raster crops from the approved inspection, settings and inventory artwork.
## No runtime pixel generation, no old pink mobile-menu sources.
const ATLAS=preload("res://assets/ui/gothic/approved_gothic_kit.webp")
const PANELS=preload("res://assets/ui/gothic/silver_painted_panels.webp")
static var _textures: Dictionary={}
static func build_atlas() -> Image:
	return ATLAS.get_image()
static func texture(kind: String) -> Texture2D:
	if kind=="atlas":
		return ATLAS
	if not _textures.has(kind):
		var out: AtlasTexture=AtlasTexture.new()
		out.atlas=PANELS
		match kind:
			"window","inspect","relic":
				out.region=Rect2(0,0,320,240)
			"compact":
				out.region=Rect2(0,240,144,144)
			"grid_frame":
				out.region=Rect2(144,240,96,96)
			"grid_cell":
				out.region=Rect2(240,240,64,64)
			"action":
				out.atlas=ATLAS
				out.region=Rect2(144,72,112,112)
			_:
				out.atlas=ATLAS
				out.region=Rect2(144,184,176,55)
		out.filter_clip=true
		_textures[kind]=out
	return _textures[kind]
