extends SceneTree
const LENS=preload("res://scripts/collector_lens_v179.gd")
const MAT=preload("res://scripts/gothic_material_v274.gd")
const ROLL=preload("res://scripts/special_effect_roll_v303.gd")
const CHOICES=preload("res://scripts/visual_choices_v216.gd")
const INV=preload("res://scripts/inventory.gd")
const ITEM=preload("res://items/vesper_rapier.tres")
class OverflowFixture extends "res://scripts/inventory.gd":
	var full: bool=true
	func _first_open(item: GhostItemInstance) -> Vector2i:
		return Vector2i(-1,-1) if full else super._first_open(item)

func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	var well: StyleBoxTexture=MAT.relic_well_frame()
	assert(well.texture==MAT.CLEAN_GRID_FRAME)
	assert(well.get_texture_margin(SIDE_LEFT)==16.0)
	for i in range(50):
		assert(ROLL.valid_code(LENS.coherent_palette(str(i))))
	if OS.is_debug_build():
		var bag: Node=INV.new()
		var item: GhostItemInstance=GhostItemGenerator.create(ITEM,32909,"normal")
		bag.contents.append(item)
		bag.grid_positions.append(Vector2i.ZERO)
		var original: Dictionary=bag._serialize_item(item,Vector2i.ZERO)
		var stats: Dictionary=item.all_stats()
		var lens: Control=LENS.new()
		root.add_child(lens)
		lens.call("bind_inventory",bag)
		lens.call("open_item",item)
		assert(lens.call("_admin_allowed"))
		assert(lens.find_child("InspectPaletteWorkshop",true,false)==null)
		for category in range(1,9):
			lens.call("_set_admin_choice","debug_effect_category_v329",category)
			assert(item.collector_appearance()["special_effect"]==category)
			assert(CHOICES.effect_scale(item)>0.0)
		lens.call("_set_admin_choice","debug_lens_border_v329",0)
		lens.call("_apply_palette","777888")
		assert(item.debug_effect_category_v329==8 and item.debug_lens_border_v329==0)
		lens.call("_set_admin_choice","debug_lens_border_v329",2)
		assert(item.visual_border_tier()==2 and item.collector_appearance()["special_effect"]==8)
		lens.call("_apply_palette","")
		assert(item.visual_border_tier()==2 and not item.has_debug_palette_preview())
		lens.call("_undo_palette")
		assert(item.debug_palette_code=="777888" and item.visual_border_tier()==2)
		lens.call("_set_admin_choice","debug_color_mode",3)
		assert(item.collector_appearance()["color_mode"]==3)
		lens.call("_set_admin_choice","debug_effect_category_v329",0)
		assert(CHOICES.effect_scale(item)==0.0)
		lens.call("_reset_admin")
		assert(item.debug_effect_category_v329==-1 and not item.has_debug_palette_preview())
		assert(item.all_stats()==stats and bag._serialize_item(item,Vector2i.ZERO)==original)
		lens.free()
		bag.free()
	if OS.is_debug_build():
		var fixture: OverflowFixture=OverflowFixture.new()
		fixture.ground_initialized=true
		var prior: bool=INV.palette_lab_active
		var dropped: GhostItemInstance=fixture.spawn_palette_test_item(ITEM,"rare",false,123456,"","test_room",Vector2(20,30),"777888",2)
		assert(dropped!=null and fixture.contents.is_empty() and fixture.ground_drops.size()==1)
		var key: String=fixture.last_admin_drop_id
		assert(key.begins_with("admin_") and fixture.is_palette_lab_active() and not fixture.save_game())
		assert(fixture.ground_record_item(fixture.ground_drops[0])==dropped)
		assert(dropped.debug_palette_code=="777888")
		assert(fixture.collect_ground(key,"test_room")==null and fixture.ground_drops.size()==1)
		fixture.full=false
		assert(fixture.collect_ground(key,"wrong_room")==null)
		assert(fixture.collect_ground(key,"test_room")==dropped)
		assert(fixture.contents.size()==1 and fixture.ground_drops.is_empty())
		assert(fixture.collect_ground(key,"test_room")==null)
		assert(not fixture.admin_ground_instances.has(key))
		INV.palette_lab_active=prior
		fixture.free()
	print("PASS: clean relic frame, coherent palettes, independent debug effect, original roll preservation")
	quit(0)
