extends Node2D
## A room-owned cosmetic trail. Only authored soft-ground paths accept prints.
const PERF = preload("res://scripts/performance_profiles_v230.gd")
const LIMIT: int = 64
const LIFETIME: float = 4.0
const SAMPLE_INTERVAL: float = 0.065
const TELEPORT_LIMIT: float = 36.0
const SOLE := [Vector2(-3, -2), Vector2(-2, -6), Vector2(1, -7), Vector2(4, -4), Vector2(3, -1), Vector2(-2, 0)]
const HEEL := [Vector2(-2, 2), Vector2(2, 2), Vector2(2, 5), Vector2(-2, 5)]
@export var trail: PackedVector2Array
@export var branch: PackedVector2Array
@export var half_width: float = 30.0
@export var ink: Color = Color(0.14, 0.11, 0.13, 0.35)
var tracks: Dictionary = {}
var marks: Array[Dictionary] = []
var clock: float = 0.0
var pending: float = 0.0

func _ready() -> void:
	add_to_group("ground_contact_footprints")

func soft_ground_at(point: Vector2) -> bool:
	for path in [trail, branch]:
		for i in range(1, path.size()):
			if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, path[i - 1], path[i])) <= half_width * half_width:
				return true
	return false

func _physics_process(delta: float) -> void:
	clock += delta
	pending += delta
	if pending < SAMPLE_INTERVAL:
		return
	pending = 0.0
	var had_marks := not marks.is_empty()
	while not marks.is_empty() and clock - float(marks[0]["time"]) >= LIFETIME:
		marks.pop_front()
	var hero := get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	var nearby_ids: Dictionary = {}
	if is_instance_valid(hero):
		_sample(hero, 1.0, nearby_ids)
		for candidate in get_tree().get_nodes_in_group("enemies"):
			var enemy := candidate as Node2D
			if enemy != null and get_parent().is_ancestor_of(enemy) and enemy.global_position.distance_squared_to(hero.global_position) <= 720.0 * 720.0:
				_sample(enemy, 1.18, nearby_ids)
	for id in tracks.keys():
		if not nearby_ids.has(id):
			tracks.erase(id)
	if had_marks or not marks.is_empty():
		queue_redraw()

func _sample(actor: Node2D, size_factor: float, nearby_ids: Dictionary) -> void:
	if not actor.has_method("can_leave_footprints"):
		return
	var id := actor.get_instance_id()
	if actor.has_method("uses_contact_footprints") and bool(actor.call("uses_contact_footprints")):
		tracks.erase(id)
		return # Player contact stream owns footprints for reviewed eight-pose gaits.
	if not bool(actor.call("can_leave_footprints")):
		tracks.erase(id)
		return
	nearby_ids[id] = true
	var point := to_local(actor.global_position)
	var track: Dictionary = tracks.get(id, {"position": point, "distance": 0.0, "side": -1.0})
	var motion: Vector2 = point - (track["position"] as Vector2)
	var traveled: float = motion.length()
	track["position"] = point
	if traveled > TELEPORT_LIMIT:
		track["distance"] = 0.0
	elif traveled > 0.1:
		track["distance"] = float(track["distance"]) + traveled
	var spacing: float = 21.0 * size_factor
	if traveled > 0.1 and traveled <= TELEPORT_LIMIT and float(track["distance"]) >= spacing:
		track["distance"] = fmod(float(track["distance"]), spacing)
		var heading := motion.normalized()
		var stamp := point + heading.orthogonal() * float(track["side"]) * 6.0 * size_factor
		track["side"] = -float(track["side"])
		_stamp(stamp,heading,size_factor)
	tracks[id] = track

# The player uses the body-facing axis rather than travel heading, so a
# backpedal leaves feet oriented toward the target rather than away.
func record_player_contact(world_point: Vector2,world_heading: Vector2,side: float) -> void:
	if not is_visible_in_tree() or not world_point.is_finite() or not world_heading.is_finite() or world_heading.is_zero_approx():
		return
	var heading: Vector2=(to_local(world_point+world_heading)-to_local(world_point)).normalized()
	if heading.is_zero_approx():
		return
	var point: Vector2=to_local(world_point)+heading.orthogonal()*clampf(side,-1.0,1.0)*6.0
	_stamp(point,heading,1.0)
	
# Exact world-space contact shared with the terrain audio. Keep the legacy
# root/side entry point above for callers without a resolved contact.
func record_player_contact_at(world_point: Vector2,world_heading: Vector2) -> void:
	if not is_visible_in_tree() or not world_point.is_finite() or not world_heading.is_finite() or world_heading.is_zero_approx():
		return
	var heading: Vector2=(to_local(world_point+world_heading)-to_local(world_point)).normalized()
	if heading.is_zero_approx():
		return
	_stamp(to_local(world_point),heading,1.0)

func _stamp(point: Vector2,heading: Vector2,size_factor: float) -> void:
	if not soft_ground_at(point) or _in_water(to_global(point)):
		return
	var cap: int = LIMIT / 2 if PERF.profile == PERF.Profile.LOW else LIMIT
	while marks.size() >= cap:
		marks.pop_front()
	marks.append({"point":point,"angle":heading.angle()+PI*0.5,"size":size_factor,"time":clock})
	queue_redraw()

func _in_water(point: Vector2) -> bool:
	for water in get_tree().get_nodes_in_group("water_body"):
		if get_parent().is_ancestor_of(water) and water.has_method("contains_world_point") and water.call("contains_world_point", point):
			return true
	return false

func _draw() -> void:
	var sole := PackedVector2Array(SOLE)
	var heel := PackedVector2Array(HEEL)
	for stamp in marks:
		var alpha := 1.0 - smoothstep(0.6, LIFETIME, clock - float(stamp["time"]))
		var tint := Color(ink, ink.a * alpha)
		draw_set_transform(stamp["point"], float(stamp["angle"]), Vector2.ONE * float(stamp["size"]))
		draw_colored_polygon(sole, tint)
		draw_colored_polygon(heel, tint)
	draw_set_transform(Vector2.ZERO)
