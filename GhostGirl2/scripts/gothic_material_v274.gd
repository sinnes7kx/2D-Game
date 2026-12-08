extends RefCounted
## Cached original raster relief plates. Nine-slice bevels retain their
## thickness at different window sizes. No per-frame texture generation.
static var textures: Dictionary = {}
const PAINTED_MENU = preload("res://scripts/painted_menu_atlas.gd")

static func relief(bg: Color,metal: Color,deep: bool=false) -> Texture2D:
	var key: String = bg.to_html()+":"+metal.to_html()+":"+str(deep)
	if textures.has(key):
		return textures[key]
	var img: Image = Image.create(128,96,false,Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed=274927
	noise.frequency=0.48
	for y in range(96):
		for x in range(128):
			var edge: int = mini(mini(x,127-x),mini(y,95-y))
			var grain: float = noise.get_noise_2d(float(x),float(y))*0.085
			var fissure: float = noise.get_noise_2d(float(x)*0.12,float(y)*0.20)
			var patina: float = -0.035*absf(fissure)+0.018*sin(float(x)*0.21+fissure*4.0)
			var light: float = (0.50-float(y)/95.0)*0.105
			var weave: float = sin(float(x)*1.57)*sin(float(y)*1.57)*0.012
			var tone: float = light+grain+weave+patina
			var c: Color = bg.lightened(tone) if tone>=0.0 else bg.darkened(-tone)
			var lit: bool = x<128-x and x<=y or y<=x and y<96-y
			if edge==0: c=Color("09070c")
			elif edge==1: c=metal.darkened(0.54)
			elif edge==2: c=metal.lightened(0.35 if lit else 0.04)
			elif edge<=4: c=metal.darkened(0.17 if lit else 0.47)
			elif edge==5: c=metal.lightened(0.14)
			elif edge<=7: c=Color("100b12")
			elif edge==8: c=metal.darkened(0.56)
			elif edge==9: c=bg.darkened(0.31)
			elif edge==10: c=bg.lightened(0.075)
			elif deep and edge<15: c=c.darkened(float(15-edge)*0.045)
			elif edge>=15 and edge<19 and (x<23 or x>104) and (y<23 or y>72):
				c=c.lerp(metal,0.19 if (x+y)%3==0 else 0.08)
			img.set_pixel(x,y,c)
	var texture: ImageTexture = ImageTexture.create_from_image(img)
	textures[key]=texture
	return texture

# Use the requested control state as a brightness input. Preserve the
# raster patina and keep the warm accent confined to a restrained tint.
static func plate_tint(bg: Color,edge: Color,deep: bool=false) -> Color:
	var peak: float=maxf(bg.r,maxf(bg.g,bg.b))
	var tone: float=clampf(0.56+peak*1.18-(0.035 if deep else 0.0),0.50,0.97)
	return Color(tone,tone*0.95,tone,1.0).lerp(edge.lightened(0.32),0.045)

static func plate(bg: Color,edge: Color,pad: int=7,deep: bool=false) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture=kit_texture("wide")
	style.modulate_color=plate_tint(bg,edge,deep)
	style.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.set_texture_margin(SIDE_LEFT,28.0)
	style.set_texture_margin(SIDE_RIGHT,28.0)
	style.set_texture_margin(SIDE_TOP,10.0)
	style.set_texture_margin(SIDE_BOTTOM,10.0)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,float(pad))
	return style

# Imported original UI art; use the same material in both physical grids.
const SLOT_ART = preload("res://assets/ui/gothic/engraved_slot.svg")
const DISPLAY_ART = preload("res://assets/ui/gothic/relic_display.svg")
static var _slot_draw_styles: Dictionary = {}

static func slot_style(tint: Color=Color.WHITE,pad: float=3.0) -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=kit_texture("slot")
	style.modulate_color=Color(tint.r*0.57,tint.g*0.62,tint.b*0.72,tint.a)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,8.0)
		style.set_content_margin(side,pad)
	return style

const ACTION_SLOT_ART = preload("res://assets/ui/gothic/painted_action_slot.webp")

static func action_slot_style(tint: Color=Color.WHITE,pad: float=5.0) -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=PAINTED_MENU.texture("action")
	style.modulate_color=Color(tint.r*0.88,tint.g*0.88,tint.b*0.90,tint.a)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,pad)
	return style

static func draw_slot(canvas: CanvasItem,rect: Rect2,ink: Color=Color.WHITE,opacity: float=1.0,selected: bool=false) -> void:
	if rect.size.x<=0.0 or rect.size.y<=0.0:
		return
	var bucket: int=clampi(roundi(opacity*100.0),0,100)
	if not _slot_draw_styles.has(bucket):
		_slot_draw_styles[bucket]=slot_style(Color(1.0,1.0,1.0,float(bucket)/100.0),0.0)
	var style: StyleBoxTexture=_slot_draw_styles[bucket]
	style.draw(canvas.get_canvas_item(),rect)
	if ink!=Color.WHITE or selected:
		var edge: Color=Color("f1bfd5") if selected else ink
		edge.a=opacity*(0.92 if selected else 0.63)
		canvas.draw_rect(rect.grow(-1.0),edge,false,1.8 if selected else 1.0)
		var inset: Rect2=rect.grow(-3.0)
		if inset.size.x>0.0 and inset.size.y>0.0:
			canvas.draw_rect(inset,Color(edge.r,edge.g,edge.b,0.07*opacity))

# The owner-approved clean black grid uses a quiet, continuous bevel
# rather than a separate ornate frame around each empty square.
const CLEAN_GRID_CELL = preload("res://assets/ui/gothic/clean_inventory_cell.png")
const CLEAN_GRID_FRAME = preload("res://assets/ui/gothic/clean_inventory_frame.png")

static func draw_clean_grid_cell(canvas: CanvasItem,rect: Rect2) -> void:
	canvas.draw_texture_rect(PAINTED_MENU.texture("grid_cell"),rect,false)

# Use the full-resolution owner-approved clean raster frame, not the
# 176×72 wide button crop stretched over a large relic presentation well.
static func relic_well_frame() -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=PAINTED_MENU.texture("grid_frame")
	style.modulate_color=Color(0.98,0.94,1.0,1.0)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_texture_margin(side,16.0)
		style.set_content_margin(side,14.0)
	return style

static func clean_grid_frame() -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture=PAINTED_MENU.texture("grid_frame")
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,16.0)
		style.set_content_margin(side,12.0)
	return style

# Socket spacing adapts to narrow stash items; all centers stay inside.
static func socket_positions(rect: Rect2,count: int) -> PackedVector2Array:
	var result: PackedVector2Array=PackedVector2Array()
	if count<=0:
		return result
	var pitch: float=minf(9.0,maxf(0.0,rect.size.x-12.0)/float(maxi(1,count-1)))
	for i in range(count):
		result.append(rect.position+Vector2(rect.size.x-6.0-float(i)*pitch,7.0))
	return result

static func draw_sockets(canvas: CanvasItem,rect: Rect2,item: Variant,opacity: float=1.0) -> void:
	var positions: PackedVector2Array=socket_positions(rect,int(item.sockets))
	var radius: float=3.2 if positions.size()<2 else minf(3.2,positions[0].distance_to(positions[1])*0.43)
	for i in range(positions.size()):
		var at: Vector2=positions[i]
		canvas.draw_circle(at,radius+0.6,Color(0.06,0.045,0.07,opacity))
		var ink: Color=Color("b8d5ff") if i<item.socketed.size() else Color("9b7955")
		ink.a=opacity
		canvas.draw_arc(at,radius,0.0,TAU,14,ink,1.0,true)
		if i<item.socketed.size():
			canvas.draw_circle(at,radius*0.56,ink)

# Static collector accent. Tooltips own animated glitter; the grid never
# schedules continuous redraws merely because rare items are visible.
static func draw_palette_trim(canvas: CanvasItem,rect: Rect2,item: Variant,opacity: float=1.0) -> void:
	if item==null or not (item.has_special_effect() or item.rainbow_skin or item.has_debug_palette_preview()):
		return
	var colors: Array[Color]=item.glow_gradient_colors()
	if colors.size()!=6 or rect.size.x<12.0:
		return
	var start: Vector2=rect.position+Vector2(5.0,rect.size.y-3.0)
	var width: float=(rect.size.x-10.0)/6.0
	for i in range(6):
		var ink: Color=colors[i]
		ink.a=opacity*(0.85 if item.visual_border_tier()==2 else 0.58)
		canvas.draw_line(start+Vector2(float(i)*width,0),start+Vector2(float(i+1)*width,0),ink,1.3,true)

# Actual raster crops from the approved gameplay mockup, not a baked HUD.
const HUD_ATLAS = preload("res://assets/ui/gothic/painted_hud_material.jpg")
const ROSE_TRIM = preload("res://assets/ui/gothic/painted_rose_trim.png")
static var _painted_plate: AtlasTexture
static var _meter_fills: Dictionary = {}

static func painted_plate() -> Texture2D:
	return kit_texture("panel")

static func meter_fill(stamina: bool) -> StyleBoxTexture:
	if not _meter_fills.has(stamina):
		var region: AtlasTexture=kit_texture("stamina" if stamina else "health")
		var style: StyleBoxTexture=StyleBoxTexture.new()
		style.texture=region
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
			style.set_content_margin(side,0.0)
		_meter_fills[stamina]=style
	return _meter_fills[stamina]

# Stable 320x384 region contract. The original file remains available for
# legacy callers; the active atlas is composited once from the approved
# painted mobile menu sources, with transparent silhouettes and no baked text.
const APPROVED_KIT = preload("res://assets/ui/gothic/approved_gothic_kit.webp")
const KIT_REGIONS: Dictionary = {
	"panel":Rect2(0,0,144,272),
	"wide":Rect2(144,0,176,72),
	"slot":Rect2(144,72,112,112),
	"rose":Rect2(144,184,176,55),
	"health":Rect2(144,240,176,19),
	"stamina":Rect2(144,260,176,19),
	"hotbar":Rect2(0,280,320,96),
	"stone":Rect2(32,64,80,164)
}
static var _kit_textures: Dictionary = {}

static func kit_texture(kind: String) -> AtlasTexture:
	if not _kit_textures.has(kind):
		var region: AtlasTexture=AtlasTexture.new()
		region.atlas=PAINTED_MENU.texture("atlas")
		region.region=KIT_REGIONS.get(kind,KIT_REGIONS["wide"])
		region.filter_clip=true
		_kit_textures[kind]=region
	return _kit_textures[kind]

# Long panels keep the original rose-corner artwork, not a tiled ornament.
# Content margins protect headings and item text from the carved border.
static func panel_style(bg: Color,edge: Color,pad: int=12) -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=kit_texture("panel")
	style.modulate_color=Color(0.90,0.85,0.94,1.0).lerp(edge.lightened(0.36),0.045)
	style.set_texture_margin(SIDE_LEFT,42.0)
	style.set_texture_margin(SIDE_RIGHT,42.0)
	style.set_texture_margin(SIDE_TOP,40.0)
	style.set_texture_margin(SIDE_BOTTOM,30.0)
	style.set_content_margin(SIDE_LEFT,float(maxi(15,pad)))
	style.set_content_margin(SIDE_RIGHT,float(maxi(15,pad)))
	style.set_content_margin(SIDE_TOP,float(maxi(40,pad)))
	style.set_content_margin(SIDE_BOTTOM,float(maxi(17,pad)))
	return style

# Full-size, text-free popup art. The separate border supports the existing
# prestige shader; the center stays dark and independent of item content.
const INSPECT_POPUP_ART=preload("res://assets/ui/gothic/inspect_popup_frame.svg")
static func inspect_popup_frame() -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=PAINTED_MENU.texture("inspect")
	style.set_texture_margin(SIDE_LEFT,48.0)
	style.set_texture_margin(SIDE_RIGHT,48.0)
	style.set_texture_margin(SIDE_TOP,30.0)
	style.set_texture_margin(SIDE_BOTTOM,30.0)
	style.set_content_margin(SIDE_LEFT,30.0)
	style.set_content_margin(SIDE_RIGHT,30.0)
	style.set_content_margin(SIDE_TOP,30.0)
	style.set_content_margin(SIDE_BOTTOM,26.0)
	return style

# Baked frame has six empty cells; controls and text remain live children.
static func hotbar_style() -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=kit_texture("hotbar")
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_content_margin(side,0.0)
	return style

# Blackened occupied wells avoid a stretched ornate frame on every tall
# weapon. Retain the imported stone grain and a thin quality outline.
static func draw_item_well(canvas: CanvasItem,rect: Rect2,ink: Color,opacity: float=1.0,selected: bool=false) -> void:
	if not rect.has_area():
		return
	canvas.draw_rect(rect,Color(0.035,0.033,0.045,opacity))
	canvas.draw_texture_rect(kit_texture("stone"),rect,false,Color(0.30,0.33,0.39,opacity*0.64))
	var line: Color=Color("f1bfd5") if selected else ink
	line.a=opacity*(0.95 if selected else 0.72)
	canvas.draw_rect(rect,line,false,1.7 if selected else 1.0)

# Trim transparent icon padding once per texture, not during every hover.
# Only source rectangles are retained; no extra GPU texture allocations.
static var _icon_regions: Dictionary={}
static func icon_region(tex: Texture2D) -> Rect2:
	if tex==null:
		return Rect2()
	var id: int=tex.get_instance_id()
	if _icon_regions.has(id):
		return _icon_regions[id]
	var region: Rect2=Rect2(Vector2.ZERO,tex.get_size())
	var img: Image=tex.get_image()
	if img!=null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		if not img.is_compressed():
			# Ignore faint stray alpha pixels and haze that make the real weapon
			# appear tiny. Scan a bounded thumbnail once per cached texture.
			var original: Vector2=Vector2(img.get_size())
			var factor: float=minf(1.0,128.0/maxf(original.x,original.y))
			var sample: Image=img.duplicate() as Image
			if factor<1.0:
				sample.resize(maxi(1,roundi(original.x*factor)),maxi(1,roundi(original.y*factor)),Image.INTERPOLATE_LANCZOS)
			var tight: Rect2i=visible_alpha_bounds_v355(sample)
			if tight.has_area():
				var ratio: Vector2=original/Vector2(sample.get_size())
				region=Rect2(Vector2(tight.position)*ratio,Vector2(tight.size)*ratio).grow(2.0).intersection(region)
			else:
				var used: Rect2i=img.get_used_rect()
				if used.has_area():
					region=Rect2(used).grow(2.0).intersection(region)
	if _icon_regions.size()>=256:
		_icon_regions.erase(_icon_regions.keys()[0])
	_icon_regions[id]=region
	return region

static func icon_fit(bounds: Rect2,source: Rect2) -> Rect2:
	if not source.has_area():
		return Rect2()
	var available: Vector2=(bounds.size-Vector2(2,2)).max(Vector2.ONE)
	var factor: float=minf(available.x/source.size.x,available.y/source.size.y)
	var dimensions: Vector2=source.size*factor
	return Rect2(bounds.get_center()-dimensions*0.5,dimensions)

# A landscape blade in a 1x3 cell otherwise shrinks to the cell width.
# Rotate only the inventory representation when doing so gives a materially
# larger silhouette. Never mutate the source icon or the item footprint.
static func icon_rotation(bounds: Rect2,source: Rect2) -> float:
	if not source.has_area():
		return 0.0
	var tall_slot := bounds.size.y >= bounds.size.x * 1.35 and source.size.x >= source.size.y * 1.20
	var wide_slot := bounds.size.x >= bounds.size.y * 1.35 and source.size.y >= source.size.x * 1.20
	if not (tall_slot or wide_slot):
		return 0.0
	var available: Vector2=(bounds.size-Vector2(2,2)).max(Vector2.ONE)
	var normal: float=minf(available.x/source.size.x,available.y/source.size.y)
	var turned: float=minf(available.x/source.size.y,available.y/source.size.x)
	return (-PI if tall_slot else PI) * 0.5 if turned > normal * 1.20 else 0.0

static func draw_item_icon(canvas: CanvasItem,tex: Texture2D,bounds: Rect2,opacity: float=1.0) -> void:
	if tex==null:
		return
	var source: Rect2=icon_region(tex)
	if not source.has_area():
		return
	var angle: float=icon_rotation(bounds,source)
	var ink: Color=Color(1,1,1,opacity)
	if is_zero_approx(angle):
		canvas.draw_texture_rect_region(tex,icon_fit(bounds,source),source,ink,false,true)
	else:
		var available: Vector2=(bounds.size-Vector2(2,2)).max(Vector2.ONE)
		var factor: float=minf(available.x/source.size.y,available.y/source.size.x)
		var dimensions: Vector2=source.size*factor
		canvas.draw_set_transform(bounds.get_center(),angle)
		canvas.draw_texture_rect_region(tex,Rect2(-dimensions*0.5,dimensions),source,ink,false,true)
		canvas.draw_set_transform(Vector2.ZERO)

static func visible_alpha_bounds_v355(image: Image) -> Rect2i:
	if image==null or image.is_empty():
		return Rect2i()
	var low: Vector2i=image.get_size()
	var high: Vector2i=Vector2i(-1,-1)
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a>=0.15:
				low=low.min(Vector2i(x,y))
				high=high.max(Vector2i(x,y))
	if high.x<low.x or high.y<low.y:
		return Rect2i()
	return Rect2i(low,high-low+Vector2i.ONE)
