extends SceneTree
# Run with: godot --headless --path GhostGirl2 --script res://tests/painted_dusty_rose_ui_smoke.gd
const ART=preload("res://scripts/painted_menu_atlas.gd")
const MAT=preload("res://scripts/gothic_material_v274.gd")
const UI=preload("res://scripts/gothic_ui_v273.gd")
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	assert(ART.PAINT.get_size()==Vector2(224,144))
	var atlas: Texture2D=ART.texture("atlas")
	assert(atlas==ART.texture("atlas"))
	assert(atlas.get_size()==Vector2(320,384))
	for key in MAT.KIT_REGIONS:
		var region: Rect2=MAT.KIT_REGIONS[key]
		assert(Rect2(Vector2.ZERO,atlas.get_size()).encloses(region))
		assert(MAT.kit_texture(key).atlas==atlas)
	var panel: StyleBoxTexture=MAT.panel_style(Color.BLACK,Color.WHITE)
	assert(panel.texture==ART.texture("window"))
	var popup: StyleBoxTexture=MAT.inspect_popup_frame()
	assert(popup.texture==ART.texture("inspect"))
	assert(MAT.relic_preview_frame().texture==ART.texture("relic"))
	assert(MAT.compact_panel_style().texture==ART.texture("compact"))
	assert(UI.shared_theme().get_stylebox("tab_selected","TabContainer") is StyleBoxTexture)
	assert(UI.shared_theme().get_color("font_color","Label").get_luminance()>0.75)
	var hud: CanvasLayer=(load("res://scenes/hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await process_frame
	var lens: Control=hud.get_node("Overlay/CollectorLensV179")
	assert(lens.get_node("EquipmentInspectPopup") is PanelContainer)
	assert(lens.get("appearance_page").get_parent().visible==false)
	assert(lens.get("options_menu").visible==false)
	var equipment: Control=hud.get_node("Overlay/EquipmentPanel")
	assert(equipment.get_theme_stylebox("panel") is StyleBoxTexture)
	var bag: Control=hud.get_node("Overlay/InventoryPanel")
	assert(bag.get_theme_stylebox("panel") is StyleBoxTexture)
	hud.free()
	print("PASS: dusty rose painted atlas, shared theme, live HUD and inspect")
	quit(0)
