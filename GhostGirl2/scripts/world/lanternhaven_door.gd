extends "res://scripts/portal.gd"
## Reuses the town's oak door art, with a left-side hinge and a recessed opening.
const OAK := preload("res://assets/world/lanternhaven_stash_door.png")
const FRAME := preload("res://assets/world/lanternhaven_forest/oak_frame.webp")
const PANEL := preload("res://assets/world/lanternhaven_forest/oak_leaf.webp")
const HALO := preload("res://assets/animated/candle_glow.png")
const OPEN_SECONDS := 0.43
const HINGE_X := 44.0

@export var door_size := Vector2(116.0, 148.0)

var leaf: Sprite2D
var spill: Sprite2D

func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	spill = Sprite2D.new()
	spill.texture = HALO
	spill.position = Vector2(0.0, -28.0)
	spill.scale = Vector2(0.62, 0.28)
	spill.modulate = Color(1.0, 0.73, 0.40, 0.0)
	spill.z_index = 1
	add_child(spill)
	var recess := Sprite2D.new()
	recess.texture = OAK
	recess.position = Vector2(0.0, -door_size.y * 0.5 - 9.0)
	recess.scale = door_size / OAK.get_size()
	recess.modulate = Color("252029")
	recess.z_index = 2
	add_child(recess)
	leaf = Sprite2D.new()
	leaf.texture = PANEL
	leaf.position = recess.position + Vector2((HINGE_X / OAK.get_width() - 0.5) * door_size.x, 0)
	leaf.offset.x = OAK.get_width() * 0.5 - HINGE_X
	leaf.scale = door_size / OAK.get_size()
	leaf.z_index = 3
	add_child(leaf)
	var frame := Sprite2D.new()
	frame.texture = FRAME
	frame.position = recess.position
	frame.scale = recess.scale
	frame.z_index = 4
	add_child(frame)

func can_enter_from(point: Vector2) -> bool:
	return point.y >= global_position.y - 6.0

func play_entry() -> void:
	var swing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	swing.tween_property(leaf, "scale:x", leaf.scale.x * 0.14, OPEN_SECONDS)
	swing.parallel().tween_property(leaf, "skew", -0.23, OPEN_SECONDS)
	swing.parallel().tween_property(leaf, "modulate", Color("8d8193"), OPEN_SECONDS)
	swing.parallel().tween_property(spill, "modulate:a", 0.74, OPEN_SECONDS)
	await swing.finished

func reset_entry() -> void:
	leaf.scale = door_size / OAK.get_size()
	leaf.skew = 0.0
	leaf.modulate = Color.WHITE
	spill.modulate.a = 0.0
