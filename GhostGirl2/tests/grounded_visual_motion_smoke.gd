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
	call_deferred("_verify_collision")

func _verify_collision() -> void:
	var wall := StaticBody2D.new()
	wall.position = Vector2(30, 0)
	var wall_shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(10, 200)
	wall_shape.shape = rectangle
	wall.add_child(wall_shape)
	root.add_child(wall)
	var actor := CharacterBody2D.new()
	actor.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var actor_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	actor_shape.shape = circle
	actor.add_child(actor_shape)
	root.add_child(actor)
	await physics_frame
	await physics_frame
	var speed: float = 0.0
	for i in range(40):
		await physics_frame
		var before: Vector2 = actor.position
		actor.velocity = Vector2(120, 0)
		actor.move_and_slide()
		speed = VISUAL.actual_speed(actor.position - before, actor.get_physics_process_delta_time())
	assert(actor.position.x > 0.0 and actor.position.x < 25.0)
	assert(not VISUAL.moving(speed))
	await physics_frame
	var before: Vector2 = actor.position
	actor.velocity = Vector2(120, 120)
	actor.move_and_slide()
	speed = VISUAL.actual_speed(actor.position - before, actor.get_physics_process_delta_time())
	assert(actor.position.y > before.y)
	assert(VISUAL.moving(speed))
	assert(actor.position.x < 25.0 and speed <= Vector2(120, 120).length() + 1.0)
	print("PASS real wall collision and tangential movement: 5 checks")
	quit()
