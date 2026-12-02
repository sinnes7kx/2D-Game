# Catacomb Combat Expansion — active scope

## Mandatory coding conventions (all future Ghost Girl updates)

- Use literal tab characters for GDScript indentation. Never indent GDScript with spaces or mix tabs and spaces. Apply this to newly created scripts and every modified code block, including tests and tools. Preserve the required syntax of non-GDScript file formats.
- Never declare a variable, parameter, or local named `mods`. The user encountered a problem with that identifier and temporarily renamed it to `a_mode`. Use `a_mode` or a more descriptive non-conflicting identifier, updating all references consistently.
- Before committing, inspect changed GDScript files for leading-space indentation, mixed indentation, and forbidden `mods` identifiers. These are mandatory project-wide rules, not just catacomb conventions. Do not claim validation was performed unless it was actually run.

## Current committed slice
- Warden and captain roles for the existing enemy rig, reusable in any room. Three initial placements in Kingdom rooms. Optional painted four-direction 4x4 atlas at assets/enemies/warden_v352/warden_atlas.png (install supplied art pack). Without PNG, existing Blade Hunter art remains available. Art has idle, two walk phases, shield pose; attack, dodge, hit and death need dedicated authored animation. No greatblade or pike art yet.
- Telegraphed frontal block, captain parry with a finite contact window, physical evasion, heal pursuit and riposte, existing awareness and corpse systems. Parry only on validated player melee contact. Existing guard and damage paths preserved for other enemies.
- Corpse hook pulls through existing object mode with obstacle collision; initial blood pool evidence and bounded drag/hook stains, fading over time, patrol suspicion. This is initial visible evidence investigation, not a fully ordered trail graph.
- Existing remapping and sneak systems remain.

## Remaining major scope
Catacomb/Chalice-inspired authored narrow corridors, loops, locked shortcuts, overhead ambushes, distinct painted room art and humanoids; illusory walls with fading, heavy stone sound and permanent flags; alternate environmental solutions; trap baiting and directed blood trails, cleaning and noise; additional greatblade and pike Warden artwork and dedicated directional combat frames; robust patrol communications and actual runtime tests. Game-wide features, not dungeon-only. Godot engine unavailable for live test; no claims of runtime pass.


## Ashen Catacombs v353 implementation slice
Five authored sections, 19x13 cells at 144 units, branching corridors, physical walls, 19 humanoid encounters (5 overhead ambushes, 7 Warden roles), three resettable pressure traps, three false walls, three alternate-solution bar gates, victory seal, three shrines, five relics. Blood evidence carries ordered per-corpse sequence IDs. The layouts passed a grid flood-fill check for connected floor, reachable main paths while optional gates remain shut, hidden treasure not reachable with its false wall closed, and no bypass of the final victory gate. Godot runtime not verified. Room backgrounds are original procedural SVG, not final painted art. Ceiling figures reuse Blade Hunter art, not new dedicated hanging poses. Existing Warden atlas must still be installed separately.

## Soundtrack phase after dungeon scope
User references: https://www.youtube.com/watch?v=0WiRTgF7Rfg and https://youtu.be/30SmaIiDXtE?list=RD30SmaIiDXtE . Prioritize original, slower solo-piano compositions inspired by the emotional atmosphere, not copying the melodies. Suggested felt piano, sparse minor/modal harmonies, quiet breathing space, soft dynamics, long room decay, smooth loops; retain one continuous music controller. Direct reference audio has not been verified. This is a queued design requirement, not a finished soundtrack.


## v354 systemic dungeon integration
Added editor-owned navigation cell graph to five wings (274 floor centers), dynamically blocked by closed gates, used for investigation, patrol and return movement. Sound events for melee impacts, hook mechanisms, pulled corpses, opening barriers and traps use limited radius and wall attenuation. Corpse evidence is sequential, with limited nearby ally warnings and an investigation pause; direct sight takes priority. Levers work via close interaction or Rose Hook, and trap damage no longer automatically identifies the player for humanoid awareness. Warden's Watch has a manual-only ambush plate, re-triggerable via lever even with a corpse on it. Exposed stain nodes have a reusable clean method; player cleaning interaction not yet wired. Added a headless smoke script for route/gate/trap/room tests (not executed). No soundtrack replacement or new painted art in this commit. No Godot workflow run was available.


## v355 Warden animation and initial equipment/backpack readability pass
Three 8x4 action atlases (slash, evade, death; 96 total directional cells, 2048x1024 each, 256x256 per cell) are supported with optional PNG loading. Slash art follows actual warning, lunge and recovery states; evade art follows the defensive state. Death animation plays on the room-local corpse before it becomes draggable/hookable. Existing damage and item-save structure are unchanged. The separate art pack includes these three files and the original base atlas; no new PNG files are committed by the text connector. The backpack remains 11x6, cell size increases from 40 to 46, equipment geometry increases approximately 18%, fit may grow to 1.18 on larger screens, and alpha-threshold icon cropping ignores faint stray pixels. Keep muted gothic UI, no unnecessary decorative clutter. Fixed both forbidden identifier declarations in inventory_panel.gd. Further art replacements, 8-frame guard/hit/walk, Greatblade/Pike variants, blood cleaning, finished dungeon artwork, runtime tests and original piano score remain outstanding. New headless smoke test authored, not run.


## v357 wearable appearance and tester controls
F10 debug admin: preview six white, Godlike and Motes on all equipped usable items, or clear all previews. Session-only overrides, no save mutation. Horn anchor scan includes actual attack/parry/bow frames; halo, crown, mask and horn FX follow the shared measured head transform. Wearables have independently seeded tier, palette and motion, with existing genuine drop effects preserved. Familiar respects the shared tier and Motes preview. Dress glints brighter and more numerous, including debug and unlocked fabric finish cases; no overhead dress halo. Existing head and familiar scripts converted to tabs. Head tracking remains an image heuristic, not frame-by-frame verified anchor authoring; Godot visual tests still outstanding.


## v357 resumed inventory and combat integration
Ten new individually keyed high-contrast SVG blade inventory illustrations, drawn on tall transparent canvases, used consistently in backpack, equipment and cursor views without changing item definitions, physical weapons, stats or footprints. Missing inventory art has a short text fallback. Sneak + hold Interact for 1.15 s near visible blood evidence cleans one trace, with contextual progress and cancellation on movement/damage/menu/room changes. Warden normal attack lane checks discourage stacked attacks near an already attacking visible ally. Optional eight-frame idle/walk/guard/hit atlas paths and state playback added; new PNG sheets for these actions are not supplied yet. Existing PNGs remain fallback. Godot runtime and visual validation not performed.


## Queued ground-loot presentation pass (after current combat/equipment scope)

User request, 2026-12-02: replace the tilted inventory-card presentation of dropped weapons with recognizable physical weapon artwork lying on the ground. Keep the dark painterly Ghost Girl aesthetic and actual item silhouettes; no square inventory frames or floating card backgrounds for weapons. Use dedicated ground poses or verified transparent weapon-only textures, with an appropriate size, angle, contact shadow and depth ordering. Preserve the actual item model wherever supported; do not substitute a generic sword for a different weapon family.

- Display genuine item rarity on the ground, using the existing quality palette (normal pale gray, magic blue, rare gold, set green, unique copper/amber). Keep text compact, legible and unobtrusive; prioritize nearby/hovered loot and avoid overlapping labels.
- Give each drop a faint, localized rarity-colored glow, not an oversized beam or constant bright aura. Respect the existing global FX preference. Keep genuine special-effect/collector cosmetics separate from quality, and never let a debug preview imply a genuine higher rarity.
- For non-weapon loot, use recognizable physical silhouettes when available and a clean frameless fallback otherwise.
- Preserve pickup range, collision, item identity, stats, seeds, quality, persistence, inventory footprints and pickup/save transactions. No loot-rate or balance changes.
- Validate multiple overlapping drops, every quality, readability on light and dark floors, FX disabled, and real weapon appearance across families in Godot before marking this complete.

This is a queued presentation task, not yet implemented. Finish the active animation, equipment attachment, wearable effect and dungeon reliability work first; retain the separately requested original slower piano soundtrack phase.


## v358 presentation integration and first ground-loot slice
Dress effects refresh from full presentation identity; enabled seeded effects reach the protected lower-skirt shader on supported poses and use more visible skirt-local particles. Removed duplicated fixed head particles and synchronized halo/familiar motifs, including Motes. Ground drops show actual genuine quality on the active nearby pickup target, with an unobtrusive color-matched contact glow and Alt name expansion. Four modular sword bases use their existing seeded physical blade renderer; supported painted rapier/axe held assets are preferred where installed, and other items use existing icons or the ten transparent replacement blade illustrations. Other weapon families still need dedicated ground artwork. Ground identity and pickup transactions remain unchanged. Converted world_drop.gd to tabs. Godot runtime and visual validation not performed; current combat art scope remains open.


## v359 physical ground weapon coverage
Reuse the equipped physical renderers for bows (independent limb/string seeds), unloaded crossbows, paired swords/daggers, daggers, spears/tridents, mauls, halberds, scythes, twinblades, named rapier/axe models and modular swords. Wand drops use the seeded standalone wand atlas preview; unsupported legacy blade bases and other equipment retain their authored artwork. Existing physical geometry is drawn in a detached child transform, not on framed inventory cards. Ground rendering clears debug overrides on a detached copy; all ordinary equipment is generated once at drop time, with the exact instance transferred on pickup and the existing unique ownership guard retained. Socketable template substitution remains on the prior pickup route. Headless regression script added but not executed; no Godot visual/runtime verification. Not a new release. Remaining catacomb art, Warden animation sheets and original piano score remain open.


## v360 Warden combat and reliability pass
Greatblade and Pike roles added to the shared hunter rig, placed in Warden's Watch and the Weeping Cistern. Greatblade uses a delayed wide sweep with a punishable recovery; Pike maintains spacing and performs a narrow long thrust. Captains add shield bashes and bounded audible ally warnings. The Last Warden alternates sweep, thrust and bash, with a jump-avoidable pulse added at half health. Attacks lock their direction and profile at the start of the tell; contact and telegraph share the same dimensions, and lunges now require clear sight through collision geometry. Phase does not change a committed attack. Existing art is reused: new roles have distinct mechanics, not yet distinct painted armor/weapon atlases. Added corner-centering to dungeon navigation, guarded empty floor-effect palettes, and paused blood drying while menus pause the world. Added smoke test for contact geometry, variants and route checks; not run in Godot. Missing optional Warden PNGs are still not in main at the base commit; separately supplied art packs are required. No save format change. Remaining painted variants, dedicated animations, dungeon painting and slower original piano soundtrack remain outstanding.
