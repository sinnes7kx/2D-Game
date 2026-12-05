extends RefCounted
## Room art gets a shared finish while effect materials and actor art retain their own render path.
const FILTER := preload("res://assets/effects/world_surface_finish.gdshader")
enum Finish { NONE, PROP, FOLIAGE, FIXTURE }
static var materials: Dictionary[int, ShaderMaterial] = {}

static func apply_room(room: Node2D) -> void:
	for node: Node in room.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.name == &"PaintedRoom" or sprite.texture == null or sprite.material != null or sprite.use_parent_material:
			continue
		if sprite.region_enabled or sprite.hframes > 1 or sprite.vframes > 1 or sprite.texture is AtlasTexture:
			continue
		var finish := classify(sprite.texture.resource_path)
		if finish != Finish.NONE:
			sprite.material = _material(finish)

	# These props submit their art through draw_texture_rect instead of a child sprite.
	for node: StaticBody2D in room.find_children("*", "StaticBody2D", true, false):
		var script: Script = node.get_script()
		if script == null or node.material != null or node.use_parent_material:
			continue
		match script.resource_path:
			"res://scripts/breakable_container_v241.gd":
				node.material = _material(Finish.PROP)
			"res://scripts/fellable_tree_v240.gd":
				if node.get("painted_tree") is Texture2D:
					node.material = _material(Finish.PROP)

static func classify(path: String) -> Finish:
	if not (path.begins_with("res://assets/world/") or path.begins_with("res://assets/props/") or path.begins_with("res://assets/tilesets/")):
		return Finish.NONE
	var base := path.get_file().to_lower()
	if path.contains("/residents/") and not base.contains("workstation"):
		return Finish.NONE
	if base.contains("glow") or base.contains("flame") or base.contains("emissive") or base.contains("concealed_wall"):
		return Finish.NONE
	if base.contains("pine") or base.contains("tree") or base.contains("fern") or base.contains("foliage"):
		return Finish.FOLIAGE
	if (base.contains("lantern") and not base.begins_with("lanternhaven_")) or base.contains("sconce"):
		return Finish.FIXTURE
	return Finish.PROP

static func _material(finish: Finish) -> ShaderMaterial:
	if materials.has(finish):
		return materials[finish]
	var material := ShaderMaterial.new()
	material.shader = FILTER
	match finish:
		Finish.FOLIAGE:
			material.set_shader_parameter("radius", 1.45)
			material.set_shader_parameter("edge_softness", 0.24)
			material.set_shader_parameter("color_strength", 0.27)
			material.set_shader_parameter("contrast", 0.81)
			material.set_shader_parameter("shadow_tint", Vector3(0.88, 0.86, 0.91))
		Finish.FIXTURE:
			material.set_shader_parameter("radius", 0.45)
			material.set_shader_parameter("edge_softness", 0.03)
			material.set_shader_parameter("color_strength", 0.06)
			material.set_shader_parameter("contrast", 0.98)
	materials[finish] = material
	return material
