@tool
extends StaticBody2D
@export_enum("illusion", "bars", "victory", "stair") var kind: String = "illusion"
@export var discovery_id: String = ""
@export var panel_size: Vector2 = Vector2(54,144)
@export var wall_texture: Texture2D
var reveal_sound: AudioStreamPlayer2D
var inventory: Node
var opened: bool = false
var heavy_contacts: int = 0
var alpha: float = 1.0
var opening: bool = false
var shadow_v366: LightOccluder2D
static var cached_rumble: AudioStreamWAV

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	set_process(false)

func restore_from_inventory(value: Node) -> void:
	inventory = value
	if inventory != null and inventory.has_collected(discovery_id):
		_open_immediate()

func _open_immediate() -> void:
	opened = true
	opening = false
	alpha = 0.0
	set_deferred("collision_layer", 0)
	if is_instance_valid(shadow_v366):
		shadow_v366.hide()
	set_process(false)
	queue_redraw()

func refresh_victory_v353() -> void:
	if kind == "victory" and inventory != null and inventory.has_collected(discovery_id):
		_begin_fade()

func on_melee_contact_v353(heavy: bool, _power: float) -> bool:
	if opened or opening or kind in ["victory","stair"]:
		return false
	if kind == "illusion":
		return _commit_open()
	if heavy:
		heavy_contacts += 1
		if heavy_contacts >= 3:
			return _commit_open()
		_feedback("THE RUSTED BARS BEND")
		return true
	return false

func pull_open_v353() -> bool:
	return kind in ["bars","stair"] and not opened and not opening and _commit_open()

func _commit_open() -> bool:
	if inventory == null or discovery_id.is_empty() or not inventory.commit_discovery(discovery_id):
		_feedback("THE DISCOVERY COULD NOT BE SAVED")
		return false
	_begin_fade()
	return true

func _begin_fade() -> void:
	if opened or opening:
		return
	opening = true
	set_process(true)
	reveal_sound = AudioStreamPlayer2D.new()
	reveal_sound.stream = _stone_rumble()
	reveal_sound.volume_db = -12.0
	add_child(reveal_sound)
	reveal_sound.finished.connect(reveal_sound.queue_free)
	reveal_sound.play()
	preload("res://scripts/world/world_noise_v354.gd").emit(self,global_position,265.0,0.9)
	_feedback("A HIDDEN PASSAGE OPENS" if kind == "illusion" else "THE PASSAGE OPENS")

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not opening:
		return
	var root: Node = get_tree().current_scene
	var paused: bool = root != null and root.has_node("HUD") and preload("res://scripts/ui/input_policy.gd").world_paused(root.get_node("HUD"))
	if is_instance_valid(reveal_sound):
		reveal_sound.stream_paused = paused
	if paused:
		return
	alpha = maxf(0.0, alpha - delta / 1.05)
	queue_redraw()
	if alpha <= 0.0:
		_open_immediate()

func _feedback(message: String) -> void:
	if not is_inside_tree():
		return
	var root: Node = get_tree().current_scene
	var hud: Node = root.get_node_or_null("HUD") if root != null else null
	if hud != null:
		hud.call("show_pickup", message, Color("d2c0a9"))

static func _stone_rumble() -> AudioStreamWAV:
	if cached_rumble != null:
		return cached_rumble
	var rng := RandomNumberGenerator.new()
	rng.seed = 35304
	var rate: int = 16000
	var pcm := PackedByteArray()
	pcm.resize(rate * 2)
	var rough: float = 0.0
	for i in range(rate):
		var t: float = float(i) / float(rate)
		rough = lerpf(rough,rng.randf_range(-1.0,1.0),0.17)
		var env: float = smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.54,1.0,t))
		var sample: float = (sin(t*TAU*43.0)*0.25+sin(t*TAU*67.0)*0.13+rough*0.52)*env
		pcm.encode_s16(i*2,roundi(clampf(sample,-1.0,1.0)*27000.0))
	cached_rumble = AudioStreamWAV.new()
	cached_rumble.format = AudioStreamWAV.FORMAT_16_BITS
	cached_rumble.mix_rate = rate
	cached_rumble.data = pcm
	return cached_rumble

func _draw() -> void:
	if opened:
		return
	var rect := Rect2(-panel_size*0.5,panel_size)
	if kind == "illusion":
		if wall_texture != null:
			draw_texture_rect(wall_texture, rect, false, Color(1.0, 1.0, 1.0, alpha))
		else:
			draw_rect(rect, Color(0.26, 0.22, 0.23, alpha))
	else:
		draw_rect(rect,Color(0.16,0.13,0.16,alpha*0.4))
		for i in range(7):
			var t: float = float(i)/6.0
			if panel_size.x < panel_size.y:
				var at: float = lerpf(rect.position.y,rect.end.y,t)
				draw_line(Vector2(rect.position.x,at),Vector2(rect.end.x,at),Color(0.55,0.44,0.36,alpha),5.0,true)
			else:
				var at: float = lerpf(rect.position.x,rect.end.x,t)
				draw_line(Vector2(at,rect.position.y),Vector2(at,rect.end.y),Color(0.55,0.44,0.36,alpha),5.0,true)
		draw_rect(rect,Color(0.36,0.27,0.25,alpha),false,5.0)

func enable_catacomb_shadow_v366() -> void:
	if is_instance_valid(shadow_v366):
		return
	var shape_node: CollisionShape2D=get_node_or_null("Shape") as CollisionShape2D
	if shape_node==null or not shape_node.shape is RectangleShape2D:
		return
	var rectangle: RectangleShape2D=shape_node.shape as RectangleShape2D
	var half: Vector2=rectangle.size*0.5
	var polygon:=OccluderPolygon2D.new()
	polygon.polygon=PackedVector2Array([Vector2(-half.x,-half.y),Vector2(half.x,-half.y),Vector2(half.x,half.y),Vector2(-half.x,half.y)])
	polygon.closed=true
	shadow_v366=LightOccluder2D.new()
	shadow_v366.name="BarrierShadowV366"
	shadow_v366.occluder=polygon
	add_child(shadow_v366)
	shadow_v366.transform=shape_node.transform
	shadow_v366.visible=not opened
