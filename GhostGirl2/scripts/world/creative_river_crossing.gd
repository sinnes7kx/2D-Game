extends Node2D
## An authored physical river. Ordinary movement meets layer 7, while the
## existing airborne Seraph skill can cross only by its actual displacement.
signal notice(message: String)
const TREE_KEY: String = "alderfall_tree_crossing"
const CARPENTER_KEY: String = "alderfall_carpenter_crossing"
const ROPE_KEY: String = "alderfall_rope_recovered"
const AIR_KEY: String = "alderfall_airborne_crossing"
const WEST: float = 1200.0
const EAST: float = 1272.0
const LANE: float = 900.0
const HALF_LANE: float = 50.0
const FOOT_MARGIN: float = 17.0
const WATER_RECTS: Array[Rect2] = [Rect2(1110, 160, 260, 600), Rect2(1200, 760, 72, 280), Rect2(1110, 1040, 260, 600)]
var inventory: Node
var method: String = ""
@onready var tree: StaticBody2D = $BridgeTree
@onready var gate: CollisionShape2D = $CrossingBarrier/Shape

func _ready() -> void:
	add_to_group("creative_river_crossing")
	tree.connect("fall_landed", _tree_landed)

func bind_inventory(value: Node) -> void:
	inventory = value
	if _has(TREE_KEY):
		method = "tree"
		_restore_tree(true)
	elif _has(CARPENTER_KEY):
		method = "carpenter"
	else:
		method = ""
	_apply_bridge()

func _has(key: String) -> bool:
	return is_instance_valid(inventory) and bool(inventory.call("has_collected", key))

func _commit(key: String) -> bool:
	return is_instance_valid(inventory) and bool(inventory.call("commit_discovery", key))

func _apply_bridge() -> void:
	gate.set_deferred("disabled", not method.is_empty())
	queue_redraw()

# Measured endpoints must actually span both banks and remain within the
# authored clearance lane. An oblique or truncated fall does not open it.
static func spans_banks(start: Vector2, finish: Vector2) -> bool:
	if start.x > WEST - FOOT_MARGIN or finish.x < EAST + FOOT_MARGIN:
		return false
	var dx: float = finish.x - start.x
	if dx <= 0.0:
		return false
	for bank in [WEST, EAST]:
		var y: float = lerpf(start.y, finish.y, (float(bank) - start.x) / dx)
		if absf(y - LANE) > HALF_LANE - FOOT_MARGIN:
			return false
	return true

func _tree_landed(fallen: StaticBody2D) -> void:
	if not method.is_empty():
		return
	var start: Vector2 = to_local(fallen.global_position)
	var finish: Vector2 = to_local(fallen.global_position + Vector2(fallen.get("fall_direction")) * float(fallen.get("landing_length")))
	if not spans_banks(start, finish):
		notice.emit("The trunk fell short of the far bank. Another way remains.")
		return
	if not _commit(TREE_KEY):
		notice.emit("The crossing could not be recorded. Try again.")
		_restore_tree.call_deferred(false)
		return
	method = "tree"
	_restore_tree(true)
	_apply_bridge()
	notice.emit("INGENUITY · A FALLEN TREE MAKES A CROSSING")

# Restore the canonical supported log in the editable lane, or restore a
# failed-save fall. Other fellable trees keep their original behavior.
func _restore_tree(fallen: bool) -> void:
	tree.set("broken", fallen)
	tree.set("activated", fallen)
	tree.set("falling", false)
	tree.set("elapsed", 0.72 if fallen else 0.0)
	tree.set("fall_direction", Vector2.RIGHT)
	tree.set("landing_length", float(tree.get("fall_length")))
	tree.set("health", float(tree.get("durability")))
	tree.set("tether_preview", false)
	tree.set_deferred("collision_layer", 0 if fallen else 2)
	for group in ["hook_switch", "fellable_tree", "breakable_cover"]:
		if fallen and tree.is_in_group(group):
			tree.remove_from_group(group)
		elif not fallen and not tree.is_in_group(group):
			tree.add_to_group(group)
	tree.queue_redraw()

func recover_rope() -> String:
	if _has(ROPE_KEY):
		return "The rope has already been set aside for the carpenter."
	if not _commit(ROPE_KEY):
		return "The rope could not be recorded. Try again."
	return "A sound coil of rope. Alder could use it to bind a crossing."

func ask_carpenter() -> String:
	if method == "tree":
		return "You used the tree itself. Clever! I could not have made a better shortcut."
	if method == "carpenter":
		return "The bridge will hold. Take care on the other bank."
	if not _has(ROPE_KEY):
		return "I have timber enough, but no rope. There was a coil by the abandoned camp west of here."
	if not _commit(CARPENTER_KEY):
		return "I cannot finish the crossing yet. Ask again."
	method = "carpenter"
	_apply_bridge()
	notice.emit("INGENUITY · A CARPENTER'S CROSSING")
	return "That rope is just what I needed. The planks are lashed tight now. The far bank is yours to explore."

func unsafe_landing(world_point: Vector2) -> bool:
	var p: Vector2 = to_local(world_point)
	for rect in WATER_RECTS:
		if rect.grow(FOOT_MARGIN).has_point(p):
			# The supported lane is genuinely traversable once built.
			if not method.is_empty() and absf(p.y - LANE) <= HALF_LANE - FOOT_MARGIN and p.y > 760.0 + FOOT_MARGIN and p.y < 1040.0 - FOOT_MARGIN:
				continue
			return true
	return false

func finish_airborne(actor: CharacterBody2D, origin: Vector2) -> void:
	# Called on completion AND cancellation, including menu/weapon changes.
	# Room removal prevents this from moving the actor after a transition.
	if unsafe_landing(actor.global_position):
		actor.global_position = origin
		actor.velocity = Vector2.ZERO
		if actor.has_method("snap_render_after_teleport"):
			actor.call("snap_render_after_teleport")
		notice.emit("The far bank is still out of reach.")
		return
	var a: Vector2 = to_local(origin)
	var b: Vector2 = to_local(actor.global_position)
	if (a.x <= WEST - FOOT_MARGIN and b.x >= EAST + FOOT_MARGIN) or (a.x >= EAST + FOOT_MARGIN and b.x <= WEST - FOOT_MARGIN):
		if not _has(AIR_KEY) and _commit(AIR_KEY):
			notice.emit("INGENUITY · CROSSING BY AIR")

func _draw() -> void:
	if method.is_empty():
		return
	var begin: Vector2 = Vector2(WEST - 38.0, LANE)
	var end: Vector2 = Vector2(EAST + 38.0, LANE)
	if method == "tree":
		draw_line(begin, end, Color("241f25"), 98.0, true)
		draw_line(begin, end, Color("59443d"), 91.0, true)
		draw_line(begin + Vector2(0,-29), end + Vector2(0,-29), Color("9b7761"), 3.0, true)
		for y in [-22.0, -6.0, 12.0, 29.0]:
			draw_line(begin + Vector2(0,y), end + Vector2(0,y+3), Color("3b3031"), 2.0, true)
	else:
		draw_rect(Rect2(begin.x, LANE - HALF_LANE, end.x - begin.x, HALF_LANE * 2.0), Color("31282b"))
		for i in range(10):
			var x: float = begin.x + float(i) * (end.x - begin.x) / 10.0
			draw_rect(Rect2(x+1.0, LANE-47.0, (end.x-begin.x)/10.0-2.0, 94.0), Color("806451"))
			draw_line(Vector2(x+3.0, LANE-44.0), Vector2(x+3.0, LANE+44.0), Color("a98b71"), 2.0, true)
		for y in [-44.0,44.0]:
			draw_line(begin+Vector2(0,y),end+Vector2(0,y),Color("b49a7d"),4.0,true)
