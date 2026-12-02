extends SceneTree
const NAMES=preload("res://scripts/weapon_mods_v250.gd")
const CHEST=preload("res://scripts/treasure_chest.gd")
const COVER=preload("res://scripts/breakable_cover_v136.gd")
func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	for entry in [["nocturne_stiletto_v171","The Quiet Death"],["bloodrose_falchion","Blood's Remembrance"],["v203_rosequartz_morningstar","Dawn's Sorrow"]]:
		var data: GhostItemData=load("res://items/"+entry[0]+".tres")
		for seed in [11,512,33209]:
			var item: GhostItemInstance=GhostItemGenerator.create(data,seed,"unique")
			assert(item.display_name()==entry[1])
			var normal: GhostItemInstance=GhostItemGenerator.create(data,seed,"normal")
			assert(normal.display_name()==data.display_name)
	var older: GhostItemData=load("res://items/v132/censer_of_the_fourth_bell.tres")
	assert(GhostItemGenerator.create(older,1,"unique").display_name()=="Censer of the Fourth Bell")
	assert(NAMES.unique_name("res://items/future.tres","Future Blade","future",false)=="Future Blade of the Last Vow")
	var jewel: GhostItemData=load("res://items/malady_jewel.tres")
	assert(GhostItemGenerator.create(jewel,1,"normal").display_name()=="Malady")
	var chest: Node2D=CHEST.new()
	assert(chest.call("active_art")==CHEST.DEFAULT_CLOSED)
	chest.set("opened",true)
	assert(chest.call("active_art")==CHEST.DEFAULT_OPEN and CHEST.DEFAULT_CLOSED!=CHEST.DEFAULT_OPEN)
	chest.set("opened_art",CHEST.DEFAULT_CLOSED)
	assert(chest.call("active_art")==CHEST.DEFAULT_CLOSED)
	chest.free()
	assert(COVER.TIMBER_ART.get_size()==Vector2(240,144))
	print("PASS: named unique identities, custom chest artwork priority and imported timber texture")
	quit(0)
