extends Control
## Small schematic map from static room geometry; no enemy or loot tracking.
const PORTAL := preload("res://scripts/portal.gd")
const PLAYER_MARKER=preload("res://assets/ui/map_player_v315.svg")
var actor: Node2D
var room_view: Node2D
var geometry_dirty: bool=true
var marker: TextureRect
var world_bounds: Rect2
var walls: Array[Rect2]=[]
var outlines: Array[PackedVector2Array]=[]
var wall_faces: Array[PackedVector2Array] = []
var stairs: Array[Node2D] = []
var stair_gates: Array[Node2D] = []
var stair_states: PackedByteArray = PackedByteArray()
var exits: Array[Vector2]=[]
var refresh_left: float=0.0
var last_point: Vector2=Vector2.INF

static func project_point(point: Vector2,bounds: Rect2,target: Rect2) -> Vector2:
	var fraction: Vector2=(point-bounds.position)/Vector2(maxf(1.0,bounds.size.x),maxf(1.0,bounds.size.y))
	return target.position+fraction.clamp(Vector2.ZERO,Vector2.ONE)*target.size

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	marker=TextureRect.new()
	marker.name="PlayerMarker"
	marker.texture=PLAYER_MARKER
	marker.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	marker.size=Vector2(24,24)
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(marker)
	marker.hide()
	resized.connect(_resize_map)
	visibility_changed.connect(_refresh_visibility)
	set_process(false)

func _refresh_visibility() -> void:
	if not is_visible_in_tree():
		set_process(false)
		geometry_dirty=true
		return
	if geometry_dirty:
		_rebuild_geometry()
	set_process(is_instance_valid(actor) and world_bounds.has_area())
	last_point=Vector2.INF
	_update_marker()

func _resize_map() -> void:
	queue_redraw()
	_update_marker()

func bind_room(view: Node2D,player: Node2D) -> void:
	room_view=view
	actor=player
	geometry_dirty=true
	if view==null:
		world_bounds=Rect2()
		hide()
		set_process(false)
		return
	show()
	_refresh_visibility()

func _rebuild_geometry() -> void:
	geometry_dirty=false
	var view: Node2D=room_view
	walls.clear()
	outlines.clear()
	wall_faces.clear()
	stairs.clear()
	stair_gates.clear()
	stair_states.clear()
	exits.clear()
	last_point=Vector2.INF
	if not is_instance_valid(view):
		world_bounds=Rect2()
		queue_redraw()
		return
	var painted: Sprite2D=view.get_node_or_null("PaintedRoom") as Sprite2D
	var dimensions: Vector2=Vector2(painted.texture.get_size()) if painted!=null and painted.texture!=null else Vector2(2389,1792)
	if painted!=null:
		var logical_size: Variant=painted.get_meta("logical_room_size",dimensions)
		if logical_size is Vector2 and logical_size.x>0.0 and logical_size.y>0.0:
			dimensions=logical_size
	var wing: Node=view.get_node_or_null("ArmoryWingV172")
	if wing!=null:
		dimensions.x=maxf(dimensions.x,float(wing.get("room_right_edge")))
	world_bounds=Rect2(view.global_position,dimensions)
	var root: Node=view.get_node_or_null("Collisions")
	if root!=null:
		for node in root.find_children("*","CollisionShape2D",true,false):
			var shape: CollisionShape2D=node as CollisionShape2D
			if shape.shape==null or shape.disabled:
				continue
			var rect: Rect2=shape.shape.get_rect()
			var points: PackedVector2Array=PackedVector2Array([rect.position,rect.position+Vector2(rect.size.x,0),rect.end,rect.position+Vector2(0,rect.size.y)])
			_append_bounds(points,shape.global_transform)
		for node in root.find_children("*","CollisionPolygon2D",true,false):
			var poly: CollisionPolygon2D=node as CollisionPolygon2D
			if not poly.disabled:
				if poly.build_mode==CollisionPolygon2D.BUILD_SEGMENTS:
					var points: PackedVector2Array=PackedVector2Array()
					for point in poly.polygon:
						points.append(poly.global_transform*point)
					if points.size()>2:
						points.append(points[0])
						outlines.append(points)
				elif str(view.name).begins_with("catacomb_ashen_") or view.has_node("Gameplay/DungeonNavigationV354"):
					_append_wall_face(poly)
				else:
					_append_bounds(poly.polygon,poly.global_transform)
	var portals: Node=view.get_node_or_null("Gameplay/Portals")
	if portals==null:
		portals=view.get_node_or_null("Portals")
	if portals!=null:
		for node in portals.get_children():
			if not node is Node2D or not node.is_visible_in_tree():
				continue
			if node.get_script() == PORTAL and node.stair_direction != PORTAL.StairDirection.NONE:
				stairs.append(node)
			else:
				exits.append(node.global_position)
	var devices := view.get_node_or_null("Gameplay/CatacombDevicesV353")
	if devices != null:
		for node in devices.get_children():
			if node is StaticBody2D and str(node.get("kind")) == "stair":
				stair_gates.append(node)
				stair_states.append(int(node.opened))
	queue_redraw()

func _append_wall_face(wall: CollisionPolygon2D) -> void:
	var shape := PackedVector2Array()
	for point in wall.polygon:
		shape.append(wall.global_transform * point)
	if shape.size() < 3 or wall_faces.size() >= 512:
		return
	var clip := PackedVector2Array([
		world_bounds.position,
		Vector2(world_bounds.end.x, world_bounds.position.y),
		world_bounds.end,
		Vector2(world_bounds.position.x, world_bounds.end.y),
	])
	wall_faces.append_array(Geometry2D.intersect_polygons(shape, clip))

func _append_bounds(points: PackedVector2Array,transform: Transform2D) -> void:
	if points.is_empty() or walls.size()>=512:
		return
	var rect: Rect2=Rect2(transform*points[0],Vector2.ZERO)
	for point in points:
		rect=rect.expand(transform*point)
	rect=rect.intersection(world_bounds)
	if rect.has_area():
		walls.append(rect)

func _process(delta: float) -> void:
	refresh_left-=delta
	if refresh_left>0.0:
		return
	refresh_left=0.10
	_refresh_stair_states()
	if is_instance_valid(actor) and (not last_point.is_finite() or actor.global_position.distance_squared_to(last_point)>4.0):
		last_point=actor.global_position
		_update_marker()

func _refresh_stair_states() -> void:
	for i in range(stair_gates.size()):
		var gate := stair_gates[i]
		if not is_instance_valid(gate):
			continue
		var opened := int(gate.opened)
		if opened != stair_states[i]:
			stair_states[i] = opened
			queue_redraw()


func _map_target() -> Rect2:
	if not world_bounds.has_area():
		return Rect2()
	var available: Vector2=(size-Vector2(24,24)).max(Vector2.ONE)
	var scale_factor: float=minf(available.x/world_bounds.size.x,available.y/world_bounds.size.y)
	var dimensions: Vector2=world_bounds.size*scale_factor
	return Rect2((size-dimensions)*0.5,dimensions)

func _update_marker() -> void:
	if not is_instance_valid(marker):
		return
	marker.visible=is_instance_valid(actor) and world_bounds.has_area() and is_visible_in_tree()
	if marker.visible:
		marker.position=project_point(actor.global_position,world_bounds,_map_target())-marker.size*0.5

func _draw() -> void:
	if not world_bounds.has_area():
		return
	var target: Rect2=_map_target()
	draw_rect(target,Color("16131c"))
	draw_rect(target,Color("a99aa4"),false,1.0)
	for wall in walls:
		var a: Vector2=project_point(wall.position,world_bounds,target)
		var b: Vector2=project_point(wall.end,world_bounds,target)
		draw_rect(Rect2(a,b-a),Color("665b66"))
	for face in wall_faces:
		var points := PackedVector2Array()
		for point in face:
			points.append(project_point(point, world_bounds, target))
		draw_colored_polygon(points, Color("665b66"))
	for outline in outlines:
		var points: PackedVector2Array=PackedVector2Array()
		for point in outline:
			points.append(project_point(point,world_bounds,target))
		draw_polyline(points,Color("a79aa5"),1.0,true)
	for exit in exits:
		var at: Vector2=project_point(exit,world_bounds,target)
		draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),Color("d8c0a3"))
	for stair in stairs:
		if is_instance_valid(stair):
			var heading: int = -1 if stair.stair_direction == PORTAL.StairDirection.ASCEND else 1
			_draw_stair_glyph(project_point(stair.global_position, world_bounds, target), heading, true)
	for gate in stair_gates:
		if is_instance_valid(gate):
			_draw_stair_glyph(project_point(gate.global_position, world_bounds, target), 1, bool(gate.opened))

func _draw_stair_glyph(at: Vector2, heading: int, open: bool) -> void:
	draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), Color("15131d"))
	var edge := Color("e4c5d0") if open else Color("a6958e")
	var steps := PackedVector2Array([
		at + Vector2(-4, 3 * heading), at + Vector2(-2, 3 * heading),
		at + Vector2(-2, 1 * heading), at + Vector2(0, 1 * heading),
		at + Vector2(0, -1 * heading), at + Vector2(2, -1 * heading),
		at + Vector2(2, -3 * heading), at + Vector2(4, -3 * heading),
	])
	draw_polyline(steps, edge, 1.4, true)
	if not open:
		draw_line(at + Vector2(-3, -4), at + Vector2(3, 4), Color("c57872"), 1.5, true)
