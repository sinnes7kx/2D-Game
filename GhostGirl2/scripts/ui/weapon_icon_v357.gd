extends RefCounted
## Inventory-only substitutions: preserve the physical weapon art and item roll.
const ICONS={
	"vesper_rapier":preload("res://assets/ui/weapon_readability_v357/vesper_rapier.svg"),
	"mourning_longsword":preload("res://assets/ui/weapon_readability_v357/mourning_longsword.svg"),
	"moonveil_grandblade":preload("res://assets/ui/weapon_readability_v357/moonveil_grandblade.svg"),
	"vesper_arming_sword_v235":preload("res://assets/ui/weapon_readability_v357/vesper_arming_sword_v235.svg"),
	"penitent_longsword":preload("res://assets/ui/weapon_readability_v357/penitent_longsword.svg"),
	"roseglass_dagger_v169":preload("res://assets/ui/weapon_readability_v357/roseglass_dagger_v169.svg"),
	"nocturne_stiletto_v171":preload("res://assets/ui/weapon_readability_v357/nocturne_stiletto_v171.svg"),
	"silkglass_dirk_v276":preload("res://assets/ui/weapon_readability_v357/silkglass_dirk_v276.svg"),
	"cathedral_rapier_v283":preload("res://assets/ui/weapon_readability_v357/cathedral_rapier_v283.svg"),
	"moonneedle_rapier_v283":preload("res://assets/ui/weapon_readability_v357/moonneedle_rapier_v283.svg"),
}
static func texture(definition: Resource) -> Texture2D:
	if definition==null:
		return null
	var key: String=str(definition.get("item_id"))
	if ICONS.has(key):
		return ICONS[key] as Texture2D
	return definition.get("icon") as Texture2D
