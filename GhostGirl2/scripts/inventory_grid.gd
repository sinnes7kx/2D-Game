extends Control
## D2 backpack: click item to lift; click an empty cell to place; right-click equip.
signal item_pick_requested(index: int)
signal item_place_requested(page: int, col: int, row: int)
signal item_cancel_requested
signal item_activated(index: int)
signal item_hovered(index: int)
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const SLOT_FRAME=preload("res://scripts/ui/prismatic_slot_frame.gd")
const CELL: float = 46.0
const COLS: int = 10
const ROWS: int = 6
var inventory = null
var page: int = 0
var selected_index: int = -1
var cursor_index: int = -1
var hover_index: int = -1
var hover_cell: Vector2i = Vector2i(-1,-1)

func _display_icon(item: Variant) -> Texture2D:
	if item == null or item.definition == null or item.definition.icon == null:
		return null
	# Keep the real icon in inventory slots. The mythic flipped-icon indicator
	# remains available in the details/appearance UI instead of replacing the
	# source art and turning some imported icons into white boxes.
	return item.definition.icon


func _ready() -> void:
	custom_minimum_size = Vector2(COLS * CELL, ROWS * CELL)
	mouse_filter = Control.MOUSE_FILTER_STOP

func setup(source: Node) -> void:
	if is_instance_valid(inventory) and inventory.contents_changed.is_connected(_refresh_prismatic_slots):
		inventory.contents_changed.disconnect(_refresh_prismatic_slots)
	if is_instance_valid(inventory) and inventory.contents_changed.is_connected(queue_redraw):
		inventory.contents_changed.disconnect(queue_redraw)
	inventory = source
	if not inventory.contents_changed.is_connected(_refresh_prismatic_slots):
		inventory.contents_changed.connect(_refresh_prismatic_slots)
	_refresh_prismatic_slots()
	if not inventory.contents_changed.is_connected(queue_redraw):
		inventory.contents_changed.connect(queue_redraw)
	queue_redraw()

func set_page(next_page: int) -> void:
	var next: int=clampi(next_page,0,7)
	if page==next:
		return
	page=next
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
			if floori(float(pos.y)/float(ROWS))!=page:
				continue
			var footprint: Vector2i=inventory.get_item_size(item)
			var origin: Vector2=Vector2(pos.x,pos.y-page*ROWS)*CELL
			var bounds: Rect2=Rect2(origin+Vector2(2,2),Vector2(footprint)*CELL-Vector2(6,6))
			var key: String="PrismaticSlot_"+str(index)
			if SLOT_FRAME.bind(self,key,bounds,item):
				active[key]=true
	for child in get_children():
		if str(child.name).begins_with("PrismaticSlot_") and not active.has(str(child.name)):
			child.hide()
			remove_child(child)
			child.queue_free()

func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(int(floor(point.x / CELL)), int(floor(point.y / CELL)))

func _gui_input(event: InputEvent) -> void:
	if inventory == null:
		return
	if event is InputEventMouseMotion:
		var cell: Vector2i = _cell_at(event.position)
		if hover_cell!=cell:
			hover_cell=cell
			queue_redraw()
		var index: int = inventory.get_grid_index(page, cell.x, cell.y)
		if index != hover_index:
			hover_index = index
			item_hovered.emit(index)
	if event is InputEventMouseButton and event.pressed:
		var cell: Vector2i = _cell_at(event.position)
		if cell.x < 0 or cell.y < 0 or cell.x >= COLS or cell.y >= ROWS:
			return
		var index: int = inventory.get_grid_index(page, cell.x, cell.y)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if cursor_index >= 0:
				item_place_requested.emit(page, cell.x, cell.y)
			elif index >= 0:
				item_pick_requested.emit(index)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if cursor_index >= 0:
				item_cancel_requested.emit()
			elif index >= 0:
				item_activated.emit(index)
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_index = -1
		hover_cell=Vector2i(-1,-1)
		queue_redraw()
		item_hovered.emit(-1)

func _draw() -> void:
	for r in range(ROWS):
		for c in range(COLS):
			var rect: Rect2 = Rect2(Vector2(c, r) * CELL, Vector2(CELL - 2, CELL - 2))
			MATERIAL.draw_slot(self,rect,Color.WHITE,1.0,hover_cell==Vector2i(c,r) and cursor_index<0)
	if inventory == null:
		return
	for index in range(inventory.contents.size()):
		var item: Variant = inventory.get_item(index)
		var pos: Vector2i = inventory.get_position(index)
		var footprint: Vector2i = inventory.get_item_size(item)
		if int(floor(float(pos.y) / float(ROWS))) != page:
			continue
		var origin: Vector2 = Vector2(pos.x, pos.y - page * ROWS) * CELL
		var bounds: Rect2 = Rect2(origin + Vector2(2, 2), Vector2(footprint.x, footprint.y) * CELL - Vector2(6, 6))
		var rarity: Color = item.quality_color()
		var selected: bool = index == selected_index
		var held: bool = index == cursor_index
		MATERIAL.draw_item_well(self,bounds,rarity,0.67 if held else 1.0,selected or (hover_index==index and not held))
		if not held and item.definition != null and item.definition.icon != null:
			var shown_icon: Texture2D = _display_icon(item)
			MATERIAL.draw_item_icon(self,shown_icon,bounds)
		if held:
			draw_string(get_theme_default_font(), bounds.position + Vector2(5, bounds.size.y * 0.5), "HELD", HORIZONTAL_ALIGNMENT_CENTER, bounds.size.x - 8, 12, Color(0.96, 0.82, 0.66))
		# Names remain in the full hover tooltip; the grid prioritizes art.
		if not held and item.visual_border_tier()!=2:
			MATERIAL.draw_palette_trim(self,bounds,item)
		MATERIAL.draw_sockets(self,bounds,item,0.67 if held else 1.0)

	if cursor_index>=0 and hover_cell.x>=0 and hover_cell.y>=0 and hover_cell.x<COLS and hover_cell.y<ROWS:
		var item: GhostItemInstance = inventory.get_item(cursor_index)
		if item!=null:
			var plan: Dictionary = inventory.placement_v284(cursor_index,page,hover_cell.x,hover_cell.y)
			var rect: Rect2 = Rect2(Vector2(hover_cell)*CELL,Vector2(inventory.get_item_size(item))*CELL-Vector2.ONE*2)
			var tint: Color = Color(0.35,0.68,0.40,0.30) if bool(plan.get("ok",false)) else Color(0.82,0.27,0.29,0.33)
			draw_rect(rect,tint)
			draw_rect(rect,tint.lightened(0.25),false,2.0)
