@tool
extends CharacterBody2D
const CONTACT := preload("res://scripts/combat_impact.gd")
const PRESSURE = preload("res://scripts/combat/enemy_pressure.gd")
const ATTACK_RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
## Original optional wilderness boss. Persistent defeat, nonpersistent encounter.
## Every attack has a visible windup, one damage decision, and a recovery gap.
## Spell/arrow visuals never create additional hit events.
@export var maximum_health: float = 270.0
@export var move_speed: float = 102.0
@export var shockwave_damage: float = 12.0
@export var swipe_damage: float = 9.0
@export var beam_damage: float = 10.0
@export var arena_radius: float = 710.0
@export var altar_path: NodePath
const MOTH_SCENE: PackedScene = preload("res://scenes/moor_creature_v129.tscn")
const DEATH_FX: Script = preload("res://scripts/enemy_death_burst_v131.gd")
const PHYSICAL_FEEL: Script = preload("res://scripts/impact_spawner_v149.gd")
const ATTACK_FX: Script = preload("res://scripts/warden_attack_echo_v134.gd")
const DEFEAT_ID: String = "v132_moor_warden_defeated"
var health: float = 270.0
var awakened: bool = false
var defeated: bool = false
var elapsed: float = 0.0
var mode: int = 0 # 0 seek, 1 tell, 2 recovery, 3 stagger
var attack_kind: int = 0 # 0 crescent sweep, 1 ground pulse, 2 line lance
var windup_left: float = 0.0
var windup_total: float = 0.0
var followthrough_left: float = 0.0
var cooldown: float = 0.6
var stagger_left: float = 0.0
var frost_left: float = 0.0
var slow_factor: float = 1.0
var flash_left: float = 0.0
var chosen_direction: Vector2 = Vector2.DOWN
var arena_origin: Vector2 = Vector2.ZERO
var attack_index: int = 0
var summoned: bool = false
var poise: float = 0.0
var aggro_player: CharacterBody2D = null
var last_seen := Vector2.ZERO
var pursuit_left := 0.0

func _ready() -> void:
	health = maximum_health
	arena_origin = global_position
	collision_layer = 16
	collision_mask = 2
	if not Engine.is_editor_hint():
		_set_corporeal(false)
		hide()

func restore_warden(already_defeated: bool) -> void:
	defeated = already_defeated
	awakened = false
	mode = 0
	health = maximum_health
	summoned = false
	cooldown = 0.7
	_set_corporeal(false)
	hide()
	remove_from_group("enemies")

func begin_encounter() -> void:
	if defeated or awakened or Engine.is_editor_hint():
		return
	awakened = true
	health = maximum_health
	mode = 0
	cooldown = 1.0
	_set_corporeal(true)
	add_to_group("enemies")
	show()
	_set_storm_rain(0.68)
	var game: Node = get_tree().current_scene
	if game != null and game.has_node("HUD"):
		game.get_node("HUD").call("show_pickup", "THE MOOR WARDEN RISES", Color("eac6ae"))

func _set_corporeal(enabled: bool) -> void:
	# Dormant bosses must not form invisible walls or absorb arrow rays.
	collision_layer = 16 if enabled else 0
	collision_mask = 2 if enabled else 0
	var hurtbox: Area2D = get_node_or_null("SpellHurtbox") as Area2D
	if hurtbox != null:
		hurtbox.collision_layer = 32 if enabled else 0
		hurtbox.monitorable = enabled

func _set_storm_rain(intensity: float) -> void:
	var room_view: Node = get_parent()
	while room_view != null and room_view.name != "Room":
		room_view = room_view.get_parent()
	if room_view != null:
		var rain: Node = room_view.get_node_or_null("MoorRain")
		if rain != null:
			rain.set("intensity", intensity)

const ELEMENTAL_BURN=preload("res://scripts/combat/elemental_burn.gd")
var elemental_burn: RefCounted
const AFFLICTIONS=preload("res://scripts/combat/afflictions_v331.gd")
var afflictions: RefCounted
const LIGHT_BLIND=preload("res://scripts/combat/light_blindness.gd")
var light_blind_clock: float=0.0

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not awakened or defeated:
		return
	var root: Node = get_tree().current_scene
	if root != null and root.has_node("HUD") and root.get_node("HUD").call("is_menu_open"):
		velocity = Vector2.ZERO
		return
	if elemental_burn!=null and _advance_elemental_burn(delta):
		return
	if afflictions!=null and _apply_periodic_damage(float(afflictions.call("advance",delta))):
		return
	flash_left = maxf(0.0, flash_left - delta)
	frost_left = maxf(0.0, frost_left - delta)
	if frost_left <= 0.0:
		slow_factor = 1.0
	poise = maxf(0.0, poise - delta * 12.0)
	var girl: CharacterBody2D = get_tree().get_first_node_in_group("ghost_girl_player") as CharacterBody2D
	if girl == null:
		return
	light_blind_clock=LIGHT_BLIND.advance(light_blind_clock,delta)
	if LIGHT_BLIND.active(light_blind_clock):
		pursuit_left = PRESSURE.memory_left(pursuit_left, false, delta)
		velocity=LIGHT_BLIND.wander(chosen_direction,light_blind_clock)*(move_speed * slow_factor)*0.22
		move_and_slide()
		return
	aggro_player = girl
	var towards: Vector2 = girl.global_position - global_position
	var distance: float = towards.length()
	var visible_player: bool = (pursuit_left > 0.0 or girl.global_position.distance_to(arena_origin) < arena_radius) and _can_see(girl)
	pursuit_left = PRESSURE.memory_left(pursuit_left, visible_player, delta)
	if visible_player:
		last_seen = girl.global_position
	if not summoned and health <= maximum_health * 0.53:
		_summon_hush_moths()
		summoned = true
	if mode == 3:
		stagger_left = maxf(0.0, stagger_left - delta)
		velocity = Vector2.ZERO
		if stagger_left <= 0.0:
			mode = 2
			cooldown = 0.5
		return
	if mode == 1:
		windup_left = maxf(0.0, windup_left - delta)
		velocity = Vector2.ZERO
		if windup_left <= 0.0:
			_resolve_attack(girl)
			followthrough_left = 0.24
			mode = 2
			cooldown = 0.72 if health > maximum_health * 0.5 else 0.56
		return
	if mode == 2:
		followthrough_left = maxf(0.0, followthrough_left - delta)
		cooldown = maxf(0.0, cooldown - delta)
		velocity = Vector2.ZERO
		if cooldown <= 0.0:
			mode = 0
		return
	if pursuit_left <= 0.0:
		# Return once the last known position is stale.
		var home: Vector2 = arena_origin - global_position
		velocity = home.normalized() * move_speed * 0.65 if home.length() > 55.0 else Vector2.ZERO
		move_and_slide()
		return
	if not visible_player:
		var search_direction := last_seen - global_position
		velocity = search_direction.normalized() * PRESSURE.pursuit(move_speed, "boss", PRESSURE.player_sprint(girl)) * slow_factor if search_direction.length() > 25.0 else Vector2.ZERO
		move_and_slide()
	elif distance < (145.0 if health > maximum_health * 0.5 else 175.0):
		_start_attack(towards)
	else:
		velocity = towards.normalized() * PRESSURE.pursuit(move_speed, "boss", PRESSURE.player_sprint(girl)) * slow_factor if distance > 2.0 else Vector2.ZERO
		move_and_slide()

func _start_attack(towards: Vector2) -> void:
	mode = 1
	velocity = Vector2.ZERO
	attack_kind = attack_index % 3
	attack_index += 1
	chosen_direction = towards.normalized() if towards.length_squared() > 1.0 else Vector2.DOWN
	windup_total = 0.62 if attack_kind == 0 else (0.90 if attack_kind == 1 else 0.72)
	windup_left = windup_total

func _resolve_attack(girl: CharacterBody2D) -> void:
	if not is_instance_valid(girl):
		return
	var offset: Vector2 = girl.global_position - global_position
	var distance: float = offset.length()
	var in_line: bool = distance < 330.0 and absf(offset.cross(chosen_direction)) < 51.0 and chosen_direction.dot(offset) > 0.0
	var in_arc: bool = distance < 155.0 and (distance < 2.0 or offset.normalized().dot(chosen_direction) > -0.05)
	var hits: bool = in_arc if attack_kind == 0 else (distance < 228.0 if attack_kind == 1 else in_line)
	# The ground pulse is explicitly a jumpable hazard. Existing dodge
	# invulnerability is still controlled by receive_damage on the player.
	if attack_kind == 1 and float(girl.get("jump_time_left")) > 0.0:
		hits = false
	if hits and _can_see(girl):
		var amount: float = swipe_damage if attack_kind == 0 else (shockwave_damage if attack_kind == 1 else beam_damage)
		girl.call("receive_damage", PRESSURE.damage(amount, true), global_position, 3 if attack_kind==2 else -1)
	flash_left = 0.17
	_release_attack_echo()

func _release_attack_echo() -> void:
	# One short purely visual release per resolved boss attack. This method
	# intentionally never calls receive_damage or creates new hitboxes.
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var burst: Node2D = Node2D.new()
	burst.set_script(ATTACK_FX)
	burst.set("kind", attack_kind)
	burst.set("facing", chosen_direction)
	root.add_child(burst)
	burst.global_position = global_position

func _can_see(girl: CharacterBody2D) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -35), girl.global_position + Vector2(0, -35))
	ray.collision_mask = 2
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func apply_frost_slow(seconds: float, factor: float) -> void:
	if not awakened or defeated:
		return
	frost_left = maxf(frost_left, seconds * 0.65)
	slow_factor = minf(slow_factor, clampf(factor, 0.7, 1.0))

func on_hook_yank(_destination: Vector2, _strength: float) -> void:
	if not awakened or defeated:
		return
	mode = 3
	stagger_left = 0.42
	windup_left = 0.0
	flash_left = 0.34

func offers_backstep_counter(player_position: Vector2) -> bool:
	return awakened and health > 0.0 and mode == 1 and windup_left < 0.35 and global_position.distance_to(player_position) < 190.0

func spell_aim_point() -> Vector2:
	return global_position + Vector2(0, -50)

func apply_light_blindness() -> bool:
	if not awakened or defeated or health<=0.0 or is_queued_for_deletion() or light_blind_clock>0.0:
		return false
	light_blind_clock=LIGHT_BLIND.TOTAL
	mode = 0
	windup_left = 0.0
	aggro_player = null
	return true

func apply_elemental_burn(total_damage: float) -> void:
	if not awakened or defeated or health<=0.0 or is_queued_for_deletion():
		return
	if elemental_burn==null:
		elemental_burn=ELEMENTAL_BURN.new()
	elemental_burn.call("apply",total_damage*0.5)

func _advance_elemental_burn(delta: float) -> bool:
	if not awakened or defeated or health<=0.0 or is_queued_for_deletion():
		elemental_burn=null
		return true
	var damage: float=elemental_burn.call("advance",delta)
	if int(elemental_burn.get("ticks_left"))<=0:
		elemental_burn=null
	return _apply_periodic_damage(damage)

func affliction_health() -> float:
	return health if awakened and not defeated and health>0.0 and not is_queued_for_deletion() else 0.0

func apply_affliction(kind: String,total: float) -> bool:
	if Engine.is_editor_hint() or affliction_health()<=0.0:
		return false
	if afflictions==null:
		afflictions=AFFLICTIONS.new()
	return bool(afflictions.call("apply",kind,total,0.5))

func _apply_periodic_damage(damage: float) -> bool:
	if damage<=0.0 or affliction_health()<=0.0:
		return false
	health=maxf(0.0,health-damage)
	if health<=0.0:
		_defeat()
		return true
	return false

func hit(amount: float, poise_multiplier: float = 1.0) -> void:
	if not awakened or defeated or Engine.is_editor_hint():
		return
	health -= amount
	CONTACT.spawn(self, Vector2(0, -58), Vector2.ZERO, 0.85 + amount / 75.0, Color("f6ce9c"))
	poise += amount * maxf(0.5, poise_multiplier) * 0.25
	flash_left = 0.25
	if health <= 0.0:
		_defeat()
		return
	if poise >= 62.0:
		poise = 0.0
		mode = 3
		stagger_left = 0.56
		windup_left = 0.0

func _summon_hush_moths() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var container: Node = get_parent()
	if container == null:
		return
	for n in range(2):
		var moth: CharacterBody2D = MOTH_SCENE.instantiate() as CharacterBody2D
		if moth == null:
			return
		moth.set("creature_kind", "hush_moth")
		moth.set("max_health", 11.0)
		moth.set("attack_damage", 2.5)
		moth.set("loot_template", null)
		container.add_child(moth)
		moth.add_to_group("v132_warden_summons")
		moth.global_position = global_position + Vector2(-105.0 if n == 0 else 105.0, 75.0)
		if is_instance_valid(aggro_player):
			moth.set("awareness_v351", 1.0)
			moth.set("last_seen_v351", aggro_player.global_position)
			moth.set("heading", (aggro_player.global_position - moth.global_position).normalized())
			moth.set("search_left_v351", 6.0)

func _defeat() -> void:
	defeated = true
	awakened = false
	_set_corporeal(false)
	_set_storm_rain(0.38)
	remove_from_group("enemies")
	# Despawn only the boss's temporary reinforcements; do not touch any
	# unrelated moor moths or the normal enemy-loot economy.
	for summoned_moth in get_tree().get_nodes_in_group("v132_warden_summons"):
		if is_instance_valid(summoned_moth):
			summoned_moth.queue_free()
	var root: Node = get_tree().current_scene
	if root != null:
		var inventory: Node = root.get_node_or_null("Inventory")
		if inventory != null:
			var saved: Dictionary = inventory.get("collected_pickups") as Dictionary
			saved[DEFEAT_ID] = true
			inventory.call("save_game")
		var altar: Node = get_node_or_null(altar_path)
		if altar != null and altar.has_method("mark_completed"):
			altar.call("mark_completed")
		if root.has_node("HUD"):
			root.get_node("HUD").call("show_pickup", "MOOR WARDEN DEFEATED · RELIC GATE RELEASED", Color("f6deac"))
		if root.has_method("refresh_vigil_hud"):
			root.call("refresh_vigil_hud")
		var burst: Node2D = Node2D.new()
		burst.set_script(DEATH_FX)
		burst.set("kind", "hunter")
		burst.set("seed_value", 132321)
		burst.set("ink", Color("c1a7dd"))
		burst.set("accent", Color("f5d6b6"))
		root.add_child(burst)
		burst.global_position = global_position
		PHYSICAL_FEEL.pool(get_parent(), global_position, 132321, 1.95, Color("392339"))
		PHYSICAL_FEEL.burst(get_parent(), global_position + Vector2(0, -18), "stone", 1.65, Vector2.UP, 132321)
		PHYSICAL_FEEL.rumble(global_position, 8.5)
	queue_free()

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		var room: Node = get_tree().current_scene
		var hud: Node = room.get_node_or_null("HUD") if room != null else null
		if hud != null and bool(hud.call("is_menu_open")):
			return
	elapsed += delta
	preload("res://scripts/combat/status_veil.gd").sync(self,AFFLICTIONS.visual_flags(afflictions,affliction_health()>0.0,{"burning":elemental_burn!=null and awakened and not defeated,"staggered":mode==3 and awakened and not defeated}),149.0,48.0)
	if Engine.is_editor_hint() or awakened:
		queue_redraw()

func _draw() -> void:
	LIGHT_BLIND.draw_marker(self,Vector2(0,-100),light_blind_clock)
	if defeated or (not awakened and not Engine.is_editor_hint()):
		return
	var hurt: Color = Color("f3b4c4") if flash_left > 0.0 else Color("b2a0bd")
	var pulse: float = sin(elapsed * 1.8)
	var shadow: Color = Color("17111f")
	draw_circle(Vector2(0, 8), 54.0, Color(0.04, 0.03, 0.04, 0.30))
	draw_circle(Vector2(0, -59), 66.0 + 4.0 * pulse, Color(hurt.r, hurt.g, hurt.b, 0.075))
	var load_up := smoothstep(0.0, 0.85, 1.0 - windup_left / maxf(windup_total, 0.01)) if mode == 1 else 0.0
	var hit_recoil := clampf(flash_left / 0.22, 0.0, 1.0)
	var snap := smoothstep(0.0, 0.24, followthrough_left) if mode == 2 else 0.0
	var drift := Vector2(pulse * 2.5, 2.0 * pulse + load_up * 4.0) + chosen_direction * snap * 9.0
	var tilt := pulse * 0.017 + chosen_direction.x * (snap * 0.12 - load_up * 0.10 - hit_recoil * 0.08)
	draw_set_transform(drift, tilt, Vector2(1.0 + load_up * 0.026, 1.0 - load_up * 0.045))
	# A distinctive, hand-authored spectral warden silhouette, not a scaled
	# copy or recolour of Ghost Girl's existing character atlas.
	draw_colored_polygon(PackedVector2Array([Vector2(-42, -73), Vector2(-70, 19), Vector2(-30, 5), Vector2(0, 31), Vector2(32, 5), Vector2(70, 19), Vector2(44, -73)]), Color("30283b"))
	draw_colored_polygon(PackedVector2Array([Vector2(-38, -73), Vector2(-48, -11), Vector2(-4, 17), Vector2(48, -11), Vector2(38, -73)]), Color("564858"))
	draw_line(Vector2(-40, -68), Vector2(-43, 7), hurt, 3.0, true)
	draw_line(Vector2(40, -68), Vector2(43, 7), hurt, 3.0, true)
	draw_circle(Vector2(0, -98), 37.0, Color("7a7084"))
	draw_colored_polygon(PackedVector2Array([Vector2(-37, -102), Vector2(-54, -147), Vector2(-18, -122), Vector2(0, -143), Vector2(18, -122), Vector2(54, -147), Vector2(37, -102)]), Color("78617d"))
	draw_circle(Vector2(-13, -99), 5.4, Color("e6d3f7"))
	draw_circle(Vector2(13, -99), 5.4, Color("e6d3f7"))
	draw_line(Vector2(-14, -69), Vector2(14, -69), Color("b7a0b8"), 2.0, true)
	draw_line(Vector2(0, -70), Vector2(0, -14), Color("e3be9d"), 2.0, true)
	draw_circle(Vector2(0, -50), 14.0 + 1.5 * pulse, Color(0.90, 0.71, 0.78, 0.16))
	draw_arc(Vector2(0, -50), 14.0, 0.0, TAU, 30, Color("cdb6d8"), 1.7, true)
	draw_set_transform(Vector2.ZERO)
	for i in range(7):
		var theta: float = elapsed * 0.33 + TAU * float(i) / 7.0
		var p: Vector2 = Vector2.from_angle(theta) * 58.0 + Vector2(0, -68)
		draw_circle(p, 2.0, Color(0.85, 0.71, 0.96, 0.46))
	if not awakened:
		return
	# Boss health bar always corresponds to actual gameplay HP.
	draw_rect(Rect2(-76, -177, 152, 8), Color("201821"), true)
	draw_rect(Rect2(-74, -175, 148.0 * clampf(health / maximum_health, 0.0, 1.0), 4), Color("bd768d") if health < maximum_health * 0.5 else Color("b7a1cb"), true)
	if mode == 1:
		var progress := 1.0 - windup_left / maxf(0.01, windup_total)
		var ink := Color("f29db5", 0.72)
		if attack_kind == 1:
			ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, 0.0, 228.0, PI, progress, ink)
		elif attack_kind == 0:
			ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, chosen_direction.angle(), 155.0, acos(-0.05), progress, ink)
		else:
			ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, chosen_direction, 330.0, 51.0, progress, ink)
