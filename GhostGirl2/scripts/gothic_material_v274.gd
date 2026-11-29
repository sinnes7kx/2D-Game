extends RefCounted
## Cached original raster relief plates. Nine-slice bevels retain their
## thickness at different window sizes. No per-frame texture generation.
static var textures: Dictionary = {}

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

static func plate(bg: Color,edge: Color,pad: int=7,deep: bool=false) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture=relief(bg,edge,deep)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,11.0)
		style.set_content_margin(side,float(pad))
	return style

# Imported original UI art; use the same material in both physical grids.
const SLOT_ART = preload("res://assets/ui/gothic/engraved_slot.svg")
const DISPLAY_ART = preload("res://assets/ui/gothic/relic_display.svg")

static func slot_style(tint: Color=Color.WHITE,pad: float=3.0) -> StyleBoxTexture:
	var style: StyleBoxTexture=StyleBoxTexture.new()
	style.texture=SLOT_ART
	style.modulate_color=tint
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		style.set_texture_margin(side,6.0)
		style.set_content_margin(side,pad)
	return style

static func draw_slot(canvas: CanvasItem,rect: Rect2,ink: Color=Color.WHITE,opacity: float=1.0,selected: bool=false) -> void:
	if rect.size.x<=0.0 or rect.size.y<=0.0:
		return
	canvas.draw_texture_rect(SLOT_ART,rect,false,Color(1.0,1.0,1.0,opacity))
	if ink!=Color.WHITE or selected:
		var edge: Color=Color("dfbd89") if selected else ink
		edge.a=opacity*(0.92 if selected else 0.63)
		canvas.draw_rect(rect.grow(-1.0),edge,false,1.8 if selected else 1.0)
		var inset: Rect2=rect.grow(-3.0)
		if inset.size.x>0.0 and inset.size.y>0.0:
			canvas.draw_rect(inset,Color(edge.r,edge.g,edge.b,0.07*opacity))

static func draw_sockets(canvas: CanvasItem,rect: Rect2,item: Variant,opacity: float=1.0) -> void:
	for i in range(int(item.sockets)):
		var at: Vector2=rect.position+Vector2(rect.size.x-7.0-float(i)*9.0,7.0)
		canvas.draw_circle(at,3.8,Color(0.06,0.045,0.07,opacity))
		var ink: Color=Color("b8d5ff") if i<item.socketed.size() else Color("9b7955")
		ink.a=opacity
		canvas.draw_arc(at,3.2,0.0,TAU,14,ink,1.0,true)
		if i<item.socketed.size():
			canvas.draw_circle(at,1.8,ink)
