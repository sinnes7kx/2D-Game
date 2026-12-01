@tool
extends Node2D
## Small, original gothic overworld wildlife: no loot, collisions or save writes.
## Editor-placed homes keep critters from spawning in walls or on the player.
const PERF=preload("res://scripts/performance_profiles_v230.gd")
# Optional original raster sheets: four 128x96 frames, rows idle/move/flight.
# Absent or malformed art retains the existing fallback, never hides wildlife.
const ART_DIR: String="res://assets/world/wildlife/"
const CELL: Vector2i=Vector2i(128,96)
# Five original game-scale raster poses; full directional animation atlases
# still take precedence when installed. One shared texture for all critters.
const SHARED_ART=preload("res://assets/world/wildlife/woodland_poses.webp")
const POSE_CELL: int=48
@export_enum("moth", "hare", "crow", "fox") var species: String = "moth"
@export_range(12.0, 110.0, 2.0) var wander_radius: float = 46.0
@export_range(0.2, 1.8, 0.1) var wander_speed: float = 0.65
var time_alive: float = 0.0
var home: Vector2 = Vector2.ZERO
var offset: Vector2 = Vector2.ZERO
var facing: float = 1.0
var phase: float = 0.0
var flee: float = 0.0
var flight: float=0.0
var art: Texture2D
var elapsed: float=0.0
var visitor: Node2D

func _ready() -> void:
	home = position
	phase = float(posmod(name.hash(), 997)) / 997.0 * TAU
	z_index = 6
	var path: String=ART_DIR+species+".png"
	if ResourceLoader.exists(path,"Texture2D"):
		var candidate: Texture2D=load(path) as Texture2D
		if candidate!=null and valid_art_size(candidate.get_size()):
			art=candidate
	set_process(true)

static func valid_art_size(size: Vector2) -> bool:
	return size==Vector2(512,288)

static func flight_height(value: float) -> float:
	return 62.0*smoothstep(0.0,1.0,clampf(value,0.0,1.0))

static func art_region(row: int,frame: int) -> Rect2:
	return Rect2(posmod(frame,4)*CELL.x,clampi(row,0,2)*CELL.y,CELL.x,CELL.y)

static func painted_region(kind: String,airborne: bool=false) -> Rect2:
	match kind:
		"crow": return Rect2(POSE_CELL if airborne else 0,0,POSE_CELL,POSE_CELL)
		"hare": return Rect2(0,POSE_CELL,POSE_CELL,POSE_CELL)
		"fox": return Rect2(POSE_CELL,POSE_CELL,POSE_CELL,POSE_CELL)
		"moth": return Rect2(0,POSE_CELL*2,POSE_CELL,POSE_CELL)
		_: return Rect2()

func _process(delta: float) -> void:
	elapsed+=delta
	if not PERF.due(elapsed,PERF.ambient_hz()):
		return
	delta=elapsed
	elapsed=0.0
	time_alive += delta
	if Engine.is_editor_hint():
		queue_redraw()
		return
	if not is_instance_valid(visitor):
		visitor=get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	var player: Node2D=visitor
	var nearby: bool = is_instance_valid(player) and player.global_position.distance_to(global_position) < 115.0
	if species=="crow":
		flight=move_toward(flight,1.0 if nearby else 0.0,delta*(2.2 if nearby else 0.55))
	flee = move_toward(flee, 1.0 if nearby else 0.0, delta * (1.8 if nearby else 0.65))
	var t: float = time_alive * wander_speed + phase
	var target: Vector2 = Vector2(sin(t * 0.84) * wander_radius, cos(t * 0.57) * wander_radius * 0.43)
	if nearby and is_instance_valid(player):
		target += (global_position - player.global_position).normalized() * flee * minf(35.0, wander_radius * 0.65)
	target = target.limit_length(wander_radius)
	var prior: Vector2=offset
	offset = offset.lerp(target, minf(1.0, delta * 1.6))
	position = home + offset
	var motion: Vector2=offset-prior
	if absf(motion.x)>0.025:
		facing=signf(motion.x)
	queue_redraw()

func _draw() -> void:
	var drift: float = sin(time_alive * 2.0 + phase)
	var ink: Color = Color("483f4b")
	var highlight: Color = Color("bbacc0")
	var lift: float=flight_height(flight) if species=="crow" else (12.0 if species=="moth" else 0.0)
	if art!=null:
		var moving: bool=flee>0.15 or offset.length_squared()>4.0
		var row: int=2 if species=="crow" and flight>0.12 else (1 if moving or species=="moth" else 0)
		var frame: int=floori(time_alive*(8.0 if row>0 else 2.0))
		var width: float=48.0 if species=="fox" else (30.0 if species=="moth" else 36.0)
		var height: float=width*0.75
		draw_set_transform(Vector2(0,-lift),0.0,Vector2(facing,1.0))
		draw_texture_rect_region(art,Rect2(-width*0.5,-height,width,height),art_region(row,frame))
		draw_set_transform(Vector2.ZERO)
		return
	if _draw_painted_pose(lift):
		return
	match species:
		"moth":
			var flap: float = 1.0 + 0.25 * sin(time_alive * 11.0 + phase)
			draw_circle(Vector2(0, -17 + drift * 3.0), 4.0, Color("baa6be"))
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(0, -18), Vector2(side * 12.0 * flap, -26), Vector2(side * 9.0 * flap, -13)]), Color("82798c"))
			draw_circle(Vector2(0, -17 + drift * 3.0), 1.3, Color("f1d9d4"))
		"hare":
			_draw_critter_ellipse(Vector2(0, 3), Vector2(16, 9), ink)
			draw_circle(Vector2(10 * facing, -6), 8.0, Color("6c606e"))
			for j in [-1.0, 1.0]:
				draw_line(Vector2(10 * facing + j * 2.5, -10), Vector2(10 * facing + j * 4.0, -29), Color("6c606e"), 5.0, true)
			draw_circle(Vector2(13 * facing, -7), 1.6, highlight)
			draw_circle(Vector2(-13 * facing, 2), 4.6, Color("a698aa"))
		"crow":
			# Retain the legacy silhouette until its original raster sheet is installed.
			if flight>0.12:
				var wing: float=8.0+7.0*sin(time_alive*15.0)
				var c: Color=Color("4e4656")
				draw_colored_polygon(PackedVector2Array([Vector2(-4,-lift),Vector2(-17,-lift-wing),Vector2(4,-lift-3),Vector2(17,-lift-wing)]),c)
			_draw_critter_ellipse(Vector2(0,-lift),Vector2(16,8),Color("36333f"))
			draw_circle(Vector2(12*facing,-7-lift),7.0,Color("393543"))
			draw_colored_polygon(PackedVector2Array([Vector2(14*facing,-8-lift),Vector2(27*facing,-5-lift),Vector2(14*facing,-3-lift)]),Color("b59b84"))
			draw_line(Vector2(-10*facing,-3-lift),Vector2(-21*facing,-12-lift),Color("5b5364"),3.0,true)
			draw_circle(Vector2(13*facing,-8-lift),1.3,Color("d3c1d9"))
		"fox":
			_draw_critter_ellipse(Vector2(0, 0), Vector2(22, 8), Color("76545f"))
			draw_circle(Vector2(15 * facing, -10), 9.0, Color("8e6974"))
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(12 * facing + side * 5, -14), Vector2(16 * facing + side * 8, -30), Vector2(17 * facing + side * 10, -12)]), Color("5e4356"))
			draw_line(Vector2(-13 * facing, -3), Vector2(-30 * facing, -13 + drift * 2), Color("916b79"), 9.0, true)
			draw_circle(Vector2(19 * facing, -10), 1.3, highlight)

func _draw_critter_ellipse(center: Vector2, size: Vector2, ink: Color) -> void:
	draw_set_transform(center, 0.0, size / Vector2(10.0, 10.0))
	draw_circle(Vector2.ZERO, 10.0, ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# Shared pose art, not a bespoke walk cycle. Motion remains presentation-only.
# Small airborne/ground separation keeps the existing world origin stable.
func _draw_painted_pose(lift: float) -> bool:
	var flying: bool=species=="crow" and flight>0.12
	var region: Rect2=painted_region(species,flying)
	if not region.has_area() or SHARED_ART.get_size()!=Vector2(96,144):
		return false
	var size: float=54.0 if species=="fox" else (46.0 if flying else (32.0 if species=="moth" else 38.0))
	var bob: float=0.0
	var tilt: float=0.0
	var squash: float=1.0
	if species=="moth":
		bob=2.0*sin(time_alive*3.0+phase)
		squash=0.84+0.16*sin(time_alive*11.0+phase)
	elif flying:
		bob=2.0*sin(time_alive*5.0+phase)
		tilt=0.045*sin(time_alive*4.0+phase)
	elif species=="hare" and flee>0.15:
		bob=-2.5*absf(sin(time_alive*7.0))
	draw_set_transform(Vector2(0,-lift+bob),tilt,Vector2(facing*squash,1.0))
	draw_texture_rect_region(SHARED_ART,Rect2(-size*0.5,-size,size,size),region)
	draw_set_transform(Vector2.ZERO)
	return true
