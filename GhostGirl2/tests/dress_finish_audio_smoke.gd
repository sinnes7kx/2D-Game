extends SceneTree
const INVENTORY=preload("res://scripts/inventory.gd")
const AUDIO=preload("res://scripts/combat_juice_v194.gd")
const SETTINGS=preload("res://scripts/atmosphere_settings_v278.gd")
const SCORE=preload("res://scripts/world/continuous_score_v315.gd")
class Fixture extends "res://scripts/inventory.gd":
	var writable: bool=true
	func _commit_inventory_edit() -> bool:
		return writable
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	var bag: Fixture=Fixture.new()
	var dress: GhostItemInstance=GhostItemGenerator.create(load("res://items/thornlace_dress.tres"),61001,"rare")
	bag.contents.append(dress)
	bag.grid_positions.append(Vector2i.ZERO)
	assert(bag.equip_at(0))
	var stats: Dictionary=dress.all_stats()
	var uid: String=dress.cosmetic_uid
	for mode in range(1,5):
		var id: String=["shine","sparkle","glow","shimmer"][mode-1]
		var material: GhostItemInstance=GhostItemGenerator.create(load("res://items/silk_"+id+"_essence.tres"),61001+mode,"normal")
		bag.contents.append(material)
		bag.grid_positions.append(Vector2i.ZERO)
		bag.writable=false
		assert(not bag.attach_dress_finish(0,1))
		assert(not dress.has_dress_finish(mode) and bag.contents.size()==2)
		bag.writable=true
		assert(bag.attach_dress_finish(0,1))
		assert(dress.has_dress_finish(mode) and dress.dress_finish()==mode and bag.contents.size()==1)
	assert(dress.dress_finish_unlocks==15)
	for mode in [0,3,2,4,1,0]:
		assert(bag.select_dress_finish(0,mode))
		assert(dress.dress_finish()==mode and dress.all_stats()==stats and dress.cosmetic_uid==uid)
	var saved: Dictionary=bag._serialize_item(dress,Vector2i(-1,-1))
	var restored: GhostItemInstance=bag._deserialize_item(saved)
	assert(restored.dress_finish_unlocks==15 and restored.dress_finish()==0)
	bag.free()
	for cue in ["wood_crate_break","wood_barrel_break","bow_release","bow_release_heavy","arrow_wood","arrow_flesh","arrow_stone"]:
		var stream: AudioStreamWAV=AUDIO._render(cue)
		assert(stream.mix_rate==32000 and stream.get_length()>0.08 and stream.get_length()<0.5)
	var before: int=SETTINGS.music_preset
	SETTINGS.ensure_loaded()
	before=SETTINGS.music_preset
	SETTINGS.music_preset=3
	assert(is_equal_approx(SETTINGS.music_strength(),0.1))
	SETTINGS.music_preset=4
	assert(is_equal_approx(SETTINGS.music_strength(),0.25))
	assert(SCORE.BASE_DB==-32.0)
	SETTINGS.music_preset=before
	print("PASS: dress ownership, save rollback, all finish choices, foley and quiet music settings")
	quit(0)
