extends Resource
class_name GhostItemInstance
const RelicPaletteV139 = preload("res://scripts/procedural_relic_palette_v139.gd")
const COSMETIC_RNG = preload("res://scripts/cosmetic_rng_v152.gd")
const COLLECTOR_LOOK = preload("res://scripts/collector_appearance_v177.gd")
## Each dropped instance stores its own deterministic rolls, independent of template.
var definition: GhostItemData
var item_seed: int = 0
# Cosmetic-only seed is intentionally separate from the original loot/stat seed.
# -1 keeps pre-v1.46.3 saves visually unchanged.
var cosmetic_seed: int = -1
# Opaque 128-bit appearance ID; intentionally never shown in tooltips.
var cosmetic_uid: String = ""
var dress_finish_unlocks: int = 0
var dress_finish_active: int = 0
# V1 reproduces the exact historic ramp. Only new drops/re-rolled looks opt in.
var gradient_version: int = 1
# Recorded once for new finds; empty on legacy items with unknown birth appearance.
var birth_roll_code_v1: String = ""
var birth_roll_uid_v1: String = ""
# Independent, extremely rare VISUAL-only signature (0 none, 1..5 effects).
var rare_visual_mod: int = -1 # Legacy save / bookmark compatibility.
const SPECIAL_ROLL = preload("res://scripts/special_effect_roll_v303.gd")
var special_effect_v303: int = -1 # -1 legacy/uninitialized, 0 none, 1..8 category
var effect_palette_code_v303: String = ""
var _effect_dot_cache_key: String = ""
var _effect_dot_cache: Array[Color] = []
var _preview_palette_cache_key: String = ""
var _preview_palette_cache: Array[Color] = []
# In-memory debug inspection only. Intentionally omitted from save dictionaries,
# cosmetic snapshots and normal RNG; never changes genuine rare rolls.
var debug_visual_override: int = -1
var debug_palette_code: String = "" # Preview only; never saved or used for genuine rarity.
var debug_chrome_preview: bool = false # Test finish only, never persisted.
var debug_lens_border_v329: int=-1 # Independent frame preview; never changes weapon FX tier.
var debug_effect_category_v329: int=-1 # -1 genuine; 0 off; 1..8 rendered effect only
var debug_border_tier: int=-1 # -1 natural, 0 subtle, 1 effect, 2 prismatic preview
var debug_mythic_variant: int = -1
# User-chosen eye styling is cosmetic personalization, never a rarity roll.
# -1 means original deterministic drop look (old saves are unchanged).
var eye_style_override: int = -1
var eye_palette_override: int = -1
# v2.16: optional owner-chosen rendering preferences (-1 = seeded Natural).
# Never replace cosmetic_uid, birth roll, item_seed or genuine rarity.
var rainbow_skin: bool = false # Purchased cosmetic; independent of the seed and stats.
# Immutable birth finish: absent legacy save key means no Chrome.
var chrome_v1: bool = false
var glow_level_override: int = -1
var bow_glow_mode_override: int = -1
var bow_projectile_style_override: int = -1
var collector_favorite: bool = false
var collector_locked: bool = false
const REGIONAL = preload("res://scripts/regional_treasures_v183.gd")
var origin_room: String = ""
var regional_rank: int = 0
# Physical Ethereal condition, not the cosmetic rarity tier.
var ethereal: bool = false
var durability: int = 0
var max_durability: int = 0
var exhibition_slot: int = -1 # Only assigned while in collection vault.
var debug_collector_tier: int = -1
var debug_color_mode: int = -1
var debug_glow_motif: int = -1
var debug_surface_mode: int = -1
var debug_forge_guard: int = -1
var debug_forge_grip: int = -1
# Favorite presets store exact appearance fields, including existing altar rolls.
var saved_cosmetic_looks: Array[Dictionary] = []
var palette_index: int = 0
var decoration_index: int = 0
# v1.11 separate weapon appearance channels. -1 falls back to legacy palette.
var weapon_base_index: int = -1
var weapon_gradient_index: int = 0
var weapon_detail_a_index: int = 0
var weapon_detail_b_index: int = 0
# Independent v1.13 visual affix rolls. -1 is compatible with older item saves.
var weapon_fx_style_index: int = -1
var weapon_fx_color_index: int = -1
var wand_cast_style_index: int = -1
# v1.14: independent secondary glow and motion pattern. Missing old-save keys
# fall back to deterministic per-item seed streams.
var weapon_fx_accent_index: int = -1
var weapon_fx_trail_index: int = -1
var weapon_impact_style_index: int = -1 # independently seeded, save-compatible cosmetic impact
var wand_lance_index: int = -1 # v1.17 separate rare beam skin; -1 = seed-derived fallback
# v1.38 independent bow-only appearance seeds (no weapon stats changed).
var bow_element_index: int = -1
var bow_formation_index: int = -1
var bow_glow_index: int = -1
var bow_trail_index: int = -1
var bow_detail_index: int = -1
var stat_value: float = 0.0
const MAX_FORGE_RANK_V334: int = 3
var forge_rank_v334: int = 0
var quality: String = "normal"
var affixes: Array[Dictionary] = []
var weapon_mod: String = ""
# In-memory test override only. The serializer continues to read weapon_mod.
var debug_weapon_mod: String = ""

func active_weapon_mod(training: bool = false) -> String:
	if OS.is_debug_build() and training and debug_weapon_mod in WEAPON_MODS_V250.allowed(get_slot(),weapon_style()):
		return debug_weapon_mod
	return weapon_mod

const WEAPON_MODS_V250 = preload("res://scripts/weapon_mods_v250.gd")
var sockets: int = 0
var socketed: Array[Dictionary] = []
var item_level: int = 1

const QUALITY_COLORS = {
	"normal": Color("cbc4d3"), "magic": Color("829ce9"),
	"rare": Color("ead38c"), "set": Color("71c5a0"),
	"unique": Color("cd9c75")
}

func drop_effect_identity() -> String:
	return "%s:%d" % [str(definition.item_id) if definition!=null else "",item_seed]

# Restrict Chrome to metal surfaces rendered by the shared modular path.
# Baked Seraph art and other unsupported equipment cannot roll this finish.
func chrome_eligible() -> bool:
	if get_slot()!="sword" or definition==null:
		return false
	var id: String=str(definition.item_id)
	var style: String=weapon_style()
	if uses_modular_single_sword() or uses_forge_dagger() or style in ["dual_sword","dual_dagger","twinblade","halberd","maul"]:
		return true
	if style=="scythe":
		return id!="seraph_reaper_v292"
	return style=="axe" and id in ["briar_hatchet_v283","gravecleaver_axe_v283","gallows_greataxe_v283","rosehook_bearded_axe_v286","ossuary_poleaxe_v286"]

static func chrome_ticket(identity: String) -> int:
	var bytes: PackedByteArray=("ghost-girl-chrome-v1:"+identity).sha256_buffer()
	return (int(bytes[0])*16777216+int(bytes[1])*65536+int(bytes[2])*256+int(bytes[3]))%10000

func initialize_chrome() -> void:
	chrome_v1=chrome_eligible() and chrome_ticket(drop_effect_identity())==0

func has_chrome() -> bool:
	return chrome_v1 and chrome_eligible()

# The installed SVG rapiers have explicit blade outlines, but the optional
# painted replacements do not have a verified metal mask. Preview the former
# only; do not expand genuine Chrome drop eligibility in a debug patch.
func supports_chrome_preview() -> bool:
	if chrome_eligible():
		return true
	if definition==null or weapon_style()!="rapier":
		return false
	var id: String=str(definition.item_id)
	return id in ["nightglass_rapier_v286","ivory_duelist_rapier_v286","vesper_rapier","cathedral_rapier_v283","moonneedle_rapier_v283"] and not ResourceLoader.exists("res://assets/ui/weapons_v287/"+id+"_held.png","Texture2D")

func has_debug_chrome_preview() -> bool:
	return OS.is_debug_build() and debug_chrome_preview and supports_chrome_preview()

func set_debug_chrome_preview(enabled: bool) -> bool:
	if not OS.is_debug_build() or (enabled and not supports_chrome_preview()):
		return false
	debug_chrome_preview=enabled
	return true

func visual_chrome() -> bool:
	return has_chrome() or has_debug_chrome_preview()

func restore_chrome(saved: Dictionary) -> void:
	# Loading a legacy item through the generator must never grant a new roll.
	var value: Variant=saved.get("chrome_v1",false)
	chrome_v1=value is bool and value==true and chrome_eligible() and chrome_ticket(drop_effect_identity())==0

func initialize_special_effect() -> void:
	effect_palette_code_v303=SPECIAL_ROLL.palette_code(drop_effect_identity())
	special_effect_v303=SPECIAL_ROLL.roll(drop_effect_identity(),quality,get_slot(),effect_palette_code_v303)

func restore_special_effect(saved: Dictionary) -> void:
	var code: String = str(saved.get("effect_palette_code_v303",""))
	var category: int = int(saved.get("special_effect_v303",-1))
	if SPECIAL_ROLL.valid_code(code) and category>=0 and category<=SPECIAL_ROLL.EFFECT_NAMES.size():
		effect_palette_code_v303=code
		special_effect_v303=category if SPECIAL_ROLL.eligible(quality,get_slot()) else 0
		return
	# Legacy saves do not receive a fresh drop ticket. Grandfather genuine
	# eligible signatures and six-white finds, never ordinary old items.
	effect_palette_code_v303=SPECIAL_ROLL.palette_code(drop_effect_identity())
	var old_sig: int = rare_visual_mod
	if old_sig<0:
		old_sig=5 if _has_moonfall_visual(cosmetic_uid) else (4 if _has_mythic_visual(cosmetic_uid) else COSMETIC_RNG.signature(cosmetic_uid,get_slot()))
	var white: bool = white_stop_mask()==63
	if white:
		effect_palette_code_v303="000000"
	special_effect_v303=0
	if quality in ["rare","set","unique"] and SPECIAL_ROLL.eligible(quality,get_slot()) and (old_sig>0 or white):
		special_effect_v303=1+SPECIAL_ROLL.ticket(drop_effect_identity(),"legacy-category")%SPECIAL_ROLL.EFFECT_NAMES.size()

func has_special_effect() -> bool:
	return SPECIAL_ROLL.eligible(quality,get_slot()) and special_effect_v303>0 and special_effect_v303<=SPECIAL_ROLL.EFFECT_NAMES.size()

func is_prismatic() -> bool:
	return has_special_effect()

func effect_dot_colors() -> Array[Color]:
	var code: String = effect_palette_code_v303
	if not SPECIAL_ROLL.valid_code(code):
		code=SPECIAL_ROLL.palette_code(drop_effect_identity())
	var identity: String = drop_effect_identity()
	var key: String = identity+":"+code
	if _effect_dot_cache_key!=key:
		_effect_dot_cache_key=key
		_effect_dot_cache=SPECIAL_ROLL.colors(code,identity)
	return _effect_dot_cache.duplicate()

func special_effect_name() -> String:
	return "Prismatic" if has_special_effect() else ""

func quality_color() -> Color:
	return QUALITY_COLORS.get(quality, Color.WHITE)

func display_name() -> String:
	if definition == null:
		return "Unknown"
	var base: String = definition.display_name
	if quality == "unique" or definition.unique:
		base = WEAPON_MODS_V250.unique_name(definition.resource_path, base, definition.item_id, definition.unique)
	if ethereal:
		base = ("Broken Ethereal " if is_broken() else "Ethereal ") + base
	match quality:
		"magic":
			if affixes.size() > 0:
				return "%s %s" % [str(affixes[0].get("prefix", "Mystic")), base]
			return "Enchanted " + base
		"rare": return "Glimmering " + base
		"set": return "Vesper's " + base
		"unique": return base
		_: return base

func get_slot() -> String:
	return definition.equip_slot if definition != null else "none"

# Independent deterministic blade roll: compatible with existing seeded saves.
func weapon_damage() -> float:
	return weapon_damage_at_forge_rank_v334(forge_rank_v334)

func weapon_damage_at_forge_rank_v334(rank: int) -> float:
	if definition == null or get_slot() != "sword":
		return 0.0
	var damage_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	damage_rng.seed = absi(item_seed) + 612746
	return 0.0 if is_broken() else snappedf(damage_rng.randf_range(definition.min_weapon_damage, definition.max_weapon_damage) * (1.5 if ethereal else 1.0) * (1.0 + 0.05 * clampi(rank, 0, MAX_FORGE_RANK_V334)), 0.1)

func weapon_style() -> String:
	if definition != null and get_slot() == "sword":
		return definition.weapon_style
	return "unarmed"

# v2.03 mauls, maces, morningstars and flails are *blunt* weapons.
# This is presentation/impact classification, not a reroll or new item field.
func uses_modular_single_sword() -> bool:
	return definition != null and str(definition.item_id) in ["vesper_arming_sword_v235", "thornveil_sabre_v235", "ossuary_falchion_v235", "penitent_longsword"]

func physical_damage_kind() -> String:
	match weapon_style():
		"maul": return "blunt"
		"bow", "crossbow": return "pierce"
		"dagger", "spear", "rapier": return "pierce"
		_: return "slash"

func light_swing_duration() -> float:
	match weapon_style():
		"scythe": return 0.49
		"halberd": return 0.57
		"dagger": return 0.31
		"dual_dagger": return 0.32
		"dual_sword": return 0.47
		"spear": return 0.53
		"maul": return 0.67
		"rapier": return 0.36
		"axe": return 0.59
		"twinblade": return 0.36
		"bow": return 0.38
		"crossbow": return 0.96
		"blade": return 0.40
		_: return 0.40

func light_stamina_cost() -> float:
	match weapon_style():
		"scythe": return 18.9
		"halberd": return 20.34
		"dagger": return 14.22
		"dual_dagger": return 15.84
		"dual_sword": return 20.52
		"spear": return 19.62
		"maul": return 22.50
		"rapier": return 16.2
		"axe": return 21.6
		"twinblade": return 16.20
		"bow": return 14.0
		"crossbow": return 18.0
		_: return 18.0

func weapon_reach() -> float:
	match weapon_style():
		"scythe": return 184.0
		"halberd": return 206.0
		"dagger": return 112.0
		"dual_dagger": return 122.0
		"dual_sword": return 165.0
		"spear": return 213.0
		"maul": return 173.0
		"rapier": return 176.0
		"axe": return 172.0
		"twinblade": return 168.0
		"bow": return 830.0
		"crossbow": return 930.0
		"blade": return 144.0
		_: return 106.0

func weapon_base_color() -> Color:
	return COSMETIC_RNG.sample_palette(COSMETIC_RNG.gradient_for_channel(cosmetic_uid, visual_seed(), "physical-sword", gradient_version), 0.5)

func weapon_gradient_color() -> Color:
	return COSMETIC_RNG.sample_palette(COSMETIC_RNG.gradient_for_channel(cosmetic_uid, visual_seed(), "physical-sword-accent", gradient_version), 0.5)

func weapon_appearance_labels() -> Array[String]:
	return [GhostPaletteLibrary.palette_label("sword", weapon_base_index if weapon_base_index >= 0 else palette_index),
			GhostPaletteLibrary.weapon_gradient_label(weapon_gradient_index),
			GhostPaletteLibrary.weapon_detail_a_label(weapon_detail_a_index),
			GhostPaletteLibrary.weapon_detail_b_label(weapon_detail_b_index)]

func visual_seed() -> int:
	return cosmetic_seed if cosmetic_seed >= 0 else item_seed

func cosmetic_seed_number() -> int:
	return visual_seed()

func _cosmetic_fields() -> Array[String]:
	return ["gradient_version", "palette_index", "decoration_index", "weapon_base_index",
		"weapon_gradient_index", "weapon_detail_a_index", "weapon_detail_b_index",
		"weapon_fx_style_index", "weapon_fx_color_index", "weapon_fx_accent_index",
		"weapon_fx_trail_index", "weapon_impact_style_index", "wand_cast_style_index",
		"wand_lance_index", "bow_element_index", "bow_formation_index",
		"bow_glow_index", "bow_trail_index", "bow_detail_index",
		"eye_style_override", "eye_palette_override",
		"glow_level_override", "bow_glow_mode_override", "bow_projectile_style_override"]

const DRESS_FINISH_NAMES: Array[String] = ["None","Shine","Sparkle","Glow","Shimmer"]

static func dress_finish_for(data: GhostItemData) -> int:
	if data == null or data.item_class != "material":
		return 0
	match data.item_id:
		"silk_shine_essence": return 1
		"silk_sparkle_essence": return 2
		"silk_glow_essence": return 3
		"silk_shimmer_essence": return 4
	return 0

func has_dress_finish(mode: int) -> bool:
	return get_slot()=="dress" and (mode==0 or (mode>=1 and mode<=4 and (dress_finish_unlocks & (1 << (mode-1)))!=0))

func dress_finish() -> int:
	return dress_finish_active if has_dress_finish(dress_finish_active) else 0

func cosmetic_snapshot() -> Dictionary:
	var look: Dictionary = {"seed": cosmetic_seed_number(), "cosmetic_seed": cosmetic_seed,
		"cosmetic_uid": cosmetic_uid, "rare_visual_mod": rare_visual_mod}
	for field in _cosmetic_fields():
		look[field] = get(field)
	return look

func save_cosmetic_look() -> bool:
	if get_slot() == "none":
		return false
	var snapshot: Dictionary = cosmetic_snapshot()
	for i in range(saved_cosmetic_looks.size()):
		if (not cosmetic_uid.is_empty() and str(saved_cosmetic_looks[i].get("cosmetic_uid", "")) == cosmetic_uid) or (cosmetic_uid.is_empty() and str(saved_cosmetic_looks[i].get("cosmetic_uid", "")).is_empty() and int(saved_cosmetic_looks[i].get("seed", -1)) == int(snapshot["seed"])):
			saved_cosmetic_looks[i] = snapshot
			return true
	if saved_cosmetic_looks.size() >= 16:
		return false
	saved_cosmetic_looks.append(snapshot)
	return true

func restore_cosmetic_look(index: int) -> bool:
	if index < 0 or index >= saved_cosmetic_looks.size():
		return false
	var snapshot: Dictionary = saved_cosmetic_looks[index]
	if snapshot.is_empty():
		return false
	debug_visual_override = -1
	debug_palette_code = ""
	debug_chrome_preview=false
	debug_border_tier=-1
	debug_lens_border_v329=-1
	debug_effect_category_v329=-1
	apply_appearance_snapshot(snapshot)
	return true

# Apply only previously saved cosmetic fields. Drop identity, rarity ticket,
# immutable effect palette, affixes and gameplay stats are never modified.
func apply_appearance_snapshot(snapshot: Dictionary) -> void:
	cosmetic_seed = int(snapshot.get("cosmetic_seed", -1))
	cosmetic_uid = str(snapshot.get("cosmetic_uid", ""))
	gradient_version = clampi(int(snapshot.get("gradient_version", 1)), 1, 2)
	rare_visual_mod = int(snapshot.get("rare_visual_mod", -1))
	# Old bookmarked looks did not contain separate eye styling: restoring
	# them must return the natural look rather than retaining a later edit.
	eye_style_override = clampi(int(snapshot.get("eye_style_override", -1)), -1, 3)
	eye_palette_override = clampi(int(snapshot.get("eye_palette_override", -1)), -1, 5)
	glow_level_override = clampi(int(snapshot.get("glow_level_override", -1)), -1, 7)
	bow_glow_mode_override = clampi(int(snapshot.get("bow_glow_mode_override", -1)), -1, 3)
	bow_projectile_style_override = clampi(int(snapshot.get("bow_projectile_style_override", -1)), -1, 8)
	for field in _cosmetic_fields():
		if snapshot.has(field):
			set(field, int(snapshot[field]))

func reroll_cosmetic_seed() -> int:
	if get_slot() == "none":
		return cosmetic_seed_number()
	var old_uid: String = cosmetic_uid
	var old_color: int = weapon_fx_color_index if get_slot() in ["sword", "wand"] else palette_index
	# Godot requires a typed empty array here; the previous ternary returned
	# an untyped Array for dresses, making their cosmetic rerolls crash.
	var old_gradient: Array[Color] = []
	if get_slot() in ["sword", "wand"]:
		old_gradient = glow_gradient_colors()
	for attempt in range(32):
		var uid: String = COSMETIC_RNG.fresh_uid()
		if uid.is_empty() or uid == old_uid:
			continue
		apply_cosmetic_uid(uid)
		gradient_version = 2 # Deliberately requested reroll can discover onyx/black.
		var new_color: int = weapon_fx_color_index if get_slot() in ["sword", "wand"] else palette_index
		if get_slot() in ["sword", "wand"]:
			var new_gradient: Array[Color] = glow_gradient_colors()
			var hue_difference: float = absf(old_gradient[0].h - new_gradient[0].h)
			hue_difference = minf(hue_difference, 1.0 - hue_difference)
			if hue_difference > 0.075 or (absf(old_gradient[1].r - new_gradient[1].r) + absf(old_gradient[1].g - new_gradient[1].g) + absf(old_gradient[1].b - new_gradient[1].b)) > 0.45:
				break
		elif new_color != old_color:
			break
	return cosmetic_seed_number()

func apply_cosmetic_uid(uid: String) -> void:
	debug_visual_override = -1
	debug_palette_code = ""
	debug_chrome_preview=false
	debug_border_tier=-1
	debug_lens_border_v329=-1
	debug_effect_category_v329=-1
	if get_slot() == "none" or not COSMETIC_RNG.is_valid_uid(uid):
		return
	apply_cosmetic_seed(COSMETIC_RNG.appearance_stream(uid))
	cosmetic_uid = uid
	rare_visual_mod = COSMETIC_RNG.signature(uid, get_slot())
	if _has_mythic_visual(uid):
		rare_visual_mod = 4
	if _has_moonfall_visual(uid):
		rare_visual_mod = 5

# V1.53: complete-spectrum, per-look gradients. Never change the combat seed.
# Six independent white chances, each 1/8; six white is 1/262144.
# This cosmetic-only roll is derived from the existing saved identity.
func white_stop_mask() -> int:
	if get_slot() not in ["sword", "wand"]:
		return 0
	var identity: String = cosmetic_uid.to_lower() if COSMETIC_RNG.is_valid_uid(cosmetic_uid) else "legacy-%d" % visual_seed()
	var digest: PackedByteArray = ("ghost-girl-six-white-v1:" + identity).sha256_buffer()
	var mask: int = 0
	for i in range(6):
		if int(digest[i]) % 8 == 0:
			mask |= 1 << i
	return mask

func has_six_white_glow() -> bool:
	return is_prismatic() and effect_palette_code_v303=="000000"

# A detached view resource for the laboratory. All scalar appearance
# fields are copied, mutable arrays/dictionaries are duplicated, and the
# shared immutable item definition is only read. Never insert into inventory.
func debug_preview_copy() -> GhostItemInstance:
	if not OS.is_debug_build():
		return null
	var result: GhostItemInstance=GhostItemInstance.new()
	for info in get_property_list():
		if (int(info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE)==0:
			continue
		var field: String=str(info["name"])
		if field.begins_with("_"):
			continue
		var value: Variant=get(field)
		if value is Array or value is Dictionary:
			value=value.duplicate(true)
		result.set(field,value)
	return result

func visual_effect_category() -> int:
	if OS.is_debug_build() and debug_effect_category_v329>=0:
		return clampi(debug_effect_category_v329,0,SPECIAL_ROLL.EFFECT_NAMES.size())
	return special_effect_v303 if has_special_effect() else 0

func set_debug_effect_category(category: int) -> bool:
	if not OS.is_debug_build() or category< -1 or category>SPECIAL_ROLL.EFFECT_NAMES.size():
		return false
	debug_effect_category_v329=category
	return true

func clear_debug_appearance_v329() -> bool:
	if not OS.is_debug_build():
		return false
	set_debug_palette_preview("")
	debug_effect_category_v329=-1
	debug_lens_border_v329=-1
	debug_visual_override=-1
	debug_mythic_variant=-1
	debug_collector_tier=-1
	debug_color_mode=-1
	debug_glow_motif=-1
	debug_surface_mode=-1
	debug_forge_guard=-1
	debug_forge_grip=-1
	return true

# Lens palette edits leave the separately selected effect, border and chrome
# alone. The older palette workshop still supports its legacy combined tier.
func set_admin_palette_v329(code: String) -> bool:
	var chrome: bool=debug_chrome_preview
	if not set_debug_palette_preview(code,-1):
		return false
	debug_chrome_preview=chrome
	return true

func has_debug_palette_preview() -> bool:
	return OS.is_debug_build() and SPECIAL_ROLL.valid_code(debug_palette_code)

func set_debug_palette_preview(code: String,tier: int=-1) -> bool:
	if not OS.is_debug_build() or tier not in [-1,0,1,2] or (not code.is_empty() and not SPECIAL_ROLL.valid_code(code)):
		return false
	debug_palette_code=code
	if code.is_empty():
		debug_chrome_preview=false
	debug_border_tier=tier if not code.is_empty() else -1
	return true

# Presentation only. Never use this for rarity, item titles or serialization.
func visual_border_tier() -> int:
	if OS.is_debug_build() and debug_lens_border_v329>=0:
		return clampi(debug_lens_border_v329,0,2)
	if has_debug_palette_preview() and debug_border_tier>=0:
		return debug_border_tier
	if OS.is_debug_build() and debug_collector_tier==6:
		return 2
	return 2 if is_prismatic() else (1 if rainbow_skin else 0)

func glow_gradient_colors() -> Array[Color]:
	if OS.is_debug_build() and SPECIAL_ROLL.valid_code(debug_palette_code):
		var key: String=drop_effect_identity()+":"+debug_palette_code
		if _preview_palette_cache_key!=key:
			_preview_palette_cache_key=key
			_preview_palette_cache=SPECIAL_ROLL.colors(debug_palette_code,drop_effect_identity()+":preview")
		return _preview_palette_cache.duplicate()
	if rainbow_skin and not has_special_effect():
		return [Color("ff426d"), Color("ffce55"), Color("79ff9e"), Color("4cdefe"), Color("9b70ff"), Color("ff75d9")]
	return effect_dot_colors()

# Bow limbs and bowstring have *different* independent three-stop gradients.
# Saving/restoring the cosmetic UID reproduces both without new schema fields.
# A single base-to-art mapping for player, physical bow, FX and inspection.
# All longbows use the hand-anchored Winter’s Choir-style physical renderer.
# Retain the original art helpers/resources for compatibility, not active overlays.
func uses_forge_bow() -> bool:
	return definition != null and definition.equip_slot == "sword" and definition.weapon_style == "bow"

func uses_forge_dagger() -> bool:
	return definition != null and str(definition.item_id) in ["cinderveil_dirk_v238", "reliquary_knife_v238", "silkglass_dirk_v276"]

func bow_art_style() -> String:
	if definition != null and str(definition.item_id) in ["moonveil_bow", "reliquary_silver_bow_v234"]:
		return "moonveil"
	return "thornrose"

func bow_limb_gradient_colors() -> Array[Color]:
	if rainbow_skin or has_special_effect() or (OS.is_debug_build() and SPECIAL_ROLL.valid_code(debug_palette_code)):
		return glow_gradient_colors()
	return COSMETIC_RNG.gradient_for_channel(cosmetic_uid, visual_seed(), "bow-limbs:" + effect_palette_channel(), gradient_version)

func bow_string_gradient_colors() -> Array[Color]:
	if rainbow_skin or has_special_effect() or (OS.is_debug_build() and SPECIAL_ROLL.valid_code(debug_palette_code)):
		return glow_gradient_colors()
	return COSMETIC_RNG.gradient_for_channel(cosmetic_uid, visual_seed(), "bow-string:" + effect_palette_channel(), gradient_version)

func mythic_layer_variant() -> int:
	if OS.is_debug_build() and debug_mythic_variant >= 0:
		return clampi(debug_mythic_variant, 0, 3)
	# Four reproducible, visual-only signature layers. No combat RNG draws.
	var material: String = cosmetic_uid if COSMETIC_RNG.is_valid_uid(cosmetic_uid) else "legacy-%d" % visual_seed()
	var digest: PackedByteArray = ("ghost-girl-v168-mythic-layer:" + material).sha256_buffer()
	return posmod(int(digest[0]), 4)

func visual_signature() -> int:
	if OS.is_debug_build() and debug_visual_override >= 0:
		return debug_visual_override
	return genuine_visual_signature()

func genuine_visual_signature() -> int:
	# Compatibility for legacy renderers/roll codes; category is independent.
	return 4 if is_prismatic() else (1 if has_special_effect() else 0)

func _has_mythic_visual(uid: String) -> bool:
	# Hidden super-rare visual bless, independent of stats and ordinary signature.
	# Approximately 1/65536 valid UIDs become mythic. Empty/legacy looks never do.
	if uid.is_empty():
		return false
	var hash_value: int = 216613626
	for i in range(uid.length()):
		hash_value = int(((hash_value ^ uid.unicode_at(i)) * 16777619) & 0x7fffffff)
	return (hash_value & 0xffff) == 0x51a7

func _has_moonfall_visual(uid: String) -> bool:
	# Approx. 1/131072 independent UID looks; no global fixed seed table.
	if not COSMETIC_RNG.is_valid_uid(uid):
		return false
	var digest: PackedByteArray = ("moonfall-visual-v159:" + uid.to_lower()).sha256_buffer()
	var ticket: int = int(digest[0]) | (int(digest[1]) << 8) | (int(digest[2]) << 16)
	return (ticket & 0x1ffff) == 0x0cda3

func signature_of_saved_look(_look: Dictionary) -> int:
	# A bookmark changes the look, not the item's immutable drop classification.
	return genuine_visual_signature()

func apply_cosmetic_seed(number: int) -> void:
	if get_slot() == "none":
		return
	# Reroll only equipment appearance, NEVER item_seed/quality/affixes/stats.
	cosmetic_seed = maxi(0, number)
	# Legacy numeric applications deliberately clear the new UID; only the
	# 128-bit ID path grants a new ultra-rare signature.
	cosmetic_uid = ""
	rare_visual_mod = -1
	var colors: RandomNumberGenerator = RandomNumberGenerator.new()
	colors.seed = cosmetic_seed + 11791
	palette_index = colors.randi_range(0, 5)
	var ornament_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	ornament_rng.seed = cosmetic_seed + 73931
	decoration_index = ornament_rng.randi_range(0, 3)
	weapon_base_index = palette_index
	var gradient_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	gradient_rng.seed = cosmetic_seed + 711317
	weapon_gradient_index = gradient_rng.randi_range(0, 5)
	var detail_a_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	detail_a_rng.seed = cosmetic_seed + 711319
	weapon_detail_a_index = detail_a_rng.randi_range(0, 3)
	var detail_b_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	detail_b_rng.seed = cosmetic_seed + 711323
	weapon_detail_b_index = detail_b_rng.randi_range(0, 3)
	var cosmetic: Dictionary = GhostWeaponFXLibrary.roll(cosmetic_seed, quality)
	weapon_fx_style_index = int(cosmetic["motif"])
	weapon_fx_color_index = int(cosmetic["color"])
	weapon_fx_accent_index = int(cosmetic["accent"])
	weapon_fx_trail_index = int(cosmetic["trail"])
	weapon_impact_style_index = int(cosmetic["impact"])
	wand_cast_style_index = int(cosmetic["form"])
	wand_lance_index = int(cosmetic["lance"]) if get_slot() == "wand" else 0
	if weapon_style() == "bow":
		var bow_look: Dictionary = GhostBowImprintsV138.roll(cosmetic_seed, quality)
		bow_element_index = int(bow_look["element"])
		bow_formation_index = int(bow_look["formation"])
		bow_glow_index = int(bow_look["glow"])
		bow_trail_index = int(bow_look["trail"])
		bow_detail_index = int(bow_look["detail"])

func fixed_bow_element() -> int:
	return preload("res://scripts/combat/unique_elements.gd").fixed_element(self)

func bow_rolls() -> Dictionary:
	var defaults: Dictionary = GhostBowImprintsV138.roll(visual_seed(), quality)
	var imprint: Dictionary = {
		"element": bow_element_index if bow_element_index >= 0 else int(defaults["element"]),
		"formation": bow_formation_index if bow_formation_index >= 0 else int(defaults["formation"]),
		"glow": bow_glow_index if bow_glow_index >= 0 else int(defaults["glow"]),
		"trail": bow_trail_index if bow_trail_index >= 0 else int(defaults["trail"]),
		"detail": bow_detail_index if bow_detail_index >= 0 else int(defaults["detail"])
	}
	var fixed: int = fixed_bow_element()
	if fixed>=0:
		imprint["element"]=fixed
	imprint["procedural"] = RelicPaletteV139.build(visual_seed(), quality, int(imprint["element"]))
	return imprint

func bow_effect_description() -> String:
	var a: Dictionary = bow_rolls()
	return "%s · %s · %s · %s · %s" % [
		GhostBowImprintsV138.name_for_element(int(a["element"])),
		GhostBowImprintsV138.name_for_formation(int(a["formation"])),
		GhostWeaponFXLibrary.paint_name(int(a["glow"])),
		GhostBowImprintsV138.TRAIL_NAMES[int(a["trail"])],
		GhostBowImprintsV138.DETAIL_NAMES[int(a["detail"])]
	]

func procedural_visuals() -> Dictionary:
	return RelicPaletteV139.build(visual_seed(), quality, 0)

func effect_rolls() -> Dictionary:
	var fallback: Dictionary = GhostWeaponFXLibrary.roll(visual_seed(), quality)
	var lance: int = wand_lance_index if wand_lance_index >= 0 else int(fallback["lance"])
	var cast_form: int = wand_cast_style_index if wand_cast_style_index >= 0 else int(fallback["form"])
	if get_slot() == "wand" and GhostWeaponFXLibrary.tier(quality) >= 2 and lance > 0:
		cast_form = 7
	return {
		"lance": lance if get_slot() == "wand" else 0,
		"motif": weapon_fx_style_index if weapon_fx_style_index >= 0 else int(fallback["motif"]),
		"color": weapon_fx_color_index if weapon_fx_color_index >= 0 else int(fallback["color"]),
		"form": cast_form,
		"tier": GhostWeaponFXLibrary.tier(quality),
		"accent": weapon_fx_accent_index if weapon_fx_accent_index >= 0 else int(fallback["accent"]),
		"trail": weapon_fx_trail_index if weapon_fx_trail_index >= 0 else int(fallback["trail"]),
		"impact": weapon_impact_style_index if weapon_impact_style_index >= 0 else int(fallback["impact"])
	}

func effect_description() -> String:
	var v: Dictionary = effect_rolls()
	var name: String = GhostWeaponFXLibrary.motif_name(int(v["motif"]))
	var ink: String = GhostWeaponFXLibrary.paint_name(int(v["color"]))
	var style: String = GhostWeaponFXLibrary.trail_name(int(v["trail"]))
	var accent: String = GhostWeaponFXLibrary.paint_name(int(v["accent"]))
	var hit_style: String = GhostWeaponFXLibrary.impact_name(get_slot(), int(v["impact"]))
	if get_slot() == "wand":
		return "%s · %s / %s · %s · %s · %s" % [name, ink, accent, style, GhostWeaponFXLibrary.spell_form_name(int(v["form"])), hit_style]
	return "%s · %s / %s · %s · %s" % [name, ink, accent, style, hit_style]

# In-memory render invalidation only: raw inputs, never a rarity or ownership ID.
# Keep this inexpensive enough to compare from per-frame renderers without
# recomputing seeded hashes or duplicating persisted appearance data.
func presentation_key() -> String:
	return str([get_instance_id(), str(definition.item_id) if definition!=null else "", get_slot(), quality,
		item_seed, cosmetic_seed, cosmetic_uid, gradient_version, origin_room, regional_rank,
		special_effect_v303, effect_palette_code_v303, rare_visual_mod, rainbow_skin, chrome_v1,
		debug_palette_code, debug_chrome_preview, debug_border_tier, debug_lens_border_v329, debug_effect_category_v329, debug_visual_override, debug_mythic_variant, debug_collector_tier, debug_color_mode,
		debug_glow_motif, debug_surface_mode, debug_forge_guard, debug_forge_grip,
		palette_index, decoration_index, weapon_base_index, weapon_gradient_index,
		weapon_detail_a_index, weapon_detail_b_index, weapon_fx_style_index, weapon_fx_color_index,
		weapon_fx_accent_index, weapon_fx_trail_index, weapon_impact_style_index, wand_cast_style_index,
		wand_lance_index, bow_element_index, bow_formation_index, bow_glow_index, bow_trail_index,
		bow_detail_index, glow_level_override, bow_glow_mode_override, bow_projectile_style_override,
		ethereal, is_broken()])

# Collection identity is derived from existing saved looks, not persisted twice.
# Godlike is the highest appearance tier, not a new stat/quality roll.
func prestige_appearance_tier(natural: int) -> int:
	if is_prismatic() or (has_debug_palette_preview() and debug_border_tier==2):
		return 6
	return clampi(natural,0,6)

func collector_appearance() -> Dictionary:
	if get_slot() not in ["sword", "wand"]:
		return {}
	var look: Dictionary = REGIONAL.apply(COLLECTOR_LOOK.roll(cosmetic_uid, visual_seed(), gradient_version), origin_room, regional_rank)
	if OS.is_debug_build():
		if debug_collector_tier >= 0:
			look["material"] = debug_collector_tier
			look["particle_tier"] = debug_collector_tier
		if debug_color_mode >= 0:
			look["color_mode"] = debug_color_mode
		if debug_glow_motif >= 0:
			look["glow_motif"] = debug_glow_motif
		if debug_surface_mode >= 0:
			look["surface_mode"] = clampi(debug_surface_mode, 0, 6)
		if debug_forge_guard >= 0:
			look["forge_guard"] = clampi(debug_forge_guard, 0, 7)
		if debug_forge_grip >= 0:
			look["forge_grip"] = clampi(debug_forge_grip, 0, 5)
	look["signature"] = visual_signature()
	look["signature_variant"] = mythic_layer_variant()
	look.merge(effect_palette_motion(), true)
	var mythic: bool = is_prismatic() or (OS.is_debug_build() and (debug_visual_override==4 or debug_collector_tier==6))
	look["prism"] = mythic or (rainbow_skin and not has_special_effect())
	look["rainbow"] = rainbow_skin and not has_special_effect()
	look["six_white"] = has_six_white_glow() or (has_debug_palette_preview() and debug_palette_code=="000000")
	if mythic or rainbow_skin:
		look["prism_colors"] = glow_gradient_colors()
		look["palette_curve"] = 0
	look["special_effect"] = special_effect_v303 if has_special_effect() else 0
	if has_special_effect():
		look["glow_motif"]=special_effect_v303-1
		look["particle_tier"]=2
		look["prism_colors"]=glow_gradient_colors()
	elif not mythic and not rainbow_skin:
		look["particle"]=0
		look["particle_tier"]=0
		look["surface_mode"]=mini(int(look.get("surface_mode",0)),1)
		look["signature"]=0
		look["region_rank"]=0
	# Physical blade pigment is distinct from the grip, decoration and FX.
	# In particular, six-blue rolls retain their hue instead of whitening.
	if has_debug_palette_preview() and debug_border_tier>0:
		look["prism"]=debug_border_tier==2
		look["prism_colors"]=glow_gradient_colors()
		look["particle_tier"]=2
		look["special_effect"]=special_effect_v303 if has_special_effect() else 1
		look["palette_curve"]=0
	# Explicit admin choices apply LAST. Genuine classification remains
	# immutable; normal rarity suppression must not swallow a test control.
	if OS.is_debug_build():
		if debug_effect_category_v329>=0:
			look["special_effect"]=visual_effect_category()
			if debug_effect_category_v329>0:
				look["glow_motif"]=debug_effect_category_v329-1
				look["particle_tier"]=2
				look["prism_colors"]=glow_gradient_colors()
				look["palette_curve"]=0
			else:
				look["particle_tier"]=0
		if debug_color_mode>=0:
			look["color_mode"]=debug_color_mode
		if debug_glow_motif>=0:
			look["glow_motif"]=debug_glow_motif
		if debug_surface_mode>=0:
			look["surface_mode"]=clampi(debug_surface_mode,0,6)
		if debug_collector_tier>=0:
			look["material"]=debug_collector_tier
			look["particle_tier"]=debug_collector_tier
	look["material"]=prestige_appearance_tier(int(look.get("material",0)))
	look["particle_tier"]=prestige_appearance_tier(int(look.get("particle_tier",0)))
	if OS.is_debug_build() and debug_collector_tier>=0:
		look["material"]=debug_collector_tier
		look["particle_tier"]=debug_collector_tier
	look["glow_strength"]=1.0 # The shared effect scale owns the 70% rule.
	look["blade_palette"]=glow_gradient_colors()
	look["chrome"]=visual_chrome()
	return look

# Only independently rolled collector-level cosmetics earn the tooltip star.
# Ignore debug overrides, item quality, and ordinary stat/affix rarity.
func has_rare_seeded_appearance() -> bool:
	return has_special_effect()

func collector_material_label() -> String:
	return "Prismatic" if is_prismatic() else ""

func palette_color() -> Color:
	return weapon_base_color() if get_slot() == "sword" else COSMETIC_RNG.sample_palette(COSMETIC_RNG.gradient_for_channel(cosmetic_uid, visual_seed(), "physical:" + get_slot(), gradient_version), 0.5)

func palette_name() -> String:
	return GhostPaletteLibrary.palette_label(get_slot(), weapon_base_index if get_slot() == "sword" and weapon_base_index >= 0 else palette_index)

func all_stats() -> Dictionary:
	var totals: Dictionary = {}
	if is_broken():
		return totals
	if definition != null and not definition.stat_id.is_empty():
		totals[definition.stat_id] = stat_value
	for affix in affixes:
		var stat: String = str(affix.get("stat", ""))
		if not stat.is_empty():
			totals[stat] = float(totals.get(stat, 0.0)) + float(affix.get("value", 0.0))
	if ethereal:
		for key in totals.keys():
			totals[key] = snappedf(float(totals[key]) * 1.25, 0.1)
	for jewel in socketed:
		var stat: String = str(jewel.get("stat", ""))
		if not stat.is_empty():
			totals[stat] = float(totals.get(stat, 0.0)) + float(jewel.get("value", 0.0))
	var innate: Dictionary = preload("res://scripts/unique_innate_v274.gd").bonuses(self)
	for key in innate:
		totals[key]=float(totals.get(key,0.0))+float(innate[key])
	return totals

func stat_label() -> String:
	var lines: Array[String] = []
	for stat in all_stats().keys():
		lines.append("+%.1f%% %s" % [float(all_stats()[stat]), GhostPaletteLibrary.stat_label(str(stat))])
	return " · ".join(lines) if not lines.is_empty() else "A keepsake"

func details(advanced: bool = false) -> String:
	# Legacy plain-text callers also respect the compact default. Internal
	# loot and cosmetic seeds are deliberately not part of item tooltips.
	if definition == null:
		return ""
	var lines: Array[String] = ["%s · Level %d" % [get_slot().to_upper(), item_level]]
	if is_ethereal_dress():
		lines.append("Ethereal appearance · 70% transparent")
	if get_slot() == "sword":
		lines.append("%.1f damage · %.0f reach" % [weapon_damage(), weapon_reach()])
	var stats: Dictionary = all_stats()
	var ids: Array = stats.keys()
	ids.sort()
	for id in ids:
		lines.append("%+.1f%% %s" % [float(stats[id]), GhostPaletteLibrary.stat_label(str(id))])
	if sockets > 0:
		lines.append("Sockets %d/%d" % [socketed.size(), sockets])
	if advanced:
		lines.append(definition.description)
		if get_slot() in ["sword", "wand"]:
			if not collector_material_label().is_empty():
				lines.append(collector_material_label())
		if get_slot() == "sword":
			lines.append("Light attack %.2fs · %.1f stamina" % [light_swing_duration(), light_stamina_cost()])
	return "\n".join(lines)

func stamp_origin(room_id: String) -> void:
	if not origin_room.is_empty() or room_id.is_empty() or get_slot() not in ["sword", "wand"]:
		return
	origin_room = room_id
	regional_rank = REGIONAL.roll_rank(room_id, cosmetic_uid, visual_seed())

func regional_imprint_label() -> String:
	return REGIONAL.imprint_label(origin_room, regional_rank)

func origin_label() -> String:
	return REGIONAL.origin_label(origin_room) if not origin_room.is_empty() else ""

# Only independently drawn weapon families are eligible in this release.
# Never make Ghost Girl's body transparent to imitate a spectral weapon.
func is_ethereal_dress() -> bool:
	return get_slot() == "dress" and COLLECTOR_LOOK.ticket(cosmetic_uid, visual_seed(), "dress-ethereal-v240") < 500

func supports_ethereal() -> bool:
	return get_slot() == "wand" or (get_slot() == "sword" and weapon_style() in ["twinblade", "dual_dagger", "dual_sword", "scythe", "halberd", "maul"])

func roll_ethereal() -> void:
	if not supports_ethereal() or ethereal:
		return
	if COLLECTOR_LOOK.ticket(cosmetic_uid, visual_seed(), "v184-ethereal-condition") < 500:
		make_ethereal()

func make_ethereal() -> void:
	if not supports_ethereal() or ethereal:
		return
	ethereal = true
	max_durability = 80 + COLLECTOR_LOOK.ticket(cosmetic_uid, visual_seed(), "v184-durability") % 61
	durability = max_durability

func is_broken() -> bool:
	return ethereal and durability <= 0

func weapon_opacity() -> float:
	return 0.28 if is_broken() else (0.52 if ethereal else 1.0)

func wear_once() -> bool:
	if not ethereal or is_broken():
		return false
	durability = maxi(0, durability - 1)
	return is_broken()

# Discovery feedback is based exclusively on genuine persisted properties.
func discovery_label() -> String:
	if is_prismatic():
		return "PRISMATIC DISCOVERED"
	if has_special_effect():
		return "PRISMATIC · GODLIKE DISCOVERED"
	if get_slot() not in ["sword", "wand"]:
		return ""
	if regional_rank == 3:
		return "RADIANT REGIONAL DISCOVERY"
	if ethereal:
		return "ETHEREAL WEAPON DISCOVERED"
	return ""

# Each special effect gets an independent color domain. Debug tier/signature
# changes select the matching domain, not a fixed color set.
func effect_palette_channel() -> String:
	var signature: int = visual_signature()
	var tier: int = COLLECTOR_LOOK.tier_for_ticket(COLLECTOR_LOOK.ticket(cosmetic_uid, visual_seed(), "material-rarity"))
	var particles: int = COLLECTOR_LOOK.tier_for_ticket(COLLECTOR_LOOK.ticket(cosmetic_uid, visual_seed(), "particle-rarity"))
	if OS.is_debug_build() and debug_collector_tier >= 0:
		tier = debug_collector_tier
		particles = debug_collector_tier
	return "effect:%d:%d:%d:%d:%d:%s" % [signature, tier, particles, mythic_layer_variant() if signature == 4 else 0,special_effect_v303,effect_palette_code_v303]

func effect_palette_motion() -> Dictionary:
	var motion: Dictionary = COSMETIC_RNG.animation_profile(cosmetic_uid, visual_seed(), effect_palette_channel())
	var custom_rainbow: bool = rainbow_skin and not has_special_effect()
	motion["color_mode"] = 2 if custom_rainbow or visual_signature() == 4 else 0
	if OS.is_debug_build() and debug_color_mode>=0:
		motion["color_mode"]=debug_color_mode
	motion["prism"] = custom_rainbow or visual_signature() == 4
	motion["rainbow"] = custom_rainbow
	return motion

# Session-only visual preset. Never change the actual cosmetic UID, drop
# classification, six-dot roll, combat seed, affixes or serialized fields.
func preview_top_effects_v357() -> bool:
	if not OS.is_debug_build() or definition==null or get_slot()=="none" or is_broken():
		return false
	set_debug_palette_preview("000000",2)
	set_debug_effect_category(4)
	debug_collector_tier=6
	debug_glow_motif=3
	debug_visual_override=4
	debug_lens_border_v329=2
	return true
