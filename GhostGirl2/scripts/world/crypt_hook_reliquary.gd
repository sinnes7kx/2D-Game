extends Node2D

const CLAIM := "opening_crypt_rose_hook"
const KEYS := preload("res://scripts/input/keybindings_v351.gd")
const HOOK := preload("res://items/permanent_moonrose_hook.tres")

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("crypt_hook_reliquary")

func restore_from_inventory(inventory: Node) -> void:
	if inventory.has_collected(CLAIM):
		remove_from_group("interactable")
		hide()

func claim(inventory: Node) -> String:
	if not inventory.commit_discovery(CLAIM):
		return "THE HOOK COULD NOT BE SAVED · TRY AGAIN"
	restore_from_inventory(inventory)
	return "ROSE HOOK · AIM AT THE BRASS RING AND PRESS %s" % KEYS.label("hook_object")

func _draw() -> void:
	if HOOK.icon != null:
		draw_texture_rect(HOOK.icon, Rect2(-24, -45, 48, 48), false, Color("f5cb92"))
