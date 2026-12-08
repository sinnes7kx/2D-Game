# Combat body-frame source audit

Baseline: `a9948005583206224b35335f3a9ec2797fca5da7` (merged #342). This is an asset/source inspection, not a Godot runtime claim. The actual artwork below comes directly from the repository. No generated concept infographic is used as evidence.

## Source artwork comparison

| Approved idle | Legacy combat sample 3 | Legacy combat sample 5 | Recovered heavy sample 3 | Recovered heavy sample 4 | Recovered heavy sample 5 | Jump sample 3 |
|---|---|---|---|---|---|---|
| <img src="../assets/ghost/weapon_body_v110/idle_front_00.png" width="128" alt="weapon_body_v110/idle_front_00.png"> | <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_03.png" width="128" alt="combat_v14/attack_unarmed_light_front_03.png"> | <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_05.png" width="128" alt="combat_v14/attack_unarmed_light_front_05.png"> | <img src="../assets/ghost/cardinal_actions_v299/heavy_front_03.png" width="128" alt="cardinal_actions_v299/heavy_front_03.png"> | <img src="../assets/ghost/cardinal_actions_v299/heavy_front_04.png" width="128" alt="cardinal_actions_v299/heavy_front_04.png"> | <img src="../assets/ghost/cardinal_actions_v299/heavy_front_05.png" width="128" alt="cardinal_actions_v299/heavy_front_05.png"> | <img src="../assets/ghost/cardinal_actions_v299/jump_front_03.png" width="128" alt="cardinal_actions_v299/jump_front_03.png"> |

The idle/jump design is more finely rendered, with a longer dress and different proportions than the older combat samples. Recovered heavy samples 04 and 05 have identical Git blob hashes: `755ba412419118bb750cff58420adb2686dd1dab`.

## Full source strips

### Recovered south heavy row (shared body source, not a separate axe/maul/reaper drawing)

<img src="../assets/ghost/cardinal_actions_v299/heavy_front_00.png" width="128" alt="cardinal_actions_v299/heavy_front_00.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_01.png" width="128" alt="cardinal_actions_v299/heavy_front_01.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_02.png" width="128" alt="cardinal_actions_v299/heavy_front_02.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_03.png" width="128" alt="cardinal_actions_v299/heavy_front_03.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_04.png" width="128" alt="cardinal_actions_v299/heavy_front_04.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_05.png" width="128" alt="cardinal_actions_v299/heavy_front_05.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_06.png" width="128" alt="cardinal_actions_v299/heavy_front_06.png"> <img src="../assets/ghost/cardinal_actions_v299/heavy_front_07.png" width="128" alt="cardinal_actions_v299/heavy_front_07.png">

### Legacy south unarmed row (source for cardinal forged bows and several other modular actions)

<img src="../assets/ghost/combat_v14/attack_unarmed_light_front_00.png" width="128" alt="combat_v14/attack_unarmed_light_front_00.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_01.png" width="128" alt="combat_v14/attack_unarmed_light_front_01.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_02.png" width="128" alt="combat_v14/attack_unarmed_light_front_02.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_03.png" width="128" alt="combat_v14/attack_unarmed_light_front_03.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_04.png" width="128" alt="combat_v14/attack_unarmed_light_front_04.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_05.png" width="128" alt="combat_v14/attack_unarmed_light_front_05.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_06.png" width="128" alt="combat_v14/attack_unarmed_light_front_06.png"> <img src="../assets/ghost/combat_v14/attack_unarmed_light_front_07.png" width="128" alt="combat_v14/attack_unarmed_light_front_07.png">

## Routing findings

| Action | Existing source behavior | Needed artwork |
|---|---|---|
| Forged bow heavy | Cardinal unarmed-light samples; grounded diagonals stage idle/walk cells; airborne routes can use side clips | Dedicated draw, hold, release, recovery in all directions |
| Axe / maul / reaper heavy | Recognized cardinal clips may be restored from recovered heavy row; S/SE/SW can select the same south row | Independent weapon-action poses, particularly S/SE/SW |
| Other diagonal melee | Modular fallback can stage dodge cells | Action-specific poses, matched wrist anchors |
| Guard/parry | Cardinal recovered-heavy or unarmed samples; staged diagonal dodge sources or cardinal brace fallback | Dedicated guard/reaction/recovery poses |
| Aerial sword | Cardinal heavy clips copied from grounded actions; diagonal modular fallback uses jump cells | Dedicated aerial strike poses |
| Authored combat | Manifest in baseline is empty | Add genuine validated frame rows rather than claim timing repairs replace art |

## Exact installed-frame export

`godot --headless --path GhostGirl2 --script res://tools/export_combat_frame_audit.gd`

This instantiates the actual player scene with simulation disabled so the normal animation installers run. It exports PNG sheets by family and a JSON report in `user://combat_frame_audit` containing resolved clip names, texture paths, atlas regions, frame weights and duplicate pixel hashes. Row order is S, SE, E, NE, N, NW, W, SW. It captures body artwork only; it does not pretend to capture live weapon rendering, tint shaders, hit effects or gameplay. Run before and after applying new art. This exporter has not been executed in Godot in the current environment.


## Follow-up — owner SW/SE proportion and attack correction (2026-12-07)

Visual review in this session: all four standing concept sheets (object interaction, animation/mechanics, rose hook, spellweaving), the revised diagonal atlas `assets/ghost/skins/ghost_diagonal_v249.png` (top SE/SW idle rows are the owner-approved proportions; walking rows visibly need clearer leg/foot motion), legacy south unarmed frame 03 and recovered south heavy frames 04/05. Both latter heavy images have the same blob SHA; confirmed visually as the same pose. The custom wardrobe inspiration supplied in chat shows a black lace blindfold, dark dress/lace trim, rose hair ornament, smoky wings, ornamental rose hook, celestial halo and petals. Treat it as optional later cosmetic inspiration only, not a change to the default character or an implemented skin. The original new reference image was not uploaded to the repository in this session.

Source corrections in this draft: `weapon_sweep_trail.gd` uses weighted display phase for all supported melee clips, requires body-relative grip/tip movement before sampling a trail, and disables synthetic intermediate swing rotation for genuinely authored clips. Existing legacy trail width/timing windows remain until the replacement poses are calibrated. `ghost_diagonal_art_v247.gd` now rejects blank or repeated visible pixel cells when loading authored combat manifest rows; transparent RGB padding cannot disguise a repeated pose. This is a minimum technical gate, not evidence that eight genuinely articulated poses were authored. Existing manifest is empty and no legacy clips are removed until action-specific replacement art is available. The runtime combat, damage, release gates, saves and item identity have not been edited.

Added `tools/check_authored_combat_gate.gd` with nine focused assertions for the pixel gate, grip/tip motion and weighted phase. Run `godot --headless --path GhostGirl2 --script res://tools/check_authored_combat_gate.gd` after a full project import. Not executed here: the container has no Godot executable or local checkout, and direct GitHub DNS resolution failed. Source writes were made via the GitHub connector on the existing draft PR #343; no mainline merge or visual acceptance. No new poses or finished bow/parry/attack/locomotion artwork are claimed. Next: obtain the full runnable current checkout, author and validate the approved-proportion eight-frame body rows and their actual wrist/weapon paths before replacing old playback or calibrating final arcs.
