extends SceneTree
const VAULT = preload("res://scripts/collection_vault_v181.gd")
const UI = preload("res://scripts/gothic_ui_v273.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var vault: Control = VAULT.new()
	root.add_child(vault)
	await process_frame
	var panel: PanelContainer = vault.get("storage_panel") as PanelContainer
	assert(panel != null)
	var ornament: Node2D = panel.get_node_or_null("GothicEngraving") as Node2D
	assert(ornament != null and ornament.get_parent() == panel)
	assert(not ornament.top_level)
	assert(ornament.position.is_zero_approx())
	UI.frame(panel)
	assert(panel.get_node("GothicEngraving") == ornament)
	panel.position = Vector2(30, 40)
	panel.scale = Vector2(0.75, 0.75)
	assert(ornament.global_position.is_equal_approx(panel.global_position))
	assert(ornament.global_scale.is_equal_approx(panel.global_scale))
	vault.free()
	print("PASS vault ornament type, parent transform and idempotent attachment")
	quit(0)
