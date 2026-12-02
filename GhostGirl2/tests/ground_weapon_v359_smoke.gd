extends SceneTree
const GROUND=preload("res://scripts/world/ground_weapon_v359.gd")
const DROP=preload("res://scripts/world_drop.gd")

func _initialize() -> void:
	for style in ["bow","crossbow","dagger","dual_dagger","dual_sword","spear","maul","halberd","scythe","twinblade"]:
		var definition:=GhostItemData.new()
		definition.item_id="ground_test_"+style
		definition.equip_slot="sword"
		definition.weapon_style=style
		var item: GhostItemInstance=GhostItemGenerator.create(definition,35971,"rare")
		var before: String=item.presentation_key()
		var model: Node2D=GROUND.new()
		assert(model.configure(item))
		assert(item.presentation_key()==before)
		assert(item.quality=="rare")
		model.free()
	var legacy:=GhostItemData.new()
	legacy.item_id="legacy_blade"
	legacy.equip_slot="sword"
	legacy.weapon_style="blade"
	var old: GhostItemInstance=GhostItemGenerator.create(legacy,35972,"normal")
	var fallback: Node2D=GROUND.new()
	assert(not fallback.configure(old))
	fallback.free()
	assert(DROP.art_extent(legacy)==84.0)
	print("Ground weapon dispatch and immutable item checks complete")
	quit()
