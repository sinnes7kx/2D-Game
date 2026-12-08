extends SceneTree
const POSE = preload("res://scripts/v172_weapon_pose.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const BLUNT = preload("res://scripts/blunt_weapon_family_v203.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const UI = preload("res://scripts/gothic_ui_v273.gd")
const HUD_SKIN = preload("res://scripts/ui/painted_hud.gd")
const HUD = preload("res://scripts/hud.gd")
const MAP = preload("res://scripts/ui/room_minimap.gd")
const METER = preload("res://scripts/ui/painted_meter.gd")
const HEAD = preload("res://scripts/head_cosmetics_v202.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var a: StyleBoxTexture=MATERIAL.plate(Color("100c13"),Color("7c6347"),10,true)
    var b: StyleBoxTexture=MATERIAL.plate(Color("100c13"),Color("7c6347"),12,true)
    assert(a.texture==b.texture and a.texture.get_size()==Vector2(176,72))
    assert(a.get_content_margin(SIDE_LEFT)==10.0 and b.get_content_margin(SIDE_LEFT)==12.0)
    var control: Control=Control.new()
    UI.apply(control)
    assert(control.theme.get_stylebox("panel","TooltipPanel") is StyleBoxTexture)
    assert(control.theme.get_stylebox("panel","PopupMenu") is StyleBoxTexture)
    var second: Control=Control.new()
    UI.apply(second)
    assert(control.theme==second.theme)
    assert(control.theme.get_stylebox("grabber","VScrollBar") is StyleBoxTexture)
    assert(control.theme.get_stylebox("normal","MenuButton") is StyleBoxTexture)
    var normal: StyleBoxTexture=control.theme.get_stylebox("normal","Button")
    var hover: StyleBoxTexture=control.theme.get_stylebox("hover","Button")
    var pressed: StyleBoxTexture=control.theme.get_stylebox("pressed","Button")
    var disabled: StyleBoxTexture=control.theme.get_stylebox("disabled","Button")
    assert(normal.texture==hover.texture and normal.texture==pressed.texture)
    assert(hover.modulate_color.get_luminance()>pressed.modulate_color.get_luminance())
    assert(pressed.modulate_color.get_luminance()>normal.modulate_color.get_luminance())
    assert(normal.modulate_color.get_luminance()>disabled.modulate_color.get_luminance())
    assert(control.theme.get_stylebox("panel","AcceptDialog") is StyleBoxTexture)
    var focus: StyleBoxFlat=control.theme.get_stylebox("focus","LineEdit")
    assert(focus.bg_color.a==0.0)
    var codex: PanelContainer=preload("res://scripts/codex_panel.gd").new()
    root.add_child(codex)
    codex.call("show_section","Menu")
    assert(codex.get("settings_scroll").visible and not codex.get("content").visible)
    var buttons: Dictionary=codex.get("settings_buttons")
    assert(buttons.size()==9 and buttons.has("ambience") and buttons.has("music"))
    codex.call("refresh_menu_values",{"graphics":"Low","sound":"50%","ambience":"100%","music":"50%"})
    assert(buttons["graphics"].text=="Low" and buttons["sound"].text=="50%")
    assert(buttons["grade"].disabled and buttons["ambience"].text=="100%")
    assert(buttons["music"].text=="50%")
    var emitted: Array[String]=[]
    codex.connect("menu_action_requested",func(action: String): emitted.append(action))
    buttons["sound"].pressed.emit()
    assert(emitted==["sound"])
    codex.call("show_section","Effects")
    assert(not codex.get("settings_scroll").visible and codex.get("content").visible)
    codex.free()
    assert(HUD._next_level(1.0)==0.5 and HUD._next_level(0.5)==0.0 and HUD._next_level(0.0)==1.0)
    var slot: StyleBoxTexture=MATERIAL.slot_style()
    var slot_tint: StyleBoxTexture=MATERIAL.slot_style(Color.RED)
    assert(slot.texture==slot_tint.texture and slot!=slot_tint)
    assert(slot.modulate_color.is_equal_approx(Color.WHITE))
    assert(slot_tint.modulate_color.is_equal_approx(Color(0.84,0.84,0.84,1.0)))
    var icon_image: Image=Image.create(128,128,false,Image.FORMAT_RGBA8)
    icon_image.fill(Color.TRANSPARENT)
    icon_image.fill_rect(Rect2i(56,12,16,104),Color.WHITE)
    var icon_texture: ImageTexture=ImageTexture.create_from_image(icon_image)
    var cropped: Rect2=MATERIAL.icon_region(icon_texture)
    assert(cropped==Rect2(54,10,20,108))
    var well: Rect2=Rect2(10,20,40,132)
    var fitted: Rect2=MATERIAL.icon_fit(well,cropped)
    assert(well.encloses(fitted) and fitted.size.y>120.0)
    assert(MATERIAL.icon_region(icon_texture)==cropped)
    assert(is_zero_approx(MATERIAL.icon_rotation(well,cropped)))
    assert(is_equal_approx(MATERIAL.icon_rotation(well,Rect2(0,0,104,16)),-PI*0.5))
    assert(is_zero_approx(MATERIAL.icon_rotation(Rect2(0,0,40,40),Rect2(0,0,104,16))))
    for width in [29.0,40.0,92.0,184.0]:
        var bounds: Rect2=Rect2(10,20,width,45)
        for count in range(5):
            var rings: PackedVector2Array=MATERIAL.socket_positions(bounds,count)
            assert(rings.size()==count)
            for point in rings:
                assert(bounds.grow(-4.0).has_point(point))
    assert(MATERIAL.HUD_ATLAS.get_size()==Vector2(128,112))
    assert(MATERIAL.ROSE_TRIM.get_size()==Vector2(96,54))
    assert(MATERIAL.APPROVED_KIT.get_size()==Vector2(320,384))
    assert(MATERIAL.painted_plate().get_size()==Vector2(144,272))
    assert(MATERIAL.slot_style().texture.get_size()==Vector2(112,112))
    assert(MATERIAL.kit_texture("rose").get_size()==Vector2(176,55))
    assert(MATERIAL.hotbar_style().texture.get_size()==Vector2(320,96))
    assert(MATERIAL.action_slot_style().texture.get_size()==Vector2(112,112))
    var policy: Script=preload("res://scripts/ui/input_policy.gd")
    for gear_open in [false,true]:
        for modal in [false,true]:
            for cursor in [false,true]:
                for typing in [false,true]:
                    assert(policy.allows_walk(gear_open,modal,cursor,typing)==(gear_open and not modal and not cursor and not typing))
    var tab_key: InputEventKey=InputEventKey.new()
    tab_key.keycode=KEY_TAB
    tab_key.pressed=true
    tab_key.ctrl_pressed=true
    assert(policy.inventory_tab_shortcut(tab_key,true,false))
    assert(not policy.inventory_tab_shortcut(tab_key,false,false))
    assert(not policy.inventory_tab_shortcut(tab_key,true,true))
    assert(policy.text_owns_key(tab_key,true) and not policy.text_owns_key(tab_key,false))
    tab_key.echo=true
    assert(not policy.inventory_tab_shortcut(tab_key,true,false))
    tab_key.echo=false
    tab_key.keycode=KEY_P
    assert(policy.text_owns_key(tab_key,true) and not policy.inventory_tab_shortcut(tab_key,true,false))
    tab_key.keycode=KEY_ESCAPE
    assert(not policy.text_owns_key(tab_key,true))
    assert(HUD_SKIN.hides_inventory_panel(true,true,true,0))
    assert(HUD_SKIN.hides_inventory_panel(true,false,true,1))
    assert(not HUD_SKIN.hides_inventory_panel(true,false,true,0))
    assert(not HUD_SKIN.hides_inventory_panel(true,true,false,0))
    assert(policy.clamp_cell(Vector2i(-3,19),11,6)==Vector2i(0,5))
    for dims in [Vector2(320,240),Vector2(640,360),Vector2(1280,720),Vector2(1920,1080)]:
        var natural: Vector2=Vector2(1000,700)
        var storage: Dictionary=policy.centered_panel(dims,natural)
        var bounds: Rect2=Rect2(storage["position"],natural*float(storage["scale"]))
        assert(Rect2(Vector2.ZERO,dims).encloses(bounds))
        assert(float(storage["scale"])<=1.0)
    var inspect_key: InputEventKey=InputEventKey.new()
    inspect_key.physical_keycode=KEY_P
    inspect_key.pressed=true
    assert(policy.inspect_gesture(inspect_key,false))
    assert(not policy.inspect_gesture(inspect_key,true))
    inspect_key.ctrl_pressed=true
    assert(not policy.inspect_gesture(inspect_key,false))
    var inspect_mouse: InputEventMouseButton=InputEventMouseButton.new()
    inspect_mouse.pressed=true
    inspect_mouse.shift_pressed=true
    inspect_mouse.button_index=MOUSE_BUTTON_RIGHT
    assert(policy.inspect_gesture(inspect_mouse,false))
    assert(not policy.window_open(null))
    _verify_inventory_confirmation()
    var previous: Rect2=Rect2()
    for i in range(HUD_SKIN.ACTIONS.size()):
        var cell: Rect2=HUD_SKIN.action_cell(i)
        assert(Rect2(0,0,1,1).encloses(cell))
        assert(cell.size.is_equal_approx(HUD_SKIN.action_cell(0).size))
        assert(Rect2(0,0,1,1).encloses(HUD_SKIN.action_icon_region(i)))
        if i>0:
            assert(previous.end.x<cell.position.x)
        previous=cell
    assert(HUD_SKIN.ACTIONS==["skill_special","hook_object","use_dew","skill_reserved"])
    for i in range(HUD_SKIN.ACTIONS.size()):
        assert(HUD_SKIN.action_icon_region(i)==Rect2(0,0,1,1))
        assert(HUD_SKIN.action_icon_region(i).encloses(HUD_SKIN.action_hotkey_region()))
    assert(HUD_SKIN.action_hotkey_region()==Rect2(0,0,1,0.24))
    assert(HUD_SKIN.ACTION_HOTKEY_LAYER>0 and HUD_SKIN.ACTION_ART_INSET==2.0)
    var action_keys: Array[int]=[KEY_1,KEY_2,KEY_4,KEY_5]
    for i in range(HUD_SKIN.ACTIONS.size()):
        var events: Array[InputEvent]=InputMap.action_get_events(HUD_SKIN.ACTIONS[i])
        assert(not events.is_empty() and events[0] is InputEventKey)
        assert((events[0] as InputEventKey).physical_keycode==action_keys[i])
    var player_script: Script=preload("res://scripts/player.gd")
    assert(player_script.heavy_hold_action(true)=="skill_special")
    assert(player_script.heavy_hold_action(false)=="attack_heavy")
    for event in InputMap.action_get_events("attack_heavy"):
        assert(not event is InputEventKey or (event as InputEventKey).physical_keycode!=KEY_1)
    # New dial is a presentation-only view of the existing Range.
    assert(is_zero_approx(METER.dial_sweep(-1.0)))
    assert(is_zero_approx(METER.dial_sweep(0.0)))
    assert(is_equal_approx(METER.dial_sweep(0.5),PI))
    assert(is_equal_approx(METER.dial_sweep(1.0),TAU))
    assert(is_equal_approx(METER.dial_sweep(2.0),TAU))
    var dial_source: ProgressBar=ProgressBar.new()
    root.add_child(dial_source)
    var dial: Control=METER.new()
    dial.call("bind",dial_source,true,true)
    dial_source.max_value=136.0
    dial_source.value=100.0
    assert(dial.get("radial") and dial.get("stamina"))
    assert(dial.get("source_bar")==dial_source)
    assert(is_equal_approx(dial_source.ratio,100.0/136.0))
    dial_source.value=0.0
    assert(is_zero_approx(dial_source.ratio))
    dial_source.free()
    # The neutral/recovered ring pose must share the same source wrist as
    # the weapon rig, including flip and sprite offset.
    var carry_rules=preload("res://scripts/cardinal_paired_carry_v296.gd")
    var ring_body: AnimatedSprite2D=AnimatedSprite2D.new()
    var ring_frames: SpriteFrames=SpriteFrames.new()
    ring_frames.add_animation("idle_front")
    var ring_tile: Texture2D=load(carry_rules.source_path("idle_front",0)) as Texture2D
    assert(ring_tile!=null)
    ring_frames.add_frame("idle_front",ring_tile)
    ring_body.sprite_frames=ring_frames
    ring_body.animation="idle_front"
    ring_body.offset=Vector2(3,-7)
    var ring_anchor: Vector2=carry_rules.grip("idle_front",0,1)
    assert(HEAD.ring_wrist_local(ring_body,"front").is_equal_approx(ring_anchor+ring_body.offset))
    ring_body.flip_h=true
    assert(HEAD.ring_wrist_local(ring_body,"front").is_equal_approx(Vector2(-ring_anchor.x,ring_anchor.y)+ring_body.offset))
    ring_body.free()
    var equipment_scene: Node=preload("res://scenes/equipment_panel.tscn").instantiate()
    var slot_panel: Control=equipment_scene.get_node("Layout/EquipmentSlots")
    for slot_name in ["Wings","Dress","Companion","Trinket","Wand","Helm","Charm","Sword"]:
        var equipment_well: Button=slot_panel.get_node(slot_name)
        assert(is_equal_approx(equipment_well.size.x,equipment_well.size.y))
        assert(equipment_well.icon_alignment==HORIZONTAL_ALIGNMENT_CENTER)
    equipment_scene.free()
    var lore=preload("res://scripts/item_rich_text.gd")
    var dress_item: GhostItemInstance=GhostItemGenerator.create(preload("res://items/thornlace_dress.tres"),23299,"rare")
    assert(not lore.flavour_markup(dress_item,false,true).is_empty())
    assert(lore.flavour_markup(dress_item,false,false)==lore.flavour_markup(dress_item,true,false))
    assert(preload("res://scripts/equipment_panel.gd").empty_slot_hint("trinket")=="Headgear")
    for screen_width in [960.0,1280.0,1648.0,1920.0]:
        var cluster: Dictionary=HUD_SKIN.resource_layout(screen_width)
        var frame: Rect2=cluster["frame"]
        var face: Rect2=cluster["portrait"]
        var hp_dial: Rect2=cluster["health"]
        var sp_dial: Rect2=cluster["stamina"]
        var carry: Rect2=cluster["carrying"]
        var toast: Rect2=cluster["pickup"]
        var strip_width: float=HUD_SKIN.action_strip_width(screen_width)
        var strip: Rect2=Rect2((screen_width-strip_width)*0.5,-91,strip_width,HUD_SKIN.BAR_HEIGHT)
        assert(frame.encloses(face))
        assert(face.size.x>=94.0 and face.size.y>=100.0)
        assert(frame.end.x<hp_dial.position.x and hp_dial.end.y<sp_dial.position.y)
        assert(hp_dial.size.x>hp_dial.size.y*5.0 and sp_dial.size.x>sp_dial.size.y*5.0)
        assert(sp_dial.end.y<-54.0 and frame.end.y<-54.0)
        assert(not strip.intersects(frame) and not strip.intersects(hp_dial) and not strip.intersects(sp_dial))
        assert(toast.end.y<carry.position.y and carry.end.y<frame.position.y)
    var meter_source: Rect2=MATERIAL.KIT_REGIONS["health"]
    for i in range(101):
        var ratio: float=float(i)/100.0
        var clips: Dictionary=METER.fill_regions(Rect2(0,0,224,22),meter_source,ratio)
        var dest: Rect2=clips["dest"]
        var crop: Rect2=clips["source"]
        assert(is_equal_approx(dest.size.x,218.0*ratio))
        assert(is_equal_approx(crop.size.x,meter_source.size.x*ratio))
        assert(dest.position==Vector2(3,3) and crop.position==meter_source.position)
        assert(dest.size.y==16.0 and crop.size.y==meter_source.size.y)
    assert(METER.fill_regions(Rect2(0,0,224,22),meter_source,-1.0)["dest"].size.x==0.0)
    assert(METER.fill_regions(Rect2(0,0,224,22),meter_source,2.0)["dest"].size.x==218.0)
    var tall: StyleBoxTexture=MATERIAL.panel_style(Color.BLACK,Color.WHITE,10)
    assert(tall.texture==preload("res://scripts/painted_menu_atlas.gd").texture("window") and tall.get_content_margin(SIDE_TOP)>=22.0)
    assert(MATERIAL.kit_texture("stone").get_size()==Vector2(80,164))
    for key in MATERIAL.KIT_REGIONS:
        var region: Rect2=MATERIAL.KIT_REGIONS[key]
        assert(Rect2(Vector2.ZERO,MATERIAL.APPROVED_KIT.get_size()).encloses(region))
        assert(MATERIAL.kit_texture(key)==MATERIAL.kit_texture(key))
    assert(MATERIAL.meter_fill(false)!=MATERIAL.meter_fill(true))
    assert(MATERIAL.meter_fill(false).texture.get_size()==Vector2(176,19))
    assert(MATERIAL.meter_fill(false)==MATERIAL.meter_fill(false))
    for dims in [Vector2(800,600),Vector2(1280,720),Vector2(1648,928),Vector2(1920,1080)]:
        var eq_size: Vector2=Vector2(790,550)
        var bag_size: Vector2=Vector2(790,530)
        var fit: Dictionary=HUD_SKIN.inventory_layout(dims,eq_size,bag_size)
        var scale: float=float(fit["scale"])
        var left: Rect2=Rect2(fit["left"],eq_size*scale)
        var right: Rect2=Rect2(fit["right"],bag_size*scale)
        assert(scale>0.0 and scale<=1.18)
        assert(Rect2(Vector2.ZERO,dims).encloses(left))
        assert(Rect2(Vector2.ZERO,dims).encloses(right))
        assert(not bool(fit["compact"]))
        assert(not left.intersects(right) and right.position.x-left.end.x>=14.0-0.01)
        assert(absf(left.position.x-(dims.x-right.end.x))<0.05)
        if dims.y>=720.0:
            assert(maxf(left.end.y,right.end.y)<=dims.y-100.0+0.05)
    assert(UI.shared_theme().default_font_size==18)
    var portrait_atlas: Texture2D=preload("res://assets/ui/expressions_v304_compact.webp")
    assert(portrait_atlas.get_size()==Vector2(300,144))
    assert(MAP.project_point(Vector2(50,25),Rect2(0,0,100,50),Rect2(10,20,200,100))==Vector2(110,70))
    assert(MAP.project_point(Vector2(-20,100),Rect2(0,0,100,50),Rect2(10,20,200,100))==Vector2(10,120))
    var map_host: Control=Control.new()
    root.add_child(map_host)
    map_host.hide()
    var map: Control=MAP.new()
    map_host.add_child(map)
    map.size=Vector2(500,400)
    var room: Node2D=Node2D.new()
    root.add_child(room)
    var actor: Node2D=Node2D.new()
    room.add_child(actor)
    map.call("bind_room",room,actor)
    assert(map.get("geometry_dirty") and not map.is_processing())
    map_host.show()
    assert(not map.get("geometry_dirty") and map.is_processing())
    var player_marker: TextureRect=map.get_node("PlayerMarker")
    assert(player_marker.visible and player_marker.texture==MAP.PLAYER_MARKER)
    var before: Vector2=player_marker.position
    actor.position=Vector2(100,100)
    map.call("_process",0.15)
    assert(player_marker.position.distance_to(before)>0.0)
    map_host.hide()
    assert(not map.is_processing() and map.get("geometry_dirty"))
    map_host.free()
    room.free()
    assert(HUD.HOVER_DELAY>0.0 and HUD.HOVER_DELAY<0.2)
    assert(MATERIAL.SLOT_ART.get_size()==Vector2(64,64))
    assert(MATERIAL.DISPLAY_ART.get_size()==Vector2(320,320))
    var backpack_script: Script=load("res://scripts/inventory_grid.gd")
    var stash_script: Script=load("res://scripts/stash_grid_v284.gd")
    var backpack_constants: Dictionary=backpack_script.get_script_constant_map()
    var stash_constants: Dictionary=stash_script.get_script_constant_map()
    assert(backpack_constants["COLS"]==11 and backpack_constants["ROWS"]==6 and backpack_constants["CELL"]==64.0)
    assert(stash_constants["CELL"]==40.0 and stash_constants["BAG_ORIGIN"]==Vector2(510,30))
    second.free()
    control.free()
    var game_source: String=FileAccess.get_file_as_string("res://scripts/game.gd")
    assert(not game_source.contains('preload("res://scenes/rooms/'))
    assert(game_source.contains("ROOM_CACHE_LIMIT: int = 3"))
    for face in ["front", "back", "left", "right"]:
        for frame in range(8):
            var wrist: Vector2 = HAND.hand_anchor(face, POSE.polearm_sequence()[frame], 0 if face == "left" else 1)
            for heavy in [false, true]:
                var span: PackedVector2Array = POSE.pierce_span(face, frame, heavy)
                if wrist == Vector2.INF:
                    if not span.is_empty():
                        _fail("Occluded wrist has detached polearm")
                        return
                elif span.size() != 2 or span[0] != wrist or not is_equal_approx(span[0].distance_to(span[1]), 74.0):
                    _fail("Polearm wrist or shaft length changed")
                    return
        if HEAD.halo_center(face, "idle_" + face, 0, false).y >= -80.0:
            _fail("Halo below head")
            return
    for kind in ["mace", "morningstar", "flail"]:
        var outline: PackedVector2Array = BLUNT.head_outline(Vector2.ZERO, Vector2.RIGHT, kind)
        if outline.size() < 8:
            _fail("Missing forged outline")
            return
        for point in outline:
            if point.length() > 16.0:
                _fail("Oversized blunt head")
                return
    var variants: Dictionary = {}
    for seed in range(20):
        variants[HEAD.halo_variant(seed)] = true
    if variants.size() != 5:
        _fail("Missing seeded halo variants")
        return
    var source: String = FileAccess.get_file_as_string("res://scripts/player.gd")
    if not source.contains('elif active_attack_style in ["spear","rapier"]:') or not source.contains('["dagger", "dual_dagger", "spear", "rapier"] else "_heavy_"'):
        _fail("Ground or airborne spear route missing")
        return
    print("v2.32 PASS: HUD, native inventory confirmation, wrist-aligned thrusts and seeded halo")
    quit(0)

func _verify_inventory_confirmation() -> void:
    var inventory = preload("res://scripts/inventory.gd").new()
    var item: GhostItemInstance = GhostItemGenerator.create(preload("res://items/thornlace_dress.tres"),232100,"rare")
    inventory.contents.append(item)
    inventory.grid_positions.append(Vector2i.ZERO)
    var hud = preload("res://scenes/hud.tscn").instantiate()
    root.add_child(hud)
    hud.bind_inventory(inventory)
    var panel: Control = hud.inventory_panel
    panel.show()
    assert(hud.allows_inventory_walk())
    panel.set("selected_identity",item)
    hud._take_cursor_item(0)
    assert(hud.has_cursor_item())
    var before: Dictionary = inventory._build_save_data()
    panel.call("_request_delete")
    var dialog: ConfirmationDialog = panel.get("confirmation")
    assert(dialog.visible and panel.get("pending_delete_item")==item)
    assert(dialog.gui_get_focus_owner()==dialog.get_cancel_button())
    assert(not hud.has_cursor_item() and hud.is_gameplay_paused())
    dialog.canceled.emit()
    dialog.hide()
    assert(panel.get("pending_delete_item")==null and hud.allows_inventory_walk())
    assert(inventory._build_save_data()==before)
    item.collector_locked=true
    panel.call("_request_delete")
    assert(not dialog.visible and panel.get("pending_delete_item")==null)
    assert(inventory.get_item(0)==item)
    hud.free()
    inventory.free()

func _fail(reason: String) -> void:
    push_error(reason)
    quit(1)
