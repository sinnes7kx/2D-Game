extends RefCounted
## Physical attachment and rendering parameters shared by world rigs and Lens.
## A missing/occluded span is empty, never fabricated from the opposite hand.
const ART = preload("res://scripts/modular_weapon_art_v178.gd")
const LIGHT = preload("res://scripts/anomalous_steel_fx_v180.gd")
const CHOICES = preload("res://scripts/visual_choices_v216.gd")
const FX = preload("res://scripts/fx_intensity_v1924.gd")
const DIAGONAL = preload("res://scripts/ghost_diagonal_art_v247.gd")

# Physical crossguard dimensions are authored per base. Material and seed
# accents still come from the equipped item's existing appearance.
const SINGLE_SWORDS := {
	"vesper_arming_sword_v235": Vector3(4.7, 11.0, 0.0),
	"thornveil_sabre_v235": Vector3(3.7, 9.0, 6.0),
	"ossuary_falchion_v235": Vector3(6.6, 8.0, -3.0),
	"penitent_longsword": Vector3(5.2, 14.0, -7.0),
}

static func equipped(body: AnimatedSprite2D) -> GhostItemInstance:
	if not is_instance_valid(body):
		return null
	var player: Node = body.get_parent()
	var world: Node = player.get("world") as Node if player!=null else null
	var inventory: Node = world.get("inventory") as Node if world!=null else null
	return inventory.get_equipped("sword") if inventory!=null else null

static func paired_layer(clip: String,hand: int) -> int:
	if not DIAGONAL.diagonal_name(clip).is_empty():
		return 6 if hand==DIAGONAL.near_hand(clip) else -2
	var back: bool = clip.ends_with("back")
	var left: bool = clip.ends_with("left")
	var right: bool = clip.ends_with("right")
	return -2 if back or (left and hand==1) or (right and hand==0) else 6

static func paired_spans(body: AnimatedSprite2D,style: String,clip: String,frame: int) -> Array:
	if not is_instance_valid(body):
		return []
	var name: String = "DualSwordsV174" if style=="dual_sword" else "DualDaggersV173"
	var rig: Node = body.get_node_or_null(name)
	return rig.call("get_blade_spans",clip,frame) if rig!=null and rig.has_method("get_blade_spans") else []

static func first_visible(spans: Array) -> PackedVector2Array:
	for span in spans:
		if span is PackedVector2Array and span.size()==2:
			return span
	return PackedVector2Array()

static func single_span(body: AnimatedSprite2D,clip: String,frame: int) -> PackedVector2Array:
	if not is_instance_valid(body):
		return PackedVector2Array()
	var rig: Node = body.get_node_or_null("WeaponPoseV172")
	return rig.call("get_weapon_span",clip,frame) if rig!=null and rig.has_method("get_weapon_span") else PackedVector2Array()

# Exact metal geometry measured from the actual physical rig. No hitbox data.
# Named geometry fields keep grip start, blade root, tip and widths independent.
static func straight_geometry(style: String,span: PackedVector2Array,hand: int=0,base: String="") -> Dictionary:
	if span.size()!=2 or span[0].distance_squared_to(span[1])<36.0:
		return {}
	var a: Vector2 = span[0]
	var b: Vector2 = span[1]
	var axis: Vector2 = (b-a).normalized()
	var start: float = -12.0
	var root: float = 10.0
	var extension: float = 0.0
	var grip_width: float = 3.0
	var width: float = 4.2
	var guard := Vector2.ZERO
	match style:
		"dual_sword":
			start=-9.0
			root=15.0
			extension=2.0
			grip_width=5.1
			width=6.6 if hand==0 else 6.1
		"dual_dagger":
			start=-8.0
			root=12.0
			grip_width=3.5
			width=3.1
		"dagger":
			start=-5.0
			root=a.distance_to(b)*0.30
			grip_width=3.2
			width=3.2
		"forge_dagger":
			start=-7.0
			root=8.0
			grip_width=2.4
			width=2.8
		"blade":
			if SINGLE_SWORDS.has(base):
				var design: Vector3 = SINGLE_SWORDS[base]
				width = design.x
				guard = Vector2(design.y, design.z)
		_:
			return {}
	return {"grip":a+axis*start,"root":a+axis*minf(root,a.distance_to(b)*0.90),"tip":b+axis*extension,"grip_width":grip_width,"width":width,"guard":guard}

static func edge_paths(geometry: Dictionary,profile: Dictionary) -> Array[PackedVector2Array]:
	var paths: Array[PackedVector2Array] = []
	if geometry.is_empty() or profile.is_empty():
		return paths
	for side in [-1.0,1.0]:
		paths.append(ART.edge_points(geometry["root"],geometry["tip"],geometry["width"],profile,side))
	return paths

static func draw_straight(canvas: Node2D,geometry: Dictionary,profile: Dictionary,phase: float=0.0) -> void:
	if geometry.is_empty() or profile.is_empty():
		return
	ART.draw_grip(canvas,geometry["grip"],geometry["root"],geometry["grip_width"],profile,phase)
	var guard: Vector2 = geometry.get("guard", Vector2.ZERO)
	ART.draw_blade(canvas, geometry["root"], geometry["tip"], geometry["width"], profile, phase, guard.x <= 0.0)
	if guard.x <= 0.0:
		return
	var root: Vector2 = geometry["root"]
	var axis := root.direction_to(geometry["tip"])
	var across := axis.orthogonal() * guard.x * clampf(float(profile.get("guard_span", 1.0)), 0.8, 1.25)
	var curve := PackedVector2Array([
		root - across + axis * guard.y,
		root - across * 0.52 + axis * guard.y * 0.38,
		root,
		root + across * 0.52 + axis * guard.y * 0.38,
		root + across + axis * guard.y,
	])
	var metal: Color = profile.get("ornament_ink", profile["accent"])
	canvas.draw_polyline(curve, metal.darkened(0.55), 4.4, true)
	canvas.draw_polyline(curve, metal.darkened(0.15), 2.7, true)
	canvas.draw_polyline(curve, metal.lightened(0.25), 0.8, true)
	canvas.draw_circle(root, 2.7, metal, true, -1.0, true)


static func draw_light(canvas: Node2D,paths: Array[PackedVector2Array],colors: Array[Color],look: Dictionary,phase: float,scale: float) -> void:
	LIGHT.draw_blade_light(canvas,paths,colors,look,phase,scale)

static func effect_scale(item: GhostItemInstance,enabled: bool=true) -> float:
	return CHOICES.effect_scale(item) if item!=null and enabled else 0.0

# All renderers consume the same three independent bow lighting inputs.
static func bow_light(item: GhostItemInstance,enabled: bool=true) -> Vector3:
	# Raw seed scale: both direct strokes and shared edges apply session FX
	# once at draw time. Zero remains an early-out for disabled light.
	var strength: float = effect_scale(item,enabled) if FX.intensity>0.0 else 0.0
	return Vector3(strength if CHOICES.bow_body_visible(item) else 0.0,strength if CHOICES.bow_string_visible(item) else 0.0,1.0 if strength>0.0 and CHOICES.bow_mode(item)==3 else 0.0)

static func draw_owned_light(canvas: Node2D,body: AnimatedSprite2D,geometry: Dictionary,profile: Dictionary,phase: float) -> void:
	draw_owned_paths(canvas,body,edge_paths(geometry,profile),phase)

static func draw_owned_paths(canvas: Node2D,body: AnimatedSprite2D,paths: Array[PackedVector2Array],phase: float) -> void:
	var item: GhostItemInstance = equipped(body)
	if item==null or effect_scale(item)<=0.0 or FX.intensity<=0.0:
		return
	var key: String = item.presentation_key()
	if canvas.get_meta("shared_edge_key","")!=key:
		canvas.set_meta("shared_edge_key",key)
		canvas.set_meta("shared_edge_look",item.collector_appearance())
		canvas.set_meta("shared_edge_palette",item.glow_gradient_colors())
	var colors: Array[Color] = canvas.get_meta("shared_edge_palette")
	var look: Dictionary = canvas.get_meta("shared_edge_look",{})
	draw_light(canvas,paths,colors,look,phase,effect_scale(item))

# Reuse the authored body and wrist. Only the twinblade rotates around
# that exact grip: two quick passes, a third screen-horizontal sweep,
# then a smooth blend back to the original recovery span.
static func twinblade_combo_span(span: PackedVector2Array,screen_right: Vector2,progress: float) -> PackedVector2Array:
	if span.size()!=2 or screen_right.is_zero_approx() or span[0].distance_squared_to(span[1])<36.0:
		return span
	var p: float=clampf(progress,0.0,1.0)
	var blend: float=smoothstep(0.0,0.12,p)*(1.0-smoothstep(0.86,1.0,p))
	if blend<=0.0:
		return span
	var turn: float=lerpf(-PI*0.75,PI*1.25,clampf((p-0.12)/0.40,0.0,1.0))
	if p>0.52:
		turn=lerpf(PI*1.25,TAU,clampf((p-0.52)/0.24,0.0,1.0))
	var original: Vector2=span[1]-span[0]
	var target: float=screen_right.angle()+turn
	var angle: float=lerp_angle(original.angle(),target,blend)
	return PackedVector2Array([span[0],span[0]+Vector2.from_angle(angle)*original.length()])

# Geometry-only: fit the shaft through both visible measured wrists if
# the pose permits a real two-handed grip. Never invent or mirror a hand.
static func fit_two_wrist_shaft(span: PackedVector2Array,first: Vector2,second: Vector2) -> PackedVector2Array:
	if span.size()!=2 or not first.is_finite() or not second.is_finite():
		return span
	var length: float=span[0].distance_to(span[1])
	var spacing: float=first.distance_to(second)
	if length<12.0 or spacing<8.0 or spacing>minf(52.0,length*0.72):
		return span
	var intended: Vector2=(span[1]-span[0]).normalized()
	var axis: Vector2=(second-first).normalized()
	var rear: Vector2=first
	if axis.dot(intended)<0.0:
		axis=-axis
		rear=second
	if axis.dot(intended)<0.66:
		return span # incompatible body pose: keep measured primary grip
	var grip: Vector2=rear+axis*minf(12.0,spacing*0.35)
	return PackedVector2Array([grip,grip+axis*length])

static func heavy_two_hand_span(body: AnimatedSprite2D,clip: String,frame: int,span: PackedVector2Array) -> PackedVector2Array:
	if body==null or not clip.begins_with("attack_") or not clip.contains("_heavy_"):
		return span
	if not (clip.contains("axe_") or clip.contains("maul_") or clip.contains("halberd_") or clip.contains("scythe_")):
		return span
	var first: Vector2=Vector2.INF
	var second: Vector2=Vector2.INF
	var source_qualified: bool = false
	if not DIAGONAL.diagonal_name(clip).is_empty():
		source_qualified = DIAGONAL.is_modular_combat_v294(clip) and not DIAGONAL.has_guided_pose(clip)
		first=DIAGONAL.hand_wrist(clip,frame,0)
		second=DIAGONAL.hand_wrist(clip,frame,1)
	else:
		var melee=preload("res://scripts/cardinal_melee_frames_v298.gd")
		var sample: int=melee.sample_for(body,clip,frame)
		if sample!=-2:
			source_qualified=true
			var face: String=melee.face_for(clip)
			first=melee.sample_wrist(face,sample,0)
			second=melee.sample_wrist(face,sample,1)
	# Reused body poses cannot constrain a fast continuous strike to a
	# static secondary wrist. During these specific active swings retain
	# the actual primary grip and shared shaft/glow path.
	var curves = preload("res://scripts/animation/heavy_attack_curves.gd")
	if source_qualified and curves.southern_heavy(clip) and span.size()==2 and body.animation==StringName(clip) and body.frame==frame:
		var phase: float = preload("res://scripts/gentle_weapon_motion_v191.gd").phase_of(body)
		if phase>=0.09 and phase<=0.78:
			return span
	return fit_two_wrist_shaft(span,first,second)

static func preview_span(style: String,hand: int=0) -> PackedVector2Array:
	var x: float = (-17.0 if hand==0 else 17.0) if style in ["dual_sword","dual_dagger"] else 0.0
	match style:
		"dual_sword": return PackedVector2Array([Vector2(x,15),Vector2(x,-51)])
		"dual_dagger": return PackedVector2Array([Vector2(x,9),Vector2(x,-41)])
		"dagger": return PackedVector2Array([Vector2(0,5),Vector2(0,-49)])
		"forge_dagger": return PackedVector2Array([Vector2(0,14),Vector2(0,-40)])
		"blade": return PackedVector2Array([Vector2(0,10),Vector2(0,-50)])
	return PackedVector2Array()

static func owns_straight_core(body: AnimatedSprite2D,item: GhostItemInstance,clip: String) -> bool:
	if item==null or equipped(body)!=item:
		return false
	var style: String=item.weapon_style()
	if style in ["dual_sword","dual_dagger"]:
		return not first_visible(paired_spans(body,style,clip,body.frame)).is_empty()
	if style not in ["blade","dagger","spear"]:
		return false
	var rig: Node=body.get_node_or_null("WeaponPoseV172")
	return rig!=null and rig.has_method("_is_equipped") and bool(rig.call("_is_equipped",clip)) and single_span(body,clip,body.frame).size()==2

# Static opaque geometry still needs a redraw when the equipped item changes,
# even with global FX disabled and no new sprite frame.
static func presentation_changed(owner: Node,body: AnimatedSprite2D) -> bool:
	var item: GhostItemInstance = equipped(body)
	var key: String = item.presentation_key() if item!=null else ""
	var old: String = str(owner.get_meta("shared_presentation_key",""))
	if key==old:
		return false
	owner.set_meta("shared_presentation_key",key)
	return true

# One clearing redraw when light becomes disabled, then no idle FX redraw.
static func light_redraw(owner: Node,body: AnimatedSprite2D) -> bool:
	var enabled: bool = effect_scale(equipped(body))>0.0 and FX.intensity>0.0
	var previous: bool = bool(owner.get_meta("shared_edge_active",false))
	owner.set_meta("shared_edge_active",enabled)
	return enabled or previous

static func melee_model_glow(item: GhostItemInstance,enabled: bool=true) -> float:
	# The model edge/particle helpers already apply FX.edge_alpha. Pass the
	# unattenuated seed scale to avoid multiplying session intensity twice.
	return effect_scale(item,enabled) if FX.intensity>0.0 else 0.0

# All three physical tines use the same head and handle geometry in both views.
static func polearm_heads(span: PackedVector2Array,trident: bool) -> Array:
	var result: Array=[]
	if span.size()!=2 or span[0].distance_squared_to(span[1])<36.0:
		return result
	var tip: Vector2=span[1]
	var axis: Vector2=(tip-span[0]).normalized()
	var normal: Vector2=Vector2(-axis.y,axis.x)
	var head: Vector2=tip-axis*(25.0 if trident else 24.0)
	if trident:
		for side in [-1.0,1.0]:
			result.append({"root":head+normal*side*8.0,"tip":tip-axis*2.0+normal*side*7.0,"width":1.8})
		result.append({"root":head,"tip":tip,"width":2.6})
	else:
		result.append({"root":head,"tip":tip,"width":4.5})
	return result

static func draw_polearm(canvas: Node2D,span: PackedVector2Array,trident: bool,profile: Dictionary,phase: float) -> Array[PackedVector2Array]:
	var paths: Array[PackedVector2Array]=[]
	if profile.is_empty():
		return paths
	var heads: Array=polearm_heads(span,trident)
	if heads.is_empty():
		return paths
	var axis: Vector2=(span[1]-span[0]).normalized()
	var head: Vector2=span[1]-axis*(25.0 if trident else 24.0)
	var forged=preload("res://scripts/forged_polearm_v255.gd")
	forged.draw_haft(canvas,span[0]-axis*(48.0 if trident else 22.0),span[0],head,3.8,profile,phase)
	for i in range(heads.size()):
		var part: Dictionary=heads[i]
		if trident and i<2:
			forged.draw_fork(canvas,head,part["root"],axis,profile)
		ART.draw_blade(canvas,part["root"],part["tip"],part["width"],profile,phase)
		paths.append_array(edge_paths(part,profile))
	return paths

static func draw_wand_head(canvas: Node2D,span: PackedVector2Array,colors: Array[Color],look: Dictionary,phase: float,scale: float) -> void:
	if span.size()!=2 or colors.size()<2 or scale<=0.0 or FX.intensity<=0.0:
		return
	var axis: Vector2=(span[1]-span[0]).normalized()
	var head: Vector2=span[1]
	var ink: Color=LIGHT.color_at(colors,look,0.82,phase)
	var pulse: float=0.90+0.10*sin(phase*3.1)
	for i in range(3):
		canvas.draw_circle(head,7.0-float(i)*2.1,Color(ink.r,ink.g,ink.b,FX.edge_alpha(canvas,(0.045+float(i)*0.065)*scale*pulse)))
	var core: Color=LIGHT.edge_core_color(ink,look)
	canvas.draw_circle(head,1.2,Color(core.r,core.g,core.b,FX.edge_alpha(canvas,maxf(0.52,LIGHT.edge_core_opacity(look))*scale)))
	if int(look.get("special_effect",0))>0:
		# Both equipped and inspected wands use the same actual shaft and head.
		LIGHT.draw_edge(canvas,PackedVector2Array([span[0].lerp(head,0.35),head]),colors,look,phase,scale)
	else:
		preload("res://scripts/weapon_particle_paths_v244.gd").draw_pattern(canvas,head,axis,Vector2(7.0,9.0),colors,look,phase,scale)

static func heavy_profile(profile: Dictionary,look: Dictionary) -> Dictionary:
	var result: Dictionary=profile.duplicate()
	if result.is_empty():
		return result
	result["heavy_head_span"]=float(look.get("heavy_head_span",1.0))
	result["heavy_head_flare"]=float(look.get("heavy_head_flare",1.0))
	result["scythe_span"]=float(look.get("scythe_span",1.0))
	result["scythe_curve"]=float(look.get("scythe_curve",0.7))
	return result

# Cosmetic guard: wrist remains attached; only the held item's axis rotates.
# No combat window, hitbox, facing or damage change.
static func guard_span(body: AnimatedSprite2D, span: PackedVector2Array, hand: int = -1) -> PackedVector2Array:
	if not is_instance_valid(body) or span.size() != 2:
		return span
	var actor: Node = body.get_parent()
	if actor == null or float(actor.get("parry_left")) <= 0.0:
		return span
	var age: float = float(actor.get("parry_age"))
	var weight: float = DIAGONAL.guard_weight(age,float(actor.get("parry_left")),bool(actor.get("parry_used")))
	var grip: Vector2 = span[0]
	var original: Vector2 = span[1] - grip
	var world_heading: Vector2 = actor.get("parry_heading")
	var heading: Vector2 = body.to_local(body.global_position + world_heading).normalized()
	# A diagonal bow using the working cardinal guard must also use that
	# guard orientation. Actual parry_heading/contact remains unchanged.
	var clip: String=str(body.animation)
	if DIAGONAL.bow_family(clip) and DIAGONAL.diagonal_name(clip).is_empty() and absf(world_heading.x)>0.1 and absf(world_heading.y)>0.1:
		var face: String=DIAGONAL.cardinal_for_clip(clip)
		if face in ["left","right"]:
			var side: Vector2=Vector2.LEFT if face=="left" else Vector2.RIGHT
			heading=body.to_local(body.global_position+side).normalized()
	var guard: Vector2 = guard_axis(heading, grip, hand)
	var angle: float = lerp_angle(original.angle(), guard.angle(), weight)
	return PackedVector2Array([grip, grip + Vector2.from_angle(angle) * original.length()])

# Continuous diagonal guard direction, keeping each weapon in its actual hand.
static func guard_axis(heading: Vector2, grip: Vector2, hand: int = -1) -> Vector2:
	var side: float = -1.0 if grip.x > 0.0 else 1.0
	if hand >= 0:
		side = 1.0 if hand == 0 else -1.0
	var h: Vector2 = heading.normalized()
	var across: Vector2 = Vector2(side * 0.92, -0.62)
	var profile: Vector2 = Vector2(h.x * 0.38, -1.0)
	return across.lerp(profile, absf(h.x) * 0.85).normalized()
