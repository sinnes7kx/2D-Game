@tool
extends Node2D
@export var danger_size: Vector2 = Vector2(112,112)
@export var strike_damage: float = 34.0
@export var trigger_radius: float = 31.0
@export var warning_seconds: float = 0.62
@export var manual_only_v354: bool = false
var clock: float = 0.0
var cooldown: float = 0.0
var armed: bool = true
var warning: bool = false
func _ready() -> void:
	if Engine.is_editor_hint():
		set_physics_process(false)
func trigger_manual_v354() -> bool:
	if warning or cooldown > 0.0:
		return false
	armed = true
	return trigger_v353()

func trigger_v353() -> bool:
	if warning or not armed or cooldown > 0.0:
		return false
	warning = true
	armed = false
	clock = warning_seconds
	queue_redraw()
	return true
func _physics_process(delta: float) -> void:
	var root: Node = get_tree().current_scene
	if root != null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD")):
		return
	var occupied: bool = false
	for group in ["ghost_girl_player","enemies","human_corpse_v351"]:
		for node in get_tree().get_nodes_in_group(group):
			if is_instance_valid(node) and node is Node2D and not node.is_queued_for_deletion() and global_position.distance_to(node.global_position) <= trigger_radius:
				if group != "ghost_girl_player" or float(node.get("jump_time_left")) <= 0.0:
					occupied = true
	if warning:
		clock -= delta
		if clock <= 0.0:
			warning = false
			_release()
			cooldown = 3.2
	elif cooldown > 0.0:
		cooldown = maxf(0.0,cooldown-delta)
	elif not occupied:
		armed = true
	elif armed and not manual_only_v354:
		trigger_v353()
	queue_redraw()
func _release() -> void:
	var danger := Rect2(-danger_size*0.5,danger_size)
	for group in ["ghost_girl_player","enemies"]:
		for actor in get_tree().get_nodes_in_group(group):
			if not is_instance_valid(actor) or actor.is_queued_for_deletion() or not actor is Node2D or not danger.has_point(to_local(actor.global_position)):
				continue
			if group == "ghost_girl_player":
				if float(actor.get("jump_time_left")) <= 0.0 and actor.has_method("receive_damage"):
					actor.call("receive_damage",strike_damage,global_position)
			elif actor.has_method("hit_environment_v354"):
				actor.call("hit_environment_v354",strike_damage,global_position)
			elif actor.has_method("hit"):
				actor.call("hit",strike_damage,1.4)
	preload("res://scripts/world/world_noise_v354.gd").emit(self,global_position,325.0,1.0)
	preload("res://scripts/combat_juice_v194.gd").play(get_tree().current_scene,global_position,"surface_metal",-9.0)
	preload("res://scripts/impact_spawner_v149.gd").burst(get_parent(),global_position,"stone",1.3,Vector2.UP,353)
func _draw() -> void:
	draw_rect(Rect2(-28,-28,56,56),Color("3a3035"))
	draw_rect(Rect2(-25,-25,50,50),Color("80716a"),false,2.0)
	for i in range(3):
		draw_line(Vector2(-21,-14+i*14),Vector2(21,-14+i*14),Color("51484a"),2.0)
	if warning:
		var rect := Rect2(-danger_size*0.5,danger_size)
		draw_rect(rect,Color(0.85,0.29,0.19,0.18))
		draw_rect(rect,Color(0.91,0.50,0.29,0.85),false,2.0)
	elif cooldown > 2.9:
		for i in range(7):
			var x: float = -danger_size.x*0.42+float(i)*danger_size.x*0.14
			draw_colored_polygon(PackedVector2Array([Vector2(x-8,20),Vector2(x+8,20),Vector2(x,-23)]),Color("b7a09a"))
