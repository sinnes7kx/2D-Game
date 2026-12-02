extends SceneTree
const HUD=preload("res://scripts/hud.gd")
const DIAG=preload("res://scripts/ghost_diagonal_art_v247.gd")
const HEAD=preload("res://scripts/head_cosmetics_v202.gd")
const TREE=preload("res://scripts/fellable_tree_v240.gd")
const PREVIEW=preload("res://scripts/equipment_preview_v1924.gd")
const EQUIP=preload("res://scenes/equipment_panel.tscn")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	for i in range(6):
		var start: float=0.0 if i==0 else HUD.PORTRAIT_BLINK_STOPS[i-1]
		assert(HUD.portrait_blink_index((start+HUD.PORTRAIT_BLINK_STOPS[i])*0.5)==i)
	assert(HUD.portrait_blink_index(-1.0)==-1 and HUD.portrait_blink_index(0.31)==-1)
	var frames: SpriteFrames=SpriteFrames.new()
	var texture: GradientTexture2D=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	for face in ["front","front_left","front_right"]:
		var clip: String="sword_modular_parry_"+face
		frames.add_animation(clip)
		for i in range(8):
			frames.add_frame(clip,texture)
		frames.set_meta("reused_guard_"+clip,face!="front")
	for face in ["front_left","front_right"]:
		assert(DIAG.guard_clip("sword_modular_idle_",face,"front",frames)=="sword_modular_parry_front")
		frames.set_meta("reused_guard_sword_modular_parry_"+face,false)
		assert(DIAG.guard_clip("sword_modular_idle_",face,"front",frames)=="sword_modular_parry_"+face)
	var layer: Transform2D=Transform2D(0.23,Vector2(12,21))
	var art: Transform2D=Transform2D(-0.57,Vector2(3,-9))
	var point: Vector2=Vector2(13,-34)
	var level: Transform2D=layer*HEAD.level_halo_transform(layer,art,point)
	assert(level.origin.is_equal_approx(layer*art*point))
	assert(is_zero_approx(level.x.y) and is_zero_approx(level.y.x))
	var tree: StaticBody2D=TREE.new()
	assert(is_equal_approx(tree.call("standing_height"),245.0))
	assert(is_equal_approx(tree.call("effective_fall_length"),218.75))
	tree.free()
	var panel: Control=EQUIP.instantiate() as Control
	assert(panel.custom_minimum_size.x==232.0)
	var slots: Control=panel.get_node("Layout/EquipmentSlots")
	assert(slots.custom_minimum_size.x==216.0)
	for name in ["Wings","Companion","Helm","Dress","Trinket","Charm","Wand","Sword","Hook"]:
		var slot: Control=slots.get_node(name)
		assert(Rect2(Vector2.ZERO,slots.custom_minimum_size).encloses(Rect2(slot.position,slot.size)))
	assert(is_equal_approx(PREVIEW.fit_scale(Vector2(117,118)),0.5))
	panel.free()
	if ResourceLoader.exists(HUD.PORTRAIT_ATLAS_PATH,"Texture2D"):
		var atlas: Texture2D=load(HUD.PORTRAIT_ATLAS_PATH) as Texture2D
		assert(atlas.get_size()==Vector2(1440,768))
		assert(HUD.portrait_tile(atlas,5,2,Vector2(240,256)).region==Rect2(1200,512,240,256))
	print("PASS: blink timing, southern guard fallback and authored priority, upright halo, larger tree, narrow equipment")
	quit(0)
