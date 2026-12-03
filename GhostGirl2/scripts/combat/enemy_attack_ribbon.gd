extends RefCounted
## Low-opacity ground tells and short weapon trails. All sizes belong to the
## caller's attack profile. These meshes have no collision or combat callbacks.

static var bands: Dictionary = {}
static var lane: ArrayMesh

static func warning_sweep(canvas: CanvasItem, at: Vector2, axis: float, reach: float, half: float, progress: float, ink: Color) -> void:
	var tension := smoothstep(0.0, 1.0, progress)
	_band(canvas, at, axis, reach, half, false, Color(ink, ink.a * (0.32 + tension * 0.68)))

static func warning_lane(canvas: CanvasItem, at: Vector2, direction: Vector2, reach: float, half_width: float, progress: float, ink: Color) -> void:
	if lane == null:
		lane = _lane_mesh()
	var facing := direction.normalized()
	var transform := Transform2D(facing * reach, facing.orthogonal() * half_width, at)
	canvas.draw_mesh(lane, null, transform, Color(ink, ink.a * lerpf(0.38, 1.0, clampf(progress, 0.0, 1.0))))

static func strike(canvas: CanvasItem, at: Vector2, axis: float, reach: float, half: float, phase: float, ink: Color) -> void:
	var progress := clampf(phase, 0.0, 1.0)
	var alpha := (1.0 - smoothstep(0.16, 1.0, progress)) * 0.65
	_band(canvas, at, axis + (progress - 0.5) * 0.26, reach * lerpf(0.86, 1.0, progress), half, true, Color(ink, alpha))

static func wave(canvas: CanvasItem, at: Vector2, radius: float, half_width: float, ink: Color) -> void:
	var mesh := _band_mesh(PI, true, 1.0 - (half_width * 2.0) / maxf(radius + half_width, 1.0))
	canvas.draw_mesh(mesh, null, Transform2D(0.0, Vector2.ONE * (radius + half_width), 0.0, at), ink)

static func _band(canvas: CanvasItem, at: Vector2, axis: float, radius: float, half: float, trail: bool, ink: Color) -> void:
	if radius <= 0.0 or ink.a <= 0.0:
		return
	var mesh := _band_mesh(half, trail)
	canvas.draw_mesh(mesh, null, Transform2D(axis, Vector2.ONE * radius, 0.0, at), ink)

static func _band_mesh(half: float, thin: bool, inner: float = 0.0) -> ArrayMesh:
	# Round only the wave width to keep the runtime mesh cache bounded.
	var snapped_inner := clampf(snappedf(inner, 0.05), 0.0, 0.95)
	var key := Vector3(half, float(thin), snapped_inner)
	if bands.has(key):
		return bands[key]
	var rings := PackedFloat32Array([0.0, 0.48, 0.77, 0.92, 0.98, 1.0])
	var opacity := PackedFloat32Array([0.06, 0.10, 0.23, 0.50, 0.75, 0.08])
	if thin:
		rings = PackedFloat32Array([0.54, 0.68, 0.83, 0.93, 0.985, 1.0])
		opacity = PackedFloat32Array([0.0, 0.065, 0.26, 0.63, 1.0, 0.0])
	if snapped_inner > 0.0:
		for i in range(rings.size()):
			rings[i] = lerpf(snapped_inner, 1.0, float(i) / float(rings.size() - 1))
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var segments := maxi(16, ceili(half * 16.0))
	for column in range(segments + 1):
		var u := float(column) / segments
		var axis := Vector2.from_angle(lerpf(-half, half, u))
		var taper := 1.0 if is_equal_approx(half, PI) else pow(maxf(sin(u * PI), 0.0), 0.40 if thin else 0.22)
		for index in range(rings.size()):
			vertices.append(axis * rings[index])
			var tone := lerpf(0.64, 1.0, float(index) / 5.0)
			colors.append(Color(tone, tone, tone, opacity[index] * taper))
			if column < segments and index < rings.size() - 1:
				var p := column * rings.size() + index
				var next := p + rings.size()
				indices.append_array(PackedInt32Array([p, next, p + 1, next, next + 1, p + 1]))
	var mesh := _mesh(vertices, colors, indices)
	bands[key] = mesh
	return mesh

static func _lane_mesh() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var columns := [0.0, 0.10, 0.56, 0.93, 1.0]
	var across := [-1.0, -0.85, -0.37, 0.0, 0.37, 0.85, 1.0]
	var strength := [0.02, 0.48, 0.18, 0.50, 0.18, 0.48, 0.02]
	for col in range(columns.size()):
		var end_fade: float = [0.02, 0.68, 0.83, 1.0, 0.01][col]
		var taper: float = [0.46, 0.88, 1.0, 0.89, 0.58][col]
		for row in range(across.size()):
			vertices.append(Vector2(columns[col], across[row] * taper))
			colors.append(Color(1.0, 1.0, 1.0, strength[row] * end_fade))
			if col < columns.size() - 1 and row < across.size() - 1:
				var p := col * across.size() + row
				var next := p + across.size()
				indices.append_array(PackedInt32Array([p, next, p + 1, next, next + 1, p + 1]))
	return _mesh(vertices, colors, indices)

static func _mesh(vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh
