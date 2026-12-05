extends Node2D
## House art occludes by foot position so roof silhouettes never cut the player
## while they walk past the front door.
const FRONT_EDGES: Dictionary[NodePath, float] = {
	^"StashForeground": 876.0,
	^"ChapelForeground": 696.0,
	^"EastHouseForeground": 836.0,
	^"WorkshopForeground": 1876.0,
	^"MerchantForeground": 1896.0,
	^"lodgeExteriorV340": 512.0,
	^"apothecaryExteriorV340": 452.0,
}

var player: Node2D
var houses: Array[Node2D] = []
var front_edges: Array[float] = []

func bind_player_depth(actor: Node2D) -> void:
	player = actor
	for path: NodePath in FRONT_EDGES:
		houses.append(get_node(path) as Node2D)
		front_edges.append(FRONT_EDGES[path])
	_update_depth()

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		_update_depth()

func _update_depth() -> void:
	var feet_y := to_local(player.global_position).y
	for index: int in range(houses.size()):
		var depth := 9 if feet_y < front_edges[index] else -47
		if houses[index].z_index != depth:
			houses[index].z_index = depth
