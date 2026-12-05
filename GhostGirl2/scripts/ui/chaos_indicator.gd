extends Control
## Brief karma feedback, separate from loot notifications and the persistent extreme-reputation seal.
const RULES = preload("res://scripts/world/chaos_rules.gd")
const DURATION: float = 2.4
const FADE_IN: float = 0.14
const FADE_OUT: float = 0.65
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
	current = RULES.restored(value)
	# Committed changes only: no notification for a neutral event or cap.
	if delta == 0:
		queue_redraw()
		return
	change = signi(delta)
	left = DURATION
	set_process(true)
	queue_redraw()

func popup_label() -> String:
	return "GOOD DEED" if change < 0 else ("EVIL DEED" if change > 0 else "")

func popup_alpha() -> float:
	if left <= 0.0 or change == 0:
		return 0.0
	return smoothstep(0.0, FADE_IN, DURATION - left) * smoothstep(0.0, FADE_OUT, left)

func _process(delta: float) -> void:
	left = maxf(0.0, left - delta)
	queue_redraw()
	if left <= 0.0:
		change = 0
		set_process(false)

func _draw() -> void:
	var tier: int = RULES.visible_tier(current)
	if tier > 0:
		_draw_mark(Vector2(196, 24), current > 0, tier, 0.92)
	var alpha: float = popup_alpha()
	if alpha <= 0.0:
		return
	# Slight upward entrance and a restrained dark backing for readability
	# over both bright town paving and dark wilderness. No numeric meter.
	var rise: float = 5.0 * (1.0 - smoothstep(0.0, FADE_IN, DURATION - left))
	var origin := Vector2(0, rise)
	var ink := Color("bd6b79") if change > 0 else Color("e4cd94")
	ink.a = alpha
	draw_rect(Rect2(origin + Vector2(3, 5), Vector2(160, 38)), Color(0.065, 0.045, 0.075, 0.83 * alpha))
	draw_line(origin + Vector2(5, 42), origin + Vector2(161, 42), Color(ink.r, ink.g, ink.b, 0.5 * alpha), 1.0, true)
	_draw_mark(origin + Vector2(24, 24), change > 0, 1, alpha)
	draw_string(ThemeDB.fallback_font, origin + Vector2(48, 29), popup_label(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, ink)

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
