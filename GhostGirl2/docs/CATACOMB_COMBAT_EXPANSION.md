# Catacomb Combat Expansion — active scope

## Local continuation from PR #279

- The bundled shield Warden, Greatblade and Pike have distinct silhouettes. Pilgrim, Jailer and Bellbound appear in the Entry, Weeping Cistern, Warden’s Watch and Hanging Ossuary. Attacks and directional death animations use eight distinct frames. The fallen body becomes available to drag or hook after the final pose.
- *The Last Lamplight* is a sparse 57.6-second solo piano cue at 50 BPM. The Ashen approach rooms share one continuous loop. The original motifs for Lanternhaven, the woods and other dungeons retain their own tracks.
- *The Last Vigil* is the Ashen Sanctum reprise at 44 BPM. It returns to the descending F–E–D motif with 27 note attacks over 65.45 seconds. The score fades to the reprise on entry and resumes the shared Catacomb theme from its prior position on return.
- PR #279’s lantern exposure and barrier shadow behavior remain part of the local build. Gallery traversal now has a focused runtime check below. A full visual and listening playthrough remains open.

## World screen atmosphere

- The screen grade blends room-specific mist, fire warmth and shadow color. Lanternhaven and the forge have warm tones, wet areas have cool mist, woods and gardens have a mild green cast, and the observatory and crypts favor cooler shadows. The Ashen Cistern has stronger mist than the Sanctum. Remaining rooms use a restrained default.
- Tone and mist blend on room changes. Low quality skips animated mist, and Color Grade Off disables the pass. The HUD is drawn above the grade.

## Concealed masonry and smoother enemy motion

- The three illusory walls share their room’s normal mortar and stone colors and masonry grid. A successful discovery starts a positional stone scrape and a 1.05-second fade. Collision and the light shadow clear when the masonry has faded.
- The six bundled enemy looks use motion-warped in-betweens for walking and selected combat motions. Each eight-pose walking loop can show sixteen poses at the original cadence, roughly 13–22 animation frames per second depending on the enemy. Attack warnings, contact, and recovery retain their gameplay timing. The same six looks now have fifteen poses per direction for hit reactions and falls. The three Wardens also have in-between evasions and defensive poses within the existing raise, active and lowering windows. Corpse interaction still unlocks after the original 0.88-second fall. Optional legacy enemy artwork keeps its existing animation path when no midpoint atlas is available.

## Enemy animation pass across the world

- Catacomb midpoints follow a single silhouette through movement, attacks and reactions. Idle loops now have intermediate poses as well. The original source frames and contact windows are retained.
- Blade Hunter and Occultist have additional poses in their illustrated clips. Their windup follows the live warning timer. Hush Moth and Gloom Lantern now have eight flight poses.
- Mourner, Warder, Bell Keeper, Graveguard, Rose Wraith, Moor Warden and the arena bosses use state-driven posing in their existing rigs. The Executioner’s cleaver follows the same transform as its grip. The current death effects for procedural enemies are retained.

## Animation timing in combat

- The illustrated hunter and occultist read the actual warning, contact and stagger timers, including the authored duration of each individual frame. Bellbound’s attack keeps advancing when a hit lands, then holds its completed pose before recovery. Moving patrols face their travel direction and attack poses retain the committed direction.
- The moor creatures, Rose Wraith and Moor Warden carry their motion into recovery. Animation clocks stop with the same menus that stop their combat.

## Original sprites for roaming enemies

- Mourner, Warder and Bell Keeper use individual illustrated sheets in their existing placements. Each has distinct standing, walking, windup, strike and recovery poses. The sheet mirrors left and right with a stable facing on vertical movement.
- This replaces the earlier geometric bodies outside the special Catacomb looks. Enemy behavior, damage, collision and the existing corpse effects are retained.

## Attack tells and the Bell Keeper family

- Hunters, Wardens, arena bosses, moor creatures and Rose Wraith use feathered ground tells for sweeps, lanes and pulses. Weapon arcs appear briefly when the attack releases. The effects use the existing attack directions and profiles and carry no collision.
- Verdigris Ringer and Cinder Carillon have distinct copper and soot-black bell helms, weapons and illustrated poses. They appear in Glasswater, the Ashen Causeway and Bell Ossuary. Bell Ossuary also gains a Cinder Carillon patrol clear of the main approach.

## The Confessor

- Silent Sacristy houses a gaunt penitent with a rusted, candle-covered grille for a face. Its attack opens the grille and thrusts a long arm down a locked lane. A sidestep or parry exposes an opening while it pulls the arm back inside.
- The distinct idle, gait, opening, reach and closing poses use the normal hunter animation path. The strike respects walls and can only resolve once per windup.

## Ashen creatures, movement and foley

- Shroud Weaver now patrols the Hanging Ossuary with a loom for a head and a narrow spindle thrust. Wax Bailiff patrols the Weeping Cistern with a blank wax seal for a face and a wide, slower strike. Each has 16 display samples for each idle, gait and windup sequence, and 16 combined strike/recovery samples based on individual illustrated keys. Existing placements and loot seeds supplied the encounter slots.
- Ghost Girl's four ordinary cardinal walk loops use 32 samples and retain their original stride timing, keyframes and accessory index mapping. Weapon attacks and diagonal walk resources were not resampled.
- Recorded CC0 foley from Kenney adds alternating glancing metal, heavier plate impacts, bell releases and restrained positional stone footfalls. Footfalls follow actual grounded distance in Ashen rooms and are quieter while sneaking.
- Godot was used to activate all five debug portal pairs in both directions. Each arrival matched its authored marker and was clear of wall collision; an isolated inventory save/reload preserved the discovery flags.

## The Kneeling Reliquary and the entrance gallery

- The Kneeling Reliquary patrols the northern walk in Warden’s Watch. It opens its shrine doors, plants its hands and releases a ground pulse. Jumping at contact, leaving the radius or taking cover avoids the attack. The movement, kneel, slam and recovery use dedicated illustrated keys and 16 sampled poses per loop.
- The Cistern stair and the reciprocal entrance gallery stair were exercised with the normal interaction path. The upper lever opened the gate after its fade and removed the shadow and collision together. Returning via the stairs after an isolated save/reload restored the unlocked shortcut.

## Gallery wayfinding

- The Cistern stair, upper return landing and gallery gate use photographed stone treads instead of the earlier flat tread marks. A low lantern at the eastern landing gives the lower approach a landmark while the gate continues to occlude the light.
- The minimap uses the Catacomb wall polygons and gives the stairs distinct up and down marks. The gallery gate marker updates only once the fade releases the collision and shadow.

## Conductive basin in Weeping Cistern

- The Pike Warden patrols through a shallow basin. The lever beside the eastern lantern charges the water by hand or via the Rose Hook callback. A chain rattle and a cold ripple precede a single discharge. The southern ledge stays dry, and airborne targets and spell-created ice are insulated.
- Godot smoke validation covered normal interaction, the hook callback, warning timing, cooldown, one hit per activation, damage to the Pike Warden and player, dry ground, jumping, ice and occlusion by a wall. The idle, charging and discharge states were inspected in the normal room renderer.

## Conductive heavy attacks

- A heavy hit from Dawn’s Sorrow that applies electrocution in water can charge one authored water body. After a half-second ripple, a single pulse can reach grounded actors within 150 units. Dry gaps, solid walls and frozen footing limit it. Ghost Girl can step onto dry ground or jump during the warning. Enemies already struck by that swing receive their normal attack damage and affliction without a second hit from the pulse.
- Godot smoke validation exercised the normal heavy-strike damage path in Weeping Brook and verified range, walls, concave banks, jump and ice protection, and the per-swing damage limit. The current trigger is the existing electrocution weapon. Enemy lightning and future spell types remain open.

## Mandatory coding conventions (all future Ghost Girl updates)

- Use literal tab characters for GDScript indentation. Never indent GDScript with spaces or mix tabs and spaces. Apply this to newly created scripts and every modified code block, including tests and tools. Preserve the required syntax of non-GDScript file formats.
- Never declare a variable, parameter, or local named `mods`. The user encountered a problem with that identifier and temporarily renamed it to `a_mode`. Use `a_mode` or a more descriptive non-conflicting identifier, updating all references consistently.
- Before committing, inspect changed GDScript files for leading-space indentation, mixed indentation, and forbidden `mods` identifiers. These are mandatory project-wide rules, not just catacomb conventions. Do not claim validation was performed unless it was actually run.

## Current roadmap — grounded combat and Ashen Catacombs (2026-12-03)

**Development order:** direct tester access first; then genuine level design and combat feel together; Rain and elemental/environmental systems; visual/audio polish and item progression. Ship cohesive expansion-sized changes, not isolated version releases. These are acceptance targets, not claims that the current build has achieved them. The Ashen theme and Sanctum reprise are in the current build.

### 0. Immediate test access
- [x] Five labeled direct debug portals in Lanternhaven's southern plaza to Ashen Catacombs, Hanging Ossuary, Weeping Cistern, Warden's Watch and Last Warden's Sanctum.
- [x] A return-to-town test portal near the entrance of each section, and separate arrival markers. No required quest/discovery flags set by travel.
- [x] Verify travel both directions, save/reload behavior and real engine collision/placement in Godot. Editor/F5 and debug exports only; normal release routes, victory gates and progression remain intact. Standard loot and discovery persistence still applies during tester visits; use a backed-up test save.

### 1. Finish the dungeon as an authored level
- [ ] Redesign all five sections as recognizable, memorable spaces inspired by Elden Ring catacombs and Bloodborne Chalice Dungeons, not a row of same-width grid corridors. Keep narrow threatening routes but add distinct junctions, sightline breaks, burial chambers, ambush doorways, short loops, vertical-feeling spaces where feasible, meaningful landmarks and shortcuts opening back toward earlier safe areas.
- [ ] Give each section a distinct traversal problem and encounter rhythm: entry teaches observation, ossuary rewards careful listening and ambush awareness, cistern introduces water and electrical mechanisms, watch tests group combat and patrol manipulation, sanctum culminates in a deliberately paced boss. These are proposed roles to refine in playtests.
- [ ] Integrate multiple solutions to blockers: Rose Hook, weapon strikes, environmental triggers, stealth and alternate paths where appropriate. Hidden walls should be subtly discoverable by architectural clues, fading/moving with a heavy stone scrape; traps need tells, physical consequence and fair recovery.
- [ ] Validate entry/exit connectivity, collision, corpse routes, alternate solutions, persistent secrets, boss-gated shortcuts, and navigation after gates move. Keep all existing saves and discovery identifiers compatible.

### 2. Grounded, consequential combat
- [ ] Make actions feel heavier and less beginner-like through readable commitment, weapon-dependent startup/active/recovery phases, weighty contact and missed-swing recovery, stamina tradeoffs, grounded acceleration/deceleration, meaningful poise, restrained camera/audio feedback and interruption rules. Investigate actual feel by testing rather than globally adding sluggishness.
- [ ] Strong enemy hits can cause a brief, clearly animated knockdown and recovery; respect poise, attack type, invulnerability rules and safe recovery windows. Perfect enemy parries cause an unmistakable player stun, with reciprocal stun when the player perfectly parries an enemy. Tie the animation, sound, hitstop and input lock to confirmed contact only; prevent unavoidable stun loops.
- [ ] Increase regular enemy movement speeds modestly as a starting tuning experiment (roughly 8–12%, not a fixed mandate); tune per role and test pursuit, spacing, escape, patrol and healing punishment.
- [ ] Two dangerous enemies should be genuinely scary: varied attack timing, flanking, pressure, overlapping recovery windows, spacing and roles that complement one another. Do not make enemies politely queue forever, but keep telegraphs readable and escape/medium-roll-style dodge opportunities skill-dependent. No unavoidable simultaneous hits, homing after commitment or inflated HP as the sole challenge.
- [ ] Give armored enemies convincing metallic impact sounds, shield clanks, glancing blows, armor sparks and distinct flesh/cloth contact where applicable. Use existing material-based collision/audio interfaces where possible; match sound and particles to actual confirmed contact.
- [ ] Refine every attack's arc visual, for Ghost Girl and enemy attacks alike. Author per-direction/per-weapon timing and blade path from actual animation frames, including light/heavy/combo/riposte, scythes, paired blades, polearms and shield/monster attacks. Use suitable thrust trails for thrusts and appropriately shaped ranged release effects rather than a misleading universal slash crescent. Visuals must follow actual contact geometry and active frames, never falsely imply reach or hit through walls. Distinct restrained textures/shaders, eight-frame authored motions where feasible, and careful visual testing across the full weapon/enemy set; quality over speed.
- [ ] Improve the dodge sound; perfect dodges have a distinctive slowed/filtered audio cue and clear feedback only on confirmed avoidance. Add an obtainable unique trinket or headwear that grants short controlled actual slow motion on a perfect dodge; no global timescale leaks into menus, saves, timers or audio, and guard against repeated stacking. Ordinary dodges do not grant this item-only slow-motion mechanic.

### 3. Rain, water and lightning
- [ ] Add a learnable targeted Rain skill, with readable placement, skill costs and remappable binding using existing skill architecture. Real transparent water texture and shader: subtle ripples, reflections, surface distortion, irregular edges and wet stone interaction; no flat drawn blue circle.
- [ ] First cast over blood removes the visible blood evidence in its affected footprint; a second sufficiently overlapping cast forms a standing puddle. On clean ground, first cast wets the area and second overlapping cast creates standing water. Use spatial overlap/radius tolerance instead of identical coordinates, allowing intelligently placed casts to extend/merge pools. This clean-ground rule is a proposed implementation default.
- [x] Environmental runoff in Hollow Veil Moor and the Cistern basin fades the visible stains and removes them from enemy tracking and manual cleanup. Bodies and already-learned suspicion persist. A dry bank or frozen spot in the basin preserves the trail. The targeted Rain spell and puddle formation remain open.
- [ ] Water conducts real lightning/thunder/electrocution attacks and environmental electrical mechanisms. Conductivity follows connected water footprints with bounded propagation, distinct warnings and contact effects, no damage through walls or repeated damage multiplication; wet actors (including the player where appropriate) are subject to clear, consistent rules. Test puzzle solutions and tactical use throughout the game, not just catacombs.
- [ ] Bound pools, lifetime and shader cost; reset room-local water correctly and avoid excessive particle/rendering overhead. Save learned skill safely; transient water does not require new save format unless a persistent puzzle needs a flag.

### 4. HUD, textures and effects
- [ ] Show Rose Hook in exactly one skill slot, retaining the existing hook binding, functionality and remapping. Check all HUD configurations and weapon swaps for duplicates.
- [ ] Replace conspicuous primitive/vector-drawn world objects with proper painted/textured sprites and tasteful shaders. Preserve genuinely good existing drawn weapon art where it works; audit script-generated weapon icons, refine or replace weak ones with distinct high-quality texture artwork that fills the slot and is immediately identifiable. No generic weapons standing in for specific items.
- [ ] Complete remaining Pike variant artwork, individually authored Greatblade combat motions, painted room art and actual animation validation. Use the user's exact Ghost Girl portrait and approved character artwork; no redraw or redesign of her likeness.
- [ ] Improve visual effects across combat, traps, environmental magic, weather and impacts with material-specific texture assets, soft glows, restrained particles and appropriate layering. Keep stylish, clean UI, maintain readability and respect global FX preferences and lower-spec hardware.

### 5. Meaningful stats and progression
- [ ] Audit existing stat formulas, item affixes, skill scaling, stamina/poise/defenses and caps before changing values. Each major stat should produce a noticeable, measurable difference in relevant gameplay; distinguish damage, reach/timing, survivability, resource economy and build identity. Avoid useless rolls, hidden duplicate multipliers, excessive exponential stacking and trivializing encounters.
- [ ] Compare representative low/mid/high gear and stat builds against regular enemies, paired threats and boss encounters. Preserve saved item identity, cosmetic seeds and existing item compatibility; clearly show real effects in stats/tooltips. Tune via repeatable encounter fixtures and actual playtests rather than only increasing numbers.

### Release gate
- [ ] Godot runtime tests for tester travel, all five authored levels, trap/secret/knockdown/parry timing, attack-arc alignment, group threat, Rain/lightning/blood interaction, single hook slot, audiovisual and stat changes, save compatibility and performance. Maintain tabs-only GDScript indentation and never use the prohibited identifier `mods`. A generated asset or authored test is not a verified runtime result.

## Historical committed slice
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


## v361 animation completion slice and dungeon contact polish
Consolidated external art pack contains eight PNG atlases (base plus seven eight-frame actions, 240 cells total); 128 additional idle/walk/guard/hit cells are derived from original painted poses, not new individually painted frames. Existing original PNGs untouched. Repo includes exact SHA256 manifest, installation instructions and an optional strict missing-art test. PNG files are separately delivered, not committed. Guard active window now matches shield raising/lowering, parry indicator limited to the active parry window, stagger playback uses actual stagger duration, bash selects guard poses, defense updates player attack sampling even during recovery, frost affects evasive motion, enemy animation clock respects world pause. Warden corpse has a fallback if base PNG missing. Ground loot and catacomb interactions check physical wall occlusion; blood cleaning rechecks LOS; concealed body collider is disabled. Local atlas validation: dimensions, nonempty cells, margins, SHA256 and ZIP CRC. GDScript conventions checked, Godot runtime not executed. Distinct Pike/Greatblade art and painterly dungeon backgrounds remain open, followed by the slower original piano soundtrack.


## v362 Greatblade visuals and catacomb material detail
Distinct Greatblade art: 16 newly generated painted directional base poses; seven derived 8x4 sheets (240 cells including base), optional separate Greatblade folder. Existing role 3 selects the variant for idle, movement, attacks, hit, evade and corpse textures; missing variant action sheet falls back to its own base, not a shield knight. Slash motion is an interpolated windup/return approximation and death a rotated fall, not fully authored sweep/fall poses. PNGs distributed in separate Greatblade art pack; exact hash manifest and strict asset test in repository. Pike artwork is still outstanding. All five catacomb backgrounds now have additional original, collision-aligned vector reliefs, varied stone, arches, and individual visual motifs: entry rose seals, skull niches in ossuary, wet floor and grates in cistern, heraldic banners in watch, effigies and floor medallion in sanctum. All decoration is noninteractive, no walls, routes, portals or save state changed. This is a material/detail pass, not finished hand-painted environments. Godot tests remain unexecuted. Slower piano soundtrack remains queued.


## v363 original user idle portrait
Use the user's uploaded image(20261203-001110).png, not generated replacements. Native 1536x1872, 192x208 cells, 57 populated frames; row index 2 horizontally corrected and border-connected pure black made transparent. Original visible RGB verified unchanged after crop/flip. Regular HUD idle uses row 0 (six subtle frames) and row 5 (eight blink frames); existing contextual reactions and low-health state remain unchanged. Other rows retained for possible later dialogue, no dialogue feature added. Separate asset ZIP installs GhostGirl2/assets/ui/ghost_portrait_user_v363.png. Older atlas remains fallback until installed. SHA256 1ed8f9b5f015fed68e29626ca83a69fc4f24e896de7a9bbe88ccec333b1194c2. Strict smoke test authored, not run; Godot unavailable.


## v365 direction refinement: darkness, interwoven levels and artistry
- Single interconnected dungeon floor, with stairs, local height changes, overlooked galleries and paths into previously unreachable regions of earlier rooms. Plan deliberate loops, genuine collision-aware traversal and useful shortcuts rather than separate floor mazes. Gallery implementation still pending at this commit.
- Deep darkness as gameplay: handheld fire/lantern, warm localized lights, occluding walls, readable contact silhouettes, stealth/AI integration later. Preserve low-spec performance and ensure gameplay lighting survives decorative FX settings.
- Original diverse enemy art: Pike Warden first, more armored/unarmored humanoids and monsters, dedicated directional eight-frame motions where feasible. Art pending. Reward actions through confirmed audio/visual effects and expressive animation; inspirations include FromSoftware's interconnected levels and deliberate combat, Diablo II's item identity, Hollow Knight's movement readability, and Fear & Hunger 1/2's oppressive atmosphere. No copied assets.
- Optional Ghost Girl skins, including full closed-visor knight armor with complete directional locomotion, dodge, attacks, parry, casting, hook and death. Preserve exact approved default art, cosmetics, item stats, attachment anchors and saves. Not implemented.
- Original slow sparse melancholic solo piano, simple notes and silence, gentle sustain/reverb, no busy arrangement. Complete after gameplay/visual scope; no copied melodies or score yet.

### v365 darkness slice
All five catacomb rooms use room-owned CanvasModulate darkness, 20 placed textured flame sources using existing assets, remappable portable lantern (J, starts lit) with wall occluders and warm light; gameplay light unaffected by decorative atmosphere OFF. Lantern state session-only. Existing ruin/damp soundscape profiles extended to catacombs. Actual Godot render brightness, compatibility renderer shadows, movement and AI visibility not tested. Static checks: 20 fire source anchors selected from authored walkable cells; tabs-only and prohibited identifier checks. No local worktree or saves modified. New work branched from merged main.


### v365 first interwoven gallery shortcut
The northern Cistern corridor ascends into a new previously inaccessible region of the entrance room, with reciprocal stair links and dedicated arrival markers. Four new walkable cells, matching collision cutout, textured-flame marker and an actual gated staircase passage lead back down into the entrance's earlier eastern chamber. Lever on gallery side persists via existing atomic discovery save. Stair gate cannot be broken from below; existing unrelated gates/loot remain unchanged. Static flood fill verifies gallery unreachable from lower entrance while gate is closed, reachable after opening, and cistern staircase reachable despite original closed bar gate. All entrance floor centers checked against collision rectangles. Existing material patterns and interim stair reliefs are not final painted art. Local height is represented by top-down level layout/stair transition, not full elevation simulation. Runtime and visual tests remain outstanding, including actual portal arrival, lever interaction and shadow behavior. No local worktree/save touched. Smoke script authored, not executed.


### v366 light and stealth integration
Fixed flames now use wall-shadowed PointLight2D pools, smaller unshaded glow cores, and collision-backed barriers cast shadows until opening completes (including restored discoveries). The player lantern illuminates the player for enemy detection; extinguishing it reduces humanoid visual detection reach and accumulation in unlit corridors, but nearby fire restores visibility, walls block the fire sample, and close contact remains detectable. Hearing, corpse investigation, awareness memory and committed attack geometry remain unchanged. Exposure samples are cached once per physics frame/player position and do not depend on decorative quality settings. Initial tuning: unlit sight reach 38% of normal with a close-range floor up to 80 units; sight accumulation 38% away from contact. Non-catacomb humanoids use normal visibility. This is a first gameplay tuning pass, not a claim of final stealth balance. Added a smoke script for exposure curves and barrier shadow lifecycle; GDScript convention and JS reference-curve checks passed, Godot execution and visual verification unavailable. Existing local worktree and saves were not touched. Pike art, further gallery design, original piano score and other roadmap items remain open.


### v367 combat audio and dodge commitment
Replaced the active hook chime with cast/latch metal and a hook-owned looping chain reel while physically pulling/retracting; stop on finish/cancel, mute and pause handling. Removed the old duplicate dodge wisp and charged-bow swing sound; new cached original synthesized physical-foley cues for bow nock/draw/release, crossbow, dagger/throw charging, spell charging/release, armored contact, ordinary dodge, confirmed evade, perfect dodge and parry/perfect parry. Perfect dodge uses a low filtered pressure tail, perfect parry a sharper inharmonic steel clash; no global timescale change. Warden roles use metallic impact metadata. Full 0.33-second dodge movement grants immunity through a separate damage predicate, followed by 0.16-second vulnerable stationary recovery before control returns (late attacks may buffer, not cancel); existing generic post-hit immunity preserved separately. Existing counter/lunge windows extended only by recovery duration to preserve post-recovery opportunity. Reset and damage interrupt recovery. No save format changes. Static coding checks and source wiring checks passed; new Godot smoke test authored, not run. Audio is synthesized, not real recordings, and has not been auditioned in game, so final sound quality and gameplay feel require playtesting. Local files and saves untouched.


### v368 shared music calibration
Measured all five actual score WAVs; up to 8.05 dB active-RMS mismatch confirmed. Fixed track gain trims in the single persistent score controller, including both fade paths and initial switch. Town reference unchanged, all five matched within 0.01 dB using the selected RMS proxy; existing global music settings, original audio files, dynamics and room transitions preserved. See MUSIC_LOUDNESS_V368.md. Static numeric/source checks passed; authored Godot smoke test not executed and perceived loudness not auditioned in game.
