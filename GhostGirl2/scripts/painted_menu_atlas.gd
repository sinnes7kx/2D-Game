extends RefCounted
## Recompose the owner's original painted mobile-menu artwork into the RPG's
## existing 320x384 UI atlas. The work is done once per session, never per frame.
const PAINT=preload("res://assets/ui/gothic/dusty_rose_painted_source.webp")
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

# The imported raster contains the actual owner's approved painted corners,
# crest and surface. Recover the silhouette of the black-matted ornaments.
static func _painted_piece(r: Rect2i,w: int,h: int,flower: bool=false) -> Image:
	var im: Image=_crop(PAINT,r)
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			var c: Color=im.get_pixel(x,y)
			var peak: float=maxf(c.r,maxf(c.g,c.b))
			var alpha: float=smoothstep(0.035,0.22,peak)
			var l: float=c.get_luminance()
			c=c.lerp(Color(l*1.04,l*0.99,l*1.02,1.0),0.18 if flower else 0.62)
			if alpha>0.01:
				var recover: float=lerpf(1.0,1.0/maxf(alpha,0.25),0.32)
				c.r=clampf(c.r*recover,0.0,1.0)
				c.g=clampf(c.g*recover,0.0,1.0)
				c.b=clampf(c.b*recover,0.0,1.0)
			c.a=alpha
			im.set_pixel(x,y,c)
	return _scaled(im,w,h)

static func _panel(w: int,h: int,quiet: bool=false,ornament: int=32,arched: bool=false) -> Image:
	var out: Image=_blank(w,h)
	var material: Image=_scaled(_crop(PAINT,Rect2i(144,0,80,40)),w,h)
	var radius: float=3.0 if quiet else 7.0
	for y in range(h):
		for x in range(w):
			var d: float=_rounded_sdf(float(x)+0.5,float(y)+0.5,float(w),float(h),2.0,radius)
			if d>0.5:
				continue
			var lum: float=material.get_pixel(x,y).get_luminance()
			var mid: float=clampf((lum-0.09)*0.40,-0.025,0.05)
			var grain: float=float((x*17+y*23+x*y*3)%13-6)/1200.0
			var c: Color=(Color("1b181e") if quiet else Color("242027")).lightened(maxf(0.0,mid)).darkened(maxf(0.0,-mid))
			c.r=clampf(c.r+grain,0.0,1.0)
			c.g=clampf(c.g+grain,0.0,1.0)
			c.b=clampf(c.b+grain,0.0,1.0)
			var edge: float=-d
			if edge<1.2:
				c=c.lerp(Color("393039"),0.92)
			elif edge<2.1:
				c=c.lerp(Color("897d86") if quiet else Color("b3a5b0"),0.93)
			elif edge<3.1:
				c=c.lerp(Color("51454f"),0.88)
			elif not quiet and edge<4.2:
				c=c.lerp(Color("a395a0"),0.68)
			elif quiet and edge<4.5:
				c=c.lerp(Color("39323a"),0.75)
			c.a=clampf(0.5-d,0.0,1.0)
			out.set_pixel(x,y,c)
	if not quiet:
		var dim: int=mini(ornament,mini(w/3,h/3))
		if dim>4:
			var corner: Image=_painted_piece(Rect2i(0,0,64,64),dim,dim)
			var top: Image=corner.duplicate() as Image
			if arched:
				top=_painted_piece(Rect2i(160,80,64,64),dim,dim)
			_blend(out,top,1,1)
			top.flip_x()
			_blend(out,top,w-dim-1,1)
			corner.flip_y()
			_blend(out,corner,1,h-dim-1)
			corner.flip_x()
			_blend(out,corner,w-dim-1,h-dim-1)
			if ornament>=30:
				var rail: Image=_painted_piece(Rect2i(64,0,64,14),maxi(1,w-2*dim),9)
				_blend(out,rail,dim,0)
				rail.flip_y()
				_blend(out,rail,dim,h-9)
	return out

static func _wide() -> Image:
	var out: Image=_blank(176,72)
	for rect in [Vector4i(13,81,0,31),Vector4i(94,284,31,114),Vector4i(378,81,145,31)]:
		var p: Image=_scaled(_crop(BUTTON,Rect2i(rect.x,0,rect.y,103)),rect.w,72)
		_blend(out,p,rect.z,0)
	for y in range(72):
		for x in range(176):
			var c: Color=out.get_pixel(x,y)
			var l: float=c.get_luminance()
			var alpha: float=c.a
			c=c.lerp(Color(l*1.025,l,l*1.015,alpha),0.56)
			if l<0.24:
				c=c.darkened(0.15)
			c.a=0.0 if alpha<0.045 else alpha
			out.set_pixel(x,y,c)
	return out

static func _rose(w: int,h: int) -> Image:
	return _painted_piece(Rect2i(0,64,96,40),w,h,true)

static func _crest() -> Image:
	var out: Image=_blank(176,55)
	_blend(out,_rose(144,55),16,0)
	return out

static func _meter(stamina: bool) -> Image:
	var out: Image=_scaled(_source(METER),176,19)
	for y in range(19):
		for x in range(176):
			var c: Color=out.get_pixel(x,y)
			var l: float=c.get_luminance()
			out.set_pixel(x,y,Color(l*0.78,l*0.85,l*0.94,c.a) if stamina else Color(l*0.94,l*0.68,l*0.76,c.a))
	return out

static func build_atlas() -> Image:
	var out: Image=_blank(320,384)
	_blend(out,_panel(144,272),0,0)
	_blend(out,_wide(),144,0)
	_blend(out,_panel(112,112,false,15),144,72)
	_blend(out,_crest(),144,184)
	_blend(out,_meter(false),144,240)
	_blend(out,_meter(true),144,260)
	var hotbar: Image=_panel(320,96,false,27)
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
			"grid_frame": im=_panel(96,96,false,13)
			"action": im=_panel(256,256,false,24)
			"window": im=_panel(320,240,false,39)
			"compact": im=_panel(144,144,false,23)
			"inspect": im=_panel(320,240,false,42)
			"relic": im=_panel(192,256,false,48,true)
			_: im=_crest()
		_textures[kind]=ImageTexture.create_from_image(im)
	return _textures[kind]
