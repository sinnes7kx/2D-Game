extends CanvasLayer
const UI_SKIN = preload("res://scripts/ui/painted_hud.gd")
const INPUT_POLICY = preload("res://scripts/ui/input_policy.gd")
var painted_hud: Node
var chaos_indicator: Control
var held_fade: Tween
var palette_lab_banner: Label
var debug_admin: Window
const COLLECTOR_LENS = preload("res://scripts/collector_lens_v179.gd")
const COMBAT_JUICE = preload("res://scripts/combat_juice_v194.gd")
const SILK_V226 = preload("res://scripts/silk_motion_v226.gd")
const PERF_V230 = preload("res://scripts/performance_profiles_v230.gd")
const ATMOSPHERE_MENU=preload("res://scripts/atmosphere_settings_v278.gd")
const GRADE_MENU=preload("res://scripts/gothic_grade_v277.gd")
var collector_lens: Control
const CODEX_PANEL = preload("res://scripts/codex_panel.gd")
var codex_panel: Control
var progression_window: Window
var progression_button: Button
const COLLECTION_VAULT = preload("res://scripts/collection_vault_v181.gd")
var collection_vault: Control
## Minimal node-authored HUD. No dialogue, no lore overlays, no objectives.
## Every onscreen element can be selected, moved or styled in hud.tscn.

const EMOTIONS: Dictionary = {
	"neutral": preload("res://assets/ui/neutral.png"),
	"crying": preload("res://assets/ui/crying.png"),
	"smiling": preload("res://assets/ui/smiling.png"),
	"surprised": preload("res://assets/ui/surprised.png"),
	"worried": preload("res://assets/ui/worried.png")
}

@onready var location_label: Label = $Overlay/LocationLabel
@onready var vigil_label: Label = $Overlay/VigilStatus
@onready var prompt_label: Label = $Overlay/ContextHint
@onready var carrying_label: Label = $Overlay/CarryingHint
@onready var portrait: TextureRect = $Overlay/ExpressionPortrait
@onready var help_panel: Label = $Overlay/ControlsGuide
var controls_window: PanelContainer
var keybindings_v351: Window
var vesper_dialog_v323: ConfirmationDialog
var artisan_v340: Window
var town_remark: PanelContainer
var inventory_panel: PanelContainer
var equipment_panel: PanelContainer
var item_compare_popup: Control
const HOVER_DELAY: float=0.11
var hover_pending: float=-1.0
var hovered_item: Variant = null
var hovered_equipped: Variant = null
var hover_ctrl_down: bool = false
var hover_alt_down: bool = false
var tooltip_pinned: bool = false
var inventory_data: Node
var cursor_item_index: int = -1
var cursor_identity_v284: GhostItemInstance
var drop_click_guard: int = 0
@onready var held_treasure: PanelContainer = $Overlay/HeldTreasure
@onready var held_icon: TextureRect = $Overlay/HeldTreasure/HeldIcon
@onready var pickup_toast: Label = $Overlay/PickupToast
@onready var health_meter: ProgressBar = $Overlay/HealthMeter
@onready var stamina_meter: ProgressBar = $Overlay/StaminaMeter
@onready var dew_label: Label = $Overlay/HealingDew
@onready var lock_label: Label = $Overlay/LockHint
var pickup_time: float = 0.0
var location_time: float = 0.0
var expression_time: float = 0.0
var expression_textures: Dictionary = {}
var active_expression: String="neutral"
var resting_expression: String="neutral"
var portrait_blink_frames: Array[Texture2D]=[]
var portrait_blink_rng: RandomNumberGenerator=RandomNumberGenerator.new()
var portrait_blink_wait: float=6.0
var portrait_blink_age: float=-1.0
const PORTRAIT_BLINK_STOPS: Array[float]=[0.045,0.090,0.130,0.200,0.255,0.305]
const PORTRAIT_ATLAS_PATH: String="res://assets/ui/expressions_v328.png"
const USER_PORTRAIT_V363=preload("res://scripts/ui/user_portrait_v363.gd")
var user_idle_frames_v363: Array[Texture2D]=[]
var user_idle_age_v363: float=0.0
var fps_readout: Label
var fps_refresh_left: float = 0.0
var fps_peak_ms: float = 0.0

# Both panel scenes attach their own controllers (editor-safe native layouts).
func _ready() -> void:
	inventory_panel = $Overlay/InventoryPanel as PanelContainer
	equipment_panel = $Overlay/EquipmentPanel as PanelContainer
	item_compare_popup = $Overlay/ItemComparePopup as Control
	inventory_panel.connect("item_hovered", Callable(self, "_show_item_hover"))
	inventory_panel.connect("item_hover_cleared", Callable(self, "_hide_item_hover"))
	equipment_panel.connect("item_hovered", Callable(self, "_show_item_hover"))
	equipment_panel.connect("item_hover_cleared", Callable(self, "_hide_item_hover"))
	equipment_panel.connect("edit_eyes_requested", Callable(self, "_open_eye_editor"))
	equipment_panel.connect("equipment_action_failed", func(message: String): show_pickup(message))
	equipment_panel.connect("equipped_inspection_requested", _inspect_equipped_item)
	inventory_panel.connect("cursor_pick_requested", Callable(self, "_take_cursor_item"))
	inventory_panel.connect("cursor_place_requested", Callable(self, "_place_cursor_item"))
	inventory_panel.connect("cursor_cancel_requested", Callable(self, "_cancel_cursor_item"))
	inventory_panel.connect("cursor_drop_requested", Callable(self, "_drop_selected_item"))
	inventory_panel.connect("inspect_requested", Callable(self, "_open_collector_lens"))
	vigil_label.visible = false
	prompt_label.visible = false
	carrying_label.visible = false
	help_panel.visible = false
	_build_controls_window()
	pickup_toast.visible = false
	health_meter.visible = false
	stamina_meter.visible = false
	_load_expression_atlas()
	_load_user_idle_v363()
	portrait_blink_rng.randomize()
	portrait_blink_wait=portrait_blink_rng.randf_range(4.5,9.5)
	portrait.texture = expression_textures["neutral"]
	painted_hud=UI_SKIN.new()
	painted_hud.name="PaintedHUD"
	add_child(painted_hud)
	painted_hud.call("setup",self)
	fps_readout = Label.new()
	fps_readout.name = "FPSReadoutV223"
	fps_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_readout.add_theme_font_size_override("font_size", 13)
	fps_readout.add_theme_color_override("font_color", Color("d8cddd"))
	fps_readout.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.07, 0.9))
	fps_readout.z_index = 110
	$Overlay.add_child(fps_readout)
	fps_readout.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps_readout.offset_left = -250.0
	fps_readout.offset_right = -12.0
	fps_readout.offset_top = 10.0
	fps_readout.offset_bottom = 80.0
	fps_readout.hide()
	collector_lens = COLLECTOR_LENS.new()
	collector_lens.name = "CollectorLensV179"
	$Overlay.add_child(collector_lens)
	collector_lens.z_index = 100
	collection_vault = COLLECTION_VAULT.new()
	collection_vault.name = "CollectionVaultV181"
	$Overlay.add_child(collection_vault)
	collection_vault.z_index = 90
	$Overlay.move_child(collector_lens, -1) # Inspector also owns GUI input above vault.
	collection_vault.connect("inspect_requested", Callable(self, "_open_collector_lens"))
	var stash_grid: Control = collection_vault.get("physical_grid")
	stash_grid.connect("item_hovered",Callable(self,"_show_item_hover"))
	stash_grid.connect("item_hover_cleared",Callable(self,"_hide_item_hover"))
	item_compare_popup.z_index=180
	_build_codex_bar()
	_build_debug_admin()
	inventory_panel.call("install_auxiliary_controls",debug_admin.get_node("Margin/Scroll/Controls") if is_instance_valid(debug_admin) else null,collector_lens.get("appearance_host"))

func _build_debug_admin() -> void:
	if not OS.is_debug_build():
		return
	# Separate tool window; nothing is added to the gameplay utility bar.
	debug_admin=Window.new()
	debug_admin.name="DebugAdminMenu"
	debug_admin.title="Admin tools · DEBUG ONLY"
	debug_admin.theme=preload("res://scripts/gothic_ui_v273.gd").shared_theme().duplicate() as Theme
	debug_admin.theme.default_font_size=14
	debug_admin.transient=true
	debug_admin.exclusive=true
	debug_admin.visible=false
	debug_admin.min_size=Vector2i(300,220)
	add_child(debug_admin)
	var margin: MarginContainer=MarginContainer.new()
	margin.name="Margin"
	debug_admin.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,8)
	var scroll: ScrollContainer=ScrollContainer.new()
	scroll.name="Scroll"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var controls: VBoxContainer=VBoxContainer.new()
	controls.name="Controls"
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation",5)
	scroll.add_child(controls)
	var close: Button=Button.new()
	close.text="Close · Esc"
	close.pressed.connect(debug_admin.hide)
	controls.add_child(close)
	var level_preview: Button=Button.new()
	level_preview.text="Preview level-up effect"
	level_preview.focus_mode=Control.FOCUS_NONE
	level_preview.pressed.connect(_preview_level_up_fx)
	controls.add_child(level_preview)
	var top_fx: Button=Button.new()
	top_fx.text="Preview all equipped · 6 White / Godlike / Motes"
	top_fx.pressed.connect(_preview_all_wearables_v357.bind(true))
	controls.add_child(top_fx)
	var reset_fx: Button=Button.new()
	reset_fx.text="Clear all equipped effect previews"
	reset_fx.pressed.connect(_preview_all_wearables_v357.bind(false))
	controls.add_child(reset_fx)
	debug_admin.close_requested.connect(debug_admin.hide)
	debug_admin.window_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_F10]:
			debug_admin.hide()
			debug_admin.set_input_as_handled())

func _toggle_debug_admin() -> void:
	if not OS.is_debug_build() or not is_instance_valid(debug_admin):
		return
	if debug_admin.visible:
		debug_admin.hide()
		return
	_cancel_cursor_item()
	_hide_item_hover()
	debug_admin.popup_centered_clamped(Vector2i(340,330),0.90)

func _preview_level_up_fx() -> void:
	if not OS.is_debug_build():
		return
	var hero: Node2D = get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
	if not is_instance_valid(hero):
		return
	debug_admin.hide()
	preload("res://scripts/ui/level_up_effect.gd").play_on(hero)

func _build_codex_bar() -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "CodexUtilityBar"
	$Overlay.add_child(bar)
	bar.theme=preload("res://scripts/gothic_ui_v273.gd").shared_theme()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bar.offset_left = 20.0
	bar.offset_right = 224.0
	bar.offset_top = -54.0
	bar.offset_bottom = -12.0
	for entry in [["Menu","Menu","menu"],["Effects","Effects","effects"],["Codex","Discoveries","codex"],["Reliquary","Reliquary","reliquary"]]:
		var button: Button = Button.new()
		button.tooltip_text = str(entry[0])
		button.icon = load("res://assets/ui/codex/"+str(entry[2])+".svg") as Texture2D
		button.expand_icon = true
		button.custom_minimum_size = Vector2(44,40)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_color_override("font_color",Color("e2cbd5"))
		button.button_down.connect(_open_codex_section.bind(str(entry[1])))
		bar.add_child(button)
	var map_button: Button=Button.new()
	map_button.text=""
	map_button.icon=preload("res://assets/ui/map_folded.svg")
	map_button.expand_icon=true
	map_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	map_button.tooltip_text="Map · M"
	map_button.focus_mode=Control.FOCUS_NONE
	map_button.custom_minimum_size=Vector2(44,40)
	map_button.pressed.connect(_toggle_room_map)
	bar.add_child(map_button)
	progression_window=preload("res://scripts/ui/progression_crucible_window.gd").new()
	progression_window.name="ProgressionCrucibleWindow"
	add_child(progression_window)
	for section in range(2):
		var button: Button=Button.new()
		button.name="PathsButton" if section==0 else "CrucibleButton"
		button.icon=preload("res://assets/ui/codex/paths.svg") if section==0 else preload("res://assets/ui/codex/crucible.svg")
		button.expand_icon=true
		button.custom_minimum_size=Vector2(44,40)
		button.focus_mode=Control.FOCUS_NONE
		button.tooltip_text="Paths · character level and skill tree" if section==0 else "Mourning Crucible · transmutation"
		button.pressed.connect(_open_progression_section.bind(section))
		bar.add_child(button)
		if section==0:
			progression_button=button
	codex_panel = CODEX_PANEL.new()
	codex_panel.name = "CodexPanel"
	$Overlay.add_child(codex_panel)
	codex_panel.z_index = 85
	codex_panel.connect("menu_action_requested",_on_presentation_setting)

func _open_progression_section(section: int) -> void:
	if is_menu_open() or has_cursor_item() or not is_instance_valid(progression_window):
		return
	_hide_item_hover()
	progression_window.call("open_section",section)

func _refresh_progression_hint() -> void:
	if is_instance_valid(progression_button) and is_instance_valid(inventory_data):
		progression_button.tooltip_text="Level %d · %d XP · Paths"%[inventory_data.character_level(),inventory_data.character_xp]
		progression_button.text=str(inventory_data.character_level())

func _open_codex_section(section: String) -> void:
	if is_menu_open() or has_cursor_item():
		return
	_hide_item_hover()
	codex_panel.call("show_section",section)

# Reuse existing presentation settings and persistence policy. No new
# configuration format, save write, gameplay setting or simulation clock.
func _on_presentation_setting(action: String) -> void:
	var grade: Node=get_parent().get_node_or_null("GothicGradeV277")
	match action:
		"graphics":
			PERF_V230.cycle()
		"atmosphere":
			ATMOSPHERE_MENU.cycle()
		"shadows":
			ATMOSPHERE_MENU.cycle_shadows()
		"ambience":
			ATMOSPHERE_MENU.cycle_audio()
		"music":
			ATMOSPHERE_MENU.cycle_music()
		"grade":
			if is_instance_valid(grade) and grade.has_method("cycle"):
				grade.call("cycle")
		"cloth":
			SILK_V226.enabled=not SILK_V226.enabled
		"shake":
			COMBAT_JUICE.set_shake_level(_next_level(COMBAT_JUICE.shake_level))
		"sound":
			COMBAT_JUICE.set_sound_level(_next_level(COMBAT_JUICE.sound_level))
		"fps":
			fps_readout.visible=not fps_readout.visible
			fps_refresh_left=0.0
			fps_peak_ms=0.0
		"controls":
			codex_panel.hide()
			controls_window.show()
			return
	ATMOSPHERE_MENU.ensure_loaded()
	var values: Dictionary={
		"graphics":PERF_V230.label(),
		"atmosphere":ATMOSPHERE_MENU.NAMES[ATMOSPHERE_MENU.preset],
		"shadows":ATMOSPHERE_MENU.SHADOW_NAMES[ATMOSPHERE_MENU.shadow_quality],
		"ambience":ATMOSPHERE_MENU.AUDIO_NAMES[ATMOSPHERE_MENU.audio_preset],
		"music":ATMOSPHERE_MENU.MUSIC_NAMES[ATMOSPHERE_MENU.music_preset],
		"cloth":"On" if SILK_V226.enabled else "Off",
		"shake":"%d%%"%roundi(COMBAT_JUICE.shake_level*100.0),
		"sound":"%d%%"%roundi(COMBAT_JUICE.sound_level*100.0),
		"fps":"On" if fps_readout.visible else "Off"
	}
	if is_instance_valid(grade) and grade.has_method("cycle"):
		values["grade"]=GRADE_MENU.NAMES[clampi(int(grade.get("preset")),0,GRADE_MENU.NAMES.size()-1)]
	codex_panel.call("refresh_menu_values",values)

static func _next_level(value: float) -> float:
	return 0.5 if value>0.75 else (0.0 if value>0.25 else 1.0)

func bind_inventory(value: Node, preview_frames: SpriteFrames = null) -> void:
	if is_instance_valid(inventory_data) and inventory_data.contents_changed.is_connected(_refresh_palette_lab_banner):
		inventory_data.contents_changed.disconnect(_refresh_palette_lab_banner)
	if is_instance_valid(inventory_data) and inventory_data.has_signal("progression_changed") and inventory_data.progression_changed.is_connected(_refresh_progression_hint):
		inventory_data.progression_changed.disconnect(_refresh_progression_hint)
	inventory_data = value
	if is_instance_valid(progression_window) and is_instance_valid(value) and value.has_signal("progression_changed"):
		progression_window.call("bind_inventory",value)
		value.progression_changed.connect(_refresh_progression_hint)
		_refresh_progression_hint()
	if OS.is_debug_build() and value!=null and value.has_method("is_palette_lab_active"):
		if palette_lab_banner==null:
			palette_lab_banner=Label.new()
			palette_lab_banner.text="PALETTE LAB · NO SAVING · RELAUNCH TO RESTORE"
			palette_lab_banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			palette_lab_banner.add_theme_color_override("font_color",Color("e5bd91"))
			palette_lab_banner.add_theme_font_size_override("font_size",12)
			palette_lab_banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
			$Overlay.add_child(palette_lab_banner)
			palette_lab_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			palette_lab_banner.offset_left=-200
			palette_lab_banner.offset_right=200
			palette_lab_banner.offset_top=8
			palette_lab_banner.offset_bottom=30
		value.contents_changed.connect(_refresh_palette_lab_banner)
		_refresh_palette_lab_banner()
	if is_instance_valid(codex_panel):
		codex_panel.set("inventory",value)
	if is_instance_valid(painted_hud):
		painted_hud.call("bind_inventory",value)
	if inventory_panel.has_method("bind_inventory"):
		inventory_panel.call("bind_inventory", value)
	if equipment_panel.has_method("bind_inventory"):
		equipment_panel.call("bind_inventory", value, preview_frames)
	if collector_lens != null and collector_lens.has_method("bind_inventory"):
		collector_lens.call("bind_inventory", value)

func _refresh_palette_lab_banner() -> void:
	if is_instance_valid(palette_lab_banner):
		palette_lab_banner.visible=is_instance_valid(inventory_data) and inventory_data.has_method("is_palette_lab_active") and inventory_data.is_palette_lab_active()

func set_vigil_status(in_moor: bool, gathered: int, completed: bool) -> void:
	vigil_label.visible = in_moor
	if completed:
		vigil_label.text = "MOOR VIGIL  ·  WARDEN VANQUISHED"
	elif gathered >= 4:
		vigil_label.text = "MOOR VIGIL  ·  4 / 4  ·  SEEK THE WARDEN ALTAR"
	else:
		vigil_label.text = "MOOR VIGIL  ·  %d / 4 LAMENTS" % gathered

# After the Warden falls, reuse the quiet objective line rather than adding
# another HUD panel. The old Four Laments status method stays compatible.
func set_bellglass_status(in_moor: bool, warden_defeated: bool, echoes: int) -> void:
	if not in_moor or not warden_defeated:
		return
	if echoes >= 3:
		vigil_label.text = "BELLGLASS ECHOES  ·  3 / 3  ·  CLAIM THE RELIQUARY"
	else:
		vigil_label.text = "BELLGLASS ECHOES  ·  %d / 3  ·  HOOK  /  FROST  /  JUMP SHOT" % echoes

# Reuse the already-authored quiet objective label only while an optional
# early-room trial is active. No permanent quest HUD or new blocking panel.
func set_echo_trial_progress(active: bool, title_text: String = "", wave: int = 0, waves: int = 0, seconds: float = 0.0, hits: int = 0) -> void:
	if not active:
		vigil_label.visible = false
		return
	vigil_label.visible = true
	vigil_label.text = "%s  ·  %d / %d  ·  %.1f s  ·  HITS %d" % [title_text, wave, waves, seconds, hits]

# v1.48: same restrained objective line as trials, visible only during the run.
func set_rose_run_progress(active: bool, hooked: int = 0, remaining: float = 0.0) -> void:
	if not active:
		vigil_label.visible = false
		return
	vigil_label.visible = true
	vigil_label.text = "ROSE PATH  ·  %d / 3  ·  %.1f s" % [hooked, maxf(0.0, remaining)]

func bind_chaos(value: Node) -> void:
	if not is_instance_valid(chaos_indicator):
		chaos_indicator = preload("res://scripts/ui/chaos_indicator.gd").new()
		chaos_indicator.name = "ChaosIndicator"
		$Overlay.add_child(chaos_indicator)
		chaos_indicator.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		chaos_indicator.offset_left = -60.0
		chaos_indicator.offset_right = -12.0
		chaos_indicator.offset_top = 88.0
		chaos_indicator.offset_bottom = 136.0
	chaos_indicator.call("bind_inventory", value)

func show_pickup(label_text: String, tint: Color = Color("d9cbd0")) -> void:
	pickup_toast.text = label_text.to_upper()
	pickup_toast.add_theme_color_override("font_color", tint)
	pickup_toast.visible = true
	pickup_toast.modulate.a = 0.90
	pickup_time = 2.6

func _process(delta: float) -> void:
	if is_instance_valid(town_remark) and town_remark.visible and is_menu_open():
		close_town_remark()
	if is_instance_valid(fps_readout) and fps_readout.visible:
		fps_peak_ms = maxf(fps_peak_ms, delta * 1000.0)
		fps_refresh_left -= delta
		if fps_refresh_left <= 0.0:
			fps_refresh_left = 0.25
			var fps: float = float(Engine.get_frames_per_second())
			var texture_mib: float = float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0
			var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			fps_readout.text = "%s  ·  %d FPS\nAvg %.1f ms  ·  Peak %.1f ms\nDraws: %d  ·  Tex: %.0f MiB" % [PERF_V230.label(), roundi(fps), 1000.0 / maxf(1.0, fps), fps_peak_ms, draw_calls, texture_mib]
			var budget: Node=get_parent().get_node_or_null("Room/MoorPerformanceDirector")
			if is_instance_valid(budget):
				fps_readout.text+="\nMoor AI: %d active · %d asleep"%[int(budget.get("awake_enemies")),int(budget.get("sleeping_enemies"))]
			fps_peak_ms = 0.0
	if hover_pending>=0.0:
		hover_pending-=delta
		if hover_pending<=0.0:
			hover_pending=-1.0
			_present_pending_hover()
	# ALT locks the tooltip at its last position so its star and color
	# details can be inspected without the panel chasing the pointer.
	if item_compare_popup != null and item_compare_popup.visible:
		var alt_now: bool = Input.is_key_pressed(KEY_ALT)
		var ctrl_now: bool = Input.is_key_pressed(KEY_CTRL)
		_sync_hover_modifiers(alt_now,ctrl_now)
	if drop_click_guard > 0:
		drop_click_guard -= 1
	if cursor_item_index >= 0 and inventory_data != null:
		cursor_item_index=inventory_data.contents.find(cursor_identity_v284)
		inventory_panel.call("set_cursor_item",cursor_item_index)
		var carried: Variant = inventory_data.get_item(cursor_item_index)
		if carried == null or not inventory_data.is_backpack_index(cursor_item_index):
			_cancel_cursor_item()
		else:
			var mouse: Vector2 = get_viewport().get_mouse_position()
			var viewport_size: Vector2 = get_viewport().get_visible_rect().size
			var bounds: Vector2 = (viewport_size - held_treasure.size).max(Vector2.ZERO)
			held_treasure.position = (mouse + Vector2(19,20)).clamp(Vector2.ZERO,bounds)
	if pickup_time > 0.0:
		pickup_time -= delta
		pickup_toast.modulate.a = clampf(pickup_time / 0.7, 0.0, 0.90)
		if pickup_time <= 0.0:
			pickup_toast.visible = false
	if location_time > 0.0:
		location_time -= delta
		location_label.modulate.a = 1.0
	if expression_time > 0.0:
		expression_time -= delta
		if expression_time <= 0.0:
			active_expression=resting_expression
			portrait.texture=expression_textures.get(resting_expression,EMOTIONS["neutral"])
	_tick_portrait_blink(delta)

func has_cursor_item() -> bool:
	return cursor_item_index >= 0 or drop_click_guard > 0

# Select the actual equipped object for socket/cosmetic details.
func _inspect_equipped_item(item: GhostItemInstance) -> void:
	if item == null:
		return
	if cursor_item_index >= 0:
		_cancel_cursor_item()
	inventory_panel.show()
	inventory_panel.call("focus_item_for_inspection", item)

func _take_cursor_item(index: int) -> void:
	if inventory_data == null or cursor_item_index >= 0 or not inventory_data.is_backpack_index(index):
		return
	var item: Variant = inventory_data.get_item(index)
	if item == null:
		return
	cursor_item_index = index
	cursor_identity_v284=item
	inventory_panel.call("set_cursor_item", index)
	held_icon.texture = UI_SKIN.cropped_icon(preload("res://scripts/ui/weapon_icon_v357.gd").texture(item.definition)) if item.definition != null else null
	if is_instance_valid(held_fade):
		held_fade.kill()
	var bounds: Vector2 = (get_viewport().get_visible_rect().size - held_treasure.size).max(Vector2.ZERO)
	held_treasure.position = (get_viewport().get_mouse_position() + Vector2(19,20)).clamp(Vector2.ZERO,bounds)
	held_treasure.modulate.a = 0.55
	held_treasure.show()
	held_fade = create_tween()
	held_fade.tween_property(held_treasure,"modulate:a",1.0,0.10).set_ease(Tween.EASE_OUT)
	_hide_item_hover()

func _cancel_cursor_item() -> void:
	cursor_item_index = -1
	cursor_identity_v284=null
	inventory_panel.call("set_cursor_item", -1)
	held_treasure.hide()
	held_icon.texture = null
	_hide_item_hover()

func _place_cursor_item(page: int, col: int, row: int) -> void:
	if cursor_item_index < 0 or inventory_data == null:
		return
	cursor_item_index=inventory_data.contents.find(cursor_identity_v284)
	var item: Variant = inventory_data.get_item(cursor_item_index) if cursor_item_index>=0 else null
	if item == null:
		_cancel_cursor_item()
		return
	if inventory_data.place_or_swap_v284(cursor_item_index,page,col,row):
		_cancel_cursor_item()
		inventory_panel.call("show_placement", page, col, row, inventory_data.get_item_size(item))
	else:
		show_pickup("ITEM WILL NOT FIT THERE")

func _drop_selected_item(index: int) -> void:
	if inventory_data == null or index < 0:
		return
	# Do not silently drop a different item from the one being carried.
	if cursor_item_index >= 0:
		index=inventory_data.contents.find(cursor_identity_v284)
		if index<0:
			_cancel_cursor_item()
			return
	if get_parent().call("drop_inventory_item", index):
		drop_click_guard = 2
		_cancel_cursor_item()
		inventory_panel.call("clear_selection")

func _build_controls_window() -> void:
	controls_window=PanelContainer.new()
	controls_window.name="ControlsCodex"
	$Overlay.add_child(controls_window)
	controls_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls_window.offset_left=80.0
	controls_window.offset_right=-80.0
	controls_window.offset_top=48.0
	controls_window.offset_bottom=-48.0
	controls_window.z_index=105
	preload("res://scripts/gothic_ui_v273.gd").apply(controls_window)
	preload("res://scripts/gothic_ui_v273.gd").frame(controls_window)
	var stack: VBoxContainer=VBoxContainer.new()
	controls_window.add_child(stack)
	var top: HBoxContainer=HBoxContainer.new()
	stack.add_child(top)
	var heading: Label=Label.new()
	heading.text="CONTROLS  /  Combat & Exploration"
	heading.add_theme_font_size_override("font_size",22)
	preload("res://scripts/gothic_ui_v273.gd").title(heading)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	var close: Button=Button.new()
	preload("res://scripts/gothic_ui_v273.gd").style_close(close)
	close.pressed.connect(controls_window.hide)
	top.add_child(close)
	var rebind: Button = Button.new()
	rebind.text = "Customize keys"
	rebind.pressed.connect(_open_keybindings_v351)
	top.add_child(rebind)
	var scroll: ScrollContainer=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	var rows: VBoxContainer=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var sections: Array=[
		["MOVEMENT", [["WASD / Arrows","Move independently of cursor"],["Mouse","Aim / face cursor"],["Shift","Sprint"],["Ctrl (hold)","Sneak"],["V","Drag / release corpse"],["Space","Backstep away from aim"],["C","Jump"],["L / Wheel","Target lock / cycle"]]],
		["COMBAT", [["Mouse1","Light attack"],["Mouse2","Heavy attack / hold charge where supported"],["F / Mouse4 / P / Mouse3","Parry · time incoming melee contact"],["1 / Shift + Mouse2","Equipped unique skill · hold/release where supported"],["WASD + held charge","Backpedal or strafe at 45% walking speed"],["Space during grounded charge","Cancel supported charge into dodge"],["Mouse1 / Mouse2 (wand)","Normal / strong weapon shot"],["4 / N","Heal"]]],
		["COMBOS", [["Mouse1 × 3","Light chain"],["Mouse1 × 2 → Mouse2","Heavy finisher"],["Backstep → Mouse2","Lunge in follow-up window"],["Successful parry → Attack","Counter window"],["Jump → Mouse2","Aerial attack"]]],
		["EXPLORATION", [["E","Interact / collect"],["2 / Q","Rose-hook · pull or traverse by target"],["3 / R","Legacy explicit traverse binding"],["5","Reserved skill slot"],["G / T","Drop / throw object"]]],
		["INVENTORY & CODEX", [["B / I / Tab","Inventory and equipment"],["Right-click item","Context actions: inspect, socket, drop or destroy"],["Ctrl + G / Navigate","Focus backpack; arrows / D-pad, confirm to pick or place"],["P / Shift + Mouse2 (inventory or stash)","Collector Lens"],["Ctrl + Mouse1","Equip / unequip"],["Shift + Mouse1 (stash)","Quick transfer"],["Ctrl / Alt (hover)","Compare / advanced details"],["Bottom-left icons","Menu · Effects · Codex · Reliquary"]]],
		["PRESENTATION", [["Shift + F2","FPS display"],["Shift + F3","Graphics profile"],["Shift + F4","Hair and dress motion"],["Shift + F5 / F6","Atmosphere / gothic filter"],["F8 / F9","Camera shake / impact sound"]]]
	]
	if OS.is_debug_build():
		sections.append(["DEBUG ONLY",[["F10","Open separate admin tool window"]]])
	for section in sections:
		var label: Label=Label.new()
		label.text=str(section[0])
		label.add_theme_font_size_override("font_size",17)
		label.add_theme_color_override("font_color",Color("e3ccd6"))
		rows.add_child(label)
		for entry in section[1]:
			var line: HBoxContainer=HBoxContainer.new()
			rows.add_child(line)
			var key: Label=Label.new()
			key.text=str(entry[0])
			key.custom_minimum_size.x=238.0
			key.add_theme_color_override("font_color",Color("e2d4df"))
			line.add_child(key)
			var description: Label=Label.new()
			description.text=str(entry[1])
			description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			description.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			line.add_child(description)
		rows.add_child(HSeparator.new())
	controls_window.hide()

func _typing_in_ui() -> bool:
	var focus: Control=get_viewport().gui_get_focus_owner()
	return is_instance_valid(focus) and (focus is LineEdit or focus is TextEdit)

func _native_modal_open() -> bool:
	return INPUT_POLICY.window_open(progression_window) or INPUT_POLICY.window_open(keybindings_v351) or INPUT_POLICY.window_open(artisan_v340) or INPUT_POLICY.window_open(vesper_dialog_v323) or INPUT_POLICY.window_open(debug_admin) or (is_instance_valid(inventory_panel) and bool(inventory_panel.call("has_native_modal")))

func _input(event: InputEvent) -> void:
	# A native inventory/market dialog owns Escape/Enter and all pointer input.
	if INPUT_POLICY.window_open(progression_window) or INPUT_POLICY.window_open(artisan_v340) or INPUT_POLICY.window_open(vesper_dialog_v323) or (is_instance_valid(inventory_panel) and bool(inventory_panel.call("has_native_modal"))):
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_F10:
		_toggle_debug_admin()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(debug_admin) and debug_admin.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		debug_admin.hide()
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(controls_window) and controls_window.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode==KEY_H or event.keycode==KEY_ESCAPE):
			controls_window.hide()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(codex_panel) and codex_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			codex_panel.hide()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(collector_lens) and collector_lens.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			collector_lens.call("close_lens")
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(collection_vault) and collection_vault.visible:
		var grid: Control=collection_vault.get("physical_grid")
		if bool(collection_vault.get("grid_mode")) and INPUT_POLICY.inspect_gesture(event,_typing_in_ui()) and grid.get("held")==null:
			var candidate: GhostItemInstance=grid.call("inspection_target") as GhostItemInstance
			if candidate!=null:
				_open_collector_lens(candidate)
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			if bool(collection_vault.get("grid_mode")) and collection_vault.get("physical_grid").get("held")!=null:
				collection_vault.get("physical_grid").call("cancel")
			else:
				collection_vault.hide()
			get_viewport().set_input_as_handled()
		return
	var typing: bool=_typing_in_ui()
	if INPUT_POLICY.text_owns_key(event,typing):
		return # Let the focused editor receive P/B/I/Tab rather than inspect/close.
	if inventory_panel.visible and event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.physical_keycode==KEY_G:
		inventory_panel.call("focus_backpack_grid")
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(painted_hud) and INPUT_POLICY.inventory_tab_shortcut(event,bool(painted_hud.call("can_cycle_inventory_tab")),typing):
		painted_hud.call("cycle_inventory_tab")
		get_viewport().set_input_as_handled()
		return
	if is_menu_open():
		var inspect: bool=INPUT_POLICY.inspect_gesture(event,typing)
		# Right-click always cancels a held reservation before inspecting.
		if inspect and not (event is InputEventMouseButton and cursor_item_index>=0):
			var candidate: GhostItemInstance = cursor_identity_v284 if cursor_item_index>=0 else hovered_item as GhostItemInstance
			if candidate == null or candidate.definition == null:
				candidate = inventory_panel.call("selected_item_for_inspection") as GhostItemInstance
			if candidate != null:
				_open_collector_lens(candidate)
				get_viewport().set_input_as_handled()
				return
	if cursor_item_index < 0 or not (event is InputEventMouseButton):
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if not mouse_event.pressed:
		return
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_cursor_item()
		drop_click_guard = 2
		get_viewport().set_input_as_handled()
		return
	if mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	if is_menu_open():
		# Inventory and equipment own their mouse input; only clicks on bare
		# world space (outside both windows) may release a carried treasure.
		if UI_SKIN.contains_screen_point(inventory_panel,mouse_event.position) or UI_SKIN.contains_screen_point(equipment_panel,mouse_event.position) or UI_SKIN.contains_screen_point(painted_hud.get("tabs") as Control,mouse_event.position) or bool(equipment_panel.call("owns_stats_point",mouse_event.position)):
			return
	_drop_selected_item(cursor_item_index)
	get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if INPUT_POLICY.text_owns_key(event,_typing_in_ui()):
		get_viewport().set_input_as_handled()
		return
	if _native_modal_open():
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(controls_window) and controls_window.visible:
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(codex_panel) and codex_panel.visible:
		get_viewport().set_input_as_handled()
		return
	# Session-only accessibility controls; saves and combat are unaffected.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F5 and event.shift_pressed:
			var mode: String = preload("res://scripts/atmosphere_settings_v278.gd").cycle()
			show_pickup("WORLD ATMOSPHERE  ·  "+mode)
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F6 and event.shift_pressed:
			var grade: Node = get_parent().get_node_or_null("GothicGradeV277")
			if grade!=null and grade.has_method("cycle"):
				show_pickup("GOTHIC FILTER  ·  "+str(grade.call("cycle")))
				get_viewport().set_input_as_handled()
				return
		if event.physical_keycode == KEY_F3 and event.shift_pressed:
			PERF_V230.cycle()
			show_pickup("GRAPHICS PROFILE  ·  " + PERF_V230.label().to_upper())
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F4 and event.shift_pressed:
			SILK_V226.enabled = not SILK_V226.enabled
			show_pickup("HAIR / DRESS MOTION  ·  " + ("ON" if SILK_V226.enabled else "OFF"))
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F2 and event.shift_pressed:
			fps_readout.visible = not fps_readout.visible
			fps_refresh_left = 0.0
			fps_peak_ms = 0.0
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F8:
			var shake_next: float = _next_level(COMBAT_JUICE.shake_level)
			COMBAT_JUICE.set_shake_level(shake_next)
			show_pickup("CAMERA SHAKE  ·  %d%%" % roundi(shake_next * 100.0))
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_F9:
			var sound_next: float = _next_level(COMBAT_JUICE.sound_level)
			COMBAT_JUICE.set_sound_level(sound_next)
			show_pickup("IMPACT SFX  ·  %d%%" % roundi(sound_next * 100.0))
			get_viewport().set_input_as_handled()
			return
	if is_instance_valid(collection_vault) and collection_vault.visible:
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(collector_lens) and collector_lens.visible:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(painted_hud) and bool(painted_hud.call("map_is_open")):
			if event.physical_keycode==KEY_M or event.keycode==KEY_ESCAPE:
				painted_hud.call("toggle_map")
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode==KEY_M:
			_toggle_room_map()
			get_viewport().set_input_as_handled()
			return
		if (event.keycode == KEY_TAB or event.physical_keycode in [KEY_I, KEY_B]) and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
			# A single Diablo-like view contains equipment and backpack together.
			var opening: bool = not (inventory_panel.visible or equipment_panel.visible)
			if opening:
				painted_hud.call("open_inventory",0)
				dismiss_item_hover()
			else:
				close_inventory_view()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and cursor_item_index >= 0:
			_cancel_cursor_item()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and is_menu_open():
			close_inventory_view()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and not has_cursor_item():
			_open_codex_section("Menu")
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_H:
			if not is_menu_open() and not has_cursor_item():
				controls_window.show()
			get_viewport().set_input_as_handled()

func _sync_hover_modifiers(alt_now: bool, ctrl_now: bool) -> void:
	if not is_instance_valid(item_compare_popup) or not item_compare_popup.visible:
		return
	var was_pinned: bool = tooltip_pinned
	if alt_now != was_pinned:
		tooltip_pinned = alt_now
		item_compare_popup.call("set_pinned",tooltip_pinned)
		if not tooltip_pinned:
			if hovered_item == null:
				item_compare_popup.hide()
				return
			hover_ctrl_down = ctrl_now
			hover_alt_down = alt_now
			item_compare_popup.call("display_item",hovered_item,hovered_equipped if ctrl_now else null,false)
			return
	if hovered_item != null and not was_pinned and (ctrl_now != hover_ctrl_down or alt_now != hover_alt_down):
		hover_ctrl_down = ctrl_now
		hover_alt_down = alt_now
		item_compare_popup.call("display_item",hovered_item,hovered_equipped if ctrl_now else null,alt_now)

func _show_item_hover(item: Variant, equipped: Variant) -> void:
	# Track the live pointer target even while the old card is pinned.
	hovered_item = item
	hovered_equipped = equipped if item != null and equipped != null and equipped != item and item.get_slot() == equipped.get_slot() else null
	hover_pending=-1.0
	if not is_instance_valid(item_compare_popup):
		return
	if tooltip_pinned and item_compare_popup.visible and Input.is_key_pressed(KEY_ALT):
		return
	tooltip_pinned = false
	item_compare_popup.call("set_pinned",false)
	item_compare_popup.hide()
	if item!=null:
		if Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_CTRL):
			_present_pending_hover()
		else:
			hover_pending=HOVER_DELAY

func _present_pending_hover() -> void:
	if hovered_item==null or not is_instance_valid(item_compare_popup):
		return
	var item: Variant=hovered_item
	hover_ctrl_down = Input.is_key_pressed(KEY_CTRL)
	hover_alt_down = Input.is_key_pressed(KEY_ALT)
	if (inventory_panel.visible or equipment_panel.visible or (is_instance_valid(collection_vault) and collection_vault.visible)) and cursor_item_index < 0:
		tooltip_pinned = hover_alt_down
		item_compare_popup.call("set_pinned", tooltip_pinned)
		item_compare_popup.call("display_item", item, hovered_equipped if hover_ctrl_down else null, hover_alt_down)

func _hide_item_hover() -> void:
	hover_pending=-1.0
	hovered_item = null
	hovered_equipped = null
	if is_instance_valid(item_compare_popup):
		if tooltip_pinned and item_compare_popup.visible and Input.is_key_pressed(KEY_ALT):
			return
		tooltip_pinned = false
		item_compare_popup.call("set_pinned", false)
		item_compare_popup.hide()

func set_location(label_text: String) -> void:
	location_label.text = label_text
	location_time = 3.5
	location_label.modulate.a = 1.0

func _toggle_room_map() -> void:
	if not is_instance_valid(painted_hud):
		return
	if bool(painted_hud.call("map_is_open")) or (not is_menu_open() and not has_cursor_item()):
		painted_hud.call("toggle_map")

func set_map_room(view: Node2D,actor: Node2D) -> void:
	if is_instance_valid(painted_hud):
		painted_hud.call("bind_room",view,actor)

func dismiss_item_hover() -> void:
	tooltip_pinned=false
	_hide_item_hover()

func close_inventory_view() -> void:
	_cancel_cursor_item()
	inventory_panel.hide()
	equipment_panel.hide()
	dismiss_item_hover()
	painted_hud.call("layout_inventory")

func set_prompt(label_text: String) -> void:
	prompt_label.text = label_text
	prompt_label.visible = not label_text.is_empty()

func set_carrying(active: bool) -> void:
	carrying_label.visible = active

# Full-resolution portrait tiles, cropped from the supplied reference.
# Keep the existing imported atlas usable when the optional new asset has not
# been copied to the repository yet (e.g. old installs and CI).
static func portrait_tile(sheet: Texture2D,col: int,row: int,cell: Vector2) -> AtlasTexture:
	var tile: AtlasTexture=AtlasTexture.new()
	tile.atlas=sheet
	tile.region=Rect2(Vector2(col,row)*cell,cell)
	tile.filter_clip=true
	return tile

func _load_expression_atlas() -> void:
	expression_textures=EMOTIONS.duplicate()
	portrait_blink_frames.clear()
	var full: Texture2D=load(PORTRAIT_ATLAS_PATH) as Texture2D if ResourceLoader.exists(PORTRAIT_ATLAS_PATH,"Texture2D") else null
	if full!=null and full.get_size()==Vector2(1440,768):
		var cell: Vector2=Vector2(240,256)
		var names: Array[String]=["neutral","shy","surprised","crying","worried","gentle","sad","focused","smiling","eyes_lowered"]
		for i in range(names.size()):
			expression_textures[names[i]]=portrait_tile(full,i%5,floori(float(i)/5.0),cell)
		expression_textures["angry"]=expression_textures["focused"]
		expression_textures["gentle_surprise"]=expression_textures["gentle"]
		for i in range(6):
			portrait_blink_frames.append(portrait_tile(full,i,2,cell))
		# The first open blink tile is the actual resting pose: no face jump
		# when the eyelids first start to move.
		expression_textures["neutral"]=portrait_blink_frames[0]
		expression_textures["half_blink"]=portrait_blink_frames[2]
		expression_textures["full_blink"]=portrait_blink_frames[3]
		return
	var sheet: Texture2D=preload("res://assets/ui/expressions_v304_compact.webp")
	var path: String="res://assets/ui/expressions_v304.png"
	if ResourceLoader.exists(path,"Texture2D"):
		var older: Texture2D=load(path) as Texture2D
		if older!=null and older.get_size()==Vector2(1200,576):
			sheet=older
	var old_cell: Vector2=sheet.get_size()/Vector2(5,2)
	var old_names: Array[String]=["neutral","surprised","crying","worried","gentle_surprise","angry","focused","smiling","half_blink","full_blink"]
	for i in range(old_names.size()):
		expression_textures[old_names[i]]=portrait_tile(sheet,i%5,floori(float(i)/5.0),old_cell)
	for key in ["neutral","half_blink","half_blink","full_blink","half_blink","neutral"]:
		portrait_blink_frames.append(expression_textures[key] as Texture2D)

static func portrait_blink_index(age: float) -> int:
	if age<0.0:
		return -1
	for i in range(PORTRAIT_BLINK_STOPS.size()):
		if age<PORTRAIT_BLINK_STOPS[i]:
			return i
	return -1

func _reset_portrait_blink() -> void:
	portrait_blink_age=-1.0
	portrait_blink_wait=portrait_blink_rng.randf_range(4.5,9.5)

func _tick_portrait_blink(delta: float) -> void:
	if portrait_blink_frames.size() not in [6,8]:
		return
	# Never replace a meaningful reaction, low-health worry, or modal UI.
	if active_expression!="neutral" or resting_expression!="neutral" or expression_time>0.0 or is_menu_open():
		if portrait_blink_age>=0.0:
			_reset_portrait_blink()
			portrait.texture=expression_textures.get(active_expression,EMOTIONS["neutral"])
		if active_expression!="neutral" or resting_expression!="neutral":
			user_idle_age_v363=0.0
		return
	if portrait_blink_age<0.0:
		portrait_blink_wait-=delta
		if portrait_blink_wait>0.0:
			if not user_idle_frames_v363.is_empty():
				user_idle_age_v363+=delta
				portrait.texture=user_idle_frames_v363[USER_PORTRAIT_V363.idle_index(user_idle_age_v363)]
			return
		portrait_blink_age=0.0
		user_idle_age_v363=0.0
	else:
		portrait_blink_age+=delta
	var index: int=USER_PORTRAIT_V363.blink_index(portrait_blink_age) if portrait_blink_frames.size()==8 else portrait_blink_index(portrait_blink_age)
	if index<0:
		_reset_portrait_blink()
		portrait.texture=expression_textures["neutral"]
	else:
		portrait.texture=portrait_blink_frames[index]

static func resting_face(current: float,maximum: float) -> String:
	return "worried" if maximum>0.0 and current<=maximum*0.20 else "neutral"

func set_expression(name: String, duration: float = 0.0) -> void:
	# A new swing should not immediately cancel an actual hurt expression.
	if name=="focused" and expression_time>0.0 and active_expression in ["crying","worried"]:
		return
	if not expression_textures.has(name):
		name=resting_expression
	if portrait_blink_age>=0.0 or name!="neutral":
		_reset_portrait_blink()
	active_expression=name
	portrait.texture=expression_textures.get(name,EMOTIONS["neutral"])
	expression_time=maxf(0.0,duration)

func get_joystick_vector() -> Vector2:
	# PC-first Act 1 pass. Mobile UI will be a separate editor-authored scene.
	return Vector2.ZERO

func set_health(current: float, maximum: float) -> void:
	resting_expression=resting_face(current,maximum)
	if expression_time<=0.0 and active_expression in ["neutral","worried"]:
		active_expression=resting_expression
		if resting_expression!="neutral" and portrait_blink_age>=0.0:
			_reset_portrait_blink()
		if portrait_blink_age<0.0:
			portrait.texture=expression_textures.get(resting_expression,EMOTIONS["neutral"])
	health_meter.max_value = maximum
	health_meter.value = current
	health_meter.visible = true
	if is_instance_valid(painted_hud):
		painted_hud.call("update_meter",false,current,maximum)

# Equipment and backpack are nonmodal for walking only. Modal inspectors,
# settings, vault, text fields and the debug laboratory retain their locks.
func allows_inventory_walk() -> bool:
	if _native_modal_open():
		return false
	if not (inventory_panel.visible or equipment_panel.visible):
		return false
	if (is_instance_valid(controls_window) and controls_window.visible) or (is_instance_valid(codex_panel) and codex_panel.visible) or (is_instance_valid(collector_lens) and collector_lens.visible) or (is_instance_valid(collection_vault) and collection_vault.visible):
		return false
	var lab: Window=inventory_panel.get("spawn_lab") as Window if is_instance_valid(inventory_panel) else null
	if is_instance_valid(lab) and lab.visible:
		return false
	var focus: Control=get_viewport().gui_get_focus_owner()
	return INPUT_POLICY.allows_walk(true,false,has_cursor_item(),focus is LineEdit or focus is TextEdit or bool(inventory_panel.call("backpack_grid_focused")))

func is_gameplay_paused() -> bool:
	return is_menu_open() and not allows_inventory_walk()

func is_menu_open() -> bool:
	if _native_modal_open():
		return true
	return (is_instance_valid(vesper_dialog_v323) and vesper_dialog_v323.visible) or (is_instance_valid(painted_hud) and bool(painted_hud.call("map_is_open"))) or (is_instance_valid(debug_admin) and debug_admin.visible) or (is_instance_valid(controls_window) and controls_window.visible) or (is_instance_valid(codex_panel) and codex_panel.visible) or inventory_panel.visible or equipment_panel.visible or (is_instance_valid(collector_lens) and collector_lens.visible) or (is_instance_valid(collection_vault) and collection_vault.visible)

func set_ranged_recovery(remaining: float,ranged: bool) -> void:
	if is_instance_valid(painted_hud):
		painted_hud.call("update_ranged_recovery",remaining,ranged)

func set_stamina(current: float, maximum: float) -> void:
	stamina_meter.max_value = maximum
	stamina_meter.value = current
	stamina_meter.visible = true
	if is_instance_valid(painted_hud):
		painted_hud.call("update_meter",true,current,maximum)

func set_dew(current: int, maximum: int) -> void:
	dew_label.text = "Dew %d/%d" % [current, maximum]
	if is_instance_valid(painted_hud):
		painted_hud.call("update_dew",current,maximum)

func set_lock_target(target_name: String) -> void:
	lock_label.text = "L  TARGET  ·  " + target_name if not target_name.is_empty() else ""
	lock_label.visible = not target_name.is_empty()

func _open_eye_editor(item: GhostItemInstance) -> void:
	if item == null or inventory_data == null:
		return
	if cursor_item_index >= 0:
		_cancel_cursor_item()
	painted_hud.call("open_inventory",0)
	inventory_panel.call("focus_eye_item", item)
	_open_collector_lens(item)
	# The old pinned hover must not cover the newly opened eye controls.
	tooltip_pinned = false
	if is_instance_valid(item_compare_popup):
		item_compare_popup.call("set_pinned", false)
		item_compare_popup.hide()
	_hide_item_hover()

func _open_collector_lens(item: GhostItemInstance) -> void:
	if item == null or item.definition == null or not is_instance_valid(collector_lens):
		return
	# Clicking an inventory item can leave it on the cursor. Cancel the
	# temporary cursor state, not the actual item, before opening the modal.
	if cursor_item_index >= 0:
		_cancel_cursor_item()
	_hide_item_hover()
	inventory_panel.call("focus_item_for_inspection",item)
	collector_lens.call("open_item", item)

# Existing public displays retain their saved contents and inspection only.
# New showcases will belong to future player-owned houses.
func open_exhibition(_slot: int, item: GhostItemInstance) -> void:
	if inventory_data != null and item != null:
		_open_collector_lens(item)

func _town_stash_access() -> bool:
	var world: Node = get_parent()
	return world != null and world.has_method("can_access_town_stash") and bool(world.call("can_access_town_stash"))

func open_town_stash() -> void:
	if inventory_data==null or not _town_stash_access():
		return
	if cursor_item_index>=0:
		_cancel_cursor_item()
	_hide_item_hover()
	collection_vault.call("open_town_storage",inventory_data,_town_stash_access)

func close_town_stash() -> void:
	if is_instance_valid(collection_vault):
		collection_vault.hide()

func show_town_remark(speaker: String,remark: String) -> void:
	if not is_instance_valid(town_remark):
		town_remark=preload("res://scripts/ui/town_remark.gd").new()
		town_remark.name="TownRemark"
		$Overlay.add_child(town_remark)
		town_remark.offset_top=85
		town_remark.offset_bottom=85
	town_remark.call("fit_width",get_viewport().get_visible_rect().size.x)
	town_remark.call("present",speaker,remark)

func close_town_remark_for(speaker_name: String) -> void:
	if not is_instance_valid(town_remark) or not town_remark.visible:
		return
	var speaker_label: Label = town_remark.get("speaker") as Label
	if is_instance_valid(speaker_label) and speaker_label.text == speaker_name:
		close_town_remark()

func close_town_remark() -> void:
	if is_instance_valid(town_remark):
		town_remark.call("clear")

func open_vesper_market_v323(day: int, definition: GhostItemData, balance: int, sold: bool, traveling: bool = false) -> void:
	if not is_instance_valid(vesper_dialog_v323):
		vesper_dialog_v323=preload("res://scripts/ui/town_market_dialog.gd").new()
		vesper_dialog_v323.name="VesperMarketV323"
		vesper_dialog_v323.confirmed.connect(_confirm_vesper_market_v323)
		add_child(vesper_dialog_v323)
	close_town_remark()
	dismiss_item_hover()
	vesper_dialog_v323.call("configure",day,definition,balance,sold,traveling)
	var market_size: Vector2i=vesper_dialog_v323.call("prepare_viewport",get_viewport().get_visible_rect().size)
	vesper_dialog_v323.popup_centered(market_size)
	vesper_dialog_v323.get_cancel_button().grab_focus()

func _confirm_vesper_market_v323() -> void:
	var offer: Dictionary=vesper_dialog_v323.call("take_confirmation")
	if offer.is_empty():
		return
	var world: Node=get_parent()
	if is_instance_valid(world) and world.has_method("buy_vesper_market_v323"):
		world.call("buy_vesper_market_v323",int(offer["day"]),bool(offer["traveling"]))

func close_vesper_market_v323() -> void:
	close_town_remark()
	if is_instance_valid(vesper_dialog_v323):
		vesper_dialog_v323.call("invalidate")
		vesper_dialog_v323.hide()

func open_artisan_v340(target: Node2D, stock: Node) -> void:
	if not is_instance_valid(artisan_v340):
		artisan_v340 = preload("res://scripts/ui/artisan_dialog_v340.gd").new()
		artisan_v340.name = "ArtisanV340"
		add_child(artisan_v340)
	close_town_remark()
	dismiss_item_hover()
	artisan_v340.call("configure", get_parent(), target, stock)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	artisan_v340.popup_centered(Vector2i(clampf(screen.x - 24, 280, 580), clampf(screen.y - 32, 240, 480)))

func close_artisan_v340() -> void:
	if is_instance_valid(artisan_v340):
		artisan_v340.call("invalidate")
		artisan_v340.hide()

func _open_keybindings_v351() -> void:
	if not is_instance_valid(keybindings_v351):
		keybindings_v351 = preload("res://scripts/ui/keybindings_window_v351.gd").new()
		add_child(keybindings_v351)
	keybindings_v351.popup_centered(Vector2i(640, 590))

func _preview_all_wearables_v357(enabled: bool) -> void:
	if not OS.is_debug_build() or inventory_data==null:
		return
	var changed: int=0
	for slot in ["dress","wings","helm","trinket","charm","sword","wand","companion","hook"]:
		var item: GhostItemInstance=inventory_data.get_equipped(slot)
		if item==null:
			continue
		if enabled:
			if item.preview_top_effects_v357():
				changed+=1
		elif item.clear_debug_appearance_v329():
			changed+=1
	inventory_data.contents_changed.emit()
	inventory_data.equipment_changed.emit()
	debug_admin.hide()
	show_pickup(("TOP EFFECTS PREVIEW · %d EQUIPPED"%changed) if enabled else "EFFECT PREVIEWS CLEARED")

func _load_user_idle_v363() -> void:
	var sheet: Texture2D=USER_PORTRAIT_V363.load_sheet()
	if sheet==null:
		return
	user_idle_frames_v363=USER_PORTRAIT_V363.row_frames(sheet,0)
	portrait_blink_frames=USER_PORTRAIT_V363.row_frames(sheet,5)
	expression_textures["neutral"]=user_idle_frames_v363[0]
	expression_textures["half_blink"]=portrait_blink_frames[2]
	expression_textures["full_blink"]=portrait_blink_frames[3]
	portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
