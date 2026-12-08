extends RefCounted
## Recompose the owner's original painted mobile-menu artwork into the RPG's
## existing 320x384 UI atlas. The work is done once per session, never per frame.
const BUTTON=preload("res://assets/ui/gothic/painted_source/menu_button.webp")
const FRAME=preload("res://assets/ui/gothic/painted_source/settings_frame.webp")
const CREST=preload("res://assets/ui/gothic/painted_source/pause_crest.webp")
const ROSE=preload("res://assets/ui/gothic/painted_source/slider_rose.webp")
const METER=preload("res://assets/ui/gothic/painted_source/slider_fill.webp")
const MIST=preload("res://assets/ui/gothic/painted_source/portrait_mist.webp")

static var _images: Dictionary={}
static var _textures: Dictionary={}

static func _source(tex: Texture2D) -> Image:
	var key: int=tex.get_instance_id()
	if not _images.has(key):
		var im: Image=tex.get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		_images[key]=im
	return _images[key]

static func _blank(w: int,h: int) -> Image:
	var im: Image=Image.create(w,h,false,Image.FORMAT_RGBA8)
	im.fill(Color.TRANSPARENT)
	return im

static func _crop(tex: Texture2D,r: Rect2i) -> Image:
	return _source(tex).get_region(r)

static func _scaled(im: Image,w: int,h: int) -> Image:
	var out: Image=im.duplicate() as Image
	out.resize(w,h,Image.INTERPOLATE_CUBIC)
	return out

static func _blend(dst: Image,src: Image,x: int,y: int) -> void:
	dst.blend_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),Vector2i(x,y))

static func _isolate(im: Image,lo: float,hi: float) -> Image:
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			var c: Color=im.get_pixel(x,y)
			c.a*=smoothstep(lo,hi,c.get_luminance())
			im.set_pixel(x,y,c)
	return im

static func _rounded_sdf(x: float,y: float,w: float,h: float,inset: float,r: float) -> float:
	var p: Vector2=Vector2(absf(x-w*0.5),absf(y-h*0.5))
	var q: Vector2=p-Vector2(w*0.5-inset-r,h*0.5-inset-r)
	return q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.0)-r

static func _panel(w: int,h: int,quiet: bool=false) -> Image:
	var out: Image=_blank(w,h)
	var material: Image=_scaled(_crop(BUTTON,Rect2i(88,29,294,45)),w,h)
	var mist: Image=_scaled(_source(MIST),w,h)
	var radius: float=3.0 if quiet else 7.0
	for y in range(h):
		for x in range(w):
			var px: float=float(x)+0.5
			var py: float=float(y)+0.5
			var d: float=_rounded_sdf(px,py,float(w),float(h),3.0,radius)
			if d>1.0:
				continue
			var u: float=float(x)/float(maxi(1,w-1))
			var v: float=float(y)/float(maxi(1,h-1))
			var factor: float=(0.72+0.12*sin(v*PI)+0.07*cos((u-0.5)*PI))*(0.75 if quiet else 1.0)
			var grain: float=(mist.get_pixel(x,y).get_luminance()-0.5)*(7.0 if quiet else 19.0)/255.0
			var wave: float=sin(u*9.0+v*5.0)/255.0
			var c: Color=material.get_pixel(x,y)
			c=Color(clampf(c.r*factor+grain*0.92+wave*3.0,0.0,1.0),clampf(c.g*factor+grain*0.76+wave*2.0,0.0,1.0),clampf(c.b*factor+grain*1.05+wave*4.0,0.0,1.0),clampf(0.5-d,0.0,1.0))
			var outer: float=1.0-smoothstep(0.55,1.4,absf(d))
			var edge: Color=Color("4b2f41")
			c=c.lerp(edge,outer*0.85)
			var inner: float=1.0-smoothstep(0.4,1.05,absf(d+2.0))
			c=c.lerp(Color("634c5d") if quiet else Color("ae8095"),inner*0.90)
			var recess: float=1.0-smoothstep(0.35,0.9,absf(d+4.0))
			c=c.lerp(Color("493546"),recess*0.7)
			c.a=clampf(0.5-d,0.0,1.0)
			out.set_pixel(x,y,c)
	if not quiet:
		var cw: int=mini(48,w/3)
		var ch: int=mini(29,h/3)
		for bottom in [false,true]:
			var r: Rect2i=Rect2i(60,836 if bottom else 15,162,92)
			var piece: Image=_scaled(_isolate(_crop(FRAME,r),0.13,0.32),cw,ch)
			var y: int=h-ch-1 if bottom else 1
			_blend(out,piece,1,y)
			piece.flip_x()
			_blend(out,piece,w-cw-1,y)
	return out

static func _wide() -> Image:
	var out: Image=_blank(176,72)
	for rect in [Vector4i(13,81,0,31),Vector4i(94,284,31,114),Vector4i(378,81,145,31)]:
		var p: Image=_scaled(_crop(BUTTON,Rect2i(rect.x,0,rect.y,103)),rect.w,72)
		_blend(out,p,rect.z,0)
	for y in range(72):
		for x in range(176):
			var c: Color=out.get_pixel(x,y)
			if c.a<12.0/255.0:
				c.a=0.0
				out.set_pixel(x,y,c)
	return out

static func _rose(w: int,h: int) -> Image:
	var im: Image=_source(ROSE).duplicate() as Image
	return _scaled(_isolate(im,0.06,0.18),w,h)

static func _crest() -> Image:
	# Use just the left ornamental strip and mirror it: no castle or sky.
	var out: Image=_blank(176,55)
	var wing: Image=_scaled(_isolate(_crop(CREST,Rect2i(0,21,111,31)),0.17,0.37),76,24)
	_blend(out,wing,0,21)
	wing.flip_x()
	_blend(out,wing,100,21)
	_blend(out,_rose(42,42),67,5)
	return out

static func _meter(stamina: bool) -> Image:
	var out: Image=_scaled(_source(METER),176,19)
	for y in range(19):
		for x in range(176):
			var c: Color=out.get_pixel(x,y)
			var l: float=c.get_luminance()
			out.set_pixel(x,y,Color(l*0.78,l*0.74,l,c.a) if stamina else Color(l,l*0.68,l*0.80,c.a))
	return out

static func build_atlas() -> Image:
	var out: Image=_blank(320,384)
	_blend(out,_panel(144,272),0,0)
	_blend(out,_wide(),144,0)
	_blend(out,_panel(112,112),144,72)
	_blend(out,_crest(),144,184)
	_blend(out,_meter(false),144,240)
	_blend(out,_meter(true),144,260)
	var hotbar: Image=_panel(320,96)
	var slot: Image=_panel(42,64,true)
	for i in range(6):
		_blend(hotbar,slot,32+i*43,16)
	var side_rose: Image=_rose(23,23)
	_blend(hotbar,side_rose,3,36)
	_blend(hotbar,side_rose,294,36)
	_blend(out,hotbar,0,280)
	return out

static func texture(kind: String) -> Texture2D:
	if not _textures.has(kind):
		var im: Image
		match kind:
			"atlas": im=build_atlas()
			"grid_cell": im=_panel(64,64,true)
			"grid_frame": im=_panel(96,96)
			"action": im=_panel(256,256)
			"inspect": im=_panel(320,192)
			_: im=_crest()
		_textures[kind]=ImageTexture.create_from_image(im)
	return _textures[kind]
