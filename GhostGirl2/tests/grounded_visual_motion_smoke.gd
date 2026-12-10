extends SceneTree
const VISUAL = preload("res://scripts/animation/grounded_visual_motion.gd")

func _initialize() -> void:
	var step: float = 1.0 / 60.0
	assert(VISUAL.actual_speed(Vector2.ZERO, step) == 0.0)
	assert(not VISUAL.moving(VISUAL.actual_speed(Vector2.ZERO, step)))
	assert(is_equal_approx(VISUAL.actual_speed(Vector2(2, 0), step), 120.0))
	assert(is_equal_approx(VISUAL.actual_speed(Vector2(0, -2), step), 120.0))
	assert(is_equal_approx(VISUAL.actual_speed(Vector2(3, 4), 0.05), 100.0))
	assert(not VISUAL.moving(6.0))
	assert(VISUAL.moving(6.1))
	assert(is_equal_approx(VISUAL.walk_rate(120.0, 120.0), 1.0))
	assert(is_equal_approx(VISUAL.walk_rate(30.0, 120.0), 0.25))
	assert(is_equal_approx(VISUAL.walk_rate(500.0, 120.0), 1.55))
	assert(VISUAL.walk_rate(0.0, 120.0) == 0.0)
	assert(VISUAL.actual_speed(Vector2.ONE, 0.0) == 0.0)
	assert(VISUAL.actual_speed(Vector2(INF, 0), step) == 0.0)
	assert(VISUAL.walk_rate(120.0, 0.0) == 0.0)
	print("PASS grounded visual motion: 14 checks")
	quit()
