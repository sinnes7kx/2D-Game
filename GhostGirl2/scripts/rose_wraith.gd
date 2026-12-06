@tool
extends CharacterBody2D
const PRESSURE = preload("res://scripts/combat/enemy_pressure.gd")
const ATTACK_TELL: float = 0.38
const ATTACK_RECOVERY: float = 0.48
const ATTACK_RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
const AWARENESS = preload("res://scripts/combat/human_awareness_v351.gd")
const DARKNESS = preload("res://scripts/world/catacomb_darkness_v365.gd")
## Light introductory enemy: chasing rose-wraith, clickable target for wand spells.
## Temporary visual draft, not an aggressive survival mechanic.
@export var max_health: float = 35.0
@export var move_speed: float = 90.0
@export var aggro_radius: float = 380.0
@export var damage_to_player: float = 8.0
@export var drop_data: GhostItemData
@export var drop_seed: int = 410
@export_enum("random", "magic", "rare", "set", "unique") var drop_quality: String = "random"
const HIT_EFFECT_SCRIPT: Script = preload("res://scripts/combat_impact.gd")
const DEATH_FX: Script = preload("res://scripts/enemy_death_burst_v131.gd")
const FIRE_STEERING: Script = preload("res://scripts/environment_navigation_v146.gd")
var health: float = 35.0
var time_counter: float = 0.0
var contact_cooldown: float = 0.0
var hook_yank_left: float = 0.0
var hook_yank_velocity: Vector2 = Vector2.ZERO
var windup_left: float = 0.0
var recovery_left: float = 0.0
var stagger_left: float = 0.0
var attack_heading: Vector2 = Vector2.DOWN
var sight_heading: Vector2 = Vector2.DOWN
var awareness_v351: float = 0.0
var last_seen_v351: Vector2 = Vector2.ZERO
var search_left_v351: float = 0.0
var impact_flash: float = 0.0
var frost_slow_left: float = 0.0
var frost_speed_factor: float = 1.0
var disturbance_left: float = 0.0
var disturbance_point: Vector2 = Vector2.ZERO
var fire_alert_left: float = 0.0
var fire_alert_point: Vector2 = Vector2.ZERO

func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	health = max_health
	if not Engine.is_editor_hint():
		add_to_group("enemies")

const ELEMENTAL_BURN=preload("res://scripts/combat/elemental_burn.gd")
var elemental_burn: RefCounted
const AFFLICTIONS=preload("res://scripts/combat/afflictions_v331.gd")
var afflictions: RefCounted
const LIGHT_BLIND=preload("res://scripts/combat/light_blindness.gd")
var light_blind_clock: float=0.0

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var root: Node = get_tree().current_scene
	if root != null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD")):
		velocity = Vector2.ZERO
		return
	if elemental_burn!=null and _advance_elemental_burn(delta):
		return
	if afflictions!=null and _apply_periodic_damage(float(afflictions.call("advance",delta))):
		return
	light_blind_clock=LIGHT_BLIND.advance(light_blind_clock,delta)
	frost_slow_left = maxf(0.0, frost_slow_left - delta)
	if frost_slow_left <= 0.0:
		frost_speed_factor = 1.0
	contact_cooldown = maxf(0.0, contact_cooldown - delta)
	disturbance_left = maxf(0.0, disturbance_left - delta)
	fire_alert_left = maxf(0.0, fire_alert_left - delta)
	impact_flash = maxf(0.0, impact_flash - delta)
	var girl: CharacterBody2D = get_tree().get_first_node_in_group("ghost_girl_player") as CharacterBody2D
	if girl == null:
		return
	if hook_yank_left > 0.0:
		hook_yank_left = maxf(0.0, hook_yank_left - delta)
		velocity = hook_yank_velocity if global_position.distance_to(girl.global_position) > 75.0 else Vector2.ZERO
		move_and_slide()
		return
	if stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if LIGHT_BLIND.active(light_blind_clock):
		search_left_v351 = PRESSURE.memory_left(search_left_v351, false, delta)
		if search_left_v351 <= 0.0:
			awareness_v351 = minf(awareness_v351, 0.55)
		velocity=LIGHT_BLIND.wander(attack_heading,light_blind_clock)*(move_speed * frost_speed_factor)*0.22
		move_and_slide()
		return
	var towards: Vector2 = girl.global_position - global_position
	var distance: float = towards.length()
	var sees_alerted_player: bool = _advance_sight(girl, delta)
	if windup_left > 0.0:
		windup_left = maxf(0.0, windup_left - delta)
		velocity = Vector2.ZERO
		if windup_left <= 0.0:
			# The strike only lands when the ghost remains in reach and within
			# the clearly telegraphed attack direction.
			if distance < 66.0 and (distance <= 1.0 or attack_heading.dot(towards.normalized()) > 0.20) and _clear_sight(girl.global_position):
				if girl.has_method("try_parry_contact") and bool(girl.call("try_parry_contact",self)):
					return
				if girl.has_method("register_confirmed_evade"):
					girl.call("register_confirmed_evade",self,global_position)
				girl.call("receive_damage", PRESSURE.damage(damage_to_player), global_position)
			recovery_left = ATTACK_RECOVERY
			contact_cooldown = ATTACK_RECOVERY + 0.05
		move_and_slide()
		return
	if recovery_left > 0.0:
		recovery_left = maxf(0.0, recovery_left - delta)
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if sees_alerted_player and distance < 67.0 and contact_cooldown <= 0.0:
		attack_heading = towards.normalized() if distance > 1.0 else sight_heading
		sight_heading = attack_heading
		windup_left = ATTACK_TELL
		velocity = Vector2.ZERO
	elif sees_alerted_player:
		# Do not run through the player while waiting for the next tell.
		velocity = towards.normalized() * PRESSURE.pursuit(move_speed, "rose_wraith", PRESSURE.player_sprint(girl)) * frost_speed_factor if distance >= 67.0 else Vector2.ZERO
	elif search_left_v351 > 0.0 and awareness_v351 > 0.08:
		var step: Vector2 = last_seen_v351 - global_position
		if step.length() > 25.0 and _clear_sight(last_seen_v351):
			velocity = step.normalized() * (PRESSURE.pursuit(move_speed, "rose_wraith", PRESSURE.player_sprint(girl)) if awareness_v351 >= 1.0 else move_speed * 0.48) * frost_speed_factor
		else:
			velocity = Vector2.ZERO
			sight_heading = sight_heading.rotated(delta * 1.35)
	elif fire_alert_left > 0.0 and global_position.distance_to(fire_alert_point) < 210.0:
		velocity = (global_position - fire_alert_point).normalized() * move_speed * 0.65 * frost_speed_factor
	elif disturbance_left > 0.0 and global_position.distance_to(disturbance_point) > 42.0:
		velocity = (disturbance_point - global_position).normalized() * move_speed * 0.55 * frost_speed_factor
	else:
		velocity = Vector2(sin(time_counter * 0.4), cos(time_counter * 0.6)) * (move_speed * 0.15 * frost_speed_factor)
	velocity = FIRE_STEERING.avoid_fire(self, velocity)
	if velocity.length_squared() > 1.0:
		sight_heading = velocity.normalized()
	move_and_slide()

func _clear_sight(point: Vector2) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, point, 2, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _advance_sight(girl: CharacterBody2D, delta: float) -> bool:
	var offset: Vector2 = girl.global_position - global_position
	var distance: float = offset.length()
	var exposure: float = DARKNESS.player_exposure(self, girl)
	var reach: float = DARKNESS.detection_reach(aggro_radius, exposure)
	var axis: Vector2 = attack_heading if windup_left > 0.0 else sight_heading
	var dot: float = axis.dot(offset.normalized()) if distance > 0.1 else 1.0
	var visible_player: bool = AWARENESS.sight_sector(distance, reach, dot) > 0 and _clear_sight(girl.global_position)
	var gain: float = AWARENESS.sight_gain(distance, reach, dot, bool(girl.get("sneaking_v351"))) * DARKNESS.sight_strength(exposure, distance) if visible_player else 0.0
	if visible_player:
		awareness_v351 = minf(AWARENESS.THRESHOLD, awareness_v351 + gain * delta)
		last_seen_v351 = girl.global_position
		search_left_v351 = PRESSURE.PURSUIT_MEMORY if awareness_v351 >= AWARENESS.THRESHOLD else 5.0
	else:
		search_left_v351 = PRESSURE.memory_left(search_left_v351, false, delta)
		if search_left_v351 <= 0.0:
			awareness_v351 = minf(0.55, maxf(0.0, awareness_v351 - delta * 0.22))
	return visible_player and awareness_v351 >= AWARENESS.THRESHOLD

func hear_noise_v354(point: Vector2, _strength: float) -> void:
	if health <= 0.0 or awareness_v351 >= AWARENESS.THRESHOLD:
		return
	awareness_v351 = maxf(awareness_v351, 0.38)
	last_seen_v351 = point
	search_left_v351 = 5.0

func sneak_attack_eligible() -> bool:
	return affliction_health() > 0.0 and AWARENESS.can_execute(awareness_v351, max_health, false, windup_left <= 0.0 and recovery_left <= 0.0 and stagger_left <= 0.0 and hook_yank_left <= 0.0)

func on_environment_threat(world_point: Vector2, seconds: float) -> void:
	if health <= 0.0 or windup_left > 0.0 or stagger_left > 0.0:
		return
	fire_alert_point = world_point
	fire_alert_left = maxf(fire_alert_left, clampf(seconds, 0.3, 3.0))

func on_world_disturbance(world_point: Vector2, seconds: float) -> void:
	if health <= 0.0 or windup_left > 0.0 or stagger_left > 0.0:
		return
	disturbance_point = world_point
	disturbance_left = maxf(disturbance_left, clampf(seconds, 0.4, 4.0))

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		var room: Node = get_tree().current_scene
		var hud: Node = room.get_node_or_null("HUD") if room != null else null
		if hud != null and preload("res://scripts/ui/input_policy.gd").world_paused(hud):
			return
	time_counter += delta
	preload("res://scripts/combat/status_veil.gd").sync(self,AFFLICTIONS.visual_flags(afflictions,affliction_health()>0.0,{"burning":elemental_burn!=null and health>0.0,"staggered":stagger_left>0.0 and health>0.0}),54.0,24.0)
	queue_redraw()

func offers_backstep_counter(player_position: Vector2) -> bool:
	return health > 0.0 and windup_left > 0.0 and windup_left <= 0.36 and global_position.distance_to(player_position) < 160.0

func on_parried(perfect: bool) -> void:
	if health <= 0.0:
		return
	windup_left = 0.0
	recovery_left = 0.0
	stagger_left = 1.15 if perfect else 0.42
	contact_cooldown = maxf(contact_cooldown,stagger_left)
	impact_flash = 0.30
	velocity = Vector2.ZERO

func on_hook_yank(destination: Vector2, strength: float) -> void:
	if health <= 0.0:
		return
	contact_cooldown = maxf(contact_cooldown, 0.50)
	windup_left = 0.0
	recovery_left = 0.0
	hook_yank_left = 0.25
	hook_yank_velocity = (destination - global_position).normalized() * strength
	stagger_left = 0.23
	impact_flash = 0.30

func apply_frost_slow(seconds: float, speed_factor: float) -> void:
	frost_slow_left = maxf(frost_slow_left, seconds)
	frost_speed_factor = minf(frost_speed_factor, clampf(speed_factor, 0.35, 1.0))

func apply_light_blindness() -> bool:
	if health<=0.0 or is_queued_for_deletion() or light_blind_clock>0.0:
		return false
	light_blind_clock=LIGHT_BLIND.TOTAL
	windup_left = 0.0
	recovery_left = 0.0
	disturbance_left = 0.0
	return true

func apply_elemental_burn(total_damage: float) -> void:
	if health<=0.0 or is_queued_for_deletion():
		return
	if elemental_burn==null:
		elemental_burn=ELEMENTAL_BURN.new()
	elemental_burn.call("apply",total_damage)

func _advance_elemental_burn(delta: float) -> bool:
	if health<=0.0 or is_queued_for_deletion():
		elemental_burn=null
		return true
	var damage: float=elemental_burn.call("advance",delta)
	if int(elemental_burn.get("ticks_left"))<=0:
		elemental_burn=null
	return _apply_periodic_damage(damage)

func affliction_health() -> float:
	return health if health>0.0 and not is_queued_for_deletion() else 0.0

func apply_affliction(kind: String,total: float) -> bool:
	if Engine.is_editor_hint() or affliction_health()<=0.0:
		return false
	if afflictions==null:
		afflictions=AFFLICTIONS.new()
	return bool(afflictions.call("apply",kind,total,1.0))

func _apply_periodic_damage(damage: float) -> bool:
	if damage<=0.0 or affliction_health()<=0.0:
		return false
	health=maxf(0.0,health-damage)
	if health<=0.0:
		var game: Node=get_tree().current_scene
		if game!=null and game.has_method("record_character_defeat"):
			game.call("record_character_defeat",self,false)
		if game!=null and game.has_method("grant_enemy_loot"):
			game.grant_enemy_loot(drop_data,randi(),drop_quality,global_position)
		_spawn_death_burst()
		queue_free()
		return true
	return false

func hit(damage: float, _poise_multiplier: float = 1.0) -> void:
	if Engine.is_editor_hint() or health <= 0.0:
		return
	var applied_damage: float = damage * (1.12 if recovery_left > 0.0 else 1.0)
	# Surviving a blow is an alert, but does not reveal the attacker through walls.
	if awareness_v351 < AWARENESS.THRESHOLD:
		last_seen_v351 = global_position
	awareness_v351 = AWARENESS.THRESHOLD
	search_left_v351 = PRESSURE.PURSUIT_MEMORY
	health -= applied_damage
	contact_cooldown = maxf(contact_cooldown, 0.34)
	windup_left = 0.0
	stagger_left = 0.22 if _poise_multiplier < 1.25 else 0.36
	impact_flash = 0.24
	HIT_EFFECT_SCRIPT.spawn(self, Vector2(0, -30), Vector2.ZERO, 0.75 + applied_damage / 70.0, Color("dac5ff"))
	if health <= 0.0:
		var game: Node = get_tree().current_scene
		if game!=null and game.has_method("record_character_defeat"):
			game.call("record_character_defeat",self,false)
		if game != null and game.has_method("grant_enemy_loot"):
			game.grant_enemy_loot(drop_data, randi(), drop_quality, global_position)
		_spawn_death_burst()
		queue_free()

func _draw() -> void:
	LIGHT_BLIND.draw_marker(self,Vector2(0,-57),light_blind_clock)
	if health > 0.0 and awareness_v351 > 0.08:
		var alert_ink: Color = Color("df6359") if awareness_v351 >= AWARENESS.THRESHOLD else Color("e2be59")
		draw_line(Vector2(0,-76),Vector2(0,-67),alert_ink,2.0,true)
		draw_circle(Vector2(0,-63),1.6,alert_ink)
	var beat: float = sin(time_counter * 2.7)
	var body: Color = Color(0.92, 0.51, 0.59, 0.78) if impact_flash > 0.0 else Color(0.61, 0.50, 0.76, 0.66)
	if frost_slow_left>0.0 and impact_flash<=0.0:
		body=Color(0.58,0.82,1.0,0.72)
	if windup_left > 0.0:
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, attack_heading.angle(), 66.0, acos(0.20), 1.0 - windup_left / ATTACK_TELL, Color("f287a7", 0.64))
	elif recovery_left > ATTACK_RECOVERY - 0.17 and stagger_left <= 0.0:
		ATTACK_RIBBON.strike(self, Vector2(0, -21), attack_heading.angle(), 61.0, 0.82, (ATTACK_RECOVERY - recovery_left) / 0.17, Color("ef9bb4"))
	var load_up := 1.0 - smoothstep(0.0, ATTACK_TELL, windup_left) if windup_left > 0.0 else 0.0
	var snap := smoothstep(ATTACK_RECOVERY - 0.23, ATTACK_RECOVERY, recovery_left) if stagger_left <= 0.0 else 0.0
	var lean := velocity.x * 0.001 + attack_heading.x * (snap * 0.15 - load_up * 0.10)
	var recoil := clampf(impact_flash / 0.20, 0.0, 1.0)
	var hover := attack_heading * (snap * 8.0 - load_up * 4.0 - recoil * 5.0)
	hover.y += beat * 4.0
	draw_set_transform(hover, lean, Vector2(1.0 + recoil * 0.07, 1.0 - recoil * 0.09))
	draw_circle(Vector2(0, -19), 24.0 + beat * 2.0, Color(0.76, 0.47, 0.83, 0.07))
	draw_colored_polygon(PackedVector2Array([Vector2(-20,-17), Vector2(-24,16), Vector2(-12,8), Vector2(-2,18), Vector2(12,7), Vector2(23,16), Vector2(18,-17)]), body)
	draw_circle(Vector2(0,-25),22.0,Color(0.66,0.87,1.0,0.85) if frost_slow_left>0.0 else Color(0.64,0.59,0.75,0.85))
	var gaze: Vector2 = (attack_heading if windup_left > 0.0 else sight_heading) * 3.0
	draw_circle(Vector2(-8,-27)+gaze,4.8, Color("181022"))
	draw_circle(Vector2(8,-27)+gaze,4.8, Color("181022"))
	draw_circle(Vector2(0,-4),5.0,Color(0.75,0.35,0.57,0.6))
	draw_set_transform(Vector2.ZERO)
	for i in range(5):
		var a: float = time_counter * 0.7 + float(i) * TAU / 5
		draw_circle(Vector2.from_angle(a) * (32.0 + beat*3) + Vector2(0,-18), 2.5,Color(0.94,0.71,0.88,0.6))

# Aim at the illustrated body, not the much lower movement/feet collider.
func spell_aim_point() -> Vector2:
	return $SpellHurtbox/Body.global_position if has_node("SpellHurtbox/Body") else global_position + Vector2(0, -27)

func _spawn_death_burst() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var flash: Node2D = Node2D.new()
	flash.set_script(DEATH_FX)
	flash.set("kind", "wraith")
	flash.set("seed_value", drop_seed)
	flash.set("ink", Color("c3a3de"))
	flash.set("accent", Color("efc7e9"))
	root.add_child(flash)
	flash.global_position = global_position
