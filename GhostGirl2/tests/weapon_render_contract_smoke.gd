extends SceneTree
const RENDER = preload("res://scripts/animation/weapon_render_contract.gd")
const DIR = preload("res://scripts/direction_controller_v245.gd")
const DIAGONAL = preload("res://scripts/ghost_diagonal_art_v247.gd")
const FX = preload("res://scripts/fx_intensity_v1924.gd")
const ART = preload("res://scripts/modular_weapon_art_v178.gd")
const WAND = preload("res://scripts/wand_anchors_v216.gd")
const WAND_LIGHT=preload("res://scripts/animation/wand_held_light.gd")
const HEAVY_MATERIAL=preload("res://scripts/heavy_weapon_art_v192.gd")
const SCYTHE_MATERIAL=preload("res://scripts/scythe_art_v190.gd")
const BLUNT_MATERIAL=preload("res://scripts/blunt_weapon_family_v203.gd")
const AXE_MATERIAL=preload("res://scripts/weapon_models_v283.gd")
const CROSSBOW=preload("res://scripts/crossbow_v236.gd")

func _initialize() -> void:
	var trail = preload("res://scripts/animation/weapon_sweep_trail.gd")
	var scythe_profile: Dictionary = {"scythe_span":1.25,"scythe_curve":0.8,"width_scale":1.1}
	var cut_span := PackedVector2Array([Vector2(12,18),Vector2(82,-24)])
	for side in [-1.0,1.0]:
		var expected: PackedVector2Array = SCYTHE_MATERIAL.contours(cut_span[1],(cut_span[1]-cut_span[0]).normalized(),scythe_profile,side)[1]
		var edge: PackedVector2Array = trail.cutting_edge(cut_span,scythe_profile,side)
		assert(edge.size()==13 and edge==expected)
		assert(trail.edge_motion(edge,edge)==0.0)
		var changed: PackedVector2Array = trail.cutting_edge(PackedVector2Array([cut_span[0],cut_span[0]+(cut_span[1]-cut_span[0]).rotated(0.3)]),scythe_profile,side)
		assert(trail.edge_motion(edge,changed)>1.6)
	assert(trail.cutting_edge(PackedVector2Array(),scythe_profile,1.0).is_empty())
	assert(trail.edge_motion(PackedVector2Array(),PackedVector2Array())<0.0)
	assert(not trail.valid_span(PackedVector2Array([Vector2.ZERO,Vector2.INF])))
	assert(not trail.valid_span(PackedVector2Array([Vector2.ZERO,Vector2.ONE])))
	assert(trail.valid_span(cut_span) and trail.relative_motion(cut_span,cut_span)==0.0)
	assert(trail.edge_motion(PackedVector2Array([Vector2.INF]),PackedVector2Array([Vector2.ZERO]))<0.0)
	assert(trail.can_join(1.0/60.0,2.0,4.0))
	assert(not trail.can_join(0.10,2.0,4.0))
	assert(trail.can_join(0.10,2.0,4.0,trail.pose_join_gap(0.12,0.17)))
	assert(is_equal_approx(trail.pose_join_gap(0.50,0.17),0.17))
	assert(is_equal_approx(trail.pose_join_gap(0.02,0.17),trail.MAX_JOIN_GAP))
	assert(not trail.can_join(1.0/60.0,100.0,4.0))
	assert(not trail.can_join(1.0/60.0,2.0,100.0))
	assert(not trail.can_join(1.0/60.0,INF,0.0))
	# A long real tip sweep is valid even when it exceeds the former fixed cap.
	var long_before := PackedVector2Array([Vector2.ZERO,Vector2(100,0)])
	var long_after := PackedVector2Array([Vector2.ZERO,Vector2(0,100)])
	assert(trail.relative_motion(long_before,long_after)>90.0 and trail.can_join(1.0/60.0,0.0,0.0))
	# Real tip direction, not weapon-class name, controls each ribbon width.
	var axial := PackedVector2Array([Vector2(12,0),Vector2(112,0)])
	var sideways := PackedVector2Array([Vector2(0,12),Vector2(100,12)])
	var retracted := PackedVector2Array([Vector2(-12,0),Vector2(88,0)])
	var axial_shape: Vector2=trail.motion_shape(long_before,axial)
	var lateral_shape: Vector2=trail.motion_shape(long_before,sideways)
	assert(axial_shape.is_equal_approx(Vector2(0,1)))
	assert(lateral_shape.is_equal_approx(Vector2(1,0)))
	assert(trail.motion_shape(long_before,retracted).is_equal_approx(Vector2(0,-1)))
	assert(trail.motion_shape(long_before,long_before)==Vector2.ZERO)
	assert(trail.segment_width(axial_shape,0.6)<trail.segment_width(lateral_shape,0.6))
	assert(is_equal_approx(trail.segment_width(lateral_shape,0.6),0.6))
	assert(trail.is_thrust("attack_spear_heavy_pierce_front") and not trail.is_thrust("attack_scythe_light_front"))
	var profiles = preload("res://scripts/animation/heavy_attack_profiles.gd")
	var curves: Array = []
	for style in ["axe","maul","scythe","halberd"]:
		for heavy in [false,true]:
			var curve: Array[float] = profiles.angles(style,heavy)
			assert(curve.size()==8 and not curves.has(curve))
			curves.append(curve)
	assert(profiles.family("attack_ashglass_maul_heavy_front")=="maul")
	assert(profiles.family("attack_seraph_scythe_heavy_front").is_empty())
	var fixture_span := PackedVector2Array([Vector2.ZERO,Vector2.RIGHT*68.0])
	assert(profiles.apply(null,"attack_axe_heavy_front",4,fixture_span)==fixture_span)
	var shared_curves = preload("res://scripts/animation/heavy_attack_curves.gd")
	for face in ["front","front_left","front_right"]:
		for style in ["axe","maul","scythe","halberd","ashglass_maul"]:
			assert(shared_curves.southern_heavy("attack_"+style+"_heavy_"+face))
		assert(shared_curves.southern_air_sword("attack_sword_modular_heavy_air_"+face))
	assert(not shared_curves.forward_arc("attack_axe_heavy_back_right"))
	assert(not shared_curves.forward_arc("attack_axe_light_front"))
	assert(not shared_curves.forward_arc("attack_seraph_scythe_heavy_front"))
	for style in ["axe","maul","scythe","halberd","blade"]:
		var hit: float = 0.46
		assert(shared_curves.swing_angle(style,0.20,hit)>shared_curves.swing_angle(style,0.12,hit))
		assert(is_zero_approx(shared_curves.swing_angle(style,hit,hit)))
		assert(shared_curves.swing_angle(style,hit+0.10,hit)>0.0)
		assert(shared_curves.swing_blend(0.0)==0.0 and shared_curves.swing_blend(1.0)==0.0)
	for face in DIAGONAL.DIRECTIONS:
		for style in ["axe","maul","scythe","halberd","ashglass_maul"]:
			for action in ["light","heavy"]:
				var clip: String = "attack_"+style+"_"+action+"_"+face
				assert(DIAGONAL.is_modular_combat_v294(clip))
				assert(shared_curves.diagonal_angles(clip)==profiles.angles("maul" if style=="ashglass_maul" else style,action=="heavy"))
				assert(shared_curves.diagonal_angles("attack_"+style+"_"+action+"_air_"+face).is_empty())
				for frame in range(8):
					var wrist: Vector2 = DIAGONAL.wrist(clip,frame)
					var span: PackedVector2Array = AXE_MATERIAL.diagonal_attack_span(clip,frame) if style=="axe" else DIAGONAL.heavy_attack_span(clip,frame,86.0)
					if wrist==Vector2.INF:
						assert(span.is_empty())
					else:
						assert(span.size()==2 and span[0]==wrist)
						assert(is_equal_approx(span[0].distance_to(span[1]),68.0 if style=="axe" else 86.0))
						if not DIAGONAL.has_guided_pose(clip):
							var angle: float = shared_curves.diagonal_angles(clip)[frame]*(-1.0 if face.ends_with("left") else 1.0)
							assert((span[1]-span[0]).normalized().is_equal_approx(DIAGONAL.heading_v294(face).rotated(angle)))
	assert(shared_curves.diagonal_angles("attack_seraph_scythe_heavy_front_right").is_empty())
	assert(shared_curves.diagonal_angles("attack_rapier_pierce_front_right").is_empty())
	var sword_span := PackedVector2Array([Vector2(12, 8), Vector2(84, 34)])
	var signatures: Dictionary = {}
	for base in RENDER.SINGLE_SWORDS:
		var data := load("res://items/" + base + ".tres") as GhostItemData
		var item := GhostItemGenerator.create(data, 13531, "rare")
		var before := item.cosmetic_snapshot()
		var stats := item.all_stats()
		var finish := ART.weapon_profile(item.collector_appearance(), base)
		var geometry := RENDER.straight_geometry("blade", sword_span, 0, base)
		var guard: Vector2 = geometry["guard"]
		var blades := RENDER.edge_paths(geometry, finish)
		assert(guard.x > 0.0 and blades[0][-1] == sword_span[1] and blades[1][-1] == sword_span[1])
		signatures[Vector3(geometry["width"], guard.x, guard.y)] = true
		assert(item.cosmetic_snapshot() == before and item.all_stats() == stats)
	assert(signatures.size() == RENDER.SINGLE_SWORDS.size())
	assert(RENDER.straight_geometry("blade", sword_span)["guard"] == Vector2.ZERO)
	var profile: Dictionary = {"width_scale":1.0,"shape":0,"shoulder":1.0,"taper":1.0}
	for texture in [ART.BRUSHED_ART,ART.DAMASCUS_ART,ART.LEATHER_ART,ART.WOOD_ART]:
		assert(texture.get_size()==Vector2(192,64))
	assert(ART.blade_material({"surface_mode":0})==ART.BRUSHED_ART)
	assert(ART.blade_material({"surface_mode":1})==ART.DAMASCUS_ART)
	assert(ART.blade_material({"surface_mode":6})==ART.BRUSHED_ART)
	assert(ART.CHROME_ART.get_size()==Vector2(192,64))
	var shaft_start: Vector2=Vector2(-20,5)
	var shaft_end: Vector2=Vector2(50,-34)
	assert(ART.chrome_shaft_patch(shaft_start,shaft_end,4.0,{},0.0).is_empty())
	assert(ART.chrome_shaft_patch(shaft_start,shaft_start,4.0,{"chrome":true},0.0).is_empty())
	var shaft_a: Dictionary=ART.chrome_shaft_patch(shaft_start,shaft_end,4.0,{"chrome":true},0.0)
	var shaft_b: Dictionary=ART.chrome_shaft_patch(shaft_start,shaft_end,4.0,{"chrome":true},1.0)
	assert(shaft_a["points"]==ART.shaft_material_patch(shaft_start,shaft_end,4.0)["points"])
	assert(shaft_a["points"]==shaft_b["points"] and shaft_a["uv"]!=shaft_b["uv"])
	for uv in shaft_b["uv"]:
		assert(uv.x>=0.0 and uv.x<=1.0 and uv.y>=0.0 and uv.y<=1.0)
	var chrome_base: GhostItemData=load("res://items/vesper_arming_sword_v235.tres") as GhostItemData
	var chrome_seed: int=-1
	for seed in range(200000):
		if GhostItemInstance.chrome_ticket("%s:%d"%[chrome_base.item_id,seed])==0:
			chrome_seed=seed
			break
	assert(chrome_seed>=0)
	var chrome_item: GhostItemInstance=GhostItemGenerator.create(chrome_base,chrome_seed,"rare")
	assert(chrome_item.has_chrome())
	var chrome_stats: Dictionary=chrome_item.all_stats()
	var chrome_look: Dictionary=chrome_item.cosmetic_snapshot()
	var chrome_profile: Dictionary=ART.weapon_profile(chrome_item.collector_appearance(),str(chrome_base.item_id))
	assert(bool(chrome_profile.get("chrome",false)))
	var chrome_key: String=chrome_item.presentation_key()
	assert(chrome_item.all_stats()==chrome_stats and chrome_item.cosmetic_snapshot()==chrome_look)
	var chrome_inv: Node=preload("res://scripts/inventory.gd").new()
	var chrome_record: Dictionary=chrome_inv.call("_serialize_item",chrome_item,Vector2i.ZERO)
	var chrome_restored: GhostItemInstance=chrome_inv.call("_deserialize_item",chrome_record)
	assert(chrome_restored.has_chrome() and chrome_restored.all_stats()==chrome_stats)
	chrome_record.erase("chrome_v1")
	var chrome_legacy: GhostItemInstance=chrome_inv.call("_deserialize_item",chrome_record)
	assert(not chrome_legacy.has_chrome() and chrome_legacy.all_stats()==chrome_stats)
	var before_preview: Dictionary=chrome_inv.call("_serialize_item",chrome_legacy,Vector2i.ZERO)
	var snapshot_before: Dictionary=chrome_legacy.cosmetic_snapshot()
	var key_before: String=chrome_legacy.presentation_key()
	if OS.is_debug_build():
		assert(chrome_legacy.set_debug_chrome_preview(true))
		assert(chrome_legacy.visual_chrome() and not chrome_legacy.has_chrome())
		assert(chrome_legacy.presentation_key()!=key_before)
		assert(bool(chrome_legacy.collector_appearance().get("chrome",false)))
		assert(chrome_inv.call("_serialize_item",chrome_legacy,Vector2i.ZERO)==before_preview)
		assert(chrome_legacy.cosmetic_snapshot()==snapshot_before and chrome_legacy.all_stats()==chrome_stats)
		assert(not chrome_inv.call("_deserialize_item",before_preview).visual_chrome())
		chrome_legacy.set_debug_palette_preview("")
		assert(not chrome_legacy.visual_chrome())
		var rapier_base: GhostItemData=load("res://items/nightglass_rapier_v286.tres") as GhostItemData
		var rapier: GhostItemInstance=GhostItemGenerator.create(rapier_base,19222,"unique")
		assert(not rapier.has_chrome())
		if rapier.supports_chrome_preview():
			assert(rapier.set_debug_chrome_preview(true) and rapier.visual_chrome())
			assert(not rapier.has_chrome() and bool(rapier.collector_appearance().get("chrome",false)))
			var models=preload("res://scripts/weapon_models_v283.gd")
			assert(models.rapier_chrome_outline("nightglass_rapier_v286").size()==3)
			assert(not Geometry2D.triangulate_polygon(models.rapier_chrome_outline("nightglass_rapier_v286")).is_empty())
			rapier.set_debug_palette_preview("")
			assert(not rapier.visual_chrome())
	else:
		assert(not chrome_legacy.set_debug_chrome_preview(true))
	chrome_item.chrome_v1=false
	assert(chrome_item.presentation_key()!=chrome_key and chrome_item.all_stats()==chrome_stats)
	chrome_item.chrome_v1=true
	chrome_item.apply_appearance_snapshot(chrome_look)
	assert(chrome_item.has_chrome() and chrome_item.all_stats()==chrome_stats)
	# New families must retain a real birth finish, never acquire it on load.
	var heavy_chrome_paths: Array[String]=[
		"res://items/lunar_vigil_halberd.tres",
		"res://items/gravebell_maul_v170.tres",
		"res://items/v203_nightchain_flail.tres",
		"res://items/rose_reaper_scythe.tres",
		"res://items/briar_hatchet_v283.tres"]
	for path in heavy_chrome_paths:
		var base: GhostItemData=load(path) as GhostItemData
		assert(base!=null)
		var winning_seed: int=-1
		for seed in range(200000):
			if GhostItemInstance.chrome_ticket("%s:%d"%[base.item_id,seed])==0:
				winning_seed=seed
				break
		assert(winning_seed>=0)
		var found: GhostItemInstance=GhostItemGenerator.create(base,winning_seed,"rare")
		assert(found.has_chrome())
		var found_stats: Dictionary=found.all_stats()
		var look: Dictionary=found.collector_appearance()
		var p: Dictionary=RENDER.heavy_profile(ART.weapon_profile(look,str(base.item_id)),look)
		assert(bool(p.get("chrome",false)))
		var saved: Dictionary=chrome_inv.call("_serialize_item",found,Vector2i.ZERO)
		var reloaded: GhostItemInstance=chrome_inv.call("_deserialize_item",saved)
		assert(reloaded.has_chrome() and reloaded.all_stats()==found_stats)
		saved.erase("chrome_v1")
		var legacy: GhostItemInstance=chrome_inv.call("_deserialize_item",saved)
		assert(not legacy.has_chrome() and legacy.all_stats()==found_stats)
	var seraph: GhostItemData=load("res://items/seraph_reaper_v292.tres") as GhostItemData
	assert(seraph!=null)
	var baked: GhostItemInstance=GhostItemGenerator.create(seraph,1234,"unique")
	assert(not baked.chrome_eligible() and not baked.has_chrome())
	chrome_inv.free()
	var coords: PackedVector2Array=PackedVector2Array([Vector2.ZERO,Vector2.ONE])
	assert(ART.chrome_uv(coords,0.0)!=ART.chrome_uv(coords,1.0))
	for sample_phase in [0.0,1.0,2.0,100.0]:
		for coord in ART.chrome_uv(coords,sample_phase):
			assert(coord.x>=0.0 and coord.x<=1.0 and coord.y>=0.0 and coord.y<=1.0)
	var material_origin: Vector2=Vector2(12,-7)
	for shape in range(5):
		for index in range(8):
			var heading: Vector2=DIR.heading(index)
			var tip: Vector2=material_origin+heading*60.0
			var shape_profile: Dictionary={"shape":shape,"width_scale":1.0,"shoulder":1.0,"taper":1.0}
			var left: PackedVector2Array=ART.edge_points(material_origin,tip,4.0,shape_profile,-1.0)
			var right: PackedVector2Array=ART.edge_points(material_origin,tip,4.0,shape_profile,1.0)
			for segment in range(3):
				var patch: Dictionary=ART.material_patch(left,right,segment)
				var points: PackedVector2Array=patch["points"]
				var uv: PackedVector2Array=patch["uv"]
				assert(points.size()==(3 if segment==2 else 4) and uv.size()==points.size())
				assert(points[0]==left[segment] and points[1]==left[segment+1])
				assert(points[-1]==right[segment])
				for coord in uv:
					assert(coord.x>=0.0 and coord.x<=1.0 and coord.y>=0.0 and coord.y<=1.0)
			var shaft: Dictionary=ART.shaft_material_patch(material_origin,tip,4.0)
			var corners: PackedVector2Array=shaft["points"]
			assert(corners[0].lerp(corners[3],0.5).is_equal_approx(material_origin))
			assert(corners[1].lerp(corners[2],0.5).is_equal_approx(tip))
			assert(is_equal_approx(corners[0].distance_to(corners[3]),4.0))
	assert(ART.material_patch(PackedVector2Array(),PackedVector2Array(),0).is_empty())
	assert(ART.shaft_material_patch(Vector2.ZERO,Vector2.ZERO,4.0).is_empty())
	for index in range(8):
		var heading: Vector2=DIR.heading(index)
		for scale_value in [0.8,1.0,1.2]:
			var p: Dictionary={"heavy_head_span":scale_value,"heavy_head_flare":scale_value,"scythe_span":scale_value,"scythe_curve":0.7,"width_scale":scale_value}
			var outlines: Array[PackedVector2Array]=[HEAVY_MATERIAL.halberd_outline(material_origin,heading,p,-1.0),HEAVY_MATERIAL.halberd_outline(material_origin,heading,p,1.0),HEAVY_MATERIAL.maul_outline(material_origin,heading,p,false),HEAVY_MATERIAL.maul_outline(material_origin,heading,p,true)]
			for kind in ["mace","morningstar","flail"]:
				outlines.append(BLUNT_MATERIAL.head_outline(material_origin,heading,kind))
			for outline in outlines:
				var uv: PackedVector2Array=ART.head_material_uv(outline,heading)
				assert(uv.size()==outline.size())
				for reflected in ART.chrome_uv(uv,2.0):
					assert(Rect2(0,0,1.001,1.001).has_point(reflected))
				for coord in uv:
					assert(Rect2(0,0,1.001,1.001).has_point(coord))
				var shifted: PackedVector2Array=outline.duplicate()
				for i in range(shifted.size()):
					shifted[i]+=Vector2(45,-25)
				var shifted_uv: PackedVector2Array=ART.head_material_uv(shifted,heading)
				for i in range(uv.size()):
					assert(uv[i].is_equal_approx(shifted_uv[i]))
			for side in [-1.0,1.0]:
				var edges: Array[PackedVector2Array]=SCYTHE_MATERIAL.contours(material_origin,heading,p,side)
				var patch: Dictionary=ART.crescent_material_patch(edges[0],edges[1])
				var points: PackedVector2Array=patch["points"]
				var uv: PackedVector2Array=patch["uv"]
				assert(points.size()==25 and uv.size()==25)
				var reflected: PackedVector2Array=ART.chrome_uv(uv,2.0)
				assert(reflected.size()==points.size() and reflected[12].y==0.5)
				for coord in reflected:
					assert(Rect2(0,0,1.001,1.001).has_point(coord))
				assert(points[12]==edges[0][-1] and uv[12]==Vector2(1.0,0.5))
				assert(points[0]==edges[0][0] and points[-1]==edges[1][0])
				assert(not Geometry2D.triangulate_polygon(points).is_empty())
	for id in ["briar_hatchet_v283","gravecleaver_axe_v283","gallows_greataxe_v283","rosehook_bearded_axe_v286","ossuary_poleaxe_v286"]:
		var edge: PackedVector2Array=AXE_MATERIAL.axe_edge(id)
		assert(edge.size()>=4 and ART.head_material_uv(edge,Vector2.RIGHT).size()==edge.size())
	assert(ART.head_material_uv(PackedVector2Array(),Vector2.RIGHT).is_empty())
	assert(ART.crescent_material_patch(PackedVector2Array(),PackedVector2Array()).is_empty())
	var expected: Dictionary = {"blade":[10.0,4.2,0.0],"dagger":[16.2,3.2,0.0],"forge_dagger":[8.0,2.8,0.0],"dual_sword":[15.0,6.6,2.0],"dual_dagger":[12.0,3.1,0.0]}
	for style in expected:
		var preview: PackedVector2Array=RENDER.preview_span(style)
		var values: Array=expected[style]
		for i in range(8):
			var heading: Vector2=DIR.heading(i)
			var origin: Vector2=Vector2(12,-7)
			var span: PackedVector2Array=PackedVector2Array([origin,origin+heading*preview[0].distance_to(preview[1])])
			var geo: Dictionary=RENDER.straight_geometry(style,span,0)
			assert((geo["root"] as Vector2).is_equal_approx(origin+heading*float(values[0])))
			assert((geo["tip"] as Vector2).is_equal_approx(span[1]+heading*float(values[2])))
			assert(is_equal_approx(float(geo["width"]),float(values[1])))
			var edges: Array[PackedVector2Array]=RENDER.edge_paths(geo,profile)
			assert(edges.size()==2)
			for edge in edges:
				assert(edge.size()==4 and edge[-1].is_equal_approx(geo["tip"]))
				assert((edge[0]-origin).dot(heading)>0.0)
		var missing: Dictionary=RENDER.straight_geometry(style,PackedVector2Array())
		assert(missing.is_empty() and RENDER.edge_paths(missing,profile).is_empty())
	for face in DIAGONAL.DIRECTIONS:
		var clip: String="dual_sword_idle_"+face
		for hand in range(2):
			assert(RENDER.paired_layer(clip,hand)==(6 if hand==DIAGONAL.near_hand(clip) else -2))
	var visible: PackedVector2Array=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT*54])
	assert(RENDER.first_visible([PackedVector2Array(),visible])==visible)
	assert(RENDER.first_visible([PackedVector2Array(),PackedVector2Array()]).is_empty())
	assert(RENDER.paired_spans(null,"dual_dagger","",0).is_empty())
	for i in range(8):
		var heading: Vector2=DIR.heading(i)
		var grip: Vector2=Vector2(12,-7)
		var tip: Vector2=grip+heading*80.0
		var span: PackedVector2Array=PackedVector2Array([grip,tip])
		var spear: Array=RENDER.polearm_heads(span,false)
		var trident: Array=RENDER.polearm_heads(span,true)
		assert(spear.size()==1 and trident.size()==3)
		assert((spear[0]["root"] as Vector2).is_equal_approx(tip-heading*24.0))
		assert((trident[2]["root"] as Vector2).is_equal_approx(tip-heading*25.0))
		assert((trident[2]["tip"] as Vector2).is_equal_approx(tip))
		for prong in trident:
			assert(RENDER.edge_paths(prong,profile).size()==2)
		assert(((trident[0]["tip"] as Vector2)+(trident[1]["tip"] as Vector2)).is_equal_approx((tip-heading*2.0)*2.0))
	assert(RENDER.polearm_heads(PackedVector2Array(),true).is_empty())
	for seed in [-4,-1,0,1,2,3,2001]:
		var texture: AtlasTexture=WAND.preview_texture(seed)
		assert(texture!=null and texture.atlas==WAND.POSE_ATLASES[WAND.atlas_index(seed)])
		assert(texture.region.size==WAND.CELL)
	var wand: GhostItemInstance=GhostItemGenerator.create(load("res://items/briar_wand.tres") as GhostItemData,192301,"rare")
	var wand_stats: Dictionary=wand.all_stats()
	var wand_snapshot: Dictionary=wand.cosmetic_snapshot()
	assert(WAND.preview_texture(wand.visual_seed())!=null)
	assert(wand.all_stats()==wand_stats and wand.cosmetic_snapshot()==wand_snapshot)
	var bow: GhostItemInstance=GhostItemGenerator.create(load("res://items/thornrose_bow.tres") as GhostItemData,192301,"rare")
	var stats: Dictionary=bow.all_stats()
	var initial: float=FX.intensity
	FX.set_intensity(1.0)
	# Explicit synthetic effects: old manual settings no longer grant light.
	bow.special_effect_v303=1
	wand.special_effect_v303=1
	bow.glow_level_override=5
	for mode in [-1,0,1,2,3]:
		bow.bow_glow_mode_override=mode
		var light: Vector3=RENDER.bow_light(bow)
		assert(is_equal_approx(light.x,0.0 if mode==0 else 0.70))
		assert(is_equal_approx(light.y,0.70 if mode in [-1,2,3] else 0.0))
		assert(light.z==(1.0 if mode==3 else 0.0))
		assert(RENDER.bow_light(bow,false)==Vector3.ZERO)
		var snapshot: Dictionary=bow.cosmetic_snapshot()
		RENDER.bow_light(bow)
		assert(bow.cosmetic_snapshot()==snapshot and bow.all_stats()==stats)
	bow.glow_level_override=0
	assert(is_equal_approx(RENDER.bow_light(bow).x,0.70))
	bow.glow_level_override=5
	FX.set_intensity(0.0)
	assert(RENDER.bow_light(bow)==Vector3.ZERO)
	FX.set_intensity(1.0)
	bow.glow_level_override=0
	assert(is_equal_approx(RENDER.melee_model_glow(bow),0.70))
	FX.set_intensity(0.5)
	assert(is_equal_approx(RENDER.melee_model_glow(bow),0.70))
	assert(is_equal_approx(RENDER.bow_light(bow).x,0.70))
	assert(is_equal_approx(RENDER.bow_light(bow).y,0.70))
	assert(is_equal_approx(CROSSBOW.model_glow({"special_effect":1},0.70),0.70))
	assert(is_equal_approx(FX.alpha(0.70),0.35))
	assert(CROSSBOW.model_glow({},0.70)==0.0)
	assert(CROSSBOW.model_glow({"special_effect":1},0.0)==0.0)
	FX.set_intensity(0.0)
	assert(RENDER.melee_model_glow(bow)==0.0)
	assert(RENDER.bow_light(bow)==Vector3.ZERO)
	assert(CROSSBOW.model_glow({"special_effect":1},0.70)==0.0)
	FX.set_intensity(1.0)
	assert(RENDER.melee_model_glow(bow,false)==0.0)
	var ordinary_model: GhostItemInstance=GhostItemGenerator.create(load("res://items/briar_hatchet_v283.tres") as GhostItemData,192301,"rare")
	ordinary_model.special_effect_v303=0
	ordinary_model.glow_level_override=7
	assert(RENDER.melee_model_glow(ordinary_model)==0.0)
	ordinary_model.special_effect_v303=1
	assert(is_equal_approx(RENDER.melee_model_glow(ordinary_model),0.70))
	var light_node: Node2D=WAND_LIGHT.new()
	root.add_child(light_node)
	wand.glow_level_override=4
	light_node.call("set_pose",wand,visible,false,0.1)
	assert(light_node.visible and is_equal_approx(float(light_node.get("strength")),0.70))
	# Changing a purchased skin on the same instance must invalidate held
	# light, including when its ordinary seed and signature do not change.
	wand.special_effect_v303=0
	wand.rainbow_skin=false
	light_node.call("set_pose",wand,visible,false,0.1)
	var before_key: String=wand.presentation_key()
	var before_stats: Dictionary=wand.all_stats()
	wand.rainbow_skin=true
	assert(wand.presentation_key()!=before_key)
	light_node.call("set_pose",wand,visible,false,0.1)
	assert(light_node.get("palette")==wand.glow_gradient_colors())
	assert(bool(light_node.get("look").get("rainbow",false)))
	assert(wand.all_stats()==before_stats)
	var rainbow_key: String=wand.presentation_key()
	wand.collector_favorite=not wand.collector_favorite
	assert(wand.presentation_key()==rainbow_key)
	wand.debug_forge_guard=3
	assert(wand.presentation_key()!=rainbow_key)
	wand.debug_forge_guard=-1
	wand.glow_level_override=0
	light_node.call("set_pose",wand,visible,false,0.1)
	assert(light_node.visible)
	FX.set_intensity(0.0)
	light_node.call("set_pose",wand,visible,false,0.1)
	assert(not light_node.visible)
	FX.set_intensity(1.0)
	light_node.call("set_pose",wand,visible,false,0.1)
	assert(light_node.visible)
	light_node.free()
	# Live Lens follows same-instance appearance edits without a clock reset.
	var lens: Node2D=preload("res://scripts/collector_lens_model_v179.gd").new()
	root.add_child(lens)
	wand.rainbow_skin=false
	lens.call("set_item",wand)
	lens.set("elapsed",1.25)
	wand.rainbow_skin=true
	lens.call("_process",0.0)
	assert(lens.get("gradients")==wand.glow_gradient_colors())
	assert(is_equal_approx(float(lens.get("elapsed")),1.25))
	assert(wand.all_stats()==before_stats)
	# Both rebuilt legacy and established forge bows use the same physical renderer.
	bow.glow_level_override=5
	lens.call("set_item",bow)
	lens.call("_process",0.0)
	var painted_glow: Sprite2D=lens.get("bow_body_glow") as Sprite2D
	assert(bow.uses_forge_bow() and bool(lens.call("is_modular")))
	assert(not is_instance_valid(painted_glow) or not painted_glow.visible)
	var forged: GhostItemInstance=GhostItemGenerator.create(load("res://items/frostveil_bow_v277.tres") as GhostItemData,192302,"rare")
	assert(forged.uses_forge_bow())
	lens.call("set_item",forged)
	lens.call("_process",0.0)
	assert(bool(lens.call("is_modular")))
	assert(not is_instance_valid(painted_glow) or not painted_glow.visible)
	lens.call("set_item",bow)
	FX.set_intensity(0.0)
	assert(RENDER.bow_light(bow)==Vector3.ZERO)
	FX.set_intensity(1.0)
	assert(not is_instance_valid(painted_glow) or not painted_glow.visible)
	lens.call("set_item",null)
	assert(not is_instance_valid(painted_glow) or not painted_glow.visible)
	lens.free()
	bow.glow_level_override=0
	# Rehaul preserves stat seed, suppresses ordinary hue motion, and saves purchased skin separately.
	var palette_fx = preload("res://scripts/anomalous_steel_fx_v180.gd")
	# Unevenly spaced points must not change travel speed. A closed outline
	# has a usable tangent on every non-degenerate part of the weapon rim.
	var uneven: PackedVector2Array=PackedVector2Array([Vector2.ZERO,Vector2(2,0),Vector2(20,0)])
	assert(is_equal_approx(palette_fx.path_length(uneven),20.0))
	assert(palette_fx.point_on_path(uneven,0.5).is_equal_approx(Vector2(10,0)))
	var closed: PackedVector2Array=PackedVector2Array([Vector2.ZERO,Vector2(20,0),Vector2(20,10),Vector2(0,10),Vector2.ZERO])
	assert(is_equal_approx(palette_fx.path_length(closed),60.0))
	assert(palette_fx.point_on_path(closed,0.25).is_equal_approx(Vector2(15,0)))
	assert(palette_fx.path_tangent(closed,0.25).is_equal_approx(Vector2.RIGHT))
	assert(palette_fx.path_tangent(closed,0.4).is_equal_approx(Vector2.DOWN))
	assert(palette_fx.path_tangent(closed,0.65).is_equal_approx(Vector2.LEFT))
	assert(palette_fx.path_tangent(closed,0.9).is_equal_approx(Vector2.UP))
	assert(palette_fx.point_on_path(closed,1.0)==Vector2.ZERO)
	var repeated: PackedVector2Array=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.RIGHT*4])
	assert(palette_fx.path_tangent(repeated,0.0)==Vector2.RIGHT)
	assert(palette_fx.path_tangent(PackedVector2Array([Vector2.ZERO,Vector2.ZERO]),0.5)==Vector2.ZERO)
	var colors: Array[Color] = [Color.RED, Color.GREEN, Color.BLUE]
	var regular: Dictionary = {"color_mode": 6, "material": 6, "particle_tier": 6, "signature": 0}
	assert(palette_fx.color_at(colors,regular,0.35,0.0)==palette_fx.color_at(colors,regular,0.35,4.0))
	var prism: Dictionary = {"prism": true, "palette_speed": 0.2}
	assert(palette_fx.color_at(colors,prism,0.35,0.0)!=palette_fx.color_at(colors,prism,0.35,1.0))
	bow.special_effect_v303 = 0 # Explicit ordinary-item fixture, independent of drop odds.
	bow.rainbow_skin = true
	assert(bow.glow_gradient_colors().size()==6 and bool(bow.collector_appearance()["prism"]))
	assert(bow.all_stats()==stats)
	var inv: Node = preload("res://scripts/inventory.gd").new()
	var record: Dictionary = inv.call("_serialize_item",bow,Vector2i.ZERO)
	var restored: GhostItemInstance = inv.call("_deserialize_item",record)
	assert(restored.rainbow_skin and restored.glow_gradient_colors()==bow.glow_gradient_colors())
	assert(restored.all_stats()==bow.all_stats())
	record.erase("rainbow_skin")
	var legacy: GhostItemInstance = inv.call("_deserialize_item",record)
	assert(not legacy.rainbow_skin)
	inv.free()
	FX.set_intensity(initial)
	print("Weapon render contract: straight and polearm geometry, wand atlas identity, 8 headings and glow inputs PASS")
	quit(0)
