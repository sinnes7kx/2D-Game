extends SceneTree

const GRADE := preload("res://scripts/gothic_grade_v277.gd")
const PERF := preload("res://scripts/performance_profiles_v230.gd")
const SETTINGS := preload("res://scripts/atmosphere_settings_v278.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	SETTINGS.loaded = true
	SETTINGS.preset = 2
	PERF.profile = PERF.Profile.HIGH
	var grade := GRADE.new()
	root.add_child(grade)
	grade.preset = 2
	grade._apply()
	assert(grade.layer < 20 and grade.screen_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var lens: ShaderMaterial = grade.grade_material
	var cistern_overlay: Vector2 = GRADE.overlay_for_room("catacomb_ashen_cistern")
	var entry_overlay: Vector2 = GRADE.overlay_for_room("catacomb_ashen_entry")
	assert(cistern_overlay.x > entry_overlay.x and cistern_overlay.y > entry_overlay.y)
	assert(GRADE.overlay_for_room("lanternhaven") == Vector2.ZERO)
	assert(GRADE.overlay_for_settings(cistern_overlay, PERF.Profile.HIGH, 0.0) == Vector2.ZERO)
	assert(GRADE.overlay_for_settings(cistern_overlay, PERF.Profile.LOW, 1.0) == Vector2(0.0, cistern_overlay.y))
	assert(GRADE.overlay_for_settings(cistern_overlay, PERF.Profile.BALANCED, 0.55) == cistern_overlay * 0.55)
	grade.set_room("catacomb_ashen_cistern")
	var applied: Vector2 = lens.get_shader_parameter("room_overlay")
	assert(applied.is_equal_approx(cistern_overlay))
	SETTINGS.preset = 0
	grade._process(0.01)
	assert(lens.get_shader_parameter("room_overlay") == Vector2.ZERO)
	SETTINGS.preset = 2
	grade.call("set_room", "lanternhaven")
	grade.call("_process", 0.2)
	var fading: Vector2 = lens.get_shader_parameter("room_overlay")
	assert(fading.x > 0.0 and fading.x < cistern_overlay.x)
	grade.set("preset", 0)
	grade.call("_apply")
	assert(not grade.get("screen_rect").visible)
	assert(grade.get("copy").copy_mode == BackBufferCopy.COPY_MODE_DISABLED)
	grade.free()
	print("Screen overlay presets, room transition, HUD layering and bypass passed")
	quit()
