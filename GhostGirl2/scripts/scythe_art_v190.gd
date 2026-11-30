extends RefCounted
const ART = preload("res://scripts/modular_weapon_art_v178.gd")
const SURFACE = preload("res://scripts/living_metal_v187.gd")
const FX = preload("res://scripts/anomalous_steel_fx_v180.gd")
const FX_LEVEL = preload("res://scripts/fx_intensity_v1924.gd")
const HAND = preload("res://scripts/dagger_thrust_v186.gd")
const FORGED = preload("res://scripts/forged_polearm_v255.gd")
const REAPER_SPAN: float = 86.0

static func matches(name: String) -> bool:
	return name.begins_with("scythe_") or name.begins_with("attack_scythe_")

static func source_frame(name: String, frame: int) -> int:
	var i: int = clampi(frame, 0, 7)
	if name.contains("_idle_"):
		return [0, 0, 1, 0, 0, 1, 0, 0][i]
	if name.contains("_walk_"):
		return [0, 1, 2, 1, 0, 1, 2, 1][i]
	return i

static func install(sprite: AnimatedSprite2D) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var frames: SpriteFrames = sprite.sprite_frames
	for value in frames.get_animation_names():
		var name: String = str(value)
		# A later equipment preview may share these SpriteFrames. Never
		# overwrite a diagonal body alias with a cardinal source.
		if not preload("res://scripts/ghost_diagonal_art_v247.gd").diagonal_name(name).is_empty():
			continue
		if not matches(name):
			continue
		var face: String = name.get_slice("_", name.get_slice_count("_") - 1)
		var source: String = "attack_unarmed_light_" + face
		if not frames.has_animation(source) or frames.get_frame_count(source) < 8:
			continue
		# Keep exact clip names, speed, frame durations and count; only replace
		# the baked weapon with the approved weapon-free body texture.
		for i in range(frames.get_frame_count(name)):
			var duration: float = frames.get_frame_duration(name, i)
			frames.set_frame(name, i, frames.get_frame_texture(source, source_frame(name, i)), duration)

static func span(name: String, frame: int, guides: Dictionary) -> PackedVector2Array:
	if not matches(name):
		return PackedVector2Array()
	var art = preload("res://scripts/ghost_diagonal_art_v247.gd")
	if art.is_guard_clip(name):
		return art.guard_base_span(name,frame,REAPER_SPAN)
	if not art.diagonal_name(name).is_empty():
		return art.heavy_attack_span(name,frame,REAPER_SPAN) if art.is_modular_combat_v294(name) else art.carried_span(name,frame,REAPER_SPAN,true)
	var face: String = name.get_slice("_", name.get_slice_count("_") - 1)
	var anchor: Vector2 = HAND.hand_anchor(face, source_frame(name, frame), 0 if face == "left" else 1)
	# At the back the hand can be hidden by hair. A behind-body shaft emerges
	# from the concealed grip instead of floating outside the silhouette.
	if anchor == Vector2.INF:
		if face != "back":
			return PackedVector2Array()
		anchor = Vector2(34, 27)
	var direction: Vector2 = Vector2(-0.55 if face == "left" else 0.55, -0.84)
	var guide_key: String = name.replace("_air_", "_") if name.contains("_air_") else name
	var rows: Array = guides.get(guide_key, [])
	if not rows.is_empty():
		var row: Array = rows[clampi(frame, 0, rows.size() - 1)]
		if row.size() == 4:
			var authored: Vector2 = Vector2(float(row[2]), float(row[3])) - Vector2(float(row[0]), float(row[1]))
			if authored.length_squared() > 16.0:
				direction = authored.normalized()
	return PackedVector2Array([anchor, anchor + direction.normalized() * REAPER_SPAN])

# Crescent cutting edge with exact pointed tip, and tapered spine. Independent
# curvature, blade span and depth retain a recognizable agricultural silhouette.
static func contours(head: Vector2, axis: Vector2, profile: Dictionary, side: float = 1.0) -> Array[PackedVector2Array]:
	var tangent: Vector2 = axis.normalized()
	var normal: Vector2 = Vector2(-tangent.y, tangent.x) * side
	var reach: float = 43.0 * float(profile.get("scythe_span", 1.0))
	var curve: float = float(profile.get("scythe_curve", 0.7))
	var depth: float = 8.0 * float(profile.get("width_scale", 1.0))
	var outside: PackedVector2Array = PackedVector2Array()
	var inside: PackedVector2Array = PackedVector2Array()
	for i in range(13):
		var u: float = float(i) / 12.0
		var center: Vector2 = head + normal * (reach * u) + tangent * (9.0 * sin(u * PI) - reach * curve * u * u)
		var thickness: float = depth * (0.55 + 0.45 * sin(u * PI)) * (1.0 - u)
		outside.append(center + tangent * thickness)
		inside.append(center - tangent * thickness * 0.65)
	return [outside, inside]

static func draw_scythe(canvas: Node2D, grip: Vector2, head: Vector2, p: Dictionary, look: Dictionary, colors: Array[Color], phase: float, side: float, glow: bool, glow_scale: float = 1.0) -> void:
	if p.is_empty() or grip.distance_squared_to(head) < 16.0:
		return
	var axis: Vector2 = (head - grip).normalized()
	var foot: Vector2 = grip - axis * 35.0
	var trim: Color = p["ornament_ink"]
	FORGED.draw_haft(canvas,foot,grip,head,3.6,p,phase)
	var edges: Array[PackedVector2Array] = contours(head, axis, p, side)
	var outer: PackedVector2Array = edges[0]
	var inner: PackedVector2Array = edges[1]
	for i in range(outer.size() - 1):
		var u: float = (float(i) + 0.5) / float(outer.size() - 1)
		var m0: Vector2 = outer[i].lerp(inner[i], 0.45)
		var m1: Vector2 = outer[i+1].lerp(inner[i+1], 0.45)
		var a: Color = SURFACE.surface_color(p, u, 0.25, phase)
		var b: Color = SURFACE.surface_color(p, u, 0.75, phase)
		if i == outer.size() - 2:
			canvas.draw_colored_polygon(PackedVector2Array([outer[i],outer[i+1],m0]), a)
			canvas.draw_colored_polygon(PackedVector2Array([m0,m1,inner[i]]), b)
		else:
			canvas.draw_colored_polygon(PackedVector2Array([outer[i],outer[i+1],m1,m0]), a)
			canvas.draw_colored_polygon(PackedVector2Array([m0,m1,inner[i+1],inner[i]]), b)
	ART.draw_crescent_material(canvas,outer,inner,p,phase)
	# Narrow ground bevel follows the real crescent, with no change to tip.
	for i in range(inner.size()-1):
		var a: Vector2 = inner[i]
		var b: Vector2 = inner[i+1]
		var c: Vector2 = a.lerp(outer[i],0.19)
		var d: Vector2 = b.lerp(outer[i+1],0.19)
		var steel: Color = SURFACE.surface_color(p,float(i)/12.0,0.66,phase)
		var edge: Color = Color(p["edge"]).lerp(steel,0.24)
		if i == inner.size()-2:
			canvas.draw_polygon(PackedVector2Array([a,b,c]),PackedColorArray([edge,edge,steel]))
		else:
			canvas.draw_polygon(PackedVector2Array([a,b,d,c]),PackedColorArray([edge,edge,steel,steel]))
	canvas.draw_polyline(outer, Color(p["shade"]).darkened(0.16), 0.8, true)
	canvas.draw_polyline(inner, Color(p["edge"]).lerp(p["metal"],0.32), 0.65, true)
	canvas.draw_line(head - axis * 3.5, head + axis * 3.5, Color(p["shade"]), 3.0, true)
	canvas.draw_line(head - axis * 2.5, head + axis * 2.5, trim.lerp(p["metal"],0.55), 0.85, true)
	if glow and glow_scale>0.0 and FX_LEVEL.intensity > 0.0:
		# Rose Reaper and Veilkeeper's Reaper: the actual curved cutting edge
		# remains readable even for seeded black / charcoal gradients.
		# This is emitted light only; do not recolor the metal or entire shaft.
		var rim: Color = reaper_edge_tint(colors, look, phase)
		var power: float = minf(FX_LEVEL.intensity, 2.0) * glow_scale * (0.90 + 0.10 * sin(phase * 1.65))
		canvas.draw_polyline(inner, Color(rim.r, rim.g, rim.b, 0.13 * power), 5.4, true)
		canvas.draw_polyline(inner, Color(rim.r, rim.g, rim.b, 0.34 * power), 2.25, true)
		canvas.draw_polyline(inner, Color(rim.r, rim.g, rim.b, 0.72 * power), 0.95, true)
		canvas.draw_polyline(outer, Color(rim.r, rim.g, rim.b, 0.22 * power), 1.35, true)
		canvas.draw_circle(inner[inner.size() - 1], 2.5, Color(rim.r, rim.g, rim.b, 0.25 * power))
		FX.draw_edge(canvas, inner, colors, look, phase, 1.20*glow_scale)

static func reaper_edge_tint(colors: Array[Color], look: Dictionary, phase: float) -> Color:
	# At low material brightness, scythe light still reads as silver-rose
	# emission. The seeded gradient remains the pigment source and is intact.
	var pigment: Color = FX.color_at(colors, look, 0.68, phase)
	return pigment.lerp(Color("e5dce8"), 0.50)

