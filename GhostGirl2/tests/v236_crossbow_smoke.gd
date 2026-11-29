extends SceneTree
const CROSS = preload("res://scripts/crossbow_v236.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const JUICE = preload("res://scripts/combat_juice_v194.gd")
const GAME = preload("res://scripts/game.gd")
const RECOVERY=preload("res://scripts/combat/ranged_recovery.gd")
const EMBED=preload("res://scripts/embedded_arrow_v272.gd")

func _initialize() -> void:
	assert(is_equal_approx(RECOVERY.BOW_INTERVAL,0.42))
	assert(is_equal_approx(RECOVERY.crossbow_interval(CROSS.FIRE_TIME-CROSS.RELEASE_AT,CROSS.RELOAD_TIME),1.0))
	assert(is_equal_approx(RECOVERY.crossbow_interval(CROSS.FIRE_TIME-CROSS.RELEASE_AT,CROSS.HEAVY_RELOAD),1.26))
	assert(RECOVERY.advance(0.1,0.2)==0.0)
	for is_bolt in [false,true]:
		var g: Dictionary=EMBED.embedded_geometry(is_bolt)
		var tip: Vector2=g["tip"]
		var tail: Vector2=g["tail"]
		var neck: Vector2=g["neck"]
		var root: Vector2=g["feather_root"]
		var feather: Vector2=g["feather_tail"]
		assert(tip.x>0 and tail.x<neck.x and neck.x<0 and feather.x<root.x)
		for index in range(8):
			var heading: Vector2=Vector2.from_angle(float(index)*TAU/8.0)
			assert(tail.rotated(heading.angle()).dot(heading)<0)
			assert(tip.rotated(heading.angle()).dot(heading)>0)
	for face in ["front", "back", "left", "right"]:
		for name in ["crossbow_idle_" + face, "crossbow_walk_" + face, "attack_crossbow_fire_" + face, "attack_crossbow_reload_" + face]:
			for i in range(8):
				var wrist: Vector2 = HAND.hand_anchor(face, CROSS.sequence(name, face)[i], 0 if face == "left" else 1)
				var points: PackedVector2Array = CROSS.span(name, face, i)
				if wrist == Vector2.INF:
					if not points.is_empty():
						_fail("Occluded wrist")
						return
				elif points.size() != 2 or points[0] != wrist or not is_equal_approx(points[0].distance_to(points[1]), 32.0):
					_fail("Crossbow wrist drift")
					return
	for id in ["blackthorn_crossbow_v236", "silver_reliquary_crossbow_v236"]:
		var definition: GhostItemData = load("res://items/" + id + ".tres") as GhostItemData
		if definition == null or definition.weapon_style != "crossbow" or definition.icon == null:
			_fail("Missing crossbow")
			return
	if CROSS.bolt_count("blackthorn_crossbow_v236") != 2 or CROSS.bolt_count("silver_reliquary_crossbow_v236") != 1:
		_fail("Crossbow volley count")
		return
	if not is_equal_approx(CROSS.bolt_angle(0, 2), -CROSS.bolt_angle(1, 2)) or not is_zero_approx(CROSS.bolt_angle(0, 1)):
		_fail("Volley spread symmetry")
		return
	if JUICE._render("crossbow_fire").data == JUICE._render("crossbow_reload").data:
		_fail("Identical audio")
		return
	if CROSS.RELEASE_AT >= CROSS.FIRE_TIME or CROSS.HEAVY_RELOAD <= CROSS.RELOAD_TIME:
		_fail("Invalid firing timing")
		return
	var game: Node = GAME.new()
	var original: GhostItemData = load("res://items/dusk_needle.tres") as GhostItemData
	var bows: Dictionary = {}
	var crossbows: Dictionary = {}
	for i in range(1, 61):
		var result: GhostItemData = game.call("_roll_sword_drop", original, i * 23) as GhostItemData
		if result.weapon_style == "crossbow":
			crossbows[result.item_id] = true
		elif result.weapon_style == "bow":
			bows[result.item_id] = true
	game.free()
	if bows.size() != 6 or crossbows.size() != 4:
		_fail("Ranged loot coverage changed")
		return
	print("v2.36 PASS: crossbow spans, bases, ranged loot and foley")
	quit(0)
func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
