extends Node2D
## Town wildlife: neutral player damage only; no loot or save state.
@export var atlas: Texture2D
@export var route_offsets: PackedVector2Array = PackedVector2Array()
@export var initial_rest: float = 5.0
@export var walk_speed: float = 28.0
var home: Vector2
var stop_index: int = 0
var rest_left: float = 0.0
var visitor: Node2D
var sprite: AnimatedSprite2D
var walking: bool = false
var sleeping: bool = true
var attention_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var attention_checked: bool = false
var attention_left: float = 0.0
var attention_returning: bool = false
var attention_origin: Vector2
var attention_target: Vector2
var attention_cooldown: float = 0.0

const NEUTRAL = preload("res://scripts/combat/neutral_damage_targets.gd")
@export var neutral_max_health: float = 18.0
var neutral_health: float = 0.0
var neutral_hurtbox: Area2D

func affliction_health() -> float:
	return neutral_health if NEUTRAL.is_target(self) else 0.0

func hit(amount: float, _poise: float = 1.0) -> void:
	var before: float = neutral_health
	neutral_health = NEUTRAL.damage(self,neutral_health,amount)
	if before>0.0 and neutral_health<=0.0:
		remove_from_group("town_cat_v322")
		NEUTRAL.die(self,neutral_hurtbox)


func _ready() -> void:
	home = position
	attention_rng.randomize()
	rest_left = initial_rest
	stop_index = 1 if route_offsets.size() > 1 else 0
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	var names: Array[StringName] = [&"idle", &"walk", &"sleep"]
	for row in range(names.size()):
		frames.add_animation(names[row])
		frames.set_animation_loop(names[row], true)
		frames.set_animation_speed(names[row], 7.0 if row == 1 else 2.0)
		for col in range(4):
			var cell: AtlasTexture = AtlasTexture.new()
			cell.atlas = atlas
			cell.region = Rect2(col * 64, row * 48, 64, 48)
			cell.filter_clip = true
			frames.add_frame(names[row], cell)
	sprite = AnimatedSprite2D.new()
	sprite.name = "CatArt"
	sprite.sprite_frames = frames
	sprite.offset = Vector2(0, -16)
	add_child(sprite)
	sprite.play(&"sleep")
	add_to_group("town_cat_v322")
	neutral_health = neutral_max_health
	neutral_hurtbox = NEUTRAL.install(self,11.0,10.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("town_resident_visitor_v318") as Node2D
	walking = false
	attention_cooldown = maxf(0.0, attention_cooldown - delta)
	if _attention_tick(delta):
		_play_attention_art()
		return
	var nearby: bool = is_instance_valid(visitor) and global_position.distance_to(visitor.global_position) < 70.0
	if nearby:
		# Watch rather than run through the player or leave the authored route.
		sleeping = false
		var dx: float = visitor.global_position.x - global_position.x
		if absf(dx) > 4.0:
			sprite.flip_h = dx < 0.0
	elif rest_left > 0.0:
		rest_left = maxf(0.0, rest_left - delta)
		sleeping = rest_left > 3.0
	elif route_offsets.size() > 1:
		sleeping = false
		var target: Vector2 = home + route_offsets[stop_index]
		var step: Vector2 = (target - position).limit_length(walk_speed * delta)
		if step.length_squared() > 0.0001:
			position += step
			walking = true
			if absf(step.x) > 0.04:
				sprite.flip_h = step.x < 0.0
		if position.distance_to(target) <= 0.5:
			rest_left = 9.0 if stop_index == 0 else 2.5
			stop_index = (stop_index + 1) % route_offsets.size()
			walking = false
	var desired: StringName = &"walk" if walking else (&"sleep" if sleeping else &"idle")
	if sprite.animation != desired or not sprite.is_playing():
		sprite.play(desired)

func _attention_tick(delta: float) -> bool:
	var distance: float = global_position.distance_to(visitor.global_position) if is_instance_valid(visitor) else INF
	if attention_left > 0.0:
		attention_left = maxf(0.0, attention_left - delta)
		sleeping = false
		# Do not follow a moving player beyond the short authored detour.
		if distance > 150.0 or attention_left <= 0.0:
			attention_left = 0.0
			attention_returning = true
		elif distance > 38.0:
			_attention_step(attention_target, delta)
		if is_instance_valid(visitor):
			var dx: float = visitor.global_position.x - global_position.x
			if absf(dx) > 4.0:
				sprite.flip_h = dx < 0.0
		return true
	if attention_returning:
		sleeping = false
		_attention_step(attention_origin, delta)
		if position.distance_to(attention_origin) <= 0.5:
			attention_returning = false
		return true
	if distance > 155.0:
		attention_checked = false
	if distance < 45.0 or distance > 110.0 or attention_checked or attention_cooldown > 0.0:
		return false
	attention_checked = true
	attention_cooldown = 35.0
	if attention_rng.randf() > 0.35:
		return false
	return begin_attention_v325(visitor)

func begin_attention_v325(target: Node2D) -> bool:
	if neutral_health<=0.0 or not is_instance_valid(target) or attention_left > 0.0 or attention_returning:
		return false
	var displacement: Vector2 = target.global_position - global_position
	if displacement.length() < 45.0 or displacement.length() > 110.0:
		return false
	var shift: Vector2 = displacement.normalized() * minf(25.0, displacement.length() - 38.0)
	var end: Vector2 = global_position + shift
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, end, 2)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return false
	attention_origin = position
	attention_target = (get_parent() as Node2D).to_local(end)
	attention_left = 4.0
	attention_cooldown = 35.0
	sleeping = false
	return true

func _attention_step(target: Vector2, delta: float) -> void:
	var step: Vector2 = (target - position).limit_length(walk_speed * delta)
	if step.length_squared() <= 0.0001:
		return
	var next_global: Vector2 = (get_parent() as Node2D).to_global(position + step)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, next_global, 2)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		# Stay put and retry a blocked return without teleporting.
		attention_left = 0.0
		attention_returning = true
		return
	position += step
	walking = true
	if absf(step.x) > 0.04:
		sprite.flip_h = step.x < 0.0

func _play_attention_art() -> void:
	var desired: StringName = &"walk" if walking else &"idle"
	if sprite.animation != desired or not sprite.is_playing():
		sprite.play(desired)
