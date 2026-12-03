extends RefCounted
## v1.51 — Diablo II-inspired compact information, with ALT for advanced/cosmetics.
## Do not print stat/loot/cosmetic seed numbers or cosmetic palette names by default.
const ROLL_CODE = preload("res://scripts/collector_roll_code_v1931.gd")
const GOLD = "#dfc38e"
const MUTED = "#a19aa4"
const GREEN = "#9bcfb4"
const RED = "#e6a2a2"
const BLUE = "#a8bcff"
const HOVER_STAT = "#b4d2ff"
const HOVER_DAMAGE = "#f3df86"
const PALE = "#d9ccd7"
const FLAVOUR = "#c99fd4"
const WEAPON_SURFACE = preload("res://scripts/weapon_surface_v190.gd")
const SKILLS = preload("res://scripts/unique_specials_v261.gd")
static var _body_font: SystemFont
static var _title_font: SystemFont
static var _flavour_font: SystemFont

static func body_font() -> Font:
	if _body_font == null:
		_body_font = SystemFont.new()
		_body_font.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "DejaVu Sans"])
	return _body_font

static func title_font() -> Font:
	if _title_font == null:
		_title_font = SystemFont.new()
		_title_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	return _title_font

static func flavour_font() -> Font:
	if _flavour_font == null:
		_flavour_font = SystemFont.new()
		_flavour_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
		_flavour_font.font_italic = true
	return _flavour_font

static func style_body(label: RichTextLabel) -> void:
	label.add_theme_font_override("normal_font", body_font())
	label.add_theme_font_override("bold_font", title_font())
	label.add_theme_font_override("italics_font", flavour_font())
	label.add_theme_font_size_override("normal_font_size", 16)
	label.add_theme_constant_override("line_separation", 3)
	label.meta_underlined = false

static func special_title(item: Variant) -> String:
	return "Prismatic" if item!=null and item.is_prismatic() else ""

static func special_title_markup(item: Variant) -> String:
	if special_title(item).is_empty():
		return ""
	var colors: Array[Color] = item.glow_gradient_colors()
	var ink: Color = colors[0].lerp(Color.WHITE,0.28)
	return "[font_size=17][color=%s][b]Prismatic · Godlike[/b][/color][/font_size]" % color_to_tag(ink)

static func cosmetic_indicator(item: Variant) -> Array[Color]:
	var out: Array[Color] = []
	if item==null or item.get_slot()=="none":
		return out
	return item.glow_gradient_colors()

static func skill_hover_details(item: Variant, meta: String) -> String:
	if item == null or meta != "skill:granted":
		return ""
	var ability: String = SKILLS.label(item)
	if ability.is_empty():
		return ""
	var parts: PackedStringArray = ability.split(" · ", true, 1)
	var lines: Array[String] = [parts[0]]
	if parts.size() > 1:
		lines.append(parts[1])
	lines.append("Shift + Mouse2")
	var kind: String = SKILLS.kind(item)
	var mechanics = preload("res://scripts/relic_mechanics_v288.gd")
	if mechanics.is_channel(kind):
		var channel: Dictionary = mechanics.CHANNELS[kind]
		lines.append("Hold Mouse2 · move with WASD")
		lines.append("Stamina: 5 to start · %.0f/s base" % float(channel["drain"]))
		lines.append("Cooldown: release or dodge to stop")
	else:
		var cooldown: float=3.0 if kind=="penitent_plunge" else mechanics.cooldown(kind)
		lines.append("Cooldown: %.1f s"%cooldown if cooldown>0.0 else "Cooldown: normal action recovery")
		lines.append("Stamina: %.1f base · gear modifiers apply"%SKILLS.base_stamina_cost(item))
	if preload("res://scripts/relic_arsenal_v277.gd").has_skill(kind):
		if item.weapon_style()=="bow":
			lines.append("Hold Shift + Mouse2 to full draw, then release")
		elif item.weapon_style()=="crossbow":
			lines.append("Heavy relic shot · normal reload")
	if SKILLS.is_throw(kind):
		lines.append("Hold to charge · release Mouse2 to throw")
		lines.append("Full charge increases power, speed and reach")
		lines.append("Weapon returns when the throw ends")
	if kind=="eclipse_dance":
		lines.append("Repeat during dance · retreat combo")
	return "\n".join(lines)


static func escape(raw: String) -> String:
	return raw.replace("[", "[lb]")

static func color_to_tag(ink: Color) -> String:
	return "#" + ink.to_html(false)

static func _label(text_value: String) -> String:
	return "[font_size=14][color=%s]%s[/color][/font_size]" % [MUTED, escape(text_value)]

# These are explicitly named visual channels, NOT a promise that a whole
# weapon will appear in the swatch color. Painted art and layered shaders mix.
static func visual_colors(item: Variant, channel: String) -> Array[Color]:
	var result: Array[Color] = []
	if item == null:
		return result
	match channel:
		"glow":
			return item.glow_gradient_colors()
		"string":
			return item.bow_string_gradient_colors() if item.weapon_style() == "bow" else result
		"surface":
			if item.get_slot() not in ["sword", "wand"]:
				return result
			var look: Dictionary = item.collector_appearance()
			var raw: Array = WEAPON_SURFACE.bow_pigment(item, look) if item.weapon_style() == "bow" else look.get("surface_colors", [])
			for entry in raw:
				if entry is Color:
					result.append(entry)
	return result

static func _visual_row(item: Variant, channel: String, caption: String) -> String:
	var tones: Array[Color] = visual_colors(item, channel)
	if tones.is_empty():
		return ""
	var dots: Array[String] = []
	for ink in tones:
		dots.append("[font_size=20][color=%s]●[/color][/font_size]" % color_to_tag(ink))
	# One wide hover target covers both the caption and the entire color row.
	# The player no longer has to aim at a specific tiny dot.
	return "[url=visual:%s][font_size=13][color=%s]%s[/color][/font_size]   %s[/url]" % [channel, MUTED, caption, "  ".join(dots)]

static func _cosmetic_dots(item: Variant) -> String:
	var colors: Array[Color] = cosmetic_indicator(item)
	var dots: Array[String] = []
	for ink in colors:
		dots.append("[font_size=19][color=%s]●[/color][/font_size]" % color_to_tag(ink))
	return "  ".join(dots)

# One swatch's visible meaning is explained here, when hovered. Kept out
# of the ordinary item body: Alt only pins the panel for interactive reading.
static func visual_dot_details(item: Variant, meta: String) -> String:
	var tokens: PackedStringArray = meta.split(":")
	if item == null or tokens.size() < 2 or tokens[0] != "visual":
		return ""
	var channel: String = tokens[1]
	var tones: Array[Color] = visual_colors(item, channel)
	if tones.is_empty():
		return ""
	# Legacy per-dot meta still works, but the new UI uses one large target.
	if tokens.size() == 3:
		var legacy_index: int = int(tokens[2])
		if legacy_index < 0 or legacy_index >= tones.size():
			return ""
	match channel:
		"surface":
			return "Bow colors · whole bow palette" if item.weapon_style() == "bow" else "Weapon colors · material gradient"
		"string":
			return "Bowstring glow · separate from the bow colors"
		"glow":
			return "Special glow · effects around the item"
	return ""

static func _swatch_colors(colors: Array[Color]) -> String:
	var pieces: Array[String] = []
	for color in colors:
		pieces.append("[color=%s]●[/color]" % color_to_tag(color))
	return "  ".join(pieces)

const LOOK_CHOICES_V219 = preload("res://scripts/visual_choices_v216.gd")

# Display only: the actual reach used by combat remains unrounded.
static func display_range(reach: float) -> int:
	return ceili(reach / 10.0) * 10

# Keep inspection text unchanged; the compact mouse popup opts into this layout.
static func _hover_center(line: String, hover_layout: bool) -> String:
	return "[center]"+line+"[/center]" if hover_layout else line

static func _hover_stat(value: float,label_text: String) -> String:
	var amount: String = "%+.0f%%" % value if is_equal_approx(value,roundf(value)) else "%+.1f%%" % value
	return "[center][font_size=14][color=%s]%s %s[/color][/font_size][/center]" % [HOVER_STAT,amount,escape(label_text)]

# Inventory slot "sword" is an equipment compatibility key, not the
# weapon's displayed family. Keep save data and combat classification intact.
static func weapon_category(style: String) -> String:
	return str({
		"bow":"BOW","crossbow":"CROSSBOW","dagger":"DAGGER","dual_dagger":"DUAL DAGGERS",
		"dual_sword":"DUAL SWORDS","rapier":"RAPIER","spear":"SPEAR","halberd":"HALBERD",
		"scythe":"SCYTHE","maul":"BLUNT WEAPON","axe":"AXE","twinblade":"TWINBLADE",
		"blade":"SWORD","sword":"SWORD"
	}.get(style,"WEAPON"))

static func item_info(item: Variant, advanced: bool = false, hover_layout: bool = false, inline_palette: bool = true, inline_sockets: bool = true, inline_flavour: bool = true) -> String:
	if item == null or item.definition == null:
		return ""
	var out: Array[String] = []
	var slot: String = str(item.get_slot())
	var item_class: String = str(item.definition.item_class)
	var category: String = ("HEAD ACCESSORY" if slot == "wings" else ("TIARA / DIADEM" if slot == "helm" else ("HEADGEAR" if slot=="trinket" else ("RING / CHARM" if slot=="charm" else slot)))) if slot != "none" else item_class
	if slot=="sword":
		category=weapon_category(item.weapon_style())
	var unique_socketable: bool = item.definition.unique and item_class in ["gem", "rune"]
	var title: String = special_title_markup(item)
	if not title.is_empty() and (not hover_layout or inline_palette):
		out.append(_hover_center(title,hover_layout))
	if item.has_chrome():
		out.append(_hover_center("[font_size=16][color=#e6f0ff][b]Chrome[/b][/color][/font_size]",hover_layout))
	elif item.has_debug_chrome_preview():
		out.append(_hover_center("[font_size=14][color=#b6c8df]Chrome · TEST ONLY[/color][/font_size]",hover_layout))
	# Weapon family sits beside damage in every item view. Level and
	# reach remain real item data, but neither is a visible label for now.
	if slot != "sword":
		var category_line: String = "UNIQUE JEWEL" if unique_socketable else escape(category.to_upper())
		out.append(_hover_center("[font_size=14][color=%s]%s[/color][/font_size]" % [GOLD if unique_socketable else MUTED,category_line],hover_layout))
	if preload("res://scripts/equipment_set_bonuses.gd").qualifies(item):
		out.append(_hover_center("[color=#9bcfb4][b]Vigil of the Forgotten[/b][/color]",hover_layout))
		for line in preload("res://scripts/equipment_set_bonuses.gd").description().split("\n"):
			out.append(_hover_center("[font_size=13][color=#9bcfb4]%s[/color][/font_size]"%escape(line),hover_layout))
	var ability: String = SKILLS.label(item)
	var elemental: Dictionary=preload("res://scripts/combat/unique_elements.gd").tooltip_profile(item)
	var affliction: Dictionary=preload("res://scripts/combat/afflictions_v331.gd").profile(item)
	if slot == "sword":
		out.append(damage_header_v356(item.weapon_damage(),category,hover_layout,elemental,affliction))
	if slot == "sword" and item.forge_rank_v334 > 0:
		out.append(_hover_center("[font_size=14][color=#e6ccac]Tempered +%d[/color][/font_size]" % item.forge_rank_v334, hover_layout))
	if not elemental.is_empty():
		out.append(_hover_center("[font_size=15][color=#%s]+%d%% %s damage[/color][/font_size]" % [elemental["ink"],roundi(float(elemental["bonus"])*100.0),escape(str(elemental["name"]))],hover_layout))
		out.append(_hover_center("[font_size=13][color=#%s]%s[/color][/font_size]" % [elemental["ink"],escape(str(elemental["effect"]))],hover_layout))
	if not affliction.is_empty():
		out.append(_hover_center("[font_size=13][color=#%s]%s[/color][/font_size]" % [affliction["ink"],escape(str(affliction["label"]))],hover_layout))
	if item.ethereal:
		out.append("[font_size=13][color=#c1d8e4]ETHEREAL · %s[/color][/font_size]" % ("BROKEN" if item.is_broken() else "%d/%d durability" % [item.durability, item.max_durability]))
		out.append(_label("Cannot be repaired · " + ("Display only" if item.is_broken() else "Enhanced power")))
	var innate = preload("res://scripts/unique_innate_v274.gd")
	var innate_stats: Dictionary = innate.bonuses(item)
	var innate_label: String = innate.label(item)
	var stats: Dictionary = item.all_stats()
	if not innate_label.is_empty():
		out.append(_hover_center("[font_size=14][color=%s]Innate: %s[/color][/font_size]" % [HOVER_STAT if hover_layout else "#ffffff",escape(innate_label)],hover_layout))
		for key in innate_stats:
			out.append(_hover_stat(float(innate_stats[key]),GhostPaletteLibrary.stat_label(str(key))) if hover_layout else "[font_size=14][color=#ffffff]+%.0f%% %s[/color][/font_size]" % [innate_stats[key],escape(GhostPaletteLibrary.stat_label(str(key)))])
			stats[key]=float(stats.get(key,0.0))-float(innate_stats[key])
			if absf(float(stats[key]))<0.001:
				stats.erase(key)
	if not stats.is_empty():
		var ids: Array = stats.keys()
		ids.sort()
		for id in ids:
			var value: float = float(stats[id])
			out.append(_hover_stat(value,GhostPaletteLibrary.stat_label(str(id))) if hover_layout else "[font_size=15][color=#ffffff]%+.1f%% %s[/color][/font_size]" % [value, escape(GhostPaletteLibrary.stat_label(str(id)))])
	if not item.weapon_mod.is_empty():
		var special: String = str(preload("res://scripts/weapon_mods_v250.gd").LABELS.get(item.weapon_mod, ""))
		if not special.is_empty():
			out.append(_hover_center("[font_size=15][color=%s]%s[/color][/font_size]" % [HOVER_STAT if hover_layout else "#ffffff",escape(special)],hover_layout))
	if OS.is_debug_build() and not hover_layout and not item.debug_weapon_mod.is_empty():
		var preview: String = str(preload("res://scripts/weapon_mods_v250.gd").LABELS.get(item.debug_weapon_mod, ""))
		out.append("[font_size=14][color=#9cb9de]TEST ONLY · %s (Lanternhaven)[/color][/font_size]" % escape(preview))
	if not ability.is_empty():
		var parts: PackedStringArray = ability.split(" · ", true, 1)
		out.append(_hover_center("[url=skill:granted][font_size=14][color=%s]Grants %s[/color][/font_size][/url]" % [GOLD,escape(parts[0])],true) if hover_layout else "[url=skill:granted][font_size=15][color=#ffffff]Grants %s[/color][/font_size][/url]" % escape(parts[0]))
	if int(item.sockets) > 0 and inline_sockets:
		var rings: Array[String] = []
		for i in range(int(item.sockets)):
			var art: String = "res://assets/ui/gothic/socket_filled.png" if i < item.socketed.size() else "res://assets/ui/gothic/socket_empty.png"
			rings.append("[img=23x23]%s[/img]" % art)
		out.append(_hover_center("  ".join(rings),hover_layout))
		# Socket contents are hover-only on compact cards, even when ALT is held.
		# Retain the detailed Inspect representation.
		if not hover_layout:
			for jewel in item.socketed:
				var name: String = str(jewel.get("name", "Gem"))
				var special: bool = str(jewel.get("id", "")) in ["malady_jewel", "delirium_jewel", "exile_jewel"]
				if special:
					out.append("[font_size=14][color=%s]◆ %s[/color][/font_size]" % [GOLD, escape(name)])
				elif advanced:
					out.append(_label("◇ " + name))
	if item_class in ["gem", "rune"]:
		out.append(_hover_stat(float(item.definition.socket_bonus_value), GhostPaletteLibrary.stat_label(item.definition.socket_bonus_id)) if hover_layout else "[font_size=14][color=#ffffff]+%.1f%% %s[/color][/font_size]" % [item.definition.socket_bonus_value, escape(GhostPaletteLibrary.stat_label(item.definition.socket_bonus_id))])
	if slot == "dress" and item.is_ethereal_dress():
		out.append("[color=#c1d8e4]Ethereal[/color]")
	if inline_flavour:
		var flavour: String = flavour_markup(item,advanced or not elemental.is_empty(),hover_layout)
		if not flavour.is_empty():
			out.append(flavour)
	if inline_palette:
		var dots: String = _cosmetic_dots(item)
		if not dots.is_empty():
			out.append("[center]"+dots+"[/center]")
	return "\n".join(out)

static func flavour_markup(item: Variant, _advanced: bool, hover_layout: bool) -> String:
	if item == null or item.definition == null:
		return ""
	var flavor: String = str(item.definition.description).strip_edges()
	if item.quality=="unique" or item.definition.unique:
		match str(item.definition.item_id):
			"rosemirror_twinblade_v170": flavor="A rose remembers every wound. The mirror keeps only the second."
			"seraph_reaper_v292": flavor="A pale wing of silver, carried by the keeper of the last sanctuary. No bell rang for the fifth."
			"mourning_longsword": flavor="She buried her name beneath the roots, where the road forgets the moon."
			"v202_crescent_halo": flavor="The moon has no reflection in the water beneath the silent bell."
	if not flavor.is_empty():
		return _hover_center("[font_size=14][color=#c8b29d][i]%s[/i][/color][/font_size]" % escape(flavor),hover_layout)
	return ""

static func impact_text(_item: Variant) -> String:
	return "" # Compatibility for older callers; never display hit effect labels.

static func impact_color(item: Variant) -> Color:
	if item.get_slot() == "wand":
		return GhostWeaponFXLibrary.color(int(item.effect_rolls().get("color", 0))).lightened(0.25)
	if item.physical_damage_kind() == "blunt":
		return Color("d9b795")
	return Color("df829c").lerp(GhostWeaponFXLibrary.color(int(item.effect_rolls().get("color", 0))), 0.19)

static func changes(candidate: Variant, worn: Variant, hover_layout: bool = false) -> String:
	if candidate == null or worn == null:
		return ""
	var a: Dictionary = candidate.all_stats()
	var b: Dictionary = worn.all_stats()
	var ids: Array = a.keys()
	for key in b.keys():
		if not ids.has(key):
			ids.append(key)
	ids.sort()
	var lines: Array[String] = ["[font_size=14][color=%s]IF EQUIPPED INSTEAD[/color][/font_size]" % GOLD]
	var count: int = 0
	if candidate.get_slot() == "sword" and worn.get_slot() == "sword":
		var delta: float = candidate.weapon_damage() - worn.weapon_damage()
		if absf(delta) >= 0.05:
			lines.append("[font_size=15][color=%s]%+.1f Blade Damage[/color][/font_size]" % [GREEN if delta > 0.0 else RED, delta])
			count += 1
		var duration: float = worn.light_swing_duration() - candidate.light_swing_duration()
		if absf(duration) >= 0.005:
			lines.append("[font_size=13][color=%s]%+.2fs Quicker Light Strike[/color][/font_size]" % [GREEN if duration > 0.0 else RED, duration])
			count += 1
	for id in ids:
		var delta: float = float(a.get(id, 0.0)) - float(b.get(id, 0.0))
		if absf(delta) < 0.05:
			continue
		lines.append("[font_size=15][color=%s]%+.1f%% %s[/color][/font_size]" % [GREEN if delta > 0.0 else RED, delta, escape(GhostPaletteLibrary.stat_label(str(id)))])
		count += 1
	if count == 0:
		lines.append(_label("No stat difference"))
	return "\n".join(lines)

# Presentation only: use the same gameplay profiles as the effect descriptions.
# Cosmetic projectile colours and ordinary physical subtypes never change ink.
static func damage_header_v356(amount: float,category: String,hover: bool,elemental: Dictionary,affliction: Dictionary) -> String:
	var ordinary_ink: String=HOVER_DAMAGE if hover else "#ffffff"
	var number_ink: String=ordinary_ink
	var symbols: String=""
	var element_key: String=str({1:"fire",2:"cold",3:"light"}.get(int(elemental.get("element",-1)),""))
	var affliction_key: String=str({"poisoned":"poison","bleeding":"bleed","electrocuted":"shock"}.get(str(affliction.get("kind","")),""))
	if not element_key.is_empty():
		number_ink="#"+str(elemental["ink"])
		symbols+="[img=15x15]res://assets/ui/damage_types_v356/"+element_key+".svg[/img]"
	if not affliction_key.is_empty():
		if element_key.is_empty():
			number_ink="#"+str(affliction["ink"])
		symbols+="[img=15x15]res://assets/ui/damage_types_v356/"+affliction_key+".svg[/img]"
	if not symbols.is_empty():
		symbols=" "+symbols
	var value: String="[color=%s][font_size=%d]%.1f[/font_size][/color]%s[color=%s][font_size=14] Damage[/font_size][/color]"%[number_ink,26 if hover else 25,amount,symbols,ordinary_ink]
	var suffix: String="[font_size=14][color=%s]%s%s[/color][/font_size]"%[MUTED,"  ·  " if hover else "   ·   ",escape(category.to_upper())]
	return "[center]"+value+suffix+"[/center]" if hover else value+suffix
