extends Control
## Natural-height, non-scrolling item hover. Fit the complete card inside the viewport.
const ITEM_MARKUP = preload("res://scripts/item_rich_text.gd")
const ANOMALY_TITLE = preload("res://scripts/anomalous_title_v252.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const EFFECT_BORDER = preload("res://scripts/special_effect_border_v303.gd")
const LIVE_GLOW=preload("res://scripts/visual_choices_v216.gd")
const MODEL = preload("res://scripts/collector_lens_model_v179.gd")
const PALETTE_STRIP = preload("res://scripts/ui/tooltip_palette_strip.gd")
const SOCKET_STRIP = preload("res://scripts/ui/tooltip_socket_strip.gd")
const SINGLE_WIDTH: float = 310.0
const ART_HEIGHT: float = 112.0
const ART_MARGIN: float = 10.0
const COLUMN_GAP: float = 8.0
const DOUBLE_WIDTH: float = SINGLE_WIDTH * 2.0 + COLUMN_GAP
var pinned: bool = false
const SKILL_WIDTH: float=220.0
var skill_column: VBoxContainer
var skill_frame: PanelContainer
var skill_text: Label
var tooltip_fade: Tween
var impact_label: Label
var anomaly_label: Label
var _current_item: Variant = null
var _equipped_item: Variant = null
var _current_glitter: Control
var _equipped_glitter: Control
var _previews: Array[Dictionary] = []
var _palette_strips: Array[Control] = []
var _socket_strips: Array[Control] = []
var _flavour_labels: Array[RichTextLabel] = []
var _last_mouse: Vector2=Vector2.INF
var _last_popup_size: Vector2=Vector2.ZERO
var _last_screen: Vector2=Vector2.ZERO
var _desired_popup_size: Vector2=Vector2.ZERO
var _layout_dirty: bool = true
@onready var columns: HBoxContainer = $Columns

@onready var current_panel: PanelContainer = $Columns/Current
@onready var equipped_panel: PanelContainer = $Columns/Equipped
@onready var current_title: Label = $Columns/Current/Layout/TitleRow/Name
@onready var rare_star: Button = $Columns/Current/Layout/TitleRow/RareStar
@onready var current_body: RichTextLabel = $Columns/Current/Layout/Body
@onready var current_hint: Label = $Columns/Current/Layout/VisualHint
@onready var equipped_title: Label = $Columns/Equipped/Layout/Name
@onready var equipped_body: RichTextLabel = $Columns/Equipped/Layout/Body
@onready var equipped_hint: Label = $Columns/Equipped/Layout/VisualHint

func _ready() -> void:
    theme=preload("res://scripts/gothic_ui_v273.gd").shared_theme()
    _current_glitter = EFFECT_BORDER.new()
    _equipped_glitter = EFFECT_BORDER.new()
    add_child(_current_glitter)
    add_child(_equipped_glitter)
    _current_glitter.call("attach_frame",current_panel)
    _equipped_glitter.call("attach_frame",equipped_panel)
    current_body.bbcode_enabled = true
    equipped_body.bbcode_enabled = true
    ITEM_MARKUP.style_body(current_body)
    ITEM_MARKUP.style_body(equipped_body)
    current_body.add_theme_constant_override("line_separation", 4)
    equipped_body.add_theme_constant_override("line_separation", 4)
    equipped_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    current_title.add_theme_font_override("font", ITEM_MARKUP.title_font())
    equipped_title.add_theme_font_override("font", ITEM_MARKUP.title_font())
    current_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    equipped_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    rare_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
    impact_label = Label.new()
    impact_label.add_theme_font_size_override("font_size", 14)
    impact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    impact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    current_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    current_title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
    current_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var title_row: Control = current_title.get_parent() as Control
    var layout: VBoxContainer = current_panel.get_node("Layout") as VBoxContainer
    title_row.add_child(impact_label)
    impact_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    current_title.reparent(layout, false)
    layout.move_child(current_title, title_row.get_index() + 1)
    title_row.hide() # Legacy star/impact row is empty; reclaim its spacing.
    current_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    anomaly_label = Label.new()
    anomaly_label.add_theme_font_size_override("font_size", 18)
    ANOMALY_TITLE.apply(anomaly_label, 3.0)
    anomaly_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    current_panel.get_node("Layout").add_child(anomaly_label)
    current_panel.get_node("Layout").move_child(anomaly_label, current_body.get_index())
    anomaly_label.hide()
    current_body.meta_hover_started.connect(_on_current_dot_hover)
    current_body.meta_hover_ended.connect(_on_current_dot_exit)
    equipped_body.meta_hover_started.connect(_on_equipped_dot_hover)
    equipped_body.meta_hover_ended.connect(_on_equipped_dot_exit)
    _previews.append(_make_preview(current_panel,current_body))
    _previews.append(_make_preview(equipped_panel,equipped_body))
    for panel in [current_panel,equipped_panel]:
        var sockets: Control = SOCKET_STRIP.new()
        sockets.name = "SocketStrip"
        panel.get_node("Layout").add_child(sockets)
        _socket_strips.append(sockets)
        var flavour: RichTextLabel = RichTextLabel.new()
        flavour.name = "Flavour"
        flavour.bbcode_enabled = true
        flavour.fit_content = true
        flavour.scroll_active = false
        flavour.mouse_filter = Control.MOUSE_FILTER_IGNORE
        ITEM_MARKUP.style_body(flavour)
        flavour.add_theme_constant_override("line_separation",2)
        panel.get_node("Layout").add_child(flavour)
        _flavour_labels.append(flavour)
        var strip: Control = PALETTE_STRIP.new()
        strip.name = "PaletteStrip"
        panel.get_node("Layout").add_child(strip)
        _palette_strips.append(strip)
    skill_column=VBoxContainer.new()
    skill_column.name="SkillExplanationColumn"
    skill_column.custom_minimum_size.x=SKILL_WIDTH
    columns.add_child(skill_column)
    columns.move_child(skill_column,0)
    skill_frame=PanelContainer.new()
    skill_frame.name="SkillExplanationFrame"
    skill_frame.add_theme_stylebox_override("panel",MATERIAL.compact_panel_style(12))
    skill_column.add_child(skill_frame)
    skill_text=Label.new()
    skill_text.name="SkillExplanation"
    skill_text.custom_minimum_size.x=SKILL_WIDTH-28.0
    skill_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    skill_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    skill_text.add_theme_font_size_override("font_size",14)
    skill_text.add_theme_color_override("font_color",Color("e6dfd5"))
    skill_frame.add_child(skill_text)
    skill_column.hide()
    # Decorative descendants must never intercept backpack input.
    set_pinned(false)
    columns.minimum_size_changed.connect(_invalidate_fit)
    visibility_changed.connect(_visibility_changed)
    set_process(visible)

# A small one-shot viewport uses the exact Collector Lens weapon model.
# Nonweapons use their actual definition icon. No invented stock art.
func _make_preview(panel: PanelContainer, body: RichTextLabel) -> Dictionary:
    var art: TextureRect=TextureRect.new()
    art.name="ItemArtwork"
    art.custom_minimum_size=Vector2(0,ART_HEIGHT)
    art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var layout: Node=panel.get_node("Layout")
    layout.add_child(art)
    layout.move_child(art,body.get_index())
    return {"art":art,"viewport":null,"model":null,"key":""}

func _ensure_model(view: Dictionary) -> void:
    if is_instance_valid(view["model"]):
        return
    var art: TextureRect=view["art"]
    var viewport: SubViewport=SubViewport.new()
    viewport.size=Vector2i(252,168)
    viewport.transparent_bg=true
    viewport.disable_3d=true
    viewport.gui_disable_input=true
    viewport.world_2d=World2D.new()
    viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
    art.add_child(viewport)
    var model: Node2D=MODEL.new()
    viewport.add_child(model)
    model.set_process(false)
    view["viewport"]=viewport
    view["model"]=model

func _set_preview(index: int, value: Variant) -> void:
    var view: Dictionary=_previews[index]
    var art: TextureRect=view["art"]
    art.visible=value!=null and value.definition!=null
    if not art.visible:
        art.texture=null
        view["key"]=""
        if is_instance_valid(view["viewport"]):
            view["viewport"].render_target_update_mode=SubViewport.UPDATE_DISABLED
            view["model"].set_process(false)
            view["model"].call("set_item",null)
        return
    if value.get_slot() in ["sword","wand"]:
        _ensure_model(view)
        var viewport: SubViewport=view["viewport"]
        var model: Node2D=view["model"]
        var key: String=value.presentation_key()
        if view["key"]!=key or art.texture==null:
            model.set("preview_effect_strength",0.16)
            model.set("glow_enabled",true)
            model.call("set_item",value)
            var bounds: Rect2 = model.call("compact_art_bounds")
            var canvas_size := Vector2(viewport.size)
            var zoom := 1.52
            if bounds.has_area():
                var available := canvas_size - Vector2.ONE * ART_MARGIN * 2.0
                zoom = minf(available.x / bounds.size.x, available.y / bounds.size.y)
            model.scale = Vector2.ONE * zoom
            model.position = canvas_size * 0.5 - bounds.get_center() * zoom
            art.texture=viewport.get_texture()
            viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
            view["key"]=key
        # Hover artwork is a snapshot; only the Inspect window animates models.
        model.set_process(false)
    else:
        if is_instance_valid(view["viewport"]):
            view["viewport"].render_target_update_mode=SubViewport.UPDATE_DISABLED
            view["model"].set_process(false)
            view["model"].call("set_item",null)
        view["key"]=""
        art.texture=fitted_icon(value.definition.icon)

# Use the actual authored icon, removing only excess transparent padding.
# Atlas margin gives the visible silhouette a little breathing room.
static func fitted_icon(source: Texture2D) -> Texture2D:
    if source==null:
        return null
    var region: Rect2=MATERIAL.icon_region(source)
    if not region.has_area():
        return source
    var atlas: AtlasTexture=AtlasTexture.new()
    atlas.atlas=source
    atlas.region=region
    atlas.margin=Rect2(Vector2.ONE*ART_MARGIN,Vector2.ONE*ART_MARGIN*2.0)
    atlas.filter_clip=true
    return atlas

static func artwork_height(available_height: float) -> float:
    return clampf(available_height*0.16,52.0,ART_HEIGHT)

func _visibility_changed() -> void:
    set_process(is_visible_in_tree())
    _last_mouse=Vector2.INF
    if not is_visible_in_tree():
        if tooltip_fade!=null and tooltip_fade.is_valid():
            tooltip_fade.kill()
        modulate.a=1.0
        for view in _previews:
            if is_instance_valid(view["viewport"]):
                view["viewport"].render_target_update_mode=SubViewport.UPDATE_DISABLED
                view["model"].set_process(false)
                view["key"]="" # next show must render even if the last request was hidden

func display_item(item: Variant, equipped: Variant = null, _advanced: bool = false) -> void:
    if item == null:
        hide()
        return
    _current_item = item
    _equipped_item = equipped
    current_hint.hide()
    equipped_hint.hide()
    var comparing: bool = equipped != null and equipped != item
    equipped_panel.visible = comparing
    _set_preview(0,item)
    _set_preview(1,equipped if comparing else null)
    current_title.text = item.display_name()
    current_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    _quality_border(current_panel, item)
    rare_star.hide()
    anomaly_label.hide() # Special titles live in shared markup.
    impact_label.hide()
    current_title.add_theme_color_override("font_color", item.quality_color().lerp(Color("f2eee6"),0.12))
    # ALT pins the compact tooltip; detailed roll history lives in P/Inspect.
    current_body.text = ITEM_MARKUP.item_info(item, _advanced, true, false, false, false)
    for i in range(2):
        var shown_item: Variant = item if i == 0 else (equipped if comparing else null)
        _socket_strips[i].call("bind",shown_item)
        _palette_strips[i].call("bind",shown_item)
        var flavour: RichTextLabel = _flavour_labels[i]
        flavour.text = ITEM_MARKUP.flavour_markup(shown_item,_advanced,true)
        flavour.visible = not flavour.text.is_empty()
    _invalidate_fit()
    if comparing:
        equipped_title.text = "EQUIPPED · " + equipped.display_name()
        equipped_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        _quality_border(equipped_panel, equipped)
        equipped_title.add_theme_color_override("font_color", equipped.quality_color().lerp(Color("f2eee6"),0.12))
        equipped_body.text = ITEM_MARKUP.changes(item, equipped, true) + "\n\n" + ITEM_MARKUP.item_info(equipped, _advanced, true, false, false, false)
    _current_glitter.call("bind",item,true)
    _equipped_glitter.call("bind",equipped,comparing)
    var screen: Vector2 = get_viewport_rect().size
    _show_skill_card(item)
    _desired_popup_size=Vector2(DOUBLE_WIDTH if comparing else SINGLE_WIDTH,0.0)
    _fit_screen(screen)
    var first_show: bool = not visible
    show()
    if first_show:
        if tooltip_fade!=null and tooltip_fade.is_valid():
            tooltip_fade.kill()
        modulate.a=0.0
        tooltip_fade=create_tween()
        tooltip_fade.tween_property(self,"modulate:a",1.0,0.12)
    if first_show or not pinned:
        _place_popup()

func _ignore_card_mouse(node: Node) -> void:
    if node is Control:
        node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for child in node.get_children():
        _ignore_card_mouse(child)

func set_pinned(active: bool) -> void:
    pinned = active
    _ignore_card_mouse(self)
    mouse_filter = Control.MOUSE_FILTER_STOP if pinned else Control.MOUSE_FILTER_IGNORE
    current_body.mouse_filter = Control.MOUSE_FILTER_STOP if pinned else Control.MOUSE_FILTER_IGNORE
    equipped_body.mouse_filter = Control.MOUSE_FILTER_STOP if pinned else Control.MOUSE_FILTER_IGNORE
    for strip in _palette_strips:
        strip.call("set_interactive",pinned)
    for strip in _socket_strips:
        strip.call("set_interactive",pinned)
    if not pinned:
        current_hint.hide()
        equipped_hint.hide()

func _show_skill_card(item: Variant) -> void:
    var message: String=ITEM_MARKUP.skill_hover_details(item,"skill:granted")
    skill_column.visible=not message.is_empty()
    skill_text.text=message
    _invalidate_fit()

func _display_dot_hint(meta: Variant, item: Variant, target: Label) -> void:
    if not pinned or item == null or target == null:
        return
    var message: String = ITEM_MARKUP.skill_hover_details(item, str(meta))
    if message.is_empty():
        target.hide()
        return
    target.hide()
    _show_skill_card(item)

func _on_current_dot_hover(meta: Variant) -> void:
    _display_dot_hint(meta, _current_item, current_hint)

func _on_equipped_dot_hover(meta: Variant) -> void:
    _display_dot_hint(meta, _equipped_item, equipped_hint)

func _on_current_dot_exit(_meta: Variant) -> void:
    current_hint.hide()
    _show_skill_card(_current_item)

func _on_equipped_dot_exit(_meta: Variant) -> void:
    equipped_hint.hide()
    _show_skill_card(_current_item)

func _quality_border(panel: PanelContainer, _item: Variant) -> void:
    # Rarity is carried by the name, item and special border shader. Keep the
    # compact painted frame neutral so the actual stat text remains the focus.
    panel.add_theme_stylebox_override("panel",MATERIAL.compact_panel_style(12))

func _rare_details(item: Variant) -> String:
    var lines: Array[String] = ["RARE SEEDED APPEARANCE", "Cosmetic seed: %d" % item.cosmetic_seed_number()]
    lines.append("Style: " + item.collector_material_label())
    var fx: Dictionary = item.effect_rolls()
    lines.append("Aura: " + GhostWeaponFXLibrary.motif_name(int(fx.get("motif", 0))))
    lines.append("Trail: " + GhostWeaponFXLibrary.trail_name(int(fx.get("trail", 0))))
    lines.append("On hit: " + GhostWeaponFXLibrary.impact_name(item.get_slot(), int(fx.get("impact", 0))))
    if item.get_slot() == "wand":
        lines.append("Spell: " + GhostWeaponFXLibrary.spell_form_name(int(fx.get("form", 0))))
    if item.visual_signature() > 0:
        lines.append("Signature tier: %d" % item.genuine_visual_signature())
    return "\n".join(lines)

func _process(_delta: float) -> void:
    if not visible:
        return
    var mouse: Vector2=get_viewport().get_mouse_position()
    var screen: Vector2=get_viewport_rect().size
    if (_layout_dirty or screen!=_last_screen) and _desired_popup_size.x>0.0:
        _fit_screen(screen)
    var visual_size: Vector2 = size * scale
    if visual_size!=_last_popup_size or screen!=_last_screen or (not pinned and mouse!=_last_mouse):
        if not pinned:
            _place_popup()
        else:
            position=position.clamp(Vector2(10,10),(screen-visual_size-Vector2(10,10)).max(Vector2(10,10)))
        _last_popup_size=visual_size
        _last_screen=screen
        _last_mouse=mouse

# RichTextLabel measures wrapped BBCode rather than an estimated line count.
# Container min-size changes (including the ALT skill hint) trigger a new fit.
# If an unusually long card exceeds the screen, scale the entire card instead
# of clipping its final swatches or introducing a scrollable region.
func _invalidate_fit() -> void:
    _layout_dirty = true

func _fit_screen(screen: Vector2) -> void:
    _layout_dirty = false
    var comparing: bool=equipped_panel.visible
    var available: Vector2=(screen-Vector2(20,24)).max(Vector2(1,1))
    # Keep logical widths large enough to wrap normally, including on narrow
    # screens; use uniform visual scaling only when necessary.
    var w: float=minf(_desired_popup_size.x,maxf(240.0 if not comparing else 488.0,available.x))
    var width: float=(w-COLUMN_GAP)*0.5 if comparing else w
    current_panel.custom_minimum_size.x=width
    equipped_panel.custom_minimum_size.x=width
    for view in _previews:
        var art: TextureRect=view["art"]
        art.custom_minimum_size.y=artwork_height(available.y)
    if skill_column.visible:
        w+=SKILL_WIDTH+COLUMN_GAP
    var natural: Vector2=columns.get_combined_minimum_size()
    size=Vector2(maxf(w,natural.x),maxf(1.0,natural.y))
    var fit: float=minf(1.0,minf(available.x/size.x,available.y/size.y))
    scale=Vector2.ONE*fit

func _place_popup() -> void:
    var screen: Vector2 = get_viewport_rect().size
    var mouse: Vector2 = get_viewport().get_mouse_position()
    var visual_size: Vector2=size*scale
    var x: float = mouse.x + 25.0
    if x + visual_size.x > screen.x - 10.0:
        x = mouse.x - visual_size.x - 25.0
    # Anchor the hovered item's tooltip beside the pointer, not far above it.
    var y: float = mouse.y + 20.0
    if y + visual_size.y > screen.y - 10.0:
        y = mouse.y - visual_size.y - 20.0
    position = Vector2(clampf(x, 10.0, maxf(10.0, screen.x - visual_size.x - 10.0)), clampf(y, 10.0, maxf(10.0, screen.y - visual_size.y - 10.0)))
