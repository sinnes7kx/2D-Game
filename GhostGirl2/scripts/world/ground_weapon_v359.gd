extends Node2D
## Detached physical weapon renderer. Internal model transforms stay local.
const ART=preload("res://scripts/modular_weapon_art_v178.gd")
const CONTRACT=preload("res://scripts/animation/weapon_render_contract.gd")
const MODELS=preload("res://scripts/weapon_models_v283.gd")
const BOW=preload("res://scripts/bow_dagger_forge_v238.gd")
const CROSSBOW=preload("res://scripts/crossbow_v236.gd")
const HEAVY=preload("res://scripts/heavy_weapon_art_v192.gd")
const SCYTHE=preload("res://scripts/scythe_art_v190.gd")
var base: String=""
var style: String=""
var profile: Dictionary={}
var second_profile: Dictionary={}
var look: Dictionary={}
var colors: Array[Color]=[]
var limbs: Array[Color]=[]
var strings: Array[Color]=[]
var pigment: Color=Color.WHITE
var surface: Color=Color.WHITE

func configure(item: GhostItemInstance, fallback: bool = false) -> bool:
	if item==null or item.definition==null or item.get_slot()!="sword":
		return false
	var natural: GhostItemInstance=item
	if OS.is_debug_build():
		natural=item.debug_preview_copy()
		natural.clear_debug_appearance_v329()
	base=str(natural.definition.item_id)
	style=natural.weapon_style()
	look=natural.collector_appearance()
	profile=ART.weapon_profile(look,base)
	second_profile=ART.weapon_profile(look,base,1)
	if profile.is_empty():
		return false
	if style=="blade" and not natural.uses_modular_single_sword() and not fallback:
		return false # Preserve authored legacy blade artwork.
	if style in ["rapier","axe"] and not MODELS.MODELS.has(base):
		if not fallback:
			return false
		style = "blade"
	if style not in ["blade","dagger","dual_sword","dual_dagger","spear","maul","halberd","scythe","twinblade","bow","crossbow","rapier","axe"]:
		return false
	pigment=natural.weapon_base_color()
	surface=natural.weapon_gradient_color()
	colors=natural.glow_gradient_colors()
	if style=="bow":
		limbs=natural.bow_limb_gradient_colors()
		strings=natural.bow_string_gradient_colors()
		if limbs.size()<2 or strings.size()<2:
			return false
	if style in ["dual_sword","dual_dagger"] and second_profile.is_empty():
		return false
	queue_redraw()
	return true

func _draw() -> void:
	if profile.is_empty():
		return
	var span: PackedVector2Array=PackedVector2Array([Vector2(-20,0),Vector2(42,0)])
	match style:
		"bow":
			BOW.draw_bow(self,PackedVector2Array([Vector2.ZERO,Vector2.UP]),base,profile,limbs,strings,0.0,0.0,0.0,false,look,0.0)
		"crossbow":
			CROSSBOW.draw_weapon(self,Vector2(-10,0),Vector2(42,0),profile,false,base,0.0,look,colors,0.0,0.0)
		"rapier","axe":
			MODELS.draw_melee(self,base,Vector2(-31,0),Vector2(45,0),pigment,0.0,colors,look,0.0,false,surface)
		"scythe":
			if base=="seraph_reaper_v292":
				MODELS.draw_melee(self,base,Vector2(-12,10),Vector2(60,10),pigment,0.0,colors,look,0.0,false,surface)
			else:
				SCYTHE.draw_scythe(self,Vector2(-14,8),Vector2(38,8),CONTRACT.heavy_profile(profile,look),look,colors,0.0,-1.0,false,0.0)
		"halberd","maul":
			HEAVY.draw_heavy(self,Vector2(-18,0),Vector2(37,0),CONTRACT.heavy_profile(profile,look),look,colors,0.0,style,base.contains("ashglass"),-1.0,false,base,0.0)
		"spear":
			CONTRACT.draw_polearm(self,PackedVector2Array([Vector2(-19,0),Vector2(45,0)]),base.contains("trident"),profile,0.0)
		"twinblade":
			var spans: Array[PackedVector2Array]=ART.twinblade_spans(Vector2.ZERO,Vector2(48,0))
			var width: float=ART.twinblade_width(base.contains("rose"))
			ART.draw_grip(self,spans[1][0],spans[0][0],3.0,profile,0.0)
			for segment in spans:
				ART.draw_blade(self,segment[0],segment[1],width,profile,0.0)
		"dual_sword","dual_dagger":
			var length: float=61.0 if style=="dual_sword" else 38.0
			for hand in range(2):
				var start: Vector2=Vector2(-length*0.36,-11.0+float(hand)*22.0)
				var end: Vector2=start+Vector2(length,(-1.0 if hand==0 else 1.0)*9.0)
				CONTRACT.draw_straight(self,CONTRACT.straight_geometry(style,PackedVector2Array([start,end]),hand),profile if hand==0 else second_profile,0.0)
		"dagger":
			CONTRACT.draw_straight(self,CONTRACT.straight_geometry("forge_dagger" if base in ["cinderveil_dirk_v238","reliquary_knife_v238","silkglass_dirk_v276"] else "dagger",PackedVector2Array([Vector2(-14,0),Vector2(30,0)])),profile,0.0)
		"blade":
			CONTRACT.draw_straight(self,CONTRACT.straight_geometry("blade", span, 0, base),profile,0.0)
