extends SceneTree
## v2.08 presentation filters must never mutate stored order or item identity.
const INV = preload("res://scripts/inventory.gd")
const VAULT = preload("res://scripts/collection_vault_v181.gd")
const FILTERS = preload("res://scripts/v208_vault_filters.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var inv: Node = INV.new()
	var definitions: Array[String] = ["res://items/v202_luminous_eyes.tres", "res://items/v202_moonlit_tiara.tres", "res://items/rosemirror_twinblade_v170.tres", "res://items/thornrose_bow.tres"]
	for i in range(definitions.size()):
		var data: GhostItemData = load(definitions[i]) as GhostItemData
		if data == null:
			_fail("Fixture definition missing")
			return
		var quality: String = "rare" if i < 2 else "magic"
		var item: GhostItemInstance = GhostItemGenerator.create(data, 208010 + i, quality)
		item.collector_favorite = i == 0
		item.chrome_v1=false # Explicit presentation fixtures, independent of birth odds.
		inv.vault.append(item)
	# Explicit persisted-roll fixtures independent of natural drop odds.
	inv.vault[0].special_effect_v303=1
	inv.vault[0].effect_palette_code_v303="111111"
	inv.vault[1].special_effect_v303=2
	inv.vault[1].effect_palette_code_v303="123456"
	inv.vault[1].collector_locked=true
	inv.vault[1].exhibition_slot=0
	inv.vault[2].debug_visual_override=4
	inv.vault[2].special_effect_v303=0
	inv.vault[3].special_effect_v303=0
	var owned: Array[GhostItemInstance] = inv.vault.duplicate()
	var before: Dictionary = inv._build_save_data()
	var eyes: Array[GhostItemInstance] = FILTERS.filtered(inv.vault, "wings")
	if eyes.size() != 1 or eyes[0] != owned[0]:
		_fail("Eyes missing from head accessory family")
		return
	var rares: Array[GhostItemInstance] = FILTERS.filtered(inv.vault, "all", "rare")
	if rares.size() != 2 or rares[0] != owned[0] or rares[1] != owned[1]:
		_fail("Rarity filter reorders or drops matching items")
		return
	var favorites: Array[GhostItemInstance] = FILTERS.filtered(inv.vault, "all", "all", 0, true)
	if favorites.size() != 1 or favorites[0] != owned[0]:
		_fail("Favorites filter did not use the saved collector flag")
		return
	var names: Array[GhostItemInstance] = FILTERS.filtered(inv.vault, "all", "all", 2)
	if names.size() != 4 or names[0].display_name().to_lower() > names[1].display_name().to_lower():
		_fail("Name sorting is incorrect")
		return
	var sorted: Array[GhostItemInstance] = FILTERS.filtered(inv.vault, "all", "all", 1)
	if sorted.size() != 4 or sorted[0] != owned[0] or sorted[1] != owned[1]:
		_fail("Rarity sorting must keep equal-quality items stable")
		return
	if FILTERS.filtered(inv.vault, "wings", "unique").size() != 0:
		_fail("Combined filters returned nonmatching items")
		return
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"",1)==[owned[0],owned[1]])
	# All genuine special-effect rolls are Prismatic, across palette patterns.
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"",2)==[owned[0],owned[1]])
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"",3)==[owned[1]])
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"",4)==[owned[1]])
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"",5)==[owned[0],owned[2],owned[3]])
	assert(FILTERS.collector_label(owned[0])=="Prismatic")
	assert(FILTERS.collector_label(owned[1])=="Prismatic")
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"prismatic protected")==[owned[1]])
	assert(FILTERS.filtered(inv.vault,"all","all",4)==owned)
	assert(FILTERS.collector_label(owned[2])=="Ordinary appearance")
	var ui: Control = VAULT.new()
	root.add_child(ui)
	ui.open_vault(inv, null,0)
	var family: OptionButton = ui.get("family_filter") as OptionButton
	var quality: OptionButton = ui.get("quality_filter") as OptionButton
	var order: OptionButton = ui.get("order_filter") as OptionButton
	if family == null or quality == null or order == null:
		_fail("Vault UI filter controls are missing")
		return
	ui.set("selected_item", owned[0])
	family.select(5) # Helm only, hides selected eyes
	ui.refresh()
	if ui.get("shown").size() != 1 or ui.get("selected_item") != null:
		_fail("Hidden selection remained actionable")
		return
	family.select(0)
	quality.select(3)
	order.select(1)
	ui.refresh()
	if ui.get("shown").size() != 2:
		_fail("Actual UI failed combined family/quality controls")
		return
	var collector: OptionButton=ui.get("collector_filter") as OptionButton
	assert(collector!=null)
	collector.select(2)
	ui.refresh()
	assert(ui.get("shown")==[owned[0],owned[1]])
	ui.set("selected_item",owned[0])
	collector.select(3)
	ui.refresh()
	assert(ui.get("shown")==[owned[1]] and ui.get("selected_item")==null)
	assert(str(ui.get("count_label").text).contains("1 shown"))
	assert(VAULT.collection_summary(owned)=={"special":2,"chrome":0,"favorites":1})
	assert((ui.get("list") as ItemList).fixed_icon_size==Vector2i(64,64))
	assert((ui.get("gallery_art") as TextureRect).texture==null)
	ui.call("_select",0)
	assert((ui.get("gallery_name") as Label).text==owned[1].display_name())
	assert((ui.get("gallery_art") as TextureRect).texture!=null)
	assert((ui.get("gallery_palette") as Control).get("colors")==preload("res://scripts/item_rich_text.gd").cosmetic_indicator(owned[1]))
	assert(FILTERS.COLLECTION_FILTERS[7]=="Chrome")
	assert(FILTERS.filtered(inv.vault,"all","all",0,false,"",7).is_empty())
	# A separate synthetic Chrome fixture never enters the owned collection.
	var chrome: GhostItemInstance=GhostItemGenerator.create(owned[2].definition,208099,"rare")
	chrome.chrome_v1=true
	assert(chrome.has_chrome())
	assert(FILTERS.filtered([chrome],"all","all",0,false,"chrome",7)==[chrome])
	assert(FILTERS.collector_label(chrome).contains("Chrome"))
	assert(VAULT.collection_summary([chrome])["chrome"]==1)
	assert(ui.call("_list_icon",owned[1].definition.icon)==ui.call("_list_icon",owned[1].definition.icon))
	var grid: Control=ui.get("physical_grid")
	assert(grid.call("_zone",Vector2(20,50))["cell"]==Vector2i(0,0))
	assert(grid.call("_zone",Vector2(479,509))["cell"]==Vector2i(11,11))
	assert(grid.call("_zone",Vector2(490,100)).is_empty())
	assert(grid.call("_zone",Vector2(949,269))["cell"]==Vector2i(10,5))
	assert(grid.call("_zone",Vector2(950,270)).is_empty())
	if inv.vault != owned or inv._build_save_data() != before:
		_fail("Sorting or filtering mutated owned items or save records")
		return
	# Live UI is physical storage only; no remote collection or showcase editor.
	ui.hide()
	ui.open_town_storage(inv,func(): return false)
	assert(not ui.visible)
	ui.open_town_storage(inv,func(): return true)
	assert(ui.visible and bool(ui.get("grid_mode")))
	assert(not ui.get("exhibition_row").visible and not ui.get("grid_toggle").visible)
	assert(not ui.get("source_view").visible and ui.get("physical_grid").visible)
	ui.call("_set_grid_mode",false)
	assert(bool(ui.get("grid_mode")) and not ui.get("list").is_visible_in_tree())
	ui.set("selected_item",owned[0])
	ui.call("_assign_display")
	assert(owned[0].exhibition_slot==-1 and owned[1].exhibition_slot==0)
	assert(inv.vault==owned and inv._build_save_data()==before)
	var bag: Control=preload("res://scenes/inventory_panel.tscn").instantiate()
	root.add_child(bag)
	assert(bag.get_node_or_null("Layout/Header/VaultButton")==null)
	assert(not bag.has_signal("vault_requested"))
	bag.free()
	ui.free()
	inv.free()
	print("v2.08 PASS: stable family/quality/favorite/search sorting and immutable vault collection")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
