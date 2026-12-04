extends Node2D

const CLAIM := "opening_crypt_rose_hook"
const KEYS := preload("res://scripts/input/keybindings_v351.gd")
const HOOK_ART := preload("res://assets/vfx/rose_hook_00.png")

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
	draw_texture_rect_region(HOOK_ART, Rect2(-26, -45, 52, 43), Rect2(22, 36, 122, 100), Color("f9d1ab"))
