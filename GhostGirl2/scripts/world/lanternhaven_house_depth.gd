extends Node2D
## Town-only house depth, window light and walkable road exits.
const HALO := preload("res://assets/animated/candle_glow.png")
const ROAD_EXIT_DISTANCE := 58.0
const WINDOWS: PackedVector2Array = [
	Vector2(1830, 1718),
	Vector2(4898, 1658), Vector2(1826, 3155), Vector2(5330, 3183),
	Vector2(4217, 1260), Vector2(4327, 1260),
]
const TRAIL_LANTERNS: PackedVector2Array = [
	Vector2(397, 2125), Vector2(779, 2170), Vector2(1310, 2190),
	Vector2(6510, 2400), Vector2(6805, 2375), Vector2(3470, 4260),
	Vector2(3395, 4485), Vector2(3660, 3980), Vector2(2580, 4315),
]
const LANTERN := preload("res://assets/world/westwood_roadside_lantern.webp")
const FLAME := preload("res://scripts/hearth_light_v242.gd")

var player: Node2D
var game: Node
var houses: Array[Node2D] = []
var doorways: Array[Node2D] = []
var road_exits: Array[Node2D] = []
var window_lights: Array[PointLight2D] = []
var clock := 0.0

func _ready() -> void:
	for child: Node in get_children():
		if child is Node2D and child.has_meta("front_edge"):
			houses.append(child)
	for portal: Node2D in $Portals.get_children():
		if portal.has_method("play_entry"):
			doorways.append(portal)
		if portal.has_meta("walk_exit"):
			road_exits.append(portal)
	for point: Vector2 in WINDOWS:
		window_lights.append(_light_at(point, Vector2(1.0, 0.74), 0.57))
	for point: Vector2 in TRAIL_LANTERNS:
		var lamp := Sprite2D.new()
		lamp.texture = LANTERN
		lamp.scale = Vector2(0.48, 0.48)
		lamp.offset.y = 34.0
		lamp.position = point
		lamp.z_index = -13
		add_child(lamp)
		var flame: Node2D = FLAME.new()
		flame.kind = "lantern"
		flame.light_seed = roundi(point.x)
		flame.position = point
		add_child(flame)
		_light_at(point + Vector2(0, 44), Vector2.ONE * 1.42, 0.67)
	for fixture: Node2D in $Gameplay/Effects.get_children():
		if fixture.name.begins_with("LanternGlow") or fixture.name == &"ColosseumLantern":
			_light_at(fixture.position + Vector2(0, 35), Vector2.ONE * 1.25, 0.48)
	_light_at($PlazaStonework.position, Vector2.ONE * 2.95, 0.70)

func bind_player_depth(actor: Node2D) -> void:
	player = actor
	game = get_parent()
	_update_depth()

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_update_depth()
	clock += delta
	for index: int in range(window_lights.size()):
		var light := window_lights[index]
		light.energy = 0.55 + 0.035 * sin(clock * 2.6 + index * 3.1) + 0.018 * sin(clock * 5.3 + index)
	for portal: Node2D in road_exits:
		if player is CharacterBody2D and not player.velocity.is_zero_approx() and player.global_position.distance_squared_to(portal.global_position) < ROAD_EXIT_DISTANCE * ROAD_EXIT_DISTANCE:
			if game.has_method("follow_town_road"):
				game.call("follow_town_road", portal)
			return

func _update_depth() -> void:
	var feet_y := to_local(player.global_position).y
	for house: Node2D in houses:
		var depth := 9 if feet_y < float(house.get_meta("front_edge")) else -47
		if house.z_index != depth:
			house.z_index = depth
	for doorway: Node2D in doorways:
		var depth := 9 if feet_y < doorway.position.y - 12.0 else -5
		if doorway.z_index != depth:
			doorway.z_index = depth

func _light_at(point: Vector2, stretch: Vector2, power: float) -> PointLight2D:
	var lamp := PointLight2D.new()
	lamp.texture = HALO
	lamp.position = point
	lamp.scale = stretch
	lamp.color = Color("ffbe77")
	lamp.energy = power
	add_child(lamp)
	return lamp
