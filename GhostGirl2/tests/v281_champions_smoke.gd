extends SceneTree
const BOSS = preload("res://scripts/arena_boss_v279.gd")
const ARENA = preload("res://scripts/arena_controller_v279.gd")
const PLAQUE = preload("res://scripts/arena_challenge_v279.gd")

class StubPlayer:
	extends Node
	var cleared: int=0
	func clear_lock_target() -> void:
		cleared+=1

class StubHUD:
	extends Node
	var messages: Array[String]=[]
	func show_pickup(message: String,_ink: Color) -> void:
		messages.append(message)

class StubWorld:
	extends Node
	var player: Node
	var ui: Node

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	assert(BOSS.champion_pattern("iron",2,0,350.0)==["iron_charge","shield_lance","iron_charge"])
	assert(BOSS.champion_pattern("iron",2,0,100.0).size()==4)
	assert(BOSS.champion_pattern("bell",2,1,300.0)==["bell_wave","bell_wave","bell_wave"])
	assert(BOSS.champion_pattern("astral",2,0,400.0)==["astral_seal","astral_seal","astral_seal","astral_beam"])
	assert(BOSS.champion_pattern("gravebound",2,0,100.0).size()==4)
	assert(BOSS.champion_pattern("gravebound",1,0,300.0)==["grave_chop","grave_cleave"])
	var keys: Dictionary = {}
	for id in ARENA.ORDER:
		for key in [ARENA.victory_key(id),ARENA.reward_key(id),ARENA.champion_key(id),ARENA.flawless_key(id)]:
			assert(not keys.has(key))
			keys[key]=true
		var boss: CharacterBody2D = BOSS.new()
		boss.set("boss_id",id)
		boss.set("champion",true)
		root.add_child(boss)
		assert(is_equal_approx(float(boss.get("health")),float(BOSS.DATA[id]["hp"])*1.28))
		assert(int(boss.get("damage_taken_contacts"))==0)
		boss.free()
		var plaque: Node2D = PLAQUE.new()
		plaque.set("boss_id",id)
		root.add_child(plaque)
		assert(plaque.has_method("_draw_contact_shadow"))
		plaque.free()
	assert(keys.size()==16)
	_verify_gauntlet()
	print("v2.81 champion attack patterns, health, save flags and plaque helper PASS")
	quit(0)

func _verify_gauntlet() -> void:
	# The stub deliberately has no inventory or save API. The gauntlet
	# victory path must never access either.
	var controller: Node2D=ARENA.new()
	root.add_child(controller)
	controller.set_physics_process(false)
	var world: StubWorld=StubWorld.new()
	world.player=StubPlayer.new()
	world.ui=StubHUD.new()
	world.add_child(world.player)
	world.add_child(world.ui)
	controller.call("bind",world)
	controller.set("gauntlet_round",0)
	controller.get("hud").visible=true
	for i in range(4):
		var boss: CharacterBody2D=CharacterBody2D.new()
		controller.add_child(boss)
		controller.set("active_boss",boss)
		controller.set("pending_id","")
		controller.set("duel_seconds",float(i+1)*10.0)
		controller.call("_on_victory","wrong")
		assert(controller.get("gauntlet_round")==i)
		controller.call("_on_victory",ARENA.ORDER[i])
		assert(controller.get("active_boss")==null)
		if i<3:
			assert(controller.get("gauntlet_round")==i+1)
			assert(controller.get("pending_id")==ARENA.ORDER[i+1])
			assert(is_equal_approx(float(controller.get("countdown")),4.0))
			assert(controller.call("busy"))
		boss.free()
	# A repeated completion must not fall through to ordinary victory flags.
	controller.call("_on_victory",ARENA.ORDER[3])
	assert(controller.get("gauntlet_round")==-1)
	assert(not controller.call("busy"))
	assert(is_equal_approx(float(controller.get("gauntlet_last_seconds")),100.0))
	assert(not controller.get("hud").visible)
	assert(world.player.get("cleared")==4)
	assert(world.ui.get("messages").size()==4)
	assert(str(controller.call("gauntlet_prompt")).contains("100.0"))
	controller.free()
	world.free()
