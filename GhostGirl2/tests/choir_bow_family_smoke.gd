extends SceneTree
const FORGE = preload("res://scripts/bow_dagger_forge_v238.gd")
const MODEL = preload("res://scripts/collector_lens_model_v179.gd")
const INVENTORY = preload("res://scripts/inventory.gd")
const PATHS: Array[String] = ["thornrose_bow","moonveil_bow","blackthorn_bow_v234","reliquary_silver_bow_v234","winterthorn_bow","cinder_yew_bow","dawnlace_bow","v132/lament_moonbow","v135/rafterfall_moonbow","v136/mourning_girder_bow","v137/choral_moonbow","v138/sunlace_longbow","v202_fletcher_moonflight_bow","mourning_yew_bow_v238","vesper_recurve_bow_v238","frostveil_bow_v277"]
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	var bag: Node = INVENTORY.new()
	var model: Node2D = MODEL.new()
	root.add_child(model)
	var signatures: Dictionary = {}
	for path in PATHS:
		var data: GhostItemData = load("res://items/"+path+".tres")
		assert(data!=null and data.weapon_style=="bow")
		var item: GhostItemInstance = GhostItemGenerator.create(data,51300,"unique")
		assert(item.uses_forge_bow())
		var saved: Dictionary = bag._serialize_item(item,Vector2i.ZERO)
		var points: Array[PackedVector2Array] = FORGE.limbs(Vector2.ZERO,Vector2.RIGHT,data.item_id,1.0)
		assert(points.size()==2)
		for limb in points:
			assert(limb.size()==(5 if data.item_id in FORGE.ESTABLISHED_BOWS else 9))
			assert(limb[0]==Vector2.ZERO)
			for p in limb:
				assert(p.is_finite())
		var tip: Vector2 = points[0][points[0].size()-1]
		assert(absf(tip.y)>30.0)
		var other_tip: Vector2 = points[1][points[1].size()-1]
		assert(is_equal_approx(tip.x,other_tip.x) and is_equal_approx(tip.y,-other_tip.y))
		var key: String = str(points)
		assert(not signatures.has(key))
		signatures[key]=true
		model.call("set_item",item)
		assert(bool(model.call("is_modular")) and not bool(model.call("has_painted_surface")))
		assert(bag._serialize_item(item,Vector2i.ZERO)==saved)
		var restored: GhostItemInstance = bag._deserialize_item(saved)
		assert(restored.cosmetic_uid==item.cosmetic_uid and restored.all_stats()==item.all_stats())
		assert(restored.bow_limb_gradient_colors()==item.bow_limb_gradient_colors())
		assert(restored.bow_string_gradient_colors()==item.bow_string_gradient_colors())
	var choir: Array[PackedVector2Array] = FORGE.limbs(Vector2.ZERO,Vector2.RIGHT,"frostveil_bow_v277",1.0)
	assert(choir[0].size()==5 and is_equal_approx(choir[0][4].x,-10.8) and is_equal_approx(absf(choir[0][4].y),51.3))
	model.free()
	bag.free()
	print("PASS: 16 bow models, unique profiles, unchanged Winter's Choir geometry, shared renderer and save identity")
	quit(0)
