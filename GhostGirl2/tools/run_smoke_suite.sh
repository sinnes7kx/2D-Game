#!/usr/bin/env bash
# Local-first tests. No network, GitHub Actions or paid runners needed.
# From repo root: bash GhostGirl2/tools/run_smoke_suite.sh preflight|ui|quick|full
set -euo pipefail
cd "$(dirname "$0")/../.."
mode="${1:-quick}"
if [[ "$mode" != preflight && "$mode" != ui && "$mode" != quick && "$mode" != full ]]; then
  echo "Usage: $0 preflight|ui|quick|full" >&2
  exit 2
fi
quick_tests=(
  combat_foundation_smoke.gd
  grounded_visual_motion_smoke.gd
  bow_affix_neutral_smoke.gd
  directional_playback_smoke.gd
  cardinal_dodge_frames_smoke.gd
  cardinal_jump_frames_smoke.gd
  cardinal_melee_frames_smoke.gd
  cardinal_ranged_frames_smoke.gd
  v303_special_effect_smoke.gd
  weapon_render_contract_smoke.gd
  v186_animation_smoke.gd
  v1801_twinblade_inspect_smoke.gd
  v208_vault_filters_smoke.gd
  v1921_dropdown_compat_smoke.gd
  v1922_collection_recovery_smoke.gd
  v200_collection_transfer_integrity_smoke.gd
  v210_inventory_cosmetics_visual_smoke.gd
  v211_blunt_scythe_aura_smoke.gd
  v214_scythe_effects_smoke.gd
  v203_bow_airborne_blunt_smoke.gd
  v212_dagger_stab_smoke.gd
  v213_twinblade_audio_smoke.gd
  v204_eye_palette_coverage_smoke.gd
  v215_eyes_bows_input_fx_smoke.gd
  v216_editable_fx_bow_wand_smoke.gd
  v222_fluid_animation_smoke.gd
  v223_locomotion_smoke.gd
  v224_sword_fluidity_smoke.gd
  v225_dodge_wand_motion_smoke.gd
  v226_silk_performance_smoke.gd
  v227_silk_memory_smoke.gd
  v228_motion_efficiency_smoke.gd
  v229_silk_startup_smoke.gd
  v230_performance_profiles_smoke.gd
  v231_weapon_variants_smoke.gd
  v232_gothic_polish_smoke.gd
  painted_dusty_rose_ui_smoke.gd
  v233_arrow_foley_smoke.gd
  v234_halo_bow_smoke.gd
  v235_single_swords_smoke.gd
  v236_crossbow_smoke.gd
  v237_crossbow_forge_smoke.gd
  v238_bow_dagger_forge_smoke.gd
  v242_hearth_road_smoke.gd
  living_woodland_smoke.gd
  chaos_animal_smoke.gd
  chaos_world_integration_smoke.gd
  crouch_integration_smoke.gd
  creative_river_smoke.gd
  sanctuary_creativity_smoke.gd
  attack_and_floor_art_smoke.gd
  quiet_world_detail_smoke.gd
  veiled_gardens_smoke.gd
  exploration_breakables_smoke.gd
  v245_eight_direction_smoke.gd
  v247_diagonal_art_smoke.gd
  v250_weapon_mods_smoke.gd
  elemental_spell_environment_smoke.gd
  v252_anomalous_wisp_smoke.gd
  v266_sepulchre_smoke.gd
  drowned_rose_reliquary_smoke.gd
  eastern_depths_smoke.gd
)
full_tests=(
  character_progression_crucible_smoke.gd
  height_traversal_smoke.gd
  catacomb_mobile_enemy_smoke.gd
  grounded_audio_dodge_v367_smoke.gd
  score_volume_v368_smoke.gd
  catacomb_darkness_v365_smoke.gd
  catacomb_enemy_animation_smoke.gd
  gothic_screen_overlay_smoke.gd
  catacomb_light_stealth_v366_smoke.gd
  catacomb_hidden_wall_smoke.gd
  catacomb_systems_v354_smoke.gd
  cistern_conductive_basin_smoke.gd
  blood_runoff_smoke.gd
  targeted_rain_smoke.gd
  opening_crypt_smoke.gd
  wordless_opening_smoke.gd
  world_event_feedback_smoke.gd
  water_discharge_smoke.gd
  catacomb_test_portals_v364_smoke.gd
  damage_header_v356_smoke.gd
  greatblade_art_v362_smoke.gd
  ground_weapon_v359_smoke.gd
  user_portrait_v363_smoke.gd
  warden_art_v361_smoke.gd
  warden_inventory_v355_smoke.gd
  warden_patterns_v360_smoke.gd
  wearable_glow_v357_smoke.gd
  v174_animation_smoke.gd
  v175_hookfree_mirror_smoke.gd
  v176_polearm_smoke.gd
  v177_collector_smoke.gd
  v178_modular_smoke.gd
  v179_lens_smoke.gd
  v1791_core_animation_smoke.gd
  v180_anomalous_smoke.gd
  v181_vault_smoke.gd
  vault_ornament_smoke.gd
  v206_equipment_vault_smoke.gd
  v182_exhibition_smoke.gd
  v207_sanctum_captions_smoke.gd
  v209_collector_share_card_smoke.gd
  v183_regional_smoke.gd
  v184_ethereal_smoke.gd
  v185_inspection_smoke.gd
  v187_surface_smoke.gd
  v188_palette_smoke.gd
  v189_forging_smoke.gd
  v190_arsenal_smoke.gd
  v191_gentle_motion_smoke.gd
  v192_heavy_weapons_smoke.gd
  v1923_equipped_fx_smoke.gd
  v1924_live_preview_smoke.gd
  v193_town_smoke.gd
  v317_town_residents_smoke.gd
  town_and_inventory_presentation_smoke.gd
  town_market_ui_smoke.gd
  v193_quality_tooltip_smoke.gd
  v1931_roll_code_smoke.gd
  v194_impact_audio_smoke.gd
  v195_steady_weapon_idle_smoke.gd
  v196_compact_tooltip_smoke.gd
  v197_dagger_reaper_dark_gradient_smoke.gd
  v198_weapon_swing_bow_pose_smoke.gd
  v199_tooltip_gold_constant_smoke.gd
  v200_weapon_attachment_smoke.gd
  v205_multislot_collector_identity_smoke.gd
  v201_moonlit_cave_exploration_smoke.gd
  v202_headgear_migration_smoke.gd
  v202_fletcher_range_smoke.gd
  v202_living_world_puzzles_smoke.gd
  v275_diagonal_bow_smoke.gd
  v276_charged_throw_smoke.gd
  v277_relic_arsenal_smoke.gd
  v278_atmosphere_smoke.gd
  v279_colosseum_smoke.gd
  v280_boss_mastery_smoke.gd
  v281_champions_smoke.gd
  v282_familiar_relic_smoke.gd
  v283_weapon_forge_smoke.gd
  v284_inventory_grid_smoke.gd
  equipped_backpack_space_smoke.gd
  choir_bow_family_smoke.gd
  dress_finish_audio_smoke.gd
  south_melee_precision_smoke.gd
  permanent_hook_status_smoke.gd
  compact_loot_foley_smoke.gd
  portrait_halo_tree_smoke.gd
  collector_admin_effects_smoke.gd
  mirrored_melee_bow_smoke.gd
  lanternhaven_score_transition_smoke.gd
  affliction_combat_smoke.gd
  named_relics_textures_smoke.gd
  lanternhaven_homes_single_score_smoke.gd
  v286_duelists_smoke.gd
  v287_painted_relic_smoke.gd
  v288_true_relics_smoke.gd
  v290_rose_atmosphere_smoke.gd
  v291_cozy_relics_smoke.gd
  v292_seraph_garden_smoke.gd
  v294_seraph_seed_diagonal_smoke.gd
)
# The UI gate selects existing registered tests, not a third registration list.
# It runs focused synthetic/isolated fixtures and does not launch a normal save.
ui_selection=(
  v1921_dropdown_compat_smoke.gd
  v1922_collection_recovery_smoke.gd
  v200_collection_transfer_integrity_smoke.gd
  v208_vault_filters_smoke.gd
  v232_gothic_polish_smoke.gd
  painted_dusty_rose_ui_smoke.gd
  v284_inventory_grid_smoke.gd
  equipped_backpack_space_smoke.gd
  choir_bow_family_smoke.gd
  dress_finish_audio_smoke.gd
  south_melee_precision_smoke.gd
  permanent_hook_status_smoke.gd
  compact_loot_foley_smoke.gd
  portrait_halo_tree_smoke.gd
  collector_admin_effects_smoke.gd
  mirrored_melee_bow_smoke.gd
  lanternhaven_score_transition_smoke.gd
  affliction_combat_smoke.gd
  named_relics_textures_smoke.gd
  lanternhaven_homes_single_score_smoke.gd
  v196_compact_tooltip_smoke.gd
  v193_quality_tooltip_smoke.gd
  v1924_live_preview_smoke.gd
  town_and_inventory_presentation_smoke.gd
  town_market_ui_smoke.gd
  weapon_render_contract_smoke.gd
  v216_editable_fx_bow_wand_smoke.gd
)
for selected in "${ui_selection[@]}"; do
  matches=0
  for registered in "${quick_tests[@]}" "${full_tests[@]}"; do
    if [[ "$selected" == "$registered" ]]; then
      matches=$((matches+1))
    fi
  done
  if [[ "$matches" -ne 1 ]]; then
    echo "Invalid UI selection: $selected (expected one registration)" >&2
    exit 1
  fi
done
# Compare the explicit ordered test lists with every tracked smoke script.
# Fail before importing Godot if a future test is omitted or listed twice.
python3 GhostGirl2/tests/validate_smoke_registration.py
python3 GhostGirl2/tests/validate_active_source_hygiene.py --self-test
python3 GhostGirl2/tests/v216_offline_preflight.py
if [[ "$mode" == preflight ]]; then
  echo "Source preflight PASSED (no Godot runtime or F5 validation)"
  exit 0
fi
: "${GODOT:=godot}"
command -v "$GODOT" >/dev/null || { echo "Godot executable not found: $GODOT" >&2; exit 1; }
echo "Godot: $("$GODOT" --version)"
if [[ "$mode" == ui ]]; then
  # The editor may return zero despite logged script errors. Do not equate
  # a zero exit code (or a silent early exit) with a passed fixture.
  ui_log=$(mktemp)
  trap 'rm -f "$ui_log"' EXIT
  ui_checked() {
    local require_pass="$1"
    shift
    if ! "$@" 2>&1 | tee "$ui_log"; then
      return 1
    fi
    if grep -Eq 'SCRIPT ERROR:|Parse Error:|Assertion failed' "$ui_log"; then
      echo "UI gate: script error reported despite process status" >&2
      return 1
    fi
    if [[ "$require_pass" == yes ]] && ! grep -Eq '(^|[^[:alnum:]_])PASS([^[:alnum:]_]|$)' "$ui_log"; then
      echo "UI gate: fixture did not report PASS" >&2
      return 1
    fi
  }
  ui_checked no "$GODOT" --headless --editor --path GhostGirl2 --import
  for script in hud inventory_panel inventory_grid collection_vault_v181 stash_grid_v284 item_compare_popup ui/tooltip_palette_strip ui/town_market_dialog ui/painted_hud ui/input_policy ui/town_remark; do
    ui_checked no "$GODOT" --headless --path GhostGirl2 --check-only --script "res://scripts/${script}.gd"
  done
  for test in "${ui_selection[@]}"; do
    echo "UI TEST: $test"
    # A failed assertion in a SceneTree fixture can leave the engine running.
    ui_checked yes "$GODOT" --headless --path GhostGirl2 --quit-after 600 --script "res://tests/$test"
  done
  echo "UI suite PASSED (headless only; F5 and real-save acceptance still required)"
  exit 0
fi
# Import once per run rather than once per test.
# Like the UI gate, the general suite must reject script errors even when
# Godot exits successfully. A fresh log avoids matching an earlier invocation.
checked_godot() {
  local run_log
  run_log=$(mktemp)
  if ! "$GODOT" "$@" 2>&1 | tee "$run_log"; then
    rm -f -- "$run_log"
    return 1
  fi
  if grep -Eq 'SCRIPT ERROR:|Parse Error:|Assertion failed' "$run_log"; then
    echo "Godot gate: script error reported despite process status" >&2
    rm -f -- "$run_log"
    return 1
  fi
  rm -f -- "$run_log"
}
checked_godot --headless --editor --path GhostGirl2 --import
# Check important entrypoints explicitly: the editor import may log a parse
# error without failing its exit status. Check-only does not run gameplay.
for script in wand_idle_glimmer game hearth_light_v242 world/textured_weather_v311 gothic_hunter world/height_traversal world/height_traversal_lab; do
  checked_godot --headless --path GhostGirl2 --check-only --script "res://scripts/${script}.gd"
done
if [[ "$mode" == full ]]; then
  python3 GhostGirl2/tests/validate_v1722.py
  python3 GhostGirl2/tests/validate_v1723.py
  python3 GhostGirl2/tests/validate_v173.py
  python3 GhostGirl2/tests/validate_v174.py
  python3 GhostGirl2/tests/validate_v175.py
  for script in weapon_prestige_fx v173_dual_daggers v173_dual_dagger_blade v174_dual_swords v174_dual_sword_blade v175_hookfree_weapon_body bow_palette_overlay_v139 v172_weapon_pose; do
    checked_godot --headless --path GhostGirl2 --check-only --script "res://scripts/${script}.gd"
  done
  quick_tests+=("${full_tests[@]}")
fi
for test in "${quick_tests[@]}"; do
  echo "TEST: $test"
  if [[ "$test" == crouch_integration_smoke.gd ]]; then
    (
      test_home="$(mktemp -d)"
      trap 'rm -rf -- "$test_home"' EXIT
      XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" CROUCH_INTEGRATION_TEST=1 \
        checked_godot --headless --path GhostGirl2 --fixed-fps 60 --quit-after 1800 --script "res://tests/$test" 2>&1 | tee "$test_home/run.log"
      if grep -Eq 'SCRIPT ERROR:|Parse Error:|Assertion failed' "$test_home/run.log" || ! grep -Fxq 'PASS: crouch main-scene integration' "$test_home/run.log"; then
        echo "Crouch integration did not pass" >&2
        exit 1
      fi
    )
  elif [[ "$test" == chaos_world_integration_smoke.gd ]]; then
    (
      test_home="$(mktemp -d)"
      trap 'rm -rf -- "$test_home"' EXIT
      XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" CHAOS_INTEGRATION_TEST=1 \
        checked_godot --headless --path GhostGirl2 --quit-after 1800 --script "res://tests/$test" 2>&1 | tee "$test_home/run.log"
      if grep -Eq 'SCRIPT ERROR:|Parse Error:|Assertion failed' "$test_home/run.log" || ! grep -Fxq 'PASS: Chaos main-scene integration' "$test_home/run.log"; then
        echo "Chaos integration did not pass" >&2
        exit 1
      fi
    )
  elif [[ "$test" == wordless_opening_smoke.gd ]]; then
    (
      test_home="$(mktemp -d)"
      trap 'rm -rf -- "$test_home"' EXIT
      XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" \
        checked_godot --headless --path GhostGirl2 --quit-after 600 --script "res://tests/$test" 2>&1 | tee "$test_home/run.log"
      if grep -Eq 'SCRIPT ERROR:|Parse Error:|Assertion failed' "$test_home/run.log" || ! grep -Fxq 'PASS: wordless opening scene and routes' "$test_home/run.log"; then
        echo "Wordless opening smoke did not pass" >&2
        exit 1
      fi
    )
  elif [[ "$test" == cistern_conductive_basin_smoke.gd || "$test" == water_discharge_smoke.gd || "$test" == blood_runoff_smoke.gd || "$test" == targeted_rain_smoke.gd || "$test" == opening_crypt_smoke.gd || "$test" == world_event_feedback_smoke.gd ]]; then
    (
      test_home="$(mktemp -d)"
      trap 'rm -rf -- "$test_home"' EXIT
      XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" \
        checked_godot --headless --path GhostGirl2 --script "res://tests/$test"
    )
  else
    checked_godot --headless --path GhostGirl2 --script "res://tests/$test"
  fi
done
(
  test_home="$(mktemp -d)"
  trap 'rm -rf -- "$test_home"' EXIT
  XDG_DATA_HOME="$test_home/data" XDG_CONFIG_HOME="$test_home/config" \
    checked_godot --headless --path GhostGirl2 --quit-after 10
)
echo "$mode suite PASSED"
