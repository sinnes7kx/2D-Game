extends Node
## Existing HUD and inventory remain authoritative for controls and gameplay.
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const THEME = preload("res://scripts/gothic_ui_v273.gd")
const MAP = preload("res://scripts/ui/room_minimap.gd")
const HOOK_ICON = preload("res://assets/ui/reliquary/rose_hook.png")
const DEW_ICON = preload("res://assets/ui/reliquary/blood_dew.png")
const SKILLS=preload("res://scripts/unique_specials_v261.gd")
const ACTIONS: Array[String] = ["skill_special","hook_object","use_dew","skill_reserved"]
const BAR_WIDTH: float=324.0
const BAR_HEIGHT: float=106.0
var hook_icon: TextureRect
var technique_icon: TextureRect
var technique_cell: PanelContainer
var key_font: SystemFont
var hud: CanvasLayer
var overlay: Control
var map_view: Control
var hp_text: Label
var portrait_frame: PanelContainer
var portrait_rose: TextureRect
var stamina_text: Label
var dew_text: Label
var action_keys: Array[Label]=[]
var dew_icon: TextureRect
var inventory: Node
var tabs: PanelContainer
var tab_buttons: Array[Button]=[]
var action_strip: PanelContainer
var map_frame: PanelContainer
var active_tab: int=0 # backpack first
var layout_compact: bool=false
var layout_busy: bool=false
var room_bound: bool=false

# Always keep both views on the same screen, including small windows.
# Natural unequal widths preserve the character column instead of stretching it.
static func inventory_layout(screen: Vector2,left_size: Vector2,right_size: Vector2,_tab: int=0) -> Dictionary:
	var gap: float=10.0
	var margin: float=12.0
	var top: float=20.0
	var high: float=maxf(left_size.y,right_size.y)
	var fit: float=minf(1.18,minf(maxf(1.0,screen.x-2.0*margin-gap)/maxf(1.0,left_size.x+right_size.x),maxf(1.0,screen.y-top-margin)/maxf(1.0,high)))
	var x: float=screen.x-margin-right_size.x*fit
	return {"scale":fit,"left":Vector2(x-gap-left_size.x*fit,top),"right":Vector2(x,top),"compact":false}

# Use the inverse canvas transform, not an unscaled rect, for item drops.
static func contains_screen_point(panel: Control,point: Vector2) -> bool:
	return is_instance_valid(panel) and panel.is_visible_in_tree() and Rect2(Vector2.ZERO,panel.size).has_point(panel.get_global_transform_with_canvas().affine_inverse()*point)

func _rect(control: Control,preset: int,offsets: Rect2) -> void:
	control.set_anchors_and_offsets_preset(preset)
	control.offset_left=offsets.position.x
	control.offset_top=offsets.position.y
	control.offset_right=offsets.end.x
	control.offset_bottom=offsets.end.y

# Bottom-left cluster, clear of the utility row (top at -54) and action strip.
# On narrow screens lift the entire cluster above the center strip.
static func resource_layout(screen_width: float) -> Dictionary:
	var strip_width: float=action_strip_width(screen_width)
	var strip_left: float=(screen_width-strip_width)*0.5
	var lift: float=54.0 if strip_left<330.0 else 0.0
	return {
		"frame":Rect2(13,-211-lift,126,138),
		"portrait":Rect2(20,-204-lift,112,124),
		"rose":Rect2(13,-221-lift,126,28),
		"health":Rect2(143,-151-lift,168,18),
		"stamina":Rect2(143,-102-lift,168,12),
		"carrying":Rect2(19,-251-lift,330,22),
		"pickup":Rect2(19,-279-lift,375,24),
		"dew":Rect2(143,-70-lift,82,16)
	}

func layout_resources(screen_width: float) -> void:
	var regions: Dictionary=resource_layout(screen_width)
	_rect(portrait_frame,Control.PRESET_BOTTOM_LEFT,regions["frame"])
	_rect(overlay.get_node("ExpressionPortrait") as Control,Control.PRESET_BOTTOM_LEFT,regions["portrait"])
	_rect(portrait_rose,Control.PRESET_BOTTOM_LEFT,regions["rose"])
	_rect(overlay.get_node("HealthMeter") as Control,Control.PRESET_BOTTOM_LEFT,regions["health"])
	_rect(overlay.get_node("StaminaMeter") as Control,Control.PRESET_BOTTOM_LEFT,regions["stamina"])
	_rect(overlay.get_node("CarryingHint") as Control,Control.PRESET_BOTTOM_LEFT,regions["carrying"])
	_rect(overlay.get_node("PickupToast") as Control,Control.PRESET_BOTTOM_LEFT,regions["pickup"])
	_rect(overlay.get_node("HealingDew") as Control,Control.PRESET_BOTTOM_LEFT,regions["dew"])

# Five equal cells, sized to match the original compact Pack cell.
static func action_strip_width(screen_width: float) -> float:
	return minf(BAR_WIDTH,maxf(1.0,screen_width-24.0))

static func action_cell(index: int) -> Rect2:
	return Rect2(0.013+float(clampi(index,0,3))*0.245,0.07,0.237,0.86)

# Artwork uses the entire inner cell; the key overlays it instead of reserving a row.
static func action_icon_region(_index: int) -> Rect2:
	return Rect2(0,0,1,1)

static func action_hotkey_region() -> Rect2:
	return Rect2(0,0,1,0.24)

const ACTION_ART_INSET: float=2.0
const ACTION_HOTKEY_LAYER: int=1

static func action_key(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			match event.button_index:
				MOUSE_BUTTON_LEFT: return "LMB"
				MOUSE_BUTTON_RIGHT: return "RMB"
				MOUSE_BUTTON_MIDDLE: return "MMB"
		if event is InputEventKey:
			var code: int=event.physical_keycode if event.physical_keycode!=0 else event.keycode
			if code!=0:
				return OS.get_keycode_string(code)
	return "—"

static func _anchor_region(control: Control,region: Rect2) -> void:
	control.set_anchor(SIDE_LEFT,region.position.x)
	control.set_anchor(SIDE_TOP,region.position.y)
	control.set_anchor(SIDE_RIGHT,region.end.x)
	control.set_anchor(SIDE_BOTTOM,region.end.y)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		control.set_offset(side,0.0)

func _plate(name_text: String) -> PanelContainer:
	var panel: PanelContainer=PanelContainer.new()
	panel.name=name_text
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.theme=THEME.shared_theme()
	panel.add_theme_stylebox_override("panel",MATERIAL.plate(Color("100d12"),Color("a8959e"),7,true))
	return panel

func _label(text_value: String,points: int=13,ink: Color=Color("eeeae6")) -> Label:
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
	portrait_frame=face_frame
	face_frame.add_theme_stylebox_override("panel",MATERIAL.slot_style(Color.WHITE,4.0))
	overlay.add_child(face_frame)
	overlay.move_child(face_frame,portrait.get_index())
	portrait.modulate=Color.WHITE
	var rose: TextureRect=TextureRect.new()
	portrait_rose=rose
	rose.name="PortraitRose"
	rose.texture=MATERIAL.kit_texture("rose")
	rose.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rose.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rose.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.add_child(rose)
	var hp: ProgressBar=overlay.get_node("HealthMeter") as ProgressBar
	var sp: ProgressBar=overlay.get_node("StaminaMeter") as ProgressBar
	for bar in [hp,sp]:
		# Horizontal native Range bars retain all existing health/stamina updates.
		var background: StyleBoxFlat=THEME.plate(Color("171717"),Color("999997"),1,0)
		background.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("background",background)
		bar.add_theme_stylebox_override("fill",MATERIAL.meter_fill(bar==sp))
		bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
		bar.show_percentage=false
	hp_text=_label("",13,Color("f5efea"))
	stamina_text=_label("",12,Color("e1e1df"))
	for bar in [hp,sp]:
		var title: Label=_label("STAMINA" if bar==sp else "HEALTH",11,Color("e6e3df"))
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		bar.add_child(title)
		_anchor_region(title,Rect2(0,0,0.5,0))
		title.offset_top=-19.0
		title.offset_bottom=-2.0
		var amount: Label=stamina_text if bar==sp else hp_text
		bar.add_child(amount)
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		_anchor_region(amount,Rect2(0.5,0,0.5,0))
		amount.offset_top=-19.0
		amount.offset_bottom=-2.0
	layout_resources(hud.get_viewport().get_visible_rect().size.x)
	# Charge count is outside the skill windows, near the health jewel.
	dew_text=overlay.get_node("HealingDew") as Label
	dew_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	dew_text.add_theme_font_size_override("font_size",11)
	dew_text.text="Dew"
	dew_text.show()
	var location: Label=overlay.get_node("LocationLabel") as Label
	_rect(location,Control.PRESET_TOP_RIGHT,Rect2(-244,7,230,25))
	THEME.title(location)
	location.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	location.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	location.modulate.a=1.0
	_rect(overlay.get_node("VigilStatus") as Control,Control.PRESET_TOP_LEFT,Rect2(17,15,500,24))
	_rect(overlay.get_node("ContextHint") as Control,Control.PRESET_CENTER_BOTTOM,Rect2(-180,-154,360,26))
	_rect(overlay.get_node("LockHint") as Control,Control.PRESET_CENTER_BOTTOM,Rect2(-180,-179,360,24))
	map_frame=_plate("MapFrame")
	overlay.add_child(map_frame)
	map_frame.add_theme_stylebox_override("panel",MATERIAL.panel_style(Color("242027"),Color("b3a5b0"),12))
	THEME.frame(map_frame)
	map_frame.z_index=80
	map_frame.mouse_filter=Control.MOUSE_FILTER_STOP
	_rect(map_frame,Control.PRESET_CENTER,Rect2(-290,-260,580,520))
	var map_layout: VBoxContainer=VBoxContainer.new()
	map_frame.add_child(map_layout)
	var map_header: HBoxContainer=HBoxContainer.new()
	map_layout.add_child(map_header)
	var map_title: Label=_label("ROOM MAP",22)
	map_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map_header.add_child(map_title)
	var map_close: Button=Button.new()
	THEME.style_close(map_close)
	map_close.pressed.connect(map_frame.hide)
	map_header.add_child(map_close)
	map_view=MAP.new()
	map_layout.add_child(map_view)
	map_view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	map_view.custom_minimum_size=Vector2(320,220)
	map_layout.add_child(_label("Gold squares: exits   ·   Pale arrow: you",15))
	map_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map_frame.hide()
	action_strip=_plate("ActionStrip")
	var strip: PanelContainer=action_strip
	overlay.add_child(strip)
	strip.add_theme_stylebox_override("panel",MATERIAL.compact_panel_style(4))
	THEME.frame(strip)
	_rect(strip,Control.PRESET_CENTER_BOTTOM,Rect2(-BAR_WIDTH*0.5,-113,BAR_WIDTH,BAR_HEIGHT))
	var surface: Control=Control.new()
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.add_child(surface)
	key_font=SystemFont.new()
	key_font.font_names=PackedStringArray(["Noto Sans","DejaVu Sans","Arial"])
	key_font.font_weight=700
	var hook_art: Texture2D=cropped_icon(HOOK_ICON)
	for i in range(ACTIONS.size()):
		var cell: PanelContainer=PanelContainer.new()
		cell.name="SkillSlot"+str(i+1)
		cell.add_theme_stylebox_override("panel",MATERIAL.action_slot_style(Color.WHITE,ACTION_ART_INSET))
		cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
		surface.add_child(cell)
		_anchor_region(cell,action_cell(i))
		var content: Control=Control.new()
		content.mouse_filter=Control.MOUSE_FILTER_IGNORE
		cell.add_child(content)
		var art: TextureRect=TextureRect.new()
		art.name="SkillIcon"
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		content.add_child(art)
		_anchor_region(art,action_icon_region(i))
		match i:
			0:
				technique_icon=art
				technique_cell=cell
			1:
				art.texture=hook_art
				hook_icon = art
			2:
				art.texture=cropped_icon(DEW_ICON)
				dew_icon=art
		var key: Label=_label(["1","2","4","5"][i],17,Color("f0ede8"))
		key.name="Hotkey"
		key.add_theme_font_override("font",key_font)
		# Explicit foreground layer and dark outline keep the numeral legible
		# over bright item pixels without obscuring the rest of the artwork.
		key.z_index=ACTION_HOTKEY_LAYER
		key.add_theme_color_override("font_outline_color",Color("100a12"))
		key.add_theme_constant_override("outline_size",5)
		content.add_child(key)
		_anchor_region(key,action_hotkey_region())
		action_keys.append(key)
	_refresh_weapon()
	tabs=_plate("InventoryPageTabs")
	overlay.add_child(tabs)
	tabs.z_index=35
	_rect(tabs,Control.PRESET_TOP_RIGHT,Rect2(-318,12,304,38))
	var tab_row: HBoxContainer=HBoxContainer.new()
	tabs.add_child(tab_row)
	for i in range(2):
		var button: Button=Button.new()
		button.text="Backpack" if i==0 else "Equipment"
		button.tooltip_text="Switch inventory page · Ctrl+Tab"
		button.toggle_mode=true
		button.focus_mode=Control.FOCUS_NONE
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab_row.add_child(button)
		button.pressed.connect(_select_tab.bind(i))
		tab_buttons.append(button)
	var tab_close: Button=Button.new()
	THEME.style_close(tab_close)
	tab_close.tooltip_text="Close inventory · Esc"
	tab_close.focus_mode=Control.FOCUS_NONE
	tab_close.pressed.connect(Callable(hud,"close_inventory_view"))
	tab_row.add_child(tab_close)
	tabs.hide()
	var header: HBoxContainer=hud.get_node("Overlay/InventoryPanel/Layout/Header") as HBoxContainer
	var close: Button=Button.new()
	THEME.style_close(close)
	close.tooltip_text="Close inventory · Esc"
	close.focus_mode=Control.FOCUS_NONE
	close.pressed.connect(Callable(hud,"close_inventory_view"))
	header.add_child(close)
	var inv: Control=overlay.get_node("InventoryPanel") as Control
	var eq: Control=overlay.get_node("EquipmentPanel") as Control
	inv.visibility_changed.connect(func():
		if not layout_busy:
			call_deferred("layout_inventory"))
	eq.visibility_changed.connect(func():
		if not layout_busy:
			call_deferred("layout_inventory"))
	inv.resized.connect(func():
		if inv.visible and not layout_busy:
			call_deferred("layout_inventory"))
	eq.resized.connect(func():
		if eq.visible and not layout_busy:
			call_deferred("layout_inventory"))
	hud.get_viewport().size_changed.connect(func(): call_deferred("layout_inventory"))
	call_deferred("layout_inventory")

func set_rose_hook_available(available: bool) -> void:
	if is_instance_valid(hook_icon):
		hook_icon.visible = available
	if action_keys.size() > 1:
		action_keys[1].visible = available

func can_cycle_inventory_tab() -> bool:
	return is_instance_valid(tabs) and tabs.visible and layout_compact

func cycle_inventory_tab() -> void:
	if can_cycle_inventory_tab():
		_select_tab(1-active_tab)

# Only a transition which hides a previously visible panel invalidates its
# pointer/focus context. Resizing within the same mode is not a cancellation.
static func hides_inventory_panel(backpack_visible: bool,equipment_visible: bool,compact: bool,tab: int) -> bool:
	return compact and ((backpack_visible and tab==1) or (equipment_visible and tab==0))

func _select_tab(index: int) -> void:
	if active_tab!=index:
		# A held item is only a cursor reference; cancel it before changing
		# pages so it cannot accidentally drop through the hidden panel.
		hud.call("_cancel_cursor_item")
		hud.call("dismiss_item_hover")
	active_tab=index
	layout_inventory()

func open_inventory(tab: int=0) -> void:
	active_tab=clampi(tab,0,1)
	var inv: Control=overlay.get_node("InventoryPanel") as Control
	var eq: Control=overlay.get_node("EquipmentPanel") as Control
	# Decide which page is visible before activating the equipment viewport.
	# Compact backpack opening must not build the hidden character preview.
	inv.call("refresh")
	eq.call("refresh")
	layout_inventory(true)

func layout_inventory(opening: bool=false) -> void:
	if not is_instance_valid(overlay) or layout_busy:
		return
	layout_busy=true
	var inv: Control=overlay.get_node("InventoryPanel") as Control
	var eq: Control=overlay.get_node("EquipmentPanel") as Control
	var opened: bool=opening or inv.visible or eq.visible
	var dims: Vector2=hud.get_viewport().get_visible_rect().size
	layout_resources(dims.x)
	var bar_width: float=action_strip_width(dims.x)
	_rect(action_strip,Control.PRESET_CENTER_BOTTOM,Rect2(-bar_width*0.5,-113,bar_width,BAR_HEIGHT))
	var left_size: Vector2=eq.get_combined_minimum_size()
	var right_size: Vector2=inv.get_combined_minimum_size()
	if not eq.size.is_equal_approx(left_size):
		eq.size=left_size
	if not inv.size.is_equal_approx(right_size):
		inv.size=right_size
	var fit: Dictionary=inventory_layout(dims,left_size,right_size,active_tab)
	var compact: bool=bool(fit["compact"])
	if opened and hides_inventory_panel(inv.visible,eq.visible,compact,active_tab):
		# Retire hover/held references before hiding a panel on viewport resize.
		# Cancel only the cursor reservation, never a stored item.
		hud.call("_cancel_cursor_item")
		hud.call("dismiss_item_hover")
		var focus: Control=hud.get_viewport().gui_get_focus_owner()
		var hidden: Control=eq if active_tab==0 else inv
		if is_instance_valid(focus) and (focus==hidden or hidden.is_ancestor_of(focus)):
			focus.release_focus()
	layout_compact=compact
	tabs.visible=opened and compact
	action_strip.visible=not opened
	if opened:
		map_frame.hide()
	(overlay.get_node("LocationLabel") as Control).visible=not (opened and compact)
	for i in range(tab_buttons.size()):
		tab_buttons[i].set_pressed_no_signal(i==active_tab)
	if opened:
		inv.visible=true
		eq.visible=true
	for panel in [eq,inv]:
		panel.set_anchors_preset(Control.PRESET_TOP_LEFT,true)
		panel.scale=Vector2.ONE*float(fit["scale"])
		panel.position=fit["left"] if panel==eq else fit["right"]
		var trim: Control=panel.get_node_or_null("GothicEngraving") as Control
		if trim!=null and trim.top_level:
			trim.global_position=panel.global_position
			trim.size=panel.size
			trim.scale=panel.scale
	if eq.visible:
		eq.call("_place_stats")
	layout_busy=false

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
	if is_instance_valid(technique_icon):
		var present: bool=not SKILLS.kind(item).is_empty() and not SKILLS.label(item).is_empty()
		technique_icon.texture=cropped_icon(item.definition.icon) if present else null
		technique_icon.modulate=Color.WHITE
		technique_cell.add_theme_stylebox_override("panel",MATERIAL.action_slot_style(Color("e0dedb") if present else Color.WHITE,ACTION_ART_INSET))

# Crop transparent padding from actual existing authored inventory art.
static func cropped_icon(source: Texture2D) -> Texture2D:
	if source==null:
		return null
	var result: AtlasTexture=AtlasTexture.new()
	result.atlas=source
	result.region=MATERIAL.icon_region(source)
	result.filter_clip=true
	return result

func update_ranged_recovery(remaining: float,ranged: bool) -> void:
	# No normal attack cells; never replace the numbered hotkey with a timer.
	if is_instance_valid(technique_icon):
		technique_icon.modulate=Color(0.66,0.66,0.72,0.85) if ranged and remaining>0.0 else Color.WHITE

func update_meter(stamina: bool,current: float,maximum: float) -> void:
	var label: Label=stamina_text if stamina else hp_text
	if is_instance_valid(label):
		var value: String="%d / %d"%[roundi(current),roundi(maximum)]
		if label.text!=value:
			label.text=value

func update_dew(current: int,maximum: int) -> void:
	if is_instance_valid(dew_text):
		var value: String="Dew %d/%d"%[current,maximum]
		if is_instance_valid(dew_icon):
			dew_icon.modulate=Color.WHITE if current>0 else Color(0.48,0.42,0.44,0.65)
		if dew_text.text!=value:
			dew_text.text=value

func map_is_open() -> bool:
	return is_instance_valid(map_frame) and map_frame.visible

func toggle_map() -> void:
	if not room_bound or not is_instance_valid(map_frame):
		return
	if map_frame.visible:
		map_frame.hide()
		return
	var screen: Vector2=hud.get_viewport().get_visible_rect().size
	var extent: Vector2=Vector2(minf(680.0,screen.x-30.0),minf(580.0,screen.y-40.0))
	_rect(map_frame,Control.PRESET_CENTER,Rect2(-extent*0.5,extent))
	map_frame.show()

func bind_room(view: Node2D,actor: Node2D) -> void:
	room_bound=view!=null
	if is_instance_valid(map_view):
		if view==null:
			map_frame.hide()
		map_view.call("bind_room",view,actor)
		layout_inventory()
