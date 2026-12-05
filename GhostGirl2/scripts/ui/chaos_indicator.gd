extends Control
## Quiet icon-only morality feedback, separate from item pickup notifications.
const RULES = preload("res://scripts/world/chaos_rules.gd")
const DURATION: float = 1.8
var inventory: Node
var current: int = 0
var change: int = 0
var left: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func bind_inventory(value: Node) -> void:
	if is_instance_valid(inventory) and inventory.is_connected("chaos_changed", _changed):
		inventory.disconnect("chaos_changed", _changed)
	inventory = value
	current = RULES.restored(inventory.get("chaos")) if is_instance_valid(inventory) else 0
	if is_instance_valid(inventory):
		inventory.connect("chaos_changed", _changed)
	left = 0.0
	change = 0
	set_process(false)
	queue_redraw()

func _changed(value: int, delta: int) -> void:
	current = value
	change = signi(delta)
	left = DURATION if change != 0 else 0.0
	set_process(left > 0.0)
	queue_redraw()

func _process(delta: float) -> void:
	left = maxf(0.0, left - delta)
	queue_redraw()
	if left <= 0.0:
		set_process(false)

func _draw() -> void:
	var tier: int = RULES.visible_tier(current)
	if tier > 0:
		_draw_mark(Vector2(68, 22), current > 0, tier, 0.92)
	if left > 0.0 and change != 0:
		_draw_mark(Vector2(24, 22), change > 0, 1, smoothstep(0.0, 0.58, left))

func _draw_mark(center: Vector2, devil: bool, tier: int, alpha: float) -> void:
	var ink := Color("bd6b79") if devil else Color("e4cd94")
	ink.a = alpha
	draw_circle(center, 16.0 + tier, Color(0.09, 0.065, 0.11, 0.76 * alpha))
	draw_arc(center, 16.0 + tier, 0.0, TAU, 48, ink, 1.2, true)
	if tier >= 2:
		draw_arc(center, 20.0, -PI * 0.9, -PI * 0.1, 24, ink, 1.4, true)
	if tier >= 3:
		draw_arc(center, 20.0, PI * 0.1, PI * 0.9, 24, ink, 1.4, true)
	draw_circle(center + Vector2(0, 1), 6.5, ink)
	if devil:
		draw_colored_polygon(PackedVector2Array([center + Vector2(-7,-1),center + Vector2(-11,-13),center + Vector2(-1,-5)]),ink)
		draw_colored_polygon(PackedVector2Array([center + Vector2(7,-1),center + Vector2(11,-13),center + Vector2(1,-5)]),ink)
		draw_polyline(PackedVector2Array([center + Vector2(1,7),center + Vector2(5,12),center + Vector2(11,10)]),ink,1.8,true)
	else:
		draw_arc(center + Vector2(0,-10), 6.0, 0.0, TAU, 24, ink, 1.6,true)
		draw_polyline(PackedVector2Array([center + Vector2(-5,5),center + Vector2(-13,-1),center + Vector2(-12,10),center + Vector2(-4,8)]),ink,1.7,true)
		draw_polyline(PackedVector2Array([center + Vector2(5,5),center + Vector2(13,-1),center + Vector2(12,10),center + Vector2(4,8)]),ink,1.7,true)
