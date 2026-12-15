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
	_verify_reverse_gait()
	_verify_contact_stream()
	_verify_contact_guides()
	_verify_short_rest()
	print("PASS grounded visual motion and distance-driven support beats")
	call_deferred("_verify_collision")

func _verify_gait() -> void:
	assert(VISUAL.crossed_contacts(0.0,0.49,0.5)==0)
	assert(VISUAL.crossed_contacts(0.49,0.02,0.5)==1)
	assert(VISUAL.crossed_contacts(0.99,0.02,0.5)==1)
	assert(VISUAL.crossed_contacts(0.2,1.0,0.5)==2)
	assert(VISUAL.crossed_contacts(0.2,0.0,0.5)==0)
	assert(VISUAL.crossed_contacts(0.39,0.02,0.4)==1)
	assert(VISUAL.crossed_contacts(0.49,0.00999999,0.5)==1)
	assert(VISUAL.crossed_contacts(0.49999999,0.02,0.5)==0)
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
		VISUAL.release_gait(sprite)
		sprite.set_frame_and_progress(0,0.0)
		var contacts: int = 0
		for i in range(hz):
			contacts+=VISUAL.drive_gait(sprite,77.0/float(hz),175.0)
		assert(contacts==2)
		assert(is_equal_approx(float(sprite.frame)+sprite.frame_progress,0.8))
	# Weighted frames: the second support beat is not always halfway in time.
	VISUAL.release_gait(sprite)
	frames.set_frame("walk_right",0,texture,3.0)
	sprite.set_frame_and_progress(0,0.0)
	assert(VISUAL.drive_gait(sprite,35.0,175.0)==0)
	assert(is_equal_approx(VISUAL.MOTION.phase_of(sprite),0.4))
	assert(VISUAL.drive_gait(sprite,17.5,175.0)==1)
	assert(is_equal_approx(VISUAL.MOTION.phase_of(sprite),0.6))
	# Exactly one weighted cycle at 144 ticks: no dropped wrap contact.
	VISUAL.release_gait(sprite)
	sprite.set_frame_and_progress(0,0.0)
	var total: int=0
	for i in range(144):
		total+=VISUAL.drive_gait(sprite,87.5/144.0,175.0)
	assert(total==2)
	var exact_phase: float=float(sprite.get_meta(VISUAL.GAIT_PHASE))
	assert(minf(exact_phase,1.0-exact_phase)<0.000001)
	VISUAL.release_gait(sprite)
	sprite.free()

func _verify_reverse_gait() -> void:
	for i in range(8):
		var face: String = VISUAL.DIR.NAMES[i]
		var heading: Vector2 = VISUAL.DIR.heading(i)
		assert(VISUAL.clip_heading("sword_modular_walk_"+face).is_equal_approx(heading))
		assert(VISUAL.travel_sign(heading,heading)==1)
		assert(VISUAL.travel_sign(-heading,heading)==-1)
		assert(VISUAL.travel_sign(heading.rotated(PI*0.5),heading)==1)
	assert(VISUAL.clip_heading("invalid_walk")==Vector2.ZERO)
	assert(VISUAL.travel_sign(Vector2(-0.25,0.9682458),Vector2.RIGHT,1)==1)
	assert(VISUAL.travel_sign(Vector2(-0.25,0.9682458),Vector2.RIGHT,-1)==-1)
	assert(VISUAL.travel_sign(Vector2.ZERO,Vector2.RIGHT,-1)==-1)
	assert(VISUAL.crossed_beat(0.7,-0.1,0.625)==1)
	assert(VISUAL.crossed_beat(0.05,-1.0,0.125)==1)
	assert(VISUAL.crossed_beat(0.125,-0.02,0.125)==0)
	assert(VISUAL.crossed_beat(0.2,-0.075,0.125)==1)
	assert(VISUAL.crossed_beat(0.125,0.02,0.125)==0)
	assert(VISUAL.crossed_beat(0.2,0.0,0.125)==0)
	var sprite:=AnimatedSprite2D.new()
	var frames:=SpriteFrames.new()
	var texture:=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	for face in ["right","left"]:
		var clip: String = "walk_"+face
		frames.add_animation(clip)
		frames.set_animation_loop(clip,true)
		frames.set_animation_speed(clip,20.0)
		for i in range(8):
			frames.add_frame(clip,texture)
	sprite.sprite_frames=frames
	sprite.play("walk_right")
	for hz in [30,60,120,144]:
		VISUAL.release_gait(sprite)
		sprite.set_frame_and_progress(0,0.0)
		var total: int=0
		for i in range(hz):
			total+=VISUAL.drive_gait(sprite,77.0/float(hz),175.0,Vector2.LEFT)
		assert(total==2)
		assert(is_equal_approx(float(sprite.get_meta(VISUAL.GAIT_PHASE)),0.9))
		assert(int(sprite.get_meta(VISUAL.GAIT_SIGN))==-1)
	VISUAL.release_gait(sprite)
	sprite.set_frame_and_progress(2,0.0)
	VISUAL.drive_gait(sprite,7.0,175.0,Vector2.LEFT)
	assert(is_equal_approx(float(sprite.get_meta(VISUAL.GAIT_PHASE)),0.15))
	VISUAL.drive_gait(sprite,7.0,175.0,Vector2.RIGHT)
	assert(is_equal_approx(float(sprite.get_meta(VISUAL.GAIT_PHASE)),0.25))
	sprite.play("walk_left")
	VISUAL.drive_gait(sprite,7.0,175.0,Vector2.LEFT)
	assert(is_equal_approx(float(sprite.get_meta(VISUAL.GAIT_PHASE)),0.35))
	assert(int(sprite.get_meta(VISUAL.GAIT_SIGN))==1)
	VISUAL.release_gait(sprite)
	assert(not sprite.has_meta(VISUAL.GAIT_SIGN) and sprite.speed_scale==1.0)
	sprite.free()

func _verify_contact_stream() -> void:
	var C=VISUAL.CONTACTS
	var even: PackedFloat64Array=C.boundaries([1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0])
	var uneven: PackedFloat64Array=C.boundaries([3.0,1.0,2.0,1.0,2.0,1.0,1.0,1.0])
	assert(C.valid_boundaries(even) and C.valid_boundaries(uneven))
	assert(C.boundaries([1.0]).is_empty())
	for i in range(32):
		var pose: float=float(i)/4.0
		assert(is_equal_approx(C.pose_at(C.phase_at(pose,uneven),uneven),pose))
		assert(is_equal_approx(C.pose_at(C.phase_at(pose,even),even),pose))
	var contacts: Array[Dictionary]=C.events(0.25,1.0,even)
	assert(contacts.size()==2)
	assert(contacts[0]["frame"]==4 and contacts[1]["frame"]==0)
	assert(is_equal_approx(float(contacts[0]["fraction"]),0.25))
	assert(is_equal_approx(float(contacts[1]["fraction"]),0.75))
	contacts=C.events(0.75,-1.0,even)
	assert(contacts.size()==2 and contacts[0]["frame"]==4 and contacts[1]["frame"]==0)
	assert(is_equal_approx(float(contacts[0]["fraction"]),0.125))
	assert(C.events(0.5,0.0,even).is_empty())
	assert(C.events(0.0,1000.0,even).size()==C.MAX_EVENTS)
	assert(C.events(0.0,1.0,even,Vector2i(4,0)).is_empty())
	contacts=C.events(0.0,1.0,even,Vector2i(2,6))
	assert(contacts.size()==2 and contacts[0]["frame"]==2)
	# Exact pose survives a turn onto a differently weighted walk row.
	var sprite:=AnimatedSprite2D.new()
	var frames:=SpriteFrames.new()
	var texture:=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	for face in ["left","right"]:
		var clip: String="walk_"+face
		frames.add_animation(clip)
		frames.set_animation_loop(clip,true)
		frames.set_animation_speed(clip,20.0)
		for i in range(8):
			frames.add_frame(clip,texture,3.0 if face=="left" and i==0 else 1.0)
	sprite.sprite_frames=frames
	sprite.play("walk_right")
	VISUAL.drive_gait(sprite,35.0,175.0,Vector2.RIGHT)
	assert(VISUAL.take_contacts(sprite).size()==1)
	assert(VISUAL.take_contacts(sprite).is_empty())
	sprite.play("walk_left")
	VISUAL.drive_gait(sprite,0.0,175.0,Vector2.LEFT)
	assert(sprite.frame==4 and is_zero_approx(sprite.frame_progress))
	assert(VISUAL.take_contacts(sprite).is_empty())
	VISUAL.release_gait(sprite)
	assert(not sprite.has_meta(VISUAL.GAIT_POSE))
	sprite.free()

func _verify_contact_guides() -> void:
	var C=VISUAL.CONTACTS
	var first:=Vector2i(0,4)
	var shifted:=Vector2i(1,6)
	assert(is_equal_approx(C.remap_pose(0.0,first,shifted),1.0))
	assert(is_equal_approx(C.remap_pose(1.0,first,shifted),2.0))
	assert(is_equal_approx(C.remap_pose(4.0,first,shifted),6.0))
	assert(is_equal_approx(C.remap_pose(5.0,first,shifted),7.0))
	assert(is_equal_approx(C.remap_pose(7.5,first,shifted),2.0/3.0))
	for i in range(64):
		var pose: float=float(i)/8.0
		assert(is_equal_approx(C.remap_pose(C.remap_pose(pose,first,shifted),shifted,first),pose))
	assert(is_finite(C.remap_pose(0.5,Vector2i(0,1),shifted)))
	assert(is_finite(C.remap_pose(4.5,first,Vector2i(0,1))))
	var frames:=SpriteFrames.new()
	var sprite:=AnimatedSprite2D.new()
	var texture:=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	for face in ["left","right"]:
		var clip: String="walk_"+face
		frames.add_animation(clip)
		frames.set_animation_loop(clip,true)
		frames.set_animation_speed(clip,20.0)
		for i in range(8):
			frames.add_frame(clip,texture)
	frames.set_meta(VISUAL.CONTACT_PROFILE,{"walk_left":shifted})
	assert(VISUAL.contact_guide(frames,"walk_left")==shifted)
	assert(VISUAL.contact_guide(frames,"walk_right")==first)
	sprite.sprite_frames=frames
	sprite.play("walk_right")
	VISUAL.drive_gait(sprite,35.0,175.0,Vector2.RIGHT)
	assert(VISUAL.take_contacts(sprite).size()==1)
	sprite.play("walk_left")
	assert(VISUAL.drive_gait(sprite,0.0,175.0,Vector2.LEFT)==0)
	assert(sprite.frame==6 and is_zero_approx(sprite.frame_progress))
	assert(VISUAL.take_contacts(sprite).is_empty())
	VISUAL.release_gait(sprite)
	assert(not sprite.has_meta(VISUAL.GAIT_GUIDE))
	sprite.free()
	var start:=Vector2(10,20)
	var displacement:=Vector2(12,0)
	var left: Vector2=VISUAL.contact_point(start,displacement,Vector2.RIGHT,0.5,-1.0)
	var right: Vector2=VISUAL.contact_point(start,displacement,Vector2.RIGHT,0.5,1.0)
	assert((left+right)*0.5==Vector2(16,20))
	assert(is_equal_approx(left.distance_to(right),12.0))
	assert(VISUAL.contact_point(start,displacement,Vector2.ZERO,1.0,1.0)==Vector2(22,20))

func _verify_short_rest() -> void:
	var frames:=SpriteFrames.new()
	var sprite:=AnimatedSprite2D.new()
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
	assert(VISUAL.drive_gait(sprite,28.0,175.0,Vector2.RIGHT)==0)
	VISUAL.hold_for_idle(sprite,1.0/60.0)
	assert(sprite.has_meta(VISUAL.GAIT_REST) and not sprite.has_meta(VISUAL.DISTANCE_DRIVEN))
	assert(sprite.speed_scale==1.0 and VISUAL.take_contacts(sprite).is_empty())
	sprite.play("idle_right")
	VISUAL.hold_for_idle(sprite,0.05)
	sprite.play("walk_right")
	assert(VISUAL.drive_gait(sprite,7.0,175.0,Vector2.RIGHT)==1)
	assert(sprite.frame==4 and not sprite.has_meta(VISUAL.GAIT_REST))
	assert(VISUAL.take_contacts(sprite).size()==1)
	VISUAL.hold_for_idle(sprite,1.0/60.0)
	sprite.play("idle_right")
	VISUAL.hold_for_idle(sprite,0.20)
	assert(not sprite.has_meta(VISUAL.GAIT_REST))
	sprite.play("walk_right")
	assert(VISUAL.drive_gait(sprite,7.0,175.0,Vector2.RIGHT)==0)
	assert(is_equal_approx(float(sprite.get_meta(VISUAL.GAIT_PHASE)),0.1))
	VISUAL.hold_for_idle(sprite,1.0/60.0)
	VISUAL.release_gait(sprite)
	assert(not sprite.has_meta(VISUAL.GAIT_REST))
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
	var sprite:=AnimatedSprite2D.new()
	var frames:=SpriteFrames.new()
	var texture:=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	frames.add_animation("walk_right")
	frames.set_animation_loop("walk_right",true)
	frames.set_animation_speed("walk_right",20.0)
	for i in range(8):
		frames.add_frame("walk_right",texture)
	sprite.sprite_frames=frames
	actor.add_child(sprite)
	sprite.play("walk_right")
	var speed: float = 0.0
	for i in range(40):
		await physics_frame
		var before: Vector2 = actor.position
		actor.velocity = Vector2(120, 0)
		actor.move_and_slide()
		var displacement: Vector2 = actor.position-before
		speed = VISUAL.actual_speed(displacement, actor.get_physics_process_delta_time())
		VISUAL.drive_gait(sprite,displacement.length() if VISUAL.moving(speed) else 0.0,175.0)
	assert(actor.position.x > 0.0 and actor.position.x < 25.0)
	assert(not VISUAL.moving(speed))
	var stopped_frame: int = sprite.frame
	var stopped_progress: float = sprite.frame_progress
	for i in range(6):
		await physics_frame
		var stopped_at: Vector2 = actor.position
		actor.velocity = Vector2(120,0)
		actor.move_and_slide()
		var displacement: Vector2 = actor.position-stopped_at
		var actual: float = VISUAL.actual_speed(displacement,actor.get_physics_process_delta_time())
		assert(not VISUAL.moving(actual))
		assert(VISUAL.drive_gait(sprite,0.0,175.0)==0)
		assert(sprite.frame==stopped_frame and is_equal_approx(sprite.frame_progress,stopped_progress))
	await physics_frame
	var before: Vector2 = actor.position
	actor.velocity = Vector2(120, 120)
	actor.move_and_slide()
	speed = VISUAL.actual_speed(actor.position - before, actor.get_physics_process_delta_time())
	assert(actor.position.y > before.y)
	assert(VISUAL.moving(speed))
	assert(actor.position.x < 25.0 and speed <= Vector2(120, 120).length() + 1.0)
	VISUAL.drive_gait(sprite,(actor.position-before).length(),175.0)
	assert(sprite.frame!=stopped_frame or not is_equal_approx(sprite.frame_progress,stopped_progress))
	VISUAL.release_gait(sprite)
	assert(sprite.speed_scale==1.0)
	print("PASS real wall collision, stationary support pose and tangential gait")
	quit()
