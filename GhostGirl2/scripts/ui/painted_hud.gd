extends Node
## Existing HUD and inventory remain authoritative for controls and gameplay.
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const THEME = preload("res://scripts/gothic_ui_v273.gd")
const MAP = preload("res://scripts/ui/room_minimap.gd")
var hud: CanvasLayer
var overlay: Control
var map_view: Control
var hp_text: Label
var stamina_text: Label
var dew_text: Label
var weapon_views: Array[TextureRect]=[]
var weapon_labels: Array[Label]=[]
var inventory: Node

static func inventory_layout(screen: Vector2,left_size: Vector2,right_size: Vector2) -> Dictionary:
	var gap: float=8.0
	var top: float=120.0 if screen.y>=660.0 else 90.0
	var bottom: float=92.0
	var total: float=left_size.x+right_size.x+gap
	var high: float=maxf(left_size.y,right_size.y)
	var fit: float=minf(1.0,minf(maxf(1.0,screen.x*0.76)/maxf(1.0,total),maxf(1.0,screen.y-top-bottom)/maxf(1.0,high)))
	var x: float=maxf(8.0,screen.x-14.0-total*fit)
	return {"scale":fit,"left":Vector2(x,top),"right":Vector2(x+(left_size.x+gap)*fit,top)}

func _rect(control: Control,preset: int,offsets: Rect2) -> void:
	control.set_anchors_and_offsets_preset(preset)
	control.offset_left=offsets.position.x
	control.offset_top=offsets.position.y
	control.offset_right=offsets.end.x
	control.offset_bottom=offsets.end.y

func _plate(name_text: String) -> PanelContainer:
	var panel: PanelContainer=PanelContainer.new()
	panel.name=name_text
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.theme=THEME.shared_theme()
	panel.add_theme_stylebox_override("panel",MATERIAL.plate(Color("100d12"),Color("9b7955"),7,true))
	return panel

func _label(text_value: String,points: int=13,ink: Color=Color("dfcbbb")) -> Label:
	var label: Label=Label.new()
	label.text=text_value
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.9))
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	return label

func setup(controller: CanvasLayer) -> void:
	hud=controller
	overlay=hud.get_node("Overlay") as Control
	overlay.theme=THEME.shared_theme()
	var portrait: TextureRect=overlay.get_node("ExpressionPortrait") as TextureRect
	var face_frame: PanelContainer=_plate("PortraitFrame")
	overlay.add_child(face_frame)
	overlay.move_child(face_frame,portrait.get_index())
	_rect(face_frame,Control.PRESET_TOP_LEFT,Rect2(13,10,89,101))
	_rect(portrait,Control.PRESET_TOP_LEFT,Rect2(20,15,75,90))
	portrait.modulate=Color.WHITE
	var rose: TextureRect=TextureRect.new()
	rose.texture=MATERIAL.ROSE_TRIM
	rose.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rose.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rose.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(rose)
	_rect(rose,Control.PRESET_TOP_LEFT,Rect2(61,1,50,28))
	var hp: ProgressBar=overlay.get_node("HealthMeter") as ProgressBar
	var sp: ProgressBar=overlay.get_node("StaminaMeter") as ProgressBar
	for bar in [hp,sp]:
		bar.add_theme_stylebox_override("background",MATERIAL.plate(Color("0b0910"),Color("8b6a48"),2,true))
		bar.add_theme_stylebox_override("fill",MATERIAL.meter_fill(bar==sp))
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.show_percentage=false
	_rect(hp,Control.PRESET_TOP_LEFT,Rect2(104,22,224,22))
	_rect(sp,Control.PRESET_TOP_LEFT,Rect2(104,48,224,19))
	hp_text=_label("",12,Color("fff0e0"))
	stamina_text=_label("",12,Color("d9e8ff"))
	hp.add_child(hp_text)
	sp.add_child(stamina_text)
	hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stamina_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.get_node("HealingDew").hide()
	var location: Label=overlay.get_node("LocationLabel") as Label
	_rect(location,Control.PRESET_TOP_RIGHT,Rect2(-244,7,230,25))
	THEME.title(location)
	location.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	location.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	location.modulate.a=1.0
	_rect(overlay.get_node("VigilStatus") as Control,Control.PRESET_TOP_LEFT,Rect2(17,114,500,24))
	_rect(overlay.get_node("ContextHint") as Control,Control.PRESET_CENTER_BOTTOM,Rect2(-180,-122,360,26))
	_rect(overlay.get_node("LockHint") as Control,Control.PRESET_CENTER_BOTTOM,Rect2(-180,-147,360,24))
	_rect(overlay.get_node("CarryingHint") as Control,Control.PRESET_BOTTOM_LEFT,Rect2(19,-78,285,22))
	_rect(overlay.get_node("PickupToast") as Control,Control.PRESET_BOTTOM_LEFT,Rect2(19,-106,375,24))
	var map_frame: PanelContainer=_plate("MapFrame")
	overlay.add_child(map_frame)
	_rect(map_frame,Control.PRESET_TOP_RIGHT,Rect2(-228,33,214,84))
	map_view=MAP.new()
	map_frame.add_child(map_view)
	map_view.custom_minimum_size=Vector2(192,64)
	map_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_frame.hide()
	var strip: PanelContainer=_plate("ActionStrip")
	overlay.add_child(strip)
	_rect(strip,Control.PRESET_CENTER_BOTTOM,Rect2(-222,-85,444,75))
	var row: HBoxContainer=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",4)
	strip.add_child(row)
	for spec in [["LMB","Light"],["RMB","Heavy"],["R","Hook"],["F","Parry"],["N","Dew"],["I","Inventory"]]:
		var cell: PanelContainer=PanelContainer.new()
		cell.custom_minimum_size=Vector2(65,59)
		cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
		cell.add_theme_stylebox_override("panel",MATERIAL.slot_style())
		row.add_child(cell)
		var stack: VBoxContainer=VBoxContainer.new()
		stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
		stack.add_theme_constant_override("separation",0)
		cell.add_child(stack)
		if spec[0] in ["LMB","RMB"]:
			var art: TextureRect=TextureRect.new()
			art.custom_minimum_size=Vector2(42,27)
			art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.mouse_filter=Control.MOUSE_FILTER_IGNORE
			stack.add_child(art)
			weapon_views.append(art)
		var description: Label=_label(str(spec[1]),11)
		stack.add_child(description)
		if spec[0] in ["LMB","RMB"]:
			weapon_labels.append(description)
		if spec[0]=="N":
			dew_text=description
		stack.add_child(_label(str(spec[0]),11,Color("c4a684")))
	var header: HBoxContainer=hud.get_node("Overlay/InventoryPanel/Layout/Header") as HBoxContainer
	var close: Button=Button.new()
	close.text="×"
	close.tooltip_text="Close inventory · Esc"
	close.focus_mode=Control.FOCUS_NONE
	close.pressed.connect(Callable(hud,"close_inventory_view"))
	header.add_child(close)
	var inv: Control=overlay.get_node("InventoryPanel") as Control
	var eq: Control=overlay.get_node("EquipmentPanel") as Control
	inv.visibility_changed.connect(func():
		if inv.visible:
			call_deferred("layout_inventory"))
	eq.visibility_changed.connect(func():
		if eq.visible:
			call_deferred("layout_inventory"))
	inv.resized.connect(func():
		if inv.visible:
			call_deferred("layout_inventory"))
	eq.resized.connect(func():
		if eq.visible:
			call_deferred("layout_inventory"))
	hud.get_viewport().size_changed.connect(func(): call_deferred("layout_inventory"))
	call_deferred("layout_inventory")

func layout_inventory() -> void:
	if not is_instance_valid(overlay):
		return
	var inv: Control=overlay.get_node("InventoryPanel") as Control
	var eq: Control=overlay.get_node("EquipmentPanel") as Control
	var dims: Vector2=hud.get_viewport().get_visible_rect().size
	var left_size: Vector2=eq.size.max(eq.get_combined_minimum_size())
	var right_size: Vector2=inv.size.max(inv.get_combined_minimum_size())
	var fit: Dictionary=inventory_layout(dims,left_size,right_size)
	for panel in [eq,inv]:
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT,true)
		panel.scale=Vector2.ONE*float(fit["scale"])
		panel.position=fit["left"] if panel==eq else fit["right"]
		var trim: Control=panel.get_node_or_null("GothicEngraving") as Control
		if trim!=null:
			trim.global_position=panel.global_position
			trim.size=panel.size
			trim.scale=panel.scale

func bind_inventory(value: Node) -> void:
	if is_instance_valid(inventory) and inventory.equipment_changed.is_connected(_refresh_weapon):
		inventory.equipment_changed.disconnect(_refresh_weapon)
	inventory=value
	if is_instance_valid(inventory):
		inventory.equipment_changed.connect(_refresh_weapon)
	_refresh_weapon()

func _refresh_weapon() -> void:
	var item: GhostItemInstance=null
	if is_instance_valid(inventory):
		item=inventory.get_equipped("sword")
		if item==null:
			item=inventory.get_equipped("wand")
	for i in range(weapon_views.size()):
		weapon_views[i].texture=item.definition.icon if item!=null and item.definition!=null else null
		weapon_labels[i].text="Cast" if item!=null and item.get_slot()=="wand" and i==0 else ("Charge" if item!=null and item.get_slot()=="wand" else ("Light" if i==0 else "Heavy"))

func update_meter(stamina: bool,current: float,maximum: float) -> void:
	var label: Label=stamina_text if stamina else hp_text
	if is_instance_valid(label):
		var value: String="%d / %d"%[roundi(current),roundi(maximum)]
		if label.text!=value:
			label.text=value

func update_dew(current: int,maximum: int) -> void:
	if is_instance_valid(dew_text):
		var value: String="Dew %d/%d"%[current,maximum]
		if dew_text.text!=value:
			dew_text.text=value

func bind_room(view: Node2D,actor: Node2D) -> void:
	if is_instance_valid(map_view):
		(map_view.get_parent() as Control).visible=view!=null
		map_view.call("bind_room",view,actor)
