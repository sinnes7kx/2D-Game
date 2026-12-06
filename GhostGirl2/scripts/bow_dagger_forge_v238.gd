extends RefCounted
## New weapons use original clean body texture references, no new atlases.
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const AIM = preload("res://scripts/crossbow_v236.gd")
const ART = preload("res://scripts/modular_weapon_art_v178.gd")
const FX_LEVEL = preload("res://scripts/fx_intensity_v1924.gd")
const LIGHT = preload("res://scripts/anomalous_steel_fx_v180.gd")
static func sequence(name: String, face: String) -> Array[int]:
	var neutral: int = 1 if face == "back" else 0
	if name.contains("_idle_"):
		return [neutral, neutral, neutral, neutral, neutral, neutral, neutral, neutral]
	if name.contains("_walk_"):
		return [neutral, 1, 2, 1, neutral, 1, 2, 1]
	if name.contains("forge_dagger_"):
		return HAND.sequence(name.contains("_heavy_"))
	return [1, 2, 3, 4, 4, 5, 2, 1]

static func install(frames: SpriteFrames) -> void:
	for face in ["front", "back", "left", "right"]:
		var source: String = "attack_unarmed_light_" + face
		if not frames.has_animation(source) or frames.get_frame_count(source) < 8:
			continue
		for prefix in ["forge_bow", "forge_dagger"]:
			var actions: Array[String] = ["light", "heavy"]
			if prefix == "forge_dagger":
				actions.assign(["pierce", "heavy_pierce"])
			var names: Array[String] = [prefix + "_idle_" + face, prefix + "_walk_" + face]
			for action in actions:
				names.append("attack_" + prefix + "_" + action + "_" + face)
			for name in names:
				if frames.has_animation(name):
					continue
				frames.add_animation(name)
				frames.set_animation_loop(name, not name.begins_with("attack_"))
				frames.set_animation_speed(name, 16.0 if name.begins_with("attack_") else 8.0)
				for index in sequence(name, face):
					frames.add_frame(name, frames.get_frame_texture(source, index))

static func span(name: String, face: String, frame: int) -> PackedVector2Array:
	var diagonal = preload("res://scripts/ghost_diagonal_art_v247.gd")
	if diagonal.is_modular_combat_v294(name):
		var anchor: Vector2 = diagonal.wrist(name,frame)
		var heading: Vector2 = diagonal.heading_v294(diagonal.diagonal_name(name))
		if anchor==Vector2.INF or heading.is_zero_approx():
			return PackedVector2Array()
		if name.contains("forge_dagger_"):
			return diagonal.melee_span(name,frame,HAND.SINGLE_LENGTH)
		return PackedVector2Array([anchor,anchor+heading*32.0])
	var index: int = clampi(frame, 0, 7)
	var hand: int = 0 if face == "left" else 1
	if name.begins_with("attack_forge_dagger_"):
		return HAND.span(face, index, hand, name.contains("_heavy_"), false)
	var grip: Vector2 = HAND.hand_anchor(face, sequence(name, face)[index], hand)
	if grip == Vector2.INF:
		return PackedVector2Array()
	var axis: Vector2 = HAND.direction(face)
	if not name.begins_with("attack_"):
		var angle: float=0.40 if name.contains("forge_bow_") else 0.75
		axis = axis.rotated(angle if face == "left" else -angle)
	return PackedVector2Array([grip, grip + axis * (32.0 if name.contains("forge_bow_") else HAND.SINGLE_LENGTH)])

# All diagonal carry uses the visible measured wrist. The bow axis is
# approximately lateral, keeping the limbs upright rather than lying
# sideways across the dress as with a generic sword carry span.
static func bow_behind_body(clip: String,eight: String) -> bool:
	var diagonal=preload("res://scripts/ghost_diagonal_art_v247.gd")
	var face: String=diagonal.diagonal_name(clip)
	if not face.is_empty():
		return face.begins_with("back")
	if clip.ends_with("_back"):
		return true
	# A reused side shooting or guard row can represent a rear diagonal.
	# Keep its physical bow behind the body, even when retargeting within
	# the same side clip and its frame number has not changed yet.
	return (clip.begins_with("attack_") or diagonal.is_guard_clip(clip)) and eight in ["back_left","back_right"]

static func diagonal_bow_carry_span(clip: String,frame: int,subframe: float=0.0) -> PackedVector2Array:
	var diagonal=preload("res://scripts/ghost_diagonal_art_v247.gd")
	var direction: String=diagonal.diagonal_name(clip)
	if direction.is_empty():
		return PackedVector2Array()
	var grip: Vector2=diagonal.wrist(clip,frame)
	if not grip.is_finite():
		return PackedVector2Array()
	var next_frame: int=(frame+1)%8 if clip.contains("_idle_") or clip.contains("_walk_") else mini(frame+1,7)
	var next: Vector2=diagonal.wrist(clip,next_frame)
	if next.is_finite():
		grip=grip.lerp(next,clampf(subframe,0.0,1.0))
	var sign_x: float=-1.0 if direction.ends_with("left") else 1.0
	var pitch: float=-0.16 if direction.begins_with("back") else 0.16
	if clip.contains("_dodge_"):
		pitch+=0.12*sin(PI*float(clampi(frame,0,7))/7.0)
	var axis: Vector2=Vector2(sign_x,pitch).normalized()
	return PackedVector2Array([grip,grip+axis*32.0])

static func bow_span(body: AnimatedSprite2D, name: String, face: String, frame: int, heading: Vector2) -> PackedVector2Array:
	var diagonal=preload("res://scripts/ghost_diagonal_art_v247.gd")
	if not name.begins_with("attack_") and not diagonal.diagonal_name(name).is_empty() and not diagonal.is_guard_clip(name):
		var fraction: float=body.frame_progress if is_instance_valid(body) and str(body.animation)==name and body.frame==frame else 0.0
		return diagonal_bow_carry_span(name,frame,fraction)
	var actual_face: String=diagonal.cardinal_for_clip(name,face)
	var points: PackedVector2Array=span(name,actual_face,frame)
	points=preload("res://scripts/cardinal_ranged_frames_v302.gd").retarget(body,name,frame,points,0 if actual_face=="left" else 1,HAND.direction(actual_face),32.0)
	return bounded_bow_aim(body,points,heading) if name.begins_with("attack_") else points

# The arrow may still use the full world aim. The painted wrist must not
# act like a free-spinning turret, especially during a committed jump.
static func bounded_bow_aim(body: AnimatedSprite2D, points: PackedVector2Array, heading: Vector2) -> PackedVector2Array:
	var aimed: PackedVector2Array = AIM.aimed_span(body,points,heading)
	if points.size()!=2 or aimed.size()!=2:
		return points
	var axis: Vector2 = points[1]-points[0]
	var target: Vector2 = aimed[1]-aimed[0]
	if axis.is_zero_approx() or target.is_zero_approx():
		return points
	var turn: float = clampf(axis.angle_to(target),-PI/6.0,PI/6.0)
	return PackedVector2Array([points[0],points[0]+axis.rotated(turn)])

# Preserve the three established forge models byte-for-byte in geometry and art.
const ESTABLISHED_BOWS: Array[String] = ["mourning_yew_bow_v238","vesper_recurve_bow_v238","frostveil_bow_v277"]

# Variations on Frostveil/Winter's Choir: half-length, upper sweep, recurved tip.
# Stable by base identity, independent of collectible palette and stat seeds.
static func choir_variant(base: String) -> Vector3:
	match base:
		"thornrose_bow": return Vector3(49.0,17.4,8.0)
		"moonveil_bow": return Vector3(52.0,16.0,9.0)
		"blackthorn_bow_v234": return Vector3(51.0,18.3,10.5)
		"reliquary_silver_bow_v234": return Vector3(48.0,15.2,6.8)
		"winterthorn_bow": return Vector3(50.0,17.0,8.8)
		"cinder_yew_bow": return Vector3(53.0,19.5,12.0)
		"dawnlace_bow": return Vector3(49.0,14.4,6.0)
		"v132_lament_moonbow": return Vector3(53.0,17.8,9.4)
		"v135_rafterfall_moonbow": return Vector3(54.0,20.0,11.8)
		"v136_mourning_girder_bow": return Vector3(54.0,19.0,12.8)
		"v137_choral_moonbow": return Vector3(52.0,15.6,7.4)
		"v138_sunlace_longbow": return Vector3(55.0,16.3,8.0)
		"v202_fletcher_moonflight_bow": return Vector3(47.0,15.4,7.6)
		_: return Vector3(50.0,16.2,8.4)

static func choir_limbs(grip: Vector2, axis: Vector2, base: String, width_scale: float) -> Array[PackedVector2Array]:
	var n: Vector2 = axis.orthogonal()
	var variant: Vector3 = choir_variant(base)
	var half: float = variant.x * clampf(width_scale,0.9,1.1)
	var result: Array[PackedVector2Array] = []
	for side in [-1.0,1.0]:
		var a: Vector2 = n*side
		# Reference: Frostveil's clean, narrow recurve with continuous polished limbs.
		var knots: PackedVector2Array = PackedVector2Array([
			grip,grip+a*half*0.26+axis*2.7,
			grip+a*half*0.58-axis*6.75,
			grip+a*half*0.84-axis*variant.y,
			grip+a*half-axis*variant.z])
		var curve: PackedVector2Array = PackedVector2Array([knots[0]])
		for i in range(knots.size()-1):
			var before: Vector2 = knots[maxi(0,i-1)]
			var after: Vector2 = knots[mini(knots.size()-1,i+2)]
			curve.append(knots[i].cubic_interpolate(knots[i+1],before,after,0.5))
			curve.append(knots[i+1])
		result.append(curve)
	return result

static func limbs(grip: Vector2, axis: Vector2, base: String, width_scale: float) -> Array[PackedVector2Array]:
	if base not in ESTABLISHED_BOWS:
		return choir_limbs(grip,axis,base,width_scale)
	var n: Vector2 = axis.orthogonal()
	var recurve: bool = base in ["vesper_recurve_bow_v238","frostveil_bow_v277"]
	var half: float = (38.0 if base=="frostveil_bow_v277" else (33.0 if recurve else 43.0)) * clampf(width_scale, 0.9, 1.1)
	var result: Array[PackedVector2Array] = []
	for side in [-1.0, 1.0]:
		var a: Vector2 = n * side
		var points: PackedVector2Array = PackedVector2Array([grip, grip + a * half * 0.26 + axis * 2.0, grip + a * half * 0.58 - axis * (5.0 if recurve else 3.0), grip + a * half * 0.84 - axis * (12.0 if recurve else 9.0), grip + a * half - axis * (8.0 if recurve else 17.0)])
		if recurve:
			for i in range(points.size()):
				points[i]=grip+(points[i]-grip)*1.35
		result.append(points)
	return result

static func draw_bow(canvas: Node2D, points: PackedVector2Array, base: String, profile: Dictionary, limb_colors: Array[Color], string_colors: Array[Color], draw_amount: float, glow: float, string_glow: float = 0.0, full_glow: bool = false, look: Dictionary = {}, phase: float = 0.0) -> void:
	if points.size() != 2 or profile.is_empty() or limb_colors.size() < 2 or string_colors.size() < 2:
		return
	var grip: Vector2 = points[0]
	var axis: Vector2 = (points[1] - grip).normalized()
	var n: Vector2 = axis.orthogonal()
	var build: Array[PackedVector2Array] = limbs(grip, axis, base, float(profile.get("width_scale", 1.0)))
	var trim: Color = profile.get("ornament_ink", Color("b6abb8"))
	var steel: Color = profile.get("metal", Color("8c8695"))
	for side in range(2):
		var limb: PackedVector2Array = build[side]
		# Dark backing and laminated wood/horn faces. Existing limb endpoints
		# are also the string endpoints; never shift the shot geometry.
		canvas.draw_polyline(limb, Color("231e23"), 4.8, true)
		for i in range(limb.size() - 1):
			var u: float = float(i) / float(limb.size() - 2)
			var pigment: Color = GhostCosmeticRNGV152.sample_palette(limb_colors, u)
			var tone: Color = pigment.lerp(steel, 0.16)
			var thickness: float = lerpf(3.9,1.65,u) if base in ESTABLISHED_BOWS else lerpf(4.5,1.55,u)
			var grain: Vector2 = axis * thickness * 0.26
			if glow > 0.0:
				canvas.draw_line(limb[i], limb[i+1], Color(pigment.r, pigment.g, pigment.b, FX_LEVEL.edge_alpha(canvas,glow * 0.17)), 10.0 if full_glow else 7.5, true)
				canvas.draw_line(limb[i], limb[i+1], Color(pigment.r, pigment.g, pigment.b, FX_LEVEL.edge_alpha(canvas,glow * 0.36)), 5.8, true)
			canvas.draw_line(limb[i], limb[i + 1], tone.darkened(0.18), thickness, true)
			ART.draw_shaft_material(canvas,limb[i],limb[i+1],thickness,ART.WOOD_ART,float(i)/float(limb.size()-1),float(i+1)/float(limb.size()-1))
			canvas.draw_line(limb[i]-grain,limb[i+1]-grain,tone.lightened(0.18),0.72,true)
			canvas.draw_line(limb[i]+grain,limb[i+1]+grain,tone.darkened(0.42),0.62,true)
			if glow>0.0:
				var lit: Color = LIGHT.edge_core_color(pigment,look)
				canvas.draw_line(limb[i]-grain,limb[i+1]-grain,Color(lit.r,lit.g,lit.b,FX_LEVEL.edge_alpha(canvas,glow*0.72)),1.1,true)
			if i < 3:
				canvas.draw_line(limb[i].lerp(limb[i+1],0.16),limb[i].lerp(limb[i+1],0.78),tone.lightened(0.10),0.42,true)
		var tip: Vector2 = limb[limb.size()-1]
		var horn: Color = trim.lerp(steel,0.54)
		canvas.draw_line(limb[limb.size()-2].lerp(tip,0.54),tip,horn.darkened(0.42),2.5,true)
		canvas.draw_line(limb[limb.size()-2].lerp(tip,0.60),tip,horn,1.45,true)
		var at: Vector2 = limb[1].lerp(limb[2], 0.5) if base in ESTABLISHED_BOWS else limb[2].lerp(limb[3],0.5)
		for i in range(3):
			var band: Vector2 = at+n*(float(i)-1.0)*1.8
			canvas.draw_line(band-axis*1.6,band+axis*1.6,trim.darkened(0.40),1.25,true)
			canvas.draw_line(band-axis*1.35,band+axis*1.35,trim.lerp(steel,0.60),0.52,true)
		if base not in ESTABLISHED_BOWS:
			# Slim inlaid leaf / thorn at each shoulder, entirely attached to the limb.
			var anchor: Vector2 = limb[4]
			var tangent: Vector2 = (limb[5]-limb[3]).normalized()
			var edge: Vector2 = tangent.orthogonal()
			var leaf: PackedVector2Array = PackedVector2Array([anchor-tangent*6.0,anchor+edge*2.7,anchor+tangent*7.0,anchor-edge*2.0])
			canvas.draw_colored_polygon(leaf,trim.darkened(0.35))
			canvas.draw_line(anchor-tangent*4.5,anchor+tangent*5.0,trim.lerp(steel,0.45),0.8,true)
		if glow > 0.0 and not look.is_empty():
			preload("res://scripts/anomalous_steel_fx_v180.gd").draw_edge(canvas,limb,limb_colors,look,phase,glow)
	var notch: Vector2 = grip - axis * lerpf(12.0, 34.0, clampf(draw_amount, 0.0, 1.0))
	var string: Color = GhostCosmeticRNGV152.sample_palette(string_colors, 0.5)
	var cord: PackedVector2Array = PackedVector2Array([build[0][build[0].size()-1],notch,build[1][build[1].size()-1]])
	if string_glow>0.0:
		canvas.draw_polyline(cord,Color(string.r,string.g,string.b,FX_LEVEL.edge_alpha(canvas,string_glow*0.20)),5.0,true)
	canvas.draw_polyline(cord,Color("28232b"),1.35,true)
	canvas.draw_polyline(cord,string.lerp(Color("d3cbd4"),0.38),0.72,true)
	if string_glow>0.0:
		var lit_string: Color = LIGHT.edge_core_color(string,look).lightened(0.12)
		canvas.draw_polyline(cord,Color(lit_string.r,lit_string.g,lit_string.b,FX_LEVEL.edge_alpha(canvas,string_glow*0.86)),1.15,true)
	if string_glow > 0.0 and bool(look.get("prism", false)):
		preload("res://scripts/anomalous_steel_fx_v180.gd").draw_edge(canvas,cord,string_colors,look,phase,string_glow,false)
	ART.draw_grip(canvas, grip-n*5.0, grip+n*5.0, 2.0, profile)

static func draw_dagger(canvas: Node2D, points: PackedVector2Array, profile: Dictionary) -> void:
	if points.size() != 2 or profile.is_empty():
		return
	var axis: Vector2 = (points[1] - points[0]).normalized()
	var root: Vector2 = points[0] + axis * 8.0
	ART.draw_grip(canvas, points[0] - axis * 7.0, root, 2.4, profile)
	ART.draw_blade(canvas, root, points[1], 2.8, profile)
