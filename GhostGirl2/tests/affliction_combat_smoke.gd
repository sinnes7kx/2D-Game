extends SceneTree
const A=preload("res://scripts/combat/afflictions_v331.gd")
class Target extends Node:
	var hp: float=100.0
	var status: RefCounted=A.new()
	func affliction_health() -> float:
		return hp
	func apply_affliction(kind: String,total: float) -> bool:
		return status.apply(kind,total)

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var state: RefCounted=A.new()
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
	print("PASS: confirmed-hit afflictions, exact tick budgets, resistance, immunity gates and status flags")
	quit(0)
