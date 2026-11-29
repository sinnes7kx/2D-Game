extends SceneTree
const ROLL = preload("res://scripts/special_effect_roll_v303.gd")
const LIGHT = preload("res://scripts/anomalous_steel_fx_v180.gd")
const MARKUP = preload("res://scripts/item_rich_text.gd")
const CHOICES = preload("res://scripts/visual_choices_v216.gd")
const POPUP = preload("res://scenes/item_compare_popup.tscn")
const INVENTORY = preload("res://scripts/inventory.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var template: GhostItemData = load("res://items/rosemirror_twinblade_v170.tres") as GhostItemData
	assert(template!=null)
	assert(ROLL.matched("777777") and ROLL.matched("000000"))
	assert(not ROLL.matched("777778") and not ROLL.valid_code("gggggg"))
	assert(ROLL.roll("fixture","normal","sword","777777")==0)
	assert(ROLL.roll("fixture","magic","sword","777777")==0)
	assert(ROLL.roll("fixture","unique","none","777777")==0)
	assert(ROLL.roll("fixture","rare","sword","777777")>0)
	var total: Dictionary = {"rare":0,"set":0,"unique":0}
	var categories: Dictionary = {}
	for i in range(10000):
		var key: String = "fixture:"+str(i)
		var code: String = ROLL.palette_code(key)
		assert(ROLL.valid_code(code))
		assert(ROLL.roll(key,"normal","sword",code)==0)
		assert(ROLL.roll(key,"magic","sword",code)==0)
		for quality in total:
			var category: int = ROLL.roll(key,quality,"sword",code)
			if category>0:
				total[quality]+=1
				categories[category]=true
	assert(total["rare"]>=140 and total["rare"]<=270)
	assert(total["set"]>=220 and total["set"]<=390)
	assert(total["unique"]>=310 and total["unique"]<=500)
	assert(categories.size()==8)
	var item: GhostItemInstance = GhostItemGenerator.create(template,303001,"rare")
	var stats: Dictionary = item.all_stats()
	var damage: float = item.weapon_damage()
	item.restore_special_effect({"effect_palette_code_v303":"789a10","special_effect_v303":6})
	assert(item.has_special_effect() and not item.is_prismatic())
	assert(item.special_effect_name()=="Ribbons")
	assert(item.glow_gradient_colors()==item.effect_dot_colors())
	assert(item.collector_appearance()["special_effect"]==6)
	assert(item.collector_appearance()["glow_motif"]==5)
	assert(CHOICES.effect_scale(item)>0.0)
	var stable_look: Dictionary = item.collector_appearance()
	var palette: Array[Color] = item.effect_dot_colors()
	assert(not bool(stable_look.get("prism",false)))
	assert(LIGHT.color_at(palette,stable_look,0.42,0.0).is_equal_approx(LIGHT.color_at(palette,stable_look,0.42,9.0)))
	var saved_colors: Array[Color] = item.effect_dot_colors()
	item.apply_cosmetic_uid("0123456789abcdef0123456789abcdef")
	assert(item.special_effect_v303==6 and item.effect_dot_colors()==saved_colors)
	assert(item.save_cosmetic_look())
	item.apply_cosmetic_uid("fedcba9876543210fedcba9876543210")
	assert(item.restore_cosmetic_look(0))
	assert(item.special_effect_v303==6 and item.effect_dot_colors()==saved_colors)
	assert(item.all_stats()==stats and item.weapon_damage()==damage)
	var inventory: Node = INVENTORY.new()
	var saved: Dictionary = inventory.call("_serialize_item",item,Vector2i.ZERO)
	var loaded: GhostItemInstance = inventory.call("_deserialize_item",saved)
	assert(loaded!=null and loaded.special_effect_v303==6 and loaded.effect_dot_colors()==saved_colors)
	assert(loaded.all_stats()==stats and loaded.weapon_damage()==damage)
	var legacy: Dictionary = saved.duplicate(true)
	legacy.erase("special_effect_v303")
	legacy.erase("effect_palette_code_v303")
	legacy["rare_visual_mod"]=4
	var old: GhostItemInstance = inventory.call("_deserialize_item",legacy)
	assert(old!=null and old.has_special_effect())
	assert(old.all_stats()==stats and old.weapon_damage()==damage)
	legacy["rare_visual_mod"]=0
	legacy["cosmetic_uid"]=""
	var ordinary: GhostItemInstance = inventory.call("_deserialize_item",legacy)
	assert(ordinary!=null and not ordinary.has_special_effect())
	inventory.free()
	var popup: Control = POPUP.instantiate()
	root.add_child(popup)
	var lazy_views: Array=popup.get("_previews")
	assert(lazy_views.size()==2 and lazy_views[0]["viewport"]==null and lazy_views[1]["viewport"]==null)
	popup.call("display_item",item,ordinary,false)
	var first_view: SubViewport=lazy_views[0]["viewport"]
	assert(is_instance_valid(first_view))
	var first_key: String=lazy_views[0]["key"]
	popup.call("display_item",item,ordinary,true)
	assert(lazy_views[0]["viewport"]==first_view and lazy_views[0]["key"]==first_key)
	popup.hide()
	assert(not popup.is_processing() and first_view.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	popup.call("display_item",item,ordinary,false)
	var current_border: Control = popup.get("_current_glitter")
	var equipped_border: Control = popup.get("_equipped_glitter")
	assert(current_border.visible and equipped_border.visible)
	assert(MARKUP.special_title(item).is_empty())
	assert(MARKUP.item_info(item,false).count("●")==6)
	item.restore_special_effect({"effect_palette_code_v303":"777777","special_effect_v303":3})
	assert(item.is_prismatic() and MARKUP.special_title(item)=="Prismatic")
	assert(item.special_effect_name()=="Arcs")
	# An old regional tint must not contaminate the six-dot palette.
	var prism_look: Dictionary = item.collector_appearance()
	var prism_palette: Array[Color] = item.effect_dot_colors()
	assert(bool(prism_look.get("prism",false)))
	for time in [0.0,1.3,5.6,20.0]:
		var clean: Dictionary = prism_look.duplicate()
		clean["region_rank"]=0
		var regional: Dictionary = prism_look.duplicate()
		regional["region_rank"]=3
		regional["region_color"]=Color.RED
		regional["region_shadow"]=Color.GREEN
		assert(LIGHT.color_at(prism_palette,clean,0.42,time).is_equal_approx(LIGHT.color_at(prism_palette,regional,0.42,time)))
	for category in range(1,9):
		item.restore_special_effect({"effect_palette_code_v303":"777777","special_effect_v303":category})
		assert(item.is_prismatic() and int(item.collector_appearance()["special_effect"])==category)
	popup.call("display_item",ordinary,item,false)
	assert(current_border.visible and equipped_border.visible)
	ordinary.rainbow_skin=true
	assert(not ordinary.is_prismatic() and MARKUP.special_title(ordinary).is_empty())
	ordinary.rainbow_skin=false
	assert(CHOICES.effect_scale(ordinary)==0.0)
	if OS.is_debug_build():
		var genuine: Array[Color]=item.effect_dot_colors()
		var original_stats: Dictionary=item.all_stats()
		var original_record: String=item.effect_palette_code_v303
		assert(item.set_debug_palette_preview("777888",0))
		assert(item.visual_border_tier()==0)
		assert(not item.set_debug_palette_preview("invalid",2))
		assert(item.set_debug_palette_preview("777888",2))
		assert(item.visual_border_tier()==2)
		assert(item.glow_gradient_colors()!=genuine)
		assert(item.is_prismatic() and item.effect_palette_code_v303==original_record)
		assert(item.all_stats()==original_stats)
		var inv: Node=INVENTORY.new()
		var preview_save: Dictionary=inv._serialize_item(item,Vector2i.ZERO)
		assert(not preview_save.has("debug_palette_code") and not preview_save.has("debug_border_tier"))
		assert(str(preview_save["effect_palette_code_v303"])==original_record)
		inv.free()
		assert(item.collector_appearance()["blade_palette"]==item.glow_gradient_colors())
		popup.call("display_item",item,ordinary,false)
		assert(current_border.get("_colors")==item.glow_gradient_colors())
		assert(item.set_debug_palette_preview(""))
		assert(item.glow_gradient_colors()==genuine and item.debug_border_tier==-1)
		assert(ordinary.set_debug_palette_preview("777777",2))
		assert(ordinary.visual_border_tier()==2 and not ordinary.is_prismatic() and not ordinary.has_special_effect())
		assert(MARKUP.special_title(ordinary).is_empty() and CHOICES.effect_scale(ordinary)>0.0)
		popup.call("display_item",ordinary,null,false)
		assert(current_border.get("_prismatic"))
		assert(ordinary.set_debug_palette_preview(""))
	item.sockets=3
	var hover: String=MARKUP.item_info(item,false,true)
	assert(hover.count("◎")==3 and hover.count("●")==6)
	assert(hover.contains(MARKUP.HOVER_STAT))
	assert(popup.get("_previews").size()==2)
	popup.free()
	print("v303 effect roll fixtures: ",total,", all ",categories.size()," categories")
	quit(0)
