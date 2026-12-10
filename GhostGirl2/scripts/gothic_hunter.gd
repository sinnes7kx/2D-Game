@tool
extends CharacterBody2D
const PRESSURE = preload("res://scripts/combat/enemy_pressure.gd")
## Deliberate, visibly telegraphed combat. Editable per-enemy aggression,
## windup, damage, stagger, and seeded Diablo-style ground loot.
const HIT_EFFECT_SCRIPT: Script = preload("res://scripts/combat_impact.gd")
const DEATH_FX: Script = preload("res://scripts/enemy_death_burst_v131.gd")
const PHYSICAL_FEEL: Script = preload("res://scripts/impact_spawner_v149.gd")
const COMBAT_JUICE: Script = preload("res://scripts/combat_juice_v194.gd")
const FIRE_STEERING: Script = preload("res://scripts/environment_navigation_v146.gd")
const HEX_BOLT_SCENE: PackedScene = preload("res://scenes/enemy_hex_bolt.tscn")
const COMBAT_RESPONSE_V157: Script = preload("res://scripts/combat_response_v157.gd")
# New v0.9 authored animations. Old enemy archetypes still use their silhouettes.
const GRAVEGUARD_ART: Texture2D = preload("res://assets/enemies/graveguard/graveguard.svg")
const BLADE_HUNTER_FRAMES: SpriteFrames = preload("res://assets/enemies/blade_hunter/animations.tres")
const OCCULTIST_FRAMES: SpriteFrames = preload("res://assets/enemies/occultist/animations.tres")
@export_enum("mourner", "warder", "bell_keeper", "blade_hunter", "occultist", "graveguard", "confessor", "shroud_weaver", "wax_bailiff", "kneeling_reliquary") var archetype: String = "mourner"
@export var maximum_health: float = 56.0
@export var move_speed: float = 95.0
@export var notice_range: float = 510.0
@export var attack_distance: float = 100.0
@export var windup_duration: float = 0.70
@export var strike_damage: float = 13.0
@export var loot_template: GhostItemData
@export var loot_seed: int = 93041
@export var is_elite: bool = false
# Optional encounter variant, sharing the existing Graveguard art/rig.
@export var thorn_sentinel: bool=false
@export var foundry_guardian_v340: bool = false
@export var kingdom_guardian_v350: int = 0
const THORN_PULSE_RADIUS: float=158.0
var thorn_pulse: bool=false
var thorn_line: bool=false
const THORN_LINE_REACH: float=232.0
const THORN_LINE_HALF: float=34.0
@export_enum("random", "normal", "magic", "rare", "set", "unique") var loot_quality: String = "random"

const REST: int = 0
const PURSUE: int = 1
const WARN: int = 2
const RECOVER: int = 3
const STAGGER: int = 4
const LUNGE: int = 5
const FEINT: int = 6 # v1.59: visible, non-damaging blade-hunter fake-out
const CIRCLE: int = 7 # v1.61: deliberate, non-attacking flanking approach
const ATTACK_RIBBON := preload("res://scripts/combat/enemy_attack_ribbon.gd")
const STRIKE_RIBBON_DURATION := 0.19
const BELL_KEEPER_ART := {
	"verdigris": preload("res://assets/enemies/world_hunters/verdigris_ringer.png"),
	"cinder": preload("res://assets/enemies/world_hunters/cinder_carillon.png"),
}
@export_enum("standard", "verdigris", "cinder") var bell_keeper_look: String = "standard"
var strike_ribbon_left: float = 0.0
const CONFESSOR_REACH := 165.0
const CONFESSOR_HALF_WIDTH := 22.0
const CONFESSOR_RECOVERY := 1.65
const WORLD_HUNTER_ACTIONS := {
	"confessor": preload("res://assets/enemies/world_hunters/confessor_actions.png"),
	"verdigris": preload("res://assets/enemies/world_hunters/verdigris_actions.png"),
	"cinder": preload("res://assets/enemies/world_hunters/cinder_actions.png"),
}
const CONFESSOR_FALL := preload("res://assets/enemies/world_hunters/confessor_fall.png")
const WEAVER_REACH := 195.0
const WEAVER_HALF_WIDTH := 15.0
const BAILIFF_REACH := 116.0
const BAILIFF_HALF_ANGLE := 1.18
const BAILIFF_RECOVERY := 1.86
const WEAVER_RECOVERY := 1.15
const RELIQUARY_RADIUS := 149.0
const RELIQUARY_RECOVERY := 1.77
const WORLD_HUNTER_ART := {
	"mourner": preload("res://assets/enemies/world_hunters/mourner.png"),
	"warder": preload("res://assets/enemies/world_hunters/warder.png"),
	"bell_keeper": preload("res://assets/enemies/world_hunters/bell_keeper.png"),
	"confessor": preload("res://assets/enemies/world_hunters/confessor.png"),
	"shroud_weaver": preload("res://assets/enemies/world_hunters/shroud_weaver.png"),
	"wax_bailiff": preload("res://assets/enemies/world_hunters/wax_bailiff.png"),
	"kneeling_reliquary": preload("res://assets/enemies/world_hunters/kneeling_reliquary.png"),
}
var world_hunter_flip: bool = false
const DUNGEON_ART := preload("res://scripts/combat/catacomb_enemy_art.gd")
@export_enum("none", "pilgrim", "jailer", "bellbound") var catacomb_look: String = "none"
const WARDEN_ART_V352 = preload("res://scripts/combat/warden_art_v352.gd")
const WARDEN_TACTICS_V352 = preload("res://scripts/combat/warden_tactics_v352.gd")
const FOOTWORK=preload("res://scripts/combat/special_enemy_footwork.gd")
@export_enum("None", "Warden", "Captain", "Greatblade", "Pike") var warden_role_v352: int = 0
const WARDEN_PATTERNS_V360=preload("res://scripts/combat/warden_patterns_v360.gd")
@export var last_warden_v360: bool=false
var locked_warden_pattern_v360: String=""
var warden_recovery_duration_v360: float=0.94
var warden_stagger_duration_v361: float=0.25
var warden_alert_sent_v360: bool=false
var warden_defense_cooldown_v352: float = 0.0
var warden_defense_age_v352: float = 0.0
var warden_evade_v352: Vector2 = Vector2.ZERO
var warden_riposte_v352: bool = false
var warden_slash_recovery_v355: bool = false
var warden_last_attack_v352: float = -1.0
var warden_heal_charge_v352: float = 0.0
@export var ceiling_ambush_v353: bool = false
@export var ambush_radius_v353: float = 102.0
var hanging_v353: bool = false
var drop_left_v353: float = -1.0
var trail_id_v353: int = -1
var trail_index_v353: int = -1
var nav_route_v354: PackedVector2Array = PackedVector2Array()
var nav_goal_v354: Vector2 = Vector2.INF
var nav_retry_v354: float = 0.0
var last_noise_v354: float = -100.0
var investigate_pause_v354: float = 0.0
var state: int = REST
const AWARENESS_V351 = preload("res://scripts/combat/human_awareness_v351.gd")
const DARKNESS_V366=preload("res://scripts/world/catacomb_darkness_v365.gd")
var awareness_v351: float = 0.0
var awareness_facing_v351: Vector2 = Vector2.DOWN
var last_seen_v351: Vector2
var search_left_v351: float = 0.0
var scan_left_v351: float = 0.0
var patrol_index_v351: int = 0
var patrol_wait_v351: float = 2.0
var heal_react_v351: float = 0.0
@export var patrol_offsets_v351: PackedVector2Array = PackedVector2Array()
var disturbance_left: float = 0.0
var disturbance_point: Vector2 = Vector2.ZERO
var fire_alert_left: float = 0.0
var fire_alert_point: Vector2 = Vector2.ZERO
var remaining: float = 0.0
var active_warning_duration: float = 0.70
var active_recovery_duration: float = 0.94
var hp: float = 56.0
var scene_time: float = 0.0
var stagger_flash: float = 0.0
var last_target: Vector2 = Vector2.DOWN
var strike_done: bool = false
var home_position: Vector2 = Vector2.ZERO
var poise_damage: float = 0.0
var stagger_resistance: float = 0.0
var hit_number_time: float = 0.0
var recent_hit: int = 0
var hook_yank_left: float = 0.0
var hook_yank_speed: float = 0.0
var hook_yank_direction: Vector2 = Vector2.ZERO
const BLADE_LUNGE_DURATION := 0.23
const BELL_LUNGE_DURATION := 0.32
const CAST_POSE_DURATION := 0.42
var illustrated_pause_v284: bool = false
var death_in_progress: bool = false
var frost_slow_left: float = 0.0
var frost_speed_factor: float = 1.0
var attack_visual_hold: float = 0.0
var contact_push_left: float = 0.0
var contact_push_velocity: Vector2 = Vector2.ZERO
var configured_sprite_archetype: String = ""
var attack_pattern_count: int = 0
var feint_cooldown: float = 0.0
var feint_side: float = 1.0
var occultist_bolt_count: int = 0
var flank_cooldown: float = 2.3
var flank_side: float = 1.0
var opening_left: float = 0.0
var footwork_left: float=0.0
var footwork_wait: float=0.25
var footwork_side: float=1.0
var footwork_serial: int=0
var footwork_sample_left: float=0.0
var footwork_heading: Vector2=Vector2.ZERO
@onready var illustrated_body: AnimatedSprite2D = get_node_or_null("EnemyVisual") as AnimatedSprite2D


func _ready() -> void:
	if warden_role_v352>0 or archetype=="graveguard":
		set_meta("arrow_impact_material","metal")
	hp = maximum_health
	home_position = global_position
	_update_enemy_animation(true)
	collision_layer = 16
	# Grounded hunters collide with both world geometry and the player body.
	# Hurtboxes remain independent; hanging/dead enemies keep their zero mask.
	collision_mask = 3
	if not Engine.is_editor_hint():
		add_to_group("enemies")
		if ceiling_ambush_v353:
			hanging_v353 = true
			remove_from_group("enemies")
			collision_layer = 0
			collision_mask = 0
			$SpellHurtbox.set_deferred("monitorable", false)
			$SpellHurtbox.set_deferred("collision_layer", 0)
		if warden_role_v352 > 0 or archetype in ["graveguard", "wax_bailiff"]:
			set_meta("arrow_impact_material", "metal")

func can_leave_footprints() -> bool:
	return state in [REST, PURSUE] and hook_yank_left <= 0.0 and velocity.length_squared() > 400.0

const ELEMENTAL_BURN=preload("res://scripts/combat/elemental_burn.gd")
var elemental_burn: RefCounted
const AFFLICTIONS=preload("res://scripts/combat/afflictions_v331.gd")
var afflictions: RefCounted
const LIGHT_BLIND=preload("res://scripts/combat/light_blindness.gd")
var light_blind_clock: float=0.0

const OVERHEAD_FOLEY := preload("res://scripts/world/overhead_footsteps.gd")
@export var heavy_footsteps := false
var heavy_step_distance := 0.0
const GROUNDED_VISUAL = preload("res://scripts/animation/grounded_visual_motion.gd")
var visual_ground_speed: float = 0.0
var visual_walk_time: float = 0.0

func _physics_process(delta: float) -> void:
	var before := global_position
	_advance_hunter(delta)
	visual_ground_speed = GROUNDED_VISUAL.actual_speed(global_position - before, delta)
	if GROUNDED_VISUAL.moving(visual_ground_speed):
		visual_walk_time += delta * clampf(visual_ground_speed / 120.0, 0.0, 2.0)
	if Engine.is_editor_hint() or hp <= 0.0 or hook_yank_left > 0.0 or state not in [REST, PURSUE, CIRCLE]:
		return
	if not (heavy_footsteps or is_elite or warden_role_v352 > 0 or archetype in ["graveguard", "grave_executioner", "wax_bailiff", "kneeling_reliquary"]):
		return
	heavy_step_distance += minf(before.distance_to(global_position), 22.0)
	if heavy_step_distance < 48.0:
		return
	heavy_step_distance = fmod(heavy_step_distance, 48.0)
	var listener := get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	if listener == null or OVERHEAD_FOLEY.report(self, listener):
		return
	if listener.global_position.distance_squared_to(global_position) > 560.0 * 560.0:
		return
	COMBAT_JUICE.play(get_parent(), global_position, "heavy_step", -20.0)
	if listener.has_method("on_world_impact"):
		listener.call("on_world_impact", global_position, 2.4)

func _advance_hunter(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var root: Node = get_tree().current_scene
	if root != null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD")):
		velocity = Vector2.ZERO
		return
	var girl: CharacterBody2D = get_tree().get_first_node_in_group("ghost_girl_player") as CharacterBody2D
	if girl == null:
		return
	if hanging_v353:
		_advance_ceiling_ambush_v353(girl, delta)
		return
	if elemental_burn!=null and _advance_elemental_burn(delta):
		return
	if afflictions!=null and _apply_periodic_damage(float(afflictions.call("advance",delta))):
		return
	light_blind_clock=LIGHT_BLIND.advance(light_blind_clock,delta)
	frost_slow_left = maxf(0.0, frost_slow_left - delta)
	if frost_slow_left <= 0.0:
		frost_speed_factor = 1.0
	remaining = maxf(0.0, remaining - delta)
	footwork_wait=maxf(0.0,footwork_wait-delta)
	if state!=PURSUE:
		_reset_footwork()
	nav_retry_v354 = maxf(0.0, nav_retry_v354 - delta)
	investigate_pause_v354 = maxf(0.0, investigate_pause_v354 - delta)
	feint_cooldown = maxf(0.0, feint_cooldown - delta)
	flank_cooldown = maxf(0.0, flank_cooldown - delta)
	opening_left = maxf(0.0, opening_left - delta)
	disturbance_left = maxf(0.0, disturbance_left - delta)
	fire_alert_left = maxf(0.0, fire_alert_left - delta)
	attack_visual_hold = maxf(0.0, attack_visual_hold - delta)
	strike_ribbon_left = maxf(0.0, strike_ribbon_left - delta)
	stagger_flash = maxf(0.0, stagger_flash - delta)
	stagger_resistance = maxf(0.0, stagger_resistance - delta)
	poise_damage = maxf(0.0, poise_damage - 11.0 * delta)
	hit_number_time = maxf(0.0, hit_number_time - delta)
	if hook_yank_left > 0.0:
		hook_yank_left = maxf(0.0, hook_yank_left - delta)
		if global_position.distance_to(girl.global_position) > 78.0:
			velocity = hook_yank_direction * hook_yank_speed
		else:
			velocity = Vector2.ZERO
			hook_yank_left = 0.0
		velocity *= frost_speed_factor
		move_and_slide()
		return
	if LIGHT_BLIND.active(light_blind_clock):
		search_left_v351 = PRESSURE.memory_left(search_left_v351, false, delta)
		if search_left_v351 <= 0.0:
			awareness_v351 = minf(awareness_v351, 0.55)
		_reset_footwork()
		velocity=LIGHT_BLIND.wander(last_target,light_blind_clock)*(move_speed * frost_speed_factor)*0.22
		move_and_slide()
		return
	var offset: Vector2 = girl.global_position - global_position
	var distance: float = offset.length()
	warden_defense_cooldown_v352 = maxf(0.0, warden_defense_cooldown_v352 - delta)
	if _advance_awareness_v351(girl, delta):
		_reset_footwork()
		return
	if warden_role_v352 > 0 and _advance_warden_v352(girl, delta):
		return
	if state in [REST, PURSUE] and distance > 1.0:
		last_target = offset.normalized()
	match state:
		REST:
			if awareness_v351 >= AWARENESS_V351.THRESHOLD and distance < notice_range and _can_see_player(girl):
				state = PURSUE
			elif fire_alert_left > 0.0 and global_position.distance_to(fire_alert_point) < 210.0:
				velocity = (global_position - fire_alert_point).normalized() * move_speed * 0.70
			elif disturbance_left > 0.0 and global_position.distance_to(disturbance_point) > 42.0:
				velocity = _pursuit_heading((disturbance_point - global_position).normalized()) * move_speed * 0.57
			elif global_position.distance_to(home_position) > 32.0:
				velocity = (home_position - global_position).normalized() * move_speed * 0.65
			else:
				velocity = Vector2.ZERO
		PURSUE:
			if awareness_v351 < AWARENESS_V351.THRESHOLD:
				state = REST
				_reset_footwork()
				velocity = Vector2.ZERO
			elif warden_role_v352 > 0 and warden_heal_charge_v352 > 0.0 and _can_see_player(girl):
				if distance <= warning_reach():
					warden_heal_charge_v352 = 0.0
					_start_warning(offset, maxf(0.46, windup_duration * 0.78))
				else:
					_reset_footwork()
					velocity = _pursuit_heading(offset.normalized()) * alerted_speed() * 1.12
			elif _human_awareness_enabled_v351() and heal_react_v351 <= 0.0 and float(girl.get("healing_time_left")) > 0.12 and distance < attack_distance + 150.0 and _can_see_player(girl):
				heal_react_v351 = 4.5
				if distance <= warning_reach():
					_start_warning(offset, windup_duration * 0.85)
				else:
					_reset_footwork()
					velocity = _pursuit_heading(offset.normalized()) * alerted_speed() * 1.08
			elif warden_role_v352==0 and distance<minf(32.0,warning_reach()) and _can_see_player(girl):
				# At point blank, ordinary enemies commit instead of repeatedly
				# trying to find a preferred range or circling through the player.
				_start_warning(offset,windup_duration)
			elif _advance_special_footwork(girl,offset,delta):
				pass
			elif archetype == "occultist":
				if distance < 340.0 and _can_see_player(girl) and distance > 75.0:
					_start_warning(offset, 1.05)
				elif distance < 175.0:
					var retreat_axis: Vector2 = -offset.normalized() if distance > 1.0 else -last_target
					var retreat: Vector2 = _safe_footwork_heading(retreat_axis)
					if retreat.is_zero_approx() and _can_see_player(girl):
						_start_warning(offset, 1.05)
					else:
						velocity = retreat * alerted_speed() * 0.80
				else:
					velocity = _pursuit_heading(offset.normalized()) * alerted_speed()
			elif warden_role_v352>0 and distance<warning_reach()+38.0 and not _warden_attack_lane_v357(girl):
				# Give a committed ally room rather than freezing in its attack lane.
				var p: Dictionary=FOOTWORK.profile(FOOTWORK.role_for(warden_role_v352,archetype,is_elite),warning_reach())
				velocity=_safe_footwork_heading(FOOTWORK.heading(offset,footwork_side,p,true))*alerted_speed()*0.70
			elif warden_role_v352==4 and distance<82.0 and distance>1.0 and _can_see_player(girl) and footwork_wait<=0.0 and not _safe_footwork_heading(-offset.normalized()).is_zero_approx():
				# Retain the original pike's close-distance safety step between footwork windows.
				velocity=_safe_footwork_heading(-offset.normalized())*alerted_speed()*0.52
				footwork_wait=0.25
			elif distance < warning_reach() and _can_see_player(girl):
				if archetype == "blade_hunter" and warden_role_v352<3 and not last_warden_v360 and attack_pattern_count % 3 == 2 and feint_cooldown <= 0.0:
					_start_feint(offset)
				else:
					_start_warning(offset, windup_duration)
			else:
				velocity = _pursuit_heading(offset.normalized()) * alerted_speed()
		CIRCLE:
			var circle_sideways: Vector2 = Vector2(-last_target.y, last_target.x) * flank_side
			var circle_drift: Vector2 = (circle_sideways * 0.83 + offset.normalized() * 0.32).normalized()
			velocity = _pursuit_heading(circle_drift) * alerted_speed() * 0.72
			if remaining <= 0.0 or distance < attack_distance * 0.85:
				state = PURSUE
		FEINT:
			# A clearly different, dimmer warning. Sidesteps for 0.30 s, then
			# begins the normal telegraphed real strike. Never deals damage.
			velocity = Vector2(-last_target.y, last_target.x) * (alerted_speed() * 0.55 * feint_side)
			if remaining <= 0.0:
				_start_warning(girl.global_position - global_position, windup_duration * 0.92)
		WARN:
			velocity = Vector2.ZERO
			if remaining <= 0.0:
				_emit_attack_release_cue()
				if not locked_warden_pattern_v360.is_empty():
					_release_warden_pattern_v360(girl)
					return
				match archetype:
					"bell_keeper", "blade_hunter":
						state = LUNGE
						remaining = BELL_LUNGE_DURATION if archetype == "bell_keeper" else BLADE_LUNGE_DURATION
					"confessor":
						_release_illustrated_strike(girl, confessor_contact(offset, last_target), CONFESSOR_RECOVERY, "blunt_swing")
					"shroud_weaver":
						_release_illustrated_strike(girl, lane_contact(offset, last_target, WEAVER_REACH, WEAVER_HALF_WIDTH), WEAVER_RECOVERY, "rapier_thrust")
					"wax_bailiff":
						var in_sweep := offset.length_squared() <= BAILIFF_REACH * BAILIFF_REACH and (offset.is_zero_approx() or last_target.dot(offset.normalized()) >= cos(BAILIFF_HALF_ANGLE))
						_release_illustrated_strike(girl, in_sweep, BAILIFF_RECOVERY, "blunt_heavy_swing")
					"kneeling_reliquary":
						var grounded := float(girl.get("jump_time_left")) <= 0.0
						var in_pulse := grounded and offset.length_squared() <= RELIQUARY_RADIUS * RELIQUARY_RADIUS
						_release_illustrated_strike(girl, in_pulse, RELIQUARY_RECOVERY, "ground_slam", false)
					"graveguard":
						# Sentinel alternates a locked cleave with a jumpable root pulse.
						var pulse_attack: bool=thorn_sentinel and thorn_pulse
						var line_attack: bool=thorn_sentinel and thorn_line
						var airborne: bool=float(girl.get("jump_time_left"))>0.0
						var in_contact: bool=thorn_pulse_contact(offset,airborne) if pulse_attack else (thorn_line_contact(offset,last_target,airborne) if line_attack else graveguard_contact(offset,last_target,attack_distance))
						if not strike_done and in_contact and _can_see_player(girl):
							if not pulse_attack and not line_attack and girl.has_method("try_parry_contact") and bool(girl.call("try_parry_contact",self)):
								return
							if girl.has_method("register_confirmed_evade"):
								girl.call("register_confirmed_evade",self,global_position)
							girl.call("receive_damage",_attack_damage(),global_position)
						strike_done=true
						state=RECOVER
						remaining=_attack_recovery(1.80 if thorn_sentinel else 1.45, not in_contact)
						attack_visual_hold=0.18
						if pulse_attack:
							PHYSICAL_FEEL.burst(get_parent(),global_position,"slam",1.05,Vector2.ZERO,loot_seed+attack_pattern_count)
						elif line_attack:
							# One contact test above; these are cosmetic root eruptions only.
							for step in range(1,4):
								PHYSICAL_FEEL.burst(get_parent(),global_position+last_target*float(step)*58.0,"stone",0.45,last_target,loot_seed+step)
						COMBAT_JUICE.play(get_tree().current_scene,global_position,"ground_slam" if pulse_attack or line_attack else "heavy_swing",-18.0)
					"occultist":
						_release_hex_bolt(girl)
						attack_visual_hold = CAST_POSE_DURATION
						strike_done = true
						state = RECOVER
						remaining = _attack_recovery(1.65)
					_:
						var in_reach: bool = distance < attack_distance + (42.0 if archetype == "warder" else 27.0)
						var in_arc: bool = archetype == "warder" or (distance > 0.01 and last_target.dot(offset.normalized()) > 0.15)
						var clear_path: bool = _can_see_player(girl) and _visible_point_v351(girl.global_position)
						if not strike_done and in_reach and in_arc and clear_path:
							if girl.has_method("try_parry_contact") and bool(girl.call("try_parry_contact",self)):
								return
							if girl.has_method("register_confirmed_evade"):
								girl.call("register_confirmed_evade", self, global_position)
							girl.call("receive_damage", _attack_damage(), global_position)
						strike_done = true
						state = RECOVER
						remaining = _attack_recovery(0.84 if archetype == "mourner" else 1.12, not (in_reach and in_arc and clear_path))
						attack_visual_hold = DUNGEON_ART.ATTACK_HOLD
		LUNGE:
			velocity = last_target * PRESSURE.lunge(move_speed, archetype == "bell_keeper")
			var reach: float = 76.0 if archetype == "bell_keeper" else 63.0
			if not strike_done and distance < reach and distance > 0.01 and last_target.dot(offset.normalized()) > -0.1 and _can_see_player(girl) and _visible_point_v351(girl.global_position):
				if girl.has_method("try_parry_contact") and bool(girl.call("try_parry_contact",self)):
					return
				if girl.has_method("register_confirmed_evade"):
					girl.call("register_confirmed_evade", self, global_position)
				girl.call("receive_damage", _attack_damage(), global_position)
				strike_done = true
				if catacomb_look != "none" or (archetype == "bell_keeper" and bell_keeper_look != "standard"):
					attack_visual_hold = DUNGEON_ART.ATTACK_HOLD
			if remaining <= 0.0:
				state = RECOVER
				warden_slash_recovery_v355 = warden_role_v352 > 0
				warden_recovery_duration_v360=1.20 if not strike_done else 0.94
				if archetype == "blade_hunter" and not strike_done:
					# A whiffed lunge has a clearly exposed recovery; players can
					# exploit it using the pre-existing counter/damage system.
					opening_left = 0.90
				remaining = _attack_recovery(1.30 if archetype == "bell_keeper" else (1.20 if opening_left > 0.0 else 0.94), not strike_done)
				warden_recovery_duration_v360 = remaining
		RECOVER:
			velocity = Vector2.ZERO
			if archetype == "occultist" and remaining > 0.60 and distance < 450.0:
				# A short sideways release-step means ranged foes do not stand
				# completely still; it remains collision-aware and slow.
				var recover_sideways: Vector2 = Vector2(-offset.y, offset.x).normalized()
				var drift_side: float = -1.0 if posmod(occultist_bolt_count + loot_seed, 2) == 0 else 1.0
				var recover_drift: Vector2 = recover_sideways * drift_side
				if distance < 135.0:
					recover_drift = (recover_drift * 0.55 - offset.normalized() * 0.55).normalized()
				velocity = _pursuit_heading(recover_drift) * move_speed * 0.43
			if remaining <= 0.0:
				warden_slash_recovery_v355 = false
				locked_warden_pattern_v360=""
				state = PURSUE
		STAGGER:
			velocity = -last_target * 55.0
			if remaining <= 0.0:
				state = PURSUE
	# Short, collision-aware physical flinch on confirmed damage. Unlike
	# a stun, this doesn't reset the attack clock or change enemy stats.
	if contact_push_left > 0.0:
		contact_push_left = maxf(0.0, contact_push_left - delta)
		velocity += contact_push_velocity * (contact_push_left / 0.12)
	velocity *= frost_speed_factor
	if state in [REST, PURSUE, CIRCLE]:
		velocity = FIRE_STEERING.avoid_fire(self, velocity)
	move_and_slide()

func on_environment_threat(world_point: Vector2, seconds: float) -> void:
	if hp <= 0.0 or state in [WARN, FEINT, RECOVER, STAGGER, LUNGE, CIRCLE]:
		return
	fire_alert_point = world_point
	fire_alert_left = maxf(fire_alert_left, clampf(seconds, 0.3, 3.0))

func on_world_disturbance(world_point: Vector2, seconds: float) -> void:
	if hp <= 0.0 or state in [WARN, FEINT, RECOVER, STAGGER, LUNGE, CIRCLE]:
		return
	disturbance_point = world_point
	disturbance_left = maxf(disturbance_left, clampf(seconds, 0.4, 4.0))

func _start_feint(offset: Vector2) -> void:
	_reset_footwork()
	state = FEINT
	remaining = 0.30
	active_warning_duration = 0.30
	strike_done = false
	feint_cooldown = 5.0
	feint_side = -1.0 if posmod(attack_pattern_count + loot_seed, 2) == 0 else 1.0
	last_target = offset.normalized() if offset.length_squared() > 0.001 else Vector2.DOWN

# Phase changes only at the start of a new warning. Never change a tell
# after it has committed. The wider reach applies only to the next line.
static func thorn_pattern(index: int,health: float,maximum: float) -> String:
	if maximum>0.0 and health<=maximum*0.5:
		return ["cleave","pulse","line"][posmod(index-1,3)]
	return "pulse" if index%2==0 else "cleave"

static func foundry_pattern_v340(index: int, health: float, maximum: float) -> String:
	if maximum > 0.0 and health <= maximum * 0.30:
		return ["pulse", "line", "cleave", "pulse"][posmod(index - 1, 4)]
	return thorn_pattern(index, health, maximum)

static func kingdom_pattern_v350(kind: int, index: int, health: float, maximum: float) -> String:
	if kind == 2:
		if maximum > 0.0 and health <= maximum * 0.4:
			return ["line", "pulse", "pulse", "cleave"][posmod(index - 1, 4)]
		return ["cleave", "line", "pulse"][posmod(index - 1, 3)]
	return foundry_pattern_v340(index, health, maximum)

func warning_reach() -> float:
	if warden_role_v352>0:
		var next: String=WARDEN_PATTERNS_V360.choose(warden_role_v352,attack_pattern_count+1,hp,maximum_health,last_warden_v360)
		var p: Dictionary=WARDEN_PATTERNS_V360.profile(next)
		return float(p.get("reach",attack_distance))-8.0 if not p.is_empty() else attack_distance
	if kingdom_guardian_v350 > 0 and kingdom_pattern_v350(kingdom_guardian_v350, attack_pattern_count + 1, hp, maximum_health) == "line":
		return THORN_LINE_REACH - 18.0
	if foundry_guardian_v340 and foundry_pattern_v340(attack_pattern_count + 1, hp, maximum_health) == "line":
		return THORN_LINE_REACH - 18.0
	if thorn_sentinel and archetype=="graveguard" and thorn_pattern(attack_pattern_count+1,hp,maximum_health)=="line":
		return THORN_LINE_REACH-18.0
	return attack_distance

static func thorn_line_contact(offset: Vector2,axis: Vector2,airborne: bool) -> bool:
	if airborne or axis.is_zero_approx():
		return false
	var unit: Vector2=axis.normalized()
	var along: float=offset.dot(unit)
	return along>=0.0 and along<=THORN_LINE_REACH and absf(offset.cross(unit))<=THORN_LINE_HALF

func alerted_speed() -> float:
	var player: Node = get_tree().get_first_node_in_group("ghost_girl_player") if is_inside_tree() else null
	var sprint: float = PRESSURE.player_sprint(player)
	return PRESSURE.pursuit(move_speed, "graveguard" if warden_role_v352 == 3 else archetype, sprint)

func _attack_damage() -> float:
	return PRESSURE.damage(strike_damage)

func _attack_recovery(authored: float, missed: bool = false) -> float:
	active_recovery_duration = PRESSURE.recovery(authored, missed)
	return active_recovery_duration

func _start_warning(offset: Vector2, windup: float) -> void:
	_reset_footwork()
	footwork_wait=0.25
	warden_slash_recovery_v355=false
	attack_pattern_count += 1
	locked_warden_pattern_v360=WARDEN_PATTERNS_V360.choose(warden_role_v352,attack_pattern_count,hp,maximum_health,last_warden_v360) if warden_role_v352>0 else ""
	if not locked_warden_pattern_v360.is_empty():
		windup=maxf(windup,float(WARDEN_PATTERNS_V360.profile(locked_warden_pattern_v360)["windup"]))
	var pattern: String=thorn_pattern(attack_pattern_count,hp,maximum_health) if thorn_sentinel and archetype=="graveguard" else "cleave"
	if foundry_guardian_v340:
		pattern = foundry_pattern_v340(attack_pattern_count, hp, maximum_health)
	if kingdom_guardian_v350 > 0 and warden_role_v352==0:
		pattern = kingdom_pattern_v350(kingdom_guardian_v350, attack_pattern_count, hp, maximum_health)
	thorn_pulse=pattern=="pulse"
	thorn_line=pattern=="line"
	if thorn_pulse:
		windup=maxf(windup,1.30)
	elif thorn_line:
		windup=maxf(windup,1.45)
	windup = PRESSURE.windup(windup, thorn_pulse or thorn_line or warden_role_v352 > 0 or archetype in ["graveguard", "wax_bailiff", "kneeling_reliquary", "confessor"])
	state = WARN
	remaining = windup
	active_warning_duration = maxf(0.05, windup)
	strike_done = false
	velocity = Vector2.ZERO
	last_target = offset.normalized() if offset.length_squared() > 0.001 else Vector2.DOWN


static func confessor_contact(offset: Vector2, axis: Vector2) -> bool:
	return lane_contact(offset, axis, CONFESSOR_REACH, CONFESSOR_HALF_WIDTH)

static func lane_contact(offset: Vector2, axis: Vector2, reach: float, half_width: float) -> bool:
	if axis.is_zero_approx():
		return false
	var heading := axis.normalized()
	var along := offset.dot(heading)
	return along >= 0.0 and along <= reach and absf(heading.cross(offset)) <= half_width

func _release_illustrated_strike(girl: CharacterBody2D, in_reach: bool, recovery: float, sound: String, parryable: bool = true) -> void:
	if not strike_done and in_reach and _can_see_player(girl) and _visible_point_v351(girl.global_position):
		if parryable and girl.has_method("try_parry_contact") and bool(girl.call("try_parry_contact", self)):
			return
		if girl.has_method("register_confirmed_evade"):
			girl.call("register_confirmed_evade", self, global_position)
		girl.call("receive_damage", _attack_damage(), global_position)
	strike_done = true
	state = RECOVER
	remaining = _attack_recovery(recovery, not in_reach)
	opening_left = minf(0.95, remaining)
	attack_visual_hold = DUNGEON_ART.ATTACK_HOLD
	COMBAT_JUICE.play(get_tree().current_scene, global_position, sound, -20.0)

func _emit_attack_release_cue() -> void:
	strike_ribbon_left = STRIKE_RIBBON_DURATION
	# A small, archetype-tinted release spark distinguishes the moment the
	# warning becomes an actual attack, without adding another hitbox.
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var release_sound: String = str({
		"pilgrim": "dagger_swing",
		"jailer": "blunt_heavy_swing",
		"bellbound": "surface_metal",
	}.get(catacomb_look, ""))
	if archetype == "bell_keeper":
		release_sound = "bell_chain"
	if not release_sound.is_empty():
		COMBAT_JUICE.play(root, global_position, release_sound, -19.0)
	if get_tree().get_nodes_in_group("combat_feedback_v157").size() >= 18:
		return
	var fx: Node2D = Node2D.new()
	fx.set_script(COMBAT_RESPONSE_V157)
	fx.set("kind", "release")
	fx.set("direction", last_target)
	fx.set("tint", Color("b38ace") if archetype == "occultist" else (Color("e8ad83") if archetype == "warder" else Color("d7a2a2")))
	root.add_child(fx)
	fx.global_position = global_position + last_target * 25.0 + Vector2(0.0, -30.0)

func _release_hex_bolt(girl: CharacterBody2D) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var bolt: Node2D = HEX_BOLT_SCENE.instantiate() as Node2D
	root.add_child(bolt)
	if root.has_method("track_room_effect"):
		root.call("track_room_effect", bolt)
	var origin: Vector2 = global_position + Vector2(0, -34) + last_target * 35.0
	bolt.global_position = origin
	var target_pos: Vector2 = girl.global_position + Vector2(0, -14)
	bolt.set("heading", (target_pos - origin).normalized())
	bolt.set("caster_rid", get_rid())
	if has_meta("vigil_owner"):
		bolt.set_meta("vigil_owner",get_meta("vigil_owner"))
		bolt.add_to_group("vigil_projectile")
	bolt.set("damage", _attack_damage())
	# Every third occultist bolt has a shallow, readable weaving trajectory.
	# Still ONE raycast projectile and the exact same per-bolt damage.
	occultist_bolt_count += 1
	bolt.set("curved_flight", occultist_bolt_count % 3 == 0)
	bolt.set("curve_sign", -1.0 if posmod(occultist_bolt_count + loot_seed, 2) == 0 else 1.0)


# Local obstacle steering rather than always running into the nearest wall.
# This is deliberately lightweight: rooms have hand-editable collision geometry
# but no automatically generated navmesh yet.
static func thorn_pulse_contact(offset: Vector2,airborne: bool) -> bool:
	return not airborne and offset.length_squared()<=THORN_PULSE_RADIUS*THORN_PULSE_RADIUS

static func graveguard_contact(offset: Vector2,axis: Vector2,reach: float) -> bool:
	return offset.length_squared()<=pow(reach+24.0,2.0) and (offset.length_squared()<1.0 or axis.dot(offset.normalized())>=0.42)

func _reset_footwork() -> void:
	footwork_left=0.0
	footwork_sample_left=0.0
	footwork_heading=Vector2.ZERO

# Sample actual body clearance, not just a long center ray. Sideways
# options are bounded: never turn a retreat into a forward charge.
func _safe_footwork_heading(desired: Vector2) -> Vector2:
	if desired.is_zero_approx():
		return Vector2.ZERO
	for angle in [0.0,0.35,-0.35,0.68,-0.68]:
		var direction: Vector2=desired.rotated(angle)
		if not test_move(global_transform,direction*34.0):
			return direction
	if not test_move(global_transform,desired*14.0):
		return desired
	return Vector2.ZERO

func _advance_special_footwork(girl: CharacterBody2D,offset: Vector2,delta: float) -> bool:
	var role: String=FOOTWORK.role_for(warden_role_v352,archetype,is_elite)
	if role.is_empty():
		return false
	var distance: float=offset.length()
	var p: Dictionary=FOOTWORK.profile(role,warning_reach())
	if distance>float(p["limit"]) or not _can_see_player(girl) or (_human_awareness_enabled_v351() and awareness_v351<1.0):
		_reset_footwork()
		return false
	if footwork_left<=0.0:
		if not FOOTWORK.can_start(p,distance,footwork_wait):
			return false
		footwork_serial+=1
		footwork_side=-1.0 if posmod(loot_seed+footwork_serial,2)==0 else 1.0
		footwork_left=float(p["duration"])
		footwork_sample_left=0.0
	footwork_left=maxf(0.0,footwork_left-delta)
	if footwork_left<=0.0:
		footwork_wait=float(p["rest"])
		_reset_footwork()
		return false # Give the ordinary attack policy its full opportunity.
	footwork_sample_left-=delta
	if footwork_sample_left<=0.0:
		footwork_sample_left=0.12
		var yielding: bool=warden_role_v352>0 and not _warden_attack_lane_v357(girl)
		var desired: Vector2=FOOTWORK.heading(offset,footwork_side,p,yielding)
		footwork_heading=_safe_footwork_heading(desired)
		if footwork_heading.is_zero_approx():
			footwork_side=-footwork_side
			footwork_heading=_safe_footwork_heading(FOOTWORK.heading(offset,footwork_side,p,yielding))
		if footwork_heading.is_zero_approx():
			footwork_wait=float(p["rest"])
			_reset_footwork()
			return false
	velocity=footwork_heading*alerted_speed()*float(p["pace"])*0.82
	return true

func _pursuit_heading(desired: Vector2) -> Vector2:
	var origin: Vector2 = global_position + Vector2(0, -20)
	var options: Array[float] = [0.0, 0.40, -0.40, 0.82, -0.82, 1.42, -1.42, 2.2, -2.2]
	var best: Vector2 = Vector2.ZERO
	var best_score: float = -INF
	for angle in options:
		var direction: Vector2 = desired.rotated(angle)
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(origin, origin + direction * 112.0)
		query.collision_mask = 2
		query.exclude = [get_rid()]
		if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			continue
		# The unobstructed direct heading is provably the highest score.
		# Skip the other eight raycasts in the common open-floor case.
		if is_zero_approx(angle):
			return direction
		var score: float = direction.dot(desired) - absf(angle) * 0.075
		if score > best_score:
			best = direction
			best_score = score
	return best

func _can_see_player(girl: CharacterBody2D) -> bool:
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -30), girl.global_position + Vector2(0, -30))
	ray.collision_mask = 2
	ray.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func offers_backstep_counter(player_position: Vector2) -> bool:
	# Telegraph must be nearing completion and the opponent in striking range.
	# Enemies without this method do not accidentally award a counterattack.
	return hp > 0.0 and state == WARN and remaining <= 0.44 and remaining > 0.0 and global_position.distance_to(player_position) < attack_distance + 115.0

func on_parried(perfect: bool) -> void:
	if hp <= 0.0:
		return
	strike_done = true
	state = STAGGER
	remaining = (0.65 if is_elite else 1.15) if perfect else (0.20 if is_elite else 0.42)
	warden_stagger_duration_v361=remaining
	warden_slash_recovery_v355=false
	locked_warden_pattern_v360=""
	stagger_flash = 0.30
	poise_damage = 0.0
	velocity = Vector2.ZERO

func on_hook_yank(destination: Vector2, strength: float) -> void:
	if hp <= 0.0:
		return
	hook_yank_direction = (destination - global_position).normalized()
	hook_yank_speed = strength * (0.46 if is_elite else 1.0)
	hook_yank_left = 0.14 if is_elite else 0.32
	state = STAGGER
	remaining = 0.19 if is_elite else 0.48
	warden_stagger_duration_v361=remaining
	warden_slash_recovery_v355=false
	locked_warden_pattern_v360=""
	poise_damage = 0.0
	stagger_resistance = maxf(stagger_resistance, 0.8)

func apply_frost_slow(seconds: float, speed_factor: float) -> void:
	frost_slow_left = maxf(frost_slow_left, seconds)
	var safe_factor: float = maxf(0.72 if is_elite else 0.40, speed_factor)
	frost_speed_factor = minf(frost_speed_factor, clampf(safe_factor, 0.40, 1.0))

func apply_light_blindness() -> bool:
	if hp<=0.0 or death_in_progress or is_queued_for_deletion() or light_blind_clock>0.0:
		return false
	light_blind_clock=LIGHT_BLIND.TOTAL
	state = REST
	remaining = 0.0
	strike_done = true
	attack_visual_hold = 0.0
	disturbance_left = 0.0
	return true

func apply_elemental_burn(total_damage: float) -> void:
	if hp<=0.0 or death_in_progress or is_queued_for_deletion():
		return
	if elemental_burn==null:
		elemental_burn=ELEMENTAL_BURN.new()
	elemental_burn.call("apply",total_damage*(0.5 if is_elite else 1.0))

func _advance_elemental_burn(delta: float) -> bool:
	if hp<=0.0 or death_in_progress or is_queued_for_deletion():
		elemental_burn=null
		return true
	var damage: float=elemental_burn.call("advance",delta)
	if int(elemental_burn.get("ticks_left"))<=0:
		elemental_burn=null
	return _apply_periodic_damage(damage)

func affliction_health() -> float:
	return hp if hp>0.0 and not death_in_progress and not is_queued_for_deletion() else 0.0

func apply_affliction(kind: String,total: float) -> bool:
	if Engine.is_editor_hint() or affliction_health()<=0.0:
		return false
	if afflictions==null:
		afflictions=AFFLICTIONS.new()
	return bool(afflictions.call("apply",kind,total,0.5 if is_elite else 1.0))

func _apply_periodic_damage(damage: float) -> bool:
	if damage<=0.0 or affliction_health()<=0.0:
		return false
	hp=maxf(0.0,hp-damage)
	if hp<=0.0:
		_begin_enemy_death()
		return true
	return false

func hit(amount: float, poise_multiplier: float = 1.0, environmental_v354: bool = false) -> void:
	if Engine.is_editor_hint() or hp <= 0.0:
		return
	if _human_awareness_enabled_v351() and not environmental_v354:
		awareness_v351 = 1.0
		search_left_v351 = PRESSURE.PURSUIT_MEMORY
		var attacker_v351: Node2D = get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
		last_seen_v351 = attacker_v351.global_position if attacker_v351 != null and _visible_point_v351(attacker_v351.global_position) else global_position
	# A whiffed enemy attack creates a real punish window: not just UI decoration.
	var applied_damage: float = amount * (1.16 if state == RECOVER else 1.0)
	if archetype=="graveguard" and state==WARN:
		var attacker: Node2D=get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
		if attacker!=null and last_target.dot((attacker.global_position-global_position).normalized())>0.42:
			applied_damage*=0.70
	hp = maxf(0.0, hp - applied_damage)
	stagger_flash = 0.22
	hit_number_time = 0.64
	recent_hit = roundi(applied_damage)
	# The sprite and its collider travel together; obstacles are respected.
	# Elites resist displacement. This is not extra hit damage.
	var source: Node2D = get_tree().get_first_node_in_group("ghost_girl_player") as Node2D if not environmental_v354 else null
	var away: Vector2 = global_position - source.global_position if source != null else -last_target
	contact_push_velocity = away.normalized() * clampf(applied_damage * 2.4, 26.0, 90.0) * (0.40 if is_elite else 1.0)
	contact_push_left = 0.12
	HIT_EFFECT_SCRIPT.spawn(self, Vector2(0, -36), away, 0.75 + applied_damage / 70.0, Color("f6b6a2"))
	PHYSICAL_FEEL.burst(get_tree().current_scene, global_position + Vector2(0, -30), "flesh", 0.70 if is_elite else 0.54, -last_target, loot_seed + recent_hit)
	poise_damage += applied_damage * poise_multiplier
	if hp <= 0.0:
		_begin_enemy_death()
	elif stagger_resistance <= 0.0 and poise_damage >= (72.0 if is_elite else (26.0 if archetype == "mourner" else (43.0 if archetype in ["warder", "blade_hunter"] else (35.0 if archetype == "occultist" else 55.0)))):
		# Heavy hits or repeated deliberate strikes break balance. One light
		# strike does not permanently interrupt an armored enemy's attack.
		state = STAGGER
		remaining = 0.32 if archetype == "mourner" else 0.25
		warden_stagger_duration_v361=remaining
		warden_slash_recovery_v355=false
		locked_warden_pattern_v360=""
		poise_damage = 0.0
		stagger_resistance = 1.3
		PHYSICAL_FEEL.burst(get_tree().current_scene, global_position + Vector2(0.0, -35.0), "poise", 0.90 if is_elite else 0.73, -last_target, loot_seed + recent_hit)
		# An audible metal break on warder poise loss, not an invented parry success.
		if archetype == "warder":
			COMBAT_JUICE.play(get_tree().current_scene, global_position, "parry", -15.0)

func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		var root: Node=get_tree().current_scene
		if root!=null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD")):
			if illustrated_body != null and illustrated_body.is_playing():
				illustrated_pause_v284 = true
				illustrated_body.pause()
			return
	if illustrated_pause_v284:
		illustrated_pause_v284 = false
		illustrated_body.play()
	scene_time += delta
	var heading := _body_facing()
	if absf(heading.x) > 0.12:
		world_hunter_flip = heading.x < 0.0
	if not Engine.is_editor_hint():
		preload("res://scripts/combat/status_veil.gd").sync(self,AFFLICTIONS.visual_flags(afflictions,affliction_health()>0.0,{"burning":elemental_burn!=null and not death_in_progress,"staggered":state==STAGGER and not death_in_progress}),94.0,28.0)
	_update_enemy_animation()
	if illustrated_body != null and ceiling_ambush_v353:
		illustrated_body.position.y = -55.0 - 104.0 * (clampf(drop_left_v353 / 0.52,0.0,1.0) if drop_left_v353 >= 0.0 else 1.0) if hanging_v353 else -55.0
	queue_redraw()


func _illustrated_enemy() -> bool:
	return illustrated_body != null and illustrated_body.visible and illustrated_body.sprite_frames != null


const ANIMATION_SAFE = preload("res://scripts/animation/animation_fallback.gd")

# Do not show an attack in place of its warning or recovery. If a
# combat-state clip is absent, use neutral art; AI clocks remain authoritative.
static func illustrated_clip(frames: SpriteFrames, desired: String) -> String:
	# A dead enemy must never resume living idle animation as a fallback.
	if desired == "death":
		return desired if ANIMATION_SAFE.valid(frames,desired) else ""
	return ANIMATION_SAFE.first_valid(frames,[desired,"idle"])

func _update_enemy_animation(force: bool = false) -> void:
	# Runs in the editor as well, so placed enemies have an editable art preview.
	if illustrated_body == null:
		return
	if warden_role_v352 > 0 and WARDEN_ART_V352.texture(warden_role_v352) != null:
		illustrated_body.visible = false
		return
	var wants_art: bool = catacomb_look == "none" and archetype in ["blade_hunter", "occultist"]
	if not wants_art:
		illustrated_body.visible = false
		configured_sprite_archetype = ""
		return
	illustrated_body.visible = true
	if configured_sprite_archetype != archetype:
		illustrated_body.sprite_frames = BLADE_HUNTER_FRAMES if archetype == "blade_hunter" else OCCULTIST_FRAMES
		configured_sprite_archetype = archetype
		force = true
	var desired: String = "idle"
	if death_in_progress:
		desired = "death"
	elif state == STAGGER:
		desired = "hit"
	elif state in [WARN, FEINT]:
		desired = "windup"
	elif state == LUNGE or attack_visual_hold > 0.0:
		desired = "attack"
	elif state == RECOVER:
		desired = "recover"
	elif GROUNDED_VISUAL.moving(visual_ground_speed):
		desired = "walk"
	var resolved: String = illustrated_clip(illustrated_body.sprite_frames,desired)
	ANIMATION_SAFE.warn_once(illustrated_body.sprite_frames,desired,resolved)
	if resolved.is_empty():
		illustrated_body.visible=false
		illustrated_body.stop()
		return # Existing procedural silhouette remains visible.
	if force or illustrated_body.animation != resolved:
		illustrated_body.play(resolved)
		illustrated_body.frame = 0
	illustrated_body.speed_scale = GROUNDED_VISUAL.walk_rate(visual_ground_speed, 120.0) if resolved == "walk" else 1.0
	if not Engine.is_editor_hint() and resolved==desired:
		match desired:
			"windup":
				_sample_illustrated_frame(desired, 1.0 - remaining / maxf(active_warning_duration, 0.01))
			"attack":
				var progress := 1.0 - remaining / BLADE_LUNGE_DURATION if state == LUNGE else 1.0 - attack_visual_hold / CAST_POSE_DURATION
				_sample_illustrated_frame(desired, progress)
			"hit":
				_sample_illustrated_frame(desired, 1.0 - remaining / maxf(warden_stagger_duration_v361, 0.01))

	if not death_in_progress:
		# The artwork faces slightly left; mirror to track a target on the right.
		var heading := _body_facing()
		if absf(heading.x) > 0.12:
			illustrated_body.flip_h = heading.x > 0.0
		illustrated_body.modulate = Color(1.0, 0.82, 0.82) if stagger_flash > 0.0 else (Color(0.63, 0.83, 1.0) if frost_slow_left > 0.0 else Color.WHITE)
	if Engine.is_editor_hint():
		illustrated_body.stop()
		illustrated_body.frame = 0


func _sample_illustrated_frame(clip_name: String, progress: float) -> void:
	var clip := illustrated_body.sprite_frames
	if str(illustrated_body.animation)!=clip_name or not ANIMATION_SAFE.valid(clip,clip_name):
		return
	var count := clip.get_frame_count(clip_name)
	var duration := 0.0
	for index in range(count):
		duration += clip.get_frame_duration(clip_name, index)
	var elapsed := clampf(progress, 0.0, 0.99999) * duration
	illustrated_body.pause()
	for index in range(count):
		var length := clip.get_frame_duration(clip_name, index)
		if elapsed < length:
			illustrated_body.set_frame_and_progress(index, elapsed / length)
			return
		elapsed -= length

func _body_facing() -> Vector2:
	if state in [REST, PURSUE] and velocity.length_squared() > 260.0:
		return velocity.normalized()
	return last_target

func _catacomb_attack_progress() -> float:
	if state == LUNGE:
		var duration := BELL_LUNGE_DURATION if archetype == "bell_keeper" else BLADE_LUNGE_DURATION
		return 0.875 * (1.0 - remaining / duration)
	if archetype == "bell_keeper":
		return 1.0
	return 1.0 - attack_visual_hold / DUNGEON_ART.ATTACK_HOLD

func _begin_enemy_death() -> void:
	if death_in_progress:
		return
	var root: Node = get_tree().current_scene
	if root!=null and root.has_method("record_character_defeat"):
		root.call("record_character_defeat",self,is_elite)
	if kingdom_guardian_v350 > 0 and root != null and root.has_method("record_kingdom_guardian_v350"):
		root.call("record_kingdom_guardian_v350", self)
	if foundry_guardian_v340 and root != null and root.has_method("record_foundry_guardian_v340"):
		root.call("record_foundry_guardian_v340", self)
	if root != null:
		var death_flash: Node2D = Node2D.new()
		death_flash.set_script(DEATH_FX)
		death_flash.set("kind", "hunter")
		death_flash.set("seed_value", loot_seed)
		death_flash.set("elite", is_elite)
		death_flash.set("ink", Color("d5aaa5") if archetype in ["mourner", "warder", "blade_hunter"] else Color("b6a1d8"))
		death_flash.set("accent", Color("f7ddd4") if archetype in ["mourner", "warder", "blade_hunter"] else Color("e9dfff"))
		root.add_child(death_flash)
		death_flash.global_position = global_position
	var animated_corpse := false
	if (_human_corpse_enabled_v351() or catacomb_look != "none") and root != null and root.has_method("track_room_effect"):
		var corpse: CharacterBody2D = preload("res://scripts/world/human_corpse_v351.gd").new()
		if warden_role_v352 > 0:
			corpse.corpse_art = WARDEN_ART_V352.crop(last_target,warden_role_v352)
			corpse.death_atlas_v355 = WARDEN_ART_V352.action_texture("death",warden_role_v352)
			corpse.death_facing_v355 = last_target
			if corpse.corpse_art==null and _illustrated_enemy():
				corpse.corpse_art=illustrated_body.sprite_frames.get_frame_texture(illustrated_body.animation,illustrated_body.frame)
		elif catacomb_look != "none":
			corpse.corpse_art = DUNGEON_ART.crop(catacomb_look, last_target)
			corpse.death_atlas_v355 = DUNGEON_ART.sheet(catacomb_look, "death")
			corpse.death_facing_v355 = last_target
		elif archetype == "confessor":
			corpse.death_atlas_v355 = CONFESSOR_FALL
			corpse.death_facing_v355 = last_target
			corpse.side_view_death = true
			corpse.death_flip = world_hunter_flip
		elif _illustrated_enemy():
			corpse.corpse_art = illustrated_body.sprite_frames.get_frame_texture(illustrated_body.animation, illustrated_body.frame)
		animated_corpse = corpse.death_atlas_v355 != null
		root.add_child(corpse)
		corpse.global_position = global_position
		root.call("track_room_effect", corpse)
		var stain: Node2D = preload("res://scripts/world/blood_evidence_v352.gd").new()
		root.add_child(stain)
		stain.global_position = global_position
		stain.set("trail_id", corpse.get_instance_id())
		stain.set("sequence", 0)
		root.call("track_room_effect", stain)
	# Physical bodies leave a low, muted puddle; spectral foes leave dark ichor.
	PHYSICAL_FEEL.pool(get_parent(), global_position, loot_seed, 1.43 if is_elite else 0.92, Color("342039") if archetype == "occultist" else Color("491e2b"))
	PHYSICAL_FEEL.burst(get_parent(), global_position + Vector2(0, -16), "flesh", 1.1 if is_elite else 0.75, last_target, loot_seed)
	# Enemies no longer print equipment every kill. Placed chests and quest
	# pickups are deliberately unaffected by this roll.
	var drop_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	drop_rng.seed = absi(loot_seed) + 51979 + absi(str(name).hash())
	if not foundry_guardian_v340 and kingdom_guardian_v350 == 0 and root != null and loot_template != null and root.has_method("spawn_world_loot") and drop_rng.randf() < (0.42 if is_elite else 0.14):
		root.call("spawn_world_loot", loot_template, loot_seed + drop_rng.randi_range(1, 99999), "random", global_position)
	if animated_corpse or warden_role_v352 > 0 or illustrated_body == null or not (archetype in ["blade_hunter", "occultist"]):
		hide()
		queue_free()
		return
	death_in_progress = true
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	set_physics_process(false)
	if illustrated_clip(illustrated_body.sprite_frames,"death").is_empty():
		# Existing death burst/corpse handling has already run; do not show
		# a standing procedural fallback during the terminal fade.
		hide()
		queue_free()
		return
	_update_enemy_animation(true)
	var fade: Tween = create_tween()
	fade.tween_interval(0.86)
	fade.tween_property(illustrated_body, "modulate:a", 0.0, 0.22)
	fade.tween_callback(queue_free)

func _draw() -> void:
	if hanging_v353:
		draw_circle(Vector2.ZERO, 23.0, Color(0,0,0,0.25))
		if drop_left_v353 >= 0.0:
			draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 28, Color(0.9,0.65,0.40,0.65), 2.0, true)
		return
	if _human_awareness_enabled_v351() and hp > 0.0 and awareness_v351 > 0.08:
		var color: Color = Color("df6359") if awareness_v351 >= 1.0 else Color("e2be59")
		draw_line(Vector2(0,-132),Vector2(0,-121),Color("201921"),6.0,true)
		draw_line(Vector2(0,-132),Vector2(0,-121),color,3.0,true)
		draw_circle(Vector2(0,-116),2.0,color)
	LIGHT_BLIND.draw_marker(self,Vector2(0,-104),light_blind_clock)
	# Legacy silhouettes remain only for mourner/warder/bell_keeper.
	# New AnimatedSprite2D frames replace them for blade_hunter and occultist.
	draw_circle(Vector2(0, 11), 18.0, Color(0, 0, 0, 0.20))
	if warden_role_v352 > 0 and WARDEN_ART_V352.texture(warden_role_v352) != null:
		var defensive: bool = state in [WARDEN_TACTICS_V352.GUARD, WARDEN_TACTICS_V352.PARRY, WARN]
		var region: Rect2 = WARDEN_ART_V352.pose(_body_facing(), GROUNDED_VISUAL.moving(visual_ground_speed), defensive, visual_walk_time if GROUNDED_VISUAL.moving(visual_ground_speed) else scene_time)
		var tint: Color = Color("e6c6b7") if stagger_flash > 0.0 else Color.WHITE
		var atlas: Texture2D = WARDEN_ART_V352.texture(warden_role_v352)
		var action: String = ""
		var action_frame: float = 0.0
		if state == WARN:
			action="guard" if locked_warden_pattern_v360==WARDEN_PATTERNS_V360.BASH else "slash"
			action_frame=WARDEN_ART_V352.phase_position(1.0-remaining/maxf(0.05,active_warning_duration),0,3)
		elif state == LUNGE:
			action = "slash"
			action_frame = WARDEN_ART_V352.phase_position(1.0 - remaining / BLADE_LUNGE_DURATION, 4, 5)
		elif state == RECOVER and warden_slash_recovery_v355:
			action="guard" if locked_warden_pattern_v360==WARDEN_PATTERNS_V360.BASH else "slash"
			var duration: float=maxf(0.05,warden_recovery_duration_v360)
			if not locked_warden_pattern_v360.is_empty() and attack_visual_hold > 0.0:
				action_frame = WARDEN_ART_V352.phase_position(1.0 - attack_visual_hold / 0.18, 4, 5)
			else:
				var settle: float = minf(0.18, duration * 0.5) if not locked_warden_pattern_v360.is_empty() else 0.0
				action_frame = WARDEN_ART_V352.phase_position(1.0 - remaining / maxf(0.05, duration - settle), 6, 7)
		elif state == WARDEN_TACTICS_V352.EVADE:
			action = "evade"
			action_frame = WARDEN_ART_V352.phase_position(1.0-remaining/0.32,0,7)
		elif state in [WARDEN_TACTICS_V352.GUARD,WARDEN_TACTICS_V352.PARRY]:
			action = "guard"
			action_frame=WARDEN_ART_V352.defense_position(warden_defense_age_v352,0.56 if state==WARDEN_TACTICS_V352.PARRY else 0.70)
		elif state == STAGGER:
			action = "hit"
			action_frame=WARDEN_ART_V352.phase_position(1.0-remaining/maxf(0.05,warden_stagger_duration_v361),0,7)
		elif GROUNDED_VISUAL.moving(visual_ground_speed):
			action = "walk"
			action_frame = fposmod(visual_walk_time * 9.0, 8.0)
		else:
			action = "idle"
			action_frame = fposmod(scene_time * 5.0, 8.0)
		if not action.is_empty():
			var painted: Texture2D = WARDEN_ART_V352.action_texture(action,warden_role_v352)
			if painted != null:
				atlas = painted
				region = WARDEN_ART_V352.action_region(_body_facing(), floori(action_frame))
		# Bundled poses share a foot anchor separate from the optional art packs.
		var bundled_anchor: bool = atlas.resource_path.begins_with(WARDEN_ART_V352.PIKE_ROOT) or atlas.resource_path.contains("/bundled_")
		var top: float = -113.0 if bundled_anchor else -124.0
		draw_texture_rect_region(WARDEN_ART_V352.texture_at_position(atlas, action_frame), Rect2(-65, top, 130, 130), region, tint, false, true)
		if state==WARDEN_TACTICS_V352.PARRY and warden_defense_age_v352>=0.16 and warden_defense_age_v352<=0.38:
			draw_arc(Vector2(0,-29),32.0,-0.6,2.4,22,Color("d7c6a0"),2.0,true)
	elif catacomb_look != "none" and _draw_catacomb_enemy():
		pass
	elif WORLD_HUNTER_ART.has(archetype):
		_draw_world_hunter(_world_hunter_atlas())
	elif archetype=="graveguard":
		var pose := _legacy_body_pose()
		var tint: Color = Color("e6c6b7") if stagger_flash>0.0 else Color.WHITE
		if frost_slow_left>0.0 and stagger_flash<=0.0:
			tint=Color(0.63,0.83,1.0)
		draw_set_transform(Vector2(pose.x, 3.0), pose.y, Vector2(1.0, pose.z))
		draw_texture_rect(GRAVEGUARD_ART, Rect2(-48, -107, 96, 109), false, tint)
		draw_set_transform(Vector2.ZERO)
		if thorn_sentinel:
			draw_arc(Vector2(0,-95),24.0,PI,TAU,24,Color("e5c4a0") if hp<=maximum_health*0.5 else Color("c6a9d8"),2.0,true)
			for i in range(5):
				var angle: float=PI+float(i)*PI/4.0
				var p: Vector2=Vector2(0,-95)+Vector2.from_angle(angle)*24.0
				draw_line(p,p+Vector2.from_angle(angle)*7.0,Color("c6a9d8"),1.8,true)
	elif not _illustrated_enemy():
		var gray: Color = Color("a1a0a4") if archetype == "mourner" else (Color("8c7a76") if archetype == "blade_hunter" else (Color("706b80") if archetype == "occultist" else Color("77767d")))
		if stagger_flash > 0.0:
			gray = Color("dbc6bb")
		elif frost_slow_left>0.0:
			gray=Color("acd9f3")
		var pose := _legacy_body_pose()
		draw_set_transform(Vector2(pose.x, 0.0), pose.y, Vector2(1.0, pose.z))
		var sway := sin(scene_time * 2.6) * 2.3
		var cloth_drag := sin(scene_time * 7.5) * clampf(velocity.length() / 90.0, 0.0, 1.0) * 5.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(-25 + cloth_drag, 0), Vector2(-30, -25), Vector2(-17, -57),
			Vector2(18, -57), Vector2(30, -24), Vector2(25 + cloth_drag, 0),
			Vector2(10, -6), Vector2(cloth_drag, 4), Vector2(-10, -6)
		]), Color(gray.r * 0.55, gray.g * 0.53, gray.b * 0.59, 0.96))
		var head := Vector2(last_target.x * 2.2, -51 + sway)
		draw_circle(head, 19.0 if archetype == "mourner" else 24.0, gray)
		draw_circle(head + Vector2(-7, -3), 3.2, Color("29181b"))
		draw_circle(head + Vector2(7, -3), 3.2, Color("29181b"))
		if archetype == "bell_keeper":
			draw_arc(head + Vector2(0, -24), 26.0, 0.12, PI - 0.12, 22, Color("c2a48e"), 2.4, true)
			draw_circle(head + Vector2(0, -29), 6.0, Color("cfab81"))
		if archetype in ["warder", "bell_keeper", "blade_hunter"]:
			var shoulder := Vector2(19.0, -49.0)
			var angle := 0.0
			if state == WARN or state == FEINT:
				angle = -0.75 * smoothstep(0.0, 1.0, 1.0 - remaining / maxf(active_warning_duration, 0.01))
			elif state == LUNGE:
				angle = lerpf(-0.75, 0.68, 1.0 - smoothstep(0.0, 0.32, remaining))
			elif attack_visual_hold > 0.0:
				angle = lerpf(-0.75, 0.68, 1.0 - smoothstep(0.0, DUNGEON_ART.ATTACK_HOLD, attack_visual_hold))
			elif state == RECOVER:
				angle = 0.68 * smoothstep(0.0, 0.85, remaining)
			var tip := shoulder + Vector2(28.0, 46.0).rotated(angle)
			draw_line(shoulder, tip, Color("9b8b80"), 6.0, true)
			draw_line(tip - Vector2(13.0, 6.0).rotated(angle), tip + Vector2(8.0, -6.0).rotated(angle), Color("c6b5a4"), 4.0, true)
		elif archetype == "occultist":
			draw_arc(head + Vector2(0, 9), 18.0, 0.0, TAU, 22, Color("b08a99"), 2.0, true)
		draw_set_transform(Vector2.ZERO)
	if hit_number_time>0.0:
		var ink: Color = Color("e3cebb", hit_number_time)
		draw_string(ThemeDB.fallback_font, Vector2(-26.0, -116.0 - (0.64 - hit_number_time) * 30.0), str(recent_hit), HORIZONTAL_ALIGNMENT_CENTER, 52.0, 16, ink)
	if hp < maximum_health:
		draw_rect(Rect2(-26, -96, 52, 5), Color("1a1217"), true)
		draw_rect(Rect2(-25, -95, 50.0 * hp / maximum_health, 3), Color("9d6569"), true)
	if state == RECOVER and strike_ribbon_left <= 0.0:
		ATTACK_RIBBON.wave(self, Vector2(0, 10), 26.0, 8.0, Color("c9b8a1", 0.28))
		if opening_left > 0.0:
			var exposure := minf(1.0, opening_left / 0.3)
			ATTACK_RIBBON.warning_sweep(self, Vector2(0, -58), -PI * 0.5, 21.0, 1.04, exposure, Color("eed2a2", 0.48))
	if is_elite and hp > 0.0:
		ATTACK_RIBBON.wave(self, Vector2(0, 11), 38.0, 7.0, Color("c780a9", 0.33))

	if state == FEINT:
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, last_target.angle(), 48.0, 0.84, 0.58, Color("a99fd7", 0.47))
	elif state == WARN:
		_draw_attack_tell(1.0 - remaining / maxf(active_warning_duration, 0.05))
	elif strike_ribbon_left > 0.0 and state in [LUNGE, RECOVER]:
		_draw_attack_ribbon(1.0 - strike_ribbon_left / STRIKE_RIBBON_DURATION)

func _draw_attack_tell(progress: float) -> void:
	var ink := Color("e6a18a", 0.61)
	var profile: Dictionary = WARDEN_PATTERNS_V360.profile(locked_warden_pattern_v360)
	if locked_warden_pattern_v360 == WARDEN_PATTERNS_V360.THRUST:
		ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, last_target, profile["reach"], profile["width"], progress, ink)
	elif not profile.is_empty():
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, last_target.angle(), profile["reach"], profile["half"], progress, ink)
	elif archetype == "confessor":
		ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, last_target, CONFESSOR_REACH, CONFESSOR_HALF_WIDTH, progress, Color("cdb293", 0.69))
	elif archetype == "shroud_weaver":
		ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, last_target, WEAVER_REACH, WEAVER_HALF_WIDTH, progress, Color("bfb2cf", 0.66))
	elif archetype == "kneeling_reliquary":
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, 0.0, RELIQUARY_RADIUS, PI, progress, Color("c4b397", 0.70))
	elif archetype == "wax_bailiff":
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, last_target.angle(), BAILIFF_REACH, BAILIFF_HALF_ANGLE, progress, Color("e6ad78", 0.68))
	elif thorn_sentinel and thorn_line:
		ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, last_target, THORN_LINE_REACH, THORN_LINE_HALF, progress, Color("c499d9", 0.62))
	elif thorn_sentinel and thorn_pulse:
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, 0.0, THORN_PULSE_RADIUS, PI, progress, Color("c499d9", 0.62))
	elif archetype == "occultist":
		ATTACK_RIBBON.warning_lane(self, Vector2(0, -30), last_target, 310.0, 14.0, progress, Color("c4a0e5", 0.62))
	elif archetype in ["bell_keeper", "blade_hunter"]:
		var reach := PRESSURE.lunge(move_speed, archetype == "bell_keeper") * (BELL_LUNGE_DURATION if archetype == "bell_keeper" else BLADE_LUNGE_DURATION)
		reach += 76.0 if archetype == "bell_keeper" else 63.0
		ATTACK_RIBBON.warning_lane(self, Vector2.ZERO, last_target, reach, 24.0, progress, ink)
	else:
		var half := PI if archetype == "warder" else acos(0.42) if archetype == "graveguard" else acos(0.15)
		var reach := attack_distance + (24.0 if archetype == "graveguard" else 42.0 if archetype == "warder" else 27.0)
		ATTACK_RIBBON.warning_sweep(self, Vector2.ZERO, last_target.angle(), reach, half, progress, ink)

func _draw_attack_ribbon(progress: float) -> void:
	if archetype == "occultist" and locked_warden_pattern_v360.is_empty():
		return
	var angle := last_target.angle()
	var at := Vector2(0, -27)
	var ink := Color("efb992") if archetype in ["bell_keeper", "warder"] else Color("ebc6b2")
	if locked_warden_pattern_v360 == WARDEN_PATTERNS_V360.PULSE or (thorn_sentinel and thorn_pulse):
		ATTACK_RIBBON.wave(self, Vector2.ZERO, lerpf(28.0, 130.0, progress), 12.0, Color(ink, (1.0 - progress) * 0.55))
	elif archetype in ["confessor", "shroud_weaver"]:
		ATTACK_RIBBON.strike(self, at, angle, 116.0, 0.30, progress, Color("cdb293"))
	elif archetype == "kneeling_reliquary":
		ATTACK_RIBBON.wave(self, Vector2.ZERO, lerpf(29.0, RELIQUARY_RADIUS - 12.0, progress), 12.0, Color("e2cab0", (1.0 - progress) * 0.68))
	elif archetype == "wax_bailiff":
		ATTACK_RIBBON.strike(self, at, angle, 99.0, BAILIFF_HALF_ANGLE, progress, Color("efb992"))
	elif locked_warden_pattern_v360 == WARDEN_PATTERNS_V360.THRUST or (thorn_sentinel and thorn_line):
		ATTACK_RIBBON.strike(self, at, angle, 106.0, 0.23, progress, ink)
	else:
		var reach := 91.0 if archetype == "bell_keeper" or warden_role_v352 == 3 else 69.0
		ATTACK_RIBBON.strike(self, at, angle, reach, 0.94, progress, ink)

# Aim at the illustrated body, not the much lower movement/feet collider.
func spell_aim_point() -> Vector2:
	return $SpellHurtbox/Body.global_position if has_node("SpellHurtbox/Body") else global_position + Vector2(0, -27)

func _world_hunter_atlas() -> Texture2D:
	if archetype == "bell_keeper" and BELL_KEEPER_ART.has(bell_keeper_look):
		return BELL_KEEPER_ART[bell_keeper_look]
	return WORLD_HUNTER_ART[archetype]

func _draw_world_hunter(atlas: Texture2D) -> void:
	var pose := _world_hunter_frame(roundi(atlas.get_width() / 256.0))
	var action_frame := _world_hunter_action_frame()
	var action_atlas: Texture2D = WORLD_HUNTER_ACTIONS.get(archetype if archetype == "confessor" else bell_keeper_look)
	if action_atlas != null and action_frame.x >= 0:
		atlas = action_atlas
		pose = action_frame
	var tint := Color("e6c6b7") if stagger_flash > 0.0 else Color.WHITE
	if frost_slow_left > 0.0:
		tint *= Color(0.65, 0.81, 1.0)
	var scale := Vector2(-1.0 if world_hunter_flip else 1.0, 1.0)
	var recoil := clampf(remaining / maxf(warden_stagger_duration_v361, 0.01), 0.0, 1.0) if state == STAGGER else 0.0
	draw_set_transform(-last_target * recoil * 5.0, -last_target.x * recoil * 0.115, scale)
	draw_texture_rect_region(atlas, Rect2(-72.0, -125.0, 144.0, 144.0), Rect2(Vector2(pose) * 256.0, Vector2(256.0, 256.0)), tint, false, true)
	draw_set_transform(Vector2.ZERO)

func _world_hunter_action_frame() -> Vector2i:
	if state == WARN or state == FEINT:
		var progress := 1.0 - remaining / maxf(active_warning_duration, 0.01)
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, 7), 0)
	if state == LUNGE and attack_visual_hold <= 0.0:
		var progress := 1.0 - remaining / BELL_LUNGE_DURATION
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, 2), 1)
	if attack_visual_hold > 0.0 and state in [LUNGE, RECOVER]:
		var progress := 1.0 - attack_visual_hold / DUNGEON_ART.ATTACK_HOLD
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 3, 7), 1)
	if state == RECOVER:
		var duration := active_recovery_duration
		var progress := 1.0 - remaining / maxf(0.05, duration - DUNGEON_ART.ATTACK_HOLD)
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, 7), 2)
	if state == STAGGER and archetype == "confessor":
		var progress := 1.0 - remaining / maxf(warden_stagger_duration_v361, 0.01)
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, 7), 3)
	return Vector2i(-1, -1)

func _world_hunter_frame(columns: int = 8) -> Vector2i:
	var split := columns >> 1
	if state == WARN or state == FEINT:
		var progress := 1.0 - remaining / maxf(active_warning_duration, 0.01)
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, columns - 1), 2)
	if state == LUNGE:
		var progress := 1.0 - remaining / BELL_LUNGE_DURATION
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, split - 1), 3)
	if attack_visual_hold > 0.0 and state == RECOVER:
		var progress := 1.0 - attack_visual_hold / DUNGEON_ART.ATTACK_HOLD
		return Vector2i(WARDEN_ART_V352.phase_frame(progress, 0, split - 1), 3)
	if state == RECOVER:
		var recovery: float = maxf(0.05, active_recovery_duration)
		return Vector2i(WARDEN_ART_V352.phase_frame(1.0 - remaining / recovery, split, columns - 1), 3)
	if state == STAGGER:
		return Vector2i(split - 1, 3)
	if GROUNDED_VISUAL.moving(visual_ground_speed):
		var cadence: float = {"mourner": 11.0, "warder": 9.0, "bell_keeper": 12.0, "confessor": 8.0, "shroud_weaver": 10.0, "wax_bailiff": 8.0, "kneeling_reliquary": 7.0}[archetype]
		return Vector2i(posmod(floori(visual_walk_time * cadence * columns / 8.0), columns), 1)
	return Vector2i(posmod(floori(scene_time * 7.0 * columns / 8.0), columns), 0)

func _legacy_body_pose() -> Vector3:
	var pace := clampf(velocity.length() / 120.0, 0.0, 1.0)
	var step := sin(scene_time * 13.0) * pace
	var tell := smoothstep(0.0, 1.0, 1.0 - remaining / maxf(active_warning_duration, 0.01)) if state == WARN or state == FEINT else 0.0
	var recoil := clampf(stagger_flash / 0.22, 0.0, 1.0)
	var followthrough := smoothstep(0.0, 0.18, attack_visual_hold) if archetype == "graveguard" or archetype == "warder" else 0.0
	var lean := last_target.x * (pace * 0.045 - tell * 0.09 + followthrough * 0.14 - recoil * 0.09)
	return Vector3(step * 2.5 + last_target.x * followthrough * 6.0, lean, 1.0 - absf(step) * 0.032 - tell * 0.06 - recoil * 0.045)

func _draw_catacomb_enemy() -> bool:
	var action: String = "idle"
	var frame_index: float = fposmod(scene_time * 5.0, 8.0)
	if state == STAGGER:
		action = "hit"
		frame_index = WARDEN_ART_V352.phase_position(1.0 - remaining / maxf(warden_stagger_duration_v361, 0.01), 0, 7)
	elif state == WARN or state == FEINT:
		action = "windup"
		frame_index = WARDEN_ART_V352.phase_position(1.0 - remaining / maxf(active_warning_duration, 0.01), 0, 7)
	elif attack_visual_hold > 0.0 or state == LUNGE:
		action = "attack"
		frame_index = WARDEN_ART_V352.phase_position(_catacomb_attack_progress(), 0, 7)
	elif state == RECOVER:
		action = "recover"
		var recovery: float = maxf(0.05, active_recovery_duration)
		frame_index = WARDEN_ART_V352.phase_position(1.0 - remaining / recovery, 0, 7)
	elif GROUNDED_VISUAL.moving(visual_ground_speed):
		action = "walk"
		frame_index = DUNGEON_ART.walk_position(catacomb_look, visual_walk_time)
	var texture: Texture2D = DUNGEON_ART.sheet(catacomb_look, action)
	if texture==null:
		texture=DUNGEON_ART.sheet(catacomb_look,"idle")
		frame_index=0.0
	if texture == null:
		return false
	var tint: Color = Color("e6c6b7") if stagger_flash > 0.0 else Color.WHITE
	if frost_slow_left > 0.0:
		tint = tint * Color(0.65, 0.81, 1.0)
	var region: Rect2 = WARDEN_ART_V352.action_region(_body_facing(), floori(frame_index))
	draw_texture_rect_region(WARDEN_ART_V352.texture_at_position(texture, frame_index), Rect2(-65, -113, 130, 130), region, tint, false, true)
	return true

func _human_awareness_enabled_v351() -> bool:
	# All hunters use directional acquisition, not the former radial fallback.
	return true

func _human_corpse_enabled_v351() -> bool:
	# Keep existing corpse/art eligibility independent from visual awareness.
	return warden_role_v352 > 0 or (not is_elite and archetype in ["blade_hunter","occultist","warder","bell_keeper","confessor","shroud_weaver","wax_bailiff","kneeling_reliquary"])

func sneak_attack_eligible() -> bool:
	var protected_enemy: bool = is_elite or warden_role_v352 > 0 or last_warden_v360 or thorn_sentinel or foundry_guardian_v340 or kingdom_guardian_v350 > 0 or archetype in ["graveguard", "grave_executioner", "wax_bailiff", "kneeling_reliquary"]
	return affliction_health() > 0.0 and not hanging_v353 and AWARENESS_V351.can_execute(awareness_v351, maximum_health, protected_enemy, state == REST)

func _visible_point_v351(point: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, point, 2, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func receive_suspicion_v351(point: Vector2) -> void:
	if hp <= 0.0 or hanging_v353 or not _human_awareness_enabled_v351() or awareness_v351 >= 1.0:
		return
	awareness_v351 = maxf(awareness_v351, 0.38)
	last_seen_v351 = point
	search_left_v351 = 7.0

func _advance_awareness_v351(girl: CharacterBody2D, delta: float) -> bool:
	heal_react_v351 = maxf(0.0, heal_react_v351 - delta)
	var offset: Vector2 = girl.global_position - global_position
	var distance: float = offset.length()
	var exposure: float=DARKNESS_V366.player_exposure(self,girl)
	var sight_reach: float=DARKNESS_V366.detection_reach(notice_range,exposure)
	# Use the actual displayed body facing, including patrol movement and
	# committed attack poses, rather than a stale or player-facing vector.
	awareness_facing_v351 = _body_facing().normalized()
	var dot: float = awareness_facing_v351.dot(offset.normalized()) if distance > 0.1 else 1.0
	var visible_player: bool = AWARENESS_V351.sight_sector(distance, sight_reach, dot) > 0 and _can_see_player(girl)
	var gain: float = AWARENESS_V351.sight_gain(distance, sight_reach, dot, bool(girl.get("sneaking_v351"))) * DARKNESS_V366.sight_strength(exposure, distance) if visible_player else 0.0
	if awareness_v351 >= 1.0 and visible_player:
		last_seen_v351 = girl.global_position
		search_left_v351 = PRESSURE.PURSUIT_MEMORY
		awareness_facing_v351 = offset.normalized()
	elif gain > 0.0:
		awareness_v351 = minf(1.0, awareness_v351 + gain * delta)
		last_seen_v351 = girl.global_position
		search_left_v351 = PRESSURE.PURSUIT_MEMORY if awareness_v351 >= 1.0 else 5.0
	else:
		search_left_v351 = PRESSURE.memory_left(search_left_v351, false, delta)
		if search_left_v351 <= 0.0:
			awareness_v351 = minf(0.55, maxf(0.0, awareness_v351 - delta * 0.22))
			warden_alert_sent_v360 = false
	scan_left_v351 -= delta
	if scan_left_v351 <= 0.0:
		scan_left_v351 = 0.28
		if awareness_v351 < 1.0 and gain <= 0.0:
			# Quiet crouch movement never gives a rear proximity alert.
			var noise_range: float = 0.0 if bool(girl.get("sneaking_v351")) else 125.0
			if trail_id_v353 < 0 and girl.velocity.length() > 15.0 and distance < noise_range and _visible_point_v351(girl.global_position):
				receive_suspicion_v351(girl.global_position)
			if investigate_pause_v354 <= 0.0 and (trail_id_v353 < 0 or global_position.distance_to(last_seen_v351) <= 42.0 or search_left_v351 <= 0.0):
				_inspect_blood_v353()
			for body in get_tree().get_nodes_in_group("human_corpse_v351"):
				if not is_instance_valid(body) or body.is_queued_for_deletion() or global_position.distance_to(body.global_position) > notice_range * 0.65 or body.discovered_by.has(get_instance_id()):
					continue
				var heading: Vector2 = (body.global_position - global_position).normalized()
				if AWARENESS_V351.sight_sector(global_position.distance_to(body.global_position), notice_range * 0.65, awareness_facing_v351.dot(heading)) == 0 or not _visible_point_v351(body.global_position):
					continue
				body.discovered_by[get_instance_id()] = true
				trail_id_v353 = -1
				trail_index_v353 = -1
				investigate_pause_v354 = 0.8
				receive_suspicion_v351(body.global_position)
				for ally in get_tree().get_nodes_in_group("enemies"):
					if ally != self and is_instance_valid(ally) and ally.has_method("receive_suspicion_v351") and global_position.distance_to(ally.global_position) < 300.0:
						var shout_clear: bool = _visible_point_v351(ally.global_position)
						if shout_clear or global_position.distance_to(ally.global_position) < 110.0:
							ally.call("receive_suspicion_v351", body.global_position)
				break
	if state not in [REST, PURSUE]:
		return false
	if awareness_v351 >= 1.0 and visible_player:
		if warden_role_v352==2 and not warden_alert_sent_v360:
			warden_alert_sent_v360=true
			preload("res://scripts/world/world_noise_v354.gd").emit(self,global_position,300.0,1.0)
		state = PURSUE
		return false
	if search_left_v351 > 0.0 and awareness_v351 > 0.08:
		state = REST
		var toward: Vector2 = last_seen_v351 - global_position
		if toward.length() > 32.0:
			awareness_facing_v351 = toward.normalized()
			last_target = awareness_facing_v351
			velocity = _route_heading_v354(last_seen_v351) * (alerted_speed() if awareness_v351 >= 1.0 else move_speed * 0.65) * frost_speed_factor
			if velocity.length_squared() > 0.01:
				awareness_facing_v351 = velocity.normalized()
				last_target = awareness_facing_v351
		else:
			velocity = Vector2.ZERO
			awareness_facing_v351 = awareness_facing_v351.rotated(delta * 1.6)
			last_target = awareness_facing_v351
		move_and_slide()
		return true
	if awareness_v351 >= 1.0:
		awareness_v351 = 0.55
		warden_alert_sent_v360=false
	state = REST
	if patrol_offsets_v351.size() > 1:
		var target: Vector2 = home_position + patrol_offsets_v351[patrol_index_v351]
		var step: Vector2 = target - global_position
		if step.length() <= 15.0:
			velocity = Vector2.ZERO
			patrol_wait_v351 -= delta
			awareness_facing_v351 = awareness_facing_v351.rotated(delta * 0.5)
			if patrol_wait_v351 <= 0.0:
				patrol_index_v351 = posmod(patrol_index_v351 + 1, patrol_offsets_v351.size())
				patrol_wait_v351 = 2.0
		else:
			awareness_facing_v351 = step.normalized()
			velocity = _route_heading_v354(target) * move_speed * 0.48
			if velocity.length_squared()>0.01:
				awareness_facing_v351=velocity.normalized()
		last_target = awareness_facing_v351
		move_and_slide()
	else:
		var home_offset: Vector2 = home_position - global_position
		if home_offset.length() > 32.0:
			awareness_facing_v351 = home_offset.normalized()
			velocity = _route_heading_v354(home_position) * move_speed * 0.5
		else:
			velocity = Vector2.ZERO
			awareness_facing_v351 = awareness_facing_v351.rotated(delta * 0.35)
		last_target = awareness_facing_v351
		move_and_slide()
	return true

func _advance_warden_v352(girl: CharacterBody2D, delta: float) -> bool:
	var player_attack: float=float(girl.get("attack_time_left"))
	var began_attack: bool=player_attack>0.12 and player_attack>warden_last_attack_v352+0.04
	warden_last_attack_v352=player_attack
	warden_heal_charge_v352 = maxf(0.0, warden_heal_charge_v352 - delta)
	if state in [WARDEN_TACTICS_V352.GUARD, WARDEN_TACTICS_V352.PARRY, WARDEN_TACTICS_V352.EVADE]:
		warden_defense_age_v352 += delta
		velocity=warden_evade_v352*move_speed*2.0*frost_speed_factor if state==WARDEN_TACTICS_V352.EVADE else Vector2.ZERO
		move_and_slide()
		if remaining <= 0.0:
			if warden_riposte_v352 and _can_see_player(girl) and global_position.distance_to(girl.global_position) < warning_reach() + 25.0:
				_start_warning(girl.global_position - global_position, 0.50)
			else:
				state = RECOVER
				remaining = 0.62
				warden_slash_recovery_v355=false
				locked_warden_pattern_v360=""
			warden_riposte_v352 = false
		return true
	if state != PURSUE or awareness_v351 < 1.0 or not _can_see_player(girl):
		return false
	var offset: Vector2 = girl.global_position - global_position
	if heal_react_v351 <= 0.0 and float(girl.get("healing_time_left")) > 0.12 and offset.length() < attack_distance + 150.0:
		heal_react_v351 = 4.5
		warden_heal_charge_v352 = 0.9
		return false
	if not began_attack or warden_defense_cooldown_v352 > 0.0:
		return false
	var choice: int = WARDEN_TACTICS_V352.choose(warden_role_v352, loot_seed + attack_pattern_count + floori(scene_time), bool(girl.get("heavy_attack")), offset.length())
	if choice == 0:
		return false
	last_target = offset.normalized()
	warden_defense_age_v352 = 0.0
	warden_riposte_v352 = false
	warden_defense_cooldown_v352 = 3.6
	_reset_footwork()
	state = choice
	remaining = 0.56 if choice == WARDEN_TACTICS_V352.PARRY else (0.32 if choice == WARDEN_TACTICS_V352.EVADE else 0.70)
	if choice == WARDEN_TACTICS_V352.EVADE:
		var side: Vector2 = last_target.rotated(PI * 0.5)
		warden_evade_v352 = _pursuit_heading(side if posmod(loot_seed + attack_pattern_count,2) == 0 else -side)
		if warden_evade_v352.is_zero_approx():
			state = RECOVER
			remaining = 0.42
	return true

# Invoked ONLY by the player's actual melee contact, after reach/arc/LOS.
func defend_melee_v352(attacker: Node2D, heavy: bool) -> float:
	if warden_role_v352 <= 0 or not is_instance_valid(attacker):
		return 1.0
	var factor: float = WARDEN_TACTICS_V352.defense_multiplier(state, warden_defense_age_v352, WARDEN_TACTICS_V352.front_contact(last_target, attacker.global_position - global_position), heavy)
	if factor < 1.0:
		COMBAT_JUICE.play(get_tree().current_scene, global_position, "parry", -13.0)
		PHYSICAL_FEEL.burst(get_parent(),global_position+Vector2(0,-32),"metal",0.7,last_target,loot_seed)
		if factor == 0.0:
			warden_riposte_v352 = true
	return factor

func _advance_ceiling_ambush_v353(girl: CharacterBody2D, delta: float) -> void:
	velocity = Vector2.ZERO
	if drop_left_v353 < 0.0:
		if global_position.distance_to(girl.global_position) <= ambush_radius_v353 and _visible_point_v351(girl.global_position):
			drop_left_v353 = 0.52
			COMBAT_JUICE.play(get_tree().current_scene, global_position, "surface_stone", -18.0)
		return
	drop_left_v353 -= delta
	if drop_left_v353 > 0.0:
		return
	hanging_v353 = false
	drop_left_v353 = 0.0
	collision_layer = 16
	# Grounded hunters collide with both world geometry and the player body.
	# Hurtboxes remain independent; hanging/dead enemies keep their zero mask.
	collision_mask = 3
	$SpellHurtbox.set_deferred("monitorable", true)
	$SpellHurtbox.set_deferred("collision_layer", 32)
	add_to_group("enemies")
	awareness_v351 = 1.0
	last_seen_v351 = girl.global_position
	search_left_v351 = PRESSURE.PURSUIT_MEMORY
	last_target = (girl.global_position - global_position).normalized()
	awareness_facing_v351 = last_target
	state = RECOVER
	remaining = 0.32
	PHYSICAL_FEEL.burst(get_parent(),global_position,"landing",0.85,last_target,loot_seed)

func _inspect_blood_v353() -> void:
	var chosen: Node2D
	var best: float = INF
	for stain in get_tree().get_nodes_in_group("blood_evidence_v352"):
		if not is_instance_valid(stain) or stain.is_queued_for_deletion() or stain.noticed.has(get_instance_id()) or float(stain.age) > 125.0:
			continue
		var offset: Vector2 = stain.global_position - global_position
		if offset.length() > 170.0 or not _visible_point_v351(stain.global_position):
			continue
		var same_trail: bool = trail_id_v353 >= 0 and int(stain.get("trail_id")) == trail_id_v353
		var continuation: bool = same_trail and int(stain.get("sequence")) == trail_index_v353 + 1
		if trail_id_v353 >= 0 and search_left_v351 > 0.0 and not continuation:
			continue
		if not continuation and AWARENESS_V351.sight_sector(offset.length(), 170.0, awareness_facing_v351.dot(offset.normalized())) == 0:
			continue
		var score: float = offset.length() if not continuation else -1000.0 + float(int(stain.get("sequence")) - trail_index_v353)*10.0+offset.length()*0.01
		if score < best:
			chosen = stain
			best = score
	if chosen == null:
		if search_left_v351 <= 0.0:
			trail_id_v353 = -1
			trail_index_v353 = -1
		return
	chosen.noticed[get_instance_id()] = true
	investigate_pause_v354 = 0.55
	trail_id_v353 = int(chosen.get("trail_id"))
	trail_index_v353 = int(chosen.get("sequence"))
	receive_suspicion_v351(chosen.global_position)

func _route_heading_v354(goal: Vector2) -> Vector2:
	var offset: Vector2 = goal - global_position
	if offset.length_squared() < 4.0:
		return Vector2.ZERO
	var navigator: Node = get_tree().get_first_node_in_group("dungeon_navigation_v354")
	if _visible_point_v351(goal):
		return offset.normalized() if navigator!=null else _pursuit_heading(offset.normalized())
	if navigator == null:
		return _pursuit_heading(offset.normalized())
	if nav_retry_v354 <= 0.0 or nav_goal_v354.distance_to(goal) > 32.0:
		nav_route_v354 = navigator.call("route",self,goal)
		nav_goal_v354 = goal
		nav_retry_v354 = 0.42
	while not nav_route_v354.is_empty() and global_position.distance_to(nav_route_v354[0]) <= 18.0:
		nav_route_v354.remove_at(0)
	if nav_route_v354.is_empty():
		return Vector2.ZERO
	var step: Vector2 = nav_route_v354[0] - global_position
	return step.normalized() if _visible_point_v351(nav_route_v354[0]) else Vector2.ZERO

func hear_noise_v354(point: Vector2, strength: float) -> void:
	if hp <= 0.0 or hanging_v353 or not _human_awareness_enabled_v351() or awareness_v351 >= 1.0 or scene_time-last_noise_v354 < 0.9:
		return
	if trail_id_v353 >= 0 and search_left_v351 > 0.0 and strength < 0.70:
		return
	last_noise_v354 = scene_time
	trail_id_v353 = -1
	trail_index_v353 = -1
	receive_suspicion_v351(point)

func hit_environment_v354(amount: float, point: Vector2) -> void:
	if hp <= 0.0:
		return
	hear_noise_v354(point,1.0)
	hit(amount,1.4,true)

func _warden_attack_lane_v357(girl: Node2D) -> bool:
	for ally in get_tree().get_nodes_in_group("enemies"):
		if ally==self or not is_instance_valid(ally) or ally.is_queued_for_deletion() or not ally.has_method("_warden_attack_lane_v357"):
			continue
		if float(ally.get("hp"))<=0.0 or global_position.distance_to(ally.global_position)>180.0:
			continue
		if ally.global_position.distance_to(girl.global_position)>150.0:
			continue
		if int(ally.get("state")) in [WARN,LUNGE,FEINT] and _visible_point_v351(ally.global_position):
			return false
	return true

func _release_warden_pattern_v360(girl: CharacterBody2D) -> void:
	var kind: String=locked_warden_pattern_v360
	var p: Dictionary=WARDEN_PATTERNS_V360.profile(kind)
	var offset: Vector2=girl.global_position-global_position
	var airborne: bool=float(girl.get("jump_time_left"))>0.0
	var contact: bool=not strike_done and _can_see_player(girl) and _visible_point_v351(girl.global_position) and WARDEN_PATTERNS_V360.contact(kind,offset,last_target,airborne)
	if contact and WARDEN_PATTERNS_V360.parryable(kind) and girl.has_method("try_parry_contact") and bool(girl.call("try_parry_contact",self)):
		strike_done=true
		return
	if contact:
		if girl.has_method("register_confirmed_evade"):
			girl.call("register_confirmed_evade",self,global_position)
		girl.call("receive_damage",_attack_damage()*float(p["damage"]),global_position)
	strike_done=true
	velocity=Vector2.ZERO
	state=RECOVER
	warden_slash_recovery_v355=true
	warden_recovery_duration_v360=_attack_recovery(float(p["recovery"]), not contact)
	remaining=warden_recovery_duration_v360
	opening_left=0.85 if not contact else 0.0
	attack_visual_hold=0.18
	if kind==WARDEN_PATTERNS_V360.PULSE:
		PHYSICAL_FEEL.burst(get_parent(),global_position,"slam",1.1,Vector2.ZERO,loot_seed+attack_pattern_count)
		COMBAT_JUICE.play(get_tree().current_scene,global_position,"ground_slam",-18.0)
	else:
		var attack_sound: String = str({
			WARDEN_PATTERNS_V360.THRUST: "polearm_swing",
			WARDEN_PATTERNS_V360.BASH: "blunt_swing",
		}.get(kind, "heavy_swing"))
		COMBAT_JUICE.play(get_tree().current_scene, global_position, attack_sound, -18.0)
