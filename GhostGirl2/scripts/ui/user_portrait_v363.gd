extends RefCounted
## Original user-supplied 8-column, 9-row portrait. No generated substitutes.
const PATH: String="res://assets/ui/ghost_portrait_user_v363.png"
const CELL: Vector2i=Vector2i(192,208)
const SHEET_SIZE: Vector2i=Vector2i(1536,1872)
const ROW_COUNTS: Array[int]=[6,8,8,4,5,8,6,6,6]
const BLINK_STOPS: Array[float]=[0.045,0.090,0.135,0.195,0.250,0.295,0.340,0.385]

static func load_sheet() -> Texture2D:
	if not ResourceLoader.exists(PATH,"Texture2D"):
		return null
	var sheet: Texture2D=load(PATH) as Texture2D
	return sheet if sheet!=null and sheet.get_size()==Vector2(SHEET_SIZE) else null

static func row_frames(sheet: Texture2D,row: int) -> Array[Texture2D]:
	var result: Array[Texture2D]=[]
	if sheet==null or sheet.get_size()!=Vector2(SHEET_SIZE) or row<0 or row>=ROW_COUNTS.size():
		return result
	for column in range(ROW_COUNTS[row]):
		var tile:=AtlasTexture.new()
		tile.atlas=sheet
		tile.region=Rect2(Vector2(Vector2i(column,row)*CELL),Vector2(CELL))
		tile.filter_clip=true
		result.append(tile)
	return result

static func idle_index(age: float) -> int:
	return posmod(floori(maxf(age,0.0)/0.28),ROW_COUNTS[0])

static func blink_index(age: float) -> int:
	if age<0.0:
		return -1
	for i in range(BLINK_STOPS.size()):
		if age<BLINK_STOPS[i]:
			return i
	return -1
