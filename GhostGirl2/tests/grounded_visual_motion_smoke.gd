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
	_verify_gait()
	print("PASS grounded visual motion and distance-driven support beats")
	call_deferred("_verify_collision")

func _verify_gait() -> void:
	assert(VISUAL.crossed_contacts(0.0,0.49,0.5)==0)
	assert(VISUAL.crossed_contacts(0.49,0.02,0.5)==1)
	assert(VISUAL.crossed_contacts(0.99,0.02,0.5)==1)
	assert(VISUAL.crossed_contacts(0.2,1.0,0.5)==2)
	assert(VISUAL.crossed_contacts(0.2,0.0,0.5)==0)
	assert(VISUAL.crossed_contacts(0.39,0.02,0.4)==1)
	assert(VISUAL.distance_advance(35.0,0.4,175.0)==0.5)
	assert(VISUAL.distance_advance(0.0,0.4,175.0)==0.0)
	assert(VISUAL.distance_advance(INF,0.4,175.0)==0.0)
	var sprite:=AnimatedSprite2D.new()
	var frames:=SpriteFrames.new()
	var texture:=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	frames.add_animation("walk_right")
	frames.set_animation_loop("walk_right",true)
	frames.set_animation_speed("walk_right",20.0)
	for i in range(8):
		frames.add_frame("walk_right",texture)
	frames.add_animation("idle_right")
	frames.add_frame("idle_right",texture)
	sprite.sprite_frames=frames
	sprite.play("walk_right")
	assert(VISUAL.drive_gait(sprite,35.0,175.0)==1)
	assert(sprite.frame==4 and is_zero_approx(sprite.frame_progress))
	assert(sprite.speed_scale==0.0)
	assert(VISUAL.drive_gait(sprite,0.0,175.0)==0 and sprite.frame==4)
	assert(VISUAL.drive_gait(sprite,35.0,175.0)==1 and sprite.frame==0)
	VISUAL.release_gait(sprite)
	assert(sprite.speed_scale==1.0 and not sprite.has_meta(VISUAL.DISTANCE_DRIVEN))
	sprite.play("idle_right")
	assert(VISUAL.drive_gait(sprite,35.0,175.0)==-1 and sprite.speed_scale==1.0)
	sprite.play("walk_right")
	# Same travel, irrespective of how many physics ticks divided it.
	for hz in [30,60,120,144]:
		sprite.set_frame_and_progress(0,0.0)
		var contacts: int = 0
		for i in range(hz):
			contacts+=VISUAL.drive_gait(sprite,77.0/float(hz),175.0)
		assert(contacts==2)
		assert(is_equal_approx(float(sprite.frame)+sprite.frame_progress,0.8))
	sprite.free()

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
