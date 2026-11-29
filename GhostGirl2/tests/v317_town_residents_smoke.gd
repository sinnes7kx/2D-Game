extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var town: Node2D = TOWN.instantiate()
	root.add_child(town)
	var residents: Node2D = town.get_node("Gameplay/ResidentsV317")
	if residents.get_child_count() != 4 or not residents.y_sort_enabled:
		_fail("Resident count or y sorting")
		return
	var names: Array[String] = []
	var textures: Array[String] = []
	for child in residents.get_children():
		var npc: StaticBody2D = child as StaticBody2D
		if npc == null or not npc.is_in_group("interactable") or not npc.is_in_group("town_resident_v317") or npc.is_in_group("enemy"):
			_fail("Friendly interaction registration")
			return
		var art: Sprite2D = npc.get_node("Art") as Sprite2D
		var feet: CollisionShape2D = npc.get_node("Feet") as CollisionShape2D
		var label: String = str(npc.get("resident_name"))
		if art == null or art.texture == null or art.texture.get_size() != Vector2(128, 144) or feet == null or feet.shape == null or npc.collision_layer != 2 or npc.collision_mask != 0:
			_fail("Missing original artwork or foot collision")
			return
		if label.is_empty() or label in names or art.texture.resource_path in textures:
			_fail("Duplicate resident identity or artwork")
			return
		names.append(label)
		textures.append(art.texture.resource_path)
		var prompt: String = str(npc.call("prompt_text"))
		var first: String = str(npc.call("interact"))
		var second: String = str(npc.call("interact"))
		if not prompt.begins_with("E  TALK TO ") or not first.begins_with(label + " · ") or first == second or str(npc.call("interact")) != first:
			_fail("Resident interaction or remark cycle")
			return
	if get_nodes_in_group("town_resident_v317").size() != 4 or not get_nodes_in_group("enemy").is_empty():
		_fail("Town must remain safe")
		return
	town.free()
	if not get_nodes_in_group("town_resident_v317").is_empty():
		_fail("Resident group leaked after leaving town")
		return
	print("v3.17 PASS: four unique friendly residents, art, interaction, cleanup")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
