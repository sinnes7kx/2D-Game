extends Node2D
## Room-local repeatable descent. No saved live enemy nodes, no per-kill loot.
const WRAITH = preload("res://scenes/rose_wraith.tscn")
const HUNTER = preload("res://scenes/gothic_hunter.tscn")
const TITLES: Array[String] = ["The Ossuary","The Thorn Reliquary","The Crownless Sepulchre"]
const FIRST_REWARDS = [
	preload("res://items/nocturne_stiletto_v171.tres"),
	preload("res://items/moonwarden_spear_v169.tres"),
	preload("res://items/eclipse_twinblade_v170.tres")
]
const REPEAT_REWARDS = [
	preload("res://items/nocturne_stiletto_v171.tres"),
	preload("res://items/rose_reaper_scythe.tres"),
	preload("res://items/briarwake_trident_v171.tres"),
	preload("res://items/rosemirror_twinblade_v170.tres")
]
const VIGIL_REWARDS = [
	preload("res://items/vesper_recurve_bow_v238.tres"),
	preload("res://items/moonwarden_spear_v169.tres"),
	preload("res://items/roseglass_dagger_v169.tres")
]
enum {WAITING, WARNING, BATTLE, CLEARED}
@export var woodland_vigil: bool=false
@export_range(1,3) var depth: int = 1
var phase: int = WAITING
var wave: int = 0
var warning: float = 0.0
var elapsed: float = 0.0
var enemies: Array[Node2D] = []
var reward_claimed: bool = false
var run_seed: int = 0
var hit_count: int = 0
var previous_health: float = -1.0
var hud_delay: float = 0.0
var awakened_seals: int = 0
const REQUIRED_SEALS: int = 2
var pending_wells: Array[int] = []
var cancel_left: float=0.0
const CANCEL_WINDOW: float=3.0

static func recipe(level: int, round_index: int) -> Array[String]:
	match clampi(round_index,1,3):
		1:
			match level:
				1: return ["wraith","wraith","mourner"]
				2: return ["wraith","blade_hunter","mourner","occultist"]
				_: return ["blade_hunter","mourner","occultist","wraith","wraith"]
		2:
			match level:
				1: return ["mourner","blade_hunter","wraith","wraith"]
				2: return ["warder","bell_keeper","blade_hunter","occultist"]
				_: return ["graveguard","bell_keeper","blade_hunter","occultist","mourner"]
		_:
			match level:
				1: return ["elite_warder","wraith"]
				2: return ["elite_bell_keeper","blade_hunter"]
				_: return ["elite_graveguard","occultist","warder"]

# A voluntary surface hunt, not a fourth depth or progression lock.
static func vigil_recipe(round_index: int) -> Array[String]:
	match clampi(round_index,1,3):
		1: return ["wraith","mourner","wraith"]
		2: return ["blade_hunter","occultist","mourner"]
		_: return ["elite_thorn_sentinel","wraith"]

func _lineup(round_index: int) -> Array[String]:
	return vigil_recipe(round_index) if woodland_vigil else recipe(depth,round_index)

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("sepulchre_v266")
	set_process(false)

func _game() -> Node:
	return get_tree().current_scene

func can_awaken_seal() -> bool:
	return phase == WAITING and awakened_seals < REQUIRED_SEALS

func on_seal_awakened() -> void:
	if can_awaken_seal():
		awakened_seals += 1
		queue_redraw()

func prompt_text() -> String:
	match phase:
		WAITING: return ("E  BEGIN MOONTHORN VIGIL" if woodland_vigil else "E  AWAKEN THE SEPULCHRE") if awakened_seals >= REQUIRED_SEALS else "FIND THE RITUAL SEALS · %d / %d" % [awakened_seals, REQUIRED_SEALS]
		WARNING: return cancel_prompt() if woodland_vigil else "THE BELLS AWAKEN"
		BATTLE: return cancel_prompt() if woodland_vigil else "DEFEAT THE GUARDIANS"
		CLEARED: return ("E  CLAIM VIGIL REWARD" if woodland_vigil else "E  CLAIM DEPTH REWARD") if not reward_claimed else ("VIGIL CLEARED · RETURN TO RESET" if woodland_vigil else "DEPTH CLEARED · DESCEND OR RETURN")
	return ""

func interact() -> String:
	var game: Node = _game()
	if game == null:
		return ""
	if phase == CLEARED:
		return _claim_reward(game)
	if phase != WAITING:
		if woodland_vigil and phase in [WARNING,BATTLE]:
			if request_cancel():
				_abandon_vigil(game)
				return "VIGIL ABANDONED · NO REWARD"
			return "PRESS E AGAIN WITHIN 3 SECONDS TO ABANDON"
		return ""
	if awakened_seals < REQUIRED_SEALS:
		return "AWAKEN BOTH RITUAL SEALS FIRST"
	cancel_left=0.0
	run_seed = randi_range(100000,2147000000)
	wave = 0
	elapsed = 0.0
	hit_count = 0
	previous_health = float(game.player.health)
	phase = WARNING
	warning = 1.75
	_prepare_wave()
	set_process(true)
	queue_redraw()
	return "MOONTHORN VIGIL · THREE WAVES" if woodland_vigil else "DEPTH %d · THREE WAVES" % depth

func _process(delta: float) -> void:
	var game: Node = _game()
	if game == null or preload("res://scripts/ui/input_policy.gd").world_paused(game.ui):
		return
	cancel_left=maxf(0.0,cancel_left-delta)
	if phase == WARNING or phase == BATTLE:
		elapsed += delta
		var hp: float = float(game.player.health)
		if previous_health >= 0.0 and hp < previous_health-0.1:
			hit_count += 1
		previous_health = hp
		hud_delay -= delta
		if hud_delay <= 0.0:
			hud_delay = 0.18
			game.ui.set_echo_trial_progress(true,"MOONTHORN VIGIL" if woodland_vigil else "DEPTH %d · %s" % [depth,TITLES[depth-1]],maxi(1,wave),3,elapsed,hit_count)
	if phase == WARNING:
		warning -= delta
		if warning <= 0.0:
			_spawn_wave(game)
	elif phase == BATTLE:
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
				return
		enemies.clear()
		if woodland_vigil:
			_clear_vigil_projectiles()
		if wave >= 3:
			phase = CLEARED
			var descent: Node = get_node_or_null("../Portals/Descent")
			if descent != null:
				descent.set("opened",true)
			game.ui.set_echo_trial_progress(false)
			game.ui.show_pickup("VIGIL CLEARED · CLAIM THE ALTAR REWARD" if woodland_vigil else "DEPTH CLEARED · CLAIM THE ALTAR REWARD",Color("e6cc98"))
			set_process(false)
		else:
			game.player.stamina = minf(game.player.MAX_STAMINA,game.player.stamina+22.0)
			game.ui.set_stamina(game.player.stamina,game.player.MAX_STAMINA)
			phase = WARNING
			warning = 2.0
			_prepare_wave()
			game.ui.show_pickup("THE NEXT WAVE · TWO SECONDS" if woodland_vigil else "THE NEXT BELL · TWO SECONDS",Color("bfb2d0"))
	queue_redraw()

# Sample distinct wells without replacement. Preview and actual spawns use
# the identical deterministic selection for the entire warning interval.
static func well_order(seed_value: int, count: int, needed: int) -> Array[int]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array[int] = []
	for i in range(count):
		pool.append(i)
	var chosen: Array[int] = []
	for i in range(mini(needed,count)):
		var index: int = rng.randi_range(0,pool.size()-1)
		chosen.append(pool[index])
		pool.remove_at(index)
	return chosen

func cancel_prompt() -> String:
	return "E  CONFIRM ABANDON VIGIL" if cancel_left>0.0 else "E  ABANDON VIGIL (CONFIRM)"

# Only the optional woodland hunt can be abandoned at its altar. The
# existing underground descent retains its original interaction semantics.
func request_cancel() -> bool:
	if not woodland_vigil or phase not in [WARNING,BATTLE]:
		return false
	if cancel_left>0.0:
		cancel_left=0.0
		return true
	cancel_left=CANCEL_WINDOW
	return false

func _clear_vigil_projectiles() -> void:
	for bolt in get_tree().get_nodes_in_group("vigil_projectile"):
		if is_instance_valid(bolt) and bolt.get_meta("vigil_owner",-1)==get_instance_id():
			bolt.set_physics_process(false)
			bolt.queue_free()

func _abandon_vigil(game: Node) -> void:
	# Keep awakened seals for a retry in the same visit. No reward, no
	# refund, no unrelated world enemies or projectiles touched.
	if not woodland_vigil or phase not in [WARNING,BATTLE]:
		return
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
			if enemy.is_in_group("enemies"):
				enemy.remove_from_group("enemies")
			enemy.queue_free()
	enemies.clear()
	_clear_vigil_projectiles()
	pending_wells.clear()
	phase=WAITING
	wave=0
	elapsed=0.0
	hit_count=0
	warning=0.0
	cancel_left=0.0
	reward_claimed=false
	run_seed=0
	game.ui.set_echo_trial_progress(false)
	set_process(false)
	queue_redraw()

func _prepare_wave() -> void:
	var markers: Node = get_node("../SpawnWells")
	pending_wells = well_order(run_seed+depth*100+wave+1,markers.get_child_count(),_lineup(wave+1).size())

func _spawn_wave(game: Node) -> void:
	wave += 1
	var lineup: Array[String] = _lineup(wave)
	var markers: Node = get_node("../SpawnWells")
	for i in range(mini(lineup.size(),pending_wells.size())):
		var kind: String = lineup[i]
		var enemy: Node2D = (WRAITH if kind=="wraith" else HUNTER).instantiate() as Node2D
		var elite: bool = kind.begins_with("elite_")
		var point: Vector2 = (markers.get_child(pending_wells[i]) as Marker2D).global_position
		if kind=="wraith":
			enemy.set("max_health",25.0+float(depth)*8.0)
			enemy.set("move_speed",88.0+depth*7.0)
			enemy.set("damage_to_player",6.0+depth*1.5)
			enemy.set("aggro_radius",1800.0)
			enemy.set("drop_data",null)
		else:
			var sentinel: bool=kind=="elite_thorn_sentinel"
			enemy.set("archetype","graveguard" if sentinel else kind.trim_prefix("elite_"))
			enemy.set("thorn_sentinel",sentinel)
			enemy.set("is_elite",elite)
			enemy.set("maximum_health",(95.0+depth*48.0) if elite else (40.0+depth*13.0))
			enemy.set("strike_damage",(13.0+depth*3.0) if elite else (7.0+depth*2.0))
			enemy.set("move_speed",85.0+depth*6.0)
			enemy.set("notice_range",1800.0)
			enemy.set("loot_template",null)
			if kind.trim_prefix("elite_")=="graveguard" or sentinel:
				enemy.set("move_speed",76.0+depth*4.0)
				enemy.set("attack_distance",125.0)
				enemy.set("windup_duration",1.02)
			if sentinel:
				enemy.set("maximum_health",160.0)
				enemy.set("strike_damage",14.0)
				enemy.set("windup_duration",1.12)
		# Spawn points are editor nodes; no random positions inside collision.
		enemy.position=to_local(point)
		if woodland_vigil:
			enemy.set_meta("vigil_owner",get_instance_id())
		add_child(enemy)
		enemy.global_position = point
		if kind!="wraith":
			enemy.set("home_position",point)
		enemy.add_to_group("sepulchre_enemy_v266")
		enemies.append(enemy)
	pending_wells.clear()
	phase = BATTLE
	game.ui.show_pickup(("THORN SENTINEL · JUMP ROOTS, SIDESTEP LINES" if woodland_vigil else "GUARDIAN AWAKENS") if wave==3 else "WAVE %d / 3" % wave,Color("d4b8c5"))

func _claim_reward(game: Node) -> String:
	if reward_claimed:
		return "REWARD CLAIMED · RETURN TO RESET" if woodland_vigil else "REWARD CLAIMED · RETURN OR DESCEND"
	if woodland_vigil:
		# One ordinary rare base per complete run. No exclusive unique,
		# per-kill drops, persistent unlock or genuine rarity override.
		var reward: GhostItemInstance=game.inventory.add_loot(VIGIL_REWARDS[posmod(run_seed,VIGIL_REWARDS.size())],run_seed,"rare","moonthorn_woods")
		if reward==null:
			return str(game.inventory.last_add_failure)
		reward_claimed=true
		queue_redraw()
		return reward.quality.to_upper()+" · "+reward.display_name()
	var flag: String = "v266_sepulchre_depth_%d_reward" % depth
	var first: bool = not game.inventory.has_collected(flag)
	var template: GhostItemData = FIRST_REWARDS[depth-1] if first else REPEAT_REWARDS[posmod(run_seed,REPEAT_REWARDS.size())]
	var quality: String = ("unique" if depth>=2 else "rare") if first else "rare"
	var item: GhostItemInstance=game.inventory.claim_loot(template,flag,run_seed+depth,quality,"") if first else game.inventory.add_loot(template,run_seed+depth,quality,"")
	if item == null:
		return str(game.inventory.last_add_failure)
	reward_claimed = true
	queue_redraw()
	return item.quality.to_upper()+" · "+item.display_name()

func _draw() -> void:
	if phase == WARNING:
		var markers: Node = get_node_or_null("../SpawnWells")
		if markers != null:
			var pulse: float = 0.5 + 0.5*sin(warning*7.0)
			for index in pending_wells:
				var point: Vector2 = to_local((markers.get_child(index) as Marker2D).global_position)
				draw_circle(point,29.0,Color(0.55,0.19,0.22,0.10+0.12*pulse))
				draw_arc(point,29.0,0.0,TAU,32,Color(0.88,0.52,0.43,0.55+0.30*pulse),2.0,true)
				draw_arc(point,18.0,0.0,TAU,24,Color(0.88,0.52,0.43,0.28),1.0,true)
	var ink: Color = Color("c7ab82") if phase==CLEARED else Color("887b9a")
	draw_circle(Vector2.ZERO,35.0,Color(0.06,0.045,0.08,0.65))
	draw_arc(Vector2.ZERO,35.0,0.0,TAU,48,ink,1.8,true)
	draw_arc(Vector2.ZERO,27.0,0.0,TAU,36,Color(ink.r,ink.g,ink.b,0.45),1.0,true)
	for i in range(3):
		var a: float = float(i)*TAU/3.0-PI/2.0
		draw_circle(Vector2.from_angle(a)*31.0,4.0,ink if i<wave else Color("443c4a"))
	draw_line(Vector2(-12,0),Vector2(12,0),ink,2.0,true)
	draw_line(Vector2(0,-12),Vector2(0,12),ink,2.0,true)
