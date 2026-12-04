@tool
extends Node2D
## World loot must be picked up rather than directly entering inventory.
@export var item_data: GhostItemData
@export var loot_seed: int = 431
@export_enum("random", "normal", "magic", "rare", "set", "unique") var guaranteed_quality: String = "random"
@export var interaction_name: String = "Pick up treasure"
var time_counter: float = 0.0
var aura: Color = Color("c9a77c")
var spectral_color: Color = Color("d9b7e6")
var spectral_accent: Color = Color("c4d3f4")
var spectral_motif: int = 0
var spectral_trail: int = 0
var spectral_tier: int = -1
var spectral_label: String = ""
# v1.31: independently seeded floor heraldry is purely visual and
# only available to exceptional equipment. No rarity/drop roll is changed.
var rare_signature: int = -1
var display_title: String = "TREASURE"
var near_player: bool = false
# Ground-dropped gear keeps its original affixes, quality and socket contents.
var dropped_instance: GhostItemInstance = null
var persistent_drop_id: String = ""
var discovery_title: String = ""
const FLOOR_ART_V358=preload("res://scripts/modular_weapon_art_v178.gd")
const FLOOR_ICONS_V358=preload("res://scripts/ui/weapon_icon_v357.gd")
const PAINTED_V358=preload("res://scripts/painted_relic_art_v287.gd")
const FX_V358=preload("res://scripts/fx_intensity_v1924.gd")
const GROUND_MODEL_V359=preload("res://scripts/world/ground_weapon_v359.gd")
var ground_model_v359: Node2D
var floor_profile_v358: Dictionary={}
var floor_quality_v358: String=""
var floor_held_v358: bool=false
var floor_icon: Texture2D
var floor_extent: float = 48.0
var floor_angle: float = 0.0
var landing_age: float=0.0
var landing_duration: float=0.42
var animate_landing: bool=false
var landing_origin: Vector2=Vector2.ZERO
var airborne: bool=false
var landing_played: bool=false

func _ready() -> void:
	_prepare_floor_art()
	if not Engine.is_editor_hint():
		var sample: GhostItemInstance = dropped_instance
		if sample == null and item_data != null:
			var picked_quality: String = "" if guaranteed_quality == "random" else guaranteed_quality
			sample = GhostItemGenerator.create(item_data, loot_seed, picked_quality)
		if sample != null:
			if floor_icon == null and sample.get_slot() == "wand":
				var wand := preload("res://scripts/wand_anchors_v216.gd").preview_texture(sample.visual_seed())
				if wand != null and weapon_silhouette(wand.get_image()):
					floor_icon = wand
					floor_angle = deg_to_rad(12.0)
			floor_quality_v358=sample.quality
			_prepare_weapon_profile_v358(sample)
			_prepare_ground_model_v359(sample)
			aura = sample.quality_color()
			display_title = sample.display_name().to_upper()
			if dropped_instance != null and (persistent_drop_id.is_empty() or persistent_drop_id.begins_with("chest_")):
				discovery_title = sample.discovery_label()
				if not discovery_title.is_empty():
					var gradient: Array[Color] = sample.effect_dot_colors()
					if gradient.size()>=2:
						spectral_color=gradient[0]
						spectral_accent=gradient[1]
			# Floor loot reveals the item's rolled *cosmetic signature* before
			# pickup, but never changes rarity or its drop probability.
			if sample.get_slot() in ["sword", "wand"]:
				# Tester overrides must not leak into a genuinely dropped item.
				var natural: GhostItemInstance=sample
				if OS.is_debug_build():
					natural=sample.debug_preview_copy()
					natural.clear_debug_appearance_v329()
				var appearance: Dictionary = natural.effect_rolls()
				spectral_tier = int(appearance["tier"])
				spectral_motif = int(appearance["motif"])
				spectral_trail = int(appearance["trail"])
				spectral_color = GhostWeaponFXLibrary.color(int(appearance["color"]))
				spectral_accent = GhostWeaponFXLibrary.color(int(appearance["accent"]))
				spectral_label = GhostWeaponFXLibrary.trail_name(spectral_trail)
				# Genuine special rolls reveal their actual palette, not the
				# older generic effect colors. No new roll or item mutation.
				if sample.has_special_effect():
					var rolled: Array[Color]=natural.glow_gradient_colors()
					if rolled.size()==6:
						spectral_color=rolled[0]
						spectral_accent=rolled[3]
					spectral_label="Prismatic" if sample.is_prismatic() else sample.special_effect_name()
				if sample.quality in ["set", "unique"] or (sample.quality == "rare" and GhostWeaponFXLibrary.prestige_variant(sample.item_seed, sample.quality) >= 0):
					rare_signature = posmod(absi(sample.item_seed) * 7 + 131, 6)
		add_to_group("world_loot")
		airborne=animate_landing
		if not airborne:
			add_to_group("interactable")

# The definition owns the actual art, including optional painted replacements.
# No extra generation or changes to the exact dropped instance.
static func art_extent(data: GhostItemData) -> float:
	if data == null:
		return 36.0
	if data.equip_slot == "wand":
		return 68.0
	if data.equip_slot == "sword":
		match data.weapon_style:
			"scythe", "halberd", "spear", "maul", "twinblade": return 104.0
			"blade", "rapier", "dual_sword", "axe": return 84.0
			"bow", "crossbow": return 82.0
			_: return 55.0
	if data.equip_slot in ["dress", "wings"]:
		return 64.0
	return 40.0

func _prepare_floor_art() -> void:
	var data: GhostItemData = dropped_instance.definition if dropped_instance != null else item_data
	floor_extent = art_extent(data)
	floor_held_v358=false
	floor_icon=null
	if data!=null:
		if data.equip_slot=="sword":
			floor_icon=PAINTED_V358.texture(str(data.item_id),"held")
			floor_held_v358=floor_icon!=null
		elif data.equip_slot=="wand" and dropped_instance!=null:
			floor_icon=preload("res://scripts/wand_anchors_v216.gd").preview_texture(dropped_instance.visual_seed())
			floor_held_v358=floor_icon!=null
		if floor_icon==null:
			floor_icon=FLOOR_ICONS_V358.texture(data)
	if floor_icon != null:
		# Transparent icon bounds keep long thin weapons readable. One-time
		# CPU crop only; if an imported texture cannot expose pixels, use it intact.
		var pixels: Image = floor_icon.get_image()
		if pixels!=null and pixels.is_compressed() and pixels.decompress()!=OK:
			pixels=null
		if data != null and data.equip_slot in ["sword", "wand"] and not weapon_silhouette(pixels):
			floor_icon = null
			pixels = null
		if pixels != null and not pixels.is_empty():
			var bounds: Rect2i = pixels.get_used_rect()
			if bounds.has_area() and bounds.size != pixels.get_size():
				var cropped: AtlasTexture = AtlasTexture.new()
				# Materialize the crop to avoid nesting AtlasTexture regions.
				cropped.atlas = ImageTexture.create_from_image(pixels)
				cropped.region = Rect2(bounds)
				cropped.filter_clip=true
				floor_icon = cropped
	floor_angle = deg_to_rad(float(posmod(loot_seed, 23) - 11))
	if data != null and data.equip_slot in ["sword", "wand"]:
		floor_angle += deg_to_rad(12.0 if floor_held_v358 else -38.0)

# Weapon cards are valid inventory art but cover the floor when dropped.
# Sample opacity across the outer image as well as the actual used bounds.
static func weapon_silhouette(pixels: Image) -> bool:
	if pixels == null or pixels.is_empty() or pixels.detect_alpha() == Image.ALPHA_NONE:
		return false
	var bounds := pixels.get_used_rect()
	if not bounds.has_area():
		return false
	if maxf(bounds.size.x, bounds.size.y) > 2.4 * minf(bounds.size.x, bounds.size.y):
		return true
	var opaque := 0
	for row in range(12):
		for column in range(12):
			var x := bounds.position.x + int((float(column) + 0.5) * bounds.size.x / 12.0)
			var y := bounds.position.y + int((float(row) + 0.5) * bounds.size.y / 12.0)
			if pixels.get_pixel(x, y).a > 0.70:
				opaque += 1
	return opaque < 108

func _process(delta: float) -> void:
	time_counter += delta
	if not Engine.is_editor_hint():
		if airborne:
			landing_age+=maxf(0.0,delta)
			if landing_age>=landing_duration:
				airborne=false
				add_to_group("interactable")
				if not landing_played:
					landing_played=true
					preload("res://scripts/item_foley_v327.gd").play(get_parent(),dropped_instance.definition if dropped_instance!=null else item_data,true,global_position)
		var girl: Node2D = get_tree().get_first_node_in_group("ghost_girl_player") as Node2D
		near_player = girl != null and girl.global_position.distance_to(global_position) <= 190.0
	queue_redraw()

func _draw() -> void:
	var flicker: float = 0.80 + sin(time_counter * 1.8) * 0.14
	var t: float=clampf(landing_age/maxf(0.001,landing_duration),0.0,1.0) if airborne else 1.0
	var lift: float=sin(PI*t)*42.0+(1.0-t)*22.0 if airborne else 0.0
	var shift: Vector2=landing_origin*(1.0-smoothstep(0.0,1.0,t)) if airborne else Vector2.ZERO
	var center: Vector2=Vector2(0,-9-lift)+shift
	var spin: float=(1.0-t)*1.8 if airborne else 0.0
	# A small contact shadow rather than a floating icon, beacon or label.
	draw_set_transform(Vector2(0,1),0.0,Vector2(1.0,0.36))
	draw_circle(Vector2.ZERO, floor_extent * 0.39, Color(0.06,0.045,0.08,0.30))
	draw_circle(Vector2.ZERO, floor_extent * 0.29, Color(0.04,0.035,0.05,0.28))
	draw_set_transform(Vector2.ZERO)
	if not airborne and FX_V358.intensity>0.0 and not floor_quality_v358.is_empty():
		# Soft, shallow contact glow; color is genuine quality, not debug tier.
		draw_set_transform(Vector2(0,1),0.0,Vector2(1.0,0.30))
		for ring in range(6):
			var radius: float=floor_extent*(0.57-float(ring)*0.07)
			draw_circle(Vector2.ZERO,radius,Color(aura.r,aura.g,aura.b,FX_V358.alpha(0.019)))
		draw_set_transform(Vector2.ZERO)
	if is_instance_valid(ground_model_v359):
		ground_model_v359.position=center
		ground_model_v359.rotation=deg_to_rad(float(posmod(loot_seed,35)-17))+spin
	elif not floor_profile_v358.is_empty():
		draw_set_transform(center,floor_angle+spin+PI*0.5,Vector2(1.0,0.78))
		var root: Vector2=Vector2(-floor_extent*0.23,0)
		var tip: Vector2=Vector2(floor_extent*0.47,0)
		FLOOR_ART_V358.draw_grip(self,Vector2(-floor_extent*0.47,0),root,3.8,floor_profile_v358,0.0)
		FLOOR_ART_V358.draw_blade(self,root,tip,5.5,floor_profile_v358,0.0)
		draw_set_transform(Vector2.ZERO)
	elif floor_icon != null:
		var natural: Vector2 = floor_icon.get_size()
		var size: Vector2 = natural * (floor_extent / maxf(1.0,maxf(natural.x,natural.y)))
		draw_set_transform(center,floor_angle+spin,Vector2(1.0,lerpf(1.0,0.76,t)))
		draw_texture_rect(floor_icon,Rect2(-size*0.5+Vector2(2,4),size),false,Color(0.10,0.07,0.12,0.45))
		draw_texture_rect(floor_icon,Rect2(-size*0.5,size),false,Color(0.96,0.94,1.0))
		draw_set_transform(Vector2.ZERO)
	else:
		# Only missing assets get a tiny fallback glint.
		draw_colored_polygon(PackedVector2Array([center+Vector2(0,-6),center+Vector2(5,0),center+Vector2(0,6),center+Vector2(-5,0)]),aura)
	var fx: float = preload("res://scripts/fx_intensity_v1924.gd").intensity
	if fx > 0.0 and not airborne:
		# Keep exceptional cosmetics visible, but at the object's edge.
		var count: int = 0 if spectral_tier < 1 else (2 if spectral_tier < 3 else 4)
		if rare_signature >= 0:
			count = maxi(count,3)
		for i in range(count):
			var theta: float = time_counter*0.40 + float(i)*TAU/float(count)
			var p: Vector2 = center + Vector2(cos(theta)*floor_extent*0.31,sin(theta)*floor_extent*0.13)
			var tint: Color = spectral_color if i%2==0 else spectral_accent
			tint.a = 0.34*flicker*minf(1.0,fx)
			draw_circle(p,1.3,tint)
		var glint: Color = aura
		glint.a = 0.34*flicker*minf(1.0,fx)
		draw_line(center+Vector2(-2,3),center+Vector2(2,3),glint,1.1,true)
	# One contextual rarity label on the current pickup target; no clutter
	# from a dozen drops. Alt adds the name to the same label.
	var root_scene: Node=get_tree().current_scene if not Engine.is_editor_hint() else null
	if not airborne and near_player and root_scene!=null and root_scene.get("current_target")==self and not floor_quality_v358.is_empty():
		var label: String=floor_quality_v358.capitalize()
		if Input.is_physical_key_pressed(KEY_ALT):
			label=display_title.capitalize()+" · "+label
		var width: float = minf(240.0,ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+12.0)
		draw_style_box(_inspection_style(),Rect2(-width*0.5,-floor_extent*0.42-30.0,width,17.0))
		draw_string(ThemeDB.fallback_font,Vector2(-width*0.5+4.0,-floor_extent*0.42-18.0),label,HORIZONTAL_ALIGNMENT_CENTER,width-8.0,10,aura)

var inspection_style: StyleBoxFlat
func _inspection_style() -> StyleBoxFlat:
	if inspection_style == null:
		inspection_style = StyleBoxFlat.new()
		inspection_style.bg_color = Color(0.10,0.08,0.13,0.88)
		inspection_style.set_corner_radius_all(3)
	return inspection_style

func _prepare_weapon_profile_v358(item: GhostItemInstance) -> void:
	floor_profile_v358.clear()
	if item==null or not item.uses_modular_single_sword():
		return
	# Reuse the same base model and seed as the equipped modular sword.
	# Detached preview copy prevents session-only tester effects on loot.
	var natural: GhostItemInstance=item
	if OS.is_debug_build():
		natural=item.debug_preview_copy()
		natural.clear_debug_appearance_v329()
	floor_profile_v358=FLOOR_ART_V358.weapon_profile(natural.collector_appearance(),str(natural.definition.item_id))

func _prepare_ground_model_v359(item: GhostItemInstance) -> void:
	var model: Node2D=GROUND_MODEL_V359.new()
	if not model.configure(item, floor_icon == null):
		model.free()
		return
	ground_model_v359=model
	model.name="PhysicalGroundWeapon"
	# Scale the existing full-sized equipment geometry into world units.
	# Long silhouettes stay comparable to the player's held weapon.
	model.scale=Vector2(0.82,0.62)
	model.position=Vector2(0,-9)
	add_child(model)
