extends RefCounted
## Original heavy bodies restored from the preceding row's lost crown.
## The body is translated intact; this table measures the recovered cells,
## not the differently posed light source. Wrist positions are visual
## estimates pending live weapon alignment review.
const ROOT: String = "res://assets/ghost/cardinal_actions_v299/"
const FACES: Array[String] = ["front","back","left","right"]
const GUIDES: Dictionary = {
	"front": [
		[[111,141],[179,140]],[[151,116],[171,116]],[[148,111],[181,113]],[[178,102],[207,84]],
		[[],[202,120]],[[],[202,120]],[[],[177,134]],[[111,141],[179,140]]],
	"back": [
		[[],[]],[[],[190,111]],[[],[198,93]],[[],[207,89]],
		[[],[216,117]],[[],[216,117]],[[],[]],[[],[]]],
	"left": [
		[[106,143],[]],[[119,124],[]],[[122,120],[]],[[85,96],[]],
		[[90,124],[]],[[90,124],[]],[[105,146],[]],[[106,143],[]]],
	"right": [
		[[],[177,135]],[[],[173,115]],[[],[174,104]],[[],[187,92]],
		[[],[201,114]],[[],[201,114]],[[],[179,126]],[[],[177,135]]]
}
static var _rows: Dictionary = {}

static func path_for(face: String,index: int) -> String:
	return ROOT+"heavy_%s_%02d.png" % [face,index]

static func row(face: String) -> Array:
	if not FACES.has(face):
		return []
	if _rows.has(face):
		return _rows[face]
	var tiles: Array[Texture2D] = []
	for i in range(8):
		var path: String = path_for(face,i)
		if not ResourceLoader.exists(path,"Texture2D"):
			return []
		var tile: Texture2D = load(path) as Texture2D
		if tile==null or tile.get_size()!=Vector2(256,220):
			return []
		tiles.append(tile)
	_rows[face]=tiles
	return tiles

static func texture(face: String,index: int) -> Texture2D:
	var tiles: Array = row(face)
	return tiles[clampi(index,0,7)] as Texture2D if tiles.size()==8 else null

static func wrist(face: String,index: int,hand: int) -> Vector2:
	if not GUIDES.has(face) or hand not in [0,1]:
		return Vector2.INF
	var p: Array = GUIDES[face][clampi(index,0,7)][hand]
	return Vector2.INF if p.is_empty() else Vector2(float(p[0])-128.0,float(p[1])-110.0)
