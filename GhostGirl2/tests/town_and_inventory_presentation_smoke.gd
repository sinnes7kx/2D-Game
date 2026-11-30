extends SceneTree
const TOWN = preload("res://scenes/rooms/lanternhaven.tscn")
const PLAYER = preload("res://scenes/player.tscn")
const EQUIPMENT = preload("res://scenes/equipment_panel.tscn")
const GRID = preload("res://scripts/inventory_grid.gd")
const INVENTORY = preload("res://scripts/inventory.gd")
const AMBIENCE = preload("res://scripts/atmosphere_settings_v278.gd")
const MARKS = preload("res://scripts/world/ground_footprints.gd")
const MATERIAL = preload("res://scripts/gothic_material_v274.gd")
const SCORE = preload("res://scripts/world/continuous_score_v315.gd")
const ORIGINAL_TOWN = preload("res://assets/audio/lanternhaven_home_v316.wav")
const ROAD = preload("res://scenes/rooms/westwood_road.tscn")
const CONTAINER = preload("res://scripts/breakable_container_v241.gd")
const POPUP = preload("res://scenes/item_compare_popup.tscn")
const SERAPH = preload("res://items/seraph_reaper_v292.tres")
const TWINBLADE = preload("res://items/eclipse_twinblade_v170.tres")

class Walker extends Node2D:
	var grounded := true
	func can_leave_footprints() -> bool:
		return grounded

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	if not _forge_and_score():
		_fail("Forge art, intermittent audio, ambience mute or town loop")
		return
	if not _workstation_textures():
		_fail("Workstation raster size, original anchor or transparent edges")
		return
	if not _footprints():
		_fail("Footprint ground gating, alternating feet, fade or teleport guard")
		return
	if not _inventory():
		_fail("Inventory preview resource isolation, footprint feedback or readable icon fit")
		return
	if not _road_props():
		_fail("Road prop textures, footprint or breakable contract")
		return
	if not _tooltip():
		_fail("Compact tooltip shortcut removal, Seraph bounds or comparison reset")
		return
	print("PASS: town presentation, footprints, inventory, roadside containers and tooltip art")
	quit(0)

func _road_props() -> bool:
	var road := ROAD.instantiate()
	var backdrop: Sprite2D = road.get_node("PaintedRoom")
	var surface: ShaderMaterial = backdrop.material as ShaderMaterial
	var valid: bool = surface != null
	if surface != null:
		var mask: Texture2D = surface.get_shader_parameter("surface_mask")
		var atlas: Texture2D = surface.get_shader_parameter("materials")
		valid = valid and mask.get_size() == Vector2(750,400) and atlas.resource_path.ends_with("lanternhaven_material_atlas.png")
		valid = valid and surface.get_shader_parameter("world_extent") == Vector2(3000,1600)
		var mask_image: Image = mask.get_image()
		var road_pixel: Color = mask_image.get_pixel(375,225)
		var outside_pixel: Color = mask_image.get_pixel(375,25)
		valid = valid and road_pixel.r > 0.5 and road_pixel.g > 0.5 and outside_pixel.r < 0.01
	var props: Node2D = road.get_node("Gameplay/BreakableContainers")
	valid = valid and props.get_child_count() == 6 and props.y_sort_enabled
	for prop in props.get_children():
		var shape: CollisionShape2D = prop.get_node("Shape")
		valid = valid and prop.collision_layer == 2 and is_equal_approx(shape.shape.radius, 24.0)
	road.free()
	var host := Node2D.new()
	root.add_child(host)
	var barrel := CONTAINER.new()
	barrel.kind = "barrel"
	host.add_child(barrel)
	valid = valid and barrel.hook_prompt() == "F  BREAK BARREL" and barrel.get_meta("arrow_impact_material") == "wood"
	barrel.receive_damage(2.0)
	valid = valid and barrel.health == 6.0 and not barrel.broken
	barrel.on_hook_latched()
	valid = valid and barrel.broken and not barrel.is_in_group("hook_switch") and barrel.hook_prompt().is_empty()
	host.free()
	return valid and CONTAINER.CRATE_ART.get_size() == Vector2(130, 120) and CONTAINER.BARREL_ART.get_size() == Vector2(108, 122)

func _tooltip() -> bool:
	var popup := POPUP.instantiate()
	root.add_child(popup)
	var seraph := GhostItemGenerator.create(SERAPH, 292402, "unique")
	var twinblade := GhostItemGenerator.create(TWINBLADE, 292403, "unique")
	popup.display_item(seraph)
	var views: Array = popup.get("_previews")
	var model: Node2D = views[0]["model"]
	var viewport: SubViewport = views[0]["viewport"]
	var framed: Rect2 = model.transform * model.call("compact_art_bounds")
	var canvas := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var valid := canvas.grow(-5.0).encloses(framed) and framed.get_center().is_equal_approx(canvas.get_center())
	var body: String = popup.current_body.text
	valid = valid and not body.contains("P · Inspect") and not body.contains("Alt + hover") and body.contains("[url=skill:granted]")
	popup.display_item(twinblade, seraph)
	var equipped_model: Node2D = views[1]["model"]
	valid = valid and model.position == canvas.get_center() and is_equal_approx(model.scale.x, 1.52) and equipped_model.transform * equipped_model.call("compact_art_bounds") == framed
	popup.free()
	return valid

func _forge_and_score() -> bool:
	var town := TOWN.instantiate()
	root.add_child(town)
	var forge := town.get_node("Gameplay/WorkstationsV321/ForgeAnvil")
	var anvil := forge.get_node("Art") as Sprite2D
	var bench := town.get_node("Gameplay/WorkstationsV321/BowBench/Art") as Sprite2D
	var audio := forge.get_node("AnvilStrike") as AudioStreamPlayer2D
	var smith := forge.get("resident") as Node
	var old_gain: int = AMBIENCE.audio_preset
	AMBIENCE.ensure_loaded()
	old_gain = AMBIENCE.audio_preset
	AMBIENCE.audio_preset = 2
	forge.set_process(false)
	forge.call("_process", 0.2)
	var silent_before_beat := not audio.playing
	forge.call("_process", 2.35)
	var strike := audio.playing and audio.global_position == Vector2(1046,1695)
	AMBIENCE.audio_preset = 0
	forge.call("_process", 2.5)
	var muted := not audio.playing
	AMBIENCE.audio_preset = 2
	forge.call("_process", 2.5)
	smith.set("visitor_near", true)
	forge.call("_process", 0.01)
	var stopped := not audio.playing and not bool(forge.get("active"))
	AMBIENCE.audio_preset = old_gain
	var raster := anvil.texture.get_size() * anvil.scale == Vector2(128,100) and bench.texture.get_size() * bench.scale == Vector2(128,100) and anvil.texture.resource_path.ends_with(".png") and bench.texture.resource_path.ends_with(".png")
	var loop := SCORE.TOWN != ORIGINAL_TOWN and is_equal_approx(SCORE.TOWN.get_length(), ORIGINAL_TOWN.get_length()) and SCORE.TOWN.mix_rate == ORIGINAL_TOWN.mix_rate
	town.free()
	return raster and loop and silent_before_beat and strike and muted and stopped

func _workstation_textures() -> bool:
	var town := TOWN.instantiate()
	var stations := town.get_node("Gameplay/WorkstationsV321")
	var expected: Dictionary = {
		"LedgerDesk": Vector2(1260,1033),
		"ForgeAnvil": Vector2(1040,1750),
		"BowBench": Vector2(1310,1960),
		"RelicDisplay": Vector2(2700,2050)
	}
	var valid: bool = stations.y_sort_enabled
	for station_name in expected:
		var station: Node2D = stations.get_node(station_name)
		var art: Sprite2D = station.get_node("Art")
		valid = valid and station.position == expected[station_name]
		valid = valid and art.texture.resource_path.ends_with(".png")
		valid = valid and art.texture.get_size() * art.scale == Vector2(128,100)
		valid = valid and art.offset * art.scale == Vector2(0,-39) and art.z_index == -1
		if station_name in ["LedgerDesk","RelicDisplay"]:
			var pixels: Image = art.texture.get_image()
			var bounds: Rect2i = pixels.get_used_rect()
			valid = valid and pixels.get_size() == Vector2i(256,200)
			valid = valid and bounds.position.x > 0 and bounds.position.y > 0
			valid = valid and bounds.end.x < 256 and bounds.end.y < 200
	town.free()
	return valid

func _footprints() -> bool:
	var room := Node2D.new()
	root.add_child(room)
	var layer := MARKS.new()
	layer.trail = PackedVector2Array([Vector2.ZERO, Vector2(150,0)])
	room.add_child(layer)
	layer.set_physics_process(false)
	var actor := Walker.new()
	room.add_child(actor)
	layer._sample(actor, 1.0, {})
	actor.position.x += 22.0
	layer._sample(actor, 1.0, {})
	actor.position.x += 22.0
	layer._sample(actor, 1.0, {})
	var alternates: bool = layer.marks.size() == 2 and layer.marks[0]["point"].y == -layer.marks[1]["point"].y
	actor.position = Vector2(50, 150)
	layer._sample(actor, 1.0, {})
	actor.position.x += 25.0
	layer._sample(actor, 1.0, {})
	actor.position = Vector2(100,0)
	layer._sample(actor, 1.0, {})
	var skipped := layer.marks.size() == 2 and not layer.soft_ground_at(Vector2(50,150))
	actor.grounded = false
	actor.position.x += 22.0
	layer._sample(actor, 1.0, {})
	var airborne := layer.marks.size() == 2
	layer._physics_process(MARKS.LIFETIME + 0.1)
	var cleared := layer.marks.is_empty()
	room.free()
	return alternates and skipped and airborne and cleared

func _inventory() -> bool:
	var inv := INVENTORY.new()
	var hero := PLAYER.instantiate()
	root.add_child(hero)
	var prepared: SpriteFrames = hero.get_node("Ghost").sprite_frames
	var generation := prepared.get_animation_names().size()
	var cold := EQUIPMENT.instantiate() as Control
	root.add_child(cold)
	cold.call("bind_inventory", inv)
	var start := Time.get_ticks_usec()
	cold.show()
	var cold_us := Time.get_ticks_usec() - start
	var fallback := cold.get_node("Layout/EquipmentSlots/LiveEquipmentPreview").get("actor") as Node
	var fallback_works: bool = fallback != null and fallback.get_node("Ghost").sprite_frames != prepared
	cold.queue_free()
	var cached := EQUIPMENT.instantiate() as Control
	root.add_child(cached)
	cached.call("bind_inventory", inv, prepared)
	start = Time.get_ticks_usec()
	cached.show()
	var shared_us := Time.get_ticks_usec() - start
	var preview := cached.get_node("Layout/EquipmentSlots/LiveEquipmentPreview")
	var actor := preview.get("actor") as Node
	var shared: bool = actor != null and actor.get_node("Ghost").sprite_frames == prepared and prepared.get_animation_names().size() == generation and not actor.is_in_group("ghost_girl_player")
	cached.hide()
	var off: bool = preview.get("viewport").render_target_update_mode == SubViewport.UPDATE_DISABLED
	var grid := GRID.new()
	root.add_child(grid)
	grid.show_placement(0, 1, 1, Vector2i(2,1))
	var feedback: bool = grid.move_feedback.visible and grid.move_feedback.mouse_filter == Control.MOUSE_FILTER_IGNORE
	var icon_rotation := MATERIAL.icon_rotation(Rect2(0,0,110,42), Rect2(0,0,15,100))
	print("Inventory preview build, isolated frame setup vs reuse: %d µs vs %d µs" % [cold_us, shared_us])
	grid.queue_free()
	cached.queue_free()
	hero.queue_free()
	inv.queue_free()
	return fallback_works and shared and off and feedback and is_equal_approx(icon_rotation, PI * 0.5)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
