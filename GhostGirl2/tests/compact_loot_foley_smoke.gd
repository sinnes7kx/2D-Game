extends SceneTree
const UI=preload("res://scripts/ui/painted_hud.gd")
const FOLEY=preload("res://scripts/item_foley_v327.gd")
const INV=preload("res://scripts/inventory.gd")
const DROP=preload("res://scenes/world_drop.tscn")
const ITEM=preload("res://items/vesper_rapier.tres")
class Fixture extends "res://scripts/inventory.gd":
	var writable: bool=true
	func _commit_inventory_edit() -> bool:
		return writable
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	for screen in [Vector2(800,600),Vector2(1280,720),Vector2(1920,1080)]:
		var fit: Dictionary=UI.inventory_layout(screen,Vector2(310,290),Vector2(466,290))
		assert(not fit["compact"] and float(fit["scale"])>0.0)
		assert(float(fit["left"].x)>=0.0 and float(fit["right"].x)+466.0*float(fit["scale"])<=screen.x)
	var distinct: Dictionary={}
	for kind in FOLEY.PROFILES:
		var bag_sound: AudioStreamWAV=FOLEY.stream_for(kind,false)
		var floor_sound: AudioStreamWAV=FOLEY.stream_for(kind,true)
		assert(bag_sound.data.size()>0 and floor_sound.data.size()>bag_sound.data.size())
		assert(bag_sound.data!=floor_sound.data)
		distinct[hash(bag_sound.data)]=true
	assert(distinct.size()==FOLEY.PROFILES.size())
	var bag: Fixture=Fixture.new()
	bag.ground_initialized=true
	bag.writable=false
	assert(bag.claim_chest_ground(ITEM,"cache",3271,"unique","room",Vector2(12,40))==null)
	assert(bag.ground_drops.is_empty() and not bag.has_collected("cache"))
	bag.writable=true
	var item: GhostItemInstance=bag.claim_chest_ground(ITEM,"cache",3271,"unique","room",Vector2(12,40))
	assert(item!=null and bag.contents.is_empty() and bag.has_collected("cache") and bag.ground_drops.size()==1)
	assert(bag.claim_chest_ground(ITEM,"cache",3271,"unique","room",Vector2(12,40))==null)
	var restored: Fixture=Fixture.new()
	assert(restored._restore_save_data(bag._build_save_data()))
	assert(restored.has_collected("cache") and restored.contents.is_empty() and restored.ground_drops.size()==1)
	restored.free()
	var drop: Node2D=DROP.instantiate()
	drop.set("item_data",ITEM)
	drop.set("dropped_instance",item)
	drop.set("animate_landing",true)
	root.add_child(drop)
	assert(not drop.is_in_group("interactable"))
	drop.call("_process",0.5)
	assert(drop.is_in_group("interactable") and drop.get("landing_played"))
	drop.free()
	assert(bag.collect_ground("chest_cache","room")!=null and bag.ground_drops.is_empty() and bag.contents.size()==1)
	bag.free()
	print("PASS: combined compact layout, distinct item sounds and atomic floor loot")
	quit(0)
