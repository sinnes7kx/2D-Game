extends Control
## D2 backpack: click to lift/place; Ctrl-click equip/unequip; right-click cancel.
signal item_pick_requested(index: int)
signal item_place_requested(page: int, col: int, row: int)
signal item_cancel_requested
signal item_activated(index: int)
signal item_hovered(index: int)
signal item_context_requested(index: int)
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const SLOT_FRAME=preload("res://scripts/ui/prismatic_slot_frame.gd")
const INPUT = preload("res://scripts/ui/input_policy.gd")
const CELL: float = 46.0
const ITEM_GUTTER: float = 3.0
const COLS: int = 11
const ROWS: int = 6
var inventory = null
var page: int = 0
var selected_index: int = -1
var cursor_index: int = -1
var hover_index: int = -1
var hover_cell: Vector2i = Vector2i(-1,-1)
var hover_outline: Panel
var hover_style: StyleBoxFlat
var valid_style: StyleBoxFlat
var blocked_style: StyleBoxFlat
var move_feedback: Panel
var move_fade: Tween
var key_cell: Vector2i = Vector2i.ZERO

func _display_icon(item: Variant) -> Texture2D:
	if item == null or item.definition == null:
		return null
	# Keep the real icon in inventory slots. The mythic flipped-icon indicator
	# remains available in the details/appearance UI instead of replacing the
	# source art and turning some imported icons into white boxes.
	return preload("res://scripts/ui/weapon_icon_v357.gd").texture(item.definition)


func _ready() -> void:
	custom_minimum_size = Vector2(COLS * CELL, ROWS * CELL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	focus_entered.connect(func(): _focus_cell(key_cell))
	focus_exited.connect(_clear_hover)
	hover_outline=Panel.new()
	hover_outline.name="HoverOutline"
	hover_outline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hover_outline.z_index=2
	hover_style=_outline_style(Color(0.87,0.74,0.54,0.07),Color("dfbd89"))
	valid_style=_outline_style(Color(0.35,0.68,0.40,0.30),Color("91c99a"))
	blocked_style=_outline_style(Color(0.82,0.27,0.29,0.33),Color("e9a1a1"))
	add_child(hover_outline)
	hover_outline.hide()
	move_feedback=Panel.new()
	move_feedback.mouse_filter=Control.MOUSE_FILTER_IGNORE
	move_feedback.z_index=3
	move_feedback.add_theme_stylebox_override("panel",_outline_style(Color(0.76,0.57,0.30,0.16),Color("dfbd89")))
	add_child(move_feedback)
	move_feedback.hide()
	visibility_changed.connect(_on_grid_visibility_changed)

func _on_grid_visibility_changed() -> void:
	if not is_visible_in_tree():
		_clear_hover()

func _clear_hover() -> void:
	var had_hover: bool = hover_index >= 0
	hover_index = -1
	hover_cell = Vector2i(-1,-1)
	_update_hover_outline()
	if had_hover:
		item_hovered.emit(-1)

func show_placement(at_page: int, col: int, row: int, footprint: Vector2i) -> void:
	if page != at_page or not is_visible_in_tree():
		return
	if is_instance_valid(move_fade):
		move_fade.kill()
	move_feedback.position=Vector2(col,row)*CELL+Vector2.ONE*ITEM_GUTTER
	move_feedback.size=Vector2(footprint)*CELL-Vector2.ONE*ITEM_GUTTER*2.0
	move_feedback.modulate.a=1.0
	move_feedback.show()
	move_fade=create_tween()
	move_fade.tween_property(move_feedback,"modulate:a",0.0,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	move_fade.tween_callback(move_feedback.hide)

static func _outline_style(fill: Color,border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=border
	style.set_border_width_all(2)
	return style

func _update_hover_outline() -> void:
	if not is_instance_valid(hover_outline):
		return
	if inventory==null or hover_cell.x<0 or hover_cell.y<0 or hover_cell.x>=COLS or hover_cell.y>=ROWS:
		hover_outline.hide()
		return
	var bounds: Rect2=Rect2(Vector2(hover_cell)*CELL,Vector2.ONE*(CELL-2.0))
	var style: StyleBoxFlat=hover_style
	if cursor_index>=0:
		var held: GhostItemInstance=inventory.get_item(cursor_index)
		if held==null:
			hover_outline.hide()
			return
		var plan: Dictionary=inventory.placement_v284(cursor_index,page,hover_cell.x,hover_cell.y)
		bounds.size=Vector2(inventory.get_item_size(held))*CELL-Vector2.ONE*2.0
		style=valid_style if bool(plan.get("ok",false)) else blocked_style
	else:
		var index: int=inventory.get_grid_index(page,hover_cell.x,hover_cell.y)
		var item: GhostItemInstance=inventory.get_item(index) if index>=0 else null
		if item!=null:
			var pos: Vector2i=inventory.get_position(index)
			bounds=Rect2(Vector2(pos.x,pos.y-page*ROWS)*CELL+Vector2.ONE*ITEM_GUTTER,Vector2(inventory.get_item_size(item))*CELL-Vector2.ONE*ITEM_GUTTER*2.0)
	bounds=bounds.intersection(Rect2(Vector2.ZERO,Vector2(COLS,ROWS)*CELL))
	if not bounds.has_area():
		hover_outline.hide()
		return
	hover_outline.position=bounds.position
	hover_outline.size=bounds.size
	hover_outline.add_theme_stylebox_override("panel",style)
	hover_outline.show()

func setup(source: Node) -> void:
	if is_instance_valid(inventory) and inventory.contents_changed.is_connected(_refresh_prismatic_slots):
		inventory.contents_changed.disconnect(_refresh_prismatic_slots)
	if is_instance_valid(inventory) and inventory.contents_changed.is_connected(queue_redraw):
		inventory.contents_changed.disconnect(queue_redraw)
	_clear_hover()
	inventory = source
	if not inventory.contents_changed.is_connected(_refresh_prismatic_slots):
		inventory.contents_changed.connect(_refresh_prismatic_slots)
	_refresh_prismatic_slots()
	if not inventory.contents_changed.is_connected(queue_redraw):
		inventory.contents_changed.connect(queue_redraw)
	queue_redraw()

func set_page(_next_page: int) -> void:
	var next: int=0
	if page==next:
		return
	page=next
	_clear_hover()
	_refresh_prismatic_slots()
	queue_redraw()

func set_selected(index: int) -> void:
	if selected_index==index:
		return
	selected_index=index
	queue_redraw()

func set_cursor_item(index: int) -> void:
	if cursor_index==index:
		return
	cursor_index = index
	_refresh_prismatic_slots()
	if has_focus():
		_focus_cell(key_cell)
	queue_redraw()

func _refresh_prismatic_slots() -> void:
	var active: Dictionary={}
	if is_instance_valid(inventory):
		for index in range(inventory.contents.size()):
			if index==cursor_index:
				continue
			var item: Variant=inventory.get_item(index)
			if item==null or item.visual_border_tier()!=2:
				continue
			var pos: Vector2i=inventory.get_position(index)
			if pos.x<0 or pos.y<0 or floori(float(pos.y)/float(ROWS))!=page:
				continue
			var footprint: Vector2i=inventory.get_item_size(item)
			var origin: Vector2=Vector2(pos.x,pos.y-page*ROWS)*CELL
			var bounds: Rect2=Rect2(origin+Vector2.ONE*ITEM_GUTTER,Vector2(footprint)*CELL-Vector2.ONE*ITEM_GUTTER*2.0)
			var key: String="PrismaticSlot_"+str(index)
			if SLOT_FRAME.bind(self,key,bounds,item):
				active[key]=true
	for child in get_children():
		if str(child.name).begins_with("PrismaticSlot_") and not active.has(str(child.name)):
			child.hide()
			remove_child(child)
			child.queue_free()
	_update_hover_outline()

func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(int(floor(point.x / CELL)), int(floor(point.y / CELL)))

func _focus_cell(cell: Vector2i) -> void:
	if inventory==null:
		return
	key_cell=INPUT.clamp_cell(cell,COLS,ROWS)
	hover_cell=key_cell
	_update_hover_outline()
	var index: int=inventory.get_grid_index(page,key_cell.x,key_cell.y) if cursor_index<0 else -1
	if index!=hover_index:
		hover_index=index
		item_hovered.emit(index)

func activate_cell(cell: Vector2i,equip_modifier: bool=false) -> void:
	if inventory==null or cell!=INPUT.clamp_cell(cell,COLS,ROWS):
		return
	var index: int=inventory.get_grid_index(page,cell.x,cell.y)
	if cursor_index>=0:
		item_place_requested.emit(page,cell.x,cell.y)
	elif index>=0:
		if equip_modifier:
			item_activated.emit(index)
		else:
			item_pick_requested.emit(index)

func _gui_input(event: InputEvent) -> void:
	if inventory == null:
		return
	if has_focus() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		var step: Vector2i=INPUT.grid_direction(event)
		if step!=Vector2i.ZERO:
			_focus_cell(key_cell+step)
			accept_event()
			return
		if event.is_action_pressed("ui_accept"):
			activate_cell(key_cell,event is InputEventKey and event.ctrl_pressed)
			accept_event()
			return
		if event.is_action_pressed("ui_cancel"):
			if cursor_index>=0:
				item_cancel_requested.emit()
			else:
				release_focus()
			accept_event()
			return
	if event is InputEventMouseMotion:
		if has_focus():
			release_focus()
		var cell: Vector2i = _cell_at(event.position)
		if hover_cell!=cell:
			hover_cell=cell
			_update_hover_outline()
		var index: int = inventory.get_grid_index(page, cell.x, cell.y) if cursor_index < 0 and cell.x >= 0 and cell.y >= 0 and cell.x < COLS and cell.y < ROWS else -1
		if index != hover_index:
			hover_index = index
			item_hovered.emit(index)
	if event is InputEventMouseButton and event.pressed:
		var cell: Vector2i = _cell_at(event.position)
		if cell.x < 0 or cell.y < 0 or cell.x >= COLS or cell.y >= ROWS:
			return
		if has_focus():
			release_focus()
		if event.button_index == MOUSE_BUTTON_LEFT:
			activate_cell(cell,event.ctrl_pressed)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if cursor_index >= 0:
				item_cancel_requested.emit()
			elif not event.shift_pressed:
				var index: int=inventory.get_grid_index(page,cell.x,cell.y)
				if index>=0:
					item_context_requested.emit(index)
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not has_focus():
		_clear_hover()

func _draw() -> void:
	for r in range(ROWS):
		for c in range(COLS):
			var rect: Rect2 = Rect2(Vector2(c, r) * CELL, Vector2(CELL, CELL))
			MATERIAL.draw_clean_grid_cell(self,rect.grow(-1.5))
	if inventory == null:
		return
	for index in range(inventory.contents.size()):
		var pos: Vector2i = inventory.get_position(index)
		if pos.x<0 or pos.y<0 or int(floor(float(pos.y) / float(ROWS))) != page:
			continue
		var item: Variant = inventory.get_item(index)
		var footprint: Vector2i = inventory.get_item_size(item)
		var origin: Vector2 = Vector2(pos.x, pos.y - page * ROWS) * CELL
		var bounds: Rect2 = Rect2(origin + Vector2.ONE*ITEM_GUTTER, Vector2(footprint.x, footprint.y) * CELL - Vector2.ONE*ITEM_GUTTER*2.0)
		var rarity: Color = item.quality_color()
		var selected: bool = index == selected_index
		var held: bool = index == cursor_index
		MATERIAL.draw_item_well(self,bounds,rarity,0.67 if held else 1.0,selected)
		if not held and item.definition != null:
			var shown_icon: Texture2D = _display_icon(item)
			if shown_icon!=null:
				MATERIAL.draw_item_icon(self,shown_icon,bounds.grow(-1.5))
			else:
				var label: String=str(item.definition.display_name).left(12)
				draw_string(get_theme_default_font(),bounds.position+Vector2(3,bounds.size.y*0.5),label,HORIZONTAL_ALIGNMENT_CENTER,bounds.size.x-6,10,Color("d9c7bc"))
		if held:
			draw_string(get_theme_default_font(), bounds.position + Vector2(5, bounds.size.y * 0.5), "HELD", HORIZONTAL_ALIGNMENT_CENTER, bounds.size.x - 8, 12, Color(0.96, 0.82, 0.66))
		# Names remain in the full hover tooltip; the grid prioritizes art.
		if not held and item.visual_border_tier()!=2:
			MATERIAL.draw_palette_trim(self,bounds,item)
		MATERIAL.draw_sockets(self,bounds,item,0.67 if held else 1.0)
