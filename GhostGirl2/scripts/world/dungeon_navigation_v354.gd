@tool
extends Node2D
## Small editor-authored corridor graph. Dynamic gates are excluded until open.
@export var floor_centers: PackedVector2Array = PackedVector2Array()
@export var cell_size: float = 144.0
var cells: Dictionary = {}
var blocked: Dictionary = {}

func _ready() -> void:
	for point in floor_centers:
		cells[cell_at(point)] = point
	if not Engine.is_editor_hint():
		add_to_group("dungeon_navigation_v354")

func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/cell_size),floori(point.y/cell_size))

func refresh_blockers() -> void:
	blocked.clear()
	var devices: Node = get_parent().get_node_or_null("CatacombDevicesV353")
	if devices == null:
		return
	for node in devices.get_children():
		if node is StaticBody2D and node.has_method("on_melee_contact_v353") and not bool(node.get("opened")):
			blocked[cell_at(to_local(node.global_position))] = true

static func route_grid(start: Vector2i, goal: Vector2i, floor_cells: Dictionary, closed: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not floor_cells.has(start) or not floor_cells.has(goal) or closed.has(start):
		return result
	var frontier: Array[Vector2i] = [start]
	var previous: Dictionary = {start:start}
	var cursor: int = 0
	while cursor < frontier.size():
		var current: Vector2i = frontier[cursor]
		cursor += 1
		if current == goal:
			break
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = current + direction
			if floor_cells.has(next) and not closed.has(next) and not previous.has(next):
				previous[next] = current
				frontier.append(next)
	if not previous.has(goal):
		return result
	var step: Vector2i = goal
	while step != start:
		result.push_front(step)
		step = previous[step]
	return result

func _visible(actor: Node2D, a: Vector2, b: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(a,b,2,[actor.get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func route(actor: Node2D, goal: Vector2) -> PackedVector2Array:
	refresh_blockers()
	var result := PackedVector2Array()
	var start: Vector2i = cell_at(to_local(actor.global_position))
	var finish: Vector2i = cell_at(to_local(goal))
	if not cells.has(start) or not cells.has(finish) or blocked.has(finish):
		return result
	var steps: Array[Vector2i]=route_grid(start,finish,cells,blocked)
	if not steps.is_empty() and not _visible(actor,actor.global_position,to_global(cells[steps[0]])):
		result.append(to_global(cells[start]))
	for point in steps:
		result.append(to_global(cells[point]))
	if (start == finish or not result.is_empty()) and _visible(actor,to_global(cells[finish]),goal):
		result.append(goal)
	return result
