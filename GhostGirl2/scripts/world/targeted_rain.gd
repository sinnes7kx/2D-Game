class_name TargetedRain
extends Node2D

const RUNOFF := preload("res://scripts/world/blood_runoff.gd")
const POLICY := preload("res://scripts/ui/input_policy.gd")
const SURFACE := preload("res://assets/effects/rain_ground.gdshader")
const REFLECTION := preload("res://assets/effects/v311/water_glint.png")
const RANGE := 275.0
const STAMINA := 22.0
const COOLDOWN := 3.0
const OVERLAP := 78.0
const WET_SECONDS := 12.0
const POOL_SECONDS := 22.0

var remaining := WET_SECONDS
var outline := PackedVector2Array()
var surface: ShaderMaterial
var water: GhostWaterBody

static func clear_path(actor: Node2D, start: Vector2, finish: Vector2) -> bool:
	if start.distance_squared_to(finish) < 0.01:
		return true
	var query := PhysicsRayQueryParameters2D.create(start, finish, 2)
	query.hit_from_inside = true
	return actor.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

static func cast(room: Node2D, point: Vector2) -> void:
	var closest: TargetedRain
	var oldest: TargetedRain
	var distance := OVERLAP
	var count := 0
	for child in room.get_children():
		var patch := child as TargetedRain
		if patch == null or patch.is_queued_for_deletion():
			continue
		count += 1
		if oldest == null or patch.remaining < oldest.remaining:
			oldest = patch
		var separation := point.distance_to(patch.global_position)
		if separation < distance and clear_path(room, point, patch.global_position):
			closest = patch
			distance = separation
	if closest != null:
		closest._form_pool()
		return
	if count >= 4:
		oldest.queue_free()
	var patch := TargetedRain.new()
	patch.position = room.to_local(point)
	room.add_child(patch)

func _ready() -> void:
	z_index = -2
	for index in range(32):
		var angle := TAU * float(index) / 32.0
		var edge := global_position + Vector2.from_angle(angle) * (65.0 + 5.0 * sin(angle * 5.0))
		var query := PhysicsRayQueryParameters2D.create(global_position, edge, 2)
		query.hit_from_inside = true
		var wall := get_world_2d().direct_space_state.intersect_ray(query)
		if not wall.is_empty():
			edge = global_position.move_toward(wall["position"], maxf(0.0, global_position.distance_to(wall["position"]) - 3.0))
		outline.append(to_local(edge))
	var reflection := Polygon2D.new()
	reflection.polygon = outline
	reflection.texture = REFLECTION
	surface = ShaderMaterial.new()
	surface.shader = SURFACE
	reflection.material = surface
	add_child(reflection)
	_wash()

func _wash() -> void:
	RUNOFF.wash_in_room(get_tree().current_scene, get_parent(), 1.0, func(point: Vector2) -> bool:
		return Geometry2D.is_point_in_polygon(to_local(point), outline) and clear_path(self, global_position, point))

func _form_pool() -> void:
	remaining = POOL_SECONDS
	surface.set_shader_parameter("pooled", 1.0)
	if water == null:
		water = GhostWaterBody.new()
		water.fishing_enabled = false
		water.water_label = "Rainwater"
		var polygon := CollisionPolygon2D.new()
		polygon.name = "WaterPolygon"
		polygon.polygon = outline
		water.add_child(polygon)
		add_child(water)
	_wash()

func _physics_process(delta: float) -> void:
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and POLICY.world_paused(hud):
		return
	remaining -= delta
	if remaining <= 0.0:
		queue_free()
	else:
		surface.set_shader_parameter("opacity", minf(1.0, remaining))
