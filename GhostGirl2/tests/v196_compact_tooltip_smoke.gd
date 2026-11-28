extends SceneTree
## Compact tooltip contract: six dots, no hit/roll labels, skill detail only on hover.
const POPUP = preload("res://scenes/item_compare_popup.tscn")
const MARKUP = preload("res://scripts/item_rich_text.gd")

func _initialize() -> void:
    call_deferred("_verify")

func _verify() -> void:
    var template: GhostItemData = load("res://items/eclipse_twinblade_v170.tres") as GhostItemData
    assert(template != null)
    var item: GhostItemInstance = GhostItemGenerator.create(template, 196001, "unique")
    item.weapon_mod = "execution"
    var compact: String = MARKUP.item_info(item, false)
    var detailed: String = MARKUP.item_info(item, true)
    var hover: String = MARKUP.item_info(item,false,true)
    assert(hover.contains("[left][color=#f3df86][font_size=32]%.1f[/font_size]" % item.weapon_damage()))
    assert(hover.contains("[center][font_size=15][color=#87a9f6]"))
    assert(hover.contains("[center][font_size=14][color=#87a9f6]"))
    assert(hover.find("[font_size=32]") < hover.find("[color=#87a9f6]"))
    assert(not compact.contains("#87a9f6"))
    assert(MARKUP._hover_stat(25.0,"reduced stamina costs")=="[center][font_size=14][color=#87a9f6]+25% reduced stamina costs[/color][/font_size][/center]")
    assert(compact.contains("Grants Crimson Eclipse"))
    assert(compact.contains("[color=#ffffff]+25% Heavy Attack Damage"))
    assert(compact.contains("[color=#ffffff]Grants Crimson Eclipse"))
    assert(compact.find("+25% Heavy Attack Damage") < compact.find("Grants Crimson Eclipse"))
    assert(compact.contains("[font_size=25]%.1f[/font_size]" % item.weapon_damage()))
    assert(compact.contains("%d Range" % MARKUP.display_range(item.weapon_reach())))
    assert(MARKUP.display_range(165.0) == 170)
    assert(MARKUP.display_range(170.0) == 170)
    assert(MARKUP.display_range(170.1) == 180)
    for value in [compact, detailed]:
        assert(not value.contains("UNIQUE SKILL"))
        assert(not value.contains("ROLL ·"))
        assert(not value.contains("Advancing blade dance"))
        assert(value.count("●") == 6)
        assert(value.ends_with("[/font_size][/center]"))
    assert(MARKUP.impact_text(item).is_empty())
    assert(MARKUP.skill_hover_details(item, "visual:glow").is_empty())
    assert(MARKUP.skill_hover_details(item, "skill:granted").contains("Advancing blade dance"))
    assert(MARKUP.skill_hover_details(item, "skill:granted").contains("Shift + Mouse2"))
    var stats: Dictionary = item.all_stats()
    item.rainbow_skin = true
    assert(MARKUP.special_title(item) == ("Prismatic" if item.is_prismatic() else ""))
    assert(MARKUP.cosmetic_indicator(item).size() == 6)
    assert(item.all_stats() == stats)
    item.rainbow_skin = false
    item.cosmetic_uid = "0000000000000000000000000005a282"
    assert(item.white_stop_mask() == 63)
    item.restore_special_effect({"effect_palette_code_v303":"000000","special_effect_v303":1})
    assert(item.has_six_white_glow() and MARKUP.special_title(item)=="Prismatic")
    for ink in MARKUP.cosmetic_indicator(item):
        assert(ink == Color.WHITE)
    assert(item.collector_appearance()["six_white"])
    assert(item.all_stats() == stats)

    var popup: Control = POPUP.instantiate()
    root.add_child(popup)
    popup.call("display_item", item, null, false)
    assert(is_equal_approx(popup.size.x,264.0))
    var hover_body: RichTextLabel = popup.get_node("Columns/Current/Layout/Body")
    assert(hover_body.text.contains("#87a9f6") and hover_body.text.contains("[font_size=32]"))
    var help: Label = popup.get_node("Columns/Current/Layout/VisualHint") as Label
    assert(not help.visible)
    popup.call("_on_current_dot_hover", "skill:granted")
    assert(not help.visible)
    popup.call("set_pinned", true)
    popup.call("_on_current_dot_hover", "visual:glow")
    assert(not help.visible)
    popup.call("_on_current_dot_hover", "skill:granted")
    assert(help.visible and help.text.contains("Crimson Eclipse"))
    popup.call("_on_current_dot_exit", "skill:granted")
    assert(not help.visible)
    popup.free()
    print("PASS: compact tooltip, Prismatic title, six dots and Alt-pinned skill hover")
    quit(0)
