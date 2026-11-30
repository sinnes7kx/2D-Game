extends SceneTree
const JUICE = preload("res://scripts/combat_juice_v194.gd")
const LEVEL_FX = preload("res://scripts/ui/level_up_effect.gd")
const PERF = preload("res://scripts/performance_profiles_v230.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    for cue in ["swing", "hit", "parry", "dodge", "spell", "spell_heavy", "spell_release", "spell_release_heavy", "spell_hit", "debris", "evade", "arrow_flesh", "arrow_wood", "arrow_stone", "arrow_metal", "arrow_water", "arrow_magic","armor_heavy_hit","armor_light_hit","masonry_heavy_hit","unarmed_heavy_hit","dagger_contact","polearm_heavy_impact","blunt_heavy_swing","polearm_heavy_swing","level_up","wood_container_break","healing_glass"]:
        var clip: AudioStreamWAV = JUICE._render(cue)
        if clip == null or clip.data.size() < 1000 or clip.mix_rate != JUICE.RATE:
            _fail("Missing or malformed generated cue: " + cue)
            return
    for cue in ["armor_heavy_hit","armor_light_hit","masonry_heavy_hit","unarmed_heavy_hit","dagger_contact","polearm_heavy_impact"]:
        var first: AudioStreamWAV=JUICE._render(cue)
        var second: AudioStreamWAV=JUICE._render(cue)
        assert(first.data==second.data)
    for i in range(1009):
        var pitch: float=JUICE.voice_pitch(i,"armor_heavy_hit")
        assert(pitch>=0.965 and pitch<=1.035)
    JUICE.set_sound_level(0.0)
    JUICE.set_shake_level(0.0)
    if JUICE.sound_level != 0.0 or JUICE.shake_level != 0.0:
        _fail("Accessibility mute/shake-off setting failed")
        return
    var world: Node2D = Node2D.new()
    root.add_child(world)
    JUICE.play(world, Vector2.ZERO, "hit")
    if get_nodes_in_group("ghost_impact_audio").size() != 0:
        _fail("Muted cues spawned voices")
        return
    var hero: Node2D = Node2D.new()
    world.add_child(hero)
    var fx: Node2D = LEVEL_FX.play_on(hero)
    assert(fx != null and LEVEL_FX.play_on(hero) == fx)
    var light_rect: ColorRect = fx.get_node("LightPillar")
    var bell: AudioStreamPlayer = fx.get_node("LevelUpBell")
    assert(light_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE and not bell.playing)
    assert(light_rect.material is ShaderMaterial)
    var mat: ShaderMaterial = light_rect.material
    assert(is_zero_approx(float(mat.get_shader_parameter("progress"))))
    fx.call("_process", LEVEL_FX.DURATION * 0.5)
    assert(is_equal_approx(float(mat.get_shader_parameter("progress")),0.5))
    fx.call("_process", LEVEL_FX.DURATION * 0.5)
    assert(fx.is_queued_for_deletion())
    var previous_profile: int = PERF.profile
    PERF.profile = PERF.Profile.LOW
    var hero_two: Node2D = Node2D.new()
    world.add_child(hero_two)
    var reduced: Node2D = LEVEL_FX.play_on(hero_two)
    var reduced_rect: ColorRect = reduced.get_node("LightPillar")
    assert(reduced_rect.size.x < light_rect.size.x and reduced_rect.material != mat)
    assert((reduced_rect.material as ShaderMaterial).get_shader_parameter("rings") == 1)
    assert(LEVEL_FX.play_heal_on(hero_two,100.0,100.0) == null)
    assert(LEVEL_FX.play_heal_on(hero_two,100.0,80.0) == null)
    var heal: Node2D = LEVEL_FX.play_heal_on(hero_two,57.0,100.0)
    assert(heal != null and heal != reduced and LEVEL_FX.play_heal_on(hero_two,57.0,100.0) == heal)
    var heal_rect: ColorRect = heal.get_node("LightPillar")
    var heal_mat: ShaderMaterial = heal_rect.material
    assert(heal_mat.shader == mat.shader and heal_mat != mat)
    assert(heal_mat.get_shader_parameter("color_main") == Color("62b991"))
    assert(heal_mat.get_shader_parameter("color_core") == Color("fff7db"))
    assert(mat.get_shader_parameter("color_main") == Color("ffeecb"))
    assert(mat.get_shader_parameter("color_core") == Color.WHITE)
    assert(is_equal_approx(float(heal_mat.get_shader_parameter("beam_width")), 0.15))
    assert(is_equal_approx(float(heal_mat.get_shader_parameter("beam_height")), 0.9))
    assert(is_equal_approx(float(heal_mat.get_shader_parameter("ground_y")), 0.9))
    assert(is_equal_approx(float(heal_mat.get_shader_parameter("rect_aspect")), 2.0))
    assert(is_equal_approx(heal_rect.size.y / heal_rect.size.x, 2.0))
    assert(heal_rect.size.x < reduced_rect.size.x)
    assert(not (heal.get_node("LevelUpBell") as AudioStreamPlayer).playing)
    assert((heal.get_node("LevelUpBell") as AudioStreamPlayer).stream == LEVEL_FX.HEAL_CHIME)
    heal.call("_process", LEVEL_FX.HEAL_DURATION)
    assert(heal.is_queued_for_deletion())
    LEVEL_FX.clear_on(hero_two)
    assert(reduced.is_queued_for_deletion() and not reduced.visible)
    PERF.profile = PERF.Profile.BALANCED
    var hero_three: Node2D = Node2D.new()
    world.add_child(hero_three)
    var full_heal: Node2D = LEVEL_FX.play_heal_on(hero_three, 70.0, 100.0)
    var full_rect: ColorRect = full_heal.get_node("LightPillar")
    var full_mat: ShaderMaterial = full_rect.material
    assert(is_equal_approx(float(full_mat.get_shader_parameter("energy")), 0.65))
    assert(is_equal_approx(float(full_mat.get_shader_parameter("sparkle_amount")), 0.42))
    assert(is_equal_approx(float(full_mat.get_shader_parameter("speed")), 1.0))
    assert(is_equal_approx(float(full_mat.get_shader_parameter("ring_perspective")), 0.28))
    assert(is_equal_approx(float(full_mat.get_shader_parameter("ground_glow")), 1.0))
    assert(full_mat.get_shader_parameter("rings") == 2)
    assert(is_equal_approx(full_rect.size.y / full_rect.size.x, 2.0))
    PERF.profile = previous_profile
    JUICE.set_sound_level(1.0)
    JUICE.set_shake_level(1.0)
    JUICE.play(world, Vector2.ZERO, "hit")
    if get_nodes_in_group("ghost_impact_audio").size() != 1:
        _fail("Audible cue did not spawn exactly one voice")
        return
    world.queue_free()
    print("v1.94 PASS: generated combat audio, mute, shake settings, and one-shot gating")
    quit(0)

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
