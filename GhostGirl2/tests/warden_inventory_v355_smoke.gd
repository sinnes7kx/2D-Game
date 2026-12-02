extends SceneTree
const ART = preload("res://scripts/combat/warden_art_v352.gd")
const UI = preload("res://scripts/ui/painted_hud.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const GRID = preload("res://scripts/inventory_grid.gd")

func _initialize() -> void:
	assert(ART.action_region(Vector2.DOWN,0)==Rect2(0,0,256,256))
	assert(ART.action_region(Vector2.LEFT,7)==Rect2(1792,768,256,256))
	assert(ART.phase_frame(0.0,0,3)==0 and ART.phase_frame(1.0,0,3)==3)
	assert(ART.phase_frame(1.0,4,5)==5 and ART.phase_frame(1.0,0,7)==7)
	assert(GRID.COLS==11 and GRID.ROWS==6 and GRID.CELL==46.0)
	var image:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(50,20,16,92),Color.WHITE)
	image.set_pixel(0,0,Color(1,1,1,0.02))
	assert(MATERIAL.visible_alpha_bounds_v355(image)==Rect2i(50,20,16,92))
	var left:=Vector2(272,300)
	var right:=Vector2(532,360)
	for screen in [Vector2(800,600),Vector2(1280,720),Vector2(1920,1080)]:
		var plan: Dictionary=UI.inventory_layout(screen,left,right)
		var fit: float=plan["scale"]
		var a: Vector2=plan["left"]
		var b: Vector2=plan["right"]
		assert(a.x>=0.0 and b.x+right.x*fit<=screen.x and b.y+right.y*fit<=screen.y)
		assert(a.x+left.x*fit<b.x)
	assert(float(UI.inventory_layout(Vector2(1280,720),left,right)["scale"])>1.0)
	for action in ["slash","evade","death"]:
		var atlas: Texture2D=ART.action_texture(action)
		if atlas!=null:
			assert(atlas.get_size()==Vector2(2048,1024))
	print("Warden animation and inventory layout v355 checks complete")
	quit()
