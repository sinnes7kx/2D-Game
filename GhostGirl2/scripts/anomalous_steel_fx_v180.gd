extends RefCounted
## Shared animated color and blade-local motif renderer. All effects are cosmetic.
const FX_LEVEL = preload("res://scripts/fx_intensity_v1924.gd")
const PALETTE = preload("res://scripts/cosmetic_rng_v152.gd")

static func color_at(colors: Array[Color], look: Dictionary, t: float, time: float) -> Color:
	if colors.is_empty():
		return Color.WHITE
	var prism: bool = bool(look.get("prism", false))
	var mode: int = 2 if prism else 0
	var speed: float = float(look.get("palette_speed", look.get("shift_rate", 0.1)))
	var direction: float = float(look.get("palette_direction", 1.0))
	var phase: float = time * speed * direction
	var spread: float = float(look.get("palette_span", 1.0))
	var offset: float = float(look.get("palette_offset", 0.0))
	var pulse: float = float(look.get("palette_pulse", 0.15))
	var smooth: bool = int(look.get("palette_curve", 0)) != 1
	var u: float = t * spread + offset
	var cycle: bool = false
	var anomaly: bool = int(look.get("material", 0)) == 6 or int(look.get("particle_tier", 0)) == 6
	match mode:
		2:
			u += phase
			cycle = true
		3:
			u += sin(phase * TAU) * 0.33
			cycle = true
		4:
			u += 0.5 + 0.5 * sin(phase * TAU + offset)
			cycle = true
		5:
			u += phase * 0.5
			cycle = true
		6:
			u += phase + sin(t * TAU + phase * TAU) * 0.25
			cycle = true
	if anomaly and prism:
		# Anomaly has a more unusual wave, but NEVER rotates the HSV hue wheel.
		u += phase * 0.7 + sin(t * TAU * spread + phase * TAU) * 0.18
		cycle = true
	var ink: Color = PALETTE.sample_palette(colors, u if cycle else t, cycle, smooth)
	if mode == 1:
		ink = ink.lerp(Color.WHITE, (0.5 + 0.5 * sin(phase * TAU)) * pulse)
	elif mode == 5:
		ink = ink.lerp(Color.WHITE, pow(maxf(0.0, sin((t - phase) * TAU)), 5.0) * pulse)
	if prism and int(look.get("special_effect",0))==0 and int(look.get("region_rank", 0)) > 0:
		var local: Color = look.get("region_color", Color.WHITE)
		var dusk: Color = look.get("region_shadow", Color.WHITE)
		var wave: float = 0.5 + 0.5 * sin(time * 1.7 + t * TAU)
		ink = ink.lerp(local.lerp(dusk, wave), 0.18 + 0.08 * float(look["region_rank"]))
	return ink

# Brightness motion remains visible even when all six palette stops match.
# Continuous render-time phase; independent of physical sprite frame changes.
static func edge_shimmer(u: float,time: float,tier: int,prismatic: bool) -> float:
	var speed: float=0.24 if prismatic else (0.16+float(clampi(tier,0,6))*0.012)
	var crest: float=pow(0.5+0.5*cos((u-time*speed)*TAU),4.0)
	var secondary: float=pow(0.5+0.5*cos((u-time*speed+0.48)*TAU),5.0)
	return 0.48+0.67*crest+0.18*secondary

# A narrow lit core remains readable even with charcoal/near-black seeded hues.
# Keep the broad bloom in the exact seeded color; only the narrow core is lit.
static func edge_core_color(ink: Color, look: Dictionary) -> Color:
	var eligible: bool = int(look.get("special_effect", 0)) > 0 or bool(look.get("prism", false)) or bool(look.get("rainbow", false))
	return ink.lerp(Color.WHITE, 0.46 if eligible else 0.34)

static func edge_core_opacity(look: Dictionary) -> float:
	var eligible: bool = int(look.get("special_effect", 0)) > 0 or bool(look.get("prism", false)) or bool(look.get("rainbow", false))
	return 0.62 if eligible else 0.48

static func draw_edge(canvas: Node2D, path: PackedVector2Array, colors: Array[Color], look: Dictionary, time: float, strength: float = 1.0, details: bool = true) -> void:
	if path.size() < 2 or FX_LEVEL.intensity <= 0.0:
		return
	var tier: int = maxi(int(look.get("material", 0)), int(look.get("particle_tier", 0)))
	var motif: int = int(look.get("glow_motif", 0))
	var region_rank: int = int(look.get("region_rank", 0))
	var power: float = clampf(strength, 0.0, 1.35)
	var protected_top: bool = bool(look.get("prism", false))
	if protected_top:
		power = minf(2.4, power * (1.85 if bool(look.get("rainbow", false)) else 1.50))
	elif bool(look.get("six_white", false)):
		power = minf(2.0, power * 1.55)
	if power <= 0.0:
		return
	var length: float=path_length(path)
	if length<=0.001:
		return
	var covered: float=0.0
	for i in range(path.size()-1):
		var section: float=path[i].distance_to(path[i+1])
		if section<=0.001:
			continue
		var samples: int=clampi(ceili(section/4.0),1,24)
		for j in range(samples):
			var u: float=(covered+section*(float(j)+0.5)/float(samples))/length
			var a: Vector2=path[i].lerp(path[i+1],float(j)/float(samples))
			var b: Vector2=path[i].lerp(path[i+1],float(j+1)/float(samples))
			var ink: Color = color_at(colors, look, u, time)
			# Layered soft bloom and a bright metal-following core. Independent of
			# particle motion; no flat opaque rectangle over the weapon.
			var shimmer: float = edge_shimmer(u,time,tier,protected_top)
			var core: Color = edge_core_color(ink, look)
			canvas.draw_line(a, b, Color(ink.r, ink.g, ink.b, FX_LEVEL.edge_alpha(canvas, 0.025 * power)), 8.0, true)
			canvas.draw_line(a, b, Color(ink.r, ink.g, ink.b, FX_LEVEL.edge_alpha(canvas, 0.075 * power)), 5.0, true)
			canvas.draw_line(a, b, Color(ink.r, ink.g, ink.b, FX_LEVEL.edge_alpha(canvas, 0.19 * power * shimmer)), 2.8, true)
			canvas.draw_line(a, b, Color(core.r, core.g, core.b, FX_LEVEL.edge_alpha(canvas, edge_core_opacity(look) * power * shimmer)), 1.05, true)
		covered+=section
	if not details:
		return
	var category: int = int(look.get("special_effect",0))
	if category>0:
		_draw_drop_category(canvas,path,colors,look,time,power,category)
		if protected_top:
			_draw_prismatic_glints(canvas,path,colors,look,time,power)
		return
	var axis: Vector2 = path_tangent(path,0.5)
	var normal: Vector2 = axis.orthogonal()
	if protected_top:
		for j in range(2 + mini(tier, 3)):
			var u: float = fposmod(float(j) * 0.23 + time * (0.13 + float(motif) * 0.018), 1.0)
			var p: Vector2 = point_on_path(path, u)
			axis=path_tangent(path,u)
			normal=axis.orthogonal()
			var ink: Color = color_at(colors, look, u, time)
			ink = ink.lerp(Color.WHITE, 0.24)
			ink.a = FX_LEVEL.edge_alpha(canvas, sin(u * PI) * 0.55)
			var wiggle: Vector2 = normal * sin(u * TAU * 2.0 + time * 3.0) * 3.0
			match motif:
				0: canvas.draw_circle(p, 1.3, ink)
				1: canvas.draw_line(p - normal * 3.0, p + normal * 3.0, ink, 1.0, true)
				2: canvas.draw_colored_polygon(PackedVector2Array([p, p + wiggle + axis * 2.0, p + wiggle - axis * 2.0]), ink)
				3: canvas.draw_polyline(PackedVector2Array([p - axis * 3.0, p + wiggle, p + axis * 3.0]), ink, 1.0, true)
				4: canvas.draw_arc(p, 2.5, time, time + PI, 10, ink, 1.0, true)
				5: canvas.draw_line(p - axis * 5.0, p + axis * 2.0, ink, 1.4, true)
				6:
					canvas.draw_line(p - normal * 3.0, p + normal * 3.0, ink, 1.0, true)
					canvas.draw_line(p - axis * 3.0, p + axis * 3.0, ink, 1.0, true)
				7: canvas.draw_circle(p + wiggle, 1.7, ink)
			if bool(look.get("rainbow", false)):
				canvas.draw_arc(p + wiggle, 4.0, time, time + PI * 1.3, 12, ink, 1.1, true)
				canvas.draw_circle(p - wiggle, 1.1, ink)
			if tier == 6:
				canvas.draw_line(p + wiggle * 1.8, p - wiggle * 1.8 + axis * 2.0, ink, 0.9, true)

	else:
		_draw_tier_detail(canvas,path,colors,look,time,power,tier)
	if protected_top or bool(look.get("six_white", false)):
		for k in range(3):
			var u: float = fposmod(time * 0.19 + float(k) * 0.31, 1.0)
			var p: Vector2 = point_on_path(path, u)
			axis=path_tangent(path,u)
			normal=axis.orthogonal()
			var flash: float = pow(maxf(0.0, sin(time * 3.5 + float(k) * 2.4)), 5.0)
			var ink: Color = color_at(colors, look, u, time).lerp(Color.WHITE, 0.75)
			ink.a = FX_LEVEL.edge_alpha(canvas, flash * 0.85 * strength)
			canvas.draw_line(p - axis * 3.5, p + axis * 3.5, ink, 1.0, true)
			canvas.draw_line(p - normal * 3.5, p + normal * 3.5, ink, 1.0, true)

	# A distinct local signature accompanies the independent original motif.
	if region_rank > 0:
		var local: Color = look.get("region_color", Color.WHITE)
		var region: String = str(look.get("region", ""))
		for i in range(region_rank + 1):
			var u: float = fposmod(time * 0.16 + float(i) / float(region_rank + 1), 1.0)
			var p: Vector2 = point_on_path(path, u)
			axis=path_tangent(path,u)
			normal=axis.orthogonal()
			local.a = FX_LEVEL.edge_alpha(canvas, sin(u * PI) * 0.34)
			match region:
				"moonwake_crypt":
					canvas.draw_arc(p + normal * 2.0, 3.0, time, time + PI, 10, local, 1.1, true)
				"hollow_veil_moor":
					canvas.draw_line(p - axis * 4.0 + normal * 3.0, p + axis * 2.0 + normal * 3.0, local, 2.2, true)
				"ashglass_vault":
					canvas.draw_polyline(PackedVector2Array([p - axis * 3.0, p + normal * 3.0, p + axis * 2.0]), local, 1.3, true)
				"briar_hollow":
					canvas.draw_colored_polygon(PackedVector2Array([p, p + normal * 4.0 - axis * 2.0, p + normal * 3.0 + axis * 2.0]), local)
				"observatory":
					canvas.draw_line(p - axis * 3.0, p + axis * 3.0, local, 1.0, true)
					canvas.draw_line(p - normal * 3.0, p + normal * 3.0, local, 1.0, true)
				"lily_pond":
					canvas.draw_arc(p, 2.8, 0.0, TAU, 12, local, 0.9, true)

	draw_signature(canvas, path, colors, look, time)

# Shared Collector's Lens / held weapon illumination. Paths are in the
# caller's local weapon coordinates, not the character's world coordinates.
static func blade_light_strength(look: Dictionary, scale: float) -> float:
	return maxf(0.0, float(look.get("glow_strength", 1.0)) * scale)

static func draw_blade_light(canvas: Node2D, paths: Array[PackedVector2Array], colors: Array[Color], look: Dictionary, time: float, scale: float) -> void:
	if scale <= 0.0 or FX_LEVEL.intensity <= 0.0:
		return
	var strength: float = blade_light_strength(look, scale)
	if strength <= 0.0:
		return
	for i in range(paths.size()):
		var path: PackedVector2Array = paths[i]
		if path.size() < 2:
			continue
		draw_edge(canvas, path, colors, look, time, strength, i % 2 == 0)
		var beads: int=clampi(ceili(path_length(path)/9.0),2,10)
		for j in range(beads):
			var u: float=0.12+0.8*float(j)/float(beads-1)
			var at: Vector2 = point_on_path(path, u)
			var ink: Color = color_at(colors, look, u, time).lerp(Color.WHITE, 0.25)
			canvas.draw_circle(at, 6.0, Color(ink.r, ink.g, ink.b, FX_LEVEL.edge_alpha(canvas, 0.055 * scale)))
			canvas.draw_circle(at, 2.5, Color(ink.r, ink.g, ink.b, FX_LEVEL.edge_alpha(canvas, 0.19 * scale)))
			var shimmer: float=edge_shimmer(u,time,int(look.get("material",0)),bool(look.get("prism",false)))
			canvas.draw_circle(at, 0.9, Color(ink.r, ink.g, ink.b, FX_LEVEL.edge_alpha(canvas, 0.48 * scale * shimmer)))

# Distance-based samples keep effects moving at even speed over irregular
# polygons and closed weapon-head outlines. Degenerate edges are skipped.
static func path_length(path: PackedVector2Array) -> float:
	var total: float=0.0
	for i in range(path.size()-1):
		total+=path[i].distance_to(path[i+1])
	return total

static func path_sample(path: PackedVector2Array,u: float) -> Dictionary:
	if path.is_empty():
		return {"point":Vector2.ZERO,"tangent":Vector2.ZERO}
	var total: float=path_length(path)
	if total<=0.001:
		return {"point":path[0],"tangent":Vector2.ZERO}
	var remaining: float=clampf(u,0.0,1.0)*total
	var last_axis: Vector2=Vector2.ZERO
	for i in range(path.size()-1):
		var delta: Vector2=path[i+1]-path[i]
		var length: float=delta.length()
		if length<=0.001:
			continue
		last_axis=delta/length
		if remaining<=length:
			return {"point":path[i]+last_axis*remaining,"tangent":last_axis}
		remaining-=length
	return {"point":path[-1],"tangent":last_axis}

static func point_on_path(path: PackedVector2Array,u: float) -> Vector2:
	return path_sample(path,u)["point"]

static func path_tangent(path: PackedVector2Array,u: float) -> Vector2:
	return path_sample(path,u)["tangent"]

static func signature_kind(look: Dictionary) -> int:
	var sig: int = int(look.get("signature", 0))
	if not bool(look.get("prism", false)):
		return 0
	if bool(look.get("rainbow", false)):
		return 5
	if maxi(int(look.get("material", 0)), int(look.get("particle_tier", 0))) == 6:
		return 10
	if sig == 4:
		return 6 + clampi(int(look.get("signature_variant", 0)), 0, 3)
	return sig

static func draw_signature(canvas: Node2D, path: PackedVector2Array, colors: Array[Color], look: Dictionary, time: float,scale: float=1.0) -> void:
	if path.size() < 2 or scale<=0.0:
		return
	var kind: int = signature_kind(look)
	if kind == 0:
		return
	if path_length(path)<=0.001:
		return
	for i in range(3):
		var u: float = 0.12 + 0.76 * fposmod(time * 0.16 + float(i) / 3.0, 1.0)
		var sample: Dictionary=path_sample(path,u)
		var center: Vector2=sample["point"]
		var axis: Vector2=sample["tangent"]
		var normal: Vector2=axis.orthogonal()
		var ink: Color = color_at(colors, look, u, time).lerp(Color.WHITE, 0.22)
		ink.a = FX_LEVEL.edge_alpha(canvas, (0.38 + 0.14 * sin(u * PI))*scale)
		var offset: Vector2 = normal * (2.5 + 1.5 * sin(time * 2.0 + float(i)))
		var p: Vector2 = center + offset
		match kind:
			1:
				canvas.draw_polyline(PackedVector2Array([center-axis*3.0,p,center+axis*2.0]),ink,1.0,true)
			2:
				canvas.draw_arc(p,3.3,time,time+PI*1.5,12,ink,1.0,true)
			3:
				canvas.draw_line(p-axis*3.0,p+axis*3.0,ink,1.0,true)
				canvas.draw_line(p-normal*2.6,p+normal*2.6,ink,1.0,true)
			5:
				canvas.draw_arc(p,3.7,time,time+PI*1.2,14,ink,1.1,true)
				canvas.draw_circle(center,0.9,ink)
			6:
				canvas.draw_polyline(PackedVector2Array([center-axis*4.0,p-axis,p+axis,center+axis*4.0]),ink,1.0,true)
			7:
				canvas.draw_circle(p,1.5,ink)
				canvas.draw_line(p-axis*3.0,p,ink,0.8,true)
			8:
				canvas.draw_arc(p,2.0+1.6*sin(u*PI),0.0,TAU,14,ink,0.9,true)
			9:
				canvas.draw_colored_polygon(PackedVector2Array([center,p-axis*2.0,p+normal*1.5,p+axis*2.0]),ink)
			10:
				var zig: Vector2 = normal * sin(time*2.4+float(i)*2.0)*3.0
				canvas.draw_polyline(PackedVector2Array([center-axis*4.0,p-axis*2.0,p+zig,center+axis*4.0]),ink,1.1,true)
				ink.a *= 0.65
				canvas.draw_circle(p+zig,1.2,ink)

# Lower tiers have different silhouettes and cadence, not merely more dots.
# The existing highest-tier and Mythic/Moonfall effects are untouched.
static func _draw_tier_detail(canvas: Node2D,path: PackedVector2Array,colors: Array[Color],look: Dictionary,time: float,power: float,tier: int) -> void:
	if path_length(path)<=0.001:
		return
	if tier == 0:
		return # Plain polished edge.
	var count: int = 1 if tier <= 2 else (2 if tier <= 4 else 3)
	for j in range(count):
		var u: float = fposmod(time*(0.075+float(tier)*0.012)+float(j)/float(count),1.0)
		var sample: Dictionary=path_sample(path,u)
		var p: Vector2=sample["point"]
		var axis: Vector2=sample["tangent"]
		var n: Vector2=axis.orthogonal()
		var ink: Color = color_at(colors,look,u,time).lerp(Color.WHITE,0.36)
		var alpha: float = FX_LEVEL.edge_alpha(canvas,sin(u*PI)*power*0.70)
		ink.a = alpha
		match 1 + posmod(int(look.get("glow_motif", 0)), 4):
			1: # A passing silver glint.
				canvas.draw_line(p-axis*3.0,p+axis*3.0,ink,1.5,true)
			2: # A small luminous bead with a soft halo.
				canvas.draw_circle(p,4.0,Color(ink.r,ink.g,ink.b,alpha*0.13))
				canvas.draw_circle(p,1.4,ink)
			3: # A small arc, bound to the edge.
				canvas.draw_arc(p, 3.5, 0.0, PI, 12, ink, 1.0, true)
			4: # Quiet motes.
				canvas.draw_circle(p + n * 2.5, 1.25, ink)
			5: # Ethereal wisps, not a fast swarm.
				var drift: Vector2 = p+n*sin(time*0.55+float(j)*2.1)*5.0
				canvas.draw_circle(drift,6.0,Color(ink.r,ink.g,ink.b,alpha*0.10))
				canvas.draw_line(drift-axis*5.0,drift,Color(ink.r,ink.g,ink.b,alpha*0.45),2.1,true)
				canvas.draw_circle(drift,2.0,ink)

# All eight categories are available to every successful effect roll.
# Same shared edge paths, palette and geometry in the world and inspect view.
static func _draw_drop_category(canvas: Node2D,path: PackedVector2Array,colors: Array[Color],look: Dictionary,time: float,power: float,category: int) -> void:
	if path_length(path)<=0.001:
		return
	var count: int = 4 if category in [4,7] else 3
	var pulse: float = 0.72+0.20*sin(time*TAU/2.8)
	for i in range(count):
		var u: float = fposmod(time*(0.075+float(category)*0.008)+float(i)/float(count),1.0)
		var sample: Dictionary=path_sample(path,u)
		var p: Vector2=sample["point"]
		var axis: Vector2=sample["tangent"]
		var normal: Vector2=axis.orthogonal()
		var ink: Color = color_at(colors,look,u,time).lerp(Color.WHITE,0.28)
		ink.a=FX_LEVEL.edge_alpha(canvas,sin(u*PI)*power*pulse*0.52)
		var w: float = sin(u*TAU*2.0+time*2.1)*3.2
		match category:
			1: # Glow
				draw_halo(canvas,p,ink,3.8)
			2: # Pulse
				draw_halo(canvas,p,ink,2.6+1.6*pulse)
				canvas.draw_arc(p,2.1+2.0*pulse,0.0,TAU,14,ink,0.8,true)
			3: # Arcs
				canvas.draw_arc(p,3.2,time*1.1,time*1.1+PI*1.4,12,ink,1.0,true)
			4: # Motes
				canvas.draw_circle(p+normal*w,1.15,ink)
				draw_halo(canvas,p+normal*w,ink,2.4)
			5: # Zigzag
				canvas.draw_polyline(PackedVector2Array([p-axis*5.0,p-axis*2.0+normal*w,p+axis*1.0-normal*w,p+axis*5.0]),ink,1.0,true)
			6: # Ribbons
				var ribbon: PackedVector2Array = []
				for j in range(9):
					var t: float = float(j)/8.0
					ribbon.append(p+axis*(t-0.5)*12.0+normal*sin(t*TAU+time*1.7+float(i))*2.7*sin(t*PI))
				canvas.draw_polyline(ribbon,ink,1.1,true)
			7: # Sparks
				ink.a*=pow(0.5+0.5*sin(time*2.0+float(i)*2.399),3.0)
				canvas.draw_line(p-axis*2.8,p+axis*2.8,ink,1.0,true)
				canvas.draw_line(p-normal*2.3,p+normal*2.3,ink,0.9,true)
			8: # Soft flare
				canvas.draw_line(p-axis*5.0,p+axis*5.0,ink,1.35,true)
				draw_halo(canvas,p,ink,4.2)
		if bool(look.get("prism",false)):
			var glint: Color = ink.lerp(Color.WHITE,0.5)
			glint.a=ink.a*0.5
			canvas.draw_circle(p+normal*w*0.65,0.85,glint)

static func draw_halo(canvas: Node2D,p: Vector2,ink: Color,radius: float) -> void:
	canvas.draw_circle(p,radius,Color(ink.r,ink.g,ink.b,ink.a*0.13))
	canvas.draw_circle(p,radius*0.5,Color(ink.r,ink.g,ink.b,ink.a*0.35))
	canvas.draw_circle(p,0.95,ink)

# Prismatic adds a fine, softly breathing glint to ANY rolled category.
# Sample only the six rolled colors: no regional tint or HSV rainbow wheel.
static func _draw_prismatic_glints(canvas: Node2D,path: PackedVector2Array,colors: Array[Color],look: Dictionary,time: float,power: float) -> void:
	if path_length(path)<=0.001:
		return
	for i in range(3):
		var u: float = 0.1+0.8*fposmod(time*0.095+float(i)/3.0,1.0)
		var sample: Dictionary=path_sample(path,u)
		var at: Vector2=sample["point"]
		var axis: Vector2=sample["tangent"]
		var normal: Vector2=axis.orthogonal()
		var pulse: float = pow(0.5+0.5*sin(time*1.6+float(i)*2.399),4.0)
		var ink: Color = color_at(colors,look,u,time).lerp(Color.WHITE,0.52)
		ink.a=FX_LEVEL.edge_alpha(canvas,minf(0.85,pulse*power*0.42))
		var radius: float = 1.1+1.5*pulse
		canvas.draw_line(at-axis*radius,at+axis*radius,ink,0.9,true)
		canvas.draw_line(at-normal*radius*0.75,at+normal*radius*0.75,ink,0.8,true)
		draw_halo(canvas,at,ink,3.0)
