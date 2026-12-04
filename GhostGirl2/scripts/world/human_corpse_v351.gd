extends CharacterBody2D
## Room-local body, physical drag against the world, no loot or combat collider.
var dragger: Node2D
var corpse_art: Texture2D
const WARDEN_ART_V355 = preload("res://scripts/combat/warden_art_v352.gd")
var death_atlas_v355: Texture2D
var death_facing_v355: Vector2 = Vector2.DOWN
var side_view_death: bool = false
var death_flip: bool = false
var death_age_v355: float = 0.0
var moved_v355: bool = false
const DEATH_DURATION_V355: float = 0.88
var direction: Vector2 = Vector2.RIGHT
var discovered_by: Dictionary = {}
var last_blood_point_v352: Vector2
var blood_budget_v352: int = 18

func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	add_child(shape)
	if death_atlas_v355 != null:
		collision_layer = 0
	else:
		add_to_group("human_corpse_v351")
	queue_redraw()

func attach_dragger(player: Node2D) -> void:
	if is_in_group("human_corpse_v351"):
		dragger = player

func release_dragger() -> void:
	dragger = null
	velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	var root: Node = get_tree().current_scene
	if root != null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD")):
		return
	if death_atlas_v355 != null and death_age_v355 < DEATH_DURATION_V355:
		death_age_v355 = minf(DEATH_DURATION_V355,death_age_v355+delta)
		if death_age_v355 >= DEATH_DURATION_V355:
			collision_layer = 16
			add_to_group("human_corpse_v351")
		queue_redraw()
		return
	if not is_instance_valid(dragger):
		return
	var offset: Vector2 = dragger.global_position - global_position
	if offset.length() > 165.0:
		dragger.call("release_corpse_v351")
		return
	if offset.length() > 48.0:
		direction = offset.normalized()
		velocity = direction * minf(170.0, (offset.length() - 48.0) / maxf(delta, 0.001))
		var before := global_position
		move_and_slide()
		moved_v355 = moved_v355 or not before.is_equal_approx(global_position)
		_leave_blood_v352()
		queue_redraw()
	else:
		velocity = Vector2.ZERO

func _draw() -> void:
	var heading := death_facing_v355 if death_atlas_v355 != null and not moved_v355 else direction
	draw_ellipse_shadow(heading)
	if death_atlas_v355 != null:
		var frame := WARDEN_ART_V355.phase_position(death_age_v355 / DEATH_DURATION_V355, 0, 7)
		if side_view_death:
			var flip := heading.x < 0.0 if moved_v355 and absf(heading.x) > 0.12 else death_flip
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
			var region := Rect2(float(floori(frame) * 256), 0.0, 256.0, 256.0)
			draw_texture_rect_region(death_atlas_v355, Rect2(-72.0, -125.0, 144.0, 144.0), region, Color.WHITE, false, true)
		else:
			var atlas := WARDEN_ART_V355.texture_at_position(death_atlas_v355, frame)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_texture_rect_region(atlas, Rect2(-65, -124, 130, 130), WARDEN_ART_V355.action_region(heading, floori(frame)), Color.WHITE, false, true)
	elif corpse_art != null:
		draw_set_transform(Vector2.ZERO, direction.angle() + PI * 0.5, Vector2.ONE)
		draw_texture_rect(corpse_art, Rect2(-37,-46,74,92), false, Color(0.65,0.60,0.62,1))
	else:
		draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-39,-11),Vector2(-23,-16),Vector2(7,-14),Vector2(26,-8),Vector2(39,7),Vector2(21,12),Vector2(-12,10),Vector2(-39,12)]), Color("4a414b"))
		draw_circle(Vector2(30,-3), 9, Color("a2938e"))

func draw_ellipse_shadow(heading: Vector2) -> void:
	var center := Vector2.ZERO
	var shadow_scale := Vector2(1.0, 0.4)
	if death_atlas_v355 != null:
		var grounded := smoothstep(0.26, 0.49, death_age_v355 / DEATH_DURATION_V355)
		center.y = lerpf(0.0, -26.0, grounded)
		shadow_scale = Vector2(lerpf(0.36, 0.83, grounded), lerpf(0.29, 0.53, grounded))
	draw_set_transform(center, heading.angle(), shadow_scale)
	draw_circle(Vector2.ZERO, 44.0, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO, direction.angle(), Vector2.ONE)

# Conceal only at an explicitly authored, accessible recess. Ordinary cover
# remains a valid way of hiding a body from a particular patrol's sight.
func try_conceal_v351() -> bool:
	if not is_in_group("human_corpse_v351"):
		return false
	for recess in get_tree().get_nodes_in_group("corpse_recess_v351"):
		if not is_instance_valid(recess) or recess.is_queued_for_deletion() or bool(recess.get("occupied")):
			continue
		if global_position.distance_to(recess.global_position) > 85.0:
			continue
		var ray := PhysicsRayQueryParameters2D.create(global_position, recess.global_position, 2, [get_rid()])
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		recess.set("occupied", true)
		set_deferred("collision_layer",0)
		remove_from_group("human_corpse_v351")
		hide()
		set_physics_process(false)
		queue_free()
		return true
	return false

func pull_hook_v352(point: Vector2, speed: float, delta: float) -> void:
	if not is_in_group("human_corpse_v351") or is_queued_for_deletion() or is_instance_valid(dragger):
		return
	var offset: Vector2 = point - global_position
	if offset.length() <= 82.0:
		return
	direction = offset.normalized()
	var motion: Vector2 = direction * minf(offset.length() - 82.0, speed * 0.62 * delta)
	var before := global_position
	var impact: KinematicCollision2D = move_and_collide(motion)
	moved_v355 = moved_v355 or not before.is_equal_approx(global_position)
	if impact != null:
		preload("res://scripts/world/world_noise_v354.gd").emit(self,global_position,140.0,0.65)
	_leave_blood_v352()
	queue_redraw()

func _leave_blood_v352() -> void:
	if blood_budget_v352 <= 0:
		return
	if last_blood_point_v352 == Vector2.ZERO:
		last_blood_point_v352 = global_position
	if last_blood_point_v352.distance_to(global_position) < 38.0:
		return
	last_blood_point_v352 = global_position
	blood_budget_v352 -= 1
	var root: Node = get_tree().current_scene
	if root == null or not root.has_method("track_room_effect"):
		return
	var stain: Node2D = preload("res://scripts/world/blood_evidence_v352.gd").new()
	root.add_child(stain)
	stain.global_position = global_position
	stain.heading = direction
	stain.set("trail_id", get_instance_id())
	stain.set("sequence", 18 - blood_budget_v352)
	root.call("track_room_effect", stain)
	if not is_instance_valid(dragger):
		preload("res://scripts/world/world_noise_v354.gd").emit(self,global_position,115.0,0.5)
