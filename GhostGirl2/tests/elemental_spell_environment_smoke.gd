extends SceneTree
const RULES=preload("res://scripts/combat/elemental_spell_environment.gd")
const KINDLING=preload("res://scripts/elemental_kindling_v140.gd")
const BRIDGE=preload("res://scripts/elemental_ice_bridge_v139.gd")
const SIGIL=preload("res://scripts/elemental_light_secret_v139.gd")
const WATER=preload("res://scripts/water_body.gd")

const FEEDBACK := preload("res://scripts/combat/elemental_feedback.gd")
const FOLEY := preload("res://scripts/combat/recorded_impact_foley.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _wall(parent: Node2D,at: Vector2,extent: Vector2) -> StaticBody2D:
	var blocker: StaticBody2D=StaticBody2D.new()
	blocker.position=at
	blocker.collision_layer=2
	blocker.collision_mask=0
	var collider: CollisionShape2D=CollisionShape2D.new()
	var shape: RectangleShape2D=RectangleShape2D.new()
	shape.size=extent
	collider.shape=shape
	blocker.add_child(collider)
	parent.add_child(blocker)
	return blocker

func _bow_profiles_match_tooltips() -> bool:
	var elements := preload("res://scripts/combat/unique_elements.gd")
	var markup := preload("res://scripts/item_rich_text.gd")
	var bases: Array[GhostItemData] = [
		preload("res://items/cinder_yew_bow.tres"),
		preload("res://items/winterthorn_bow.tres"),
		preload("res://items/dawnlace_bow.tres"),
	]
	for index: int in range(bases.size()):
		var element: int = index + 1
		for quality: String in ["normal", "magic", "rare", "unique"]:
			var bow: GhostItemInstance = GhostItemGenerator.create(bases[index],55,quality)
			bow.apply_cosmetic_seed(444)
			var bonus: int = 20 if quality == "unique" else 10
			if bow.fixed_bow_element() != element or int(bow.bow_rolls()["element"]) != element:
				return false
			if not is_equal_approx(elements.bow_power(100.0,bow),100.0+bonus):
				return false
			if not markup.item_info(bow,false).contains("+%d%%" % bonus):
				return false
	var physical: GhostItemInstance = GhostItemGenerator.create(preload("res://items/thornrose_bow.tres"),55,"rare")
	return physical.fixed_bow_element() == -1 and elements.bow_power(100.0,physical) == 100.0

func _verify() -> void:
	if not _bow_profiles_match_tooltips():
		push_error("Elemental bow damage, trail or tooltip does not match the bow base")
		quit(1)
		return
	var probe: Node2D=Node2D.new()
	root.add_child(probe)
	var space: PhysicsDirectSpaceState2D=probe.get_world_2d().direct_space_state
	var first: Node2D=KINDLING.new()
	var later: Node2D=KINDLING.new()
	first.position=Vector2(70,0)
	later.position=Vector2(160,0)
	# Intentionally register the farther target first.
	probe.add_child(later)
	probe.add_child(first)
	first.set_process(false)
	later.set_process(false)
	await physics_frame
	var result: Dictionary=RULES.activate(probe,space,Vector2.ZERO,Vector2(220,0),{},1,RID())
	assert(result.get("target")==first and first.get("burning") and not later.get("burning"))
	# Already ignited targets reject the callback; a later valid target
	# can be reached by another primary shot, not by the first activation.
	result=RULES.activate(probe,space,Vector2.ZERO,Vector2(220,0),{},1,RID())
	assert(result.get("target")==later and later.get("burning"))
	first.free()
	later.free()

	# A wall beside the shot prevents the Light aura revealing through it.
	var sigil: Node2D=SIGIL.new()
	sigil.position=Vector2(90,50)
	probe.add_child(sigil)
	sigil.set_process(false)
	var barrier: StaticBody2D=_wall(probe,Vector2(90,25),Vector2(300,8))
	await physics_frame
	await physics_frame
	result=RULES.activate(probe,space,Vector2.ZERO,Vector2(180,0),{},3,RID())
	assert(result.is_empty() and not sigil.get("revealed"))
	barrier.free()
	await physics_frame
	await physics_frame
	result=RULES.activate(probe,space,Vector2.ZERO,Vector2(180,0),{},3,RID())
	assert(result.get("target")==sigil and sigil.get("revealed"))
	sigil.free()

	# Exact collision with a blocker is sufficient even when the target's
	# center-radius is behind the end of the actual wall-clipped shot.
	var bridge: Node2D=BRIDGE.new()
	bridge.position=Vector2(200,0)
	probe.add_child(bridge)
	bridge.set_process(false)
	await physics_frame
	await physics_frame
	var hit: Dictionary=space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2.ZERO,Vector2(250,0),6))
	assert(hit.get("collider")==bridge.get_node("UnfrozenBarrier"))
	var wall_point: Vector2=hit["position"]
	assert(RULES.activate(probe,space,Vector2.ZERO,wall_point,hit,1,RID()).is_empty())
	result=RULES.activate(probe,space,Vector2.ZERO,wall_point,hit,2,RID())
	assert(result.get("target")==bridge and float(bridge.get("frozen_left"))>0.0)
	bridge.free()

	var water: Area2D=WATER.new()
	var polygon: CollisionPolygon2D=CollisionPolygon2D.new()
	polygon.name="WaterPolygon"
	# Deliberately put the far edge first in vertex order.
	polygon.polygon=PackedVector2Array([Vector2(100,-30),Vector2(100,30),Vector2(40,30),Vector2(40,-30)])
	water.add_child(polygon)
	probe.add_child(water)
	water.set_process(false)
	await physics_frame
	assert(is_equal_approx(float(water.call("freeze_contact_fraction",Vector2.ZERO,Vector2(140,0))),40.0/140.0))
	assert(float(water.call("freeze_contact_fraction",Vector2.ZERO,Vector2(30,0)))<0.0)
	result=RULES.activate(probe,space,Vector2.ZERO,Vector2(140,0),{},2,RID())
	assert(result.get("target")==water)
	var patches: Array=water.get("ice_patches")
	assert(patches.size()==1)
	assert((patches[0]["a"] as Vector2).is_equal_approx(Vector2(24,0)))
	assert((patches[0]["b"] as Vector2).is_equal_approx(Vector2(116,0)))
	current_scene = probe
	var projectile := Node2D.new()
	probe.add_child(projectile)
	FEEDBACK.trail(projectile, 0, Vector2.RIGHT)
	assert(not projectile.has_node("ElementTrail"))
	FEEDBACK.trail(projectile, 1, Vector2.RIGHT)
	assert(projectile.get_node("ElementTrail") is CPUParticles2D)
	var samples := FOLEY.streams()
	var textures: Dictionary = {}
	for kind in range(1, FEEDBACK.SHOCK + 1):
		FEEDBACK.impact(projectile, Vector2(70, 5), kind)
		assert(samples[FEEDBACK.SOUNDS[kind]] is AudioStreamWAV)
		textures[FEEDBACK.TEXTURES[kind]] = true
	assert(textures.size() == 4 and get_nodes_in_group("elemental_impact").size() == 4)
	current_scene = null
	probe.free()
	print("PASS: elemental bow qualities and tooltips, ordered elemental wand contacts, Light wall occlusion, direct ice bridge and first water bank")
	quit(0)
