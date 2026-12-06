@tool
extends CharacterBody2D
const PRESSURE = preload("res://scripts/combat/enemy_pressure.gd")
const AWARENESS = preload("res://scripts/combat/human_awareness_v351.gd")
const DARKNESS = preload("res://scripts/world/catacomb_darkness_v365.gd")
const ATTACK_RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
## Two original, lightweight Hollow Veil Moor creatures.
## Editor-visible silhouettes, generous windup warnings and very little health.
## No new damage effects are attached to the visual particles.
@export_enum("hush_moth", "gloom_lantern") var creature_kind: String = "hush_moth"
@export var max_health: float = 13.0
@export var chase_speed: float = 92.0
@export var attack_damage: float = 3.0
@export var alert_distance: float = 300.0
@export var loot_template: GhostItemData
@export var loot_seed: int = 129000
const IMPACT: Script = preload("res://scripts/combat_impact.gd")
const DEATH_FX: Script = preload("res://scripts/enemy_death_burst_v131.gd")
const FIRE_STEERING: Script = preload("res://scripts/environment_navigation_v146.gd")
const MOTH_PATH: String = "res://assets/enemies/hush_moth_v130_8frames.png"
const LANTERN_PATH: String = "res://assets/enemies/gloom_lantern_v130_8frames.png"
static var MOTH_ATLAS: Texture2D = load(MOTH_PATH) as Texture2D if ResourceLoader.exists(MOTH_PATH,"Texture2D") else null
static var LANTERN_ATLAS: Texture2D = load(LANTERN_PATH) as Texture2D if ResourceLoader.exists(LANTERN_PATH,"Texture2D") else null
var health: float = 13.0
var clock: float = 0.0
var windup: float = 0.0
var recovery: float = 0.0
var stagger: float = 0.0
var slow_left: float = 0.0
var slow_factor: float = 1.0
var hit_flash: float = 0.0
var heading: Vector2 = Vector2.DOWN
var awareness_v351: float = 0.0
var last_seen_v351: Vector2 = Vector2.ZERO
var search_left_v351: float = 0.0
var roost: Vector2 = Vector2.ZERO
var attack_cooldown: float = 0.35
var hurt_once: bool = false
var disturbance_left: float = 0.0
var disturbance_point: Vector2 = Vector2.ZERO
var fire_alert_left: float = 0.0
var fire_alert_point: Vector2 = Vector2.ZERO

func _ready() -> void:
	roost = global_position
	health = max_health
	collision_layer = 16
	collision_mask = 2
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
	var game: Node = get_tree().current_scene
	if game != null and game.has_node("HUD") and game.get_node("HUD").call("is_menu_open"):
		velocity = Vector2.ZERO
		return
	var girl: CharacterBody2D = get_tree().get_first_node_in_group("ghost_girl_player") as CharacterBody2D
	if girl == null:
		return
	if elemental_burn!=null and _advance_elemental_burn(delta):
		return
	if afflictions!=null and _apply_periodic_damage(float(afflictions.call("advance",delta))):
		return
	slow_left = maxf(0.0, slow_left - delta)
	if slow_left <= 0.0:
		slow_factor = 1.0
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	disturbance_left = maxf(0.0, disturbance_left - delta)
	fire_alert_left = maxf(0.0, fire_alert_left - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	light_blind_clock=LIGHT_BLIND.advance(light_blind_clock,delta)
	if LIGHT_BLIND.active(light_blind_clock):
		search_left_v351 = PRESSURE.memory_left(search_left_v351, false, delta)
		if search_left_v351 <= 0.0:
			awareness_v351 = minf(awareness_v351, 0.55)
		velocity=LIGHT_BLIND.wander(heading,light_blind_clock)*(chase_speed * slow_factor)*0.22
		move_and_slide()
		return
	var to_girl: Vector2 = girl.global_position - global_position
	var distance: float = to_girl.length()
	var visible_alert: bool = _advance_sight(girl, delta)
	if stagger > 0.0:
		stagger = maxf(0.0, stagger - delta)
		velocity *= 0.52
		move_and_slide()
		return
	if windup > 0.0:
		windup = maxf(0.0, windup - delta)
		velocity = Vector2.ZERO
		if windup <= 0.0:
			var reach: float = 63.0 if creature_kind == "hush_moth" else 94.0
			var aligned: bool = creature_kind == "gloom_lantern" or (distance > 0.01 and heading.dot(to_girl.normalized()) > 0.22)
			if not hurt_once and distance < reach and aligned and _can_see(girl):
				girl.call("receive_damage", PRESSURE.damage(attack_damage), global_position)
			hurt_once = true
			recovery = _recovery_total()
			attack_cooldown = recovery + 0.15
		move_and_slide()
		return
	if recovery > 0.0:
		recovery = maxf(0.0, recovery - delta)
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if visible_alert and distance < (57.0 if creature_kind == "hush_moth" else 88.0) and attack_cooldown <= 0.0:
		windup = _windup_total()
		heading = to_girl.normalized() if distance > 0.01 else Vector2.DOWN
		hurt_once = false
		velocity = Vector2.ZERO
	elif visible_alert and distance > 0.01:
		var direction: Vector2 = to_girl.normalized()
		if creature_kind == "hush_moth" and distance < 115.0:
			direction = direction.rotated(0.44 * sin(clock * 1.3 + float(posmod(loot_seed, 7))))
		velocity = direction * PRESSURE.pursuit(chase_speed, creature_kind, PRESSURE.player_sprint(girl)) * slow_factor
	elif search_left_v351 > 0.0 and awareness_v351 > 0.08:
		var step: Vector2 = last_seen_v351 - global_position
		velocity = step.normalized() * (PRESSURE.pursuit(chase_speed, creature_kind, PRESSURE.player_sprint(girl)) if awareness_v351 >= 1.0 else chase_speed * 0.48) * slow_factor if step.length() > 25.0 else Vector2.ZERO
		if velocity.is_zero_approx():
			heading = heading.rotated(delta * 1.2)
	elif fire_alert_left > 0.0 and distance > alert_distance and global_position.distance_to(fire_alert_point) < 210.0:
		velocity = (global_position - fire_alert_point).normalized() * chase_speed * 0.70 * slow_factor
	elif disturbance_left > 0.0 and distance > 155.0 and global_position.distance_to(disturbance_point) > 42.0:
		var seek: Vector2 = (disturbance_point - global_position).normalized()
		velocity = seek * chase_speed * 0.57 * slow_factor
	elif global_position.distance_to(roost) > 30.0:
		velocity = (roost - global_position).normalized() * chase_speed * 0.43 * slow_factor
	else:
		velocity = Vector2.ZERO
	velocity = FIRE_STEERING.avoid_fire(self, velocity)
	if velocity.length_squared() > 1.0:
		heading = velocity.normalized()
	move_and_slide()

func _windup_total() -> float:
	return 0.40 if creature_kind == "hush_moth" else 0.68

func _recovery_total() -> float:
	return 0.59 if creature_kind == "hush_moth" else 0.90

func _advance_sight(girl: CharacterBody2D, delta: float) -> bool:
	var offset: Vector2 = girl.global_position - global_position
	var distance: float = offset.length()
	var exposure: float = DARKNESS.player_exposure(self, girl)
	var reach: float = DARKNESS.detection_reach(alert_distance, exposure)
	var dot: float = heading.dot(offset.normalized()) if distance > 0.1 else 1.0
	var visible_player: bool = AWARENESS.sight_sector(distance, reach, dot) > 0 and _can_see(girl)
	var gain: float = AWARENESS.sight_gain(distance, reach, dot, bool(girl.get("sneaking_v351"))) * DARKNESS.sight_strength(exposure, distance) if visible_player else 0.0
	if visible_player:
		awareness_v351 = minf(1.0, awareness_v351 + gain * delta)
		last_seen_v351 = girl.global_position
		search_left_v351 = PRESSURE.PURSUIT_MEMORY if awareness_v351 >= 1.0 else 5.0
	else:
		search_left_v351 = PRESSURE.memory_left(search_left_v351, false, delta)
		if search_left_v351 <= 0.0:
			awareness_v351 = minf(0.55, maxf(0.0, awareness_v351 - delta * 0.22))
	return visible_player and awareness_v351 >= 1.0

func hear_noise_v354(point: Vector2, _strength: float) -> void:
	if health <= 0.0 or awareness_v351 >= 1.0:
		return
	awareness_v351 = maxf(awareness_v351, 0.38)
	last_seen_v351 = point
	search_left_v351 = 5.0

func sneak_attack_eligible() -> bool:
	return affliction_health() > 0.0 and not is_in_group("v132_warden_summons") and AWARENESS.can_execute(awareness_v351, max_health, false, windup <= 0.0 and recovery <= 0.0 and stagger <= 0.0)

func on_environment_threat(world_point: Vector2, seconds: float) -> void:
	if health <= 0.0 or windup > 0.0 or stagger > 0.0:
		return
	fire_alert_point = world_point
	fire_alert_left = maxf(fire_alert_left, clampf(seconds, 0.3, 3.0))

func on_world_disturbance(world_point: Vector2, seconds: float) -> void:
	if health <= 0.0 or windup > 0.0 or stagger > 0.0:
		return
	disturbance_point = world_point
	disturbance_left = maxf(disturbance_left, clampf(seconds, 0.4, 4.0))

func _can_see(girl: CharacterBody2D) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -22), girl.global_position + Vector2(0, -22))
	ray.collision_mask = 2
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		var room: Node = get_tree().current_scene
		var hud: Node = room.get_node_or_null("HUD") if room != null else null
		if hud != null and bool(hud.call("is_menu_open")):
			return
	clock += delta
	preload("res://scripts/combat/status_veil.gd").sync(self,AFFLICTIONS.visual_flags(afflictions,affliction_health()>0.0,{"burning":elemental_burn!=null and health>0.0,"staggered":stagger>0.0 and health>0.0}),59.0,26.0)
	queue_redraw()

func spell_aim_point() -> Vector2:
	return global_position + Vector2(0, -28)

func offers_backstep_counter(player_position: Vector2) -> bool:
	return health > 0.0 and windup > 0.0 and windup <= 0.30 and global_position.distance_to(player_position) < 125.0

func on_hook_yank(destination: Vector2, strength: float) -> void:
	windup = 0.0
	recovery = 0.0
	stagger = 0.32
	hit_flash = 0.22
	velocity = (destination - global_position).normalized() * strength * 0.28

func apply_frost_slow(seconds: float, speed_factor: float) -> void:
	slow_left = maxf(slow_left, seconds)
	slow_factor = minf(slow_factor, clampf(speed_factor, 0.38, 1.0))

func apply_light_blindness() -> bool:
	if health<=0.0 or is_queued_for_deletion() or light_blind_clock>0.0:
		return false
	light_blind_clock=LIGHT_BLIND.TOTAL
	windup = 0.0
	recovery = 0.0
	hurt_once = true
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
		var root: Node=get_tree().current_scene
		if loot_template!=null and posmod(loot_seed,9)==0 and root!=null and root.has_method("grant_enemy_loot"):
			root.call("grant_enemy_loot",loot_template,loot_seed,"random",global_position)
		_spawn_death_burst()
		queue_free()
		return true
	return false

func hit(damage: float, _poise_multiplier: float = 1.0) -> void:
	if Engine.is_editor_hint() or health <= 0.0:
		return
	if awareness_v351 < 1.0:
		last_seen_v351 = global_position
	awareness_v351 = 1.0
	search_left_v351 = PRESSURE.PURSUIT_MEMORY
	IMPACT.spawn(self, Vector2(0, -25), Vector2.ZERO, 0.75 + damage / 70.0, Color("efe0b3"))
	health -= damage
	hit_flash = 0.20
	if health <= 0.0:
		# Very weak creatures contribute almost no additional loot.
		var root: Node = get_tree().current_scene
		if loot_template != null and posmod(loot_seed, 9) == 0 and root != null and root.has_method("grant_enemy_loot"):
			root.call("grant_enemy_loot", loot_template, loot_seed, "random", global_position)
		_spawn_death_burst()
		queue_free()
		return
	windup = 0.0
	stagger = 0.18

func _draw() -> void:
	LIGHT_BLIND.draw_marker(self,Vector2(0,-66),light_blind_clock)
	if health > 0.0 and awareness_v351 > 0.08:
		var alert_ink: Color = Color("df6359") if awareness_v351 >= 1.0 else Color("e2be59")
		draw_line(Vector2(0,-83),Vector2(0,-74),alert_ink,2.0,true)
		draw_circle(Vector2(0,-70),1.6,alert_ink)
	# Interleaved opaque poses preserve each creature’s original flight cadence.
	# Movement, damage and telegraphs remain in this script; the texture is
	# only presentation and cannot change hit counts or collision geometry.
	var frame_index: int = int(floor(clock * (10.0 if creature_kind == "hush_moth" else 7.0))) % 8
	var atlas: Texture2D = MOTH_ATLAS if creature_kind == "hush_moth" else LANTERN_ATLAS
	var tint: Color = Color(1.0, 0.75, 0.80, 1.0) if hit_flash > 0.0 else Color.WHITE
	if slow_left>0.0 and hit_flash<=0.0:
		tint=Color(0.63,0.83,1.0)
	draw_circle(Vector2(0, 2), 23.0, Color(0.05, 0.02, 0.07, 0.19))
	var sprite_rect: Rect2 = Rect2(-59.0, -86.0, 118.0, 118.0) if creature_kind == "hush_moth" else Rect2(-63.0, -92.0, 126.0, 126.0)
	var is_moth := creature_kind == "hush_moth"
	var windup_total := _windup_total()
	var recovery_total := _recovery_total()
	var coil := 1.0 - smoothstep(0.0, windup_total, windup) if windup > 0.0 else 0.0
	var snap := smoothstep(recovery_total - 0.19, recovery_total, recovery) if stagger <= 0.0 else 0.0
	var drift := heading * (snap * (9.0 if is_moth else 4.0) - coil * 4.0)
	drift.y += -sin(clock * 5.2) * 2.0 + coil * 4.0
	sprite_rect.position += drift
	if atlas!=null and atlas.get_size()==Vector2(2048,256):
		draw_texture_rect_region(atlas, sprite_rect, Rect2(float(frame_index * 256), 0.0, 256.0, 256.0), tint)
	else:
		var center: Vector2 = sprite_rect.get_center()
		var ink: Color = Color("c2a8d2") if is_moth else Color("8ac4ae")
		if is_moth:
			for side in [-1.0,1.0]:
				var reach: float = 25.0+8.0*sin(clock*10.0)
				draw_colored_polygon(PackedVector2Array([center,center+Vector2(side*reach,-22),center+Vector2(side*18,16)]),ink*tint)
		else:
			draw_rect(Rect2(center-Vector2(16,23),Vector2(32,46)),ink.darkened(0.35)*tint)
			draw_circle(center,11.0,ink*tint)
		draw_circle(center,6.0,ink.lightened(0.35)*tint)
	if creature_kind == "gloom_lantern":
		var flicker: float = 0.5 + 0.5 * sin(clock * 2.7 + float(posmod(loot_seed, 19)))
		draw_circle(Vector2(0.0, -35.0), 19.0 + flicker * 5.0, Color(0.54, 0.89, 0.78, 0.10 + flicker * 0.035))
	else:
		for n in range(3):
			var theta: float = clock * (0.7 + float(n) * 0.2) + TAU * float(n) / 3.0
			var mote: Vector2 = Vector2.from_angle(theta) * (27.0 + 5.0 * sin(clock * 2.1 + float(n))) + Vector2(0.0, -26.0)
			draw_circle(mote, 1.4, Color(0.85, 0.70, 0.91, 0.45))
	if windup > 0.0:
		var progress := 1.0 - windup / windup_total
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, heading.angle(), 63.0 if is_moth else 94.0, acos(0.22) if is_moth else PI, progress, Color("e287a0", 0.66))
	elif snap > 0.0:
		if is_moth:
			ATTACK_RIBBON.strike(self, Vector2(0, -22), heading.angle(), 56.0, 0.66, 1.0 - snap, Color("e9beb2"))
		else:
			ATTACK_RIBBON.wave(self, Vector2.ZERO, lerpf(28.0, 94.0, 1.0 - snap), 8.0, Color("9ee8cb", snap * 0.55))


func _spawn_death_burst() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var flash: Node2D = Node2D.new()
	flash.set_script(DEATH_FX)
	flash.set("kind", "moth" if creature_kind == "hush_moth" else "lantern")
	flash.set("seed_value", loot_seed)
	flash.set("ink", Color("d8b8e8") if creature_kind == "hush_moth" else Color("7bc7b7"))
	flash.set("accent", Color("f5dcef") if creature_kind == "hush_moth" else Color("d5ffdf"))
	root.add_child(flash)
	flash.global_position = global_position
