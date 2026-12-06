extends CharacterBody2D
## Single-opponent arena boss. All attacks resolve once after a visible tell.
signal defeated(boss_id: String)
const FX = preload("res://scripts/impact_spawner_v149.gd")
const AUDIO = preload("res://scripts/combat_juice_v194.gd")
const SHADOW = preload("res://scripts/atmosphere_textures_v278.gd")
const ART: Dictionary = {
	"iron":preload("res://assets/world/arena_v279/iron_penitent.svg"),
	"bell":preload("res://assets/world/arena_v279/bell_widow.svg"),
	"astral":preload("res://assets/world/arena_v279/astral_inquisitor.svg"),
	"gravebound":preload("res://assets/world/arena_v279/gravebound_executioner.svg")
}
const EXECUTIONER_CLEAVER: Texture2D = preload("res://assets/world/arena_v279/gravebound_cleaver.svg")
const DATA: Dictionary = {
	"iron":{"title":"THE IRON PENITENT","hp":320.0,"speed":112.0,"color":Color("d6af91"),"reward":"res://items/hollowbell_maul_v277.tres","hint":"Circle behind the shield or break its guard with heavy blows."},
	"bell":{"title":"THE BELL WIDOW","hp":390.0,"speed":102.0,"color":Color("dab1cf"),"reward":"res://items/frostveil_bow_v277.tres","hint":"Jump the ground pulses. Punish the recovery."},
	"astral":{"title":"THE ASTRAL INQUISITOR","hp":440.0,"speed":142.0,"color":Color("aebff4"),"reward":"res://items/mourning_star_crossbow_v277.tres","hint":"Hook the exposed channel; evade the locked beam."},
	"gravebound":{"title":"THE GRAVEBOUND EXECUTIONER","hp":420.0,"speed":116.0,"color":Color("d4a18a"),"reward":"res://items/gravebell_maul_v170.tres","hint":"Circle the cleaver, jump the stomp, and punish the long recovery."}
}
const FLOOR: Rect2 = Rect2(155,205,1490,860)
const ATTACK_RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
const SEEK: int = 0
const TELL: int = 1
const RECOVER: int = 2
const STAGGER: int = 3
const WAVE: int = 4
const CHARGE: int = 5
const INTERVAL: int = 6
const WAVE_MAX: float = 490.0
const WAVE_SPEED: float = 390.0
const WAVE_HALF: float = 16.0
const CHARGE_SPEED: float = 680.0
const CHARGE_LENGTH: float = 420.0
var wave_radius: float = 0.0
var wave_contact_done: bool = false
var previous_gap: float = 0.0
var charge_left: float = 0.0
var charge_contact_done: bool = false
var followups: Array[String] = []
var phase_announced: bool = false
const AFFLICTIONS=preload("res://scripts/combat/afflictions_v331.gd")
var afflictions: RefCounted
var opening: String = ""
var champion: bool = false
var damage_taken_contacts: int = 0
var boss_id: String = "iron"
var health: float = 320.0
var maximum_health: float = 320.0
var player: CharacterBody2D
var mode: int = SEEK
var phase: int = 1
var timer: float = 0.6
var total: float = 1.0
var attack: String = ""
var direction: Vector2 = Vector2.DOWN
var target_point: Vector2 = Vector2.ZERO
var attack_index: int = 0
var poise: float = 0.0
var hook_cooldown: float = 0.0
var frost_left: float = 0.0
var frost_factor: float = 1.0
var flash: float = 0.0
var release_left: float = 0.0
var age: float = 0.0
var dead: bool = false

func _ready() -> void:
	maximum_health=float(DATA[boss_id]["hp"])*(1.28 if champion else 1.0)
	health=maximum_health
	collision_layer=16
	collision_mask=2
	add_to_group("enemies")
	set_meta("arrow_impact_material","metal" if boss_id in ["iron","gravebound"] else "magic")
	var feet: CollisionShape2D = CollisionShape2D.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius=36.0
	feet.shape=shape
	feet.position=Vector2(0,-29)
	add_child(feet)
	var area: Area2D = Area2D.new()
	area.name="SpellHurtbox"
	area.collision_layer=32
	area.collision_mask=0
	area.monitoring=false
	add_child(area)
	var body: CollisionShape2D = CollisionShape2D.new()
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius=41.0
	capsule.height=132.0
	body.shape=capsule
	body.position=Vector2(0,-66)
	area.add_child(body)

static func hit_region(kind: String, origin: Vector2, axis: Vector2, mark: Vector2, point: Vector2, airborne: bool) -> bool:
	var offset: Vector2 = point-origin
	var d: float = offset.length()
	match kind:
		"shield_sweep": return d<=160.0 and (d<1.0 or axis.dot(offset.normalized())>=0.25)
		"shield_lance": return d<=285.0 and axis.dot(offset)>=0.0 and absf(offset.cross(axis))<=39.0
		"bell_pulse": return not airborne and d<=245.0
		"bell_sweep": return d<=170.0 and (d<1.0 or axis.dot(offset.normalized())>=-0.18)
		"astral_beam": return d<=1050.0 and axis.dot(offset)>=0.0 and absf(offset.cross(axis))<=43.0
		"astral_seal": return point.distance_to(mark)<=118.0
		"grave_cleave": return d<=195.0 and (d<1.0 or axis.dot(offset.normalized())>=0.10)
		"grave_stomp": return not airborne and d<=218.0
		"grave_chop": return d<=350.0 and axis.dot(offset)>=0.0 and absf(offset.cross(axis))<=48.0
	return false

static func wave_crossed(before: float, after: float) -> bool:
	return minf(before,after)<=WAVE_HALF and maxf(before,after)>=-WAVE_HALF

static func charge_contact(start: Vector2, finish: Vector2, point: Vector2) -> bool:
	if start.is_equal_approx(finish):
		return start.distance_squared_to(point)<=55.0*55.0
	return Geometry2D.get_closest_point_to_segment(point,start,finish).distance_squared_to(point)<=55.0*55.0

static func pattern(id: String, stage: int, index: int, distance: float) -> Array[String]:
	var result: Array[String] = []
	match id:
		"iron":
			if distance>210.0:
				result.assign(["iron_charge","shield_lance"] if stage==2 else ["iron_charge"])
			elif stage==2:
				result.assign(["shield_sweep","shield_lance","iron_charge"] if index%2==0 else ["shield_lance","shield_sweep"])
			else:
				result.assign(["shield_sweep","shield_lance"] if index%2==0 else ["shield_sweep"])
		"bell":
			if stage==2:
				result.assign(["bell_wave","bell_wave","bell_sweep"] if distance<160.0 else ["bell_wave","bell_wave"])
			else:
				result.assign(["bell_sweep"] if distance<145.0 and index%2==0 else ["bell_wave"])
		"astral":
			if stage==2:
				result.assign(["astral_seal","astral_seal","astral_beam"])
			else:
				result.assign(["astral_beam"] if index%2==0 else ["astral_seal"])
		"gravebound":
			if distance>210.0:
				result.assign(["grave_chop","grave_cleave"] if stage==2 else ["grave_chop"])
			elif stage==2:
				result.assign(["grave_cleave","grave_stomp","grave_chop"] if index%2==0 else ["grave_stomp","grave_cleave"])
			else:
				result.assign(["grave_cleave"] if index%2==0 else ["grave_stomp"])
	return result

static func champion_pattern(id: String, stage: int, index: int, distance: float) -> Array[String]:
	var result: Array[String] = []
	match id:
		"iron":
			if distance>210.0:
				result.assign(["iron_charge","shield_lance","iron_charge"] if stage==2 else ["iron_charge","shield_lance"])
			else:
				result.assign(["shield_sweep","shield_lance","shield_sweep","iron_charge"] if stage==2 else ["shield_sweep","shield_lance","shield_sweep"])
		"bell":
			result.assign(["bell_wave","bell_wave","bell_wave"] if stage==2 else ["bell_wave","bell_wave"])
			if distance<160.0 and index%2==0:
				result.append("bell_sweep")
		"astral":
			result.assign(["astral_seal","astral_seal","astral_seal","astral_beam"] if stage==2 else ["astral_seal","astral_beam"])
		"gravebound":
			if distance>210.0:
				result.assign(["grave_chop","grave_chop","grave_stomp"] if stage==2 else ["grave_chop","grave_cleave"])
			else:
				result.assign(["grave_cleave","grave_stomp","grave_cleave","grave_chop"] if stage==2 else ["grave_cleave","grave_stomp"])
	return result

static func guard_factor(id: String, state: int, facing: Vector2, attacker_offset: Vector2) -> float:
	if id!="iron" or state==RECOVER or state==STAGGER or state==CHARGE or attacker_offset.is_zero_approx():
		return 1.0
	return 0.22 if facing.dot(attacker_offset.normalized())>0.42 else 1.0

func _physics_process(delta: float) -> void:
	if dead or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var world: Node = get_tree().current_scene
	if world!=null and world.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(world.get_node("HUD")):
		velocity=Vector2.ZERO
		return
	age+=delta
	if afflictions!=null:
		health=maxf(0.0,health-float(afflictions.call("advance",delta)))
		if health<=0.0:
			_defeat_from_damage()
			return
	preload("res://scripts/combat/status_veil.gd").sync(self,AFFLICTIONS.visual_flags(afflictions,not dead,{"staggered":mode==STAGGER and not dead,"frenzied":phase==2 and phase_announced and not dead}),155.0,44.0)
	flash=maxf(0.0,flash-delta)
	release_left=maxf(0.0,release_left-delta)
	hook_cooldown=maxf(0.0,hook_cooldown-delta)
	frost_left=maxf(0.0,frost_left-delta)
	poise=maxf(0.0,poise-delta*8.0)
	if health<=maximum_health*0.50 and mode==SEEK:
		phase=2
	timer=maxf(0.0,timer-delta)
	var offset: Vector2 = player.global_position-global_position
	var distance: float = offset.length()
	if phase==2 and not phase_announced and mode==SEEK:
		phase_announced=true
		followups.clear()
		opening="PHASE II · NEW PATTERN"
		mode=RECOVER
		timer=0.95
		FX.burst(get_parent(),global_position,"slam",1.3,Vector2.UP,280)
		AUDIO.play(get_parent(),global_position,"parry",-14.0)
		queue_redraw()
		return
	if mode==WAVE:
		_advance_wave(delta)
	elif mode==CHARGE:
		_advance_charge(delta)
	elif mode==INTERVAL:
		velocity=Vector2.ZERO
		if timer<=0.0:
			_next_followup()
	elif mode==TELL:
		velocity=Vector2.ZERO
		if timer<=0.0:
			if attack=="bell_wave":
				_begin_wave()
			elif attack=="iron_charge":
				_begin_charge()
			else:
				_resolve()
				if dead or not is_inside_tree():
					return
				_finish_step()
	elif mode==RECOVER or mode==STAGGER:
		velocity=Vector2.ZERO
		if timer<=0.0:
			mode=SEEK
			timer=0.20
			opening=""
	else:
		var aim: Vector2 = offset.normalized() if distance>1.0 else direction
		# A shield cannot instantly track a player circling its flank.
		direction=Vector2.from_angle(rotate_toward(direction.angle(),aim.angle(),delta*(2.1 if boss_id=="iron" else 5.0)))
		var distance_gate: float = 335.0 if boss_id=="gravebound" else (470.0 if boss_id=="iron" else (490.0 if boss_id=="bell" else 540.0))
		var walk: Vector2 = Vector2.ZERO
		if boss_id=="astral" and distance<215.0:
			walk=-aim
		elif distance>distance_gate or (boss_id=="iron" and distance>140.0 and distance<210.0):
			walk=aim
		if timer<=0.0 and distance<=distance_gate and not (boss_id=="iron" and distance>140.0 and distance<210.0) and (boss_id!="astral" or distance>=180.0):
			_start_attack()
		else:
			var speed: float = float(DATA[boss_id]["speed"])*(1.10 if phase==2 else 1.0)*(frost_factor if frost_left>0.0 else 1.0)
			velocity=walk*speed
			move_and_slide()
			global_position=global_position.clamp(FLOOR.position,FLOOR.end)
			# The caster cannot indefinitely evade in a corner.
			if boss_id=="astral" and timer<=0.0 and distance<180.0 and walk!=Vector2.ZERO:
				_start_attack()
	queue_redraw()

func _start_attack() -> void:
	var distance: float = global_position.distance_to(player.global_position)
	if champion:
		followups=champion_pattern(boss_id,phase,attack_index,distance)
	else:
		followups=pattern(boss_id,phase,attack_index,distance)
	attack_index+=1
	_next_followup()

func _next_followup() -> void:
	if followups.is_empty():
		_finish_step()
		return
	attack=followups.pop_front()
	mode=TELL
	opening=""
	velocity=Vector2.ZERO
	var aim: Vector2 = player.global_position-global_position
	if aim.length_squared()>1.0:
		direction=aim.normalized()
	target_point=player.global_position
	match attack:
		"iron_charge": total=0.95
		"bell_wave": total=0.88
		"astral_beam": total=1.65
		"astral_seal": total=0.85
		"grave_cleave": total=0.96
		"grave_stomp": total=1.12
		"grave_chop": total=1.30
		_: total=0.78
	if champion and attack!="astral_beam":
		total*=0.90
	timer=total
	AUDIO.play(get_parent(),global_position,"spell" if boss_id=="astral" else "heavy_swing",-18.0)

func _finish_step() -> void:
	velocity=Vector2.ZERO
	if not followups.is_empty():
		mode=INTERVAL
		timer=0.24 if boss_id=="iron" else 0.48
		if champion:
			timer*=0.85
		return
	mode=RECOVER
	timer=1.95 if boss_id=="gravebound" else (1.65 if boss_id=="bell" else (1.45 if boss_id=="iron" else 1.8))
	if champion:
		timer*=0.92
	opening="EXPOSED · PUNISH"

func _begin_wave() -> void:
	mode=WAVE
	wave_radius=0.0
	wave_contact_done=false
	previous_gap=player.global_position.distance_to(global_position)
	AUDIO.play(get_parent(),global_position,"ground_slam",-14.0)
	FX.rumble(global_position,6.0)

func _advance_wave(delta: float) -> void:
	var speed: float = WAVE_SPEED*(1.12 if champion else 1.0)
	wave_radius=minf(WAVE_MAX,wave_radius+speed*delta)
	var gap: float = player.global_position.distance_to(global_position)-wave_radius
	if not wave_contact_done and wave_crossed(previous_gap,gap):
		wave_contact_done=true
		if float(player.get("jump_time_left"))>0.0:
			AUDIO.play(get_parent(),player.global_position,"evade",-17.0)
		else:
			_damage_player(17.0 if phase==1 else 20.0)
		if not is_inside_tree():
			return
	previous_gap=gap
	if wave_radius>=WAVE_MAX:
		_finish_step()

func _begin_charge() -> void:
	mode=CHARGE
	charge_left=CHARGE_LENGTH
	charge_contact_done=false
	AUDIO.play(get_parent(),global_position,"ground_slam",-14.0)

func _advance_charge(delta: float) -> void:
	var start: Vector2 = global_position
	var travel: float = minf(charge_left,CHARGE_SPEED*delta)
	var target: Vector2 = (start+direction*travel).clamp(FLOOR.position,FLOOR.end)
	var collision: KinematicCollision2D = move_and_collide(target-start)
	charge_left=maxf(0.0,charge_left-travel)
	if not charge_contact_done and charge_contact(start,global_position,player.global_position):
		charge_contact_done=true
		_damage_player(19.0 if phase==1 else 22.0)
		if not is_inside_tree():
			return
	if collision!=null or start.distance_squared_to(global_position)<0.01 or charge_left<=0.0:
		FX.burst(get_parent(),global_position,"slam",1.1,direction,280+attack_index)
		FX.rumble(global_position,6.0)
		_finish_step()

func _damage_player(amount: float) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position,player.global_position,2,[get_rid()])
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return
	if player.has_method("register_confirmed_evade"):
		player.call("register_confirmed_evade",self,player.global_position)
	var before: float = float(player.get("health"))
	player.call("receive_damage",amount*(1.15 if champion else 1.0),global_position)
	if is_instance_valid(player) and is_inside_tree() and float(player.get("health"))<before:
		damage_taken_contacts+=1

func _resolve() -> void:
	release_left=0.24
	FX.burst(get_parent(),global_position+Vector2(0,-12),"slam" if boss_id!="astral" else "stone",0.9,direction,attack_index+279)
	var cue: String = "spell_release_heavy" if boss_id=="astral" else ("axe_impact" if boss_id=="gravebound" and attack!="grave_stomp" else "ground_slam")
	AUDIO.play(get_parent(),global_position,cue,-14.0)
	FX.rumble(global_position,5.5)
	var airborne: bool = float(player.get("jump_time_left"))>0.0
	if not hit_region(attack,global_position,direction,target_point,player.global_position,airborne):
		return
	var damage: float = (22.0 if attack=="grave_chop" else (18.0 if attack=="grave_stomp" else 19.0)) if boss_id=="gravebound" else (15.0 if boss_id=="iron" else (18.0 if boss_id=="bell" else 16.0))
	if phase==2:
		damage*=1.14
	_damage_player(damage)

func hit(amount: float, poise_multiplier: float = 1.0) -> void:
	if dead or not is_instance_valid(player):
		return
	var factor: float = guard_factor(boss_id,mode,direction,player.global_position-global_position)
	if boss_id=="astral" and mode not in [RECOVER,STAGGER]:
		factor=0.55
	if mode==STAGGER:
		factor*=1.20
	health=maxf(0.0,health-maxf(0.0,amount)*factor)
	flash=0.13
	# Only deliberate high-poise attacks efficiently break the guard.
	var pressure: float = 0.56 if poise_multiplier>=1.15 else 0.20
	if mode!=STAGGER:
		poise+=maxf(0.0,amount)*maxf(0.5,poise_multiplier)*pressure
	if factor<1.0:
		AUDIO.play(get_parent(),global_position,"arrow_metal",-20.0)
	if health<=0.0:
		_defeat_from_damage()
		return
	if poise>=(65.0 if boss_id=="iron" else 90.0) and mode!=STAGGER:
		_stagger(1.65 if boss_id=="iron" else 0.85)
	queue_redraw()

func affliction_health() -> float:
	return health if not dead and is_instance_valid(player) and not is_queued_for_deletion() else 0.0

func apply_affliction(kind: String,total: float) -> bool:
	if affliction_health()<=0.0:
		return false
	if afflictions==null:
		afflictions=AFFLICTIONS.new()
	return bool(afflictions.call("apply",kind,total,0.5))

func _defeat_from_damage() -> void:
	if dead:
		return
	dead=true
	remove_from_group("enemies")
	collision_layer=0
	velocity=Vector2.ZERO
	FX.burst(get_parent(),global_position+Vector2(0,-30),"slam",1.3,direction,27999)
	defeated.emit(boss_id)
	queue_free()

func _stagger(duration: float) -> void:
	poise=0.0
	followups.clear()
	release_left=0.0
	opening="GUARD BROKEN" if boss_id=="iron" else "STAGGERED"
	mode=STAGGER
	timer=duration
	attack=""
	velocity=Vector2.ZERO
	flash=0.28
	AUDIO.play(get_parent(),global_position,"parry",-14.0)

func on_hook_yank(_destination: Vector2,_strength: float) -> void:
	if not dead and boss_id=="astral" and mode==TELL and attack=="astral_beam" and hook_cooldown<=0.0:
		hook_cooldown=3.0
		_stagger(2.15)
		opening="CHANNEL INTERRUPTED"

func apply_frost_slow(seconds: float,factor: float) -> void:
	frost_left=maxf(frost_left,seconds*0.65)
	frost_factor=clampf(factor,0.70,1.0)

func offers_backstep_counter(point: Vector2) -> bool:
	return not dead and mode==TELL and timer<0.30 and point.distance_to(global_position)<195.0

func spell_aim_point() -> Vector2:
	return global_position+Vector2(0,-65)

func _draw() -> void:
	if dead:
		return
	var ink: Color = DATA[boss_id]["color"]
	if champion:
		draw_arc(Vector2(0,-153),29.0,PI,TAU,32,Color("f1ce96"),2.0,true)
		for i in range(3):
			var p: Vector2 = Vector2(float(i-1)*15.0,-183.0+absf(float(i-1))*6.0)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(4,0),p+Vector2(0,5),p+Vector2(-4,0)]),Color("eac58c"))
	if mode == WAVE:
		ATTACK_RIBBON.wave(self, Vector2.ZERO, wave_radius, WAVE_HALF, Color(ink, 0.80))
	if mode == TELL:
		_draw_tell(ink, 1.0 - timer / maxf(total, 0.01))
	elif release_left > 0.0 and mode in [RECOVER, INTERVAL]:
		_draw_release_ribbon(ink, 1.0 - release_left / 0.24)

	draw_texture_rect(SHADOW.shadow(),Rect2(-68,-19,136,38),false,Color(0.03,0.02,0.05,0.68))
	var tex: Texture2D = ART.get(boss_id) as Texture2D
	var gait := clampf(velocity.length() / 120.0, 0.0, 1.0)
	var stride := sin(age * (18.0 if mode == CHARGE else 11.0)) * gait
	var load_up := smoothstep(0.0, 0.85, 1.0 - timer / maxf(total, 0.01)) if mode == TELL else 0.0
	var recoil := clampf(release_left / 0.24, 0.0, 1.0)
	var lean := direction.x * (gait * 0.045 - load_up * 0.09 + recoil * 0.075)
	var hover := sin(age * 3.0) * 3.0 if boss_id == "astral" else 0.0
	var compression := 1.0 - absf(stride) * 0.035 - load_up * 0.055 - recoil * 0.035
	var tint: Color = Color.WHITE.lerp(ink,0.55) if flash>0.0 else (Color(0.63,0.83,1.0) if frost_left>0.0 else Color.WHITE)
	var bounds := Rect2(-92, -188, 184, 188) if boss_id == "gravebound" else Rect2(-78, -160, 156, 160)
	var body_transform := Transform2D(lean, Vector2(1.0, compression), 0.0, Vector2(stride * 3.0, hover))
	draw_set_transform_matrix(body_transform)
	if usable_art(tex):
		draw_texture_rect(tex, bounds, false, tint)
	else:
		# Emergency silhouette leaves the locked ground-space tell visible.
		draw_colored_polygon(PackedVector2Array([Vector2(-45,-20),Vector2(-35,-105),Vector2(35,-105),Vector2(45,-20)]),Color(ink.darkened(0.5),0.95))
		draw_circle(Vector2(0,-120),24.0,ink)
	if boss_id == "gravebound":
		var pose := executioner_angle(attack, mode, timer, total, release_left, direction)
		draw_set_transform_matrix(body_transform * Transform2D(pose, Vector2(43.0, -76.0)))
		if usable_art(EXECUTIONER_CLEAVER):
			draw_texture_rect(EXECUTIONER_CLEAVER, Rect2(-16, -86, 43, 99), false, tint)
		else:
			draw_line(Vector2.ZERO,Vector2(0,-74),ink,8.0,true)
	draw_set_transform(Vector2.ZERO)
	if boss_id=="iron" and mode in [SEEK,TELL,INTERVAL] and poise>0.0:
		draw_arc(Vector2(0,-95),39.0,-PI*0.5,-PI*0.5+TAU*clampf(poise/65.0,0.0,1.0),32,Color("f2c695"),2.6,true)
	if boss_id=="iron" and mode in [SEEK,TELL,INTERVAL]:
		draw_arc(Vector2.ZERO,57.0,direction.angle()-1.14,direction.angle()+1.14,24,Color(ink.r,ink.g,ink.b,0.75),3.0,true)
	if boss_id=="astral" and mode not in [RECOVER,STAGGER]:
		draw_arc(Vector2(0,-65),56.0,0,TAU,48,Color(ink.r,ink.g,ink.b,0.42),2.0,true)
	if mode==STAGGER:
		draw_arc(Vector2(0,-115),35.0,age*2.0,age*2.0+PI,20,Color("f7dfb4"),2.0,true)
	if boss_id=="astral" and mode==TELL and attack=="astral_beam":
		draw_arc(Vector2(0,-88),48.0,0.0,TAU,32,Color("d8c6ff"),2.0,true)
		draw_circle(Vector2(0,-88),6.0,Color("f4e3ff"))

static func usable_art(texture: Texture2D) -> bool:
	return texture!=null and texture.get_width()>0 and texture.get_height()>0

# Render-only cleaver rotation about the painted gauntlet. Damage regions
# remain the same locked ground-space tells and resolve once.
static func executioner_angle(kind: String,state: int,left: float,duration: float,release: float,axis: Vector2) -> float:
	var side: float = -1.0 if axis.x<0.0 else 1.0
	var rest: float = 0.32*side
	var wind: float = -1.10*side if kind=="grave_cleave" else -0.55*side
	var strike: float = 1.78*side if kind=="grave_cleave" else 1.30*side
	if kind=="grave_stomp":
		wind=-0.28*side
		strike=0.56*side
	if state==TELL:
		var t: float=clampf(1.0-left/maxf(0.01,duration),0.0,1.0)
		return lerpf(rest,wind,smoothstep(0.0,0.82,t))
	if release>0.0 and state in [RECOVER,INTERVAL]:
		var t: float=clampf(1.0-release/0.24,0.0,1.0)
		return lerpf(wind,strike,smoothstep(0.0,0.45,t)) if t<=0.45 else lerpf(strike,rest,smoothstep(0.45,1.0,t))
	return rest

func _draw_tell(ink: Color, progress: float) -> void:
	var color := Color(ink, 0.69)
	match attack:
		"bell_wave":
			ATTACK_RIBBON.wave(self, Vector2.ZERO, WAVE_MAX, 12.0, Color(ink, 0.28))
			ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, 0.0, 62.0, PI, progress, color)
		"iron_charge":
			var finish: Vector2 = to_local((global_position + direction * CHARGE_LENGTH).clamp(FLOOR.position, FLOOR.end))
			ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, finish.normalized(), finish.length(), 55.0, progress, color)
		"bell_pulse", "grave_stomp":
			ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, 0.0, 218.0 if attack == "grave_stomp" else 245.0, PI, progress, color)
		"shield_sweep", "bell_sweep", "grave_cleave":
			var reach := 195.0 if attack == "grave_cleave" else 160.0 if attack == "shield_sweep" else 170.0
			var half := acos(0.10) if attack == "grave_cleave" else acos(0.25) if attack == "shield_sweep" else acos(-0.18)
			ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, direction.angle(), reach, half, progress, color)
		"shield_lance", "astral_beam", "grave_chop":
			var reach := 350.0 if attack == "grave_chop" else 285.0 if attack == "shield_lance" else 1050.0
			var width := 48.0 if attack == "grave_chop" else 39.0 if attack == "shield_lance" else 43.0
			ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, direction, reach, width, progress, color)
		"astral_seal":
			ATTACK_RIBBON.warning_sweep(self, to_local(target_point), 0.0, 118.0, PI, progress, color)

func _draw_release_ribbon(ink: Color, progress: float) -> void:
	match attack:
		"shield_sweep", "bell_sweep", "grave_cleave":
			var reach := 155.0 if attack == "grave_cleave" else 120.0
			ATTACK_RIBBON.strike(self, Vector2(0, -42), direction.angle(), reach, 1.13, progress, ink.lightened(0.32))
		"shield_lance", "grave_chop":
			ATTACK_RIBBON.strike(self, Vector2(0, -42), direction.angle(), 145.0, 0.27, progress, ink.lightened(0.28))
		"bell_pulse", "grave_stomp":
			var reach := 218.0 if attack == "grave_stomp" else 245.0
			ATTACK_RIBBON.wave(self, Vector2.ZERO, lerpf(28.0, reach, progress), 22.0, Color(ink, (1.0 - progress) * 0.65))
