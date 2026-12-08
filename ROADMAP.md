# Ghost Girl — Master Development Roadmap

> **Product north star:** Ghost Girl is **first and foremost a rare seeded-item collecting, trading, and showcasing game**. Players should dream about finding an extraordinarily rare, visually recognizable item; enjoy owning it; proudly display it; and eventually trade with other players. Think of the enduring item hunt and social prestige of *Diablo II*, with **light, accessible everyday combat**. The deliberate, high-skill feel of *Bloodborne* is important **for an optional competitive challenge and leaderboard track**, not a difficulty barrier between casual collectors and their loot.
>
> **This is the canonical product-priority document for the repository.** See [AGENTS.md](AGENTS.md) for instructions to coding agents.

_Last updated: 2026-12-01 · Godot 4 · living design and delivery plan, not a claim of completion or a release-date promise._

## P0 — Ghost Girl player animation reconstruction (owner direction, 2026-12-07)

**Current #1 player-facing development priority.** Owner explicitly supersedes the older content-first sequence for this bounded gameplay-polish milestone. Pause new areas, weapons, item features and other expansion until the existing player animation family meets the acceptance gate. Save/item integrity, the collection-first product north star and the finish-the-game charter remain binding. This is a new owner directive, not a claim that the artwork has been repaired.

### Approved likeness and actual authored motion

- The newer **southwest and southeast idle sprites are the definitive visual master references** for every player pose; compare the cardinal idle views for direction-specific perspective. Keep the approved face, hair, dress and taller, long-legged anatomy consistent. Crouch by anatomically bending knees, hips and torso, not by vertically compressing the character or shortening her legs.
- Exactly eight genuinely distinct authored pose frames per player directional clip in this overhaul; inspect all eight compass directions, transitions and weapon grip/ground anchors. Preserve intentional timing and the existing atlas/resource contracts. Do not pad with duplicates, whole-sprite bobbing, re-used unrelated action poses, or a mirrored old-proportion pose presented as new artwork. Disclose compositing methods and do not call them hand-painted.
- Walking requires genuinely articulated feet and legs: alternating contact, load, passing, lift and swing, stable planted feet relative to travel, natural weight transfer, no skating. Review at game scale, enlarged, and during direction changes.
- Remove old-proportion frames from active attack, guard/parry and heavy-bow playback once matching replacements have been authored and verified. Do not indiscriminately delete source artwork: preserve historical assets and check shared references before removal. Fallback routes must preserve action intent, current weapon, facing and approved anatomy; missing art remains a blocker, not permission to silently use unrelated obsolete poses.
- Highest combat-art priorities: heavy melee, bow light/heavy (including charged, airborne and directional release as applicable), parry/guard, then other attacks. Give each eight-frame action a coherent anticipation, acceleration, impact/release, follow-through and recovery; bow draw/hold/release needs actual hand, string and shoulder motion plus recoil, not an unarmed slash or idle/walk surrogate. Preserve gameplay timing, stamina, damage, reach, existing charge/release and save/item identity unless separately authorized.

### Actual swing-derived effects

- For each specific clip and direction, inspect the real rendered hand, weapon grip, blade/edge/tip positions, occlusion and frame weights. Derive the sweep shape, orientation, width and timing from that trajectory. The existing `scripts/animation/weapon_sweep_trail.gd` and `weapon_render_contract.gd` are starting points, not proof that all clips are correctly calibrated.
- A heavy swing needs a strong weighty arc when its actual trajectory supports one; a light swing uses a smaller, sharper wake. Scythe curves must follow the actual curved cutting edge and changing orientation; thrusts need narrow forward motion instead of a generic crescent. Bow shots need effects matched to their true action (draw, release, string recoil, arrow launch; an arc only where an actual sweeping movement warrants one). No detached generic arcs, direction-independent effect sprites or weapon-class presets as substitutes for measured motion. Synchronize active sweep/release with the existing physical hit/projectile gate; no additional damage or hitboxes. Avoid fake contact effects on misses.

### Implementation and acceptance order

1. Inspect the approved SW/SE idle artwork and reference library; export the actual installed body frames and identify source/region, duplicates and obsolete fallback routes. Existing draft [PR #343](https://github.com/sinnes7kx/2D-Game/pull/343) is a useful audit, not an implemented art fix; it documents identical south heavy frames 04/05, forged-bow unarmed/idle fallback and guard/parry pose reuse. Verify findings against the current main checkout.
2. Author the coherent eight-pose locomotion/crouch baseline; replace legacy heavy, bow and parry rows with matching directional action-specific art, then audit the remaining attack/fallback family. Calibrate actual weapon anchors and trajectory-derived FX only after the new poses are in place.
3. Verify resolved clips and distinct poses in Godot, compare baseline and revised game-scale frame strips, test walk/crouch transitions, charged bow, parry, light/heavy scythe and other weapon attacks in all applicable directions. Review real swing effects with equipment variants, hit/miss and interruption. Require headless checks plus real F5/player visual acceptance; do not mark complete based on a static manifest or frame count alone.

**Session evidence (2026-12-07):** main baseline inspected at `a9948005583206224b35335f3a9ec2797fca5da7`; draft PR #343 targets main, is unmerged and has an unexecuted installed-frame audit exporter. Owner-provided Linux Godot executable reports `4.5.1.stable.official.f62fdbde1` under `--headless --version`; this verifies the executable only, not project import or gameplay. Direct Git access from the local engine environment fails DNS resolution for github.com. GitHub connector can inspect and update text files, but no complete local main checkout or visual reference review was available for this session. No binary sprite replacement, visual acceptance, project engine test, or gameplay fix claimed. Next concrete step: obtain a current local project checkout, visually inspect SW/SE references, run the installed-frame audit and begin genuine replacement poses. Deliver via the repository rather than repeated standalone ZIP uploads.

**Manual repository implementation (2026-12-07; draft branch `fix/scythe-cutting-edge-trail`):** Existing scythe sweep now samples the rig's real 13-point inner cutting contour (the same bevel used by the weapon renderer), including seeded curvature and sidedness, then sweeps the observed edge through world space. Heavy wake is stronger/longer; stationary local edge poses do not generate a trail from character translation. Hidden/invalid rigs, clip changes, phase resets and abrupt rig-origin displacement clear history; existing active-sweep timing, item appearance, attack mechanics and all other weapon effects remain unchanged. Actual SW/SE locomotion atlas, representative old heavy/unarmed frames and the four concept-reference sheets were visually inspected through GitHub; full source-sheet retrieval failed. No body artwork has been replaced. Existing `weapon_render_contract_smoke.gd` receives contour and motion assertions (not executed against the full project). The exact committed trail script (blob `87b682451c59c83617e49d9fa83c3d9d81f9d1e5`) parsed and passed isolated Godot 4.5.1 geometry, sampling, visibility, translation, large-turn, reset and fade assertions with stubbed dependencies and the original contour calculation. Full project checkout/import, real in-game visual review, impact-timing calibration and the existing registered smoke suite are still blocked by local GitHub DNS. Not merged or accepted. Do not mark the animation overhaul complete. Next: use the actual installed-frame exporter in #343, author real eight-pose replacements for heavy/bow/parry and locomotion/crouch, and validate matching wrists and release/impact frames in-engine.

## Mandatory owner development standards (2026-12-03)

Read this section and the full roadmap before **any** planning, implementation, art generation, debugging, review or release. These are permanent acceptance gates, not optional suggestions. They supplement the collection-first mission, current interconnected-dungeon priority and existing save/item safeguards.

### Functional delivery and engineering

- Build actual functional updates. Every advertised feature must be wired into the live game or its intended real workflow, with working state, input, behavior, persistence where applicable, and meaningful verification.
- Do **NOT** create mock functionality presented as completed features. A mockup, prototype, isolated lab, placeholder asset, static check, or unexecuted test is not a finished or playtested feature. Label incomplete work explicitly and describe what remains; do not silently substitute demonstrations for production integration.
- No fabricated vulnerability findings. Report security issues only when supported by actual inspected evidence and reproducible verification; distinguish confirmed findings, suspected risks, and untested assumptions. Never invent test results, runtime behavior, performance improvements, or security claims.
- Use modular, strongly typed architecture. In GDScript use explicit parameter/return/member/local types and typed resources/collections where practical; avoid unnecessary Variant/dynamic calls, duplicated systems and giant monolithic additions. Define clear ownership, contracts and failure behavior; preserve established resource paths and save compatibility.
- Keep the interface responsive. Avoid blocking main-thread work and unnecessary per-frame processing; use bounded batches, caches, appropriate asynchronous/background loading where safe, and maintain usable feedback and cancellation for long operations.
- Optimize resource consumption. Measure frame time, memory, load time and expensive operations where possible; preserve quality presets and low-spec compatibility. Do not claim measured improvements without measurements. Never trade correctness or item integrity for speed.
- Document architectural decisions: problem, alternatives, selected approach and rationale, affected contracts, trade-offs, testing evidence, risks, migration and rollback. Keep the architecture map and roadmap accurate.
- Preserve existing working functionality, approved character art, item identity, saves, controls, scene compatibility and prior improvements. Inspect latest main and pending PRs first; extend rather than duplicate; add regressions and exercise actual gameplay. Do not silently regress previous work.
- **Develop substantial, coherent releases rather than numerous trivial updates.** Group related fixes, systems, artwork, integration, tests and polish around a complete player-facing outcome. Internal incremental commits are encouraged; avoid fragmenting one feature into many tiny releases/PRs. Isolated urgent fixes are appropriate when necessary to restore functionality or protect data, but do not use them to substitute for completing the feature.

### Ghost Girl: atmosphere, items and texture quality

- Ghost Girl must feel beautiful, somber, melancholic and immersive. Compose original gothic dark-fairytale environments, restrained screen shaders/color grading, believable lighting and shadow, environmental sound effects, emotionally resonant music and meaningful silence. Effects should strengthen atmosphere and readability rather than hide poor art or clutter play.
- Each completed section requires a polish pass: revisit and refine earlier work in that section, including actual gameplay, atmosphere, animation, lighting, textures, sound transitions, UI and performance. Fix obvious inconsistencies and regressions before moving on; verify in-engine whenever possible. Do not leave an accumulation of half-finished systems.
- Compare item design against **Diablo II** and **Path of Exile**: inspect their item tooltip hierarchy, memorable names, distinctive unique mechanics and interesting build interactions as design references. Add original Ghost Girl equivalents with clear stat/effect wording, readable rarity hierarchy, meaningful conditional or unique effects, balanced interactions, confirmed gameplay behavior, and genuine seeded-item identity. Do not copy their names, proprietary assets, text or exact presentation wholesale. Preserve the existing collector-first priorities, save compatibility and tooltip readability.
- **Replace drawn placeholder textures with real texture assets.** Prioritize visibly repeated SVG/procedural flat surfaces, placeholder floor/wall art and generic object materials. Use original authored textured raster art or appropriately licensed and documented real material textures (stone, wood, metal, fabric, water, etc.), integrated with scene geometry, lighting and collision. Maintain a coherent painterly gothic look; do not replace the approved Ghost Girl sprites or indiscriminately overwrite established art. No recolored/cloned room backgrounds as new environments. Track asset provenance, import settings, texture memory and visual quality. A vector layout or engineering lab may remain explicitly temporary, never final texture quality.

### Release acceptance gate

Before declaring a section or release complete, verify the integrated feature in its intended player workflow; check old saves, relevant regressions, UI responsiveness, resource use and visual/audio polish. Review current main and merge dependencies. Report separately: source implementation, static checks, Godot headless execution, interactive F5 playtest, and mainline integration. If tools/assets/engine access are unavailable, disclose the blocker, keep the work marked incomplete or review-only, and never describe it as a finished release. Follow the existing manual CI budget rule. No new dungeon expansion as a substitute for completing the existing authored interconnected dungeon.

## Chaos — witnessed morality, redemption and outlaw progression (owner direction, 2026-12-05)

**Planned; not implemented.** The owner wants a consequential, reversible morality system tied to actual animal handling, rescue encounters, witnessed harm, faction behavior and world routes. Read the [Chaos design and acceptance plan](GhostGirl2/docs/CHAOS.md) before implementation. This is an approved roadmap addition, not a mandate to interrupt the stabilization and playable-chapter gates in [DEVELOPMENT_CHARTER.md](DEVELOPMENT_CHARTER.md).

- Start at 0; a signed integer spans -50 (heroic reputation) to +50 (maximum Chaos). A completed act of aid reduces Chaos once; a witnessed harmful act increases it once regardless of witness count. Carrying and gently releasing an ordinary animal are neutral; actually freeing a trapped rabbit is aid. Animals can be carried, released, thrown and killed by a sufficiently hard physical impact.
- Witnesses need a clear view of the harmful act; use directional visibility and obstruction, not global knowledge. Ordinary legitimate combat is not automatically an evil act. No farming the same rescue or repeated impact.
- Positive thresholds: +10 guard warning; +11 outlaw factions cease attacking on sight and offer a membership job with a horns item; +20 intermittent wilderness bounty invasions; +30 ordinary town gate refusal and access to a hidden road to an outlaw settlement with merchants and objectives; +40 stronger/more frequent bounty groups; +50 town guards attack on sight.
- Negative thresholds: -10 warmer NPC comments and reactions; -11 trusted access to additional friendly-town areas and a halo item. Rewards at -20, -30, -40 and -50 are undecided (the owner's isolated “20” in the negative table is interpreted as -20). Do not implement invented benefits without approval.
- Brief minimal devil/angel icon on an actual increase/decrease, fading away. Normally no numerical meter; at +30 or higher show the persistent devil icon with escalating appearance through +50; below -30 show the corresponding angel icon through -50. Exact negative boundary is strictly below -30 as specified, pending any later symmetry decision.
- Dropping below a tier removes that tier's ongoing consequence. Wild rescues remain available at high Chaos, including +50, and support redemption without town entry. The outlaw route is an optional alternate world branch, not a prerequisite for collecting ordinary rare items. No removal or reroll of earned/owned items.
- Deliver as a bounded, verified playable slice using existing wildlife, carry/throw, stealth visibility, town dialogue, room graph, save and encounter systems; expand to the full settlement only after the foundation and player-facing loop are accepted. Exact map anchor, settlement name, invasion cadence, negative-tier rewards and progression balance remain open.

## Owner-approved 4.0 development direction (2026-11-30; revised priorities)

The [official Road to Ghost Girl 4.0](GhostGirl2/docs/ROADMAP_4_0.md) contains the detailed approved development plan. It supplements this canonical master roadmap and retains the collection-first north star, save integrity, seeded rarity, approachable PvE, showcasing, secure future trading and optional competitive track. It does not erase historical plans or declare pending source/asset work complete.

**Latest owner-directed sequence (2026-12-01): actual explorable areas and meaningful activities first, with melancholic artistic ambience as a permanent requirement and continuous P0 safeguards.** The previous UI/texture/housing-first sequence below is historical where it conflicts with this instruction. Collection-first product goals remain unchanged.

### Permanent atmosphere and curiosity principles (owner confirmed)

- Music with emotion: original, memorable slow piano notes and melodies, delicate strings, distant bells, gentle transitions and meaningful silence. Avoid incessant busy music. Preserve independent music/ambience controls and regional musical identity.
- Environmental storytelling: forgotten letters, abandoned belongings, candles, memorials and traces of previous lives. Keep observations short, understated and optional.
- Reward curiosity: E should respond naturally to interesting nearby objects even when no prompt or quest marker is present. Use forgiving close-range selection, preserve priority of normal doors/loot/NPCs, and keep hidden interactions local and unobstructed. Some discoveries offer only a beautiful moment, not XP or equipment.
- Living scenery: wind, rain, ripples/reflections, moving foliage, drifting petals, wildlife and selective lighting; avoid excessive particles, noise, screen clutter or blocked combat readability.
- Rare memorable moments: occasional supernatural events and unexpected discoveries, not guaranteed spectacles every visit. Keep presentation RNG separate from loot, prevent event spam and clean up on leaving rooms.
- Artistic consistency: original painterly gothic environments, melancholic dark-fairytale atmosphere, restrained UI and effects, approved Ghost Girl appearance preserved. Original SVG layouts are a first pass, not finished painted art. Keep distinct compositions, editor-editable geometry and low-spec performance.

### Player creativity and systemic multi-solution challenges (owner-directed core priority)

**Reward ingenuity rather than guessing the developer's intended solution.** Design the obstacle and its physical, magical and social rules first, not a prescribed sequence of buttons. Let players combine familiar tools, equipment abilities, environmental objects, knowledge and relationships in unexpected but consistent ways. Creative problem-solving is a primary exploration feature, alongside the rare-item hunt, not optional final polish.

#### Reference encounter: a river without a bridge

The forest route ends at a river with trees on the bank, believable terrain and a visible destination beyond. Offer several genuinely functional approaches to the same crossing:

| Approach | What the player can discover and do | Meaningful consequence |
| --- | --- | --- |
| Environmental ingenuity | Use the rose hook to pull/fell a suitable nearby tree, orient the fallen trunk across the gap and walk over its real collision-supported surface. | A physical crossing remains available after revisiting; no special rare item required. |
| Equipment/build ingenuity | Recognize that an equipped weapon's airborne forward dash or another legitimate traversal skill can span the gap. Use its actual range, trajectory, stamina/cooldown and landing clearance. | Cross immediately without needing to construct a bridge; the crossing itself need not alter the world. |
| Social/quest ingenuity | Discover a carpenter, gain their help through dialogue, a relevant key item or an optional task, and let them construct a bridge. | A persistent constructed crossing and a meaningful NPC/world outcome, using save-safe progression. |

These are reference designs, not claims that all three routes are already implemented. Inspect the existing tree-felling, hook, water, airborne ability, inventory and NPC systems before extending them. Do not make any specific rare weapon mandatory or introduce an artificial invisible wall that blocks an otherwise legitimate traversal skill. Provide an accessible solution with ordinary tools or an obtainable alternative, and a safe way back for each successful route.

#### Systemic puzzle design rules

- Give important obstacles multiple materially different solutions wherever practical (aim for at least two; three or more for signature puzzles). Not every small lock or atmospheric detail needs this complexity. Prefer reusable rules over per-puzzle scripted answer lists.
- Telegraph possibilities through natural affordances: leaning trees, ropes, damaged supports, water, loose stones, cold surfaces, switches, tools, NPC remarks and inscriptions. Let E inspect or interact with interesting objects without obvious markers. Offer optional contextual hints after exploration, not compulsory instructions that spoil solutions.
- Make abilities useful outside combat: hook pulling, carrying/throwing, environmental fire/frost, legitimate airborne movement, knockback and weapon-specific traversal can enable shortcuts or alternate solutions when the simulation supports them. Respect real geometry, resource costs and fair boundaries rather than granting success from a cosmetic effect or weapon name.
- Allow combining systems: move a crate to a switch, pull a beam into place, freeze water where suitable, use a fallen tree to reach a ledge, exchange a found item for an artisan's help, or discover another plausible route. Evaluate actual world state, not the exact order of actions. Avoid inventing universal affordances for objects that are only decorative; make physical differences legible.
- Reward creativity with satisfying consequences: new routes, persistent shortcuts, discoveries, optional hidden caches, distinct dialogue or recognition, and occasionally appropriate cosmetic/collection rewards. Reward the achieved objective once, independently of method; optional method recognition must not duplicate loot, inflate seeded rarity, or encourage repeating an exploit. Never punish an equally valid solution just because it is simpler or different from the preferred route.
- Preserve player freedom and recoverability. Test each supported path, mixed approaches, leaving/re-entering, interrupted construction, failed saves, missing/depleted gear, and alternate return routes. Persist completed physical changes through existing save-safe ownership/progress contracts; transient movement stays transient. Avoid consuming irreplaceable equipment, mandatory rare drops, irreversible dead ends or bypassing unrelated progression gates.
- Start with one substantial real river-crossing vertical slice, then expand the shared rules through existing and new regions. A meaningful activity should be more than a chest or a text prompt. Demonstrate actual traversal and state changes in Godot; source checks alone do not prove an emergent puzzle works.

## Owner correction — interconnected dungeon reconstruction is the next priority

**Do not expand the dungeon count until an existing dungeon demonstrates distinctive authored level design.** Revisit recognizable rooms at different heights and from different directions, with visible inaccessible doors, galleries and treasures that become reachable by exploration. Real stairs, ramps, ladders, balconies, bridge-underpass overlap and height-aware collision/rendering/interaction are required, not just teleport links or painted staircases. Use persistent far-side gates, ladders and shortcuts to connect earlier rest points and routes. Different rooms/floors must have individual architecture, dimensions, materials, landmarks, encounters, ambient identity and activities; no reused or recolored art as a new location. Build and verify one coherent dungeon before spreading its reusable mechanics (not its geometry/art) to others.

**PR #291, first source slice only:** rebuilt Entrance (85 navigable cells) and Cistern (79 navigable cells) with separate original geometry-aligned vector compositions and a new long gallery return to the entrance rest area. Both existing and new stair gates persist; original item/loot/discovery IDs remain. Eight topology assertions passed; additionally compared all authored floor cells with wall polygons and verified 54 node positions were not inside the generated walls. Existing registered Godot fixtures extended, not run. These remain flat projected walkable stair runs, not true overlapping elevation, and the art is vector layout artwork, not finished painterly assets. Next acceptance gate: implement isolated height-aware crossing with safe movement, same-level collision and interaction, rendering/occlusion and recovery; verify in Godot before further content. Other three catacomb rooms and final raster art are outstanding. #289 and #290 remain open; preserve separate combat/audio and lighting/tools changes on mainline integration.

### Immediate content-first development queue (owner-directed)

**Priority now: actual areas and things to do in them.** Atmosphere is an enduring design requirement, not a separate polish-only milestone that delays playable exploration. Bundle interconnected work into substantial region updates with fewer PRs.

1. Complete coherent regional routes: larger genuinely walkable outdoor areas, distinct indoor dungeons, branches, landmarks, optional secret chambers, shortcuts and reciprocal exits. Existing routes and saves remain intact.
2. Populate both existing and new regions with meaningful activities, prioritizing systemic multi-solution obstacles and creative combinations of physical, magical and social tools: exploration puzzles, rose-hook traversal, environmental switches, breakables, secrets, rare encounters and short optional tasks with tangible outcomes. Use the existing systems where possible; create new mechanics when they add actual play.
3. Give locations a purpose: accessible farming circuits, region-specific encounter/loot opportunities, save-safe one-time treasure, rest points, optional lore and rewards worth discovering. Keep seeded rarity honest, avoid guaranteed inflation, and never require high-skill combat for everyday collecting.
4. Add distinctive optional mini-dungeons, minibosses and bosses with readable counterplay, alternate approaches and replayable activities. Maintain peaceful spaces and opportunities to enjoy the scenery; don't fill every room with enemies.
5. Connect revisits to meaningful discovery: shortcuts opened, optional clues, rare variants, rotating events and repeatable challenges. Separate one-time rewards from repeatable sources; preserve rollback and existing item identity.
6. Apply atmosphere and art within each region milestone; prioritize genuinely playable routes, activities and original assets over isolated NPC/UI/cosmetic tweaks. Fix blocking runtime/import/save issues immediately; defer nonblocking UI, character/combo, XP/talent and housing-only expansion until content milestones warrant them.

**Region acceptance:** each substantial update should demonstrate reachable new or enriched space, at least one meaningful activity beyond crossing a room, alternate valid solutions for signature obstacles, a clear reason to explore/revisit, distinct art direction, accessible exits and preserved saves. Report actual assets, registered tests, runtime/visual/audio acceptance and remaining limitations separately. Do not equate source/geometry checks with a playable release. No fixed area count, release date or balance values are implied.

**Current integration checkpoint (2026-12-01):** #253 Western Expansion and #254 Eastern Depths are merged (seven added room scenes; runtime/painted-art acceptance still open). #255 Veiled Rose District (four further rooms) and #256 Quiet Melodies & Environmental Discovery (three synthesized piano tracks, twenty unmarked interactions) are open drafts, not shipped. Integrate and verify them before claiming their content is available; preserve their independent changes when reconciling shared roadmap/source edits.

**Housing showcase revision (latest owner decision):** retire the standalone collection vault/showcase screen; player-owned houses will eventually provide personal display rooms, furniture and item showcases. Physical town stash is ordinary storage, not a showcase destination. Keep legacy vault save records, existing display assignments, favorites, locks, unresolved items and transfer safety. Current public displays remain inspectable only. No housing or global ownership system is implemented. Historical collection-vault plans below are superseded where they conflict with this direction. P0 save, import and runtime safeguards remain continuous release gates, not deferred bugs. The detailed roadmap distinguishes source-present and verified work.

The historical version-window table is retained for planning context; the content-first queue above controls immediate work and may bring exploration forward ahead of the old windows.

| Target | Primary focus |
| --- | --- |
| v3.26–3.30 | Traveling merchants/strangers, NPC friendships/rivalries, rare celebrations, unexpected quest-potential encounters; NPC scale |
| v3.31–3.40 | Existing texture work advanced; resume remaining detailed environmental/HUD/item art after UI completion |
| v3.41–3.45 | Immediate UI completion; continuous asset integration/reliability; then remaining texture art and distinct walkable town interiors |
| v3.46–3.50 | Fresher diagonal attacks,  alternative/refined animations, head attachment fixes, fix the old attack frames still being used and replace them carefully with with the new ones (idle animations, diagonal animations are the new ones). |
| v3.51–3.60 | Character XP and leveling |
| v3.61–3.70 | Talent trees, build diversity, starter familiar, active support skills and minimal tips |
| v3.71–3.80 | Weapon classes and distinct art, innate crit/attack speed, compatible affix pools, status effects |
| v3.81–3.85 | Ground item art and rarity hover, loot, equipment and crafting |
| v3.86–3.90 | Smarter enemies, tactical bosses and phase transitions |
| v3.91–3.95 | Expanded gothic/surreal world map, exploration, secrets and endgame |
| v3.96–3.99 | Sound variety, performance, continuous refinement and release testing |
| **v4.0** | **Cohesive RPG release, subject to all release gates** |

**Specific owner decisions:** wand spell power is wand-only for new rolls; daggers have 10% innate critical chance as the initial reference, with conservative rolled crit modifiers; all weapon bases get innate attack speed and crit. Hide weapon/item-level text for now, preserve underlying iLvl, and only reintroduce it under ALT later. Replace Range text with weapon class in the compact tooltip, remove redundant Inspect/skill hints, preserve six rolled colors and genuine Prismatic rarity. Actual textures, performance and refinement are ongoing requirements. Other balance values and version windows remain provisional; preserve existing saved items and accessible collecting.

### Directional walking speed experiment (owner-requested, 2026-12-05)

- Ground movement now blends between full speed forward, 84% sideways and 64% backward relative to aim or target lock. The locomotion check and isolated live player test passed at 175, 147 and 112 px/s respectively. Keep the experiment in review for feedback on feel.
### World scenery finish (owner-approved visual direction, 2026-12-05)

- The shared room binder applies a texture finish to world scenery across regions. Foliage receives the strongest needle and bark softening. Stone and wood retain more detail, and lantern glass and iron receive a lighter pass. The treatment leaves existing effect materials, character art, and keyed backdrop and wall blends intact.
- Rendered checks captured Lanternhaven, Westwood Road and the Ashen Catacomb entrance with the live shader. Each room uses the same scene-binding path. Full-world visual and hardware coverage remain open.

### Lanternhaven forest town expansion (owner-requested, 2026-12-05)

- The walkable map extends to 7200 × 4800. The central districts occupy about twice the old town footprint, with original-size buildings spaced along curved lanes. The surrounding woodland adds roughly two old-town footprints of land and 256 mature pines. The west road joins Westwood, the south road reaches Moonwake Crypt and the east road leads to the Colosseum. Reciprocal arrivals sit inward from exits.
- Visible terrain samples the existing raster material atlas through a road coverage mask. House exteriors use the existing brick and slate textures, and the pines and trail lanterns reuse Westwood artwork. Selected windows and trail lanterns cast real light. Dark windows use separate pane tinting. Five exterior entrances use the oak-door texture cut into a frame and a hinged panel, with movement locked for the opening beat and fade.
- Existing town checkpoint and dropped-item coordinates move into the expanded layout on read. New town positions carry a layout marker. Resource paths for item definitions and saved item identity stay stable. To downgrade to a build before this expansion, collect items from the expanded town floor or use a pre-expansion save backup.
- Godot validation covers town links, stash and collection transfer, unobstructed Fletcher lanes, and the opening through Lanternhaven. The rendered check exercised the door movement lock and walking through the Westwood exit, alongside views of the plaza, housing and forest. The town-resident fixture still stops at the same traveler directional-art assertion on the pre-expansion scene. A full walking tour and hardware performance review remain open.

### Bell Crypt onboarding, pursuit and Lanternhaven polish (2026-12-05)

- Fresh saves wake in the Bell Crypt. Brief in-world tutorial cards use current keybindings for movement, the Rose Hook, sneaking past the Bell Keeper, and attacking if the player takes the northern route. The real hook-and-ring gate leads to Lanternhaven. Existing opening discoveries and save migration rules still determine resume behavior.
- Confirmed enemy hits use short directional glints and textured fragments, with stronger bursts for heavier damage. Alerted enemies pursue at a speed that accounts for equipped sprint bonuses. A renewed sighting resets ten seconds of search memory. Attack timing, recovery and movement impairments retain their combat roles.
- Lanternhaven reuses thirteen Westwood lantern textures and places eighteen collision-backed pines along the curved lanes. House silhouettes cover the player behind the buildings and let them render in front at the doors. The Fletcher challenge, reward and training dummies share a southeast practice yard.
- Cinder Yew, Winterthorn and Dawnlace bows apply Fire, Cold and Light respectively at every quality. Standard versions gain 10% shot damage and unique versions retain 20%. The authored element also drives the arrow appearance, status effect and tooltip. Item IDs, loot odds and save format are preserved.
- Godot smoke checks cover the opening through Lanternhaven, the remapped sneak prompt and fade, enemy contact feedback, pursuit memory, the Fletcher range, town geometry and elemental bow tooltips. Rendered review covered the town, house foregrounds and the Bell Crypt prompt. A full manual playthrough remains open.

### Lanternhaven visits, hearth gathering and first textured props (2026-11-30)

- Owner follow-up: dark gothic forge and bow bench, earth/road and stone/slate materials, and a warm oak door that opens the existing stash. Edrin's hammer strikes periodically during active smithing and respects the ambience volume. Three notes were added to the town music loop. Room-owned footprints fade on authored Westwood and Moor paths for grounded actors.
- Inventory first-open work now reuses the active player's prepared animation resource. A local Godot check measured isolated preview construction at about 2.57 s with a separate animation build and 19 ms with reuse. Backpack art uses more of the cell and shows immediate held-item and placement feedback. See [follow-up notes](GhostGirl2/docs/town_and_inventory_followup.md) for validation and remaining review.
- Westwood Road now uses painted oak crates and iron-banded barrels for its six existing breakables. The compact tooltip removes the Inspect and Alt skill hints and frames the complete Seraph Reaper in both columns. Godot rendered the roadside props and verified that the Reaper art fits inside the hover viewport. Manual F5 for this slice remains open.

- Extended the existing town systems with Sable's rotating traveling stock, Rook's optional Briar Hollow clue, room-local friendship/rivalry progression and a rare First Lantern gathering. Resident sprite scale is 94% with the feet anchor preserved. Existing resident and visitor art still uses the fallback when painted atlases are missing.
- After validating arrival, departure, event cleanup and transaction rollback, began the raster pass with the two hearth benches and Oath Tree. Original scene anchors, collision and wood impact tags remain. Item resources, colors, weapon art and loot tables were outside this texture slice. Future textured variants may use separate visual identities, including within an existing weapon type, while existing owned items retain their current rendering.
- Local Godot 4.7.1 import and targeted town, collection, dropdown and weapon-render checks passed. The active checkout's root-level portal layout is now supported by world binding and minimap alongside the original nested layout. F5 event pacing, full room transition and painted NPC/older hardware review are still open. [Change and validation notes](GhostGirl2/docs/lanternhaven_visits_and_textures.md)
- Continued the texture pass with detailed cobbles and a stone hearth bowl in the central plaza. The new raster layer uses the existing plaza center and leaves the animated flame and collision in place. Two original lanterns now render on a separate layer above the plaza stonework. See the same change notes for visual and test evidence.

### Veiled Rose garden district (owner-requested; source implementation)

- Owner-requested garden district: Veiled Rose Gardens (3400×2400, non-combat hub), Silverglass Conservatory (3400×2400), Thornwake Cemetery (3600×2600), Moonlace Terrace (3400×2400). Six reciprocal links create an alternate loop from Rose Arbor via either conservatory or cemetery to terrace, then Weeping Brook. All existing routes remain; no combat/gear progression gate. Adds 12 ordinary wraiths, 13 wildlife anchors, four rest shrines, five inscriptions and three random-quality one-time coffers (two hidden via existing persistent, rollback-capable multi-solution root/bell puzzles). Three editable shallow pools use the existing water-body movement/frost callbacks; ordinary wading remains possible, ice is temporary, no fishing or new save data. Four separate original SVG layout compositions at half-resolution (not finished painterly raster art). 199 offline clearance/resource checks passed, approx. 16,129,600 square world units of connected ground sampled at 72-unit clearance; a registered isolated smoke fixture covers routes, pools and secrets. Engine import/headless/F5 remain pending. Independent of still-open PRs #252–254; reconcile shared roadmap/registry edits if needed.

### Bottom-left portrait and resource jewels (2026-11-30; source implementation, runtime review pending)

- Owner-directed HUD slice ahead of the dedicated UI cleanup: relocate the existing expression portrait, painted frame and rose ornament directly above the bottom-left utility row. Replace visible horizontal health/stamina fills with compact bronze-set crimson and moon-blue radial jewels, distinct silhouettes and exact current/max values. The existing blue resource is stamina, not a new mana pool. The original Range nodes, setters, expression logic, resource balance, controls, action strip, items and saves remain authoritative and unchanged.
- Keep the status cluster and transient pickup/carry text separate from the center action strip, with a narrow-width lift. Move the optional Vigil status into the freed top-left space. No new asset transfer or claim of completed environmental texture work; the jewel geometry is a lightweight UI-only drawing, reusing existing portrait art and trim.
- Extend the existing registered v232 smoke fixture with ratio, depletion and responsive layout checks. Source changes only; Godot import, headless and interactive F5, readability, narrow-window and older-hardware review remain outstanding.

### Briarbound Sanctuary and Silent Sacristy (source implementation; runtime review pending)

- Briarbound Sanctuary and Silent Sacristy: two connected optional areas with three distinct physical entrances to the inner sanctuary. Any settled room-local carryable can activate the weighted gate; a cracked arch uses existing actual thrown impacts, frost/force combinations and hook; the side root mechanism supports fire, frost/hook and other existing root solutions. Each opening persists through existing discovery flags and opens real collision; all three converge on the same courtyard/coffer, with a second sacristy coffer, seven regular wraiths, two shrines and five wildlife placements. Existing direct route retained. Original SVG layout art, not final painterly raster. Registered geometry/collision/rollback fixture authored; Godot import and F5 pending.

### Alderfall Brook — creative crossing (source implementation; runtime review pending)

- Alderfall Brook: first systemic river-crossing source slice (see [implementation and acceptance notes](GhostGirl2/docs/ALDERFALL_BROOK.md)). Optional Westwood–Willowfen route with directional tree felling, a rope/carpenter task and existing Seraph Descent movement, one ordinary coffer and reciprocal exits. Existing discovery flags persist permanent bridges; no new item/save schema. Original layout SVG and small vector props are preliminary art. Registered collision, rollback and restoration fixture; Godot import/F5 unverified.

### Optional western world expansion (owner-requested; source implementation)

- Owner-requested world expansion: three new connected optional areas (Willowfen Marsh 3200×2200, Hollow Bell Abbey 3400×2400, Starless Orchard 3000×2200) form a reciprocal detour between Westwood Road and Moonthorn Woods; existing direct path stays open. Original separately composed half-resolution SVG layout art with explicit matching solid footprints, room titles, return spawn markers, minimap geometry, 12 standard wraiths, 12 bounded wildlife anchors, three random-quality one-time coffers, three existing-system rest shrines and three lore inscriptions. Regional fog/music/ambience reuse existing systems. No new save schema, item bases, guaranteed rares, mandatory combat or altered global drop rules. This is original vector layout art, not final painterly raster art. Offline clearance-grid and resource-reference checks (135 passed; approximately 10.33 million square world units reachable at 72-unit clearance), registered outdoor fixture extended; Godot import/headless/F5 and visual/performance acceptance pending.

### Westwood roadside shrine (2026-11-30; headless verified)

- A ruined basalt shrine with a carved rose, roots and cold stone sits beside the first lantern on Westwood Road. The single 768×512 alpha WebP displays at 264×176 world units with a small solid footprint off the travel line. It uses the existing light and mist and costs roughly 1.5 MiB decoded as RGBA8. Westwood uses the existing woodland wind bed when an authored ambience loop is unavailable. Audio settings, portal destinations, loot and save schema are preserved. No migration is needed.
- Godot 4.7.2 imported the art and passed the Westwood scenery smoke plus a headless main-scene check of both portal interactions, the shrine footprint, the open road and room-owned audio mute and cleanup. Existing UID warnings and baseline preflight and atmosphere-smoke failures remain. Interactive F5, visual/audio tuning and older-GPU profiling are still open.

- Follow-up: the existing fellable pine beside the shrine now has a 337×608 painted bark and branch texture with a soft contact shadow. The texture follows the original trunk pivot and obstacle-clipped fall vector. Its hook behavior, collision, durability, impact timing and damage use the existing logic. The art is scoped to one tree. No save migration.
- Ran the rendered scene in Godot 4.7.2 and walked up to the shrine with keyboard input. A scripted rendered check verified the pine's obstacle-clipped fall and release of trunk collision. At 1280×720 on Balanced with llvmpipe software rendering, paired samples counted 163 versus 164 median canvas calls for the hidden versus visible shrine and 164 versus 154 for the vector versus painted pine. Frame times overlapped across short samples. The Westwood smoke and headless route check passed. Listening and older-GPU profiling remain open.

- Full-route follow-up: bake the existing authored road path, two terrain materials, a cooler forest floor and fern and pine silhouettes into one 1500×800 backdrop. Keep the original 3000×1600 world extent for camera, fog and the map. Replace all six fellable tree visuals with two shared pine textures and replace the four baked lamp glyphs with painted ironwork around the existing light and fire anchors. Portal positions, collision, encounter and item behavior are preserved. No save migration.
- Godot 4.7.2 rendered the west, center and east sections and verified both gate round trips, camera limits, and clipped tree felling. The Westwood and town presentation smoke tests passed, including the full-size map. In paired east-gate samples at 1280×720 on Balanced with llvmpipe, the full pass reduced median canvas calls from 154 to 146. Frame times varied and real-GPU results are pending. The backdrop has 75% fewer texels than the previous 3000×1600 sprite and Westwood no longer runs the terrain atlas shader.

### Westwood textured ground and level-up presentation (2026-11-30; source implementation, runtime review pending)

- Restore missing Lanternhaven containers and align raster sprites to original collision. Sample existing painted dirt/road atlas through an authored Westwood path mask with tree and lantern silhouette cutouts. Keep geometry, navigation, saves and previous Lanternhaven shading defaults. New original layered wood-break audio is generated offline and uses the existing capped/mutable audio path. No new standalone forest, furniture or NPC artwork claimed.
- Owner-supplied level-up light pillar and dedicated original ascending bell chord: preserve Pixel Dreamer Studio attribution, correct two negative-base squared terms, one-shot actor-local material, reduced Low profile. Debug / Admin preview is test-only, with no XP, level, item, save or reward mutation. Wire to a confirmed durable character-level gain in the actual progression milestone. Optional large slash shader deferred to avoid duplicated baked trails and unverified presets. See [progression FX](GhostGirl2/docs/progression_fx.md). Existing smoke coverage extended; Godot import/headless/F5 and hardware testing pending.

- Owner also supplied a healing shader; parsed source is identical to the level-up pillar, so share it with a shorter mint/ivory preset and separate original glass cue. Trigger only after the existing dew action actually restores HP; no effect at full HP, on interrupted healing or passive recovery. Preserve gameplay timing, resource amounts and saves. Clear on action reset. Regression coverage extended; runtime review pending.

- Owner-approved material presets: level-up #FFEECB / #FFFFFF; healing #62B991 / #FFF7DB per screenshot, with exact Balanced/High inspector settings recorded in progression_fx.md. Keep one-shot progress and Low reductions; runtime review pending.

### Eastern depths expansion (owner-requested; source implementation)

- Owner-directed further world expansion: four separately composed and editor-editable regions near Ashglass Vault and Bellwether Court (Ebon Aqueduct 3600×2400, Ironroot Catacombs 3400×2600, Sable Archive 3400×2400, Cistern of Vows 2800×2200). Optional bidirectional detour with a dead-end cistern branch; original routes retained. 20 ordinary enemies (14 wraiths, 6 regular hunters), 10 ambient wildlife anchors, four random-quality one-time coffers, four checkpoints and lore inscriptions. Two optional persistent secrets reuse the existing bell/root multi-solution puzzle and rollback path; hook alone can solve both, no combat or rare gear gates. Original SVG layout art at half-resolution, not finished painted raster artwork. Existing minimap, room registry/titles, audio and regional fog; no new item bases, guaranteed rares, balance changes outside new encounters or save schema changes. Geometry sampled with 72-unit clearance, all new points connected, about 13,332,800 square world units of reachable ground. Registered isolated smoke authored, Godot import/headless/F5 unverified. Independent of pending #252–253; reconcile overlapping roadmap/registry text if required.

### Later-region textured architecture (source implementation; runtime review pending)

- Three distinct Sepulchre raster backgrounds and the existing Moonwake eastern armory now have original textured stone and individually authored inlays. Retain the crypt main painting and original wing logical size, collision and seam. Sanctum exhibition stands use a pointed-arch black-marble and blackened-bronze raster tabernacle while retaining read-only models, captions and collection state. Existing smoke assertions extended. No new full painterly room art or engine validation claimed. See [regional art direction](GhostGirl2/docs/regional_art_direction.md).
### Compact tooltip no-scroll recovery (owner-directed, source implementation)

- Replace Range with the weapon family beside damage in the hover card; hide item level in hover (including ALT), preserve underlying reach and iLvl in Inspect. Suppress comparison Range deltas only in hover. Six rolled color dots remain intact. Disable scrollbars on both cards and fit their actual wrapped content, scaling the entire card only when it would exceed the viewport. Keep pinning and skill hover. Source assertions refreshed; in-engine layout and readability remain pending.

- Extend the compact tooltip with a stable full-width 36px palette strip: each of the six unchanged dots has a 24px-wide hit cell and the entire row responds while ALT pins the card. Show minimal serif Prismatic only for genuine rarity, otherwise Palette, and exact hex on a swatch cell. No new permanent title or scroll region. Unique descriptions always visible on hover with a warmer serif italic font. Existing Inspect markup preserved. Authored source checks; F5 pending.

- Replace flat compact socket rings with original shaded bronze rosette textures and a recessed dark or faceted blue inset. Both static 64×64 PNGs draw at 23px, preserving the 27px pitch and 30px padded hover target. Existing socket data and names unchanged. F5 visual review pending.
- Socket contents now appear only on hover over a dedicated 30px-high padded socket row in the ALT-pinned compact card. Names never enter the compact body; repeated runes stay distinct, empty sockets are identified, and Inspect remains unchanged. Preserve socket/flavour/palette ordering and non-scrolling sizing. Source regression assertions added; runtime pending.
### Lanternhaven workstation raster pass (source implementation)

- Replace the remaining ledger desk and relic display SVG placeholders with two original offline-rendered material-textured RGBA PNGs. Preserve all four workstation positions, resident paths, logical sizes, offsets and work-animation hooks; original SVGs retained. No gameplay or save changes. Existing registered smoke expanded; Godot import, F5 visual review and older-hardware tests pending. Further environmental artwork remains open.

### Phase 01 foundation validation recovery (2026-11-30)

- Restore the missing cardinal ranged smoke registration (104 scripts now registered exactly once), refresh four stale offline checks against the current shared glow/wand/impact implementations, and remove 79 observed stale external texture UID hints while preserving resource paths and content. No item rolls, save schema or gameplay code changes.
- Local Godot 4.7.2 import and four targeted headless suites passed: cardinal ranged frames, current/legacy/missing inventory dropdowns, weapon render contract, and Lanternhaven residents. Import and those runs completed without logged errors or warnings after cleanup. All three Python preflight checks passed; see [validation evidence and remaining blockers](GhostGirl2/docs/foundation_validation_2026_11_30.md).
- Phase 01/M0 remains open: painted town atlases are still 0/4, the full historical suite and real F5/old-save/visual/performance acceptance gates remain outstanding. This is verified branch work until the PR is merged and checked on main.

### Twinblade combo finisher prototype (source implementation; runtime review pending)

- Owner requested distinctive combo-ending weapon motions without new sprites. Light ×2 → Heavy for modular twinblades now schedules two quick cuts and a horizontal third sweep using the existing heavy body frames, grip and shared glow span. Split the old 1.30 contact power/poise budget into 0.40/0.40/0.50 before existing finisher modifiers; +10% finisher duration only, no added stamina cost, reach, loot or save changes. Keep ordinary two-hit heavy and unique abilities separate. Further compatible family variations remain open. See [4.0 animation roadmap](GhostGirl2/docs/ROADMAP_4_0.md). Headless/F5 alignment, hit timing, interruption and balance pending.

### UI-first and dark gothic interior direction (owner revision)

- Wildlife raster follow-up: install the original AI-authored, alpha-cutout 96×144 WebP pose atlas (48×48 cells; standing and flying crow, hare, fox and moth). Use it in the existing renderer after any complete per-species animation atlas, with small presentation-only motion and facing from actual horizontal travel. No fabricated multi-frame cycles; painted resident atlases remain pending. The 3,394-byte WebP was locally cropped and compressed for game-scale use; Git blob hash verified byte-identical. Extend registered living woodland smoke; Godot import and F5 visual acceptance pending.

- Living-world follow-up (source): add four bounded Westwood wildlife anchors, profile-aware critter updates, nearby-player crow takeoff/landing, sparse spatial bird calls on the existing room soundscape channel, and an optional four-column/three-row raster wildlife atlas contract with safe legacy fallback. Audio is original offline synthesized bird-like calls, not field recordings. Previous district/texture binaries remain local and four painted resident atlases are not installed; no new district route or fake art shipped. No changes to saves, loot, enemy AI or ownership. Godot import/F5 and visual/audio review pending.

- UI acceptance after #246 (repair branch, 2026-12-01): restored the combined smoke runner, fixed a deferred stash-frame update after UI teardown, and removed the repeated Prismatic label. Godot 4.7.2 import, 11 UI script checks and 13 headless fixtures passed. A rendered 1280×720 keyboard inventory check preserved the save snapshot and reported a shutdown texture leak. The full F5/controller/older-save checklist remains open before the next texture milestone. See [UI acceptance](GhostGirl2/docs/ui_acceptance.md).
- UI integration/acceptance bundle (source implementation): protect native destruction and debug inventory dialogs from world walking and competing HUD shortcuts; cancel cursor reservation before destructive confirmation and focus Cancel. Stash inspection uses exact currently owned hover references, not backpack selection, and stale held references cannot activate a different item. Guard modified inspect/toggle shortcuts and refresh focused grid targets on page/hold changes. Add a local `ui` test mode with 12 existing registered smoke scripts and explicit UI script check-only entrypoints, plus regression assertions and acceptance checklist. No new gameplay/ownership/economy rules. Godot unavailable in this editing environment; no runtime claim. Keep UI milestone open.
- UI validation gate follow-up after #244 merged into main: add local `bash GhostGirl2/tools/run_smoke_suite.sh ui` selecting eleven existing registered smoke fixtures, including palette, physical stash, merchant, navigation, collection recovery/rollback and shared weapon rendering. Verify each selection belongs to the existing quick/full registration exactly once. Import and parse-check UI entrypoints; fail on script errors or missing fixture PASS output even if the engine exits zero. No normal main-scene save startup in this targeted mode. Registration comparison found all 108 smoke scripts exactly once on main; actual shell/Python checkout, headless and F5 acceptance remain outstanding. No new gameplay or automatic Actions.

- Foundation preflight recovery: align obsolete scythe and Lens manual-glow assertions with the current genuine seeded 70% policy; retain serialized legacy values and bow customization rollback checks. Verify wand launch uses the existing world-tip transformed into the parent coordinate space. Test-only change; no gameplay, item, asset or save modifications. Source comparison only; Python full-checkout and Godot runtime acceptance remain pending.

- Consolidated UI milestone follow-up in PR #244: explicit Navigate / Ctrl+G backpack focus, native UI directional and confirm/cancel actions for keyboard/controller grid browsing and pick/place through existing signals, cross-grid stash navigation with existing transfer gates, centered viewport-fitted physical stash/recovery panel, and live held-instance resolution immediately before placement/drop. Mouse interaction and ordinary walking remain available outside focused navigation. No item rolls, save schema, economy or new gameplay. Extended registered v284 and v232 assertions for bounds, identity, keyboard intent, and unchanged snapshots. Actual Godot import/headless and F5/controller verification pending; do not mark UI complete.

- Responsive inventory/input slice: Ctrl+Tab cycles the existing compact backpack/equipment pages, with help entry and existing ordinary B/I/Tab/ESC behavior retained. Focused text fields own printable keys before inspect/inventory shortcuts. On responsive transition that hides a panel, release hidden focus and cancel only cursor reservations and hover references; no item placement or save write. Guard unhandled merchant-modal shortcuts. Extend existing v232 smoke for shortcut/typing/visibility policy. Runtime event routing, actual resize, keyboard focus and F5 acceptance pending. No new gameplay systems or artwork.

- Physical stash finder (source implementation): restore search in the physical grid rather than reopening the retired collection-list interface. Search existing placed equipment by name, family, quality or genuine collector traits via existing filter helpers; highlight matching footprints and cycle matching pages. Match count is scoped to placed equipment; exceptional unplaced records remain in recovery. No transfers, sorting of owned records, new ownership, item fields or save writes. Existing grid smoke extended for exact item references, page navigation, no-result behavior and save snapshot equality. Runtime and narrow-window testing pending.

- Finish UI before further art/content expansion. Prioritize readable inventory/equipment, tooltip, stash, merchant, dialogue and HUD consistency. Then replace remaining flat environmental/HUD/item art with genuinely detailed raster assets matching the approved dark gothic reference and Lanternhaven lamp. Earlier pastel sheets are silhouette inspiration, not active palette. Create a reusable indoor furniture/architecture kit and distinct walkable houses with safe reciprocal transitions and collision. Defer new combo and character-sprite expansion, XP and talent work; preserve merged features. All save, identity and runtime gates remain continuous.
- First UI slice: empty equipment buttons have no visible labels, retain native contextual hints and textured frames. Remove redundant corner palette chips without affecting equipped icons, authentic Prismatic borders or tooltip swatches. Source checks and existing live-preview smoke assertions only; actual Godot review and black-square diagnosis remain pending.

- Collection vault UI follow-up: 64px list icons and 40px physical grid pitch, shared cropped icon cache and a selected-treasure gallery using existing raster frames and genuine rolled palette. Chrome search and dedicated filter, visible filtered collection counts, no new roll or item migration. Original transfer/rollback and collection actions preserved. Existing filter/layout smoke expanded; Godot F5/headless pending. Continue merchant and dialogue UI before new art/content.

### UI-first: expanded tooltip palette panel (source implementation; runtime review pending)

- Resume roadmap section 08, not a new feature track. ALT-pinned tooltip row opens a compact read-only overlay directly above the existing six dots with all exact RGB hex values and individual padded cells. No card resizing, no new save or item fields. Keep pointer travel between row and overlay, clear on unpin, exit, hide or item rebind, distinguish debug palette previews, and preserve the ordinary/prismatic heading distinction. Existing tooltip smoke extended for six-cell hover lifecycle; actual Godot input, scaled comparison and F5 visual review remain pending. This change is independent of ranged-glow PR #240.

### Seeded weapon glow visibility recovery (source implementation; runtime review pending)

- Ranged follow-up on merged main: crossbow model no longer applies legacy 80% opacity or a second global intensity multiplier; forged bows pass raw seeded limb/string scale, then apply session intensity once to direct and shared edge strokes. Preserve independent palettes, bow mode Off, full-bow geometry, all physical projectile and combat behavior. Painted bow Inspect honors mute immediately on binding; existing mode-specific mask distinction retained. Extend shared render smoke for half intensity, mute and zero eligibility; Godot and rendered review pending.

- Follow-up in PR #239: model-based axes, rapiers and Seraph Reaper no longer apply a second session-intensity multiplier or 80% model cap; their shared edge/particle helpers own session intensity. Wand held/fallback/Inspect uses the same tip light and seed gate, including same-instance debug and purchased appearance changes; suppress duplicate prestige wand light when the physical renderer owns it. Brighten the existing narrow wand core and blunt head rim, no changed geometry or particle counts. Update stale shared render smoke assumptions for deprecated manual overrides and explicitly seed synthetic fixtures. Scythe's existing curved rim and aura retained; physical ethereal/broken opacity remains intentional. Source-only, no rendered brightness verification.

- Owner reported some weapon effects becoming less visible after the 70% UI cleanup. Keep the genuine seeded/purchased/debug eligibility gate and legacy values inert; remove the extra 48/72/80% prestige-layer opacity multiplier and stale legacy fallback check. Use one shared 70% layer scale; raise only the narrow shared blade core for eligible effects so dark palettes remain readable, preserving broad seeded hue, geometry, motif, particle budgets, bow Off, global mute and physical renderer ownership. No new rarity rolls, item changes, stats or saves. Extend registered v216 smoke across fourteen weapon styles and deprecated values; runtime/import/F5 comparison pending. Ordinary non-effect weapons remain unlit by design.
### Lanternhaven player home (source implementation; runtime review pending)

- Designate the existing northeast three-floor house as the player's personal home. Keep the approved paintings, room IDs, collision, reciprocal portals and town music. Add contextual E interactions for the ground-floor fireplace, reading nook and table; the upstairs bed, journal and moonlit window; and cellar supplies and ordinary stash. The fireplace toggle is room-local and also disables its arrow ignition group when extinguished. Bed rest restores existing resources without changing the saved checkpoint or reloading the room. Cellar storage opens the same existing stash, with proximity checks and no duplicate item records. No new save schema, loot, ownership or trading system. Actual sitting/sleep animations and personal item display furniture remain open.
- Extend the existing registered hearth/road smoke with room interaction anchor, prompt, stash and fireplace toggle checks. Source-level checks only; headless, F5, existing-save stash transfers and visual tuning remain pending. See [player home notes](GhostGirl2/docs/player_home.md).

### Lanternhaven East House (2026-11-30)

- The northeastern house now opens into a walkable hearth room. The timber stairs lead to a moonlit reading loft and a floor hatch leads to the slate pantry cellar. Each floor uses its own painted cutaway, with solid walls and furniture footprints, ordinary interaction prompts, and landings that return to the matching doorway.
- The Lanternhaven score continues across all three floors. The ground floor reuses the live fireplace, with the house lighting and furnishings painted into three 1200×800 backdrops. No save migration, ownership, or storage mechanics.
- Godot 4.7.2 imported and rendered all three interiors. The headless and rendered route checks passed for the front door, loft and cellar round trips, unblocked landings, retained town score selection, and stable inventory. The extended Westwood and town scenery smoke passed. Existing repository-wide preflight failures remain.

## Read this first: the game we are building

### Product promise

**Find it. Love its seed. Keep it safe. Show it off. Trade it, if you choose.**

Ghost Girl should make a collector feel that a one-of-a-kind item has an identity, not just a higher damage number. Every exciting find should offer at least one story: an unusual silhouette, a rare material, an improbable combination of visual traits, an exceptionally good stat roll, a remembered drop location, or the moment the item was traded into the collection. Other players must be able to recognize and inspect that story.

The item game is the long-term retention engine. Combat, quests, locations, bosses, and rose-hook puzzles are **ways to discover and earn treasures**, not barriers to enjoying the core collecting experience.

### Priorities in conflict

Use the following ranking whenever features compete for scope, implementation time, screen space, or performance:

1. **Existing players' collections and save integrity.** Never casually risk a cherished item or alter its original roll.
2. **Rarity, distinctiveness, and emotional item ownership.** The core collector fantasy.
3. **Showcasing, inspection, social recognition, and a trustworthy future trading economy.**
4. **Pleasant, repeatable, low-friction everyday loot hunting**, accessible to players who are not action-game experts.
5. **Optional deep combat mastery, competitive challenges, and leaderboards** for players who enjoy precision and risk.
6. Exploration, puzzles, story, and presentation that make the world memorable and support the item hunt.

This is an order of **product goals**, not permission to ship crashes or cut basic combat functionality. Technical stability remains a non-negotiable release gate.

### The two supported player fantasies

| Collector / social player (primary) | Competitive hunter (optional) |
| --- | --- |
| Searches for rare seeds, materials, shapes, effects, and rolls | Masters dodges, spacing, counters, boss tells, and movement |
| Runs approachable farming routes and explores for treasures | Repeats timed arenas, difficult encounters, and challenge routes |
| Stores, favorites, curates, compares, and proudly displays finds | Studies personal bests, rankings, skill statistics, and replays |
| Trades and follows item provenance when genuine online trading exists | Competes on fair, verified leaderboards |
| Can access the core item hunt without exceptional reflexes | Can opt into harder content with additional recognition |

**Do not make top-tier collector participation, trading, ordinary equipment progression, or cosmetic discovery contingent on competitive ranks.** Competitive-only rewards should favor titles, badges, frames, trophies, and recognizable prestige presentation rather than monopolizing desirable tradeable items.

### Guiding principles

- **Item-first, not power-creep-first:** more individuality and stories, less endless inflation of item stats.
- **Very rare must truly mean very rare:** communicate scarcity honestly; do not invent population counts, odds, or impossible “1 of 1” claims.
- **Seed identity survives:** rendering, serialization, inspection, storage, exchange, and migration must reconstruct the same item.
- **Appearance and combat power are separate:** a cosmetic reroll does not change affixes, sockets, durability, damage, or identity.
- **Choice over obligation:** players can keep finds privately, display them, or eventually trade them.
- **No prestige by debug controls:** testing overrides and admin tools never mint genuine rare tradeable items or count toward rankings.
- **Keep it gothic:** dark, painterly, quiet, atmospheric, and true to the approved Ghost Girl appearance.
- **Build vertically, verify, then broaden:** small compatibility-preserving increments beat enormous untested rewrites.

---

### Weapon and dress appearance refinement (source implementation; engine review pending)

- Retire eye overlay and town pickup, retain existing item definition and saved copies. Scythe heavy duration 0.91→1.12 seconds, longer original air sweep. Cosmetic dress ethereal ticket 5%, 30% body opacity, seed-tinted luminous body shimmer and nine drifting motes controlled by the FX slider, no durability or stat changes. Body opacity is shader-local to avoid player hit-tint resets. Blunt and crossbow seed-based edge signatures and orbiting accents. Blackthorn uses two 70%-scale wrist-anchored models where both wrists are visible, single bolt and unchanged damage; primary muzzle follows art. Existing save IDs retained. Collector Lens: restore forge dagger edge glow and soft core, inspect twin crossbow geometry, compact tooltip with ALT-only palette/roll details and colored impact label; all dresses gain brighter seeded sparkles. Manual cosmetic opacity expanded from 0–50% to 0–70% in inventory and Lens, including saved overrides and appearance snapshots. Natural scythe roll distribution unchanged. Added 60/70% and save restoration smoke assertions and updated legacy preflight expectations. Collector Lens toolbar reduced to Illumination, Options and Close, with sharing/motion/reset in Options and ALT for roll details. Equipment preview supports wheel zoom 1–3×, drag pan and reset; character bonuses/equipped relics collapsed by default. Session FX defaults/reset to 200%. Westwood Road links Lanternhaven west gate to Moonthorn Woods with original vector scenery, six editable fellable tree traps and four existing wraith enemies. F attaches; Q pulls on demand within 12 seconds, F cancels, melee chops, one directional impact per tree on enemies. Trees reset when returning to the room. First gothic UI pass: warmer bronze frame and gently pulsing Anomalous typography, debug clearly labeled Test. Westwood refinement: live violet directional landing preview while tethered, amber collapse warning, cancellation cleanup, wall-clipped landing length independent of standing tree size, and per-enemy obstruction check. Distinct return portal labels and matching bronze/plum character and Lens trim. Four-direction F5 visual, audio and save tests pending.

### Roadside props and gothic frame refinement (source implementation; runtime review pending)

- Six destructible crates/barrels each in Lanternhaven and Westwood Road; existing melee, arrow and wand contact plus hook switches. Cosmetic debris and wood audio, no generated loot, no persistent flags. Props return on room reload.
- Owner-directed destructible scenery expansion (source implementation, runtime review pending): add 24 ordinary props across Moonthorn Woods, Briar Hollow, Reliquary Path and Blackbrick Court (two crates, two barrels and two stone-rubble piles per room). Reuse existing textured wood art and installed stone pile; shared melee/projectile/rose-hook contact, material-specific particles/audio, collision release and room-reload respawn. Rubble has 14 durability and cannot be ignited; wood retains 8. No loot, quest, enemy, item or save changes; preserve original town/road placements. New registered smoke covers counts, unique prop seeds, door/spawn separation, damage, ignition, hook, duplicate-hit rejection and collision cleanup. Source geometry checks passed against authored wall rectangles and positioned scene anchors; actual Godot and F5 visual clearance remain pending. See [exploration breakables](GhostGirl2/docs/exploration_breakables.md).
- Fragile vessels follow-up in the same main-targeted PR #238 (source implementation): add 16 urns/bottles to the four exploration rooms, with original shaded SVG interim art, distinct ceramic/glass shard palettes and cached synthetic shatter audio. Five and two durability respectively; no fire-only destruction, quest/loot/save changes or home furniture damage. Total 40 new props. Placement checks passed; extended smoke authored, Godot import/headless/F5 and painterly texture refinement pending. Furniture, windows, chandeliers, secret walls and protected rare loot remain planned.
- Original fine bronze corner engravings for inventory/equipment, warm slot bevels, crimson/green accented HUD meters. Preserve original responsive visibility and controls. Painterly forest and full Lanternhaven artwork still outstanding.

### Lanternhaven hearth and Westwood atmosphere (source implementation; runtime review pending)

- Replace the painted fountain basin with an original stone fire ring at the same plaza coordinates, preserve existing collision and all routes. Animated warm flame, embers, eight town lantern highlights, four roadside lanterns and drifting forest motes. Visual-only, bounded redraws follow existing performance profiles. Existing town and road base artwork retained; full painterly overhaul remains open.
- Nine source structure checks passed against committed branch; register scene-structure smoke test for hearth, collision, return route, scenery props and forest ambience. Actual headless and F5 runs remain required.

### Lanternhaven Oath Tree and cobbled gathering square (source implementation; runtime review pending)

- Original twisted Oath Tree sprite with carved bark, roots, hanging ribbons and y-sorted placement, two timber benches and individually shaded concentric cobblestones around the hearth. Small root/seat collision footprints; existing portals, stash, shrine, archery, breakables and saves retained. No multiplayer or seating interaction yet. First original vector detailing pass, not the full painterly town overhaul.
- Extend registered hearth/road smoke test with landmark collision checks. Consolidated main-target PR includes still-unmerged #97; use one integration path, not two overlapping merges. Engine playtest and mainline CI remain release gates.

### Eight-direction controller foundation (source implementation; engine review pending)

- Separate eight logical heading sectors from the existing four-direction art and frame guide names. Diagonal fallback aiming, backsteps and jump directions now retain normalized headings; angular hysteresis prevents border flicker. Shared keyboard/touch movement source for locomotion, jump and dead-zone aim. Continuous mouse/lock-on projectile and melee aim preserved. Existing pose art, wrist guides, saves, weapon stats and combat durations unchanged.
- True four additional diagonal body/action sprite families and matching equipment/hand guides remain an art task. No rotated, mirrored or fake diagonal textures introduced. Existing equipment preview remains four genuine art views.
- Recover late #98 two-bolt and luminous weapon finish changes omitted from merged main: verified unchanged source blobs before reapplying. Blackthorn fires two independently colliding bolts with split existing damage and unchanged release/reload; restored layered edge bloom and particle shine.
- Register eight-direction smoke test; Godot import, engine and F5 checks pending.

### Rose Nocturne optional alternate skin (source integration; atlas distributed separately)

- Optional 2048×1760 atlas, 8×8 cells at 256×220, supplied artwork normalized from the generated sheet. Original skin remains default. Character panel selector stores a separate cosmetic preference file, never item or world saves.
- Four idle rows and four walking rows; the latter depict front-right/front-left/left/right, not true rear walking. Original pose fallback for rear walk, weapon-equipped locomotion, and combat/actions because the generated sheet does not contain validated hand guides or action frames. Painted halo/ornaments are part of the alternate art; do not claim a fully modular skin until those are separated and guides authored.
- Optional PNG must be copied to GhostGirl2/assets/ghost/skins/rose_nocturne_v246.png before opening Godot. Missing asset disables the alternate selector and leaves the original game working. No binary upload in this connector pass. F5 and skin switching with equipped items remain pending.

### Original Ghost Girl diagonal locomotion (source implementation; asset overlay required)

- New reference-guided original-style diagonal body atlas, cleaned and normalized to 2048×1760, four idle and four walk rows, eight 256×220 cells each. No rotated cardinal art, baked weapons, halo or sparkle layers. Preserve original cardinal art and cycle timing. Actual diagonal art selected for original skin unarmed locomotion; combat and armed poses retain cardinal fallbacks until new hand guides and weapon/action poses are validated. Rose Nocturne remains separate.
- Equipment preview adds diagonal headings, with safe cardinal fallback when armed. Optional PNG distributed separately at `GhostGirl2/assets/ghost/skins/ghost_diagonal_v247.png`; missing file leaves game functional. Registered regression assertions for eight-frame structure and fallback selection. F5/engine verification remains pending.

### v2.49 original-skin angle refinement (source implementation; asset overlay required)

- Recover the five late v2.48 source/test files missing from main after #100; checked their current blob SHAs against the prior merged head before reapplying. New rear-left three-quarter idle/walk/dodge/jump rows authored and normalized, all four unarmed diagonal action directions enabled when revised atlas installed. Existing v247/v248 assets retain safe older fallback paths. Rose Nocturne unchanged.
- Visible near-wrist frame guides added for both rear diagonals; modular single swords, wands, forged daggers and twinblades use diagonal locomotion art and existing independent renderers. Approximate wrist coordinates need live alignment review; paired weapons, crossbows, bows, heavy weapon families, armed dodge/jump and attack/cast artwork still use original validated cardinal fallbacks. Correct diagonal suffix parsing in prestige and head layers, consistent wand source frame versus live wrist frame, preserve walking phase across heading changes.
- Install separately distributed `ghost_diagonal_v249.png` and `ghost_diagonal_actions_v249.png` in `GhostGirl2/assets/ghost/skins/` (combined overlay includes unchanged Rose Nocturne). Existing PNGs remain compatible. Save, stat, damage and item seeds unchanged. ZIP CRC and visual cell inspection performed; engine tests/F5 not run. New regression assertions registered through existing diagonal smoke test.

### v2.50 intrinsic weapon modifiers and named uniques (source implementation; runtime review pending)

- Independent deterministic combat-mod roll on newly generated rare weapons (10%) and unique weapons (guaranteed). Explicit optional saved `weapon_mod_v250` field, legacy absence means no mod, cosmetics cannot reroll it. Fixed unique equipment display names by base resource; no stat or seed changes to old items. Existing stat affix generation unchanged.
- +2 actual projectiles for bows, crossbows and wands: 150% original total volley budget, spread; regular bow central puzzle/scoring projectile, extras cannot activate bow puzzle targets. Returning arrows/bolts have 85% outbound damage, return after hitting a creature or reaching range, wall stops flight, one new return target at 60% outbound damage, no repeat hits on the same target. Returning not rolled on wands because beam forms have no return path. Special area spells unchanged. Melee mods: reach +20%, stagger +35%, heavy damage +25%, combo finisher +25%, counter damage +35%. Display in ordinary tooltip/Lens. New smoke assertions registered; actual projectile collisions, save roundtrip and F5 remain unverified.

### v2.51 expanded combat modifiers (source implementation; runtime review pending)

- Returning Projectiles now supports wands, including an outward beam that retains its ordinary visual fade before becoming a single returning orb. 85% outbound and 60% of outbound damage on return; original target IDs excluded, one new return hit, no wall bypass, bounded return range. Special area spells unchanged. New rolls use expanded pools; already saved intrinsic modifiers stay fixed.
- Four additional melee mods: +2 life or +5 stamina once per confirmed creature-hitting attack, frost slow for supported enemies (1.5s, existing elite resistance), and +25% cone half-angle. No resource gain from scenery or misses, no extra hit calls from decorative effects. Save roundtrip, legacy missing-field behavior and return state added to smoke script; engine execution remains pending.

### v2.52 weapon presentation and first blunt realism pass (source implementation; runtime review pending)

- Give hovered weapon name its own full-width wrapped row; impact tag above, independent Anomalous line below. Shared cool indigo/steel-blue color drift and intermittent 8.5-second glint in tooltip and Lens. Debug status remains in advanced roll details and rarity test controls. Do not alter genuine rarity.
- Retain eight particle motifs but reduce speed and density, soften angular paths, use translucent layered wisps, keep existing weapon bloom. No cosmetic seed or gameplay changes from the visual pass.
- Refine existing shared procedural mace/morningstar/flail/warmaul geometry: reinforced shaft collars, leather winding, thicker links, muted forged-metal surfaces, recessed sockets, rivets and restrained edge wear. Existing pose guides and glow outlines retained. First renderer pass only; painted inventory icons and full asset replacement remain pending.
- Recover late v2.51 modifier changes from #102 using unchanged main blob checks. Register palette/path regression. Engine, UI layout and art F5 review pending.

### v2.53 seeded Anomalous title families (source implementation; runtime review pending)

- Replace the shared blue title with a deterministic monochromatic family derived from the existing cosmetic UID, or legacy visual seed. Seven families, neighboring hue variations, muted readable shades and an intermittent 8.5-second glint with independent per-look phase. Tooltip and Collector's Lens use the same palette and clock. Cache derived palette per visible label/identity, including when a look changes. Existing item names, rarity odds, seeds, saved looks, debug rarity state and combat affixes are unchanged; no new saved fields or asset downloads.
- Extend the registered v252 smoke test with UID/legacy determinism, hue-family bounds, readability, diversity and cache invalidation assertions. Godot headless and F5 visual review remain pending.

### v2.54 forged blade and grip refinement (source implementation; runtime review pending)

- Extend v2.52's grounded blunt rendering pass to the shared modular blade renderer used by independently rendered daggers, swords, dual blades, twinblades and applicable polearm components in gameplay and the Collector's Lens. Introduce narrow beveled metal strips, restrained broken cutting-edge highlights, recessed relief marks, rounded grip shading, leather seam detail and more substantial metal collars/guards. Smooth seeded surface pigment with interpolated vertex colors, preserving all seven surface families and rarity/seed identity. Existing authored hand positions, endpoints, weapon lengths, damage, stats, saves and FX rules unchanged. No claim of new painted inventory icons or replacement baked sprite sheets.
- Extend the existing modular blade smoke test with bevel containment/tip assertions. No Godot executable available in this connector pass; engine import, live alignment and visual assessment remain release gates. This change is included in #104 alongside v2.53; merge the latest head only.

### v2.55 forged polearm refinement (source implementation; runtime review pending)

- Shared physical haft renderer for scythes, halberds, modular spear/trident poses and matching Inspect models: wood grain, rounded cross-section, localized leather grip, reinforced sockets and rivets. Scythe crescent and halberd axe receive narrow interpolated cutting bevels, darker spines, more grounded steel fittings; trident forks gain forged construction. Existing geometry endpoints, pose guides, cosmetic rolls, glow paths, combat and save data unchanged. No new baked art or icons. Correct stale heavy smoke expectation from 54 to already implemented 70-pixel shaft span; existing geometry/identity regression suite remains registered. Engine and visual review pending.
- Consolidated main-target PR contains all still-open #104 changes (v2.53 and v2.54) plus v2.55. Review and merge consolidated PR instead of independently merging overlapping work.

### v2.56 ranged weapon construction and painted finish (source implementation; runtime review pending)

- Refine procedural forged bows with tapered layered limbs, muted grain, horn tips, wraps and grounded cord; crossbows with wood-stock grain, recessed bolt rails, reinforced mounts, rivets, asymmetric bevel lighting and cord. Preserve authored hand/muzzle/limb/string coordinates, weapon scales, firing, damage, independent pigments and FX. Shared renderers already serve Inspect and equipped models.
- Opt-in shader finish for original painted wand atlases and bow-only masks (and their painted Inspect fallback): restrained source-value contrast and faint stationary grain, no new texture samples, alpha or palette changes. Existing painted silhouettes retained; full repainted wand/bow art and matching inventory icons remain pending. Extend painted preview regression. Runtime and visual verification pending.
- Rebased on main after #105 merged during development; confirmed overlapping polearm blobs exactly match the merged source. This PR now contains the ranged pass only.

### v2.57 combat foley and diagonal single-grip anchors (source implementation; runtime review pending)

- Cached procedural 32 kHz positional foley: differentiated dagger, blunt and polearm sweeps; layered low-mass/metal/fabric contact, bow release, crossbow fire/reload and evade cues; slight bounded pitch variation, existing voice cap. No external samples. Confirmed contact triggers and combat timing retained. Live listening/mix review pending.
- Extend original-skin optional diagonal idle/walk atlas aliases to scythe, halberd, warmaul and forged bows. Single-grip frame guides drive the physical heavy weapon and existing scythe/weapon FX; same span lengths as current rigs. Keep authored wrist and exact wand grip-to-tip transform shared with muzzle/visuals. Existing atlas required; approximate guide alignment needs visual review. Paired weapons, non-forged baked bows, spears and armed action/cast clips retain cardinal fallback. No new body or weapon images claimed. Extend registered diagonal smoke assertions for grip length, wand transform and synthesized cues. Godot and F5 pending.
- Main-target PR includes still-open v2.56 ranged work; merge consolidated PR instead of separate overlapping #106.

### v2.58 paired weapon and crossbow diagonal carry (source implementation; runtime review pending)

- Extend revised v249-only diagonal idle/walk aliases to dual swords, dual daggers and crossbows. Sample far-wrist guides from the existing front-facing diagonal body cells; near and far spans use fixed hand slots, approximate per-frame pixel anchors and existing blade lengths. Hide genuinely obscured far hands in rear views and selected front walk frames rather than invent a floating wrist. Layer visible near blades above the body and far blades behind; physical and prestige drawing read the same spans. Twin Blackthorn crossbows use the far hand guide when visible. No new sprites; old atlas and armed action clips retain cardinal fallbacks. Combat, hitboxes, item seeds and saves unchanged. Added span/occlusion regression assertions; engine and F5 visual review pending.

### v2.59 spear/trident diagonal carry and armed jump continuity (source implementation; runtime review pending)

- Extend original-skin diagonal idle/walk aliases to Moonwarden Spear, Briarwake Trident and Nocturne Stiletto. Existing per-frame visible wrist guides drive modular physical weapon geometry and matching prestige effect span. Spear/trident carry uses existing 74-pixel thrust-span length, no fabricated second wrist. Cardinal baked and attack poses remain unchanged.
- Armed jumps already used a locomotion carry clip; select the matching diagonal carry alias where available instead of dropping to cardinal. This is not dedicated armed jump art. Armed dodge, attack and cast art still require measured action-frame wrists. Suppress unsupported paired diagonal fallback glow if physical spans are missing. No combat/rarity/save changes; registered regression assertions added, runtime and visual checks pending.

### v2.60 rarity contrast, training targets and gamepad controls (source implementation; runtime review pending)

- Distinguish Standard through Ethereal shared edge rendering by polished edge, traveling glint, bead, ribbon, stars and slow wisps. Restore intermittent blade-bound shine; keep tier 6 and signature >=4 paths unchanged (highest-tier protection). No rarity odds, seeds or saved appearance changes. Existing non-edge and painted effects are unchanged.
- TEST EFFECTS / MODS menu includes compatible unique modifier overrides, restore and clear; separate in-memory property, genuine serialization unchanged; combat overrides only in debug Lanternhaven. Three indestructible wooden practice dummies in town use ordinary hit/projectile interfaces, no loot, death, XP or persistent damage state, short reset timer and hit readouts.
- Existing eight-direction movement extended with physical gamepad left stick octant movement/deadzone, D-pad and mapped combat buttons, right-stick octant aim or facing fallback, mouse/keyboard takeover. Existing optional diagonal atlas and cardinal attack fallback preserved. No new directional action artwork. Runtime tests and controller feel verification pending.
- Consolidates open v2.59 source on its existing head; use this PR if #109 is not yet merged.

### v2.61 spatial backpack, unique special attacks and catchable familiars (source implementation; runtime review pending)

- Remove obsolete 72-item admission cap from pickup, existing-item insertion, vault withdrawal and load recovery; retain scene export compatibility. Actual fit across eight 10x6 pages determines admission. Distinguish duplicate unique, already collected, unavailable and no-fitting-space results in ordinary world interactions. No automatic rearrangement or destructive save migration. Existing unresolved records are retried on load.
- Shift+heavy for genuine unique Moonwarden Spear (Heaven's Reach) launches a returning spear-shaped projection; Briarwake Trident (Drowned Crown) launches three split-damage spectral spears; Gravebell Maul (Last Toll) launches a traveling impact wave. Replace rather than duplicate ordinary heavy hit at the existing release gate; ordinary non-special attacks unchanged. Existing heavy body poses, item ownership and saved modifiers unchanged. No new throw animation. Original projectile collision reused; special projectiles bypass archery puzzles and are room-tracked.
- Two one-time catchable Moonwisp specimens in Lanternhaven, E interaction, existing companion inventory/equipment and collected IDs. First catch auto-equips if no companion equipped. Independent seeded looks via existing generator; no combat buffs or new save fields. Full inventory leaves familiar available. Existing default Moonmoth remains. Added special eligibility assertions; engine/F5 and placement tests pending.

### v2.62 Crimson Eclipse twinblade dance (source implementation; runtime review pending)

- Genuine unique Eclipse Twinblade (Eclipse's Hunger) gains original Crimson Eclipse, inspired by a forward spinning dance and optional retreat combo. Shift+Mouse2 starts four timed radial cuts over 1.18s with collision-respecting forward travel. Repeat within 0.38–1.10s to spend 12 additional base stamina for two follow-up cuts and backward retreat, with a brief 0.18s evade. Total six-pulse power budget 1.75x baseline heavy strike before normal modifiers. Wall line of sight, per-pulse target checks, once-per-skill resource gain/durability, interruption and equipment validation. Existing ordinary attacks and prior specials untouched.
- Existing approved twinblade heavy body clip drives frame-specific wrist, with an additional continuous physical shaft rotation and shared glow span; fading seeded elliptical arc wakes are cosmetic only. No copied Elden Ring assets, no dedicated body spin frames claimed. Tooltip hints and one-time debug Ctrl+F7 unique grant. Natural loot rates and saved data unchanged. Registered timing/eligibility assertions added; runtime, animation and combat balance tests pending.

### v2.63 Crimson Eclipse turning poses and chain feedback (source implementation; runtime review pending)

- Spin through four existing authored twinblade heavy body clips on the physics timeline, with phase-indexed frame sampling and restrained body lean; no new painted acrobatic frames. Lock travel heading independently of visible rotation. Absolute blade axis transformed to body local space keeps wrist guides and shared glow consistent across pose changes. Paired tapered wakes originate at the actual grip. Small underfoot chain window/confirmation bar and quiet cue for a funded follow-up. Prevent duplicate buffered follow requests; fix hit-index advancement after an ethereal break cancels the skill. Existing damage, stamina, Godlike effects, save schema and loot odds unchanged. Extend timing assertions; live animation transitions and runtime still require Godot testing. Included in open PR #112.

### v2.64 repaired diagonal atlas wrist alignment (source implementation; runtime review pending)

- User screenshots showed detached grips in front diagonal poses after installing GhostGirl_Diagonal_Atlas_Repair.zip. Visually sampled all 64 locomotion cells against the actual reconstructed v249 atlas, replacing outdated wrist coordinates (notably front-right +18px/-12px, front-left -24px/-11px at frame zero). Shared wrist source automatically corrects procedural blades, dagger, twinblade, polearms, wands, heavy weapons and crossbow rigs plus their glow spans. Conservative opposite-hand guides suppress uncertain hidden hands rather than drawing over dress/hair. Legacy v247 table retained. No sprite or save modifications; requires repaired v249 atlas already installed. Assertions for calibrated coordinates and shared span origins. Full Godot and in-game occlusion checks pending.

### v2.65 Vesper's Return (source implementation; runtime review pending)

- Unique Nocturne Stiletto (The Quiet Death) gains Shift+Mouse2 spectral dagger throw, with faster 0.56s base windup/recovery instead of charged thrust. Outbound 390 world units, 860 speed, homing return 1040 speed, bounded return distance. Separate per-leg target ledgers allow same enemy to take one hit each way; four distinct targets per leg maximum. 72%/65% baseline heavy projectile power, swept narrow collision and solid cover, turn on outbound wall hit, blocked return dissipates. No changes to spear/bow/wand returning rules, ordinary attacks, loot odds or saves. Shared wrist launch/catch point with fallback; narrow original dagger geometry, seeded soft trail and stronger return edge, respects glow preference. Debug Ctrl+Shift+F7 one-time unique grant. Existing body thrust art reused; no dedicated throw frames. Registered eligibility, damage and deduplication assertions; runtime and visual playtest pending.

### v2.68 Rose Horn alignment (source implementation; runtime review pending)

- Fix Rose Horns from fixed actor-space roots to actual Ghost sprite-local roots, following animated translation, scale and lean. Inspect original cardinal idle artwork; use corresponding reference roots and measured upper hair silhouette on installed locomotion/diagonal/jump/dodge frames, with bounded result cache and one decoded atlas. Narrower profile spacing and smaller far horn, existing color and bent silhouette preserved. Unreliable attack silhouettes use directional fallback, not invented exact action guides. Other headpieces, seeds, Godlike, equipment stats and saves unchanged. Added head-guide and transform regression assertions. Live Godot visual/runtime review pending.

### v2.69 shared crown and halo alignment (source implementation; runtime review pending)

- Extend v2.68 measured head geometry to Moonlit Tiara, Starfall Diadem, Crescent Halo and seeded charm halos. Accessory-local draw transform tracks actual body translation, rotation and scale, with profile-aware width, crown/horn clearance and paired halo effect anchors. Preserve existing seeded halo variants, colors and cosmetic data; original round crescent silhouette retained. Crown band follows upper hair instead of a fixed high arch. Harden optional atlas reads against compressed textures and missing clips. Masks and original eyes unchanged. Add transform/clearance assertions, runtime and visual verification pending.

### v2.70 eight-direction controller and complete locomotion attachment routing (source implementation; runtime review pending)

- Simultaneous WASD/arrow/D-pad state resolves all four diagonal combinations with opposite input cancellation and normalized diagonal speed. Keep existing lock-on and movement acceleration. Original optional repaired v249 atlas remains required; warn explicitly when missing, and replace stale aliases on installation once per SpriteFrames resource. Register ordinary swords/daggers and painted Thornrose/Moonveil bow locomotion alongside the existing modular/paired/heavy/wand/crossbow families. Existing per-frame wrist table follows actual eight-cell alias frames; current hand marker follows animated body transform. Painted bows reuse extracted bow-only neutral art and matching mask with a shared source-handle pivot, while ordinary baked sword/dagger diagonals use existing procedural geometry only for diagonal carry. Prevent detached cardinal glow on missing diagonal guide; heavy rigs own their edges, shared physical sword/dagger spans drive light. Keep cardinal attacks and all hit timing; no claim of dedicated diagonal combat artwork. Legacy clean-body, scythe, heavy and idle installers now skip diagonal aliases on later shared-resource equipment preview initialization; regression asserts texture identity after repeated installer calls. Regression assertions for input octants, aliases, textures and normalized vectors. The exact local repaired atlas was visually inspected, but remains untracked by GitHub; user must retain it locally. Godot runtime and equipped visual verification pending.

### v2.70.1 horn draw runtime hotfix and diagonal atlas diagnostics (source implementation; runtime review pending)

- User Godot 4.7.1 screenshot confirms untyped Array ternary assigned to Array[int] in Rose Horn draw. Replace with scalar indexed loop and explicit order tests. No accessory design changes. Diagonal loader validates texture dimensions, caches accepted textures, decodes a local raw PNG when an editor import is unavailable or invalid, consistently selects matching wrist table based on the validated atlas, and prints the actual resolved filesystem path when missing/invalid. Repaired ZIP remains separately distributed and both PNGs verified 2048x1760 RGBA; no binary artwork tracked by this PR. No save changes. Live engine testing remains outstanding.

### v2.72 twinblade double cuts, environmental archery and equipped familiars (source implementation; runtime review pending)

- Ordinary grounded twinblade heavy spins now have two independent forward-arc contact checks at 34% and 70% of action time, 65% of previous heavy power each (130% if both land), reduced per-hit poise, same stamina and reach, once-per-attack resource gain and wear. Existing Crimson Eclipse and airborne attack gates unchanged. Capture Shift from actual right-button event as well as key state for buffered unique specials; Vesper's Return registry and existing returning hit ledgers retained. Add Cinderveil Dirk Ember's Promise burning returning blade, Roseglass fan of three needles sharing damage, Rose Reaper traveling crescent. No loot/save fields changed.
- Physical arrows and bolts leave bounded collision-free shafts at solid surface impacts (24s, max 40, follow moving surface, removed on room exit or broken cover). Real swept flight through live fires/hearths ignites the projectile, +25% damage, effective fire element for puzzles and flammable cover, visible flame even at cosmetic Off. Spear/unique special projectiles excluded from environmental archery and embedding. Add Companion to active equipment panel slot list; no default familiar when empty; equipped familiar gains seeded wing shapes, independent wing palette and restrained slower rarity effects. Existing saves use companion key already. Targeted regression assertions for special registry, fire segment math, equipment slot. No Godot runtime verification. PR #122 remains independent pending; merge order may require roadmap reconciliation.

### v2.73 unique skill readability, airborne weapon commitment and Gothic collection UI (source implementation; runtime review pending)

- Highlight unique skill with separate gold title, description and clear Shift+Mouse2 controls above normal stat lines. Track actual thrown dagger/spear/needle lifetimes using weak references; block new melee/ranged/spell attacks until all tracked throws return or expire, preserve movement/dodge and clear at room reset. Spectral wave/dance skills and normal bow projectiles not locked. Add stronger seeded trail ribbons on all special projectile styles and returning stiletto, respecting FX settings. No damage changes. Add equip action in backpack collection view using existing inventory equip path; familiar filter, simplified list labels, equipped markers, context-only transfer/exhibition controls. Introduce shared original dark velvet and aged brass theme for inventory, equipment and collection panels. Keep existing grid and item operations; full HUD/inspection art redesign remains future. Familiar independent seeded aura/orbit/motif/trail/motion combinations, cached colors, bounded wake history and restrained layers; tier 6+ previous effects unchanged. Existing saves, item identities and stats preserved. Regression assertions added; live Godot tests pending.

### v2.74 fairy silhouettes, textured Gothic UI and unique innate powers (source implementation; runtime review pending)

- Replace familiar orb-first geometry with a tiny luminous body and four tapered translucent petal wings, animated flutter and finer wing veins. Lower tiers use small glints and drifting dust rather than enclosing aura rings; keep top-tier decorative FX, saved palettes and identities. Original cached raster relief plates provide bevels, warm metal highlights, fabric grain and nine-slice borders for inventory, equipment and collection UI; replace sketched corners with cast-metal rosette textures. No new binary assets or fonts.
- Dual sword heavy/riposte body alias omits the baked crescent source frame and uses the same source sequence as both wrist guides; remove artificial grip offsets and hide blades when the actual hand is obscured. Keep damage/timing. Existing eight active specials retained; other current equipment bases receive authored named fixed innate passive powers using existing stat aggregation, shown separately in tooltips. Existing affixes, sockets, loot and cosmetic seeds unchanged; effective equipped stats intentionally increase. Fixed quest equipment eligible; non-equipment jewels/keys retain existing behavior. Combined with v2.73 if #124 remains unmerged; new main-target PR contains both changes. Regression assertions and Godot visual/runtime review pending.

## 1. Current project baseline — verify before planning implementation

The active Godot project is **`GhostGirl2/`**, not the repository root. File names, test names, and source features below were observed in the repository on 2026-11-24, but they are **not a claim that live gameplay is fully tested**. Some metadata and historical README text remain from older releases; look at current scripts, scenes, and tests rather than assuming a version string proves completeness.

### Existing foundations in source

- `scripts/item_generator.gd` generates deterministic item qualities and affixes from a drop seed; current qualities include normal, magic, rare, set, and unique.
- `scripts/item_instance.gd` stores independent `item_seed`, `cosmetic_seed`, and `cosmetic_uid` fields, visual rolls, a limited set of saved cosmetic looks, item metadata, collector favorite/protection flags, and exhibition assignment.
- Source includes visual/forging variation, collector inspection, material/surface effects, regional identity, and appearance-related smoke tests. Verify each feature against its actual script before changing it.
- `scripts/collection_vault_v181.gd` implements an in-game vault interface with search, favorites, protection, inspection, and Sanctum display assignment.
- `scripts/sanctum_exhibition_v182.gd` renders display-only snapshots from the vault, preserving the underlying stored item.
- The current inventory code includes a compatibility repair path for legacy `TestMythic` controls; `tests/v1921_dropdown_compat_smoke.gd` tests current, legacy, and missing-node scenarios.
- `.github/workflows/ghostgirl-godot-smoke.yml` contains Godot headless/import and versioned smoke checks. CI success and real F5 gameplay are distinct validation claims.

### Important limitations / unknowns

- **Online player accounts, genuine player-to-player trading, publicly accessible showrooms, and verified leaderboards are roadmap goals, not assumed existing systems.**
- A local save can be edited; **local-only item fields do not prove unique ownership or authentic rarity** in a future shared economy.
- Cosmetic favorites / seed rerolls already have partial or substantial source support. Assess the *actual UX and preservation behavior* before rebuilding them.
- The historical duplicate `GhostGirl2/scripts - Copy/inventory_panel.gd` is **not tracked on `main` as inspected 2026-11-25**. Keep the active `scripts/inventory_panel.gd` authoritative; an M0 source-hygiene guard is proposed to prevent duplicate scripts or unresolved merge markers returning.
- The project name/version in `project.godot` and the historical `GhostGirl2/README.md` may lag behind newly added code. Keep actual release state separate from marketing labels.

### Status vocabulary

- **Existing source** = code or tests observed, still subject to engine testing.
- **P0 / Next** = release blocker and first milestone.
- **P1** = core collector loop and first showcase milestones.
- **P2** = deeper social and economy foundations; a verified service is a prerequisite for real exchange.
- **P3** = optional competitive systems, world expansion, and long-run polish.
- **Research/decision** = unresolved design questions, not commitments.
- An unchecked box means work or verification remains; it does not imply everything underneath is absent from source.

---

## 2. Roadmap at a glance

| Stage | Main outcome | Why it matters | Release gate |
| --- | --- | --- | --- |
| **M0 · Reliable foundation (P0)** | Crash-free boot, inventory, item storage, and save/load | A collector must never fear losing a treasured find | Real Godot playtest + tests + migration |
| **M1 · The unforgettable drop (P1)** | Distinct, reproducible, honestly rare seeded treasures | The main emotional hook | Deterministic seeds, inspectable identity, audited odds |
| **M2 · The personal museum (P1)** | Strong inventory, vault, display, galleries, and item sharing | Showing off is half the game | Every item displays faithfully without mutating it |
| **M3 · The satisfying hunt (P1–P2)** | Accessible replayable routes, varied loot sources, secrets | Gives collectors enjoyable ways to find items | Reward loop feels good without ranked-level skill |
| **M4 · Community and safe trading (P2)** | Player identity, profiles, secure authoritative ownership transfers | Real collection culture | No duplication, loss, or spoofed trades |
| **M5 · Competitive mastery (P2–P3)** | Optional Bloodborne-style challenges and verified top lists | Deep endgame for skilled players | Fair rules, legitimate runs, separate ranking categories |
| **M6 · Living world (P3)** | More original areas, unique sources, encounters, long-term seasons | Expands item stories sustainably | No economy breakage or save regressions |

Order is directional. A small polished slice may combine adjacent stages. The owner-directed current implementation focus is M3/M6 exploration and repeatable activities, with atmosphere built in, while preserving all collector safeguards and product goals. **Do not skip M0**, and do not announce tradeable online scarcity until M4's authentication and ownership rules exist.

---

## 3. M0 — Stabilize a collection-safe playable build (P0)

### Goal

A newly installed project imports, launches, accepts inputs, opens the inventory, previews items, saves, reloads, and closes cleanly. No item may be silently duplicated, lost, transformed, or corrupted.

### Engineering checklist

- [ ] Reproduce and verify the `TestMythic` crash case: an older `Button` was assigned to an `OptionButton`. Confirm the active `_ensure_effect_dropdown()` implementation fixes it in engine.
- [ ] Run `tests/v1921_dropdown_compat_smoke.gd` against current, legacy-Button, and missing dropdown scenes. Confirm debug effects and reset signals; ensure tester is hidden in exported releases.
- [x] Confirm the conflict-marked duplicate `scripts - Copy/inventory_panel.gd` is absent from the tracked `main` tree (2026-11-25 inspection); do not substitute historical copies for the live `scripts/inventory_panel.gd`.
- [ ] Enforce the proposed active source-hygiene CI guard against unresolved merge markers and reintroduced `scripts - Copy/`; verify CI on the integration PR.
- [ ] Scan tracked GDScript and scenes for unresolved merge markers, missing resources, bad node paths, stale `@onready` assignments, and startup failures.
- [ ] Validate fresh-checkout Godot import, script parsing, scene loading, and the CI smoke workflow.
- [ ] Manually F5-test: new game, old save, inventory, inspect, tooltip, sort, drag-and-drop, socket, equip/unequip, destroy confirmation, vault store/withdraw, favorite/protect, exhibition, save/reload, and exit.
- [ ] Explicitly test backpack grid migration, page count, capacity, full storage, locked items, and failure recovery without item loss.
- [ ] Test appearance reproducibility across save/reload and across different graphics settings.
- [ ] Establish a versioned backup and migration test corpus for older `user://` saves; do not publish or overwrite private player saves.
- [ ] Check item invariants on every transfer between backpack, equipment, vault, display, and future trade staging.
- [ ] Maintain a simple defect table: repro steps, affected scene/script, Godot build, severity, validation result, and patch version.
- [ ] Keep performance and memory affordable on older GPUs; validate the 2D project on lower-spec hardware if accessible.

### v2.06 — full equipment collection vault (source implementation; CI and F5 pending)

- [ ] Expand the existing collection vault from sword/wand-only filtering to all **recognized equipment slots** (dress, head accessory, helm, trinket, charm, sword, wand). Non-equipment/unknown slots remain excluded; equipped items still must be unequipped before depositing.
- [ ] Existing capacity, unresolved-record reservations, rollback on failed save, favorite/lock protection, and Sanctum exhibition references remain unchanged. Display uses the existing non-weapon icon fallback, not fake weapon geometry.
- [ ] A new `tests/v206_equipment_vault_smoke.gd` checks luminous eye/tiara storage, equipped-item rejection, blocked-save rollback on both directions, protected collector flags, palette/seed/stat fidelity, JSON reload and vault UI visibility. This test uses synthetic in-memory inventory only.
- [ ] Verify CI and F5 user experience for both storage modes, full inventory, old saves, and persistent display. No save schema, drop rates, cosmetic rolls or trading claims changed.
### v2.05 — multi-slot collector identity regression (PR source; CI/F5 pending)

- [ ] New `tests/v205_multislot_collector_identity_smoke.gd` checks four real item definitions (dual swords, bow, glowing eyes and tiara) with synthetic collectible seeds. It tests saved-look restoration, appearance-only UID changes, birth/current roll-code separation, equipped-slot mapping, collected flags and whole-inventory JSON encode/decode without accessing `user://`.
- [ ] Check GitHub Actions headless result before calling the suite validated. This test supplements v1.93.1 and v2.00; it does **not** replace private legacy-save F5 tests, vault failure recovery, inventory interactions or visual alignment verification.
- [ ] No save schema, balancing, drop chances or equipment behavior changes. Existing collector IDs, stats and palettes remain untouched.
### v2.04 — seeded eye silhouettes and eye coverage (feature branch; Godot CI / F5 pending)

- [ ] The existing `v202_luminous_eyes` accessory now draws opaque eye-shaped backing across the original black pupils, with four eye variants (Moonveil, Cathedral slit, Starborn, Hollow ring) selected deterministically from the saved cosmetic seed. A separate versioned continuous color gradient follows the cosmetic UID; cosmetic rerolls can yield new variants and shades without touching stats, item identity or the saved `wings` slot.
- [ ] Verify real eye location and coverage in all four facings, in equipment preview and in world animations (idle, walk, dodge, attack, jump); compare against the user's screenshot, including the very small-scale UI preview. Head cosmetics and original body atlases are not otherwise changed.
- [ ] Run the new `tests/v204_eye_palette_coverage_smoke.gd` through Godot CI and perform F5 visual testing. This static anchor test cannot prove that the opaque eye backing perfectly masks all original pupil pixels in every authored animation frame.

### v2.38 — yew bows and gothic dirks (source implementation; engine review pending)

- Four new bases: Mourning Yew Bow, Vesper Recurve Bow, Cinderveil Dirk and Reliquary Knife. New bow silhouettes, independently seeded limbs and string colors, bounded widths, tapered metal nocks and engravings; slim dagger profiles with distinct guards. Shared equipped and collector geometry, four directional clean body references, grounded and aerial clips; no new painted poses or textures.
- Retain bow damage, material impact audio and puzzle behavior; release position shares visible grip and aim. Suppress old painted mask and prestige overlay for new bows only. Daggers retain existing thrust gameplay and shared wrist spans. Existing loot lanes and debug F7. Previous item resources and save schema unchanged.
- Source/geometry tests and expanded ranged-pool checks; Godot parser, F5 visual alignment and actual performance remain unverified. No Actions dispatch. Built atop v2.37.

### v2.38 — weapon visual polish (source implementation; engine review pending)

- Enlarge held wand overlays uniformly by 20% around their authored wrist, with matching tip geometry. Extend heavy maul-family forward shaft span from 54 to 70 and rear grip tail from 20 to 26, retaining head dimensions. This also extends the shared mace/morningstar/flail forward rig.
- Increase selected equipped glow radii, ambient weapon particle spread, edge widths and swing wakes without increasing particle counts. No changes to damage formulas, item seeds or save schema; wand muzzle position follows the larger art and requires collision/near-wall review.
- Verify all four facings, preview and casts, maul variants, FX Off and F5 visual quality; engine validation pending.

### v2.37 — crossbow forge and synchronized handling (source implementation; engine review pending)

- Add Vesper Latch Crossbow and Ossuary Arbalest, with distinct compact/broad construction and copied comparable stats. All four bases use bounded seed-driven limb widths, grip wraps, four ornament motifs, muted metal bevels and a progressively cocked string; shared equipped and inspection geometry. Existing ranged loot frequency unchanged.
- Synchronize fire and reload poses to physics action time, including hitstop/menu pause. Crossbow-only aim rotates the stock around the painted wrist to the true bolt heading; the muzzle uses identical span math. No new body atlases or changes to shot damage, timings, ammo, costs or save fields.
- Extend loot coverage smoke and add source/geometry smoke. Godot parser, visual quality and gameplay runtime not verified. No Actions dispatch.

### v2.36 — crossbow family (source implementation; engine review pending)

- Blackthorn and Silver Reliquary crossbows: new class, distinct seeded stock/limb models, icons and natural ranged loot lane. Four directional idle/walk/fire/reload clips reuse clean body references. No new painted poses or atlases.
- Fire once after 0.10 s wind-up; automatic 0.76/1.02 s reload after 0.20 s firing clip. Light/heavy costs 18/26, heavy stronger but never pierces. Ranged attack uses existing swept projectile and material impact sounds; shorter bolt presentation, original firing/reload cues. No bow-only puzzle activations or elemental imprints for bolts.
- Existing saves and bow gameplay retained. F7 debug samples. Source checks and smoke registration; Godot engine, art alignment, balance and sound listening still pending.

### v2.35 — modular single swords (source implementation; engine review pending)

- Three new single-sword bases with distinct SVG icons and seeded modular profiles, reusing approved clean unarmed body textures in four directions. Physical sword and glow share the wrist-derived span; hidden wrist hides both. Existing ground, aerial and counter gameplay timers are unchanged. No new painted poses or new atlases; existing single swords retain their original art.
- New bases occupy a deterministic subset of the existing variant lane. Existing saved stats and resources retained. F7 debug grants samples. Crossbows deferred to a dedicated firing/reload patch.
- Source and synthetic smoke cover source-frame reuse, wrist mapping, fixed span, loot selection and class. Godot runtime, F5 visual alignment and actual drops remain unverified. Built atop v2.34 halo hotfix.

### v2.34 — accessory parser hotfix and gothic bow material variants (source implementation; engine review pending)

- Restore the local equipped trinket/charm lookup before ambient-source rebuilding in equipment_visuals.refresh(), fixing the reported undeclared amulet parser error. Move remaining accessory and socketed-jewel particles from the chest to the same pose-relative head center as the halo; skip duplicate hidden accessory effects. Normalize the mixed indentation in the blunt rim guard.
- Add Blackthorn Bow and Reliquary Silver Bow as collectible material variants of the existing Thornrose and Moonveil painted shapes, with custom SVG icons and subtle darkwood/silver material finishes on the seeded limb ramp. Centralize bow art style selection across player, mask, prestige and inspection. No new body atlas or new silhouette claimed. Existing bow stats, arrow collision/audio, item identity and saves unchanged; bow drop lane remains 1/23, with four bases.
- Debug F7 includes the new bows; add source preflight scope guard and synthetic bow/halo smoke. Engine parser, visual alignment, audible impact foley and F5 playtesting remain pending; no Actions dispatch. New single-sword artwork and crossbow mechanics still deferred.

### v2.33 — material arrow impacts and gothic blade variants (source implementation; engine review pending)

- Six original cached positional arrow-impact sounds: soft creature contact, wood, stone, metal, water and magic. Known wood cover and water/puzzle paths use appropriate cues; Ashglass iron shutter and spectral seal get explicit material metadata. Unclassified enemy/solid geometry falls back to flesh/stone; additional materials can be tagged via arrow_impact_material. Sound remains audible with decorative glow Off, follows existing mute/voice cap and plays only on existing confirmed contact branches. Charged arrows use a slightly stronger volume. No new collision queries, damage or projectile logic.
- Add Ivory Misericorde, Vesper Athame and Cathedral Twin Longswords using established modular thrust/paired sword rigs, distinct slim blade profiles and SVG icons. Existing comparable base stats; share existing sword variant lane, no increased overall drop probability. Debug F7 grants test copies. No new art atlas or save fields.
- Add synthetic classification/audio/loot smoke; no Godot runtime/listening/F5 verification. Crossbow family, newly authored bow silhouettes and additional ordinary single-sword art remain deferred. No Actions dispatch.

### v2.31 — gothic weapon base variants (source implementation; engine review pending)

- All three ground spear/trident light attacks and ground/air heavy attacks select the existing clean thrust family. Shared source-frame sequence drives actual hand anchors; occluded wrists hide the physical span and its attack glow. No synthetic finger circles. Hit timers, stamina, reach, damage and original artwork unchanged. All three light steps reuse the same thrust art, rather than new distinct painted combo clips.
- Refine mace, morningstar and flail geometry to smaller faceted forged heads, slender shafts and fine articulated links. Physical outline and glow share geometry; inventory icons updated. No new textures/atlases, no collision or stat changes.
- Replace chest pendant presentation with a compact five-style seeded halo using the existing trinket/charm item identity and cosmetic palette. Pose-relative head offsets are approximate and require in-engine calibration. Existing crescent head accessory takes precedence to avoid double halos. Original item data and saves remain unchanged.
- Add source/geometry smoke and update polearm regression to check actual wrist anchors, hidden frames and constant length. Godot runtime, appearance, reload and parser remain unverified. More sword/dagger/bow bases and a distinct crossbow fire/reload family remain next content work. No Actions dispatch.

### v2.30 — independent environment performance profiles (source implementation; engine review pending)

- Shift+F3 cycles High / Balanced / Low session profiles, default Balanced. High retains prior per-render decorative updates; Balanced targets 30 Hz ambient and 45 Hz rain; Low targets 15 Hz ambient and 30 Hz rain with 60% rain streak density. Wall-time phase and rain following remain continuous, editor behavior unchanged. No physics, character, weapon glow, enemy AI, collision, interaction or item changes.
- Throttle moor water glints, lanterns, story slabs, waystones, ordinary ambient light flicker and rain draw command rebuilds independently of player FPS; cache the rain's player lookup. Existing moor distance culling remains intact. Shift+F2 reports profile, FPS, estimated average interval, observed process-delta peak per refresh, draw calls and engine-reported texture memory (backend support varies).
- Add synthetic cadence smoke and source guard. GPU/CPU/F5 measurements not available; no measured FPS increase or runtime claim. Profile is session-only and does not change source art, resolution, VSync or save data. No Actions dispatch.

### v2.29.1 — missing sword animation preload hotfix (source verified; engine review pending)

- Restore the missing SWORD_V224 declaration in player.gd, which caused the reported Godot parser error at line 215 after a merge. The dependency and three call sites are retained.
- Extend existing offline preflight to reject missing versioned animation aliases in player, prestige glow and head cosmetics scripts, explicitly require the sword preload and dependency, and self-check the missing-declaration case. This is a narrow source regression guard, not an engine parser.
- No gameplay, texture, seed or save changes. Godot F5/parser verification still required.

### v2.29 — independent silk ripples and bounded idle preparation (source implementation; engine review pending)

- Separate left/right hair-tip phases and skirt-fold phases in the existing approximate geometric deformation regions. Keep the same 2.5-pixel maximum per axis, original artwork, supported pose scope and Shift+F4 toggle. Skip oscillation math outside both envelopes.
- Prepare eligible changed RGB channel offsets once per idle texture pair rather than scanning alpha and comparing unchanged pixels for every generated sample. Use the original interpolation/rounding formula; preserve every frame slot, texture-reuse rule and alpha value. Limit the idle decompressed atlas cache to four sheets during preparation; release it at install completion. This trades possible repeated atlas reads for a lower retained temporary-image count.
- Add synthetic byte-equivalence smoke over alpha boundaries, multiple weights and empty overlap. No engine or shader compilation, F5 or measured startup/FPS claim. Enemy animations remain deferred.

### v2.28 — continuous silk response and cached animation timing (source implementation; engine review pending)

- Preserve independent hair/dress inertia through unsupported pose transitions while leaving those frames completely unwarped. Off and teleports reset motion; hitstop preserves the response. Add a small bounded hem-fold ripple in supported poses. Geometric deformation remains approximate, not authored masks.
- Cache weighted cumulative frame durations after gameplay/preview animation setup for constant-time phase lookup, with resource-change invalidation and exact fallback for unprepared or edited resources. Avoid per-render empty prestige glow redraws at zero item/global intensity. No new textures or enemy behavior changes.
- Restore the missing v2.24 sword smoke registration, lost in the merged runner. Add synthetic phase-cache equivalence/invalidation smoke and source checks; no measured FPS improvement or engine/shader compilation claimed. F5 validate pose transitions, hitstop, toggling glow and Shift+F2 diagnostics.

### v2.27 — independent silk inertia and idle texture reuse (source implementation; engine review pending)

- Give hair and heavier dress separate, bounded two-axis motion response and settling speeds; fade the deformation in on supported clips and handle material replacement. Extend the approximate geometric zones to wand and paired-weapon walking clips that already use approved hook-free body artwork. Face/weapon protection remains approximate; no combat, baked weapon or enemy animation changes. Shift+F4 remains a session off switch.
- Preserve 24-step sword/dagger idle timing with 13 unique texture references instead of 24: reuse the mathematically symmetric return samples, and share cache entries across clips with the same source texture pair and sample count. For twelve 256×220 blade idles, the theoretical maximum avoided allocation is 132 RGBA textures, about 28.4 MiB, before renderer overhead or cross-clip sharing. No animation slots removed, no new art.
- Extend Shift+F2 diagnostic readout with estimated average frame interval and engine-reported texture memory (not total GPU memory; backend may report zero). Add synthetic smoke for symmetric reuse, independent response/decay, and supported clean walk coverage. F5, shader compile, memory/FPS measurements and original art zone calibration still pending; no Actions dispatch. Enemy animation remains deferred.

### v2.26 — silk motion and rendering efficiency (source implementation; engine review pending)

- Optional subtle continuous secondary motion in geometric outer-hair and lower-hem zones of supported neutral/ordinary walk poses and selected separate-weapon idles. Velocity-driven lag, quiet idle sway and hitstop freeze. Original source artwork stays intact; this is an approximate shader prototype, not authored per-frame hair/fabric masks. Unsupported baked weapon clips remain unchanged. Shift+F4 toggles the motion off/on for the session.
- Avoid empty player indicator canvas redraws and repeated head accessory redraws within the same 18 Hz effect bucket; still redraw on pose or equip transitions. Restrict procedural frame blending to the intersection of both source images' nontransparent bounds; identical alpha and blend output, fewer CPU pixel iterations during startup. No extra animation textures, no renderer switch, no physics or enemy AI changes.
- Add synthetic smoke for byte-exact bounded blending, motion scope/decay and shader wiring. Godot parser/render, visual zone calibration and FPS/startup measurements remain pending; source PNG pixels could not be inspected through GitHub. Keep enemy animation work deferred. No Actions dispatch.

### v2.25 — fluid dodging, wand casting and landing (source implementation; engine review pending)

- Expand 16-frame directional dodges to 24 samples and eight-frame directional wand casts to 22 samples. Preserve each original texture and weighted clip duration, including the final pose hold. These are procedural opaque-interior transitions, not newly painted limb poses.
- Explicit nearest-source maps drive wand atlas region, wrist alignment, prestige/glimmer and spell origin together. Dodge eye guides map all 16 authored poses to eight beats. Nonexpanded clips, original source art, seed identities and saves remain unchanged.
- Ease render-only dodge displacement and roll to/from neutral, smooth landing recovery, reset cast scale and restart repeated casts/dodges. Physical dodge speed, 0.24-second invulnerability, stamina and spell release/cooldown timings remain unchanged.
- Add synthetic quick smoke for sample counts, preserved keys, alpha, duration, shared wand indexing and bounded motion. No Godot engine or GPU profiling in this source-only change. Worst-case extra RGBA texture data is roughly 19 MiB (88 generated 256×220 textures); preview skips generation. No automatic Actions dispatch.

### v2.23 — directional stride continuity and locomotion sampling (source implementation; engine review pending)

- Expand each ordinary eight-frame walk cycle to 24 procedural samples at unchanged weighted cycle duration, preserving every original texture at every third frame. Intermediate paint borrows only overlapping opaque interior colors and retains one approved silhouette; these are not newly hand-drawn limb poses. Cache four cycles; equipment preview skips generation.
- Preserve weighted stride phase when turning within any walk family, and add very small continuous render-time body bob/roll. Sprint animation follows velocity more closely (visual speed clamp 1.55); movement, stamina, collisions, attack timing and saves unchanged.
- Map expanded ordinary-walk eye guides to the nearest original silhouette. Leave all weapon-specific locomotion, baked combat frame counts and hit indexes untouched pending new approved art.
- Add opt-in Shift+F2 measured FPS readout (hidden by default) and synthetic quick smoke checks for timing, keyframe preservation, source pose mapping and phase transfer. No FPS gain claimed; source-only verification, Godot/F5 still pending. Runtime generation can add startup cost and about 14 MiB of RGBA texture data if the four clips use 256×220 frames.

### v2.22 — fluid motion foundation (source implementation; engine review pending)

- Enable Godot 2D physics interpolation for the player root only, retain 60 physics ticks/s, and leave existing process-driven room and equipment-local transforms uninterpolated. Reset player interpolation and camera smoothing after room/shrine/hook teleports. VSync remains unchanged; rendering FPS still depends on hardware and monitor.
- Increase the existing procedural sword/dagger idle paint in-betweens from 16 to 24 at the same 3.45s cycle. This is not newly hand-painted attack or walking artwork; no approved source PNG or baked attack frame index changed.
- Interpolate independently drawn sword/dagger/twinblade/spear attack angles between authored poses at render time, preserving current-frame wrist anchors and shared physical/FX span lookup. Keep baked weapon art and its frame-indexed guides unchanged. Synchronize unequal-weight action clips and wand casting to existing combat timers.
- Add synthetic fluidity smoke to the quick suite. Source inspection only; no measured FPS gain, renderer, F5, parser, or GPU profiling claimed. Extra idle textures may modestly increase startup time and memory. Verify hook pulls, room transitions, combat hitstop, and equipped glow alignment in Godot before further expansion.

### v2.21 — wand grip, sword attack tracking, magic sound and closer camera (source implementation; visual review pending)

- Replace wand idle/walk/cast body frames with the existing approved hook-free action art, preserving frame durations; align wand atlas frames to the clean-body wrist guides used by physical layer, glimmer and spell origin. Suppress wand artwork outside wand poses and choose FX from the visible pose. Rear grip is estimated when occluded.
- Normal sword attack FX respect the actual animation frame count, sprite mirroring and offset, and are suppressed during non-blade clips. Existing hand-authored blade axes remain the fallback; further per-pixel calibration requires art inspection.
- Original filtered-air/glass-resonance sounds for wand windup, release, charged release and confirmed impact; preserve sound settings, voice cap and combat timing. Gameplay camera zoom 1.12.
- Existing seeds, save schema, character source images, damage and hitboxes unchanged. Extend existing wand and audio smoke checks. Godot parser, F5 four-direction grip/attack/zoom checks and listening remain required; no Actions dispatch.

### v2.19 — honest seeded and personalized appearance identity (source implementation; engine pending)

- Distinguish current seed from original birth seed and separate saved custom glow, bow-body/arrow decoration, and eye preferences in advanced Inspect and offline collector cards. Ordinary tooltip stays compact; no new roll odds or fields.
- Natural arrow selection exposes the current seed's motif as a tooltip; the same unchanged SHA-256 channel is exposed read-only even if an ornament is manually selected. Rename eye reset to Natural (current seed, not original birth look). GG1 remains the base appearance code; copying it does not reproduce custom overrides.
- Extend existing v2.16 smoke with synthetic read-only, legacy-default, seed-invariance and presentation assertions. No new test registration, game damage, save schema, authored art or workflow triggers. Godot parser/F5 and real save testing remain pending.

### v2.18 — local regression coverage (source implementation; engine pending)

- Restore the four omitted Godot smoke scripts (v2.09 share cards, v2.10 cosmetics, v2.11 blunt/scythe aura, v2.14 scythe effects) to the ordered local runner. Quick also includes legacy dropdown, collection recovery and transfer-integrity checks; full runs all 54 existing smoke scripts exactly once.
- Add a read-only registration audit and a `preflight` mode that runs source hygiene and the current v2.16/v2.17 offline source checks before requiring Godot. No game scripts, assets, item data, saves, or workflow triggers changed.
- Source registration compared against the pinned mainline GitHub test directory; real local Python execution, Godot headless, F5 and old-save testing remain pending. No GitHub Actions jobs started. Run `bash GhostGirl2/tools/run_smoke_suite.sh preflight` then `bash GhostGirl2/tools/run_smoke_suite.sh quick` locally. Full is optional on demand.

### v2.17 — finish v2.16 mainline integration and complete bow-glow mode isolation (source committed; engine F5 pending)

- [x] **Recovery of a real integration gap:** PR #64 merged v2.16 at head `050bed8121b63de9a6bfb4ebc597df4927bd3a4a`, before later corrections on its feature branch. A fresh branch from the current `main`, `fix/v217-mainline-fx-compat`, carries the 12 distinct post-merge corrections. This is **not** cherry-picking over an older stacked feature branch.
- [x] Owner-selected 10/20/30/40/50% intensity is now literal 0.10/0.20/0.30/0.40/0.50 rather than the earlier doubled ratio. Collector's Lens bow-mask opacity respects the selected value rather than multiplying the full-bow 50% into 75%.
- [x] Preserve test-only cosmetic categories through the separate labeled debug switch; do not replace the player's saved glow menu or reactivate the old typed `RadioButton` parser bug.
- [x] Honor **Glow Off** in the scythe, other heavy-weapon FX (mauls/flails/halberds), paired-sword aura, bow release and impact lights, without hiding opaque physical weapons or skipping hits. Preserve rare seeded FX in Natural mode. Repair older source assertions that expected the old scythe preview-only behavior.
- [x] **Bow body Off now suppresses all bow-owned live illumination**, including incidental signature/Mythic filaments that previously bypassed the user's chosen mode. The separate projectile ornament remains independent; limb-only glow keeps its Mythic streak on the limb instead of secretly illuminating the disabled string.
- [x] Extend the existing `v216_editable_fx_bow_wand_smoke.gd` rather than adding another slow Godot test. Check all five limb/string modes and global Glow Off, persisted opacity, and world-FX suppression; strengthen `v216_offline_preflight.py` for mainline recovery without increasing GitHub Actions load. Existing legacy item fields and item seeds are unchanged.
- [ ] **Local Godot headless parser, actual F5 visual/auditory checks, save/load on an old backed-up collection and performance remain unverified.** Draft PR [#65](https://github.com/sinnes7kx/2D-Game/pull/65) now targets `main` directly. Actions stays manual-dispatch-only; do not run remote checks merely for each source change. Confirm engine behavior and review before merging/release.

### v2.20 — consistent bow projectile decoration opacity (source implementation; engine pending)

- Fix saved Off/10–50% glow on the physical arrow's decorative head, particles, elemental effects, and painted echo arrows. Keep the actual shaft fully opaque, one physical projectile, unchanged collision, damage, elemental mechanics and range scoring. Natural retains the existing full-strength decoration.
- Apply the same saved multiplier to release and impact FX; the separate lantern trail uses its existing global intensity factor and now initializes opacity before the first draw. No new seed traits, rarity changes, save schema, artwork or automatic Actions triggers.
- Extend v2.03 synthetic smoke with linear opacity/pigment/damage checks. Source comparison verifies physics code is unchanged; actual Godot parser, render and F5 checks remain pending. This is an independent main-based PR, not dependent on v2.19.

### v2.16 — saved glow choices, glowing bows, seeded arrow signatures and authored wand alignment (source committed; Godot F5 pending)

- [x] **Glow is a saved visual preference**, not a forced rarity reroll. Add optional `glow_level_override` (-1 Natural, 0 Off, 1–5 = 10–50%), `bow_glow_mode_override` (-1 Natural, 0 Off, 1 limbs, 2 limbs + string, 3 full bow) and `bow_projectile_style_override` (-1 Natural or 0–8 named visual styles). Defaults preserve all earlier saves and original collector snapshots; saved looks can restore the additional choices. All three fields are independent of genuine `item_seed`, `cosmetic_uid`, affixes, birth roll and gameplay damage.
- [x] Display these choices as **native CheckBox + ButtonGroup radio sets** for actual owned sword/wand items in the freed inventory detail space. They are available outside debug mode. Each save uses the existing inventory persistence gate, rolling back the in-memory cosmetic choice if saving fails. The older eye editor and test-only cosmetic categories remain independent.
- [x] Make the existing Collector's Lens scythe glow selector a **saved** Natural/Off/10–50% choice for an exact owned item, rather than an unsaved preview. Unowned display snapshots cannot silently modify a collection; blocked saves restore the previous setting. The original blade highlights are still independent of the optional full-scythe aura.
- [x] Restore legible live weapon FX for both genuinely special seeded items in Natural mode and owner-selected glow, with a small shape-following fallback for older rigs. The user-selected Off disables added light, not the opaque weapon or damage. Bow limb, string and full-bow glow now have distinct modes. The inspection model gets a separate additive glow layer using the **same bow-only mask** as its painted in-hand artwork; both views honor the global illumination setting. The actual saved bow palette gradients remain independent of the string gradient.
- [x] New bow seeds derive a **stable, independent projectile ornament** from the saved cosmetic UID: most bows stay plain, while some receive Moonthread, Twin Helix, Halo Burst, Petal Drift, Glass Motes, Comet Tail, Starlace or Wisp Bloom. Players may personalize that ornament without altering genuine seed rarity. All extra imagery is drawn inside the **one** existing `bow_arrow_v126.gd` projectile, with no added collider, damage, extra arrows, targeting, or range-trial success events.
- [x] Share the existing **`wand_pose_guides_v163.json`** for body-frame wand grip/tip, fallback glimmer, prestige FX and the ordinary projectile launch origin. Align artwork to direction-specific Ghost-local hand grips, including authored idle rotation. This is a pose calibration; visual alignment on all four facings, walk, cast and combat still needs real Godot F5 review.
- [x] Add synthetic `tests/v216_editable_fx_bow_wand_smoke.gd` and local-only `tests/v216_offline_preflight.py`. The tests cover legacy optional-field defaults, cosmetic UID/stat preservation, failed-save rollback, scythe 0/50% settings, seeded projectile stability and rare distribution, physical arrow damage invariance, actual bow-mask Inspect glow, and wand guide positions. Include Godot smoke in `tools/run_smoke_suite.sh quick`.
- [ ] **Integration note (updated 2026-11-26):** PR #64 merged v2.16 into `main`, but omitted later changes committed to its head branch. See v2.17 for recovery. Run local `python3 GhostGirl2/tests/v216_offline_preflight.py` and `bash GhostGirl2/tools/run_smoke_suite.sh quick`, and do F5 comparisons of all weapon families, 0–50% opacity levels, arrows, wand casting in every direction, save/load and performance before claiming validation. No F5 approval has been established.
- [ ] Back up `user://ghost_girl_treasures_v2.json` before testing: older builds do not know the three new optional cosmetic keys and may discard those *preferences* when resaving, although original item seeds and stats stay unchanged.

### v2.15 — pose-aware eyes, authentic carried bow inspection, accessible eye customization, B inventory and visible FX (source-only; F5 pending)

- [x] Recalibrate luminous-eye masks against the real pupils in the user-supplied character-screen screenshot: the previous bright rings were about 18–21 preview pixels left and 16–17 pixels below the dark pupils. Use new direction-aware base anchors plus per-frame offsets for idle, walk, attack, dodge and jump, with no back-facing eyes. Recompute overlay drawings on actual animation changes and keep the opaque normal-blend pupil backing. **All four directions and all animation families still require F5 visual inspection**; this is calibrated source art, not claimed pixel-perfect test footage.
- [x] Add a dedicated **Edit eyes** button on the equipment screen and always-available (not debug-only) **Shape** and **Color** exclusive choice groups for the actual equipped/selected `v202_luminous_eyes`. Changes to `eye_style_override` and `eye_palette_override` are cosmetic, recorded separately from the genuine `cosmetic_uid`, item seed, inherent rarity, and birth roll. Optional save keys default to `-1` on legacy items and saved looks; old bookmarks restore their original natural style. Blocked writes roll back the in-memory choices. Existing seed rerolls and favorites remain available.
- [x] Map **B** to Inventory & Equipment in the real Godot InputMap and HUD; move the previous **B healing shortcut to N** to prevent opening inventory while consuming healing dew. Keep TAB and I as existing aliases. Update the control guide; do not change healing stats.
- [x] Collector's Lens bows no longer use an independent icon recolor: display the **same front idle, bow-only 256×220 authored atlas** and the same v139 bow-only mask/seeded surface palette as the actual in-hand bow, with both layers sharing the same grip pivot, rotation and opacity. Wand/icon fallback remains unchanged.
- [x] Restore independent native scythe cutting-edge FX while preserving 0–50% optional whole-scythe aura; improve aura readability at gameplay scale and re-render on FX-intensity changes. Make bow special FX follow a **visible** bow or carry node instead of inheriting hidden color-mask visibility; raise bow-only light visibility without changing projectile damage or item stats.
- [x] Add `tests/v215_eyes_bows_input_fx_smoke.gd` plus `tests/v215_offline_preflight.py`; run the new synthetic Godot test and historic eye-coverage test in the local quick suite. Test fixtures never write to `user://`.
- [ ] **No GitHub Actions, no PR, no main merge.** The work is on `fix/v215-eye-poses-bow-parity-inventory-fx` directly based on the current mainline v2.13 branch. Run `python3 GhostGirl2/tests/v215_offline_preflight.py`, `bash GhostGirl2/tools/run_smoke_suite.sh quick`, F5-check eye cover for every pose/view, inspect-vs-equipped bows in each facing and animations, new eye controls and saved look restore, key B/N behavior, and full FX intensity 0–200%. Back up `user://ghost_girl_treasures_v2.json` before testing saves or downgrading; older builds will not preserve the two optional eye-style preference keys when re-saving.
- [ ] True frame-by-frame pupil alignment and rendered bow color match are **not verified without the Godot renderer**; the new anchors and mask parity require visual feedback before release.

### v2.13.1 — Godot cosmetic radio parser hotfix (source committed; local F5 pending)

- [x] Fix actual Godot 4.7 parse blocker `Identifier "RadioButton" not declared in the current scope` at `inventory_panel.gd:560`, 571 and 598. Replace each nonexistent `RadioButton` type/constructor with native `CheckBox` and retain independent `ButtonGroup` exclusivity for all eight categorized, unsaved cosmetic preview sections. No inventory/stat/seed/save changes.
- [x] Update `tests/v210_offline_preflight.py` to forbid `RadioButton` in the live script, and `tests/v210_inventory_cosmetics_visual_smoke.gd` to verify valid grouped `CheckBox` instances for every section. This change is on the combined v2.13 branch; older unmerged v2.10 PR/branch may still contain the bug.
- [ ] Rerun local Godot 4.7 project import and v2.10 inventory smoke, then F5-open inventory and test Natural/preview selection per category. No GitHub Actions run or live Godot parser result is claimed; the manual-only workflow remains unchanged.

### v2.13 — world-size twinblade presence and softer physical combat sound (branch-only; F5 pending)

- [x] In-world **Gloamrose paired swords** now extend their authored blade spans visually by 34% in idle/walk and 17% during attacks, with both wrist anchors unchanged and tips still confined to the existing 256×220 atlas-frame budget. Opaque modular blade widths and silhouette-aligned edge strokes are more legible at Ghost Girl's reduced world scale, and their saved-palette glow becomes modestly brighter. Combat range, hitboxes, attack timing, stat seeds and cosmetics remain unchanged.
- [x] The separate **double-ended twinblade** family also receives a small drawing-only extension from 68 to 76 source-space units, with a matching fallback. Other weapons are not globally scaled; original world/body artwork and frame assignments are preserved.
- [x] Rework original generated `combat_juice_v194.gd` swing foley into gentler filtered-air movement, with less pitched buzz. Hit/parry sound uses a short damped physical contact texture and subtle steel resonance. Lower the older overlapping hit/swing one-shot levels in `player.gd`, preserving hook, dodge, audio accessibility settings, hit logic and global audio volume behavior. These are **procedural sound-design approximations**, not field-recorded Foley or externally licensed assets; subjective listening is still needed.
- [x] Add `tests/v213_twinblade_audio_smoke.gd` and `tests/v213_offline_preflight.py` to verify authored pose bounds, minimum paired sword idle length, procedural clip structure/peak non-clipping, and synthetic saved-item identity. Include the Godot smoke in the manual/local quick suite.
- [ ] Source-level changes are assembled on **`fix/v213-visible-twinblades-soft-foley`**, built on the still-unmerged v2.12 combined branch and preserving v2.10/v2.11 cosmetics. **No automatic Actions or PR were triggered** while credits are unavailable; this is not a `main` release. Run the local preflight, `bash GhostGirl2/tools/run_smoke_suite.sh quick`, and F5-check paired sword lengths in four directions (idle, walk, heavy, riposte), no blade clipping, visual consistency of rare/anomaly equipment, world FPS on older GPUs, realistic soft sound dynamics, and save/reload. Preserve user:// save backups before changing branches.
- [ ] The long-term sprite-sheet consolidation remains an opt-in unlinked experiment in v2.12; this change does not delete PNGs or remap existing textures.

### v2.12 — single-dagger stab identity and budget-safe Godot validation (source on feature branch; F5 pending)

- [x] Single daggers (including Nocturne) choose the **actual existing 8-frame `_pierce_`** animation for every light attack, not the baked slash animation. Heavy chooses `_heavy_pierce_`, has a distinct longer windup and a bounded hold-to-charge gate: release after 0.16 s or automatically after 0.58 s. One physical strike at the existing damage gate; no multiplied damage or extra hitboxes. Dual daggers retain their separate combo system.
- [x] Suppress the unrelated crescent Rose Slash sprite on **single-dagger confirmed contact**, and the heavy swing wake for this style. Keep narrowly forward-facing dagger hit checks and the existing blade-aligned equipment glow. Other weapons retain their own slash/swing feedback. Original approved Ghost Girl texture pixels and source atlas mappings remain unchanged.
- [x] Replace automatic PR/push Godot Actions with **manual `workflow_dispatch` only** while Actions funds are unavailable; the old 60+ step workflow becomes a single choice of `quick` or `full`, both sharing one Godot import. `bash GhostGirl2/tools/run_smoke_suite.sh quick` runs targeted inventory, animation, bow/blunt and new dagger checks locally. `full` retains the historic exhaustive suites, on demand only. Automatic CI coverage is therefore intentionally suspended and no cloud jobs were started for this branch.
- [x] Supply `tools/build_legacy_atlas.py` to **report** complete eight-frame legacy PNG sequences and optionally build unlinked 8×1 atlas candidates with exact source→region metadata. The tool does **not** delete PNGs, rewrite `.tres` references, alter frame timings, or claim import-time savings until a separate verified resource migration is approved. Existing authored 2048×1760 sprite sheets stay authoritative.
- [ ] Run `python3 GhostGirl2/tests/v212_offline_preflight.py`, then `bash GhostGirl2/tools/run_smoke_suite.sh quick` on a machine with Godot 4.7.2. Run the complete suite locally before release; F5 check light and heavy stab poses in all four directions, charge/release on keyboard and mouse, attack range, hitstop, retained gear glow and other weapons. No successful local engine or interactive run is claimed yet.
- [ ] The supplied Actions screenshot comes from a previous PR run with an undefined `query` variable; the inspected current `main` vault no longer contains that line. This branch protects against its reintroduction but does not imply the old run passed. **Combined branch `fix/v212-combined-dagger-and-cosmetics` is not merged into main**, and no PR was opened to avoid new automatic checks from older workflows.
- [ ] Actual sprite-sheet consolidation must be done later in small, visual-tested batches, remapping only confirmed obsolete per-frame resources after proving frame, opacity, animation order, and UID compatibility; do not bulk-delete artwork.

### v2.11 — restored blunt weapon displays and separate scythe silhouette glow (combined with v2.10; local tests pending)

- [x] The `v203_mournful_mace`, `v203_rosequartz_morningstar` and `v203_nightchain_flail` definitions and their independent `BLUNT_LOOT_TABLE` lane were **already present**; they were not deleted. Collector's Lens previously called `HEAVY.draw_heavy(...)` without the actual `item_id`, making these maul-class collector pieces render as generic heads in the inspect view. It now passes the original ID and uses `BluntWeaponFamilyV203` geometry in both preview and equipped view.
- [x] Maul glow now surrounds the **entire closed head outline**, not just the first four vertices. Mace, morningstar and flail display FX similarly follow their full flanged/spiked/chain-head outlines with restrained broad colored rims rather than a single stroke.
- [x] Prototype an **independent `ScytheGlowLayerV211` Node2D**, both in the real scythe rig and in Collector's Lens: shaft plus both sides of the curved blade are surrounded by layered soft glow without changing original weapon polygons, hitboxes or combat. A separate cosmetic-UID domain rolls exact 0%, 10%, 20%, 30%, 40%, 50% opacity levels; approximately 70% of eligible appearance UIDs choose **0%**. These are unlabeled intensity levels, not false global rarity grades. The roll is fully deterministic and works with old saves through legacy visual-seed fallback, without new save keys.
- [x] Collector's Lens allows trying all six opacity steps and returning to the actual rolled level. The selector is explicitly **preview only** and must not save or mint a new look. F7 weapon trials expose the three existing blunt forms **only in Godot debug builds**, without increasing natural drop odds or replacing acquired items.
- [ ] Run `python3 GhostGirl2/tests/v210_offline_preflight.py` and `python3 GhostGirl2/tests/v211_offline_preflight.py` locally. Run `godot --headless --path GhostGirl2 --script res://tests/v211_blunt_scythe_aura_smoke.gd` and the existing v2.03 and v2.10 smoke tests locally, then visually F5-test every side/attack pose, rarity step, default 0%, real loot/drop flow, and item save/reload. Static source checks are **not** Godot rendering verification.
- [ ] Work is assembled on `fix/v211-combined-cosmetics-and-blunt-glow`, based on the v2.10 cosmetic/UI branch (which itself is not merged into main). No PR or GitHub Actions run while funds are unavailable. The two stand-alone work branches are not the recommended install target. No existing combat stats, item seeds, equipment keys, cosmetic fields, drop tables, or save schema were altered.

### v2.10 — inventory cosmetic layers, readable special tooltips, bow pigment and eye placement (source only; F5 pending)

- [ ] Hide the duplicate bottom item-stat block and "SELECTED ITEM" header in the active inventory while preserving legacy paths for compatibility. Retain Reroll, Save ★, Saved Looks, Equip, Socket, Inspect and safe destructive actions. The **debug-only** TestMythic dropdown is replaced visibly by categorized layer-specific radio controls (signature, Mythic detail, material, color motion, glow, surface, guard and grip) with independent Natural resets, disabled unsupported choices and explicit **TEST · NOT SAVED** labeling. Actual rolled cosmetics remain determined by the saved UID and existing reroll/favorite flow; debug controls never mint a rare drop.
- [ ] Restore a concise genuinely rare seeded appearance/material line and visible glow/trail/bow-arrow information in the normal item tooltip; keep detailed numeric seed/roll information in Collector's Lens. Replace tiny individual metadata links with one broad hover area per full color row and very short plain-English explanations. Update the historical v1.96 tooltip smoke for the new interaction while retaining legacy per-dot meta safety.
- [ ] Allow the existing separate bow-only color mask to apply much stronger pigment without recoloring Ghost Girl's original body. Preserve three independent seeded bow-limb stops and the separate bowstring colors; existing v2 true-onyx ramps can now visually reach near black. Move idle bows subtly rearward for both side facings and keep the right-bow mirror and its color-mask pivot synchronized when facing left.
- [ ] Reposition luminous-eye centers from the hairline to the lower face, and give their dark backing an explicit normal-mix material instead of inheriting additive glow. This is an **estimated atlas-local calibration**, not a claim of verified per-frame pupil coverage; check front/left/right idle, walk, dodge, combat and both equipment/world scales in Godot.
- [ ] Run `python3 GhostGirl2/tests/v210_offline_preflight.py` for source-level checks and `godot --headless --path GhostGirl2 --script res://tests/v210_inventory_cosmetics_visual_smoke.gd` for the new Godot test. Also run existing `v1921_dropdown_compat_smoke.gd`, `v196_compact_tooltip_smoke.gd`, `v203_bow_airborne_blunt_smoke.gd` locally and F5-check the UI, eye anchors, bow palettes/hand pose and saves. **No GitHub Actions or PR initiated while credit budget unavailable**; no engine test is claimed.
- [ ] This is branch-only work on `fix/v210-inventory-cosmetics-bow-eyes-tooltips`; no serialization keys, combat stats, drop odds or body atlas pixels were changed. User visual acceptance and local Godot validation are outstanding.

### v2.12 — single-dagger stab identity and budget-safe Godot validation (source on feature branch; F5 pending)

- [x] Single daggers (including Nocturne) choose the **actual existing 8-frame `_pierce_`** animation for every light attack, not the baked slash animation. Heavy chooses `_heavy_pierce_`, has a distinct longer windup and a bounded hold-to-charge gate: release after 0.16 s or automatically after 0.58 s. One physical strike at the existing damage gate; no multiplied damage or extra hitboxes. Dual daggers retain their separate combo system.
- [x] Suppress the unrelated crescent Rose Slash sprite on **single-dagger confirmed contact**, and the heavy swing wake for this style. Keep narrowly forward-facing dagger hit checks and the existing blade-aligned equipment glow. Other weapons retain their own slash/swing feedback. Original approved Ghost Girl texture pixels and source atlas mappings remain unchanged.
- [x] Replace automatic PR/push Godot Actions with **manual `workflow_dispatch` only** while Actions funds are unavailable; the old 60+ step workflow becomes a single choice of `quick` or `full`, both sharing one Godot import. `bash GhostGirl2/tools/run_smoke_suite.sh quick` runs targeted inventory, animation, bow/blunt and new dagger checks locally. `full` retains the historic exhaustive suites, on demand only. Automatic CI coverage is therefore intentionally suspended and no cloud jobs were started for this branch.
- [x] Supply `tools/build_legacy_atlas.py` to **report** complete eight-frame legacy PNG sequences and optionally build unlinked 8×1 atlas candidates with exact source→region metadata. The tool does **not** delete PNGs, rewrite `.tres` references, alter frame timings, or claim import-time savings until a separate verified resource migration is approved. Existing authored 2048×1760 sprite sheets stay authoritative.
- [ ] Run `python3 GhostGirl2/tests/v212_offline_preflight.py`, then `bash GhostGirl2/tools/run_smoke_suite.sh quick` on a machine with Godot 4.7.2. Run the complete suite locally before release; F5 check light and heavy stab poses in all four directions, charge/release on keyboard and mouse, attack range, hitstop, retained gear glow and other weapons. No successful local engine or interactive run is claimed yet.
- [ ] The supplied Actions screenshot comes from a previous PR run with an undefined `query` variable; the inspected current `main` vault no longer contains that line. This branch protects against its reintroduction but does not imply the old run passed. **Branch `fix/v212-dagger-thrust-ci-cost` is not merged into main**, and no PR was opened to avoid new automatic checks from older workflows.
- [ ] Actual sprite-sheet consolidation must be done later in small, visual-tested batches, remapping only confirmed obsolete per-frame resources after proving frame, opacity, animation order, and UID compatibility; do not bulk-delete artwork.

### v2.08 — collection vault organization (stacked source; CI/F5 pending)

- [ ] Add family and quality filters plus stable original-order, quality, name and equipment-family sorting to the existing stash panel. Existing text search and favorites filter still work in combination; sorting never changes `inventory.contents` or `inventory.vault`.
- [ ] Prevent actions against an item hidden by a filter by clearing invisible selection. On reopening, reset list controls to an understandable default. All operations continue to use exact item references and established save protections.
- [ ] Add `tests/v208_vault_filters_smoke.gd` covering real head/weapon item fixtures, stable ordering, filtered selection safety, immutable save snapshots and the actual UI controls. No new item fields, source timestamps, unsupported acquisition ordering, or invented rarity scores.
- [ ] This is a **stacked PR dependent on the broader equipment vault PR #49**. Merge #49 into `main` before integrating this slice into `main`. Headless CI and live F5 (narrow layouts, large collections, older GPU) remain acceptance gates.

### v2.03 — physical bow grips, more airborne motion and blunt weapon variety (source implementation; F5 approval pending)

**User-provided visual defect (2026-11-25):** The front and left idle bows were floating away from the correct wrist in the inventory preview and in the world. The physical full-color bow and independent palette layer had a shared pivot, but its **grip target** was under-calibrated in those authored facings. Color reroll is shader-only; it must never cause the weapon to move.

- [ ] **Bow grip calibration:** preserve the same explicit single-rotation bow carry animation and matching `BowCarryV166`, `BowPaletteV139`, and child prestige FX transform, while applying a small atlas-local per-facing physical-wrist correction (`front -20,+10`, `left +16,+13`, `right -3,+5`, `back -4,+5` atlas pixels). Test both Thornrose and Moonveil in all four directions, with item coloring changed after equip and via saved-look rerolls, and inspect the real image: analytical handle invariants **cannot** prove a hand is visually correct.
- [ ] **Higher, more expressive jumps:** increase the visual airtime from 0.56 to 0.62 s and apex displacement from 20 to 34 px (before the separate 0.52 character sprite scale), while keeping the original barrier layer and stamina/collision decisions. The shadow stays grounded. A boosted aerial heavy gesture has a distinct wind-up/plunge/landing shape, directional tilt and subtle streak, including on misses; confirmed-hit hitstop still requires contact.
- [ ] **Dedicated airborne 8-frame clips:** all supported ground heavy weapon families (sword, polearms, twinblades, dagger, dual weapons, scythe, maul) and unarmed/wands receive a separate airborne animation clip. Bow short-shot and charged-shot releases gain analogous clips. Source frames remain the original approved Ghost Girl directional attack art; only independent timing and body travel are newly animated, not an invented fully repainted sprite sheet. Color masks, weapon rigs, guides and FX must continue following those same physical hands.
- [ ] **Arrow-only airborne attack authority:** preserve the single real projectile and one release event while skipping the previous duplicate invisible melee strike in `_advance_jump()` when a bow is equipped. Do not change bow damage, hitbox or authored attack timings on the ground.
- [ ] **Blunt weapon family:** distinguish the existing Gravebell Maul and Ashglass Warmaul as blunt in impact classification and default tooltips, with no destructive change to their old item seeds/stats/visual variants. Three new collectible item bases—**Mournful Mace**, **Rosequartz Morningstar**, and **Nightchain Flail**—share maul-class combat tuning for this safe initial slice, but each has an original icon and original separate on-body flanged/spiked/chained geometry; linked flail head is visual-only and cannot create extra hits. Replace blade-slice FX with blunt impact debris on successful hits. Add a small 1-in-41 eligible ordinary-drop lane *outside* the existing 1-in-7 sword indexing to avoid reshuffling all prior sword drop seeds.
- [ ] Run `tests/v203_bow_airborne_blunt_smoke.gd`, earlier v2.00/v2.01/v2.02 suites, main-scene import and F5 visual approvals. Check head/hand alignment after *several* color rerolls, front/left walk-to-idle transitions, jumping/landing with each weapon including bow and wand, flail chain color/angles, enemies' blunt stagger and hit response, saved item/vault migration and older GPU effects before merging.

### v2.02 — lively Lanternhaven, original Moonmoth, fletcher trial and separate headgear (source implementation, F5 pending)

**User request and current gap:** Glowing Eyes were only a planned M1 head-slot experiment; they had **not** been implemented as equippable visual items. The current `wings` equipment save key previously drew one generic headpiece/tiara. This slice turns that legacy slot into **Head Accessory** without renaming its save key and introduces a *separate additive* `helm` key for tiaras and diadems.

- [ ] **Wearable prototype:** four original head-accessory bases (`v202_luminous_eyes`, `v202_bandit_mask`, `v202_crescent_halo`, `v202_rose_horns`) with distinct 96×96 icon assets and four-facing frame-following in-game overlays. Two independent metal helms (`v202_moonlit_tiara`, `v202_starfall_diadem`) can be worn alongside an accessory. All six are discoverable fixed-seed world pickups in Lanternhaven, Moonthorn Woods and Briar Hollow; no special forced high rarity is advertised. The legacy `rosewing_mantle` still uses `wings` and its previous graphic.
- [ ] Old saves with `wings` only load unchanged; new saves add `helm`: -1. Equipment/UI has an explicit new Helm button, the old button reads HEAD ACCESSORY. Test equip/unequip, old save, full inventory, protection, vault and exhibition fidelity, and all four pose directions. The visuals are an **original procedural preview**, not final authored individual atlases. Do not mark M1 equipment complete before real F5.
- [ ] **Town and outdoor wildlife:** a bounded handful of tiny editor-placed original moths, crows, hares and foxes wander gently and avoid the player in Lanternhaven, Moonthorn Woods, Briar Hollow and Weeping Brook. No hostile AI, loot, hitboxes or persistence. Profile low-spec Godot performance before increasing counts.
- [ ] **Original nonverbal Moonmoth companion:** a small winged moonlight familiar follows the player across room changes and brightens around unresolved optional secrets. No Nintendo/Navi art, writing or audio is copied; no extra combat power, path-blocking physics, voice spam or inventory writes. Later design could add optional follow distance, dismiss/hide controls, more expressions and discovery cues without spoiling puzzles.
- [ ] **Lanternhaven three-stage fletcher range:** real swept-arrow targets require (I) normal contact, (II) fully drawn charged contact, (III) airborne fully drawn contact. Count every actual bow arrow fired while in the lane; the **300/300 perfect** requires exactly three shots and three hits. A perfect score persists a new collected flag, revealing a one-time fixed-seed **rare Fletcher's Moonflight Bow** chest. Missing or firing extra shots scores below perfect; E resets the optional challenge. The bow is a scripted attainable prize, not a naturally rare mint or a population-verified unique item. Do not restrict comparable ordinary collector bows behind competitive precision.
- [ ] **Creative puzzles across rooms:** new lightweight Moonthorn root knot (fire, frost+hook, roses, patient hook, certain light arrows) and Briar Hollow bellstone (luminous arrow, aerial charged bow, frost+hook, repeated hook) expose separate once-per-save caches. Both reuse the canonical collection flags/chest mechanism and restore after room entry. The original v2.01 cave remains optional. Add more **distinct authored physical/environmental concepts** in subsequent regions (fallen bell towers, river currents, moon mirrors, brittle mineral bridges, lantern chains) rather than cloning identical interactables across every room. Reward a meaningful discovery, never a guessed mandatory one-button solution.
- [ ] Source tests: `v202_headgear_migration_smoke.gd`, `v202_fletcher_range_smoke.gd`, and `v202_living_world_puzzles_smoke.gd` are registered in CI. They must pass along with prior M0 migration/regression checks; never run a test that writes the player's actual inventory. Real F5 review must check lanes/line-of-sight, wolf/fox/harmless critter look, collision, 100%/200% character preview, save loading and tooltips.

### v2.01 — exploration landmarks and creative cave solutions (source implementation; engine and visual review pending)

- [ ] **Bow idle corrective check:** replace the ambiguous runtime 180° arithmetic with explicit **per-facing upright bow angles** for Thornrose and Moonveil. Physical bow, limb-mask shader and child FX must share a single source transformation around the actual wrist. Check front/back/left/right in F5 and both 100%/200% equipment preview; algebraic angle tests do not validate how an actual painted limb appears.
- [ ] **Handheld Pokémon-style exploration principle, not a visual clone:** reward curiosity when traveling between vivid, legible landmarks. Let an apparently impassable object suggest multiple mechanics. Keep the game's own gothic, painterly Ghost Girl identity; use context-sensitive clues, compact controls and original art instead of adopting copyrighted sprite assets or a Game Boy UI imitation.
- [ ] **Moonthorn Woods — Moonlit Hollow boulder:** scene-owned entrance artwork and real static collision physically obstruct an optional cave trail to existing Briar Hollow and its fixed-seed one-time cache. The normal forest-to-Briar-Hollow route stays available. This is an original procedural **entrance art prototype**, not a claim of a finished hand-painted new cave room.
- [ ] The boulder accepts **nine evidence-backed creative outcomes**: frost then a heavy blade/wand blow, frost then hook, patient repeated hook pulls, accumulated ordinary projectile force, grasping-rose magic, a charged midair bow shot, frost followed by fire (thermal shock), a strong thrown crate, or frost followed by a thrown crate. Inputs reuse existing Moonfall, elemental arrow, rose-hook, bow and projectile systems; no special single-key unlock or mandatory advanced skill route.
- [ ] The first successful solution saves a new namespaced collected-pickup flag **before** opening the physical route; unsuccessful writes roll back both completion and solution-method flags. Subsequent visits restore the clearance and cache visibility. One-time chest rolls use the existing generator and unchanged item seed. No save schema migration, damage, odds, or existing item identities change.
- [ ] Run `tests/v201_moonlit_cave_exploration_smoke.gd` and prior v2.00/inventory migration tests in Godot CI; manually test physical approach, line-of-sight, matching portal/hidden cache behavior, loading an old save, full-backpack rewards and fallback accessibility. Future authored room art and richer rock/physics interactions can follow after this slice is reviewed.

### v2.00 — dual-sword hand alignment, bow-native effects and M0 item safety (source implementation; F5 pending)

- [ ] Verify both dual swords grip the independently authored left/right hands in front, back, left and right idle, walk and attack animations. Covered wrists use conservative fallbacks; the real model/sprite alignment must be inspected at 100% and 200% zoom. No attack reach, damage or item stats change.
- [ ] Bow prestige FX (seeded aura, limb/string glows, trails, rare signature, collector motes, socket echoes) now use a **child of BowPaletteV139** for their drawing transform when a bow is equipped; they must follow the actual full-color bow pose/mask in idle and charged release, then return to Ghost body when another weapon is equipped. The heavy-charge string light is cosmetic only. Check all four directions, animations, and both bow families in F5.
- [ ] The previous upside-down bow idle is rotated 180° around the **same grip pivot** on both physical bow and tint mask. Visual approval is still required because automated pivot calculations cannot prove correct painting orientation.
- [ ] M0 next milestone: new `tests/v200_collection_transfer_integrity_smoke.gd` checks a **protected, favorite item with a saved V2 cosmetic appearance** through rejected vault deposit/withdraw (save blocked), successful storage/exhibition/withdrawal, and a JSON reload without changed stats, seeds, favorite or protection. This is a synthetic fixture, not the user's private saves.
- [ ] Run v1.74/v1.92.2/v1.97/v1.98/v2.00 smoke suite on GitHub CI; perform real F5 inventory → vault → exhibition → reload and low-spec performance tests before calling M0 complete.
- [ ] The older `scripts - Copy/` directory is absent from the tracked main tree as of this change; the duplicate-conflict warning in old roadmap notes is historical, not an active file in the current checkout. Continue rejecting unresolved tracked merge markers.

### Current visual defect slice (v1.92.3, source implementation)

- User screenshots show cyan/purple hair and inconsistent dress dye, missing held-weapon preview effects (especially bows), and a front-facing screen-right dagger grip offset. The body shader used whole-texture UVs and violet-pixel weapon classification; both are unsafe for mixed body atlases. Disable both color passes pending authored per-frame fabric masks; dress palette data and accessory/halo effects remain. This intentionally suspends dress fabric dye rather than risking recoloring hair/skin.
- Shared blade-local signature geometry, restrained motif accents, actual bow-mask signature uniforms and mirrored guide offsets; single detailed pass per twinblade end. Correct the neutral front screen-right hand anchor against the existing body art. No changes to combat or saved item data.
- New `tests/v1923_equipped_fx_smoke.gd` exercises real dropdown, equipped/inspection look parity, bow shader parameters, neutral body shader controls and preserved item data. Registered in CI; interactive four-direction and weapon alignment checks remain release blockers.
- PR #28 (v1.92.2 collection recovery) is now merged, but its recorded CI run 45445026003 failed. The recovery smoke was restored in v1.93 and passed CI run 45476584242; broader real-save and transfer gates remain open. M0 is not complete.
### Current evidence and blockers (v1.92.2)

- v1.92.1 PR #27 merged; GitHub Actions run [45381388211](https://github.com/sinnes7kx/2D-Game/actions/runs/45381388211) succeeded, including the current/legacy/missing TestMythic control smoke. The local F5 confirmation and release-export UI check remain outstanding.
- v1.92.2 source: backpack records that cannot load (missing definitions or insufficient space/capacity) now persist in an additive `unresolved_backpack` array and are retried on later loads. Recovery never evicts an active item or auto-equips an inaccessible record. Original saved equipment indices remap only to successfully loaded original backpack records. Unknown raw fields are retained while a record is unresolved; once it becomes playable, the normal serializer applies. Inventory reports pending recovery. Invalid top-level save/container structure disables saving rather than overwriting the original file. Old v2 grid migration backs up the original bytes; legacy v1 stays intact.
- New synthetic fixture test `tests/v1922_collection_recovery_smoke.gd` covers missing resources, overflow, grid migration, identity, duplicate cosmetic UID with distinct item seeds, invalid containers, and isolated backup creation. Added to CI; result pending at commit time. No private saves used.
- Keep the ignored `scripts - Copy/` backup unchanged until its conflict-marked contents receive explicit cleanup review; it already has `.gdignore`. Do not replace live scripts with this directory.
- Remaining P0 gates: interactive F5, real older-save corpus, full disk-write failure handling for ordinary pickups/destruction/equipment, broader malformed nested-record validation, appearance versioning, and a full tracked resource/node-path audit. Do not mark M0 complete yet.

### Live equipment preview and FX testing (v1.92.4, source implementation)

- Character screen replaces the static Doll texture at runtime with an isolated SubViewport using the actual player scene, equipped-item layers, and current idle animation. Four directional views, read-only shared equipment references, no gameplay input/collision or player-group registration; processing and viewport rendering disabled when hidden. Original portrait scene remains a fallback resource.
- In-game session-only 0–200% held weapon FX intensity slider and 100% reset affect equipped prestige overlay, shared edge/signature passes, painted weapon material overlays and inspection. Base weapon art and Ethereal condition opacity are not changed. Dress/accessory aura and combat projectile/impact effects are outside this slider's scope.
- Debug effect menu keeps existing IDs, explains family/pose/rarity dependencies, marks unequipped items as inspect/equip-first, distinguishes visual Ethereal from durability, and disables unsupported surface/guard/grip choices. Effects and intensity do not become saved item data.
- New `tests/v1924_live_preview_smoke.gd` tests isolated actual rig, direction, slider, selected preview, bow compatibility, no item mutation, and hidden-preview processing. CI run [45458675481](https://github.com/sinnes7kx/2D-Game/actions/runs/45458675481) succeeded and PR #30 merged. User subsequently confirmed the preview works in their local game; full directional/visual/performance checks remain outstanding. Prior v1.92.3 PR #29 CI succeeded and was merged; unsafe dress recoloring remains disabled.

### Lanternhaven town and collection access (v1.93, source implementation)

- Explicit user priority: build a safe starting town with the emotional contrast of Diablo II's protected encampment and threatening world beyond. This narrow M2/M3 vertical slice is brought forward at the user's request; M0 remains an open release gate. Town is a warm, quiet collector home with no hostile spawns, clear boundaries, original artwork, a stash, restorative ember, and space for future NPCs. The initial 3600 × 2400 room is an original vector blockout, not final painterly art or verified Act I scale parity.
- New and existing sessions start in Lanternhaven; existing story flags, world shrine checkpoints, inventory, vault and exhibition assignments are unchanged. The existing crypt remains reachable and has a return gate. Sanctum shortcut opens only after the existing cloister progression gate; its return route is available. Town NPCs, merchants, crafting and final atmosphere/audio are deferred.
- Physical stash reuses the existing vault, not a second item store. E opens the chest; Stored/Backpack tabs select eligible weapons and wands, with deposit/withdraw restricted to chest proximity. Remote collection viewing, inspection and display management remain available. Existing vault capacity and eligibility remain unchanged. No inventory schema or loot-generation changes.
- New town regression checks authored scene landmarks, dimensions, reciprocal route resources, absence of hostile spawns, chest interaction, transfer access, and rollback/identity/protection/display invariants. Restored omitted v1.92.2 recovery regression to CI and adjusted its JSON-number comparison to test semantic metadata preservation. PR #32 CI run 45476584242 succeeded, including the restored recovery smoke and town checks; user confirmed town access. Full interactive route/collision/UI tests remain pending; do not mark M0 complete. If the town route cannot be accessed in real play, fix connectivity before release.
- Roll Code and seeded head accessories remain separate M1 work (roadmap PR #31 merged). The requested ten-digit rarity fingerprint must use audited meaningful trait outcomes, distinguish birth/current/test, and preserve leading zeros.

### Done means

Fresh source imports, headless tests pass, **real F5 playtesting** confirms core item flow, all existing saves in the test corpus still load, and no item changes unexpectedly. Do not mark done on static checks alone.

---

## 4. M1 — Extraordinary seeded item identity (P1, core differentiator)

### 4.1 Every item tells a story

- [ ] Specify a formal **item identity model** before shipping online features: base definition, original generation seed, rolled stats/affixes, intrinsic visual traits, current appearance preset, rarity information, origin, and persistent instance identity.
- [ ] Treat the seed as a **reproducibility input**, not a guaranteed unique item identifier. Two generations of the same seed are not necessarily the same owned physical item.
- [ ] Preserve existing `item_seed`, `cosmetic_seed`, `cosmetic_uid`, `saved_cosmetic_looks`, and legacy saves; introduce new fields only through additive, versioned migrations.
- [ ] Define which traits are **birth traits** (never change on cosmetic reroll) versus **customizable looks** (can be saved/swapped), and make this distinction visually legible.
- [ ] Ensure changes to rendering code or a new content version do not silently change the look of old cherished seeds. Version appearance generation or preserve the required derived fields.
- [ ] Make each found weapon recognizable by silhouette, guard/grip, blade profile, materials, inscriptions, accents, subtle particles, and audio rather than simply changing color.
- [ ] Keep very rare effects restrained and beautiful; do not let every common drop have a maximal animated glow.
- [ ] Define rarities and special visual signatures as separate dimensions: **item quality**, **collector-appearance rarity**, **stat-roll desirability**, and **competitive prestige** must not be conflated.

### 4.2 Honest, extreme scarcity

- [ ] Audit the **actual** RNG paths, loot tables, quality odds, modifier frequencies, region sources, and ways a generated item can be rerolled.
- [ ] Define probability distributions for ultra-rare appearance combinations; use deterministic tests/simulations to verify them before publishing odds.
- [ ] Add rare and ultra-rare visual signatures with distinct authored presentation, not merely an enormous number in a tooltip.
- [ ] Make the rarest combinations aspirational **without** making normal players feel every drop is worthless.
- [ ] Offer multiple satisfying collection goals: unusual colors, shapes, rare materials, near-perfect rolls, provenance, themed sets, and extraordinary combinations.
- [ ] Avoid dishonest “only one exists” labels until an authoritative global registry can actually establish that claim.
- [ ] Publish transparent odds for any stated drop chance; do not quietly manipulate odds by player behavior, spending, or popularity.
- [ ] Prevent debug visual overrides, forced quality parameters, local editor tools, and item-preview seeds from producing trusted tradeable items.

### 4.3 Seed controls, favorites, and the meaning of rarity

- [ ] Audit current saved-look controls before adding alternatives: numbered seed readout should be available in **advanced item inspection**, not clutter the default tooltip.
- [ ] Preserve the current limit/behavior of saved looks unless the design explicitly upgrades it and tests migration.
- [ ] Allow saving a favorite look, restoring it exactly, and comparing two looks without rerolling combat stats.
- [ ] Distinguish a **new cosmetic look generated for an item** from the item's **original rare discovery imprint**.
- [ ] Never let appearance customization falsely manufacture a *new naturally dropped* ultra-rare signature. If customization can mimic a rare trait, distinguish “customized” from “found with”.
- [ ] Offer opt-in appearance “before / after” confirmation and a cancel path for expensive or irreversible operations.
- [ ] Audit inventory/tooltips so compact default swatches remain uncluttered; place seed IDs, channels, motifs, and technical provenance behind an explicit Inspect/Advanced action.

#### Collector Roll Code (user-requested, design proposal)
- [ ] Introduce a separate, shareable, fixed-width ten-character decimal **Roll Code** as a readable rarity fingerprint, not a replacement RNG seed, owned-instance ID or verified provenance. Preserve leading zeros. Each position corresponds to an actual applicable rolled trait/channel, with 0 reserved for its highest rarity outcome, 1–3 for increasingly less exceptional outcomes, and 4–9 for more common outcomes. Exact thresholds and family-specific mappings require an audit and deterministic simulations; do not publish arbitrary odds or treat raw uniform ticket digits as trait rarity.
- [ ] Prototype weapon position meanings: material, effect signature, particles, surface, palette, motion, glow motif, silhouette, grip and ornament. These are provisional: some traits are uniform, dependent, or unsupported on particular families; define documented family-specific applicable mappings before shipping, do not invent rarity for a color or absent feature. Only permit an all-zero perfect pattern for a family with ten real top-tier outcomes; use an explicit unavailable/legacy label until all positions are meaningful.
- [ ] Store/version the original natural-drop roll snapshot separately from the current customizable look. Show compact roll code on playtest hover and in Inspect/Advanced with per-digit explanations, source/version, natural vs rerolled labels, and separate debug-only overlay clearly marked TEST. Reroll preview must show the resulting genuine current-look code without changing the original discovery code, stats, ownership or protected saved looks. Debug forced effects must not change either genuine code. Old saves without reliable birth evidence must be labeled legacy/unknown rather than inventing history.
- [ ] Support recognizable patterns such as 0000000000 (all ten highest-tier traits), 0000001234 and repeated digits as collector goals. Never claim a particular joint probability or worldwide uniqueness without tested distributions, dependencies and ownership evidence. Preserve code version and meaning across saves, graphics settings, inspection, stash, exhibition and future trade. Expose copy/share in collector-facing UI; ordinary production tooltip can remain compact.


#### v1.93.1 Roll Code prototype (source implemented; validation pending)

- V1 is a ten-position string with five ranked channels where applicable: material, signature, particles, surface family, regional imprint. Remaining positions use '-' until meaningful rarity distributions are defined. Legacy UID-less signature, unsupported surface and ineligible region also use '-'. 0 is the rarest existing outcome per ranked channel, not a claim of equal per-channel probability. Full ten-zero pattern is deliberately unavailable in V1.
- Existing material/particle ticket counts are [6000,2500,1000,400,90,9,1] per 10000; signature thresholds use the existing UID signature functions and Mythic/Moonfall precedence; surface availability depends on material (not independent); regional imprint is stamped at origin. Color, motion, motif, shape/grip and ornament have no audited weighted rarity mapping yet. No RNG, loot odds, stat or rendering changes.
- New equipment finds capture original code and UID once through generate_find; optional birth_roll_code_v1 / birth_roll_uid_v1 fields persist via existing item serializer (including ground loot and vault). Legacy birth remains unknown, current look computed read-only. Original code is not a verified ownership or natural-drop certificate; scripted finds also receive an original appearance record. Debug overrides never enter either code. Current changes with cosmetic rerolls/saved looks and preserves birth. Inspect has Copy roll, compact playtest hover displays both, ALT has per-ranked-position breakdown. No joint probability or global scarcity claims.
- New regression exhausts the existing 10000 tier tickets and surface gate combinations, tests leading zeros, debug isolation, legacy absence, save/restore, collector flags and vault/exhibition transfer. Registered in CI; real F5 and additional item lifecycle checks remain required. Back up user data before upgrading; downgrading/resaving with older code drops the new birth metadata.

### 4.4 Deep equipment variation, without visual sloppiness

- [ ] Expand original authored weapon families (swords, daggers, spears, scythes, halberds, bows, wands, dual weapons), keeping authentic shapes and combat timing.
- [ ] Compose layers for blade/body, guard, grip, accents, trinkets, ribbons, wing accessories, glow, particles, and material patterns so independent seed channels can vary.
- [ ] M1 head-slot collector expansion: add Glowing Eyes as the first small authored accessory family, followed by optional crescent halos, floral crowns, veils and delicate spectral ornaments. The current headpiece slot uses the legacy `wings` equipment key; reuse that key for mutually exclusive head accessories rather than silently migrating existing equipment.
- [ ] Eye effects must use separate frame-specific, direction-aware eye anchors/masks (including concealed eyes and back-facing poses). Preserve Ghost Girl's approved facial features and original body pixels; no hue-based body recoloring. Roll independent continuous palettes, glow intensity, asymmetry, pulse speed and restrained motifs using versioned appearance channels. Natural rarity and stats remain independent; no new odds until audited. Use the dagger FX readability as the art reference, and the live equipment preview and adjustable FX control as the testing interface.
- [ ] Verify eye/head accessories in idle, walk, attack, dodge, jump and all four preview directions; verify item identity, lock/favorite, equip/unequip, vault and save/reload. Prototype after the M0 collection-safety gates and item identity baseline, not instead of them.
- [ ] Keep a seed-stable map from stored appearance data to *all* idle, walk, attack, dodge, jump, and inspect poses, including left/right orientation.
- [ ] Use tapered blade-following sword glows and softer visual effects rather than square beam artifacts.
- [ ] Cap layered effect counts for readability and older PCs; use LOD/quality controls without changing the underlying collector identity.
- [ ] Explicitly avoid cosmetic multi-projectiles increasing damage or hit count.

### M1 acceptance tests

- Same persisted item produces identical visual/stat identity on reload and fresh install.
- A cosmetic reroll leaves combat properties unchanged; a stat reroll (if ever added) has clearly separate rules.
- A debug override never survives as a genuine discovery, saveable rarity, or tradable provenance.
- Hundreds or thousands of deterministic seeds cover independent visual channels without unintended collisions or incorrect orientation.
- No rarity or scarcity messaging relies on estimated global counts.

---

## 5. M2 — Showing off: the collection is the game (P1)

### 5.1 Inspect every treasure beautifully

- [ ] Extend the existing collector lens/Inspect experience with a large readable item render, slow optional rotation or pose cycling, and a clean background.
- [ ] Present base item, quality, rare signature, material, origin, item level, socket/status information, and visual swatches in a clear hierarchy.
- [ ] Use a compact default hover; move generation seed, provenance, detailed stat breakdown, and historic visual presets to expanded inspection.
- [ ] Make inspect views faithful: item preview must use the actual saved item, not a freshly rerolled approximation.
- [ ] Add side-by-side item comparison for collectors (visual differences and rarity descriptors), not only combat DPS.
- [ ] Provide a screenshot/share-card composition that can work locally without requiring an account or service.

### 5.2 A collector-grade vault

- [ ] Build on the existing Collection Vault with reliable deposits, withdrawals, favorites, locks, searches, and exhibition assignment.
- [ ] Move normal deposit/withdraw access to a physical stash chest in the starting town. Reuse the existing Collection Vault UI, inventory.vault, unresolved records and serialization; do not create a second store or duplicate items. Preserve current vault contents, locks, favorites, display assignment, exact seeds and stats. Once town access is reliable, remove normal remote stash access, retaining read-only inspection if useful; close the chest UI on exit/range/room change. Keep recoverable fallback for old saves and test capacity, protected records, failed writes, and repeated interaction. Current storage limits/family eligibility remain until separately validated expansion; exhibition remains a display reference, never another owned copy.
- [ ] Add filters for item family, quality, intrinsic visual rarity, color family, material, region, acquisition source, and favorite status as the underlying metadata supports them.
- [ ] Add sorting by acquisition time, rarity, item family, appearance, stat desirability, and user-defined collections (avoid invented sortable metadata).
- [ ] Support a protected “never accidentally sell/destroy/trade” flag and double confirmation for irreversible collector actions.
- [ ] Keep inaccessible/unknown saved items as recoverable placeholders; never discard one because a definition or resource is temporarily missing.
- [ ] Add duplicate/related-item grouping *without* merging distinct instances or their seeds.
- [ ] Consider a collection journal for discovered appearances and silhouettes, distinct from ownership and tradeable inventory.
- [ ] Never let gallery previews or exhibition displays transfer or mutate the actual item behind the scenes.

### 5.3 Sanctum exhibition and personal showroom

- [ ] Polish the existing Sanctum display slots with dedicated lights, pedestal materials, subtle aura presentation, and stable item captions.
- [ ] Add curated museum shelves, walls, themed display sets, and featured “prized possession” locations.
- [ ] Let the player choose which items are **shown**, **kept private**, **favorite**, or **for trade**, independently.
- [ ] Make display interactions readable: inspect, zoom, view appearance, learn source/provenance, and return to collection.
- [ ] Design an attractive shareable collection page / profile preview for eventual multiplayer identity.
- [ ] Keep the showroom meaningful even when offline: it must work with local authentic saves and have no service dependency for basic displays.

### 5.4 Social recognition after identity infrastructure exists

- [ ] Plan optional public collector profiles, visited showrooms, featured items, themed galleries, and respectful reactions.
- [ ] Enable searching and browsing by item base, aesthetic category, material, signature, or discovery story when privacy settings permit.
- [ ] Show provenance and rarity claims only if verified; clearly label self-reported/offline collection snapshots.
- [ ] Offer privacy and safety controls for usernames, public inventories, trade requests, and communication.
- [ ] Avoid unmoderated chat or user-generated display text without reporting, blocking, and abuse-handling designs.

### M2 acceptance tests

A cherished item can be picked up, saved, protected, moved to the vault, displayed, inspected, and reloaded **without any visual, stat, seed, quantity, or ownership change**. A showroom visitor cannot modify or take an item.

---

## 6. M3 — Approachable Diablo II-style loot hunting (P1–P2)

### 6.1 Ordinary combat should be light and satisfying

**Next feedback pass (source implemented on feature branch; not yet playtested):**
- [ ] Verify layered original audio transients for melee swing versus confirmed contact, counter-riposte, precisely confirmed dodge evasion, spell casting and contact, warder guard breaks, and falling debris. Normal whiffs must not produce impact sounds.
- [ ] Tune transient loudness, event density, particles, and brief camera kicks in a real Godot playtest; avoid auditory fatigue in repeated farming. F8 cycles 100/50/0% shake and F9 cycles 100/50/0% new impact audio (session-only).
- [ ] Design a **real enemy parry/deflection mechanic** separately, with an explicit defensive window and outcome callback; a poise-break clang is not evidence of a successful parry.


- [ ] Make common enemies readable, beatable, and brisk to farm without demanding repeated precision dodges.
- [ ] Retain deliberate attacks, good hit feedback, short recoveries appropriate to each weapon, and meaningful risk; “light” does not mean empty or automatic combat.
- [ ] Make most collector routes approachable with ordinary gear and accessible movement/controls.
- [ ] Keep elite encounters and bosses as varied optional difficulty spikes, not universal gates to fundamental collecting.
- [ ] Balance resource/stamina demands so long farming sessions are pleasant rather than exhausting.
- [ ] Distinguish **farming difficulty** from **challenge difficulty** in encounter setup and reward messaging.

### 6.2 The collectible hunt loop

1. Pick a region, creature family, dungeon, or target collection.
2. Fight approachable mobs, open secrets, explore, or solve a short rose-hook interaction.
3. Receive a modest amount of loot; occasionally find an unusual stat roll, item base, or striking rare appearance.
4. Inspect and compare the item; favorite, store, exhibit, use, or eventually trade it.
5. Return for another run because there is more to discover—not because a daily timer forces it.

### 6.3 Item sources and sustainable rarity

- [ ] Define a transparent source matrix by region, encounter, boss, chest, puzzle, hidden room, and challenge activity.
- [ ] Keep ordinary drops moderate and genuine ultra-rare combinations **very** scarce; avoid flooding inventories with random clutter.
- [ ] Give each region recognizable visuals and a small number of meaningful source-specific treasures.
- [ ] Keep item bases and appearance modifiers in stable, auditable drop tables, with documented change history.
- [ ] Avoid powerful mandatory items available only from top-ranked competitive modes.
- [ ] Treat time-limited exclusives cautiously: protect long-term collectability and avoid manipulative fear of missing out.
- [ ] Add pleasant target-farming opportunities while retaining the wonder of surprising off-target finds.
- [ ] Design sink/crafting/reroll systems carefully: no silent deletion of rare original properties, no conversion of debug rolls into prestige finds.

### 6.4 Exploration and rose-hook interaction

- [ ] Starting town hub: replace the starting area's role with a safe, genuinely walkable gothic town approximately the usable scale/feel of Diablo II Act I's Rogue Encampment (reference for scale, not copied geometry/art). Original authored streets, landmarks, town square, stash chest near arrival/waypoint, clear wilderness exits, access to the existing Sanctum, and reserved spaces for NPCs, merchants and workshops. No functional NPC systems required for the initial town slice. No combat pressure in the town.
- [ ] Town migration: new games begin in town; existing saves retain their inventory, discovered areas, quest flags and safe return route. Do not strand old characters or relocate items by copying. First deliver minimal functional town/stash/waypoint connectivity after collection-safety gates, then polish original artwork and expand via M3; broader NPC content remains later.


- [ ] Add the early-room support-beam puzzle: hook the beam, collapse debris, open a persistent hole in the floor, and make the route physically traversable.
- [ ] Expand anchors, objects, switches, movable obstacles, traversal gaps, enemy staggers, and hidden paths as **loot-finding opportunities**.
- [ ] Persist puzzle consequences so a collectible discovery can be associated with an actual changed world state.
- [ ] Build genuinely larger walkable rooms with **new, room-specific painted backgrounds**; never market recolors/mirrors as original new locations.
- [ ] Use subtle exploration guidance and low-clutter UI; rely on atmosphere and landmarks rather than constant quest spam.
- [ ] Keep puzzle completion and ordinary loot routes possible without competitive-rank timing.

### M3 acceptance tests

A new collector can finish several rewarding loops without advanced dodge mastery; experienced players still appreciate intentional attacks; drop rates match audited tables; exploration secrets remain saved.

---

## 7. M4 — Trading and community: secure by design (P2)

> **Architecture warning:** Local deterministic generation is excellent for single-player collecting but insufficient to validate unique items in a public trading economy. Build a **server-authoritative, opt-in verified-item service** before allowing meaningful cross-player item transfer. Offline play should remain enjoyable and clearly differentiated.

### 7.1 Decide the economy contract before writing networking code

- [ ] Decide between offline-only sharing, invite-based exchange, asynchronous trade, or full online trading; make a deliberate staged choice rather than pretending all are ready.
- [ ] Define what can be traded: equipment, cosmetics, crafting materials, trophies, and/or original rare imprints; document bound, protected, and untradeable categories.
- [ ] Decide whether trading uses direct item-for-item exchange, currency, listings, or a combination. **Avoid introducing real-money trading by default.**
- [ ] Define account ownership, account recovery, lost access, age/privacy implications, abuse reporting, and moderation before public launch.
- [ ] Decide how legacy offline items enter the verified economy: conservative migration, audited one-time import, or non-tradeable “legacy/offline” status. Never silently claim edited offline saves are verified.
- [ ] Decide which parts of item history are private versus visible to trade partners/showroom visitors.

### 7.2 Authoritative identity and provenance

- [ ] Give each **verified minted instance** a collision-resistant unique server record separate from its reproducible cosmetic seed.
- [ ] Store the immutable creation event, item definition/version, born stat roll, born visual imprint, original location/source, and authoritative current owner.
- [ ] Keep appearance customizations and legitimate upgrades as separately versioned events without rewriting birth traits.
- [ ] Provide server-verifiable provenance including creation, transfers, and alterations. Do not expose private account data in public item cards.
- [ ] Use atomic ownership transfers with transaction IDs, idempotency, and rollback/reconciliation on network failures.
- [ ] Prevent dupes, stale-save replay, client-forged affixes, double spending, dropped acknowledgments, and concurrent transfers.
- [ ] Include audit logs and suspicious-activity review without exposing security internals to clients.
- [ ] Ensure inventory, vault, exhibition, trade escrow, and ownership cannot simultaneously claim the same verified item as independently owned.

### 7.3 A safe, human-friendly trade flow

- [ ] Create a “For trade” item state that is separate from favorite/protected and separate from public display.
- [ ] Support a trade request, offer construction, visual preview, stat/seed/provenance inspection, and **both-party confirmation**.
- [ ] Re-confirm if either side edits the offer. Lock offered instances while a trade is committing.
- [ ] Cancel cleanly on disconnect, timeout, rejection, insufficient capacity, or invalid item state; neither party loses anything.
- [ ] Display exact item identity before acceptance; never substitute a similarly named item or appearance snapshot.
- [ ] Provide a receipt/history screen for completed transactions, disputes, and support.
- [ ] Add blocking, reporting, rate limits, basic fraud/scam warnings, and understandable trade limits.

### 7.4 Incremental rollout

1. **Local mock trade simulation:** two inventories + fake server + failures; no public economy.
2. **Authenticated staging service:** ownership ledger and transaction tests; no real-value player inventory yet.
3. **Private controlled beta:** invited players, diagnostics, rollback/reconciliation, fraud monitoring.
4. **Public verified trading:** only after server integrity, moderation, and recovery work are proven.

### M4 acceptance tests

Repeated, concurrent, disconnected, or malicious trade attempts never create two owners of one verified item; no permanent loss occurs on failed transactions; legacy/offline claims are honestly labeled.

---

## 8. M5 — Bloodborne-style competitive combat and top lists (P2–P3, optional)

### 8.1 Keep mastery deep, participation optional

- [ ] Preserve weighted, deliberate weapon movesets, readable hitboxes, intentional stamina economy, dodge timing, stagger, guard/counter windows, and enemy tells.
- [ ] Refine hitstop, audiovisual clarity, and committed animations without compromising the main relaxed-farming loop.
- [ ] Trigger dodge-counter/riposte ring, chime, and hitstop **only on confirmed successful hits**.
- [ ] Support meaningful build choices and item variety in advanced content, while ensuring precision and skill still matter.
- [ ] Keep the base campaign, collection vault, showroom, and future trading usable without ever entering a ranked event.

### 8.2 Separate competition formats for fairness

- [ ] **Normalized challenge leaderboards:** controlled loadouts/stats for time trials, no-hit bosses, and precision/rose-hook challenges. This should be the default skill comparison.
- [ ] **Open-build leaderboards:** allow found equipment and creative builds, but display them separately because item luck affects results.
- [ ] **Personal-best challenges:** offline practice and self-improvement, clearly **unverified** until a trustworthy submission exists.
- [ ] Define run categories, input rules, permitted abilities, attempts, pause/quit behavior, seed/map version, and timing start/stop events.
- [ ] Separate lifetime records from any optional seasons; avoid wiping the identity of earned historical achievements.
- [ ] Do not put the best tradeable collector items exclusively behind the top percentile or compel casual collectors into ranked queues.

### 8.3 Legitimate rankings, not a simple local file

- [ ] Keep local timestamps and stats for practice, but do not call them public verified leaderboards.
- [ ] For public top lists, design authoritative challenge conditions, tamper resistance, event verification, replay or trace capture, anomaly review, and clear invalidation policy.
- [ ] Version the rules/maps/combat balance so leaderboard records remain comparable.
- [ ] Add player opt-in, privacy controls, readable personal stats, placement, and earned presentation rewards.
- [ ] Ensure competition does not require trading or owning rare items.

### 8.4 Competition-derived prestige without collector gatekeeping

- [ ] Reward transparent top-list achievements with titles, display frames, trophy plinths, banners, visual insignias, or showroom medals.
- [ ] Distinguish skill prestige from collector rarity and economic value in UI.
- [ ] Consider celebratory cosmetics that are **account-bound**, so top-list competitors gain recognition without monopolizing the core item economy.

### M5 acceptance tests

A collector can ignore ranked play entirely. Ranked runs can be compared fairly within their category; public submissions must be verified, not trusted from modified local data.

---

## 9. M6 — A living world and long-term collecting (P3)

- [ ] Expand regions with authored scenery, hidden paths, distinct lore motifs, collectible sources, and mechanically unique rose-hook interactions.
- [ ] Add memorable bosses and optional elites with truly readable patterns and limited fair access to exceptional rewards.
- [ ] Add rare aesthetic families tied to geography, enemy ecology, puzzle discoveries, and special encounters.
- [ ] Develop collection sets, curated exhibitions, player-origin stories, and personal “museum history” milestones.
- [ ] Consider collection catalogues or non-tradeable discovery stamps, with explicit distinction between **seen**, **owned**, **currently owned**, and **once traded**.
- [ ] Extend modular cosmetics with shades, layered materials, decorative accessories, trinkets, and wings without losing approved character identity.
- [ ] Build sustainable content updates that expand options without depreciating cherished existing seeds.
- [ ] Consider seasonal challenge leaderboards only after stable fair verification. Permanent collections should survive seasonal resets.

---

## 10. Architecture and non-negotiable item invariants

### 10.1 Item data layers

Treat these as distinct concerns (the schema below describes an intended design, **not an assertion that every field already exists**):

| Layer | Meaning | Can it change? |
| --- | --- | --- |
| **Base definition** | Weapon/item family, template identifier, rules/content version | Rarely, with migration |
| **Original loot roll** | Seed, drop quality, affixes, sockets, and intrinsic generated stats | Immutable for an established item unless a documented gameplay transformation exists |
| **Intrinsic visual imprint** | Found rare signature, born materials/shapes, source identity | Immutable for authenticity/provenance |
| **Chosen appearance** | Favorite cosmetic seed, palette, cosmetic preset, displays | Explicitly customizable, independent of stats |
| **Instance identity** | Unique persistent owned-item identifier; future verified server mint | Stable, never recycled |
| **Collection metadata** | Favorite, protected, vault position, exhibition slot, notes | Mutable with item ownership |
| **Trade/provenance** | Verified owner, transfer history, server attestation | Append-only authoritative events (future online) |
| **Competition record** | Run score, ruleset, verification state | Separate from the item and from collector rarity |

Do **not** equate a deterministic seed with an irreplaceable unique instance. Two items can share a reproducible appearance while still being distinct possessions; a “globally unique” claim must come from a verified registry, not from seed length.

### 10.2 Safety invariants every implementation must test

- [ ] Existing item seeds, UID, affixes, sockets, materials, selected appearance, favorites, locks, and exhibition assignments remain stable across save/reload unless the specific feature explicitly changes them.
- [ ] Inspecting, comparing, filtering, previewing, sharing, or exhibiting an item never mutates it.
- [ ] Cosmetic rerolls and aura/projectile variations never change damage, hitboxes, hit counts, or economic provenance.
- [ ] Destructive actions on protected items are rejected or require explicit unlocking; no silent fallback deletes unknown items.
- [ ] Unknown legacy item types are preserved recoverably until a defined migration exists.
- [ ] Old saves are backed up before patching; downgrade safety is documented when new metadata is added.
- [ ] Future verified ownership moves atomically and cannot duplicate; client visual data cannot authorize minting or transfer.
- [ ] Ranked results are not derived solely from modifiable player files.

### 10.3 Suggested boundaries for new systems

- **Core item model / seed engine:** drop stats and RNG independent from cosmetic generation.
- **Visual composition:** deterministic render from saved fields, independent from gameplay effects.
- **Collection repository:** local inventory/vault/gallery state, defensive serialization and migration.
- **Showcase UI:** read-only view-models for inspection, comparison, exhibitions, and profile cards.
- **World/loot sources:** encounter and location rewards feeding through the canonical item generator.
- **Future online economy:** service-owned inventory ledger and trade state machine; *never* a trust-the-client save sync.
- **Future ranking service:** challenge ruleset, event validation, scoring, and public leaderboards separate from general combat code.

Choose incremental wrappers around working code before introducing sweeping replacements.

---

## 11. UX, art direction, accessibility, and performance

### Engraved interface materials (source implementation; runtime review pending)
- Extend the subdued charcoal/aged-metal direction to backpack, stash, equipment slots, Collector Lens, vault, Codex and control help. Two original imported SVG UI textures: beveled engraved square slot and subdued rose reliquary display backing. Shared cached nine-slice slot renderer and width-adaptive socket rings preserve original item icons, quality and drag placement; occupied hover/selection is brighter without constant animation. Static six-stop accents distinguish genuine effects and purchased rainbow skins, replacing overlapping small palette chips. Animated sparkle remains in the tooltip rather than the grid. Shared cached theme covers menus, buttons, scrollbars and sliders; per-control slot styles remain independent. Existing grid sizes, input, inventory data and save fields unchanged. Add regression assertions to registered gothic polish smoke. No new world textures or engine/F5 visual/performance measurements yet. Independent of pending tooltip and encounter PRs.


### UX principles

- [ ] Prioritize a **beautiful item thumbnail and inspect action** over a wall of item numbers.
- [ ] Clearly distinguish **quality**, **natural rarity**, **cosmetic customization**, **equipped**, **vaulted**, **displayed**, **protected**, and **trade-listed** states.
- [ ] Use readable tier colors alongside text/icons: do not rely on color alone.
- [ ] Provide clear empty states, keyboard/gamepad navigation, controller focus handling, and reversible UI actions.
- [ ] Keep collector flows short: pickup → inspect → favorite/store/display, with minimal repeated modal friction.
- [ ] Place technical seeds and detailed metadata behind Advanced rather than on every tooltip.
- [ ] Avoid monetized pressure, forced daily routines, or UI that demands constant ranked participation.

### v1.95: stable weapon idle presentation (source implementation, playtest pending)

- [ ] Verify 8-step, 3.45-second idle transitions for normal swords, Moonwarden spear, Briarwake trident, Thornrose bow and Moonveil bow, all four facing directions. The new frames are **subtle in-betweens derived from existing approved artwork**, not eight newly hand-painted independent poses.
- [ ] Verify the bow palette mask, mirrored left-hand bow layer, and bow/spear glow axes remain stable while idle. Attack, walking, dodge and cast sprite frames must remain unchanged.
- [ ] On a lower-end GPU, check first-load frame generation time and memory. Adjust transition strength if the weapon looks ghosted rather than still.
- [ ] Longer-term animation-art pass: commission/author eight genuinely distinct approved body-breathing frames while keeping the weapon grip and silhouette fixed; replace interpolated idle only after visual review.

### v1.96: compact visual tooltip and sword-idle readability (source implementation; Godot F5 pending)

- [ ] Test 16 subtle silhouette-locked sword idle frames in all four directions; bow and spear idles retain their eight-step treatment. Confirm that genuine painted weapon contours remain steady and no odd palette ghosting appears when holding a prized item.
- [ ] Check that the normal item tooltip stays compact even when Alt pins it: stats, sockets, larger labelled dot controls, and separately colored flavour prose. Technical roll code/history and lengthy appearance sections remain in P/Inspect.
- [ ] Hold Alt, then hover each visual color dot; verify correct panel-level contextual help for surface tint, bowstring light and FX glow on current and compared items. Dots are shader/FX samples, **not an exact prediction of final weapon pixels**.
- [ ] Cross-check the Moonveil/Thornrose bow limb tint dots against the actual `weapon_surface_v190.gd` shader input after mixing its material ramp, including different effects intensity/debug appearance. Do not imply that the full bow inherits the glow color.
- [ ] Run v1.95 and v1.96 Godot smoke regressions, open equipped preview, and manually check mouse interaction and resource/memory costs on older hardware. Neither the item RNG/save schema nor combat damage may change.

### v1.97: steady daggers, readable Reaper light, dark-gradient generation (source implemented; playtest pending)

- [ ] Verify Roseglass Dagger and Nocturne Stiletto idle presentation across all four directions: 16 gentle interpolated frames over a 3.45-second cycle, fixed approved weapon silhouette and hand anchor, while walking/attacking/dodging remain unchanged. Review startup-time texture cost and visible appearance in equipment preview.
- [ ] Verify Rose Reaper and Veilkeeper's Reaper scythe blade-edge illumination in dark rooms and with black/charcoal appearance rolls. Keep the narrow crescent rim visible without washing out the original metal/shaft. Session FX intensity (including 0%) must still apply. Confirm no combat or item rarity changes.
- [ ] The new **opt-in gradient version 2** adds seeded onyx, true black, charcoal, shadow-to-jewel and slate ramps; legacy items, prior favorite appearances, and missing-version old saves continue using unchanged version 1 colors. Only new drops and deliberate cosmetic rerolls move to V2. Current-look version is serialized and captured in favorite snapshots. Collector material/signature rarity odds and ten-digit Roll Codes are unchanged.
- [ ] Run v1.95/v1.96/v1.97 regressions, reload older saves and saved favorite looks, test surface/FX color swatches, inventory → vault → exhibition continuity, four-facing weapon FX, and performance on older hardware.
- [ ] Back up existing saves before upgrading. Downgrading and saving through an older build that doesn't recognize `gradient_version` may reset V2 looks to V1; do not overwrite a cherished V2 look via downgrade.
- [ ] In future authored-art work, prefer dedicated body-breathing frames over crossfading painted pixels when a weapon needs more visible motion.

### v1.98: weapon proportion, carried bows and meaningful missed attacks (source implemented; Godot visual review pending)

- [ ] Verify Reaper scythe's roughly 13% longer **art-only** span, Briarwake Trident's longer back-shaft, and the slightly extended single/stiletto/dual dagger blades in all four directions, with short guide-anchored overlay tips for dagger/stiletto idle and walking instead of stretching the source atlas. A weapon's displayed length must **not** change the reach/hitbox, loot rolls, rarity or existing saved cosmetics.
- [ ] Bow reference pose: while idle, Thornrose and Moonveil are carried roughly cross-body/horizontal like the uploaded reference. Swap baked bow idle bodies for the original clean approved Ghost Girl body; rotate and align the same extracted physical bow and pigment mask around the actual hand for front/back/left/right. The back-facing hand is partly occluded and uses an approximated anchor; require a real F5 screenshot check before final approval. Shooting/walking/attack frames stay unaltered.
- [ ] Review new original **airy sword whooshes** instead of an impact-like swing beep. Heavy, fully charged bow releases, heavy wand casts and aerial strikes play their own longer sweeps and a restrained visual air wake even on a complete miss; impact sounds/riposte hitstop remain reserved for confirmed contact.
- [ ] Check keyboard/gamepad combat animations, charged bow release and jump landing independently. No fake hit markers, no extra damage/projectiles; camera-only movement on misses must be gentle, and the existing F8 shake and F9 new-impact-sound levels must work.
- [ ] Godot headless CI: run v1.94/v1.95/v1.96/v1.97 and the new v1.98 weapon/sound/hand-alignment smoke suite, plus clean resource import. The new bow pose needs a **manual F5 front/back/left/right preview**, particularly wrist alignment and the bow appearing once.
- [ ] Tune procedural sound loudness and art proportion with actual gameplay; leave PR unmerged if the bow is misaligned or heavy/charged/airborne cues feel too strong.

### Art and audio principles

- [ ] Preserve the approved Ghost Girl silhouette, facial appearance, and dark painterly 2D aesthetic.
- [ ] Distinct original painted locations; no mirrored/recolored existing background marketed as a new area.
- [ ] Treasure FX should be luminous but restrained; rarity is stronger when common gear remains visually quiet.
- [ ] Frame-align original direction-specific animations, dedicated weapon layers, and hook transitions.
- [ ] Let memorable drop sounds, subtle particles, and a brief reveal communicate a rare discovery without blocking gameplay.

### Performance targets

- [ ] Profile on constrained graphics hardware and large collections; prioritize a responsive inventory and vault over excessive shader complexity.
- [ ] Cache item preview compositions and icons sensibly; invalidate on genuine appearance changes, not every frame.
- [ ] Limit particles, offscreen effects, and inspection redraw costs, without affecting seeded identity.
- [ ] Make optional FX detail scalable: lower graphics settings must not make a rare item misidentified or change ownership/state.

---

## 12. Test strategy and release gates

### Local and CI test matrix

| Area | Required proof |
| --- | --- |
| Boot/import | Fresh checkout opens in target Godot version; no blocking parser/resource errors |
| Inventory compatibility | Current and legacy `TestMythic` scene variants; no typed-node crash |
| RNG determinism | Same inputs reproduce item; stats and visuals use isolated streams |
| Scarcity | Simulate sufficiently large seeded samples; verify bounds and probability tables |
| Cosmetics | Favorite/save/restore/reroll unchanged combat stats; original signature remains distinguishable |
| Inventory/vault | Full pages, no-room, protection, destroy cancel, sorting, save/load and migration |
| Exhibition | Read-only model, faithful render, no accidental item mutation |
| Combat | Movement, directions, attacks, stamina, counters, weapon-specific alignment |
| Loot source | Region drops and hidden source rules match the documented table |
| Puzzles | Rose-hook environment state and collision persist |
| Trading (when built) | Atomic transfers, concurrent offers, retries, disconnect, replay/dupe attacks |
| Ranking (when built) | Rule version, verification, fairness categories, invalid submissions |
| Performance | Old GPU / large item counts / heavy VFX / slow disk save-load |

### Validation honesty

Distinguish explicitly between:

1. **Source/static validation** — files, references, JSON and deterministic checks.
2. **Godot headless validation** — scripts/scene imports/automated smoke tests.
3. **Real interactive playtest** — F5 startup, feel, visual alignment, UI, gamepad, combat, inventories, and save recovery.
4. **Online staging tests** — relevant only once networking/trading/ranking actually exists.

A green CI run must not be described as a complete hands-on visual playtest. Never invent pass results or version parity.

### Patch and release routine

- [ ] Work from the most recent confirmed mainline files; inspect diffs before editing.
- [ ] Make small focused, save-compatible patches unless a coordinated migration is justified.
- [ ] Add tests for changed behavior, especially item invariants and older save samples.
- [ ] Keep release notes: scope, exact changed files, backups, upgrade path, downgrade warning, known limitations, validation actually run.
- [ ] Do not ship a new social/trading label until actual authoritative service and abuse safeguards are implemented.
- [ ] Keep `ROADMAP.md` and `AGENTS.md` synchronized when product priorities change.

---

## 13. Decisions to resolve before the relevant milestone

These are open questions, not assumptions. Record answers in the roadmap before implementing irreversible systems.

1. **Offline/online boundary:** Will collectors continue to own fully local items while only newly minted online items become tradeable, or is there an audited legacy-import program?
2. **Scarcity definition:** Which signatures are intrinsically born and globally verifiable versus merely appearance presets that can be recreated by seed?
3. **Trading format:** Item-for-item first, account-bound items, currency, listing house, or a smaller secure exchange model?
4. **Social identity:** Public username, opt-in collection visibility, showroom access, friend system, and content moderation scope?
5. **Competitive events:** Which challenges should be normalized-loadout, open-build, solo, or seasonal?
6. **Economy safeguards:** What permanent protections and recovery windows exist for accidental exchanges or compromised accounts?
7. **Item-lore disclosure:** Exactly which item seeds and origin history should be exposed publicly while preserving privacy?
8. **Presentation:** What should be visible on a default tooltip versus the full collector lens?

Until decided, favor local, reversible, source-compatible features.

---

## 14. Success metrics worth measuring (not promises)

Do not invent public usage figures or publish unverifiable player metrics. Once there is real playtesting/telemetry with consent, measure:

- **Collector delight:** percentage of discovered items inspected, favorited, vaulted, or displayed; qualitative feedback about memorable finds.
- **Collection safety:** zero known lost/duplicated items during migrations and transfers; recovery time for failures.
- **Healthy rarity:** audited drop distributions, genuine signature frequencies, and meaningful variety across collected items.
- **Showcase activity:** number of players who build or share exhibits, and whether displayed items render accurately.
- **Accessible hunting:** typical time to complete a rewarding farm run; whether casual players can progress without ranked-level skill.
- **Trade trust (future):** completed versus failed transfers, proven double-owner incidents (target zero), dispute rate, and clear ownership recovery.
- **Competitive credibility (future):** verified submissions, rejected fraudulent runs, understandable ranking rules, and continued opt-in participation.
- **Technical health:** Godot parse errors, crashes, regressions, corrupted saves, and old-hardware responsiveness.

Use metrics to improve joy and trust, not to manipulate rarity odds or trigger compulsive play.

---

## 15. Next-build task order — actionable sprint

**Integration gate (2026-11-25):** PR #37 reached `main`, while subsequent PRs #38 and #39 were merged into **stacked feature branches**, not `main`. A green nested PR is not a mainline release. PR #40 targets `main` to integrate v1.97–v1.98 together. Its headless CI must pass; after merge, verify the new scripts and tests are visible from `main` and run a mainline smoke workflow. Real F5 bow hand placement in four directions, audio feel, item migrations, vault, inventory, and old saves are still open. **Build blocker resolved:** PR #41 restored the missing `GOLD` constant on `main`, and Godot run 45514483189 passed. The earlier PR #40 failed CI against the pre-hotfix mainline due to that missing constant. PR #40 must be rechecked after that fix, not judged against its stale failure.


**Sprint A: stability before spectacle**

- [ ] Check current branch and reproduce/close the inventory Button → OptionButton issue with Godot.
- [ ] Re-run `v1921_dropdown_compat_smoke.gd` in current CI; the old duplicate inventory script is no longer tracked on `main`. Preserve active compatibility behavior.
- [ ] Run existing smoke tests, then F5 test the full item lifecycle, vault, exhibitions, and an older save.
- [x] Restore the v1.92.2 collection recovery regression to the active workflow. **Godot headless CI passed** in run 45511859931, including the legacy migration test. Real F5 transfer/save-load checks and private older-save compatibility remain outstanding; do not treat CI as that playtest.
- [ ] Document any remaining blockers and only declare completion with evidence.

**Sprint B: the collector's identity**

- [ ] Inventory audit: document current stat seed, cosmetic seed/UID, birth appearance, saved-look behavior, rarity rolls, and serialization rules.
- [ ] Build a small **item identity regression suite** for unchanged stats, look, seed, protection, and display through save/reload.
- [ ] Audit and prototype versioned Collector Roll Code with real trait rarity mapping and birth/current/test separation, including leading-zero and all-zero pattern tests.
- [ ] Improve the prized-item Inspect presentation, with numeric seed in Advanced only and uncluttered default tooltips.
- [ ] Confirm favorite/look save and reroll behavior; do not write a parallel implementation when an existing path works.
- [ ] Prototype at least one genuinely rare, understated, memorable visual combination using deterministic seeded art and tested rarity boundaries; Glowing Eyes is the requested first head-slot candidate after the M0 and identity gates.

**Sprint C: the collection showcase loop**

- [ ] Polish Collection Vault filtering, protection and persistence; do not corrupt items on failed transfers.
- [ ] Deliver the first safe starting-town/stash chest slice with the existing vault backend and reliable return path before retiring remote stash access.
- [ ] Enhance Sanctum exhibition and faithful item zoom/inspection.
- [ ] Add local share-card/export for prized finds without implying online provenance.
- [ ] Playtest the loop: farm → discover → inspect → favorite → vault → exhibit → reopen game.

**Sprint D: the light hunt**

- [ ] Polish the original town's walkable scale, landmark layout and routes into the wilderness; leave NPC spaces reserved for later.
- [ ] Tune accessible enemy density, drop pacing, and one rewarding collector route.
- [ ] Add the support-beam hook puzzle and a genuinely original walkable connected room.
- [ ] Confirm puzzles, loot, and item identity survive reload.

**After those gates:** decide the verified-online architecture before trading; build the competitive leaderboard stack as an independent optional track.

---

## 16. Explicit non-goals for the next build

- No claim that a local save proves globally authentic ultra-rare ownership.
- No live person-to-person trade powered only by editable `user://` data.
- No public top lists based solely on client-submitted numbers.
- No mandatory brutal combat or ranked progression to enjoy collecting.
- No visual rarity obtained merely by forcing a debug preview.
- No pay-to-win economy, real-money item marketplace, or manipulative rarity marketing.
- No replacement of Ghost Girl's approved design or original room art with reused mirrors/recolors.
- No broad rewrite, broken save compatibility, or “feature complete” announcement without real tests.

**North star check before every change:** *Does this make a cherished rare item more exciting to find, safer to own, easier to admire, or more meaningful to show and eventually trade—without making ordinary collecting frustrating?* If not, explain why it deserves priority now.


### Penitent’s Descent — forward lunge unique (source implementation; runtime review pending)
- Add a new Penitent Longsword base with an original SVG fallback icon and a unique-only committed forward plunge activated with Shift+Mouse2. Use the existing collision-respecting melee movement, narrow forward hit cone, obstruction checks, 1.40x heavy strike multiplier, 1.35x poise multiplier and 3-second recharge; no extra projectile or invulnerability. Existing modular sword poses reused; bespoke plunge artwork and visual testing remain pending. Route a subset of the existing single-sword drop lane to the new base without changing the general quality odds or saved item fields. Extend the registered single-sword smoke test. Dungeon prototype, enemy artwork, wand sounds and descending music phrase remain separate work; no claim that these are implemented.


### Grounded movement and Codex utility bar (source implementation; runtime review pending)
- Reduce movement acceleration 2020→1700, brake 2900→2700 and turn acceleration 2170→1900. Visual jump apex 34→25 with less stretch and no negative landing height. Preserve maximum travel speeds, jump duration/collision window, stamina, damage, enemy stats and dodge timing. This is a conservative weight/feel pass, not harder everyday mobs or a change to physical gravity.
- Four compact original vector utility icons in lower left: Menu placeholder, Effects, Codex, Rose Reliquary. Codex has effects glossary, existing combo reference and top 100 recorded local discoveries ranked by original cosmetic rarity channels (ordinal, not probability). New successful world-origin acquisitions with valid birth codes are recorded in an optional inventory save field; deduplicate birth UID, ignore active debug effects, retain recorded entries after reroll or disposal. No retroactive proof of older finds or verified self-found provenance. No new crafting recipes or item consumption: Rose Reliquary opens a safe reserved panel. Regression assertions extend existing suites; Godot runtime, UI layout and combat feel unverified. Back up user://ghost_girl_treasures_v2.json before testing, especially before downgrade.


### Diagonal modular melee and timed parry (source implementation; runtime review pending)
- Extend the existing revised-atlas modular diagonal installer for supported modular swords, twinblades, spear/trident and dagger thrust stems when their cardinal timing clips exist. Use measured wrists and eight-frame weapon arcs, keep actual hit timings unchanged. Reused angled dodge/jump bodies remain flagged in the authored-art audit; no new painted sprite cells or locally distributed atlas binaries added. Other baked/paired/heavy weapons still need bespoke body/weapon alignment and visual testing.
- P or middle mouse starts a committed 0.55s parry, costing 16 base stamina. Frontal confirmed melee contact within 0.32s blocks one strike; 0.04–0.15s is perfect. Gothic hunters and rose wraiths implement explicit contact callbacks, with 0.42s regular / 1.15s perfect stagger on non-elites and shorter elite stagger. Opens a counter window on success. No projectile/hazard immunity, damage on miss or new mandatory progression. Existing Ivory Riposte retained; other enemy scripts need explicit opt-in callbacks. H guide updated. Regression assertions cover timing and octants; no engine or in-game testing completed.


### Longblade dagger pass and paired diagonal attacks (source implementation; runtime review pending)
- Increase visual single/forged dagger grip-to-tip span from 39 to 54 and dual dagger span from 35 to 50 sprite-local pixels. Extend existing painted Roseglass/Nocturne carry tips from 6 to 18 pixels, update matching prestige effect endpoint, and extend dagger inspection geometry. Cardinal front/back thrusts retain perspective foreshortening. No attack reach, damage, seed or save schema changes.
- Register diagonal dual-dagger pierce, heavy pierce, A/B/C and heavy animation aliases when the existing revised body atlas and cardinal timing clips exist. Draw each visible dagger from its measured wrist, maintain fixed hand slots, alternating lead/crossing strikes and hide occluded hands. Reused diagonal body art remains marked as provisional, not new painted attack frames. Extend existing regression assertions for lengths, wrists and occlusion. Runtime and appearance unverified; v249 locally installed PNGs still required.


### Eightfold combat extension (source implementation; runtime review pending)
- Extend the open main-targeted Longblade PR #155 with ordinary single swords, paired sword combo/riposte, ordinary scythes, halberds, mauls/ashglass mauls and unarmed light/heavy diagonal aliases. Existing modular axe/spear/Seraph and ranged routes retained. Each new diagonal action retains the cardinal clip duration (including dense >8-frame timing), uses the existing measured angled body wrist guides and independent weapon geometry; heavy weapon heads follow distinct frame-indexed light and overhead swing arcs. Paired swords preserve hand slots and hide genuinely occluded wrists. Ordinary sword glow uses its actual modular span, and aerial diagonal FX retain the actual jump guide instead of flattening to ground. Rear diagonal weapon layering adjusted. No new painted body cells or missing v249 PNGs supplied; artwork audit continues to mark reused body frames. No changes to damage, reach, item rolls, progression or saves. Added synthetic duration, wrist, head-axis, and paired occlusion assertions to registered diagonal smoke. Godot unavailable locally; engine and F5 checks pending.


### Ironwood combat & utility bundle (source implementation; runtime review pending)
- Mainline already contains the Longblade and Eightfold changes. Add collision-aware 45% walking-speed travel during grounded bow draw, heavy dagger charge and unique thrown weapon charge, retaining water/movement speed modifiers, charge timers and committed release timing. Preserve latest cursor heading on release; direction changes preserve held melee animation frame and progress. Dodge cancels supported grounded charge without refunding stamina or releasing a projectile. Crossbow wind-up and instant wand cast remain committed; no new hold states. Existing relic channel behavior unchanged.
- Redesign all five axe held silhouettes with original procedural geometry (slimmer hafts, metal bevels, smaller differentiated heads, grip wrapping and matched cutting edge). Shared gameplay and Collector Lens axe/rapier renderer now uses identical base geometry and edge FX strength; other weapon-family parity is not complete. Inventory icon assets unchanged. No seed/save or combat stat changes.
- Replace H text overlay with a scrollable categorized controls window listing current cursor, charge, parry, combo, inventory, Codex and presentation shortcuts. H/Esc close and combat is blocked while open. Add focused charge-vector and axe-edge assertions to existing suites. Godot runtime, UI layout and visual playtest not performed; new vector axe art is not painted sprite artwork. World cleanup and comprehensive FX parity remain outstanding.

- Input remap follow-up: F and Mouse4 (first thumb/side button) now also parry; retain P and middle mouse. Move rose-hook anchor grapple from F to R, and object throw from R to Y to avoid a collision. Update HUD, carry prompt and controls guide; regression assertions added, runtime test pending.


### Weapon-first combat and visual readability (source implementation; runtime review pending)
- Retire keyboard X/Z/T/V spell shortcuts and redirect the former controller spell shortcut to parry; keep ordinary wand Mouse1/Mouse2 attacks. Preserve old learned-spell data and scene assets for compatibility, but replace three previously spell-driven unique skills: Winter’s Choir becomes five narrow piercing arrows at full draw (4s cooldown), Endless Vigil becomes long forward halberd thrust (3.8s), and Briar Funeral becomes broad frontal axe cleave (3.2s). Both melee skills check distance, direction and obstruction, apply one hit per enemy and contact-only feedback. Keep item base IDs, stats, saves and other weapon-specific skills unchanged. Older area spell scenes remain inactive from these routes.
- Visual first pass: clearer warm town lighting and cooler western wood mist; reduce near-field fog in Lanternhaven and Colosseum; soften vignette, preserve more painted color and improve cool-shadow / warm-highlight separation without a new render pass. No replacement room art. Add geometry, shortcut and atmosphere profile assertions.
- Recovered and verified the two existing v249 PNGs from the archived Git binary patch (2048x1760 each, 256x220 cells); also delivered separately as Eight-Direction Atlas Pack. Both exact original Git blobs are now tracked under GhostGirl2/assets/ghost/skins/ in PR #156 (commit f6bd6c2); verified tree blob SHA matches recovered PNGs. The separate ZIP is optional once merged. No new hand-painted attack body cells or runtime/F5 verification. New artwork and world retirement remain pending.


### Codebase architecture foundation (source implementation; runtime review pending)
- Add a live architecture map at GhostGirl2/docs/CODEBASE_ARCHITECTURE.md, linked from AGENTS.md. Establish ownership, physical/presentation separation, reusable geometry, existing resource path stability, and evidence-based verification. No directory migration or rewrite.
- Extract physical cone, target eligibility and obstruction queries to scripts/combat_geometry.gd. Player parry and ordinary melee, relic mechanics, ground effects and Seraph target validation share the helper while retaining original timing, masks, ray heights, reach rules, damage, stagger and public wrappers. Add eight-octant and boundary assertions to the existing direction smoke. No save or item changes; runtime and F5 checks pending. Existing v249 atlas files and weapon-first changes are present on main.


### Codebase foundation — combat rules (source implementation; runtime review pending)
- Main verified at the prior PR #156 integration commit, with both v249 atlas blob hashes present. Begin incremental architecture maintenance without moving scene-bound scripts or changing save data. Add GhostGirl2/docs/ARCHITECTURE.md and agent maintenance rules.
- Extract original eleven melee style balance profiles into scripts/combat/melee_rules.gd using named float fields. Player continues applying item modifiers, hit timing, collision and feedback; ordinary and unique parry/physical relics share a frontal geometry helper with caller-specific thresholds. No intended change to existing combat tuning, RNG, saves, scene paths or art. Add 66 profile combinations and eight-octant geometry regressions.
- Found 17 tracked historical smoke scripts absent from the runner; register all of them plus the new foundation smoke (95 total). Registration checked against the repository tree; Godot suite not executed. Main CI is manual/budget-safe; no new run triggered. Continue staged action-state, weapon rendering and world/UI decomposition while progressing original visual art separately.

- Consolidate the now-mainline PR #157 geometry helpers with the pending #158 melee profiles. Extract shared grounded walk, sprint, charge, channel and terrain speed policy into scripts/combat/grounded_motion.gd. Original movement constants and caller state transitions retained; add eight-octant acceleration, turning, braking and charge-cap tests. No new sprites or engine testing in this pass.

- Fix charged melee directional animation continuity: restore weighted normalized clip phase instead of copying frame index between cardinal and diagonal clips; completed nonlooping charge stays at its last frame instead of wrapping. Regression fixtures cover 16-to-8 frame remapping and loop/nonloop endpoint behavior. No attack timing or new artwork changes. Mainline PR #157 integrated into branch using a two-parent reconciliation commit; prior smoke registration preserved.


### Weighted pose timing follow-up (source implementation; runtime review pending)
- Reuse the prepared cumulative frame weights for action playback rate and binary-search phase seeking, keeping the existing uncached fallback and resource-change invalidation. Extend the existing motion-efficiency smoke for weighted boundaries, wrapped and clamped phases, endpoint and playback-rate equivalence. No art, combat clock, loot or save changes. Engine validation pending.

### Directional animation framework (source implementation; runtime review pending)
- Introduce scripts/animation/directional_playback.gd as shared presentation-only routing for original/alternate skin locomotion, armed movement and dodge/jump gestures, eight-direction combat clips, normalized animation phase, timed playback and pause/resume. Player retains attack clocks, collision, stamina, combat direction and damage. Missing or empty combat clips retain a valid cardinal fallback; unavailable alternate-skin rows use original art. Retargeting an unchanged clip does not restart playback.
- Bow draw uses the current direction and charge pose before spawning its release projectile even if cursor aim changes on the release tick. Draw/release frame indices are bounded to the available clip; resume preserves its custom rate. No change to projectile counts, damage, charge costs, timing or save schema. No new painted sprite cells.
- Add registered directional_playback_smoke.gd synthetic fixtures for all eight headings, missing/empty fallback, 16-to-8 weighted frame mapping, pause and completed charge behavior, walking phase and bow pose bounds. Source inspection and registration audit only; Godot runtime and F5 visual review remain pending. Next: shared weapon attachment and inspection/gameplay FX contracts.


### Shared weapon attachment and rendering contract (source implementation; runtime review pending)
- Introduce scripts/animation/weapon_render_contract.gd for physical single and paired rig lookup, occluded hand handling, common per-hand layering, and named straight-blade geometry shared between equipped modular single swords, stiletto/dagger rigs, forged daggers, dual swords/daggers and Collector Lens. Both use exact metal-edge paths and the existing shared blade light; old duplicate base glow is suppressed when the physical rig owns it, with existing rare secondary ornaments retained. Existing baked and fallback art retains legacy paths. Cache seeded edge appearance and avoid unnecessary light redraws when disabled. This is presentation only, not a change to combat reach, damage, loot or saves.
- Share forged bow limb/string/full-glow inputs and crossbow manual strength between Lens and gameplay; fix Seraph Reaper inspection to use its actual model and shared axe/rapier/reaper strength instead of the ordinary scythe model. No new painted sprites. Remaining full parity for baked weapons, ordinary heavy weapons, polearms, wands and secondary effects still requires dedicated work and visual review.
- Add registered weapon_render_contract_smoke.gd fixtures for five geometry types, eight headings, paired hidden hands, tip-aligned edge paths, glow choices and item invariants. Source inspection and test registration audit only; Godot runtime and F5 visual comparisons pending.

- Follow-up on the same PR #160 (still open): share spear/trident physical shaft and tine geometry and edge paths (all three trident tines independently); use a single seeded heavy/curved profile and propagate the manual glow strength through scythe, halberd, warmaul, mace, flail and morningstar edge, halo, signature and particle paths. Natural default stays unchanged. Restore exact seeded painted wand atlas in the Lens from the existing three held atlases, and render the same gemstone core at the same guide tip via a dedicated Ghost-local light layer with shared scale. Legacy secondary prestige ornaments and baked weapon paths remain; complete visual parity is not claimed. Extend registered geometry, wand identity and explicit Off tests. No new painted sprites, item rolls, save schema or gameplay changes; Godot/F5 testing remains pending.


### Gothic visual depth & combat feedback (source implementation; runtime review pending)
- Mainline PR #160 verified merged into main; new independent visual-polish branch. Add soft foreground mist clearance around the player (larger in Colosseum and woodland), without clearing far atmospheric layers or adding render passes. Improve contact shadows and use cached radial dust texture for softer layered impact clouds. Directional poise sparks, sharper debris bevels and less generic impact rings on flesh. Respect low-performance profile with a reduced impact particle budget and no additional lights.
- Fix world-position seeding before impact/puddle ready callbacks and count only live emitters when enforcing same-frame burst/puddle caps. All changes are visual; existing artwork, item resources, combat damage, enemy difficulty, saves and room topology unchanged. Extend atmosphere smoke with shader uniform, texture reuse, direction, seed and burst-cap assertions. Godot headless/F5 testing pending. Next: genuinely authored environment and enemy artwork and dedicated eight-direction attacks.


### Animation transition recovery (source implementation; runtime review pending)
- Recover paused looping locomotion without losing weighted frame phase; completed nonlooping gestures remain stopped. Airborne bow draw now uses the shared bounded draw-frame helper, including shorter fallback clips. Extend the existing registered directional playback smoke with paused loop, one-shot endpoint and short airborne draw/release cases. No new artwork, damage, loot, seed or save changes. Godot headless and interactive testing pending; independent main-target branch, no manual CI triggered.


### Collector presentation reliability & weighted timing (source implementation; runtime review pending)
- Consolidate the pending PR #173 timing changes onto the current mainline after verifying both original source blob SHAs. Reuse prepared cumulative animation weights for action rates and binary-search seeking, retaining the uncached fallback and invalidation. Extend the existing motion-efficiency regression for weighted boundaries, wrap/clamp and rate equivalence.
- Introduce one inexpensive, in-memory presentation invalidation key derived from raw item and appearance inputs, not an ownership or rarity identifier. Use it for shared blade light, held wand light, painted surface materials and prestige FX. Refresh an open Collector Lens when the same item's appearance changes without resetting its elapsed preview clock; use the canonical collector appearance without overwriting its derived effect fields. Prevent stale painted bow masks from reappearing on forged bow previews, and suppress full-bow glow when manual or global intensity is zero.
- Extend the registered weapon-render smoke for full-bow Off, zero global intensity, same-instance wand skin changes, favorite exclusion, and unchanged stat rolls. No new artwork, stat balancing, item roll or save format changes. Headless/F5 and actual performance measurement pending; manual CI policy retained.


### Development cadence — larger coherent bundles (owner direction, 2026-11-29)
- Continue autonomously within each requested development pass: bundle several related implementation, integration and regression tasks into one substantial main-targeted PR rather than asking the owner to approve each small fix. Keep individual commits reviewable, preserve the current mainline and existing collections, and stop for genuine blockers or irreversible product decisions, not routine implementation choices. No autonomous unattended/background development is implied.
- Next bundled priorities: (1) complete physical pose/FX alignment and animation recovery across weapon families; (2) improve distinctive seeded item silhouettes, Collector Lens and collection organization; (3) expand original environments, approachable farming routes and rose-hook puzzles; (4) validate saves, runtime, visual alignment and old-hardware performance throughout. Maintain the canonical item-first priorities above and do not claim new art or runtime verification without evidence.

### Continuous diagonal melee and material refresh (source implementation; runtime review pending)
- Extend the existing subframe weapon-axis interpolation to diagonal single sword, spear, dagger, twinblade, rapier, axe, paired swords/daggers and ordinary heavy-weapon rigs. Preserve the displayed wrist, physical hand slots, occluded spans, action clocks and all hit geometry. No new sprite cells or revised body art. Share the item presentation invalidation key with opaque weapon profiles and forged bow palettes; request a redraw for an equipment appearance change even if FX and body frame are static. Extend motion-efficiency assertions for 101 interpolation samples, both hand slots and hidden-hand cases. Reconciled onto main after PR #174 merged during development; this follow-up includes only new changes. Godot parser/headless/F5 and in-game appearance review remain pending.


### Collector discovery and exhibition reliability (source implementation; runtime review pending)
- Add collection-specific filters for genuine special effects, Prismatic, protected, exhibited, unexhibited and Ethereal treasures; combine with existing family, quality, favorite and tokenized search. Add stable collector-effect-first sorting (genuine classification, then item quality; not numerical scarcity or verified ownership), visible result count and explicit genuine effect labels in vault and Sanctum. Ignore debug overrides and keep inventory arrays unchanged.
- Cache the exact serialized exhibition snapshot so unrelated inventory changes no longer recreate the model; refresh changed saved appearance while preserving animation time, without using the owned item as the display model. Keep existing ownership and assignment paths unchanged.
- Extend registered vault and exhibition smoke suites for combined filters, hidden selections, debug exclusion, immutable saved records, display snapshot refresh and withdrawal cleanup. No save schema, drop probabilities, item stats, new artwork or combat changes. Godot headless/F5 pending.


### Owner priority update — grounded gothic gameplay (2026-11-29)
- Four parallel priorities for larger bundles: (1) rough, grounded, weighty combat with distinctive heavy-weapon windup/recovery, contact animations and sound; (2) more playable exploration, enemy families and optional bosses without making ordinary loot farming punishing; (3) original Diablo-like dark textured interface, tooltips, menus and world surfaces, preserving Ghost Girl's original painterly identity; (4) lower startup and room-transition load times, especially on older hardware. Profile actual startup, first-visit and warm revisits independently before claiming performance improvement.
- First source bundle: replace all 27 eager room preloads with on-demand packed scene lookup and a three-room recent cache; load/instantiate the destination before removing the active room. Expand shared textured menu and tooltip styles, darker patinated relief, and quality-tinted item comparison panels. Differentiate confirmed melee contacts with weight-specific local hitstop, camera feedback and three original synthesized contact cues. No damage/reach/drop/save schema changes; hitstop does affect local combat cadence and requires tuning in F5. New enemies, bosses, original world artwork and larger interface artwork remain explicitly pending, not delivered by this bundle. Extend existing combat and gothic smoke assertions; runtime, timing benchmarks and UI review pending.


### Owner-approved quiet gothic item tooltips and palette previews (2026-11-29)
- Apply the approved subdued charcoal/aged-metal tooltip style to every item through shared mouseover markup and comparison panels. Center each stat number directly beside its pale-blue label, retain damage/range, display actual socket rings separately from six palette swatches, and show existing unique flavor descriptions (Rose's Reflection: “A rose remembers every wound.”). Preview actual item art, with a small one-shot viewport of the shared Collector Lens model for weapons and existing icons for other items. No tester instructions in ordinary hover text.
- Give six-stop equipment palettes subtle animated border shimmer, stronger only for genuine special effects/Prismatic or the purchased rainbow skin, using the exact displayed glow palette rather than invented rainbow hues. Cap redraw rate and reduce particles. Debug-only reroll and six-blue/three-blue-three-violet presets override only the live palette; never save or change genuine drop code, ownership, stat seed or rarity. Add stronger physical blade pigment to modular blade geometry and a separate Seraph Reaper blade-only recolor mask, retaining hilt art. New unique flavor strings for other items can be authored gradually; existing descriptions are used for now.
- Extend the existing v303 smoke fixtures. Godot parser/headless, visual layout and performance checks pending; not a claim of pixel-perfect mockup reproduction.


### Approved painted full HUD implementation (source implementation; runtime review pending)
- Consolidate #179 and #180 into one main-targeted UI bundle; the earlier two PRs are superseded by this branch, not additional dependencies. #178 remains independent. Use actual raster crops from the approved gameplay mockup: reusable nine-slice dark stone/metal panel material, crimson health and blue stamina fills and transparent rose ornament. No baked text, character replacement, invented currency or screenshot-as-interface. Retain original item art, palette-driven shimmer, socket rings, testing-only rerolls, existing save data and gameplay controls.
- Persistent top-left portrait and real current/max meters, upper-right room label and schematic minimap based on existing static collision geometry and visible portal positions, real player marker, bottom action/weapon/dew strip displaying established key bindings, existing clickable utility shortcuts and right-aligned responsive combined equipment/backpack panels with working close action. No new combat bindings or fictitious skill slots. The minimap is a simplified collision overview, not authored fog-of-war exploration. Shared painted surfaces extend to inventory, stash, Lens, tooltips, controls and Codex. Layout and resource assertions extended; Godot parser/headless/F5 and visual/performance measurements remain pending. No new world art or changes to item rolls, ownership or saves.
### Gravebound encounters (source implementation; runtime review pending)
- Add a fourth optional Colosseum duel, the Gravebound Executioner, with original vector illustration, wide locked cleave, jump-avoidable stomp and narrow overhead chop. Distinct second-phase combos, readable recovery and champion rematches use existing victory/mastery/claim save flags, with a one-time existing Gravebell Maul unique reward. No replacement or renumbering of existing boss IDs/rewards.
- Introduce Graveguards with original armor illustration, deliberate locked cleaver attacks, long recovery, frontal damage resistance only during their tell, and normal existing loot rules. Two editor-placed lower-health encounters on Ashen Causeway; depth-three Sepulchre swaps two existing guardians for regular/elite Graveguards without increasing wave sizes or per-kill loot. No new areas or sprite-frame animations; Graveguard illustration uses runtime pose shifts, and the Executioner uses a separate authored cleaver layer rotating around its gauntlet during windup, release and recovery. Existing Ghost Girl and world painting untouched.
- Optimize ordinary enemy obstacle steering by returning immediately on the best unobstructed direct ray, avoiding eight extra rays in the open-floor case. Extend existing arena, champion and Sepulchre smoke suites. Godot parser/headless/F5, balance, collision layout, audio and performance measurement remain pending. Continue world textures and authored animation work in subsequent bundles.


### Painted HUD follow-up — legibility and rendering cost (source implementation; runtime review pending)
- Keep combined inventory/equipment side-by-side on roomy viewports; switch to a real backpack/equipment tab strip where the combined scale would be below 88%. Reserve less unused vertical space while inventory is open, hide the bottom action strip during menus and temporarily hide the minimap on compact inventory pages. Existing Tab/I/B, Esc, selection and equipment APIs remain. Cancel temporary cursor state when switching tabs, and test actual scaled local panel bounds before allowing a world drop. Force dismissal of pinned hover when closing the inventory.
- Avoid activating the hidden equipment viewport on compact backpack opening; suspend minimap and border animation processing when hidden. Lazily allocate the isolated tooltip weapon viewport only when needed, skip rendering an unchanged presentation key, disable viewports and tooltip processing while hidden, and update placement only when pointer or dimensions change. Reuse existing item icons for nonweapons and actual attack labels for bow/wand/crossbow. No new item mechanics, save fields, original character edits or new art in this follow-up. Expanded existing gothic and special-effect smoke for compact/wide layout and tooltip viewport lifecycle; runtime and actual rendering cost still pending. Reconciled onto main after PR #181 merged during development; this follow-up includes only new changes.


### Owner-approved raster Gothic kit — real painted UI surfaces (source implementation; runtime review pending)
- Use the actual approved transparent asset sheet (carved bronze/iron, dark cracked stone, rose ornament, red/blue meter fills and six-cell action strip). Commit a compact 320×384 WebP atlas derived by cropping the approved 1448×1086 source; the smaller transfer/import asset is not a full-resolution artwork claim. Eight cached AtlasTexture regions (seven artwork pieces plus interior stone) replace earlier generic plates, keeping the existing paths available for compatibility. Separate long panel and short control styles, authored inventory cells, preserved transparent roses, live health/stamina and real six-slot hotbar content. No screenshot-as-HUD, procedural substitute, item rerolls, save or combat changes. Preserve palette-matched shimmer and light-blue text. Extend v232 smoke for atlas dimensions, region bounds, resource reuse and panel content margins. Actual Godot parser/headless/F5, screen layout and visual/performance verification pending; no claim of pixel-perfect match.


### Owner screenshot feedback — angled ranged carry, test spawn and blackened inventory (source implementation; runtime review pending)
- Preserve the approved front/back bow carry. Adjust left/right painted bow rest angle from almost horizontal to a wrist-anchored 43-degree tilt; forge bows use a shallower forward axis. Stage grounded diagonal bow and crossbow fallback shots/draw/reload using original diagonal idle/walk cells with matched near/far wrist samples, leaving authored art, airborne clips and attack timing intact. These are layered fallback animations, not newly painted directional attack atlases. Visual angle calibration still needs F5 against owner reference.
- Debug-only searchable item definition spawner in inventory, quality choice and optional immediate equip. The first successful spawn starts a process-lifetime unsaved palette laboratory: inventory, ground and world save writers blocked; persistent HUD warning, restart to restore real saves. Test items carry no birth-roll certificate or genuine special-effect code. Existing debug palette controls remain available. No permanent minting or ordinary loot changes. Confirm test mode before spawning; progress after activation (and any prior unsaved progress) is discarded on exit.
- Keep real raster artwork but blacken panels and slots; simplify occupied item wells so tall weapons no longer stretch ornate frames. Crop transparent icon margins once per texture and draw the original art at full available size without gameplay opacity; rotate landscape art in tall slots when it substantially increases the visible silhouette; use hover for names, retain sockets and palette trim. No saved grid geometry changes. Extend the registered v275, v284 and v232 suites for wrist sampling, debug save guards and transparent icon cropping. Godot parser/headless and F5, debug laboratory lifecycle and visual checks pending.


### Painted UI alignment and live shortcut refinement (source implementation; runtime review pending)
- Keep the approved raster kit and palette effects. Clip the health/stamina fill's source and destination proportionally to the existing Range value instead of scaling a full painted fill into the remaining width; no new gameplay values, timing or polling. Align live action content to the six measured painted cells, use actual rose-hook and Ember Dew icons, existing equipped weapon icons, both object/anchor actions and the actual InputMap key labels. Keep the action strip informational (no accidental combat clicks). Dim the healing icon when charges are exhausted. Tooltip comparisons adapt their preview well and available height/width to window changes, preserving scrollable stats and existing pin behavior. Extend registered Gothic smoke with 101 clipped fill samples, range clamp and slot geometry assertions. No new art, save changes, combat bindings or palette changes. Godot parser/headless/F5 and visual/performance measurements pending.


### Consolidated palette workshop and HUD integration (source implementation; runtime review pending)
- Combine the two open main-targeted branches #184 and #185, retaining both source histories and all darkened raster/clip improvements. Use this combined branch instead of separately merging the overlapping UI proposals. Resolve duplicate smoke variable names and keep both sets of assertions.
- Expand the debug item laboratory with name/ID search (lightweight resource text in editor, filename fallback), one to eight copies, six independently selectable color families, presets and explicit subtle/special/Prismatic visual preview. Edit any selected backpack equipment without spawning it. Preview intensity changes presentation only, never genuine rarity, title, drop code, ownership or save fields. Test spawning still activates the unsaved session. Repeated spawn keeps workshop open and reports partial capacity. Lazily create the workshop on first use and share twelve tiny swatch resources across all six controls; cancel any cursor-held item before opening. Extend existing v303 tests for preview isolation and border renderer. Godot parser/headless and F5 visual, dialog and save lifecycle checks remain pending.


### Palette workshop before/after and session-local inventory transactions (source implementation; runtime review pending)
- Extend the existing main-targeted consolidated PR #186 rather than creating another overlapping branch. Show two isolated actual Collector Lens weapon models with their six color chips and existing palette border renderer, or real definition icons for nonweapons. Live controls refresh only after a changed selection, retain detached resources while the source appearance is unchanged, and do not rerender the original model when only the candidate palette changes. No continuous model animation clock; suspend/clear on close. Use detached script-property copies including separate mutable arrays/dictionaries, never mutate an owned item when opening or canceling the preview. The first spawn reproduces the displayed sample seed/UID and palette and is the selected/optionally equipped copy; subsequent copies have independent seeds; creating a sample alone does not activate the test session. Clamp workshop window and provide scrolling.
- Fix sandbox transaction rollback: explicit inventory transaction acknowledgement permits backpack rearrangement, stash/vault moves, flags and other existing transaction edits in the unsaved debug session, while save_game() still returns false and does not write. World/ground guards unchanged. No new save schema or authentic rarity. Extend existing v284 and v303 smoke fixtures for detached preview, sample reproduction, temporary grid/vault/flag changes and no-save semantics. Runtime Godot/F5, performance and real save file tests pending. No new painted character frames or texture assets.


### Bounded room prefetch and transition diagnostics (source implementation; runtime review pending)
- Extend the existing main-targeted consolidated PR #186. Keep the three-entry packed-room LRU and original scene ownership. At most one threaded PackedScene request, only for the nearest visible unlocked portal within 420 world units, checked four times per second. Each destination is attempted at most once per room visit, even if evicted, and completed prefetches are identified separately from visited cache hits. Drain outstanding requests during world teardown. No speculative requests in Low graphics mode; already-running requests are drained without adding speculative cache entries in Low or after leaving their source room. Completed requests are reused on entry; if the player enters while still loading, wait only for the selected destination, with existing synchronous fallback on failure. No pre-instantiation or background access to scene nodes. Preserve room IDs, loot, unlocks, saves and puzzle state.
- Log a bounded 12-entry in-memory debug timing history with room, load/cache/prefetch source, resource acquisition, scene instantiation and full transition duration. These measurements start at transition invocation, not application startup. No measured speedup claimed. Return explicit transition success and prevent shrine recovery from teleporting to a wrong room when loading fails. Extend registered v230 smoke for candidate selection, locked/current/cached/already-attempted exits, deterministic ties and LRU ordering. Godot parser/headless, actual cold/warm timing, memory and F5 testing pending. No new artwork or content in this pass.
### Painted UI alignment and live shortcut refinement (source implementation; runtime review pending)
- Keep the approved raster kit and palette effects. Clip the health/stamina fill's source and destination proportionally to the existing Range value instead of scaling a full painted fill into the remaining width; no new gameplay values, timing or polling. Align live action content to the six measured painted cells, use actual rose-hook and Ember Dew icons, existing equipped weapon icons, both object/anchor actions and the actual InputMap key labels. Keep the action strip informational (no accidental combat clicks). Dim the healing icon when charges are exhausted. Tooltip comparisons adapt their preview well and available height/width to window changes, preserving scrollable stats and existing pin behavior. Extend registered Gothic smoke with 101 clipped fill samples, range clamp and slot geometry assertions. No new art, save changes, combat bindings or palette changes. Godot parser/headless/F5 and visual/performance measurements pending.


### Moonthorn Vigil — optional woodland hunt (source implementation; runtime review pending)
- Add a voluntary three-wave encounter to the existing painted Moonthorn Woods clearing. Two room-local ritual seals, six editable spawn markers and an altar use the existing Sepulchre controller with an explicit optional woodland mode. The normal three depths, routes and progression flags remain intact. Three waves of 3/3/2 enemies: wraiths/mourner, hunter/occultist/mourner, then a 160 HP elite Thorn Sentinel and wraith. The sentinel uses the existing Graveguard art and new alternating locked cleave/158-unit jump-avoidable root pulse with a 1.30s pulse tell and 1.80s recovery; pulse cannot be parried, scenery blocks both strikes, ordinary hooks/stagger still apply. New silhouette/art is not claimed. A subtle thorn crown and distinct purple ground ring identify this variant. Graveguards use metal material metadata. No per-kill loot, new exclusive rarity, new room artwork or mandatory gates. One ordinary rare bow/spear/dagger base per completed run, selected by run seed, with retry if backpack full, using existing loot and persistence policy. Leave/re-enter to reset; existing normal loot unaffected. Extend registered v266 smoke for the woodland recipe, seals, marker count, pulse geometry and alternating warning state. Source comparison confirms all six existing portal records and original depth recipes unchanged; 72 marker-versus-rectangle clearance checks passed (40-unit padding, static authored room shapes only). Set spawned enemy positions before entering the scene tree so ready-time initialization uses the intended location. Real Godot headless/F5, movement, collision, economy/balance and reward testing remain pending. PR #187 is independent; reconcile only shared roadmap text if both merge.


### Moonthorn Vigil follow-up — Sentinel phase II and voluntary retreat (source implementation; runtime review pending)
- Extend open main-targeted PR #188 rather than duplicating its encounter. At half HP the optional Thorn Sentinel adds a third locked root-line attack (232 world units long, 34-unit half-width, 1.45-second warning), alternating cleave/pulse/line. Jump or move sideways; the line uses the same obstruction check and one damage resolution, with purely cosmetic stone eruptions. No new boss rig or painted frames; preserve 160 HP, 14 damage and existing recovery. Phase sampled at warning start, never retarget an active tell.
- Optional woodland altar supports deliberate two-interaction abandon within three seconds. Reset only encounter-local enemies and tagged hostile projectiles, retain awakened seals for retry, no refund or reward on abandon, preserve original underground descent and ordinary woodland enemies. Clear remaining tagged projectiles between vigil waves. No new save schema or exclusive loot. Extend v266 smoke for phase ordering, line boundaries and confirmation state. Godot parser/headless, collision, visual and F5 checks pending. PR #187 is independent except for roadmap append; retain both histories on integration.
### Grounded material combat feedback (source implementation; runtime review pending)
- Build on main after the consolidated palette workshop/UI/room prefetch integration. Preserve all existing damage, reach, poise, stamina, hit gates, animation durations, hitstop values and save/item identity. Main melee contact audio now selects the nearest confirmed enemy before applying the existing hit, uses its existing material tag and plays a single spatial foley cue rather than stacking a generic baked melee sample at the player. Keep confirmed riposte chime and separate world wood cue, no extra damage or resource gains. Distinguish heavy/light armor, masonry, unarmed, dagger and heavy polearm contact with original synthesized foley; slower blunt/polearm air sweeps. No prerecorded samples or new character art. A dust-only brace (no fragments, sparks or ring, including Low mode) at the feet of grounded heavy axe/maul/scythe/halberd strikes on confirmed contact; material sparks for metal/stone use existing capped emitter, no hitstop on wall-only misses. Presentation pitch variation no longer consumes global gameplay randomness. Existing action WAV respects sound level, including mute. Extend registered v194 audio and combat-foundation fixtures, fix stale audio test mix-rate expectation to current 32 kHz. Actual Godot parser/headless/F5 and auditory tuning remain required; no damage balance or new encounters claimed.


### The Four Vows — optional Colosseum endurance practice (source implementation; runtime review pending)
- Add a fifth editor-visible plaque to the existing Colosseum. Fight the four existing normal arena bosses in order (Iron Penitent, Bell Widow, Astral Inquisitor, Gravebound Executioner), one active boss at a time, with four-second intermissions and a safe start position at each round. No automatic health/stamina/dew refill or equipment change. Ordinary healing and recovery remain available. The existing duel action reset cancels pending attacks/hooks and resets short action cooldowns on repositioning. The return portal remains an unrestricted retreat. Ignore stale duplicate victory notifications. No new artwork, boss rig, room, damage rules or loot. Normal duels, Champion flags/rewards, return portal and existing saves remain unchanged.
- Optional practice only: no exclusive drops, persistent victory/relic/mastery flags, verified rankings or save records. Completion reports summed active combat time (excluding countdowns, intermissions and menu pauses); last completion time remains on the plaque only for the current room visit. Death or leaving the room ends the run. Extend registered v279 scene/layout and v281 practice progression tests; stub intentionally has no inventory/save API. Source verification and runtime status reported separately. Independent main-targeted PR from #187 and #188; roadmap append is the only expected overlap. Godot parser/headless, actual boss progression, UI layout and F5 playtest pending.


### Charcoal presentation menu and raster control states (source implementation; runtime review pending)
- The approved raster HUD/inventory is in main but the full UI redesign is not complete. The committed atlas remains a compact 320×384 derivative of the approved sheet. Keep all existing texture regions, colors on rare-item borders, and live meters/slots. Restore meaningful normal/hover/pressed/disabled charcoal control brightness using the requested background tint rather than ignoring it; make text-entry focus transparent and apply the shared raster theme to the debug palette dialog. No new pixels or full-resolution asset transfer in this pass.
- Replace the in-game Menu placeholder with a scrollable working presentation settings page, opened from the existing utility bar or Escape when no menu/cursor item is active. Seven controls reuse the actual graphics, atmosphere, grade, cloth, camera shake, impact sound and FPS systems, with current values displayed and a link to the controls guide. Retain the existing per-setting persistence semantics (atmosphere and grade config files, other settings session-only); no new collection save changes or gameplay settings. Keep the Codex, Effects and Reliquary content unchanged. Expand v232 theme and menu fixtures; remove a duplicated meter test block that redeclared a local name. Godot parser/headless and F5 visual, accessibility and layout tests remain pending. Full-resolution raster integration and a final all-screen visual consistency pass still required.


### Collection-safe acquisition and one-time reward claims (source implementation; runtime review pending)
- Prioritize the collector loop before new spectacle. Add a single inventory transaction for item + optional one-time claim flag + discovery journal; validate capacity and existing ownership, attempt the established atomic inventory save, then publish ownership signals only on success. A rejected write restores item count/grid/claim flag/journal and reports a retryable failure. Debug palette lab retains its existing in-memory-only commit policy. No changes to loot tables, item generation probabilities, actual seed identity, serialized schema, or protected collection contents.
- Route chests, weapon racks, authored collectibles, starter blade, luminous-lance trial, Colosseum victory relic and first Sepulchre reward through the shared claim API. Repeatable Vigil and normal loot use the same atomic acquisition path without a one-time flag. Rejected existing-instance pickups keep the exact world item. No automatic retry of direct enemy grants; floor persistence across room transitions and the separate manual-drop world file remain a future cross-file ownership migration, not claimed solved here. Other legacy one-off reward sites require a later audit.
- Extend registered v200 fixture with an in-memory save sink that captures attempted snapshots; test one-write claim, rollback including journal and signals, repeat rejection, exact floor-instance retry and save/reload identity. No writes to private player saves in this fixture. Actual Godot headless/F5 and failure injection against real files are still release gates. No new artwork or content claimed. Back up existing saves before integration testing.

- Follow-up in the same branch: rejected inventory saves now also restore the original index, grid position, equipment indices and socket state for destroy/drop/socket edits. Socketing consumes the component and saves the modified gear in a single inventory write. Surface failure toasts in the relevant UI; defer adding the manual-drop node to the scene until the inventory removal succeeds. This only addresses failed inventory writes, not the remaining two-file ground ownership crash window. Extend v200 with real full-grid occupancy and in-memory failed/successful removal and socket transactions. Route the remaining two local weapon trial claims in game.gd through the same API.


### Atomic manual ground ownership migration (source implementation; runtime review pending)
- Extend the open main-targeted PR #191. Move manual ground-drop records into the existing inventory JSON as optional ground_drops array; its presence marks migration even when empty. Backpack removal and ground record insertion, and the reverse pickup, each commit once. Failure restores original item/index/equipment or ground record before any ownership signal. World scenes display records but do not write a second file. Ground pickups resolve the authoritative record by room and ID. Ordinary monster drops still expire on room reset as before.
- Import the old ground JSON once before startup grants or grid migration writes. Leave the legacy ground file untouched and back up the pre-migration inventory via existing backup mechanism. Reject malformed records/duplicate IDs or suspicious matching valid appearance/birth UIDs during legacy import rather than guess ownership; this is a conservative recovery stop, not global identity proof. Missing item resources remain in the saved records. Save failure blocks further writes during migration. No old item rolls are regenerated by migration. Downgrading to a build unaware of ground_drops after migration is unsafe; restore a matching pre-migration inventory and legacy ground backup together instead. Existing legacy crashes without identifying UIDs may be ambiguous and are not automatically repaired. Actual runtime, crash/reload and real-file migration tests remain required before release.

- Added v200 in-memory fixtures for failed and successful drops/pickups, reload between operations, stale or wrong-room pickup, preservation of socketed/favorited identity, empty migration marker, malformed/duplicate legacy records, ambiguous UIDs and missing item resources. Backup name for the combined migration is .pre-ground.bak (with numeric suffix if needed); avoid a redundant second grid-migration write. These are authored engine regressions, not executed results.


### Owner-approved living prestige frames and collector readability (source implementation; runtime review pending)
- Replace v303 rectangular line/dot overlay with a GPU CanvasItem material on the actual existing painted PanelContainer nine-slice. The material lights the raster relief within the stylebox's own margins, preserves alpha and untouched interior, and takes all six colors from glow_gradient_colors(), exactly the visible palette. 30-second continuous cycle at render cadence, two restrained traveling glints, stronger genuine Prismatic than ordinary special; tier-zero normal items retain unmodified frame, explicit debug subtle preview is static. No particles, 30 Hz redraw loop, screen read, separate procedural rectangle, new texture pixels, text tint or item data change. Keep per-frame work on the visible panel only, detach material on hide, retain original material and independent comparison palettes. Apply the same existing shader binding to Collector's Lens and before/after palette workshop, not animated backpack cells. No new rarity grants or saved effects. Actual raster edge quality and shader compilation still need Godot F5.
- Improve collector readability: label bow/crossbow and other actual weapon families rather than internal sword slot key; increase the cached one-shot tooltip weapon viewport from 168×112 to 252×168 with proportional framing and modest larger presentation. For genuine special ground loot, use the actual rolled palette colors and name rather than generic legacy effect colors (only existing displayed motifs; no added damage or drops). Keep stats, seed identity and loot probability unchanged. Extend registered v303 smoke for panel attachment, exact colors, quality ordering, comparison isolation, hide/reopen, debug and Lens lifecycle. Source-only checks, no claim of runtime visuals. Main-targeted independent PR; #192 remains separate draft with binary artwork requirements.


### Godlike Prismatic cosmetics, nonmodal equipment walking and action HUD (source implementation; runtime review pending)
- Extend open #193 rather than competing with its painted frame changes. Owner requested no weak glow rolls: shared weapon effect scale resolves positive glow to 70%, zero remains zero; legacy 1–6 override values remain serialized exactly as before but resolve to 7 for rendering and selector display. Natural scythe retains old zero/nonzero ticket except genuine Prismatic receives Godlike aura; explicit Off and global FX preference remain available. Natural/Off/70% choices only, no stat/quality/UID changes. Existing Prismatic uses highest appearance material/particle tier (6, Godlike); debug tier 2 remains preview-only. Existing halo and companion roll eligibility retained, their equipped renderers now use the genuine six-color palette and highest tier rather than unrelated cosmetic colors. Existing rarity odds, seeds and familiar drop lane unchanged; no forced upgrade of ordinary legacy items. 
- Walking with equipment window open uses normal eight-direction physics, recovery and terrain; suppress newly initiated combat, interaction, hook and consumable actions while browsing, retain hard locks for cursor-held items, modal UI and debug lab. Finish previously committed actions using existing state machines. Face movement rather than UI cursor. Move character stats into a separate left-side button/window with compact fallback and scrollable equipment bonuses; collapse FX/skin/facing controls under Appearance instead of cluttering the main panel. Preserve settings and item operations. Rebuild center strip using individually framed existing raster slots, larger cropped actual item icons, backpack/unarmed icons and automatic seventh weapon-technique slot showing the real granted skill and Shift+heavy key; no new attack input, no new painted texture pixels. Responsive width. Existing main atlas still low resolution: genuine higher-resolution artwork remains pending. Extend registered v211/v216/v232/v303 tests for effective glow, top tier, accessory eligibility and layout. Actual Godot parser, shader, UI and movement F5 tests pending; no runtime claim.

- Follow-up to PR #193: the approved 256×256 carved slot raster is committed (not an external overlay); the technique cell is wider. Equipment walking keeps the world and challenge timers live, with modal/typing/drag restrictions intact. Halos have a repeatable ordinary-drop lane (1/113 of eligible remaining seeds); halo and familiar regressions use genuine matching-color roll seeds. No change to special-effect quality eligibility or stat rolls. Engine verification remains outstanding.
### Drowned Rose Reliquary — first original exploration slice (source implementation, artwork overlay required)
- Add a new editor-owned room below the Memorial Gallery, with reciprocal entrance/return markers, 3344×1882 logical painted background, traced 38-vertex floor perimeter, flooded edges, an accessible nave and a gated east chapel. Original generated painting is native 1672×941; the logical texture is 2× Lanczos resampled, not a claim of native 4K. Artwork is supplied separately because the current connector cannot transfer the large binary. Expected path: GhostGirl2/assets/world/drowned_rose_reliquary.webp; SHA256 53fa074d6d01df42828ba4ae7996f2527b12e77db3e7e4f2ef6b3ce11e0bca5c. No fake reused room; missing asset hides entrance and invalid dimensions reject transition before destroying current room. Commit artwork on this PR before merge. This is the first slice, not a finished region.
- Two individually persistent rose-hook seals open a physical chapel gate (either order, no timed combat requirement), each using an atomic flag-only inventory edit with rollback. Ordinary western offering and a one-time rare Vesper Rapier chest use the existing collection-safe claim path. Two existing weaker wraiths populate the nave. No newly authored enemy/boss art, boss, new item base or exclusive rare drop probability; reused spectral gate/chest presentation. Existing crypt beam and gallery route remain unchanged. No new save schema or item identity mutation. Hollow collision outlines appear as outlines rather than filled bounding boxes in the minimap. Register focused scene/flag/rollback/reload/one-time reward smoke fixture. Godot headless, walkable boundary and hook-line-of-sight F5 review, original artwork installation and visual polish remain release gates. Do not claim a complete playable release before these are verified.


### Drowned Rose atmospheric art and soundscape (source implementation, asset overlay required)
- Extend draft PR #192 on its existing main-targeted branch. Eight-direction top-down only; no side-scrolling geometry or character redesign. Add original transparent painted wrought-iron/rose gate (1060×354 raster, displayed 530×177 logical units) with bottom at collision strip; it follows the existing gate state and is hidden when open. Require both original environment and gate artwork before entering; reject invalid dimensions before room replacement. Keep previous room and original save state safe. Add two moonlit and two warm lighting markers to the existing pooled-light system, two existing animated water ripples outside the walkable area, and a distinct cool mist profile with 250-unit near-player clearing. No extra physics or collision changes.
- Original synthesized 24-second stereo Ogg loops for crypt, woodland, haven, ritual, flooded rooms and local drips, rendered offline, not field recordings. Room-owned soundscape plays at most one base loop and one positional water loop, fades in/changes gain smoothly, frees with room; no runtime waveform synthesis, gameplay RNG or new item fields. Missing audio resources degrade to silence. New independently persisted ambient sound Off/50%/100% setting, separate from impact sounds and visual fog, preserves both values in existing atmosphere config. No automatic CI or Godot runtime claim. Expanded existing v278 and v232 fixtures plus gate visibility assertions. Source and asset checks only; actual audio balance, seam quality, Godot imports, F5 visuals and interaction remain review gates. Both large binary artwork and audio supplied in combined atmosphere overlay, not yet committed. Static art preview uses the actual environment and gate asset with approximate light pools; not a runtime screenshot.


### Living painted environment — direct water deformation (source implementation; runtime review pending)
- Owner requested actual animated painting rather than conspicuous effects laid over static room art. Drowned Rose now uses a CanvasItem shader on its existing PaintedRoom Sprite2D: the original water and its painted reflections are directly resampled by two continuous flow waves. A source-controlled SVG mask traced against the approved painting isolates the flooded western and eastern pools, not the movement polygon. No new overlay water sprite, no screen-read texture, no extra viewport or physics changes. Remove both prior standalone ripple overlays in this room. Keep dry stone, paths, gate art, character and existing light/fog ownership unchanged. Atmosphere Off detaches material; Low uses restrained motion amplitude. Source-only texture mask is committed; existing binary painting and gate still require the previously supplied overlay.
- Cloud movement, cloth and foliage should use separated original painted layers with appropriate occlusion and independent pivots/mesh deformation, rather than distort architecture or simulate everything with particles. No newly animated clocks, cloud art, flying debris or cloth claimed in this pass. Expand existing reliquary smoke for authored mask samples, no old overlay nodes, profile strength and shader binding. Godot shader compile, import, rendering, real F5 and visual edge review remain release gates. Offline pixel-deformation preview is not an engine screenshot.


### Inspector palette workshop and physical ranged recovery (source implementation; runtime review pending)
- Build on the verified #193 integration in main. Move temporary palette reroll, six-blue/three-plus-three presets and custom palette lab into Collector's Lens; retain genuine favorite controls and debug spawn in backpack. Use exact owned instances (backpack or vault), retain debug-only guard, clear restores original. Temporary positive effect preview illuminates all weapon families through the shared 70% rendering policy even when the genuine item has no effect; saved choices, stats, quality, cosmetic identity and genuine rarity remain unchanged. Manual glow selector available for all weapon families. Keep global illumination off available. Fix independent random glow strength multiplier; retain existing local motion and physical paths. 
- Embedded arrows and bolts now anchor at actual world contact point, rotate positive local X toward flight, draw tapered tip into surface and fletching back toward shooter, and follow moving/rotating cover. Visual only, no collider or damage changes. Shared shot cooldown: bow minimum 0.42 seconds from release, crossbow existing 0.76/1.02s reload plus 0.14s settle, preserve existing animations, stamina, damage, ranged specials and volley count. Guard ground/air entry points before stamina expenditure, preserve cooldown through hurt/weapon swap. Display remaining time in existing action bar. Add regressions for glow across weapon styles, deterministic cooldown arithmetic and eight-direction embedded geometry. Actual engine parser/headless and F5 visual/playtesting outstanding.


### Fixed elemental unique bows — Winter's Bite (source implementation; runtime review pending)
- Add three collectible base resources and original small vector inventory icons: Winterthorn Bow (unique Winter's Bite, flavour: Cold as a Woman's Heart), Cinder Yew Bow (The Widow's Pyre), and Dawnlace Bow (Saint's Last Light). They enter a new deterministic sublane of ordinary bow drops; existing bow/crossbow class odds and quality generator are unchanged, some ordinary bow base selections intentionally change for future finds. Existing saved items, seeds, affixes, sockets, paths and unique names unchanged. New models currently reuse existing bow animation/geometry; bespoke painted weapon sprites are not included.
- The unique quality of each new base grants an intrinsic Cold/Fire/Light element and +20% respective elemental damage on the ordinary physical-arrow hit, before volley splitting. Cold chills for 1.8s at 0.68 speed factor subject to existing enemy resistance and freezes water/objects. Fire ignites existing burnable objects and applies nonstacking 10% shot damage in two 1s ticks to wraiths, hunters, Moor creatures and awakened Warden (half on elite hunters/boss); ticks use the existing death/loot paths without extra hit reaction, poise or hitstun. Light reveals secrets and adds +25% projectile poise. No general elemental resistance/damage-channel system yet; bonus is combined into the existing single HP hit. Values provisional. Fire transfer cannot replace a fixed element; other bows retain legacy imprint and fire-transfer behavior. Direct frost collision with the authored ice bridge blocker can trigger freezing even before the center-radius is reached. Returning/secondary projectiles retain existing puzzle restrictions; no decorative extra hits. No save schema additions; the fixed trait derives from the existing definition ID and genuine unique quality, not cosmetic seed/debug overrides.
- Shared tooltip shows the intrinsic element, damage bonus and utility; new unique flavour visible by default. Extend registered v250 smoke with names, save roundtrip, rerolls, ordinary quality gating, cold/light/fire callbacks, bridge blocker, damage/poise budget and nonstacking burn timing. Actual Godot parser, combat, loot, collision, visual and F5 testing remain pending. This main-targeted PR is independent of performance #228 and hover #229; reconcile overlapping roadmap text during merge. Later: authored melee/wand elemental uniques, poison/bleed/shock and explicit resistance/status presentation, without making rare collectibles mandatory progression keys.

- Light feedback follow-up: Saint's Last Light triggers a single reusable pale-gold edge vignette on confirmed enemy contact or accepted light puzzle interaction. Smooth 0.15s rise and 0.90s total duration, maximum 18% opacity with a 1.15s global retrigger cooldown, scaled by the existing FX intensity and disabled at Off. Center and HUD remain clear; no screen copy, blur, texture sampling or persistent active overlay. Room binding clears the effect. No additional damage, status or save fields. Other elemental expansion deferred at owner's request. Added lifecycle/opacity assertions; Godot shader and live visual checks remain pending.

- Owner correction supersedes the earlier Light vignette concept: Light blinds supported enemies for 2 simulation seconds, clears active targeting/windup and prevents pursuit or attacks while blinded. They wander slowly without tracking the player, with a small gold blindness marker. No extra Light stagger bonus; +20% Light damage and secret reveal remain. A one-second post-blind recovery prevents indefinite blind-lock (provisional balance). The existing Warden line lance is the initial hostile Light source; only successful damaging hits trigger the player-only 2s ivory vignette (62% max opacity, central view and HUD clear, FX intensity respected). No overlay when firing or solving puzzles. Existing iframe/guard and room/death reset paths apply. No new save fields; parser and F5 testing still pending.

- Elemental wand follow-up: all five active wand bases now have fixed base-specific elements, at every quality: Ashbound Fire, Briar Cold, Censer and Fourth Bell Light, Vesperglass Cold. +15% damage on ordinary/charged wand projectile or beam, before existing authentic volley splitting; existing cosmetic palette and randomized motifs retained with an elemental-colored core. Reuse burn, chill and blindness callbacks on confirmed creature contact. No extra damage events, saved fields, cosmetic reroll effects, special wand spell changes or additional environmental puzzle activation routes. Existing wand innate powers retained. Existing wand damage intentionally increases; tuning and Godot runtime pending. Updated registered v250 smoke. Branch remains #230; reconcile with independent equipment-controls PR before mainline release.
### Inventory hover and relic-counter follow-up (source implementation; runtime review pending)
- Always render nonempty flavour descriptions in ordinary hover and Collector Lens, including non-unique items; Alt remains reserved for contextual/advanced details. Replace numeric socket markup with the existing painted empty and filled socket images. Floating cards retain their dedicated socket strip. Make decorative hover descendants mouse-transparent when unpinned; track the live hovered candidate while pinned and restore or dismiss on release. Reset grid hover on hide and rebind. Extend the existing compact tooltip smoke with socket, flavour and hover lifecycle assertions. Apply shared Gothic dialog theme and clarify relic counter price, balance and availability without changing purchase rules. No item or save schema changes; Godot parsing, headless tests, mouse interaction and F5 visual review remain pending. Broader merchant/dialogue presentation and detailed artwork remain open.
### Hollow Veil Moor — performance and unsafe woodland atmosphere (source implementation; runtime review pending)
- Owner reported 6 FPS. Extend main-targeted PR #228 (not stacked on #229): restore camera-aware enemy/decor culling and room-cache budget; cap ambient and contact lights, skip secondary air quads on Moor Balanced/Low, simplify the far mist, and disable the screen-copy grade on Moor Low. Keep all existing enemies, interactions, encounters, authored painting and saves. No measured FPS claim. Original native 512×512 periodic microrelief asset adds woodland material detail to the existing painting in a single shader pass, with cool shadow grading; the Low profile omits the detail sample. This is not a full native-resolution repaint. Add original committed 32-second woodland score and 28-second wind/rustle/creak ambience, respecting existing independent audio settings and preserving installed Ogg beds. Extend registered v230/v278 smoke suites. See `GhostGirl2/docs/moor_woodland_performance_and_art.md` for measured-playtest plan, asset specifications and native tiled art follow-up. Godot parser, listening, shader import, old-hardware profiling and F5 remain pending; manual CI policy retained.


### Equipment, controls and collector polish (source implementation; runtime review pending)
- Center square icon-only wells inside the existing eight equipment positions (80px eyes/dress, 100px other slots); remove Appearance toggle and hide its old controls without deleting saved skin/settings. Ctrl+left-click toggles backpack equip/unequip; Ctrl+left-click equipped well unequips, ordinary click no longer unequips. Right-click still cancels cursor; regular left-click drag stays. Equip and unequip now commit before signals, restoring previous hand/slot on failed saves. All item flavour is visible in the shared Lens and hover markup without Alt; preserve existing stats, item IDs, sockets and rolls. Map button uses an original folded-map icon; larger portrait and meter reflow. T replaces Y for object throw; jump facing and sprite rotation locked from takeoff to landing, airborne melee uses committed facing. Ranged aim still uses existing ranged shot direction. Crates unchanged.
- Label the existing trinket key Headgear, charm key Ring / Charm; keep all persisted equipment keys and legacy halo resources. Remove charm-to-halo fallback; draw a tiny constant-glowing ring at measured wrist with intermittent seeded glint, legacy hand-node fallback where no pose guide exists. Smaller genuine and seeded headgear halos. Existing seeded rare dress effects become small glitter/shimmer patterns on original cloth (no tint), remove dress overhead halo. Seraph dedicated primary wrist/axis retained instead of generic two-hand refit; actual diagonal frame wrist used. This is a targeted source fix, intermittent visual repro not confirmed. Add subtle authored lore clues to four unique descriptions; no hidden quest or reward implemented yet. Registered smoke assertions cover square wells, default flavour and larger HUD. Engine parser/F5, exact ring/dress anchors and Seraph repro remain pending. Main-targeted branch based on latest #225 merge; #229/#230 remain unmerged, reconcile shared inventory/tooltip/player and roadmap edits. Elemental wand work remains dependent on #230.

- Integration: PRs #228, #229 and #230 verified present in main at 824dba6. PR #231 reconciled onto that mainline, retaining merged performance, socket, hover and elemental changes. Source review only; no mainline check runs were present at inspection, and Godot runtime remains unverified.

- Follow-up on reconciled #231: centralize the save-safe equipment toggle and apply it in both the ordinary backpack and town stash backpack. Shift-click is now the explicit quick-transfer shortcut in the stash; Ctrl-click in the stash itself asks to move the item into the backpack first, never bypasses ownership/space checks. Right-click cancel and normal placement unchanged. Update help text and registered v284 smoke for blocked-write rollback and session-local toggling. Update v234 bow-pool assertion for the ten reachable existing/new bow bases rather than its obsolete six-base assumption. No engine execution or paid CI dispatched; source-only.

- Add actual new Headgear base Quiet Orbit Halo (unique The Quiet Orbit), original vector inventory icon, existing seeded halo variants, same legacy trinket save key. Half of the existing 1/113 ordinary halo lane now selects this base; the other half retains Lunar Crescent Halo with its original wings key. No increased overall halo or rarity odds, no item migrations. Only genuine halo IDs draw a head halo; legacy trinkets retain stats and use small hand-jewelry fallback when no charm is worn. New Headgear halo takes visual precedence if an old wings halo is also equipped. New unique innate Unbroken Orbit, +8% wand spell power and +6% cast speed (provisional). Extend registered v234 and v250 assertions for real slot identity, both loot selections, save roundtrip and power coverage. Godot parser, import, headless and F5 still pending.

- Elemental wand environment follow-up (source implementation): ordinary and charged primary bolts/beams can now activate the existing Cold bridges/water, Fire kindling/flammables and Light secrets. Use one wall- and nearer-enemy-clipped sweep, nearest eligible target first, lateral solid-world visibility check for props, explicit direct ice-blocker handling, and one consumed shot on successful puzzle activation. No second enemy hit, no return/secondary projectile puzzle contacts; bow-only formation/jump targets remain bow-only. Existing callbacks and flags retained. Fire can ignite existing breakable cover on primary impact. Add nonmutating water-contact fraction and fix unordered near-bank selection in the common ice-strip callback. Update shared wand tooltips and existing v250 geometric/gating assertions. No item or save fields, special-spell changes, new puzzle rewards or rarity odds changes. PR #231 extended, still main-targeted. Godot physics/headless/F5 review remains outstanding.

- Add registered `elemental_spell_environment_smoke.gd` with real Godot fixtures for nearest-first/one accepted ignition, rejected already-lit target, lateral wall occlusion and reveal, direct bridge blocker, and first-water-bank geometry. Move wand launch initialization before add_child so existing launch lights receive actual position, color, charged state and form; primary/secondary damage multipliers and room tracking preserved. These fixtures are authored, not engine-executed. Manual CI policy unchanged.

- Ring follows actual diagonal, recovered cardinal melee and matching clean cardinal carry/jump/dodge source wrists, including neutral recovery, sprite offset and flips; unknown old poses retain hand-marker fallback, known occluded hands stay hidden. Dress overlay removes the redundant generic floating firefly cluster; saved seed chooses sparse pin glints, small cross-stars or a coordinated shimmer wave with a bounded 6/10-point budget and no dye. These are small approximate overlay anchors, not authored pixel-perfect fabric masks. Add ring-source/flip assertions to the registered Gothic smoke; Godot visuals and exact anchor review pending. No new cosmetic save fields.


### Chrome shafts and Blackwood atmosphere (source implementation; runtime review pending)
- Owner requests Chrome shaft/handle shine in addition to existing blade glow and stronger atmosphere; ARG deferred. Main baseline 8ada519 includes #231; independent main-targeted visual branch (merchant #232 remains separate). Add shared `chrome_shaft_patch` and `draw_chrome_shaft` using the existing 192×64 Chrome raster, same physical shaft cross section, narrow constant edge and traveling specular streak. Opaque material, not a second magical bloom, with leather wraps/collars still drawn over the reflection. Explicit phase passed through shared sword/dagger and forged scythe/polearm/halberd paths; integrate blunt/maul/flail and axe shafts. Ordinary materials, blade glows, real Chrome eligibility, birth chance, debug restrictions, stats/seed/save unchanged. Existing unsupported painted weapons and wands do not acquire a new genuine Chrome roll. Extend existing weapon render smoke with nonchrome/degenerate gates and fixed geometry/animated UV bounds.
- Hollow Veil Moor, Moonthorn Woods and Briar Hollow get restrained world-anchored broken moonlight/canopy shadow contrast inside the existing backdrop shader (no new draw layer, light, texture lookup or screen copy; Low and atmosphere Off skip the additional field). Preserve original artwork and the established Moor fog/light budgets. Slightly differentiate Moonthorn and Briar fog tint and drift. Add original synthesized 5-second 16 kHz/16-bit mono nonlooping distant branch/wood creak WAV (160,044 bytes, peak 0.1905) and one room-owned spatial player in the three dark woods. First cue after 8–16 seconds, later 19–35 seconds apart, deterministic alternating directions around player, no combat/loot RNG, muted by ambience Off; existing regional score and bed unaffected. This is atmosphere polish, not a new high-resolution environment painting. No new encounter, ARG quest, room layout, combat or save fields. Add assertions to registered atmosphere smoke for cue asset, timing, position, mute policy and canopy budget. Godot unavailable in this session; shader, audio listening, actual performance and F5 checks pending. Native high-resolution tiled artwork remains open.
### Town merchant and resident UI refinement (source implementation; runtime review pending)

- UI-first follow-up: existing merchant dialog gets a scrollable content body while native purchase/leave controls remain separate; compact widths stack artwork and payment rows. Clamp preferred dialog dimensions to the available viewport within documented minimums, retain the exact daily offer and one-shot purchase path. Deliberate resident remarks receive the shared textured gothic plate, capped readable width and longer bounded reading time for long lines; keep them nonmodal and distinct from ambient chatter. No new stock, selling, dialogue choices, item rolls, quests, economy or save changes. Extend town market UI smoke for layout policy and unchanged purchase guards; actual Godot window/input/F5 testing remains pending.
- PR #231 verified merged into main at 8ada519 (wand environment module and equipment polish retained; no mainline checks present at inspection). Follow latest owner-approved UI-first order before new equipment, ARG expansion or artwork. New main-targeted town UI slice reuses existing engraved gothic material and actual base-item icon, family, lore, daily cost/balance and stock availability. No generated specimen, cosmetic seed or exact stats revealed before purchase. Retain the existing daily stock, independent Sable/Vesper claim keys, rare quality, cost, physical access and atomic inventory purchase path. Invalidate the offer on cancel/close, consume confirmation only once, retain native modal buttons and focus on Leave. Resident remarks use a small nonmodal speaker panel, separate from loot toast; fade after 4–8 seconds, clear on room transition or other UI opening. No new dialogue choices, quest flags, inventory or save fields. Correct two stale Y throw labels to T. Register town_market_ui_smoke once for affordability/sold states, base metadata, one-shot confirmation, remark prefix and lifetime. Godot import/headless/F5 and responsive actual window layout not verified here; manual CI policy retained.

### Atmosphere and quiet discoveries (owner-requested; source implementation)

- Atmosphere and curiosity update: three original 32-second mono 16 kHz felt-piano-style synthesized PCM compositions (Where Roses Sleep, A Light Between Trees, Unremembered Vows), composed as 8-bar minor-key melodies with quiet chord voicings and circular reverb tails. Existing town theme, music/ambience volume controls and persistent resume positions retained; new depths music category. Repaired duplicate conditional in merged room soundscape; sparse regional water/soft chime cues use bounded existing positional player. Twenty unmarked editor-owned quiet details across ten rooms including all seven merged expansion rooms; E selects normal targets first, nearby facing is forgiving, quiet fallback checks current-room membership and world-wall line of sight. Flowers, empty benches, shallow reflection basins, little bells, votives and books respond with small localized art, optional spatial sound and existing understated text. No loot, save writes, stat changes, player artwork changes, hidden mandatory gates or extra prompts. Original generated PCM and deterministic music renderer committed; not a sampled concert piano or finished painted prop art. Static clearance, binary signal/loop and reference checks passed; registered isolated fixture authored, Godot runtime and listening/visual acceptance pending.

### Weapon sweep and ground-loot art (source implementation; runtime review pending)

- Combat and ground-loot presentation: short measured weapon-motion ribbons on ordinary melee swings (including paired weapons and long polearms), excluding ranged and dedicated special effects; no hitbox or animation changes. Floor drops render their actual definition artwork, sized by weapon family, with restrained glints and no automatic floating names; Alt-hover is optional. Exact drop instance, rarity, claims and saves unchanged. Uses existing art and rendered pose guides, not newly painted frames. Registered smoke fixture; Godot visual/runtime acceptance pending.

### Equipment occupies its own slots (owner request)

- Equipped items occupy only equipment slots, never backpack cells. Canonical item identities and save indices remain intact; worn records use (-1,-1) and older worn-grid records restore off-grid. Ctrl-click equips/unequips, ordinary equipment click selects item details; swaps reuse vacated space or reject atomically when the old gear cannot fit. Sorting, stash, cursor, pickups and recovery respect the new occupancy contract. No changes to item rolls, slot rules or save filename. Engine smoke authored, runtime unverified; older builds may re-pack worn records on downgrade.

### Winter's Choir-inspired bow model overhaul (owner request)

- Legacy longbow model overhaul: use Winter's Choir (Frostveil Bow) as the established visual base. All longbows now use the same hand-anchored procedural forge renderer in gameplay and the Collector Lens, with refined interpolated recurve curves, individually authored proportions, laminated material and fine shoulder ornament for older bases. Frostveil, Mourning Yew and Vesper Recurve retain existing geometry. Existing bow palettes, string colors, glow modes, special effects, seeds, stats and gameplay rules remain; legacy atlases retained but inactive. Original inventory icons are unchanged. Registered geometry and renderer contract checks; live frame/art acceptance pending.


### Special enemy tactical footwork (source implementation; runtime pending)
- Owner-directed special-enemy mobility: role-specific bounded strafing, range management, alternate-side collision checks and ally lane yielding in existing pursuit. Retain normal attack opportunities, committed tells, recovery and status rules; ordinary mourner/warder unchanged. Eight role profiles, no new damage/loot/save changes. Existing Warden smoke extended; Godot import/F5 and tuning pending. This focused combat follow-up does not replace the owner-directed dungeon reconstruction priority. See `GhostGirl2/docs/SPECIAL_ENEMY_FOOTWORK.md`.
### Bound tools and catacomb readability (source implementation; runtime pending)
- Owner-directed PR #290: raise Ashen Catacombs ambient floor, widen carried lantern from 365 to 600 world-unit diameter (radius 300), reuse bounded shadowed light pool. Convert 21 existing flame anchors across five rooms into persistent lightable fixtures (five starter flames remain lit); unlit fixtures cannot illuminate or ignite arrows. Use existing nearby E interaction and atomic discovery flags. Dedicated Tools panel keeps both tools bound and shows live radius/reach/reel stats, three material-funded upgrade ranks and existing hook finish. Iron/ash costs are provisional; no collectible items consumed. Existing saves default to rank zero; no old item identity changes. Source review only; headless, F5, exact fixture reachability and visual balance pending. Independent main-targeted change; #289 remains unmerged and untouched.


### Special enemy tactical footwork (source implementation; runtime pending)
- Owner-directed special-enemy mobility: role-specific bounded strafing, range management, alternate-side collision checks and ally lane yielding in existing pursuit. Retain normal attack opportunities, committed tells, recovery and status rules; ordinary mourner/warder unchanged. Eight role profiles, no new damage/loot/save changes. Existing Warden smoke extended; Godot import/F5 and tuning pending. This focused combat follow-up does not replace the owner-directed dungeon reconstruction priority. See `GhostGirl2/docs/SPECIAL_ENEMY_FOOTWORK.md`.


### Integrated catacomb and special-enemy review build
- Consolidate source branches #289–292 into a single main-targeted review build. Preserve grounded audio/dodge, bound tools and fire lighting, reconstructed Entrance/Cistern, tactical footwork, and all roadmap decisions. Register both previously unregistered audio smoke scripts. No runtime certification until actual engine tests; no new content expansion. True overlapping traversal remains an acceptance gate, not a finished feature.

- Integrated review follow-up: corrected explicit footwork tangent convention, retained pike close retreat, added reconstructed-room real-physics enemy fixture and a standalone two-stratum stair/bridge collision lab with engine smoke. Lab uses real layer masks but is not yet attached to normal game; no engine executable available. Production height-aware combat and traversal remain pending, no new dungeon expansion. See `GhostGirl2/docs/INTEGRATED_CATACOMB_REVIEW.md`.

- Main advanced during integration: #289, #290 and #291 are confirmed merged into main. Integrate the remaining #292 movement and height pilot on the new main snapshot, preserving all three merged source trees. #292 remains open at verification.


### Compact bound equipment and admin overflow (owner correction; runtime pending)
- Free rank upgrades without iron/ash, inline permanent lantern opposite hook with separate bound frames, relocate wand without removing it, compact always-visible tool stats and larger 1.85 default preview. Admin debug spawns overflow onto actual room ground using session-only records and exact in-memory instances; preserve no-real-save guard. Existing ranks, item ownership, artisan recipes and unrelated UI intact. No refund of historical materials (no transaction receipts). Existing tests extended, engine/F5 pending. See `GhostGirl2/docs/BOUND_TOOLS_COMPACT_ADMIN_OVERFLOW.md`.
### Rose Hook audio refinement (owner correction; listening acceptance pending)
- Replace rejected harsh hook sounds with four original pre-rendered 32 kHz mono PCM cues: spring-driven mechanical launch, short metallic latch, quiet chain ratchet loop, and separate nonlooping retract/seat click, inspired by the mechanical character of Zelda's Hookshot without copying samples or melodies. Retain the cached sound mixer, pause/mute/cancel lifecycle, hook mechanics, item stats and saves. No changes to unrelated foley or music. Verified uploaded WAV headers, sample lengths, levels, zero endpoints and source routing; extended existing registered regression. Godot import and subjective listening are still pending. See `GhostGirl2/docs/ROSE_HOOK_AUDIO.md`.


### Ashen Catacombs — Funeral Stair reconstruction (source review, runtime pending)
- Rebuild the remaining three existing Ashen floors with individual geometry-aligned compositions, expanded burial halls, prison/service spaces and Sanctum arena/treasury. Preserve old cells/positions, item identities, existing gates and seeds. Add a persistent reciprocal Watch–Ossuary stair shortcut with real far-side release and both physical gates using one discovery flag. Six quiet discoveries, five individualized fog profiles, existing raster stone crop material on the backdrop pass (disabled on LOW/atmosphere Off), distinct local audio and final vigil silence. Original vector layout plus real raster surface material, not final painted backgrounds; no new dungeon count. Source topology checks and registered tests extended; runtime, texture/lighting/audio polish and true overlapping live traversal remain acceptance blockers. See `GhostGirl2/docs/ASHEN_CATACOMBS_FUNERAL_STAIR.md`.


## Paths of the Forgotten — progression and collector systems (review branch, 2026-12-04)

Source implementation adds contextual single hook slot, crossbow/hook impact foley revisions, repeatable bullseye practice with persistent best streak, bounded equipped-FX capture, left skill card with real stamina costs, modest level 1–30 progression and nine passive nodes, first equipped set thresholds, four authored encounters, and the original Mourning Crucible with one transactional gem recipe. See [delivery scope and acceptance gates](GhostGirl2/docs/PATHS_OF_THE_FORGOTTEN.md). New values are provisional balance choices, no old item rerolls or equip level gates. Runtime/headless, sound, visuals, actual save migration, and performance verification remain pending. Expand cube recipes, set families and enemy variety only after acceptance; no claim of finished release.


### Catacomb expansion consolidation and conductive water (integration branch)

- Consolidate the open Catacomb stack through #304 with the mainline snapshot containing #299. Preserve the Funeral Stair reconstruction, progression hooks and the gallery route, including both separately authored Entrance shortcuts. Keep the existing Watch encounters and give the added Kneeling Reliquary a separate encounter loot seed.
- Dawn’s Sorrow heavy electrocution hits can charge connected water, giving Ghost Girl and nearby enemies half a second before one bounded secondary hit. The feature uses authored water and ordinary damage paths with no item or save migration. See [Catacomb combat progress](GhostGirl2/docs/CATACOMB_COMBAT_EXPANSION.md).
- Targeted Godot checks exercised the normal gallery and Cistern interactions, enemy placements and animations, and Weeping Brook melee conductivity using isolated save directories. Interactive F5 and mainline CI after merge remain open.

- Sanctum now uses *The Last Vigil*, a 44 BPM reprise of the existing Ashen piano theme. The neighbouring rooms share their earlier loop and resume its saved-in-session position when the player returns. Godot score routing, looping and volume regressions passed. Listening in the live mix remains open.

- Environmental runoff now removes visible blood and trackable evidence in Hollow Veil Moor and the Weeping Cistern basin. A wet route can break a trail once runoff has had time to work. A corpse and suspicions already acquired survive. No save schema change. Rain is now learnable in Mysticism after Moonlight. One cast clears blood and wets the ground, and a nearby second cast creates temporary standing water using the existing water and frost rules. Godot validated learning, reload, stamina, cooldown, wall blocking, blood removal, freezing and expiration. Puddle reshaping and merging remain open.

### The Bell Crypt opening and ground presentation

- New saves begin in The Bell Crypt. Environmental clues lead to the Rose Hook, and a line-of-sight puzzle teaches the player to catch the counterweight ring from across the burial aisle. The optional upper gallery holds a patrolling Bell Keeper and a modest coffer. The southern passage leads directly to Lanternhaven. Existing saves keep their normal starting route.
- Ground weapons keep transparent held art or a detached model. A rectangular inventory card is rejected on the floor, with model fallback for existing legacy blades. The separate per-weapon held-art and animation finish pass remains open.
- Sixteen textured pines form denser stands around the Westwood Road. Trunks have localized collision off the main walking line. On alternating Westwood arrivals, three existing wraiths emerge from the flank routes instead of the center approach. Their loot seeds and rewards are preserved. Broader encounter variability remains open.

### Bell Crypt first impression

- A textured burial bier frames the waking position. Candles lead to the unsealed tomb, a brass chain traces the gate linkage, and cool light frames real stair treads at the exit. The guarded coffer uses authored material art. Rose Hook appears in the action strip after discovery, and the aiming hint requires a clear shot.
- *Under the Bell* is an original 46 BPM solo piano cue with 13 note attacks and a quiet opening. A single distant bell precedes it. The scene score switches to Lanternhaven on exit and follows the existing volume controls.


### Forged single-sword visual pass

- Vesper Arming Sword, Thornveil Sabre, Ossuary Falchion and Penitent Longsword now have separate blade widths and crossguard profiles. Ground drops, the inspection lens and held weapons use the same silhouette parameters. Existing material, seeded guard width variation, combat reach and wrist anchors are preserved. Godot geometry and animation smoke checks passed.

### Coffin awakening and sensory combat feedback

- A new profile wakes inside a closed coffin in Bell Crypt. The stone lid moves over a 2.45-second sequence, then grounded movement feels heavy until an outfit is equipped in the crypt. The burial coffer offers the existing Dusk Needle before the optional Bell Keeper. Grave Linen in the keeper’s coffer grants 8–10% movement speed. Existing saves preserve item identity and town start.
- Settings now include Low, Medium and High shadow quality. They cap fixed shadow-casting lights at one, three and eight, with hard, soft and softer filtering, subject to the room light budget. Bell Crypt walls, its gate and Westwood pine trunks cast shadows. Catacomb stealth still uses its existing logical exposure rules.
- Slightly closer default camera. Grounded distance drives quieter sneak steps and distinct stone, soil and shallow-water sounds. Fire, frost and light arrows/bolts have particle trails and confirmed contacts have material-specific bursts and original spatial sounds. Electrocution uses separate crackle and spark assets. No changes to damage, collision or drop odds from feedback.

### Physical events and transitions

- Heavy grounded enemies play positional footfalls after actual movement and give nearby players a small camera response. A sentry on the Ashen Entry gallery projects muffled footsteps and falling dust into the marked passage below. The foreground effects use the existing FX, impact-volume and shake settings.
- Ordinary portals fade out and in with eased timing around the room swap. The original room loader remains synchronous for scripted setup and recovery. Room transition validation covered duplicate requests, room-owned cleanup and the Bell Crypt exit.
- Rose Hook keeps its travel and reel speeds. A hard latch layers a short low strike beneath the existing click, scatters material debris, and moves the camera slightly according to distance.


### Directional stealth and surprise attacks (owner-requested; review branch)
- Shared central 100° and total 160° directional sight for Gothic Hunters and Rose Wraiths; peripheral range/acquisition reduced, no rear visual acquisition, walls and logical darkness retained. Quiet crouch movement cannot trigger the old rear proximity suspicion. Noise/evidence can prompt investigation, actual hit or vision alerts; existing authored ambush/arena activation preserved. Confirmed ordinary primary melee, arrow/bolt and wand contact is lethal before detection, with explicit elite/guardian/Warden/heavy/120+ maximum health immunity. No environmental, periodic or secondary damage execution; existing kill/loot/XP/save paths retained. Existing smoke extended, Godot/F5 pending. See `GhostGirl2/docs/DIRECTIONAL_STEALTH.md`.

- Follow-up to directional stealth: alerted enemy combat pressure uses a separate 265–390 unit/s role-based pursuit profile (standard hunter 285, quick wraith 320), faster lunges, shorter readable tells/recoveries, +50% ordinary contact damage and +35% Moor Warden damage. Unaware patrol pace unchanged. Extend directional sight/opening eligibility to moor creatures; arena summons stay aware. No save/loot changes. Regression assertions authored; runtime and balance verification pending.
### Bow foley restoration (owner correction; listening acceptance pending)
- The grounded foley dispatcher had shadowed the original bow nock, draw, normal/charged release and metallic-arrow contact renderers. Restore the exact previous renderer paths and the fully-drawn air layer from the pre-grounded-audio main snapshot. Only deliberate quick light shots use a new short dry snap; releasing a partial heavy draw retains its former normal release. Crossbow, hook, elemental contact FX/audio, melee, bow damage and recovery are unchanged. Existing arrow foley smoke extended for exact renderer routing, separate cue choice, PCM bounds and caching; Godot and in-game listening remain pending.

- Follow-up: also restore legacy wand cast/release/hit and dodge/evade/perfect dodge audio dispatch, including earlier normal dodge volume. Keep recent mechanical dodge behavior. Document CC0 game audio and recorded weapon library candidates; no third-party sample imported or auditioned. Tests authored, runtime/listening pending. See `GhostGirl2/docs/BOW_WAND_DODGE_AUDIO_RESTORE.md`.
### Paths and Mourning Crucible interface redesign (review branch, 2026-12-04)
- Owner-approved icon tree direction and classic 3×4 transmutation layout implemented in the existing Paths/Crucible window. Ten real skill nodes with prerequisite connections and rank confirmation; exact-item staging and local drag/click transfer from paginated eligible backpack gems. Existing skill points, recipe, ownership, protection and rollback contracts unchanged. No new save keys, arbitrary-item storage, mutually exclusive specialization or live inventory drag integration. Existing painted UI material and item art reused; reference concepts are not baked game screens. Registered smoke extended; Godot import, smoke execution, F5 interaction and visual polish pending. See `GhostGirl2/docs/PATHS_OF_THE_FORGOTTEN.md`.
