extends Window
## One explicit selected object, one confirmation, one atomic transaction.
const SKIN = preload("res://scripts/gothic_ui_v273.gd")
var world: Node
var station: Node2D
var stock: Node
var artisan_mode: String = ""
var choices: OptionButton
var balance: Label
var detail: Label
var notice: Label
var confirm: Button
var icon_view: TextureRect
var candidates: Array[GhostItemInstance] = []
var quoted: GhostItemInstance
var quoted_rank: int = -1
var armed: bool = false

func _ready() -> void:
	hide()
	transient = true
	exclusive = true
	unresizable = false
	theme=SKIN.shared_theme()
	var surface: Panel=Panel.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_theme_stylebox_override("panel",preload("res://scripts/gothic_material_v274.gd").compact_panel_style(10))
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_requested.connect(_leave)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	margin.theme = SKIN.shared_theme()
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	balance = Label.new()
	balance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	balance.add_theme_color_override("font_color", Color("e6cdd6"))
	layout.add_child(balance)
	choices = OptionButton.new()
	choices.item_selected.connect(_selection_changed)
	layout.add_child(choices)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var preview := VBoxContainer.new()
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(preview)
	icon_view = TextureRect.new()
	icon_view.custom_minimum_size = Vector2(0, 76)
	icon_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.add_child(icon_view)
	detail = Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.add_child(detail)
	notice = Label.new()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color", Color("d9c0cb"))
	layout.add_child(notice)
	var buttons := HBoxContainer.new()
	layout.add_child(buttons)
	var leave := Button.new()
	leave.text = "Leave"
	leave.pressed.connect(_leave)
	buttons.add_child(leave)
	confirm = Button.new()
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.pressed.connect(_confirm)
	buttons.add_child(confirm)

func configure(owner_world: Node, target: Node2D, inventory: Node) -> void:
	world = owner_world
	station = target
	stock = inventory
	artisan_mode = str(target.get("action"))
	title = "Yselle · Fletcher" if artisan_mode == "fletcher" else ("Vesper · Relic alchemy" if artisan_mode in ["ash_trade", "alchemist", "distill"] else "Edrin · Workshop")
	notice.text = ""
	_refresh()

func invalidate() -> void:
	armed = false
	quoted = null
	quoted_rank = -1
	candidates.clear()
	world = null
	station = null
	stock = null

func _leave() -> void:
	invalidate()
	hide()

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_leave()
		set_input_as_handled()

func _refresh() -> void:
	armed = false
	quoted = null
	quoted_rank = -1
	candidates.clear()
	choices.clear()
	choices.visible = artisan_mode == "salvage"
	if not is_instance_valid(stock):
		confirm.disabled = true
		return
	balance.text = "Iron %d    ·    Ash %d    ·    Rainbows %d" % [stock.iron_v340, stock.ash_v340, stock.rainbow_balance]
	if artisan_mode == "salvage":
		candidates.assign(stock.call("salvage_candidates_v340"))
		for i in range(candidates.size()):
			var item: GhostItemInstance = candidates[i]
			choices.add_item("%s · %s · %.1f dmg · #%d" % [item.display_name(), item.quality.capitalize(), item.weapon_damage(), int(stock.contents.find(item)) + 1], i)
		if not candidates.is_empty():
			choices.select(0)
	_preview()

func _selection_changed(_index: int) -> void:
	armed = false
	notice.text = ""
	_preview()

func _preview() -> void:
	quoted = null
	quoted_rank = -1
	icon_view.texture = null
	confirm.disabled = true
	if artisan_mode == "ledger":
		detail.text = "Iron and ash are stored outside your backpack. Recover materials in the ruins or dismantle unprotected spare weapons."
		confirm.text = "Read only"
		return
	if artisan_mode in ["fletcher", "alchemist"]:
		var recipe: Dictionary = stock.call("artisan_recipe_quote_v340", artisan_mode)
		confirm.text = "Review crafting"
		var definition: GhostItemData = recipe.get("item") as GhostItemData
		if definition == null:
			detail.text = str(recipe.get("error", "Unavailable"))
			return
		var amount: Vector2i = recipe["cost"]
		icon_view.texture = definition.icon
		detail.text = "%s\n%s\nCost: %d Iron + %d Ash\nUnique · one craft per save" % [definition.display_name, definition.description, amount.x, amount.y]
		if recipe.has("error"):
			detail.text += "\n" + str(recipe["error"])
		confirm.disabled = recipe.has("error")
		return
	if artisan_mode == "distill":
		detail.text = "Distill four Iron into one Tempering Ash."
		confirm.text = "Review distillation"
		confirm.disabled = stock.iron_v340 < 4 or stock.ash_v340 >= 9999
		return
	if artisan_mode == "ash_trade":
		detail.text = "Exchange one Rainbow for one Tempering Ash."
		confirm.text = "Review exchange"
		confirm.disabled = stock.rainbow_balance < 1 or stock.ash_v340 >= 9999
		return
	if artisan_mode == "salvage":
		confirm.text = "Review salvage"
		if choices.selected < 0 or choices.selected >= candidates.size():
			detail.text = "No eligible spare weapons. Equipped, protected and valuable items cannot be salvaged."
			return
		quoted = candidates[choices.selected]
		var amount: Vector2i = stock.call("salvage_yield_v340", stock.contents.find(quoted))
		icon_view.texture = quoted.definition.icon
		detail.text = "%s\n%s · %.1f damage\nYield: %d Iron, %d Ash\nSalvage permanently destroys this exact weapon." % [quoted.display_name(), quoted.quality.capitalize(), quoted.weapon_damage(), amount.x, amount.y]
		confirm.disabled = amount == Vector2i.ZERO or stock.iron_v340 + amount.x > 9999 or stock.ash_v340 + amount.y > 9999
		return
	var quote: Dictionary = stock.call("material_quote_v340" if artisan_mode == "materials" else "forge_quote_v334")
	confirm.text = "Review tempering"
	if quote.has("error"):
		detail.text = str(quote["error"])
		return
	quoted = quote["item"] as GhostItemInstance
	quoted_rank = int(quote["rank"])
	icon_view.texture = quoted.definition.icon
	var price: String
	if artisan_mode == "materials":
		var amount: Vector2i = quote["cost"]
		price = "%d Iron + %d Ash" % [amount.x, amount.y]
	else:
		price = "%d Rainbows" % int(quote["cost"])
	detail.text = "%s\nTemper +%d → +%d\nDamage %.1f → %.1f\nCost: %s\nOriginal rolls, sockets and cosmetic identity remain intact." % [quoted.display_name(), quoted_rank, quoted_rank + 1, quote["before"], quote["after"], price]
	confirm.disabled = false

func _confirm() -> void:
	if not is_instance_valid(world) or not is_instance_valid(station) or not is_instance_valid(stock) or not bool(world.call("can_use_artisan_v340", station)):
		_leave()
		return
	if not armed:
		armed = true
		confirm.text = "Confirm " + ("destruction" if artisan_mode == "salvage" else "transaction")
		notice.text = "Confirm the exact transaction shown above."
		return
	armed = false
	var success: bool = false
	match artisan_mode:
		"salvage": success = stock.call("salvage_weapon_v340", quoted)
		"materials": success = stock.call("temper_materials_v340", quoted, quoted_rank)
		"forge": success = stock.call("temper_equipped_v334", quoted, quoted_rank)
		"ash_trade": success = stock.call("buy_ash_v340")
		"fletcher", "alchemist": success = stock.call("craft_artisan_recipe_v340", artisan_mode)
		"distill": success = stock.call("distill_ash_v340")
	_refresh()
	notice.text = "Transaction completed." if success else "Transaction unavailable. Nothing spent or lost."
