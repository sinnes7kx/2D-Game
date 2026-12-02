extends RefCounted
## Purely visual seeded wearable profile, independent of loot/stat RNG.
const RNG=preload("res://scripts/cosmetic_rng_v152.gd")
const ROLL=preload("res://scripts/collector_appearance_v177.gd")
const FX=preload("res://scripts/fx_intensity_v1924.gd")
static var cache: Dictionary={}
static func profile(item: GhostItemInstance) -> Dictionary:
	if item==null or item.is_broken():
		return {}
	var key: String=item.presentation_key()
	if cache.has(key):
		return cache[key]
	var tier: int=item.prestige_appearance_tier(ROLL.tier_for_ticket(ROLL.ticket(item.cosmetic_uid,item.visual_seed(),"wearable-tier-v357:"+item.get_slot())))
	var category: int=item.visual_effect_category()
	var palette: Array[Color]=RNG.gradient_for_channel(item.cosmetic_uid,item.visual_seed(),"wearable-glow-v357:"+item.get_slot(),item.gradient_version)
	if item.has_special_effect() or item.has_debug_palette_preview():
		palette=item.glow_gradient_colors()
	if OS.is_debug_build() and item.debug_collector_tier>=0:
		tier=item.debug_collector_tier
	var motif: int=ROLL.ticket(item.cosmetic_uid,item.visual_seed(),"wearable-motif-v357")%8
	if category>0:
		motif=category-1
	if OS.is_debug_build() and item.debug_glow_motif>=0:
		motif=item.debug_glow_motif
	var result: Dictionary={"tier":tier,"category":category,"motif":motif,"palette":palette,"phase":float(ROLL.ticket(item.cosmetic_uid,item.visual_seed(),"wearable-phase-v357"))/10000.0*TAU}
	if cache.size()>=128:
		cache.clear()
	cache[key]=result
	return result

static func active(look: Dictionary) -> bool:
	return FX.intensity>0.0 and not look.is_empty() and (int(look.get("tier",0))>=2 or int(look.get("category",0))>0)

static func draw_cluster(canvas: CanvasItem,center: Vector2,radius: Vector2,clock: float,look: Dictionary,unit: float=1.0) -> void:
	if not active(look):
		return
	var tier: int=int(look["tier"])
	var palette: Array=look["palette"]
	var count: int=3+mini(tier,6)
	var motif: int=int(look["motif"])
	var phase: float=float(look["phase"])
	for i in range(count):
		var t: float=clock*(0.48+float(i%3)*0.10)+phase+float(i)*TAU/float(count)
		var p: Vector2=center+Vector2(cos(t)*radius.x,sin(t*1.23)*radius.y)
		var ink: Color=RNG.sample_palette(palette,float(i)/float(maxi(1,count-1))).lerp(Color.WHITE,0.30)
		ink.a=FX.alpha((0.55+0.35*sin(t*2.0))*(0.85 if tier>=6 else 0.52))
		canvas.draw_circle(p,3.8*unit,Color(ink.r,ink.g,ink.b,ink.a*0.16))
		canvas.draw_circle(p,1.35*unit,ink)
		if motif in [2,6]:
			canvas.draw_line(p-Vector2(2.4,0)*unit,p+Vector2(2.4,0)*unit,ink,0.8*unit,true)
			canvas.draw_line(p-Vector2(0,2.4)*unit,p+Vector2(0,2.4)*unit,ink,0.8*unit,true)
		elif motif==5:
			canvas.draw_arc(p,2.6*unit,t,t+PI,8,ink,0.85*unit,true)
