extends SceneTree
const BOW = preload("res://scripts/bow_dagger_forge_v238.gd")
const ITEMS = preload("res://scripts/item_generator.gd")
const NEUTRAL = preload("res://scripts/combat/neutral_damage_targets.gd")

class NeutralFixture extends Node2D:
	var health: float = 20.0
	func hit(amount: float, _poise: float = 1.0) -> void:
		health = NEUTRAL.damage(self,health,amount)

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var body := AnimatedSprite2D.new()
	root.add_child(body)
	var points := PackedVector2Array([Vector2(12,18),Vector2(44,18)])
	for degrees in range(-360,361,5):
		var aim: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(float(degrees)))
		var span: PackedVector2Array = BOW.bounded_bow_aim(body,points,aim)
		assert(span.size()==2 and span[0]==points[0])
		assert(is_equal_approx(span[0].distance_to(span[1]),32.0))
		assert(absf(Vector2.RIGHT.angle_to(span[1]-span[0]))<=PI/6.0+0.001)
	assert(BOW.bounded_bow_aim(body,points,Vector2.ZERO)==points)
	assert(BOW.bounded_bow_aim(body,PackedVector2Array(),Vector2.RIGHT).is_empty())
	for stat in ["spell_power_pct","cast_speed_pct","charged_spell_pct"]:
		assert(not ITEMS.affix_allowed("sword",stat))
		assert(ITEMS.affix_allowed("wand",stat))
		assert(ITEMS.affix_allowed("amulet",stat))
	for stat in ["melee_power_pct","attack_speed_pct","move_speed_pct"]:
		assert(ITEMS.affix_allowed("sword",stat))
	var fixture := NeutralFixture.new()
	root.add_child(fixture)
	var hurtbox: Area2D = NEUTRAL.install(fixture,12.0,8.0)
	assert(hurtbox.collision_layer==32 and hurtbox.get_parent()==fixture)
	assert(NEUTRAL.is_target(fixture) and not fixture.is_in_group("enemies"))
	assert(NEUTRAL.targets(self).has(fixture))
	fixture.hide()
	assert(not NEUTRAL.is_target(fixture))
	fixture.hit(5.0)
	assert(fixture.health==20.0)
	fixture.show()
	fixture.hit(-5.0)
	assert(fixture.health==20.0)
	fixture.hit(5.0)
	assert(fixture.health==15.0)
	fixture.hit(100.0)
	assert(fixture.health==0.0)
	NEUTRAL.die(fixture,hurtbox)
	assert(not NEUTRAL.is_target(fixture) and not NEUTRAL.targets(self).has(fixture))
	await process_frame
	assert(hurtbox.collision_layer==0)
	fixture.queue_free()
	body.queue_free()
	print("PASS: bounded bow aim, physical affix eligibility and neutral target lifecycle")
	quit(0)
