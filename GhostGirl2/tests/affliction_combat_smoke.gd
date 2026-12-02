extends SceneTree
const A=preload("res://scripts/combat/afflictions_v331.gd")
class Target extends Node:
	var hp: float=100.0
	var status: A=A.new()
	func affliction_health() -> float:
		return hp
	func apply_affliction(kind: String,total: float) -> bool:
		return status.apply(kind,total)

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var state: A=A.new()
	assert(state.apply("poisoned",12.0))
	assert(not state.apply("poisoned",999.0))
	assert(state.apply("bleeding",10.0,0.5))
	assert(state.apply("electrocuted",8.0))
	assert(not state.apply("invalid",10.0))
	assert(is_zero_approx(state.advance(0.5)))
	assert(is_equal_approx(state.advance(0.1),4.0))
	assert(is_equal_approx(state.advance(0.4),6.5))
	assert(is_equal_approx(state.advance(2.0),14.5))
	assert(state.running.is_empty())
	assert(state.apply("poisoned",12.0))
	var flags: Dictionary=A.visual_flags(state,true,{"burning":true})
	assert(flags["poisoned"] and flags["burning"] and not flags["bleeding"])
	assert(not A.visual_flags(state,false,{})["poisoned"])
	var target: Target=Target.new()
	root.add_child(target)
	for id in A.WEAPONS:
		var data: GhostItemData=load("res://items/"+id+".tres") as GhostItemData
		assert(data!=null)
		var unique: GhostItemInstance=GhostItemGenerator.create(data,33109,"unique")
		var normal: GhostItemInstance=GhostItemGenerator.create(data,33109,"normal")
		assert(A.profile(normal).is_empty())
		assert(A.profile(unique)["kind"]==A.WEAPONS[id])
		target.hp=80.0
		assert(not A.apply_confirmed(target,unique,80.0,true,"flesh"))
		assert(not A.apply_confirmed(target,normal,100.0,true,"flesh"))
		if id=="v203_rosequartz_morningstar":
			assert(not A.apply_confirmed(target,unique,100.0,false,"flesh"))
		else:
			assert(not A.apply_confirmed(target,unique,100.0,true,"metal"))
		assert(A.apply_confirmed(target,unique,100.0,true,"flesh"))
		var kind: String=A.WEAPONS[id]
		assert(is_equal_approx(target.status.advance(4.0),20.0*float(A.RULES[kind]["fraction"])))
		target.hp=0.0
		assert(not A.apply_confirmed(target,unique,100.0,true,"flesh"))
	target.free()
	_verify_enemy_damage()
	print("PASS: confirmed-hit afflictions, exact tick budgets, resistance, immunity gates and status flags")
	quit(0)


# Real enemy methods share the existing burn/death pathway. Nonlethal
# periodic damage must not call hit(), apply poise, or start a hit reaction.
func _verify_enemy_damage() -> void:
	for path in ["gothic_hunter.gd","moor_creature_v129.gd","rose_wraith.gd","moor_warden_v132.gd"]:
		var enemy: Node=load("res://scripts/"+path).new()
		var health_key: String="hp" if path=="gothic_hunter.gd" else "health"
		enemy.set(health_key,100.0)
		if path=="gothic_hunter.gd":
			enemy.set("is_elite",true)
		if path=="moor_warden_v132.gd":
			enemy.set("awakened",true)
		var total: float=6.0 if path in ["gothic_hunter.gd","moor_warden_v132.gd"] else 12.0
		assert(enemy.call("apply_affliction","poisoned",12.0))
		assert(not enemy.call("apply_affliction","poisoned",12.0))
		var state: RefCounted=enemy.get("afflictions")
		var damage: float=state.call("advance",3.0)
		assert(is_equal_approx(damage,total))
		assert(not enemy.call("_apply_periodic_damage",damage))
		assert(is_equal_approx(float(enemy.get(health_key)),100.0-total))
		enemy.set(health_key,0.0)
		assert(not enemy.call("apply_affliction","bleeding",12.0))
		enemy.free()
