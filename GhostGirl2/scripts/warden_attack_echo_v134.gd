extends Node2D
## Cosmetic attack release for the Moor Warden.
const RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
var kind: int = 0
var facing: Vector2 = Vector2.DOWN
var age: float = 0.0
var lifetime: float = 0.48

func _ready() -> void:
	z_index = 15

func _process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var phase := clampf(age / lifetime, 0.0, 1.0)
	var direction := facing.normalized() if not facing.is_zero_approx() else Vector2.DOWN
	var ink := Color("ebafd0")
	match kind:
		0:
			RIBBON.strike(self, Vector2(0, -38), direction.angle(), 143.0, acos(-0.05), phase, ink)
		1:
			RIBBON.wave(self, Vector2.ZERO, lerpf(39.0, 228.0, phase), 16.0, Color(ink, (1.0 - phase) * 0.72))
		_:
			RIBBON.warning_lane(self, Vector2.ZERO, direction, 330.0, 51.0, 1.0, Color(ink, (1.0 - phase) * 0.77))
