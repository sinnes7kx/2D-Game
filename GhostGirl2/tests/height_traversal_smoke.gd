extends SceneTree
const HEIGHT=preload("res://scripts/world/height_traversal.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _body(at: Vector2,layer: int) -> StaticBody2D:
	var body:=StaticBody2D.new()
	body.position=at
	body.collision_layer=layer
	body.collision_mask=0
	var rectangle:=RectangleShape2D.new()
	rectangle.size=Vector2(20,70)
	var shape:=CollisionShape2D.new()
	shape.shape=rectangle
	body.add_child(shape)
	root.add_child(body)
	return body

func _verify() -> void:
	var lane:=Rect2(0,0,160,100)
	assert(HEIGHT.level_after_step(0,Vector2(75,50),Vector2(85,50),lane,Vector2.RIGHT)==1)
	assert(HEIGHT.level_after_step(1,Vector2(85,50),Vector2(75,50),lane,Vector2.RIGHT)==0)
	assert(HEIGHT.level_after_step(0,Vector2(85,50),Vector2(75,50),lane,Vector2.RIGHT)==0)
	assert(HEIGHT.level_after_step(0,Vector2(75,120),Vector2(85,120),lane,Vector2.RIGHT)==0)
	assert(HEIGHT.level_after_step(0,Vector2(10,50),Vector2(150,50),lane,Vector2.RIGHT)==0)
	assert(HEIGHT.level_after_step(0,Vector2(85,50),Vector2(75,50),lane,Vector2.LEFT)==1)
	var low: StaticBody2D=_body(Vector2(150,100),HEIGHT.LOW_WALL)
	var high: StaticBody2D=_body(Vector2(150,200),HEIGHT.HIGH_WALL)
	var actor:=CharacterBody2D.new()
	actor.collision_layer=0
	actor.collision_mask=0
	actor.position=Vector2(100,100)
	actor.z_index=4
	var circle:=CircleShape2D.new()
	circle.radius=8.0
	var collider:=CollisionShape2D.new()
	collider.shape=circle
	actor.add_child(collider)
	root.add_child(actor)
	HEIGHT.apply_level(actor,0)
	await physics_frame
	await physics_frame
	assert(actor.test_move(actor.global_transform,Vector2(80,0)))
	HEIGHT.apply_level(actor,1)
	await physics_frame
	await physics_frame
	assert(not actor.test_move(actor.global_transform,Vector2(80,0)),"Upper actor can cross above a lower-only obstacle")
	assert(actor.z_index==12)
	actor.position=Vector2(100,200)
	await physics_frame
	await physics_frame
	assert(actor.test_move(actor.global_transform,Vector2(80,0)))
	HEIGHT.apply_level(actor,0)
	await physics_frame
	await physics_frame
	assert(not actor.test_move(actor.global_transform,Vector2(80,0)),"Lower actor can travel beneath upper-only obstacle")
	assert(actor.z_index==4)
	var other:=CharacterBody2D.new()
	HEIGHT.apply_level(other,1)
	assert(not HEIGHT.same_level(actor,other))
	other.free()
	actor.free()
	low.free()
	high.free()
	print("PASS: stair transitions, independent collision strata and render depth")
	quit(0)
