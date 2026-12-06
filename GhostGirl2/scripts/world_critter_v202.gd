@tool
extends Node2D
## Wildlife can take player damage without joining hostile encounters or dropping loot.
## Editor-placed homes keep critters from spawning in walls or on the player.
const PERF=preload("res://scripts/performance_profiles_v230.gd")
const HARE_MOTION = preload("res://scripts/world/hare_motion.gd")
# Optional original raster sheets: eight (preferred) or four 128x96 frames,
# rows idle/move/flight. Legacy sheets retain their original cadence.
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
@export_range(0.0, 0.5, 0.01) var crow_reaction_delay: float = 0.0
var crow_alert_age: float = 0.0
var crow_atlas: Texture2D
var crow_row: int = 0
var crow_clock: float = 0.0
var fox_atlas: Texture2D
var fox_row: int = 0
var fox_clock: float = 0.0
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
# Presentation state is local to this room and never touches loot RNG.
var behavior: String = "rest"
var behavior_left: float = 0.0
var cycle_index: int = 0
var actual_speed: float = 0.0
var escape_direction: Vector2 = Vector2.RIGHT
var threat_left: float = 0.0
var hare_pose: int = HARE_MOTION.Pose.REST
var hare_phase: float = 0.0
var hare_alert_left: float = 0.0

const NEUTRAL = preload("res://scripts/combat/neutral_damage_targets.gd")
@export var neutral_max_health: float = 20.0
var neutral_health: float = 0.0
var neutral_hurtbox: Area2D

func affliction_health() -> float:
	return neutral_health if NEUTRAL.is_target(self) else 0.0

func hit(amount: float, _poise: float = 1.0) -> void:
	var before: float = neutral_health
	neutral_health = NEUTRAL.damage(self,neutral_health,amount)
	if before>0.0 and neutral_health<=0.0:
		NEUTRAL.die(self,neutral_hurtbox)


func _ready() -> void:
	home = position
	phase = float(posmod(name.hash(), 997)) / 997.0 * TAU
	z_index = 6
	behavior_left = 1.0 + phase * 0.5
	hare_phase = fposmod(phase, 8.0)
	var path: String=ART_DIR+species+".png"
	if ResourceLoader.exists(path,"Texture2D"):
		var candidate: Texture2D=load(path) as Texture2D
		if candidate!=null and valid_art_size(candidate.get_size()):
			art=candidate
	if species=="crow":
		crow_atlas=optional_motion_atlas("crow",6)
	elif species=="fox":
		fox_atlas=optional_motion_atlas("fox",4)
	set_process(true)
	if not Engine.is_editor_hint():
		neutral_health = neutral_max_health
		neutral_hurtbox = NEUTRAL.install(self, 15.0 if species=="fox" else 9.0, 12.0)

static func optional_motion_atlas(kind: String, rows: int) -> Texture2D:
	var path: String = ART_DIR+kind+"_motion.svg"
	if not ResourceLoader.exists(path,"Texture2D"):
		return null
	var candidate: Texture2D = load(path) as Texture2D
	return candidate if candidate!=null and candidate.get_size()==Vector2(1024,96*rows) else null

static func valid_art_size(size: Vector2) -> bool:
	return frame_columns(size)>0

static func frame_columns(size: Vector2) -> int:
	if size.y!=CELL.y*3:
		return 0
	if size.x==CELL.x*8:
		return 8
	return 4 if size.x==CELL.x*4 else 0

static func flight_height(value: float) -> float:
	return 62.0*smoothstep(0.0,1.0,clampf(value,0.0,1.0))

static func art_region(row: int,frame: int,columns: int=4) -> Rect2:
	return Rect2(posmod(frame,8 if columns==8 else 4)*CELL.x,clampi(row,0,2)*CELL.y,CELL.x,CELL.y)

static func playback_rate(row: int,columns: int) -> float:
	if columns==8:
		return 20.0 if row>0 else 4.0
	return 8.0 if row>0 else 2.0

static func painted_region(kind: String,airborne: bool=false) -> Rect2:
	match kind:
		"crow": return Rect2(POSE_CELL if airborne else 0,0,POSE_CELL,POSE_CELL)
		"hare": return Rect2(0,POSE_CELL,POSE_CELL,POSE_CELL)
		"fox": return Rect2(POSE_CELL,POSE_CELL,POSE_CELL,POSE_CELL)
		"moth": return Rect2(0,POSE_CELL*2,POSE_CELL,POSE_CELL)
		_: return Rect2()

func _process(delta: float) -> void:
	elapsed+=delta
	# The new hare atlas needs smooth temporal sampling even in low mode.
	# One shared texture and one draw per hare; other species retain their budget.
	if species != "hare" and not PERF.due(elapsed,PERF.ambient_hz()):
		return
	delta=elapsed
	elapsed=0.0
	time_alive += delta
	if Engine.is_editor_hint():
		if species == "hare":
			hare_phase = HARE_MOTION.next_phase(hare_phase, delta, hare_pose, 0.0)
		queue_redraw()
		return
	if not is_instance_valid(visitor):
		visitor=get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	var distance: float = INF
	var away: Vector2 = Vector2.ZERO
	if is_instance_valid(visitor):
		var difference: Vector2 = global_position - visitor.global_position
		distance = difference.length()
		away = difference.normalized()
	advance_behavior(delta, distance, away)
	if is_instance_valid(neutral_hurtbox):
		neutral_hurtbox.position.y = -12.0 - (flight_height(flight) if species=="crow" else 0.0)
	if species=="crow":
		advance_crow_pose(delta)
	elif species=="fox":
		advance_fox_pose(delta)
	queue_redraw()

static func alert_radius(kind: String) -> float:
	match kind:
		"hare": return 125.0
		"crow": return 115.0
		"fox": return 92.0
		_: return 48.0

static func pace(kind: String, mode: String) -> float:
	if kind == "hare":
		match mode:
			"flee": return 150.0
			"return": return 44.0
			"forage": return 9.0
			_: return 35.0
	var normal: float = 23.0 if kind == "fox" else (30.0 if kind == "moth" else 19.0)
	return normal * (2.8 if mode == "flee" else (0.32 if mode == "forage" else 1.0))

func advance_behavior(delta: float, distance: float, away: Vector2) -> void:
	var radius: float = alert_radius(species)
	# Hysteresis prevents repeated takeoff/landing at the edge of detection.
	var threatened: bool = distance < radius or (threat_left > 0.0 and distance < radius + 24.0)
	if species=="crow":
		crow_alert_age = crow_alert_age + delta if threatened else 0.0
		threatened = threatened and (behavior=="flee" or crow_alert_age>=crow_reaction_delay)
	if threatened:
		if species == "hare" and behavior != "flee":
			hare_alert_left = 0.08
		threat_left = 1.4
		if away.length_squared() > 0.001:
			escape_direction = away.normalized()
		behavior = "flee"
	else:
		threat_left = maxf(0.0, threat_left - delta)
		if behavior == "flee" and threat_left <= 0.0:
			behavior = "return"
			behavior_left = 0.0
		elif behavior != "flee" and behavior != "return":
			behavior_left -= delta
			if behavior_left <= 0.0:
				cycle_index = (cycle_index + 1) % 3
				behavior = ["rest", "roam", "forage"][cycle_index]
				behavior_left = [3.1, 5.4, 2.8][cycle_index] + phase * 0.18
	var escaping: bool = behavior == "flee"
	var flee_accel: float = 6.0 if species == "hare" else 2.0
	flee = move_toward(flee, 1.0 if escaping else 0.0, delta * (flee_accel if escaping else 0.8))
	if species == "crow":
		flight = move_toward(flight, 1.0 if escaping else 0.0, delta * (2.2 if escaping else 0.55))
	var target: Vector2 = offset
	var t: float = time_alive * wander_speed + phase
	match behavior:
		"flee":
			target = escape_direction * wander_radius
		"return":
			target = Vector2.ZERO
			if offset.length() <= 1.0 and flight <= 0.01:
				behavior = "rest"
				cycle_index = 0
				behavior_left = 2.6
		"roam":
			target = Vector2(sin(t * 0.84) * wander_radius, cos(t * 0.57) * wander_radius * 0.43)
		"forage":
			# Short, slow exploratory steps, not collectible resources.
			target = Vector2(sin(t * 0.38) * wander_radius * 0.7, cos(t * 0.46) * wander_radius * 0.35)
	if species == "hare" and behavior == "forage" and sin(t * 3.2) > 0.0:
		target = offset
	target = target.limit_length(wander_radius)
	var prior: Vector2 = offset
	var move_speed: float = pace(species, behavior) * wander_speed
	if species == "hare" and escaping:
		move_speed = lerpf(75.0, pace(species, behavior), flee) * maxf(wander_speed, 0.85)
	var move_delta: float = delta
	if species == "hare" and escaping:
		move_delta = maxf(0.0, delta - hare_alert_left)
	offset = offset.move_toward(target, move_speed * move_delta).limit_length(wander_radius)
	position = home + offset
	var motion: Vector2 = offset - prior
	actual_speed = motion.length() / maxf(delta, 0.00001)
	if absf(motion.x) > 0.025:
		facing = signf(motion.x)
	if species == "hare":
		hare_alert_left = maxf(0.0, hare_alert_left - delta)
		var next_pose: int = HARE_MOTION.ground_pose(actual_speed, escaping, behavior == "forage", threatened)
		if next_pose != hare_pose:
			hare_pose = next_pose
			hare_phase = 0.0
		hare_phase = HARE_MOTION.next_phase(hare_phase, delta, hare_pose, actual_speed)

static func crow_pose_row(mode: String, lift: float, speed: float) -> int:
	if mode=="flee":
		return 3 if lift<0.85 else 4
	if lift>0.01:
		return 5 if lift<0.42 else 4
	if mode=="forage" and speed<3.0:
		return 1
	return 2 if speed>1.5 else 0

func advance_crow_pose(delta: float) -> void:
	var next: int = crow_pose_row(behavior,flight,actual_speed)
	if next!=crow_row:
		crow_row=next
		crow_clock=0.0
	crow_clock+=delta

static func crow_frame(row: int, age: float, seed_phase: float) -> int:
	var rate: float = 4.0 if row==0 else (12.0 if row==1 else 20.0)
	if row in [3,5]:
		return clampi(floori(age*rate),0,7)
	return posmod(floori(age*rate+seed_phase*1.27),8)

static func fox_pose_row(mode: String, speed: float) -> int:
	if speed>1.5:
		return 3 if mode=="flee" and speed>28.0 else 2
	return 1 if mode=="forage" else 0

static func fox_frame(row: int, age: float, seed_phase: float) -> int:
	var rate: float = 4.0 if row==0 else (10.0 if row==1 else 20.0)
	return posmod(floori(age*rate+seed_phase*1.27),8)

func advance_fox_pose(delta: float) -> void:
	var next: int = fox_pose_row(behavior,actual_speed)
	if next!=fox_row:
		fox_row=next
		fox_clock=0.0
	fox_clock+=delta

func _draw() -> void:
	if species=="fox" and fox_atlas!=null and fox_atlas.get_size()==Vector2(1024,384):
		_draw_critter_ellipse(Vector2(0,1),Vector2(18,3.8),Color(0.08,0.06,0.10,0.23))
		var frame: int = fox_frame(fox_row,fox_clock,phase)
		draw_set_transform(Vector2.ZERO,0.0,Vector2(facing,1.0))
		draw_texture_rect_region(fox_atlas,Rect2(-32,-41,64,48),Rect2(frame*128,fox_row*96,128,96))
		draw_set_transform(Vector2.ZERO)
		return
	if species=="crow" and crow_atlas!=null and crow_atlas.get_size()==Vector2(1024,576):
		var lift: float = flight_height(flight)
		_draw_critter_ellipse(Vector2(0,1),Vector2(10,3),Color(0.08,0.06,0.10,0.22-minf(lift/400.0,0.15)))
		var frame: int = crow_frame(crow_row,crow_clock,phase)
		draw_set_transform(Vector2(0,-lift),0.0,Vector2(facing,1.0))
		draw_texture_rect_region(crow_atlas,Rect2(-24,-31.5,48,36),Rect2(frame*128,crow_row*96,128,96))
		draw_set_transform(Vector2.ZERO)
		return
	if species == "hare" and HARE_MOTION.valid_atlas(HARE_MOTION.TEXTURE):
		# Anchored at the feet; sprint extension and hop height are in the art.
		var size: float = HARE_MOTION.WORLD_SIZE
		_draw_critter_ellipse(Vector2(0, 1), Vector2(11, 3.2), Color(0.08, 0.06, 0.10, 0.23))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
		draw_texture_rect_region(HARE_MOTION.TEXTURE, Rect2(-size * 0.5, -size * HARE_MOTION.FOOT_Y / HARE_MOTION.CELL, size, size), HARE_MOTION.frame_region(hare_pose, floori(hare_phase)))
		draw_set_transform(Vector2.ZERO)
		return
	var drift: float = sin(time_alive * 2.0 + phase)
	var ink: Color = Color("483f4b")
	var highlight: Color = Color("bbacc0")
	var lift: float=flight_height(flight) if species=="crow" else (12.0 if species=="moth" else 0.0)
	if lift > 1.0:
		_draw_critter_ellipse(Vector2(0, 1), Vector2(12, 4), Color(0.08, 0.06, 0.10, 0.25 - minf(lift / 400.0, 0.15)))
	if art!=null and valid_art_size(art.get_size()):
		var moving: bool=actual_speed>1.5
		var row: int=2 if species=="crow" and flight>0.12 else (1 if moving or species=="moth" else 0)
		var columns: int=frame_columns(art.get_size())
		var frame: int=floori(time_alive*playback_rate(row,columns)+phase*1.27)
		var width: float=48.0 if species=="fox" else (30.0 if species=="moth" else 36.0)
		var height: float=width*0.75
		draw_set_transform(Vector2(0,-lift),0.0,Vector2(facing,1.0))
		draw_texture_rect_region(art,Rect2(-width*0.5,-height,width,height),art_region(row,frame,columns))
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
		# Existing painted flight pose only: subtle independent cadence,
		# not a substitute for authored wing articulation.
		squash=0.94+0.06*sin(time_alive*14.0+phase)
	elif species=="hare" and actual_speed>1.5:
		bob=-minf(4.0,actual_speed*0.12)*absf(sin(time_alive*7.0))
	elif behavior=="forage" and species!="moth":
		tilt=0.045*sin(time_alive*3.1)
	elif behavior=="rest" and species!="moth":
		bob=0.5*sin(time_alive*1.8+phase)
	draw_set_transform(Vector2(0,-lift+bob),tilt,Vector2(facing*squash,1.0))
	draw_texture_rect_region(SHARED_ART,Rect2(-size*0.5,-size,size,size),region)
	draw_set_transform(Vector2.ZERO)
	return true
