extends SceneTree
const ANCHORS=preload("res://scripts/horn_anchors_v268.gd")
const GLOW=preload("res://scripts/cosmetics/wearable_glow_v357.gd")
func _initialize() -> void:
	var image:=Image.create(256,220,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(105,44,55,49),Color("d9d4df"))
	image.fill_rect(Rect2i(72,2,2,95),Color.WHITE)
	var roots: PackedVector2Array=ANCHORS.measure_action_v357(image,"front")
	assert(roots.size()==2 and roots[0].y>=44.0)
	var item:=GhostItemInstance.new()
	item.definition=GhostItemData.new()
	item.definition.item_id="wearable_test"
	item.definition.equip_slot="dress"
	item.item_seed=12345
	var before: String=item.cosmetic_uid
	if OS.is_debug_build():
		assert(item.preview_top_effects_v357())
		assert(item.debug_palette_code=="000000" and item.debug_collector_tier==6 and item.visual_effect_category()==4)
		assert(item.cosmetic_uid==before and item.item_seed==12345 and not item.has_special_effect())
		var look: Dictionary=GLOW.profile(item)
		assert(int(look["tier"])==6 and int(look["category"])==4)
		assert(item.clear_debug_appearance_v329())
	print("Wearable preview and anchor checks complete")
	quit()
