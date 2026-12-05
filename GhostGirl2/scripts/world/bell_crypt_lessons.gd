extends CanvasLayer
## Contextual instruction for the actual Bell Crypt encounters.
const BINDINGS := preload("res://scripts/input/keybindings_v351.gd")
const INPUT_POLICY := preload("res://scripts/ui/input_policy.gd")
const READ_TIME := 3.2
const GAP := 0.6

var player: CharacterBody2D
var card: PanelContainer
var caption: Label
var shown: Dictionary[StringName, bool] = {}
var age := 0.0
var active := false

func _ready() -> void:
	layer = 12
	var placement := CenterContainer.new()
	placement.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(placement)
	placement.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	placement.offset_left = -256.0
	placement.offset_right = 256.0
	placement.offset_top = 82.0
	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placement.add_child(card)
	var parchment := StyleBoxFlat.new()
	parchment.bg_color = Color("201b24ee")
	parchment.border_color = Color("a28766")
	parchment.border_width_bottom = 1
	parchment.content_margin_left = 18.0
	parchment.content_margin_right = 18.0
	parchment.content_margin_top = 9.0
	parchment.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", parchment)
	caption = Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", Color("f0dfc7"))
	card.add_child(caption)
	card.hide()

func bind(actor: CharacterBody2D) -> void:
	player = actor

func _process(delta: float) -> void:
	if not is_instance_valid(player) or player.waking_in_coffin or player.world.crossing_room or INPUT_POLICY.world_paused(player.world.ui):
		card.hide()
		return
	if active:
		age += delta
		var opacity := smoothstep(0.0, 0.22, age) * (1.0 - smoothstep(READ_TIME - 0.46, READ_TIME, age))
		card.modulate.a = opacity
		card.visible = opacity > 0.0
		if age >= READ_TIME + GAP:
			active = false
		return
	var position_in_crypt: Vector2 = player.global_position
	if position_in_crypt.distance_to(Vector2(304, 332)) < 110.0:
		_offer(&"move", "Use %s to start moving", "up")
	if position_in_crypt.distance_to(Vector2(789, 302)) < 150.0 and not player.world.rose_hook_available():
		_offer(&"collect", "Press %s to take the Rose Hook", "interact")
	if position_in_crypt.distance_to(Vector2(920, 694)) < 112.0 and player.world.rose_hook_available() and not player.world.inventory.has_collected("opening_crypt_brass_gate"):
		_offer(&"pull", "Aim at the brass ring and press %s to pull", "hook_object")
	if position_in_crypt.x > 1060.0 and position_in_crypt.y > 485.0:
		_offer(&"sneak", "Hold %s to sneak", "sneak")
	if position_in_crypt.x > 1060.0 and position_in_crypt.y <= 485.0:
		_offer(&"attack", "Press %s to strike", "attack_light")

func _offer(id: StringName, template: String, action: String) -> void:
	if active or shown.has(id):
		return
	var binding: String = BINDINGS.label(action).get_slice(" / ", 0)
	if binding.is_empty():
		return
	shown[id] = true
	caption.text = template % binding if template.contains("%s") else template
	card.modulate.a = 0.0
	age = 0.0
	active = true
