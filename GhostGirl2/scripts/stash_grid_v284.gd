extends Control
signal item_hovered(item: Variant,equipped: Variant)
signal item_hover_cleared
signal stash_page_changed(page: int)
signal finder_changed(matches: int, pages: int)
const FINDER = preload("res://scripts/v208_vault_filters.gd")
const INPUT = preload("res://scripts/ui/input_policy.gd")
## Two physical grids; the cursor reserves its source until a valid drop.
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const UI = preload("res://scripts/gothic_ui_v273.gd")
const CELL: float = 40.0
const STASH_ORIGIN: Vector2 = Vector2(0,30)
const BAG_ORIGIN: Vector2 = Vector2(510,30)
const ITEM_GUTTER: float = 3.0
var inventory: Node
var access: Callable
var stash_page: int = 0
var bag_page: int = 0
var held: GhostItemInstance
var held_stash: bool = false
var hovered: GhostItemInstance
var mouse: Vector2 = Vector2(-100,-100)
var note: Label
var tabs: Label
var finder_query: String = ""
var finder_items: Dictionary = {}
var finder_pages: Array[int] = []
var key_stash: bool=true
var key_cell: Vector2i=Vector2i.ZERO

func _ready() -> void:
	custom_minimum_size=Vector2(950,510)
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	focus_entered.connect(_update_key_target)
	focus_exited.connect(func():
		hovered=null
		item_hover_cleared.emit()
		queue_redraw())
	mouse_exited.connect(func():
		if has_focus():
			return
		mouse=Vector2(-100,-100)
		hovered=null
		item_hover_cleared.emit()
		queue_redraw())

func setup(source: Node,gate: Callable) -> void:
	if is_instance_valid(inventory) and inventory.contents_changed.is_connected(_refresh_finder):
		inventory.contents_changed.disconnect(_refresh_finder)
	inventory=source
	access=gate
	inventory.sync_stash_v284()
	inventory.contents_changed.connect(_refresh_finder)
	cancel()
	_refresh_finder()

func set_finder_query(value: String) -> void:
	finder_query=value.strip_edges()
	_refresh_finder()

func _refresh_finder() -> void:
	finder_items.clear()
	finder_pages.clear()
	if is_instance_valid(inventory) and not finder_query.is_empty() and allowed():
		# Search the existing owned records, not a copied collection or a new store.
		for item in FINDER.filtered(inventory.vault,"all","all",0,false,finder_query):
			var pos: Vector2i=inventory.stash_position_v284(item)
			if pos.x<0 or pos.y<0:
				continue # Unplaced records still use the existing recovery UI.
			var page: int=floori(float(pos.y)/float(inventory.STASH_ROWS))
			if page>=inventory.STASH_PAGES:
				continue
			finder_items[item]=true
			if not finder_pages.has(page):
				finder_pages.append(page)
		finder_pages.sort()
	finder_changed.emit(finder_items.size(),finder_pages.size())
	queue_redraw()

func jump_to_match() -> void:
	if not allowed() or held!=null:
		return
	_refresh_finder()
	if finder_pages.is_empty():
		return
	# Cycle physical pages without moving a single item.
	for page in finder_pages:
		if page>stash_page:
			set_stash_page(page)
			return
	set_stash_page(finder_pages[0])

func allowed() -> bool:
	return access.is_valid() and bool(access.call())

func cancel() -> void:
	held=null
	hovered=null
	item_hover_cleared.emit()
	queue_redraw()

func set_stash_page(next_page: int) -> void:
	if inventory==null:
		return
	var next: int = clampi(next_page,0,inventory.STASH_PAGES-1)
	if next==stash_page:
		return
	stash_page=next
	hovered=null
	item_hover_cleared.emit()
	stash_page_changed.emit(stash_page)
	if has_focus():
		_update_key_target()
	queue_redraw()

func step_page(stash: bool,step: int) -> void:
	if stash:
		set_stash_page(stash_page+step)
	else:
		bag_page=0
	queue_redraw()

func _zone(at: Vector2) -> Dictionary:
	for stash in [true,false]:
		var origin: Vector2 = STASH_ORIGIN if stash else BAG_ORIGIN
		var cols: int = 12 if stash else 11
		var rows: int = 12 if stash else 6
		var local: Vector2 = (at-origin)/CELL
		var cell: Vector2i = Vector2i(floori(local.x),floori(local.y))
		if cell.x>=0 and cell.y>=0 and cell.x<cols and cell.y<rows:
			var page: int = stash_page if stash else 0
			return {"stash":stash,"cell":cell,"pos":Vector2i(cell.x,page*rows+cell.y),"page":page}
	return {}

func _item(zone: Dictionary) -> GhostItemInstance:
	if bool(zone["stash"]):
		return inventory.stash_at_v284(zone["page"],zone["cell"].x,zone["cell"].y)
	return inventory.get_item(inventory.get_grid_index(zone["page"],zone["cell"].x,zone["cell"].y))

func owns_reference(item: GhostItemInstance,from_stash: bool) -> bool:
	return is_instance_valid(inventory) and item!=null and (inventory.vault.has(item) if from_stash else inventory.is_backpack_index(inventory.contents.find(item)))

func inspection_target() -> GhostItemInstance:
	if not allowed() or held!=null or hovered==null:
		return null
	return hovered if owns_reference(hovered,true) or owns_reference(hovered,false) else null

func _valid(zone: Dictionary) -> bool:
	if not owns_reference(held,held_stash) or zone.is_empty() or not allowed():
		return false
	var stash: bool = zone["stash"]
	if stash:
		if not held_stash and (inventory.equipment.values().has(inventory.contents.find(held)) or held.definition.item_class=="quest" or inventory.vault.size()+inventory.unresolved_vault.size()>=inventory.VAULT_CAPACITY):
			return false
		return bool(inventory.stash_placement_v284(held,zone["pos"]).get("ok",false)) if held_stash else inventory.stash_fits_v284(held,zone["pos"])
	if held_stash:
		return inventory._fits(held,zone["pos"])
	return bool(inventory.placement_v284(inventory.contents.find(held),zone["page"],zone["cell"].x,zone["cell"].y).get("ok",false))

func _say(message: String) -> void:
	if note!=null:
		note.text=message

func _update_key_target() -> void:
	if inventory==null:
		return
	mouse=(STASH_ORIGIN if key_stash else BAG_ORIGIN)+(Vector2(key_cell)+Vector2(0.5,0.5))*CELL
	var z: Dictionary=_zone(mouse)
	hovered=_item(z) if held==null and not z.is_empty() else null
	if hovered==null:
		item_hover_cleared.emit()
	else:
		item_hovered.emit(hovered,inventory.get_equipped(hovered.get_slot()))
	queue_redraw()

func navigate_grid(step: Vector2i) -> void:
	var next: Vector2i=key_cell+step
	if key_stash and next.x>=12:
		key_stash=false
		next.x=0
	elif not key_stash and next.x<0:
		key_stash=true
		next.x=11
	key_cell=INPUT.clamp_cell(next,12 if key_stash else 11,12 if key_stash else 6)
	_update_key_target()

func _gui_input(event: InputEvent) -> void:
	if inventory==null:
		return
	if has_focus() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		var step: Vector2i=INPUT.grid_direction(event)
		if step!=Vector2i.ZERO:
			navigate_grid(step)
			accept_event()
			return
		if event.is_action_pressed("ui_accept"):
			activate_zone(_zone(mouse),event is InputEventKey and event.ctrl_pressed,event is InputEventKey and event.shift_pressed)
			_update_key_target()
			accept_event()
			return
		if event.is_action_pressed("ui_cancel"):
			if held!=null:
				cancel()
			else:
				release_focus()
			accept_event()
			return
	if event is InputEventMouseMotion:
		if has_focus():
			release_focus()
		mouse=event.position
		var zone: Dictionary = _zone(mouse)
		var next: GhostItemInstance = _item(zone) if held==null and not zone.is_empty() else null
		if next!=hovered:
			hovered=next
			if next==null:
				item_hover_cleared.emit()
			else:
				item_hovered.emit(next,inventory.get_equipped(next.get_slot()))
		queue_redraw()
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index==MOUSE_BUTTON_RIGHT:
		cancel()
		accept_event()
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var wheel_zone: Dictionary = _zone(event.position)
		if not wheel_zone.is_empty() and bool(wheel_zone["stash"]):
			step_page(true,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			accept_event()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:
		return
	var z: Dictionary = _zone(event.position)
	if z.is_empty():
		return
	accept_event()
	if has_focus():
		release_focus()
	activate_zone(z,event.ctrl_pressed,event.shift_pressed)

func activate_zone(z: Dictionary,equip_modifier: bool=false,transfer_modifier: bool=false) -> void:
	if z.is_empty() or inventory==null:
		return
	if not allowed():
		_say("Return to the town stash.")
		return
	if held!=null:
		if not owns_reference(held,held_stash):
			cancel()
			_say("Item no longer in its original storage; selection cleared.")
			return
		if not _valid(z):
			_say("Item will not fit here.")
			return
		var target_stash: bool = z["stash"]
		var ok: bool = false
		if target_stash!=held_stash:
			ok=inventory.transfer_grid_v284(held,target_stash,z["pos"])
		elif target_stash:
			ok=inventory.move_stash_v284(held,z["pos"])
		else:
			ok=inventory.place_or_swap_v284(inventory.contents.find(held),z["page"],z["cell"].x,z["cell"].y)
		if ok:
			cancel()
			_say("Item placed.")
		else:
			_say("Transfer failed; original item preserved.")
		return
	var item: GhostItemInstance = _item(z)
	if item==null:
		return
	if equip_modifier:
		if bool(z["stash"]):
			_say("Move this item to the backpack before equipping.")
		elif item.get_slot()=="none":
			_say("This item cannot be equipped.")
		elif inventory.toggle_equipped_at(inventory.contents.find(item)):
			_say("Equipment updated.")
			hovered=null
			item_hover_cleared.emit()
		else:
			_say("Equipment change unavailable; item preserved.")
	elif transfer_modifier:
		var to_stash: bool = not bool(z["stash"])
		var pos: Vector2i = inventory.stash_open_v284(item,stash_page) if to_stash else inventory._first_open(item)
		if to_stash and pos.x<0:
			pos=inventory.stash_open_v284(item)
		if pos.x>=0 and inventory.transfer_grid_v284(item,to_stash,pos):
			if to_stash:
				set_stash_page(floori(float(pos.y)/float(inventory.STASH_ROWS)))
			hovered=null
			item_hover_cleared.emit()
			_say("Item transferred.")
		else:
			_say("No fitting space, equipped item or save unavailable.")
	else:
		held=item
		hovered=null
		item_hover_cleared.emit()
		held_stash=bool(z["stash"])
		_say(item.display_name()+" · choose destination")
	queue_redraw()

func _draw() -> void:
	if inventory==null:
		return
	var font: Font = UI.title_font()
	draw_string(font,Vector2(0,20),"STASH   %d / %d"%[stash_page+1,inventory.STASH_PAGES],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d9bd90"))
	draw_string(font,Vector2(BAG_ORIGIN.x,20),"BACKPACK",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d9bd90"))
	for stash in [true,false]:
		var origin: Vector2 = STASH_ORIGIN if stash else BAG_ORIGIN
		var cols: int = 12 if stash else 11
		var rows: int = 12 if stash else 6
		var page: int = stash_page if stash else 0
		for y in range(rows):
			for x in range(cols):
				var r: Rect2 = Rect2(origin+Vector2(x,y)*CELL,Vector2.ONE*CELL)
				MATERIAL.draw_clean_grid_cell(self,r.grow(-1.0))
		var items: Array = inventory.vault if stash else inventory.contents
		for i in range(items.size()):
			var item: GhostItemInstance = items[i]
			if item==held:
				continue
			var pos: Vector2i = inventory.stash_position_v284(item) if stash else inventory.get_position(i)
			if pos.x<0 or int(pos.y/rows)!=page:
				continue
			var rect: Rect2 = Rect2(origin+Vector2(pos.x,posmod(pos.y,rows))*CELL+Vector2.ONE*ITEM_GUTTER,Vector2(inventory.get_item_size(item))*CELL-Vector2.ONE*ITEM_GUTTER*2.0)
			_draw_item(item,rect)
			if stash and finder_items.has(item):
				draw_rect(rect.grow(1.0),Color("e1c38f"),false,2.0)
			if not stash and inventory.equipment.values().has(i):
				draw_string(font,rect.position+Vector2(3,12),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("cbe4bd"))
	if has_focus() and held==null:
		var key_origin: Vector2=STASH_ORIGIN if key_stash else BAG_ORIGIN
		draw_rect(Rect2(key_origin+Vector2(key_cell)*CELL,Vector2.ONE*CELL).grow(-2.0),Color("e1c38f"),false,2.0)
	if held!=null:
		var zone: Dictionary = _zone(mouse)
		if not zone.is_empty():
			var origin: Vector2 = STASH_ORIGIN if zone["stash"] else BAG_ORIGIN
			var rect: Rect2 = Rect2(origin+Vector2(zone["cell"])*CELL,Vector2(inventory.get_item_size(held))*CELL)
			var color: Color = Color(0.35,0.65,0.40,0.48) if _valid(zone) else Color(0.75,0.25,0.24,0.48)
			draw_rect(rect,color)
			draw_rect(rect,color.lightened(0.25),false,2)
			_draw_item(held,rect.grow(-3),0.72)
		else:
			_draw_item(held,Rect2(mouse+Vector2(8,8),Vector2(inventory.get_item_size(held))*CELL),0.8)

func _draw_item(item: GhostItemInstance,rect: Rect2,opacity: float=1.0) -> void:
	var ink: Color = item.quality_color()
	MATERIAL.draw_item_well(self,rect,ink,opacity,item==hovered and held==null)
	if item.definition.icon!=null:
		var tex: Texture2D = item.definition.icon
		MATERIAL.draw_item_icon(self,tex,rect,opacity)
	MATERIAL.draw_palette_trim(self,rect,item,opacity)
	MATERIAL.draw_sockets(self,rect,item,opacity)
