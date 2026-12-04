extends RefCounted
## v1.78: reusable opaque modular weapon art. The same profile can later
## be rendered by the inspection screen without a player or combat scene.
const SURFACE = preload("res://scripts/living_metal_v187.gd")
const LOOK = preload("res://scripts/collector_appearance_v177.gd")
const BRUSHED_ART: Texture2D = preload("res://assets/equipment/materials/brushed_steel.png")
const DAMASCUS_ART: Texture2D = preload("res://assets/equipment/materials/damascus_steel.png")
const LEATHER_ART: Texture2D = preload("res://assets/equipment/materials/worn_leather.png")
const WOOD_ART: Texture2D = preload("res://assets/equipment/materials/wood_grain.png")
const CHROME_ART: Texture2D = preload("res://assets/equipment/materials/chrome_reflections.png")

# Neutral raster relief, not a new roll. The existing surface family selects
# the underlying steel treatment. All palette and silhouette inputs stay intact.
static func blade_material(p: Dictionary) -> Texture2D:
	return DAMASCUS_ART if int(p.get("surface_mode",0))==1 else BRUSHED_ART

# UVs follow the same measured cross sections as the blade outline. They are
# normalized texture coordinates, independent of world position and direction.
# Split at the actual outline breakpoints, with a triangle at the tip.
static func material_patch(left: PackedVector2Array, right: PackedVector2Array, segment: int) -> Dictionary:
	if left.size()!=4 or right.size()!=4 or segment<0 or segment>2:
		return {}
	var cuts: Array[float]=[0.0,0.30,0.76,1.0]
	var a: float=cuts[segment]
	var b: float=cuts[segment+1]
	if segment==2:
		return {"points":PackedVector2Array([left[2],left[3],right[2]]),"uv":PackedVector2Array([Vector2(a,0),Vector2(b,0.5),Vector2(a,1)])}
	return {"points":PackedVector2Array([left[segment],left[segment+1],right[segment+1],right[segment]]),"uv":PackedVector2Array([Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,1)])}

static func chrome_uv(uv: PackedVector2Array, phase: float) -> PackedVector2Array:
	var shifted: PackedVector2Array=uv.duplicate()
	var offset: float=0.15+0.15*sin(phase*1.25)
	for i in range(shifted.size()):
		shifted[i].x=clampf(shifted[i].x*0.70+offset,0.0,1.0)
	return shifted

static func draw_material_blade(canvas: Node2D, left: PackedVector2Array, right: PackedVector2Array, p: Dictionary, phase: float=0.0) -> void:
	var chrome: bool=bool(p.get("chrome",false))
	var art: Texture2D=CHROME_ART if chrome else blade_material(p)
	# Keep rare animated pigment and prismatic color visibly dominant.
	var strength: float=0.36 if p.get("blade_palette",[]).size()>=2 else 0.62
	for segment in range(3):
		var patch: Dictionary=material_patch(left,right,segment)
		if not patch.is_empty():
			var uv: PackedVector2Array=patch["uv"]
			if chrome:
				uv=chrome_uv(uv,phase)
			canvas.draw_polygon(patch["points"],PackedColorArray([Color(1,1,1,0.90 if chrome else strength)]),uv,art)

static func shaft_material_patch(start: Vector2, end: Vector2, width: float, u0: float=0.0, u1: float=1.0) -> Dictionary:
	if width<=0.0 or start.distance_squared_to(end)<0.001:
		return {}
	var n: Vector2=(end-start).normalized().orthogonal()*width*0.5
	return {"points":PackedVector2Array([start-n,end-n,end+n,start+n]),"uv":PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)])}

static func draw_shaft_material(canvas: Node2D, start: Vector2, end: Vector2, width: float, art: Texture2D, u0: float=0.0, u1: float=1.0) -> void:
	var patch: Dictionary=shaft_material_patch(start,end,width,u0,u1)
	if not patch.is_empty():
		canvas.draw_polygon(patch["points"],PackedColorArray([Color(1,1,1,0.68)]),patch["uv"],art)


# The same neutral raster reflection used on the blade is clipped to the
# physical shaft. Leather lacing/collars draw on top, not under bloom.
static func chrome_shaft_patch(start: Vector2,end: Vector2,width: float,p: Dictionary,phase: float) -> Dictionary:
	if not bool(p.get("chrome",false)):
		return {}
	var patch: Dictionary=shaft_material_patch(start,end,width)
	if patch.is_empty():
		return {}
	patch["uv"]=chrome_uv(patch["uv"],phase)
	return patch

static func draw_chrome_shaft(canvas: Node2D,start: Vector2,end: Vector2,width: float,p: Dictionary,phase: float=-1.0,opacity: float=0.76) -> void:
	var time: float=float(Time.get_ticks_msec()%3600000)/1000.0 if phase<0.0 else phase
	var patch: Dictionary=chrome_shaft_patch(start,end,width,p,time)
	if patch.is_empty():
		return
	var alpha: float=clampf(opacity,0.0,1.0)
	canvas.draw_polygon(patch["points"],PackedColorArray([Color(1.0,1.0,1.0,alpha)]),patch["uv"],CHROME_ART)
	var n: Vector2=(end-start).normalized().orthogonal()
	var edge: Vector2=n*width*0.22
	# Restrained continuous polished rim plus a traveling reflection. All
	# points remain within the measured cross section, including the ends.
	canvas.draw_line(start.lerp(end,0.04)-edge,end.lerp(start,0.04)-edge,Color(0.82,0.88,0.94,alpha*0.65),minf(0.65,width*0.19),true)
	var u: float=0.50+0.40*sin(time*1.25)
	var from_at: Vector2=start.lerp(end,maxf(0.04,u-0.09))-edge
	var to_at: Vector2=start.lerp(end,minf(0.96,u+0.09))-edge
	canvas.draw_line(from_at,to_at,Color(0.97,0.97,1.0,alpha*0.9),minf(0.9,width*0.24),true)

# Object-local planar projection for broad forged heads. UVs follow the
# weapon axis, never the room, camera, or swing direction.
static func head_material_uv(outline: PackedVector2Array, axis: Vector2) -> PackedVector2Array:
	var uv: PackedVector2Array=PackedVector2Array()
	if outline.size()<3 or axis.is_zero_approx():
		return uv
	var tangent: Vector2=axis.normalized()
	var normal: Vector2=tangent.orthogonal()
	var low: Vector2=Vector2(INF,INF)
	var high: Vector2=Vector2(-INF,-INF)
	for point in outline:
		var local: Vector2=point-outline[0]
		var projected: Vector2=Vector2(local.dot(tangent),local.dot(normal))
		uv.append(projected)
		low=low.min(projected)
		high=high.max(projected)
	var extent: Vector2=high-low
	if extent.x<0.001 or extent.y<0.001:
		return PackedVector2Array()
	for i in range(uv.size()):
		uv[i]=((uv[i]-low)/extent).clamp(Vector2.ZERO,Vector2.ONE)
	return uv

static func draw_head_material(canvas: Node2D, outline: PackedVector2Array, axis: Vector2, p: Dictionary, phase: float=0.0) -> void:
	var uv: PackedVector2Array=head_material_uv(outline,axis)
	if uv.size()!=outline.size() or uv.is_empty():
		return
	draw_metal_material(canvas,outline,uv,p,phase)

# Every metal outline uses the same finish selection and bounded motion.
# Grip and wood renderers intentionally do not call this helper.
static func draw_metal_material(canvas: Node2D, points: PackedVector2Array, uv: PackedVector2Array, p: Dictionary, phase: float) -> void:
	var chrome: bool=bool(p.get("chrome",false))
	var strength: float=0.36 if p.get("blade_palette",[]).size()>=2 else 0.62
	canvas.draw_polygon(points,PackedColorArray([Color(1,1,1,0.90 if chrome else strength)]),chrome_uv(uv,phase) if chrome else uv,CHROME_ART if chrome else blade_material(p))

# The crescent uses its exact paired contours. A single terminal vertex
# avoids duplicate-tip triangulation and keeps longitudinal grain curved.
static func crescent_material_patch(outer: PackedVector2Array, inner: PackedVector2Array) -> Dictionary:
	if outer.size()<3 or outer.size()!=inner.size() or not outer[-1].is_equal_approx(inner[-1]):
		return {}
	var last: int=outer.size()-1
	var points: PackedVector2Array=outer.duplicate()
	var uv: PackedVector2Array=PackedVector2Array()
	for i in range(outer.size()):
		uv.append(Vector2(float(i)/float(last),0.5 if i==last else 0.0))
	for i in range(last-1,-1,-1):
		points.append(inner[i])
		uv.append(Vector2(float(i)/float(last),1.0))
	return {"points":points,"uv":uv}

static func draw_crescent_material(canvas: Node2D, outer: PackedVector2Array, inner: PackedVector2Array, p: Dictionary, phase: float=0.0) -> void:
	var patch: Dictionary=crescent_material_patch(outer,inner)
	if patch.is_empty():
		return
	draw_metal_material(canvas,patch["points"],patch["uv"],p,phase)

static func profile(look: Dictionary, hand: int = 0) -> Dictionary:
	if look.is_empty():
		return {}
	var pattern: int = int(look.get("pattern", 0))
	var finish: int = int(look.get("finish", 0))
	var ornament: int = int(look.get("ornament", 0))
	var tier: int = int(look.get("material", 0))
	var metals: Array = look.get("metal_colors", [])
	var accents: Array = look.get("accent_colors", [])
	var handles: Array = look.get("handle_colors", [])
	if metals.size() < 3 or accents.size() < 3 or handles.size() < 3:
		return {}
	var tint: Color = GhostCosmeticRNGV152.sample_palette(metals, 0.23 + float(hand) * 0.54)
	var accent: Color = GhostCosmeticRNGV152.sample_palette(accents, 0.41 + float(hand) * 0.46)
	var grip: Color = GhostCosmeticRNGV152.sample_palette(handles, 0.72 - float(hand) * 0.44)
	var steel: Color = Color("b5b9ca").lerp(tint, 0.25 + float(tier) * 0.095)
	if finish == 1:
		steel = steel.darkened(0.42)
	elif finish == 2:
		steel = steel.lightened(0.28)
	elif finish == 3:
		steel = steel.lerp(Color("695468"), 0.35)
	var surface_palette: Array=look.get("surface_colors",metals)
	var blade_palette: Array=look.get("blade_palette",[])
	if bool(look.get("prism",false)) and blade_palette.size()==6:
		# Independent grip decoration remains, but every blade pigment
		# and animated metal surface must use the visible six-dot palette.
		steel=GhostCosmeticRNGV152.sample_palette(blade_palette,0.5).lerp(Color("b5b9ca"),0.18)
		surface_palette=blade_palette
	return {
		"shape": pattern % 5, "width_scale": float(look.get("forge_width", 1.0)),
		"shoulder": float(look.get("forge_shoulder", 1.0)), "taper": float(look.get("forge_taper", 1.0)),
		"guard_style": int(look.get("forge_guard", 0)), "guard_span": float(look.get("forge_guard_span", 1.0)),
		"grip_style": int(look.get("forge_grip", 0)), "grip_width": float(look.get("forge_grip_width", 1.0)),
		"wrap_count": int(look.get("forge_wrap_count", 5)), "inset_style": int(look.get("forge_inset", 0)),
		"inset_scale": float(look.get("forge_inset_scale", 1.0)), "etch_style": int(look.get("forge_etch", 0)),
		"etch_count": int(look.get("forge_etch_count", 3)),
		"ornament_ink": GhostCosmeticRNGV152.sample_palette(look.get("forge_ornament_colors", accents), 0.35 + float(hand) * 0.30),
		"material": tier, "finish": finish, "ornament": ornament,
		"chrome": bool(look.get("chrome",false)),
		"surface_mode": int(look.get("surface_mode", 0)),
		"surface_phase": float(look.get("surface_phase", 0.0)),
		"surface_speed": float(look.get("surface_speed", 0.5)),
		"surface_colors": surface_palette,
		"blade_palette": look.get("blade_palette", []),
		"metal": steel, "shade": steel.darkened(0.44), "edge": steel.lightened(0.63),
		"accent": accent, "grip": grip.darkened(0.58)
	}

# Cached on each rendering node. A reroll or saved-look restore invalidates
# the cache immediately without hashing every render frame.
static func equipped_profile(owner: Node, body: AnimatedSprite2D, hand: int = 0) -> Dictionary:
	if body == null:
		return {}
	var player: Node = body.get_parent()
	var world: Node = player.get("world") as Node if player != null else null
	var inventory: Node = world.get("inventory") as Node if world != null else null
	if inventory == null:
		return {}
	var item: GhostItemInstance = inventory.get_equipped("sword")
	if item == null or item.definition == null:
		return {}
	var key: String = item.presentation_key() + ":hand:" + str(hand)
	if str(owner.get_meta("v178_profile_key", "")) != key:
		owner.set_meta("v178_profile_key", key)
		owner.set_meta("v178_profile", weapon_profile(item.collector_appearance(), str(item.definition.item_id), hand))
	return owner.get_meta("v178_profile", {}) as Dictionary

# Both edges terminate at the exact authored point. All profiles stay
# slender and pointed, never recreate the old club-shaped twinblade heads.
static func edge_points(root: Vector2, tip: Vector2, base_width: float, p: Dictionary, side: float) -> PackedVector2Array:
	var axis: Vector2 = (tip - root).normalized()
	var normal: Vector2 = Vector2(-axis.y, axis.x)
	var w: float = base_width * float(p.get("width_scale", 1.0))
	var factors: Array[float] = [1.0, 0.95, 0.72]
	match int(p.get("shape", 0)):
		1: factors = [0.7, 1.0, 0.48] # leaf
		2: factors = [1.0, 0.68, 0.42] # needle
		3: factors = [0.8, 0.82, 0.90] # long sabre edge
		4: factors = [1.0, 0.55, 0.88] # sculpted waist
	factors[1] *= float(p.get("shoulder", 1.0))
	factors[2] *= float(p.get("taper", 1.0))
	return PackedVector2Array([root + normal * w * factors[0] * side, root.lerp(tip, 0.30) + normal * w * factors[1] * side, root.lerp(tip, 0.76) + normal * w * factors[2] * side, tip])

static func draw_grip(canvas: Node2D, start: Vector2, end: Vector2, width: float, p: Dictionary, phase: float=-1.0) -> void:
	var axis: Vector2 = (end - start).normalized()
	var normal: Vector2 = Vector2(-axis.y, axis.x)
	var tint: Color = p["grip"]
	var trim: Color = p.get("ornament_ink", p["accent"])
	var w: float = width * float(p.get("grip_width", 1.0))
	var style: int = int(p.get("grip_style", 0))
	var count: int = int(p.get("wrap_count", 5))
	canvas.draw_line(start, end, Color("211b29"), w + 1.6, true)
	canvas.draw_line(start, end, tint, w, true)
	draw_shaft_material(canvas,start,end,w,LEATHER_ART)
	draw_chrome_shaft(canvas,start,end,w,p,phase,0.48)
	# Rounded leather/metal cross section, lit consistently along the grip.
	canvas.draw_line(start - normal * w * 0.26, end - normal * w * 0.26, tint.lightened(0.20), maxf(0.55,w*0.19), true)
	canvas.draw_line(start + normal * w * 0.28, end + normal * w * 0.28, tint.darkened(0.36), maxf(0.55,w*0.22), true)
	for i in range(count):
		var at: Vector2 = start.lerp(end, float(i + 1) / float(count + 1))
		var n: Vector2 = normal * w * 0.43
		match style:
			0: # angled leather wrap
				canvas.draw_line(at - n, at + n + axis * 1.1, tint.darkened(0.32), 1.05, true)
				canvas.draw_line(at - n - axis * 0.45, at + n + axis * 0.65, tint.lightened(0.26), 0.55, true)
			1: # alternating metal collars
				canvas.draw_line(at - n, at + n, trim.darkened(0.12), 1.1 if i % 2 == 0 else 0.55, true)
			2: # crossed silk lacing
				canvas.draw_line(at - n - axis, at + n + axis, trim, 0.6, true)
				canvas.draw_line(at + n - axis, at - n + axis, trim.darkened(0.25), 0.6, true)
			3: # narrow central inlay
				canvas.draw_line(at - axis, at + axis, trim, 0.9, true)
			4: # riveted dark leather
				canvas.draw_circle(at + n * (0.55 if i % 2 == 0 else -0.55), 0.65, trim)
			5: # carved segmented grip
				canvas.draw_line(at - n, at + n, tint.darkened(0.4), 0.8, true)
				canvas.draw_line(at - n + axis, at + n + axis, tint.lightened(0.28), 0.5, true)
	# Tiny collars stay inside the handle endpoints; no protruding club heads.
	for at in [start.lerp(end, 0.07), start.lerp(end, 0.93)]:
		canvas.draw_line(at - normal * w * 0.59, at + normal * w * 0.59, trim.darkened(0.48), 2.0, true)
		canvas.draw_line(at - normal * w * 0.52 - axis * 0.40, at + normal * w * 0.52 - axis * 0.40, trim.lightened(0.20), 0.65, true)

static func draw_blade(canvas: Node2D, root: Vector2, tip: Vector2, width: float, p: Dictionary, phase: float = -1.0, draw_guard: bool = true) -> void:
	if root.distance_squared_to(tip) < 16.0 or p.is_empty():
		return
	var left: PackedVector2Array = edge_points(root, tip, width, p, -1.0)
	var right: PackedVector2Array = edge_points(root, tip, width, p, 1.0)
	var outline: PackedVector2Array = PackedVector2Array([left[0], left[1], left[2], tip, right[2], right[1], right[0]])
	var steel: Color = p["metal"]
	var shade: Color = p["shade"]
	var edge: Color = p["edge"]
	var accent: Color = p["accent"]
	canvas.draw_colored_polygon(outline, steel)
	canvas.draw_colored_polygon(PackedVector2Array([root, tip, right[2], right[1], right[0]]), shade)
	var time: float = float(Time.get_ticks_msec() % 3600000) / 1000.0 if phase < 0.0 else phase
	SURFACE.draw_surface(canvas, left, right, p, time)
	var palette: Array=p.get("blade_palette",[])
	if palette.size()>=2:
		# Saturated physical color inside the real blade outline; no hilt tint.
		for i in range(12):
			var u: float=float(i)/12.0
			var v: float=float(i+1)/12.0
			var l0: Vector2=SURFACE.at_edge(left,u)
			var l1: Vector2=SURFACE.at_edge(left,v)
			var r0: Vector2=SURFACE.at_edge(right,u)
			var r1: Vector2=SURFACE.at_edge(right,v)
			var ink: Color=GhostCosmeticRNGV152.sample_palette(palette,(u+v)*0.5)
			var face: PackedVector2Array=PackedVector2Array([l0,l1,r1,r0])
			if l1.distance_squared_to(r1)<0.001:
				face=PackedVector2Array([l0,l1,r0])
			elif l0.distance_squared_to(r0)<0.001:
				face=PackedVector2Array([l0,l1,r1])
			canvas.draw_colored_polygon(face,Color(ink.r,ink.g,ink.b,0.68))
	draw_material_blade(canvas,left,right,p,time)
	_draw_forged_bevels(canvas, left, right, p)
	# Broken highlights read as worn, ground steel, not a neon outline.
	for i in range(3):
		canvas.draw_line(left[i].lerp(left[i+1],0.07),left[i].lerp(left[i+1],0.95),edge.lerp(steel,0.28),0.66,true)
		canvas.draw_line(right[i],right[i+1],edge.lerp(shade,0.48),0.54,true)
	canvas.draw_line(root.lerp(tip,0.08), tip, edge.lerp(steel,0.48), 0.48, true)
	var axis: Vector2 = (tip - root).normalized()
	var normal: Vector2 = Vector2(-axis.y, axis.x)
	# Every etching is sampled from the real cross section, so narrow blades
	# cannot have floating markings. Separate from surface and glow rolls.
	var ink: Color = p.get("ornament_ink", accent)
	var count: int = int(p.get("etch_count", 3))
	var etch: int = int(p.get("etch_style", 0))
	for i in range(count):
		var u: float = 0.19 + float(i) * 0.57 / float(count)
		var l: Vector2 = SURFACE.at_edge(left, u)
		var r: Vector2 = SURFACE.at_edge(right, u)
		var at: Vector2 = l.lerp(r, 0.5)
		var extent: float = l.distance_to(r) * 0.22
		var mark: Color = ink.lerp(shade, 0.56)
		# Tiny recessed relief beneath the seeded marking, clipped to the face.
		if extent > 0.5:
			canvas.draw_line(at - normal*extent + axis*0.35,at + normal*extent + axis*0.35,edge.lerp(steel,0.55),0.42,true)
		match etch:
			0: canvas.draw_line(at - normal * extent, at + normal * extent, mark, 0.6, true)
			1: canvas.draw_polyline(PackedVector2Array([at - normal * extent - axis, at + axis, at + normal * extent - axis]), mark, 0.7, true)
			2: canvas.draw_circle(at, minf(0.85, extent), mark)
			3: canvas.draw_line(at - axis * 1.3, at + axis * 1.3, mark, 0.65, true)
			4: canvas.draw_polyline(PackedVector2Array([at - normal * extent, at + axis, at + normal * extent, at - axis, at - normal * extent]), mark, 0.55, true)
	if draw_guard:
		_draw_guard(canvas, root, axis, normal, width, p)

# Bevels are built strictly inside the same four-point outlines used by
# weapon glow and attachment guides; every seeded shape keeps its exact tip.
static func bevel_strip(left: PackedVector2Array, right: PackedVector2Array, segment: int, side: int) -> PackedVector2Array:
	var a: Vector2 = left[segment]
	var b: Vector2 = left[segment + 1]
	var c: Vector2 = right[segment]
	var d: Vector2 = right[segment + 1]
	var fraction: float = 0.14
	if side < 0:
		return PackedVector2Array([a,b,b.lerp(d,fraction),a.lerp(c,fraction)])
	return PackedVector2Array([c,d,d.lerp(b,fraction),c.lerp(a,fraction)])

static func _draw_forged_bevels(canvas: Node2D, left: PackedVector2Array, right: PackedVector2Array, p: Dictionary) -> void:
	var steel: Color = p["metal"]
	var shade: Color = p["shade"]
	var edge: Color = p["edge"]
	for segment in range(3):
		for side in [-1,1]:
			var strip: PackedVector2Array = bevel_strip(left,right,segment,side)
			var outside: Color = edge.lerp(steel,0.25) if side < 0 else steel.lerp(shade,0.25)
			var inside: Color = steel.lerp(shade,0.15) if side < 0 else shade
			# The final segment converges to one point. Use a triangle rather
			# than passing a duplicate-vertex quad to the triangulator.
			if segment == 2:
				canvas.draw_polygon(PackedVector2Array([strip[0],strip[1],strip[3]]),PackedColorArray([outside,outside,inside]))
			else:
				canvas.draw_polygon(strip,PackedColorArray([outside,outside,inside,inside]))

static func _draw_guard(canvas: Node2D, root: Vector2, axis: Vector2, normal: Vector2, width: float, p: Dictionary) -> void:
	var edge: Color = p["edge"]
	var trim: Color = p.get("ornament_ink", p["accent"])
	var span: float = width * float(p.get("guard_span", 1.0)) * 1.45
	var style: int = int(p.get("guard_style", 0))
	var inset: int = int(p.get("inset_style", 0))
	var size: float = minf(2.2, width * 0.42) * float(p.get("inset_scale", 1.0))
	canvas.draw_line(root - normal * span, root + normal * span, Color(p["shade"]).darkened(0.25), 2.8, true)
	canvas.draw_line(root - normal * span, root + normal * span, edge.darkened(0.28), 1.65, true)
	canvas.draw_line(root - normal * span * 0.88 - axis * 0.65, root + normal * span * 0.88 - axis * 0.65, edge.lerp(trim,0.3), 0.55, true)
	for side in [-1.0, 1.0]:
		var tip: Vector2 = root + normal * span * side
		var inner: Vector2 = root + normal * span * side * 0.42
		match style:
			0: canvas.draw_line(inner, tip, trim, 0.85, true)
			1: canvas.draw_polyline(PackedVector2Array([inner, tip - axis * 1.7, tip - axis * 3.0 + normal * side]), trim, 1.1, true)
			2: canvas.draw_polyline(PackedVector2Array([inner, tip + axis * 2.2, tip + axis * 4.0 - normal * side]), trim, 1.05, true)
			3: canvas.draw_colored_polygon(PackedVector2Array([inner, tip, tip - axis * 2.8, root - axis]), trim.darkened(0.15))
			4: canvas.draw_arc(inner, minf(span * 0.38, 2.8), axis.angle(), axis.angle() + PI * 1.65, 12, trim, 0.85, true)
			5: canvas.draw_polyline(PackedVector2Array([root, inner + axis * 2.0, tip, inner - axis * 2.0, root]), trim, 0.8, true)
			6: canvas.draw_polyline(PackedVector2Array([inner, tip - axis, tip + axis * 2.2]), trim, 1.0, true)
			7: canvas.draw_circle(tip, minf(1.35, width * 0.30), trim)
	if inset == 0:
		return
	var center: Vector2 = root - axis * 1.8
	match inset:
		1: canvas.draw_circle(center, size, trim)
		2: canvas.draw_colored_polygon(PackedVector2Array([center - axis * size, center + normal * size, center + axis * size, center - normal * size]), trim)
		3: canvas.draw_arc(center, size, 0.0, TAU, 16, trim, 0.8, true)
		4:
			canvas.draw_circle(center - normal * size * 0.6, size * 0.54, trim)
			canvas.draw_circle(center + normal * size * 0.6, size * 0.54, trim)
		5: canvas.draw_colored_polygon(PackedVector2Array([center + axis * size, center - axis * size + normal * size, center - axis * size - normal * size]), trim)
		6:
			canvas.draw_circle(center, size, trim.darkened(0.30))
			canvas.draw_circle(center - axis * size * 0.3, size * 0.42, trim.lightened(0.55))

# Distinct base silhouette families: Eclipse is a narrow needle, Rosemirror
# is a slender leaf with an ornate swept guard. Rolls still change widths/colors.
static func weapon_profile(look: Dictionary, item_id: String, hand: int = 0) -> Dictionary:
	var p: Dictionary = profile(look, hand)
	if p.is_empty():
		return p
	if item_id == "eclipse_twinblade_v170":
		p["shape"] = 2
		p["width_scale"] = float(p["width_scale"]) * 0.94
	elif item_id == "rosemirror_twinblade_v170":
		p["shape"] = 1
		p["width_scale"] = float(p["width_scale"]) * 1.02
		p["ornament"] = 6 + int(p["ornament"]) % 3
	elif item_id == "widowglass_twinblade_v231":
		p["shape"] = 2
		p["width_scale"] = float(p["width_scale"]) * 0.82
		p["guard_style"] = 4
	elif item_id == "cathedral_thorn_twinblade_v231":
		p["shape"] = 4
		p["width_scale"] = float(p["width_scale"]) * 1.17
		p["guard_style"] = 2
	elif item_id == "vesperthorn_dual_swords_v231":
		p["shape"] = 1
		p["width_scale"] = float(p["width_scale"]) * 0.92
		p["guard_style"] = 1
	elif item_id == "mourninglace_dual_daggers_v231":
		p["shape"] = 4
		p["width_scale"] = float(p["width_scale"]) * 1.10
		p["guard_style"] = 5
	elif item_id == "ivory_misericorde_v233":
		p["shape"] = 2
		p["width_scale"] = float(p["width_scale"]) * 0.72
		p["guard_style"] = 4
	elif item_id == "vesper_athame_v233":
		p["shape"] = 4
		p["width_scale"] = float(p["width_scale"]) * 0.89
		p["guard_style"] = 5
	elif item_id == "cathedral_dual_swords_v233":
		p["shape"] = 0
		p["width_scale"] = float(p["width_scale"]) * 0.79
		p["guard_style"] = 1
	elif item_id == "vesper_arming_sword_v235":
		p["shape"] = 0
		p["width_scale"] = float(p["width_scale"]) * 0.84
		p["guard_style"] = 1
	elif item_id == "thornveil_sabre_v235":
		p["shape"] = 1
		p["width_scale"] = float(p["width_scale"]) * 0.73
		p["guard_style"] = 2
	elif item_id == "ossuary_falchion_v235":
		p["shape"] = 4
		p["width_scale"] = float(p["width_scale"]) * 1.03
		p["guard_style"] = 4
	elif item_id == "cinderveil_dirk_v238":
		p["shape"] = 2
		p["width_scale"] = float(p["width_scale"]) * 0.72
		p["guard_style"] = 1
	elif item_id == "reliquary_knife_v238":
		p["shape"] = 1
		p["width_scale"] = float(p["width_scale"]) * 0.93
		p["guard_style"] = 5
	return p

# Single source for the target double-ended sword silhouette. Both equipped
# and display models use these exact endpoints, with no old crystal-head art.
static func twinblade_width(rose: bool) -> float:
	return 5.8 if rose else 4.6

static func twinblade_spans(grip: Vector2, tip: Vector2) -> Array[PackedVector2Array]:
	var rear: Vector2 = grip - (tip - grip) * 0.90
	return [PackedVector2Array([grip.lerp(tip, 0.16), tip]), PackedVector2Array([grip.lerp(rear, 0.18), rear])]

# Apply only to a weapon-specific CanvasItem, not the parent body.
static func apply_equipped_opacity(canvas: Node2D, body: AnimatedSprite2D) -> void:
	var player: Node = body.get_parent() if body != null else null
	var world: Node = player.get("world") as Node if player != null else null
	var inventory: Node = world.get("inventory") as Node if world != null else null
	var item: GhostItemInstance = inventory.get_equipped("sword") if inventory != null else null
	var away: bool = player != null and player.has_method("thrown_weapon_busy_v273") and bool(player.call("thrown_weapon_busy_v273"))
	canvas.self_modulate.a = 0.0 if away else (item.weapon_opacity() if item != null else 1.0)

# Only request animated surface redraws for the actual equipped weapon layer.
# Cached profiles are reused; no new rolls or per-frame hashing.
static func surface_is_animated(owner: Node, body: AnimatedSprite2D, hand: int = 0) -> bool:
	var p: Dictionary = equipped_profile(owner, body, hand)
	return not p.is_empty() and (bool(p.get("chrome",false)) or SURFACE.animated(int(p.get("surface_mode", 0))))
