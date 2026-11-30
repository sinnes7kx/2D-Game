extends Node2D
## Tiny, bounded, non-interactive town wildlife; no save or combat state.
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

func _ready() -> void:
	home = position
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

func _physics_process(delta: float) -> void:
	if not is_instance_valid(visitor):
		visitor = get_tree().get_first_node_in_group("town_resident_visitor_v318") as Node2D
	walking = false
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
