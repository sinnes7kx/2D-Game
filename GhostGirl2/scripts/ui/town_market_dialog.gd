extends ConfirmationDialog
## Base metadata only; never generate or expose the daily instance roll.
const SKIN=preload("res://scripts/gothic_ui_v273.gd")
const MATERIAL=preload("res://scripts/gothic_material_v274.gd")
const MARKET=preload("res://scripts/town_market_v323.gd")
const HUD_SKIN=preload("res://scripts/ui/painted_hud.gd")
var item_title: Label
var category: Label
var item_icon: TextureRect
var lore: Label
var cost_label: Label
var balance_label: Label
var availability: Label
var heading: Label
var day: int=-1
var traveling: bool=false
var eligible: bool=false

static func family(definition: GhostItemData) -> String:
	if definition==null:
		return ""
	match definition.equip_slot:
		"sword": return definition.weapon_style.replace("_"," ").capitalize()
		"trinket": return "Headgear"
		"charm": return "Ring / Charm"
		_: return definition.equip_slot.capitalize()

func _label(text_value: String,size_value: int,tint: Color) -> Label:
	var result: Label=Label.new()
	result.text=text_value
	result.add_theme_font_size_override("font_size",size_value)
	result.add_theme_color_override("font_color",tint)
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return result

func _ready() -> void:
	hide()
	theme=SKIN.shared_theme()
	transient=true
	exclusive=true
	ok_button_text="Purchase"
	cancel_button_text="Leave"
	dialog_text=""
	get_label().hide()
	var layout: VBoxContainer=VBoxContainer.new()
	layout.custom_minimum_size=Vector2(380,0)
	layout.add_theme_constant_override("separation",10)
	add_child(layout)
	heading=_label("Daily relic",23,Color("e0c3a0"))
	SKIN.title(heading)
	layout.add_child(heading)
	var stock: PanelContainer=PanelContainer.new()
	stock.add_theme_stylebox_override("panel",MATERIAL.plate(Color("141118"),Color("96714b"),10,true))
	layout.add_child(stock)
	var row: HBoxContainer=HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	stock.add_child(row)
	var well: PanelContainer=PanelContainer.new()
	well.custom_minimum_size=Vector2(108,108)
	well.add_theme_stylebox_override("panel",MATERIAL.slot_style(Color("b69a7a"),5))
	row.add_child(well)
	item_icon=TextureRect.new()
	item_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	item_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	well.add_child(item_icon)
	var info: VBoxContainer=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(info)
	category=_label("",12,Color("a99cab"))
	info.add_child(category)
	item_title=_label("",21,Color("e0c3a0"))
	SKIN.title(item_title)
	info.add_child(item_title)
	lore=_label("",14,Color("c8b29d"))
	info.add_child(lore)
	var payment: HBoxContainer=HBoxContainer.new()
	payment.add_theme_constant_override("separation",12)
	layout.add_child(payment)
	cost_label=_label("",16,Color("e5c693"))
	cost_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	payment.add_child(cost_label)
	balance_label=_label("",16,Color("d4c3d9"))
	payment.add_child(balance_label)
	availability=_label("",15,Color("c3b4c6"))
	layout.add_child(availability)
	layout.add_child(_label("Rare item · exact stats and appearance revealed on purchase. Stock refreshes daily (UTC).",13,Color("a99cab")))
	canceled.connect(invalidate)
	invalidate()

func configure(offer_day: int,definition: GhostItemData,balance: int,sold: bool,is_traveling: bool) -> void:
	day=offer_day
	traveling=is_traveling
	title="Sable · Traveling wares" if traveling else "Vesper · Relics"
	heading.text="From the road" if traveling else "Today's relic"
	item_title.text=definition.display_name if definition!=null else "Unavailable"
	category.text=family(definition).to_upper()+" · RARE" if definition!=null else ""
	lore.text=definition.description if definition!=null else ""
	item_icon.texture=HUD_SKIN.cropped_icon(definition.icon) if definition!=null else null
	cost_label.text="Price  ·  %d Rainbow" % MARKET.COST
	balance_label.text="Owned  ·  %d" % balance
	eligible=definition!=null and not sold and balance>=MARKET.COST
	availability.text="Sold for today" if sold else ("Not enough Rainbows" if balance<MARKET.COST else ("Offer unavailable" if definition==null else "One purchase per day"))
	get_ok_button().disabled=not eligible
	get_ok_button().text="Buy for %d Rainbow" % MARKET.COST

func invalidate() -> void:
	eligible=false
	day=-1
	if is_node_ready():
		get_ok_button().disabled=true

func take_confirmation() -> Dictionary:
	if not eligible or day<0:
		return {}
	var result: Dictionary={"day":day,"traveling":traveling}
	invalidate()
	return result
