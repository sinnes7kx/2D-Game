extends Node2D
## Room-owned darkness; old room removal also removes its CanvasModulate.
const AMBIENT: Color=Color(0.27,0.275,0.32,1.0)
var room_root: Node2D
var light_anchors: Array[Dictionary]=[]
const GROUP_V366: String="catacomb_darkness_v366"
static var lantern_enabled: bool=true
var sampled_frame: int=-1
var sampled_position: Vector2=Vector2.INF
var sampled_lantern: bool=false
var sampled_exposure: float=1.0

static func is_catacomb(key: String) -> bool:
	return key.begins_with("catacomb_ashen_")

func _ready() -> void:
	add_to_group(GROUP_V366)
	var darkness:=CanvasModulate.new()
	darkness.name="DungeonAmbient"
	darkness.color=AMBIENT
	add_child(darkness)
	if not is_instance_valid(room_root):
		return
	install_wall_occluders(self, room_root.get_node_or_null("Collisions/Walls"))

	# Only collision-backed barriers occlude; open passages never retain a
	# phantom shadow. Ownership stays with the barrier itself.
	var devices: Node=room_root.get_node_or_null("Gameplay/CatacombDevicesV353")
	if devices!=null:
		for device in devices.get_children():
			if device.has_method("enable_catacomb_shadow_v366"):
				device.call("enable_catacomb_shadow_v366")

# Render-only occluders for authored wall polygons. Opening Crypt uses
# this without importing the Catacombs' stealth or ambient-light rules.
static func install_wall_occluders(parent: Node2D, walls: Node) -> void:
	if walls == null:
		return
	for node in walls.get_children():
		var wall := node as CollisionPolygon2D
		if wall == null or wall.disabled or wall.polygon.size() < 3:
			continue
		var occluder := LightOccluder2D.new()
		var shape := OccluderPolygon2D.new()
		shape.polygon = wall.polygon
		shape.closed = true
		occluder.occluder = shape
		parent.add_child(occluder)
		occluder.global_transform = wall.global_transform

# Logical illumination is independent of decorative particle/light budgets.
# Baseline keeps nearby silhouettes discoverable even with the lantern out.
static func exposure_from_distance(distance: float,radius: float) -> float:
	if radius<=0.0:
		return 0.0
	return 1.0-smoothstep(radius*0.25,radius,distance)

static func detection_reach(base: float,exposure: float) -> float:
	return maxf(minf(base,80.0),base*lerpf(0.38,1.0,clampf(exposure,0.0,1.0)))

static func sight_strength(exposure: float,distance: float) -> float:
	var close_contact: float=1.0-smoothstep(42.0,82.0,distance)
	return maxf(close_contact,lerpf(0.38,1.0,clampf(exposure,0.0,1.0)))

static func player_exposure(observer: Node,player: Node2D) -> float:
	if not is_instance_valid(observer) or not observer.is_inside_tree() or not is_instance_valid(player):
		return 1.0
	var darkness: Node=observer.get_tree().get_first_node_in_group(GROUP_V366)
	if darkness==null:
		return 1.0
	var active_room: Node=darkness.get("room_root") as Node
	if not is_instance_valid(active_room) or not active_room.is_ancestor_of(observer):
		return 1.0
	return float(darkness.call("sample_player_exposure",player.global_position))

func sample_player_exposure(point: Vector2) -> float:
	if lantern_enabled:
		return 1.0
	var frame: int=Engine.get_physics_frames()
	if sampled_frame==frame and sampled_position==point and sampled_lantern==lantern_enabled:
		return sampled_exposure
	sampled_frame=frame
	sampled_position=point
	sampled_lantern=lantern_enabled
	sampled_exposure=0.0
	for entry in light_anchors:
		var source: Node2D=entry.get("source") as Node2D
		if not is_instance_valid(source) or not source.is_visible_in_tree():
			continue
		if source.has_method("is_flame_lit") and not bool(source.call("is_flame_lit")):
			continue
		var at: Vector2=source.to_global(entry.get("offset",Vector2.ZERO))
		var strength: float=exposure_from_distance(point.distance_to(at),float(entry.get("diameter",320.0))*0.5)
		if strength<=sampled_exposure:
			continue
		if point.distance_squared_to(at)>1.0:
			var ray:=PhysicsRayQueryParameters2D.create(point,at,2)
			if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				continue
		sampled_exposure=strength
	return sampled_exposure
