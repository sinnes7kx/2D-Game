extends Node
## Room-local AI and decoration budget. Only our own suspensions are restored.
## Keep all enemies, collisions, loot, world-state callbacks and puzzle nodes.
@export_range(800.0,3000.0,50.0) var enemy_wake_distance: float=1500.0
@export_range(1000.0,3800.0,50.0) var enemy_sleep_distance: float=1950.0
@export_range(750.0,3000.0,50.0) var decoration_wake_distance: float=1400.0
@export_range(900.0,3600.0,50.0) var decoration_sleep_distance: float=1750.0
@export_range(0.1,0.6,0.02) var refresh_seconds: float=0.16
const ENEMY_SCRIPTS: Array[String]=[
	"res://scripts/rose_wraith.gd","res://scripts/gothic_hunter.gd","res://scripts/moor_creature_v129.gd"]
const VISUAL_SCRIPTS: Array[String]=[
	"res://scripts/moor_waystone.gd","res://scripts/moor_lantern.gd","res://scripts/moor_story_slab_v134.gd"]
var awake_enemies: int=0
var sleeping_enemies: int=0
var paused_decorations: int=0
var _room_root: Node
var _decorations: Array[Node2D]=[]
var _paused: Dictionary={}
var _elapsed: float=0.0

func _ready() -> void:
	_room_root=get_parent()
	_find_decorations(_room_root)
	# Room entry sets spawn and camera after adding this scene.
	call_deferred("_refresh_activity")

func _find_decorations(parent: Node) -> void:
	for child in parent.get_children():
		var script_resource: Script=child.get_script() as Script
		if child is Node2D and script_resource!=null and script_resource.resource_path in VISUAL_SCRIPTS:
			_decorations.append(child)
		_find_decorations(child)

static func should_sleep(at: Vector2,player_at: Vector2,camera_rect: Rect2,radius: float,margin: float) -> bool:
	# Player range protects projectiles/combat; camera range also protects
	# visible enemies at unusual zoom, viewport aspect or camera smoothing.
	return at.distance_squared_to(player_at)>radius*radius and not camera_rect.grow(margin).has_point(at)

func _process(delta: float) -> void:
	_elapsed+=delta
	if _elapsed>=refresh_seconds:
		_elapsed=0.0
		_refresh_activity()

func _pause(node: Node2D,physics: bool) -> void:
	var id: int=node.get_instance_id()
	if _paused.has(id):
		return
	var sprite: AnimatedSprite2D=node.get_node_or_null("EnemyVisual") as AnimatedSprite2D
	var playing: bool=is_instance_valid(sprite) and sprite.is_playing()
	_paused[id]={"node":weakref(node),"process":node.is_processing(),"physics":node.is_physics_processing(),"sprite":playing}
	node.set_process(false)
	if physics:
		(node as CharacterBody2D).velocity=Vector2.ZERO
		node.set_physics_process(false)
	if playing:
		sprite.pause()

func _resume(node: Node2D) -> void:
	var id: int=node.get_instance_id()
	if not _paused.has(id):
		return
	var prior: Dictionary=_paused[id]
	_paused.erase(id)
	node.set_process(bool(prior["process"]))
	node.set_physics_process(bool(prior["physics"]))
	var sprite: AnimatedSprite2D=node.get_node_or_null("EnemyVisual") as AnimatedSprite2D
	if bool(prior["sprite"]) and is_instance_valid(sprite):
		sprite.play()
	node.queue_redraw()

func _refresh_activity() -> void:
	if not is_instance_valid(_room_root) or not is_inside_tree():
		return
	var player: Node2D=get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	if not is_instance_valid(player):
		return
	var point: Vector2=player.global_position
	var camera: Camera2D=player.get_node_or_null("Camera2D") as Camera2D
	var focus: Vector2=camera.get_screen_center_position() if camera!=null else point
	var extent: Vector2=player.get_viewport_rect().size
	if camera!=null:
		extent/=camera.zoom.abs().max(Vector2(0.01,0.01))
	var camera_rect: Rect2=Rect2(focus-extent*0.5,extent)
	for id in _paused.keys():
		var weak: WeakRef=_paused[id]["node"]
		var node: Node=weak.get_ref() as Node
		if not is_instance_valid(node) or not node.is_inside_tree() or not _room_root.is_ancestor_of(node):
			_paused.erase(id)
	awake_enemies=0
	sleeping_enemies=0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or not candidate is CharacterBody2D or candidate.is_queued_for_deletion() or not _room_root.is_ancestor_of(candidate):
			continue
		var enemy: CharacterBody2D=candidate
		var script_resource: Script=enemy.get_script() as Script
		# Bosses, boss summons and any externally disabled AI remain untouched.
		if script_resource==null or script_resource.resource_path not in ENEMY_SCRIPTS or enemy.is_in_group("v132_warden_summons"):
			awake_enemies+=1
			continue
		var paused: bool=_paused.has(enemy.get_instance_id())
		if paused:
			if not should_sleep(enemy.global_position,point,camera_rect,enemy_wake_distance,300.0):
				_resume(enemy)
		elif enemy.is_physics_processing() and should_sleep(enemy.global_position,point,camera_rect,maxf(enemy_sleep_distance,enemy_wake_distance+100.0),500.0):
			_pause(enemy,true)
		if _paused.has(enemy.get_instance_id()):
			sleeping_enemies+=1
		else:
			awake_enemies+=1
	paused_decorations=0
	for visual in _decorations:
		if not is_instance_valid(visual) or visual.is_queued_for_deletion():
			continue
		if _paused.has(visual.get_instance_id()):
			if not should_sleep(visual.global_position,point,camera_rect,decoration_wake_distance,200.0):
				_resume(visual)
		elif visual.is_processing() and should_sleep(visual.global_position,point,camera_rect,maxf(decoration_sleep_distance,decoration_wake_distance+100.0),350.0):
			_pause(visual,false)
		if _paused.has(visual.get_instance_id()):
			paused_decorations+=1
