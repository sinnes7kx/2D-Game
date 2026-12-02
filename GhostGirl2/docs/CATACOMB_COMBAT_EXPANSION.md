# Catacomb Combat Expansion — active scope

## Current committed slice
- Warden and captain roles for the existing enemy rig, reusable in any room. Three initial placements in Kingdom rooms. Optional painted four-direction 4x4 atlas at assets/enemies/warden_v352/warden_atlas.png (install supplied art pack). Without PNG, existing Blade Hunter art remains available. Art has idle, two walk phases, shield pose; attack, dodge, hit and death need dedicated authored animation. No greatblade or pike art yet.
- Telegraphed frontal block, captain parry with a finite contact window, physical evasion, heal pursuit and riposte, existing awareness and corpse systems. Parry only on validated player melee contact. Existing guard and damage paths preserved for other enemies.
- Corpse hook pulls through existing object mode with obstacle collision; initial blood pool evidence and bounded drag/hook stains, fading over time, patrol suspicion. This is initial visible evidence investigation, not a fully ordered trail graph.
- Existing remapping and sneak systems remain.

## Remaining major scope
Catacomb/Chalice-inspired authored narrow corridors, loops, locked shortcuts, overhead ambushes, distinct painted room art and humanoids; illusory walls with fading, heavy stone sound and permanent flags; alternate environmental solutions; trap baiting and directed blood trails, cleaning and noise; additional greatblade and pike Warden artwork and dedicated directional combat frames; robust patrol communications and actual runtime tests. Game-wide features, not dungeon-only. Godot engine unavailable for live test; no claims of runtime pass.
