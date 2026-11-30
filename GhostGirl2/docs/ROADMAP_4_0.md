# Ghost Girl — Road to 4.0

**Owner-approved development direction · 2026-11-30**

This is the official forward-looking RPG expansion plan linked from the canonical [Master Development Roadmap](../../ROADMAP.md). It supplements, rather than replaces, the collection-first mission, prior milestones, item identity rules and release gates. Follow [AGENTS.md](../../AGENTS.md) and existing architecture documentation before implementation.

## Product direction and status

Make Ghost Girl a cohesive gothic action RPG with meaningful builds, satisfying animations, an inhabited world and approachable item hunting. Rare seeded item collecting, ownership, showcasing and future trustworthy trading remain the primary long-term loop. Character progression supports it rather than becoming an obligatory grind or substitute for exciting equipment. Optional high-skill combat and rankings remain a separate track.

The owner approved this roadmap's scope and direction. Version windows, level cap, talent names/numbers, individual weapon examples and reward rates are initial design proposals, not locked balance values or release deadlines. Unchecked work is a remaining requirement or review task, not a claim that nothing related exists. Audit active code before adding a new system; extend existing modules. Mark source-present, asset-pending, engine-verified and complete separately.

**Integration checkpoint:** v317–325 town source from [PR #205](https://github.com/sinnes7kx/2D-Game/pull/205) is now merged into main (verified 2026-11-30). It includes resident routines, ambient work, cats, hearth visits, a first daily merchant, chance conversations, gifts and fountain phenomena. Four painted v319 NPC PNGs need committing; actual Godot testing, transaction behavior and visual review remain unverified. Do not equate source presence with a playable release.

## Immediate delivery order — owner revision

**Finish the existing UI first; then replace remaining flat environmental, HUD and item artwork with genuinely detailed textured raster assets; then expand walkable town-house interiors.** This is the latest owner-directed sequence, superseding the earlier texture-first ordering. Keep asset integration, save safety, import/runtime reliability and performance continuous; fix blocking failures immediately. Retain the merged town and twinblade work, but defer new combo prototypes, character sprites, XP and talent expansion until these visual/UI priorities are satisfied.

### Existing town milestone — retain and verify during foundation work

| Event | Status and remaining acceptance |
| --- | --- |
| NPC conversations and arguments | Source merged in #205; verify encounters and clean interruption |
| Gifts and acts of kindness | Source merged; existing handoff is cosmetic, not finished work animation |
| Curious animal behavior | Source merged; verify bounded detours, return and collision |
| Random supernatural phenomena | Source merged; verify fountain event and cleanup |
| Traveling merchants and strangers | Source and headless checks: Sable and Rook arrive, visit and depart. Sable has independent daily stock. F5 pending |
| NPC friendships and rivalries | Source and headless checks: completed ambient outcomes evolve visit-local bonds and unlock pair dialogue. F5 pending |
| Rare town celebrations | Source and headless checks: occasional First Lantern gathering with temporary hearth lighting. F5 pacing and art review pending |
| Unexpected encounters with quest potential | Source and headless checks: Rook offers an optional clue to an existing puzzle, recorded atomically. F5 pending |

- [ ] Finish the four open event categories in small, testable increments; exercise arrival/departure, repeat prevention, player interruption, room changes, and NPC path clearance.
- [ ] Preserve earlier four event categories and the existing merchant/collection safeguards; do not mark a feature finished from a source commit alone.
- [ ] Scale NPC art slightly smaller relative to Ghost Girl so the residents feel naturally proportioned to her. Verify feet anchors, y-sort, interactions and collision independently of visual scale; no arbitrary changes to player size.
- [ ] After UI completion, continue the real-texture replacement milestone. Prioritize visible Lanternhaven props, furnishings and placeholder artwork, followed by HUD/item textures and the town interior kit; deliver actual artwork in the repository.

The numbered domain sections below retain their established identifiers for cross-reference; the updated release table at the end controls implementation order.

## 01 — Foundation and technical cleanup (continuous P0 safeguards)

- **P0 Hollow Veil Moor FPS:** owner reports 6 FPS on Balanced, 403 draws, 1115 MiB texture memory. Source inspection finds 210 regular enemies plus boss and a missing scene attachment for the existing distance director. Restore room-owned director with camera/player hysteresis and only self-owned suspension/resume; exclude boss/summons, keep all enemy nodes/collisions, puzzle and save data. No speculative Moor preload or retained Moor cache; clear neighboring packed-room cache on entry. Balanced Moor uses one fog layer and at most two pooled ambient lights; Low one light, High original effects. FPS overlay adds active/asleep counts. Source checks/assertions only; measured FPS, frame time, texture residency and gameplay remain pending. Further atlas/texture compression or streaming is a separate task if needed; original art unchanged.

- [ ] Commit pending painted NPC sprites and other required external raster/audio assets at correct paths; verify hashes, imports and availability.
- [ ] Resolve outstanding Godot parser, import, scene, shader and runtime issues; test the actual project instead of relying on source inspection.
- [ ] Audit obsolete files, duplicated scripts and legacy systems before safe cleanup. Refactor incrementally with reference checks.
- [ ] Preserve saves, collection vault, favorites, locks, item identities, cosmetics, affixes, sockets, durability, exhibition and existing progress.
- [ ] Verify room transitions, physical collision, player/NPC animation states, equipment and save migrations.
- [ ] Expand automated regression coverage, isolated fixtures, local headless smoke/preflight and F5 acceptance tests; follow existing manual CI budget policy.
- [ ] Keep integration branches based on current main; verify PR base, head, asset availability and merge status.

## 02 — Visual overhaul and real textures (after UI completion)

- Owner art reference: use the detailed Lanternhaven amber streetlamp and dark gothic architecture/prop atlas as the visual quality and palette targets. Earlier bright pastel pink furniture/garden sheets are silhouette and prop-list references only, not the active palette. Prefer weathered dark wood, grey/violet stone, blackened iron, muted roses and selective warm candlelight. Do not equate programmatic shapes exported to PNG with finished painterly assets. Preserve existing approved art; replace remaining placeholders using genuinely detailed, original raster artwork with clean alpha, separated lighting where suitable, and measured anchors.
- [ ] Audit HUD frames, skill icons, resource jewels, slot art, item and ground-loot icons against the same material direction. Keep dynamic meters, text, seeded weapon geometry, palette masks, glows and interaction state live rather than baking those into static art.
- [ ] After UI and existing-world/HUD/item art, build a reusable indoor kit (stone and timber floors/walls, gothic doors/windows, hearths, shelves, beds, desks, chairs, tables, storage, rugs and lighting) and distinct genuinely walkable Lanternhaven houses: residential bedroom/parlor, study/shop and cellar as initial candidates. Each room has an original composition, reciprocal door transition, measured collision, y-sorted furniture/occlusion and safe exit. Reusable props are allowed; mirrored/recolored rooms masquerading as new art are not. First player-owned house direction: intimate, cozy gothic home with a warm stone fireplace and seating on the ground floor, personal bedroom/display nook upstairs, and a basement for ordinary storage and future treasure displays. Distinct floor compositions and reciprocal stairs; preserve the dark painterly atmosphere with warm hearthlight. No housing ownership, floor implementation or asset import claimed yet.

### Owner-directed single-page backpack
- Replace the paginated backpack with an 11×6 grid using quiet blackened bevel raster cells and an inset frame, larger 52px logical cells and compact weapon footprints. Remove the Inventory title and backpack page controls; preserve Vault, Sort, existing X close, item hover and actual spatial placement. Only the stash has pages.
- On the first disk load of an older save, move unequipped non-quest backpack items into the existing stash without deleting its original contents. Keep worn and quest items in backpack; retain unknown or unplaceable records in recovery, preserve rolled identity, and back up the pre-migration save before writing. Raise stash record capacity to 1024 while still requiring physical space. New saves mark layout version; normal reload does not empty backpack. Source implementation and regression assertions only; real Godot, backup/recovery, layout and large-collection performance review pending. Ordinary reload retains item order; storage transfer checks physical capacity as well as record capacity and restores positions on failed writes.

### Regional gothic art direction (owner requested)
- Keep Lanternhaven and the woods as the familiar, warm-amber and moonlit woodland baseline; beyond them, move toward distinct decaying gothic architecture, dark textured stone, muted floral motifs, worn iron and selective candlelight. Preserve Ghost Girl's exact appearance and each approved room's identity. Avoid mere recolors, mirrored backgrounds, flat placeholder geometry and combat-obscuring ornament.
- Initial source slice: the three Sepulchre arenas now have separately rendered raster backgrounds (Ossuary: worn burial nave and arched niches; Thorn Reliquary: diagonal tiles and rose mosaic; Crownless: large slate slabs and memorial compass). Original arena extents, collisions, portals, spawn wells and rituals are preserved. The old SVGs remain as references. This is a material and composition pass, not a finished hand-painted architectural rebuild; engine review pending.
- Moonwake Crypt: replace the complete geometry-drawn eastern armory with a separately authored textured 676×795 raster layer, retaining its original 1352×1590 rendered rectangle, seam, eight weapon setting rings and two distinct floor mosaics. Sanctum: replace the flat exhibition stand graphics with a pointed-arch black-marble tabernacle and aged bronze rose relief. Existing main room paintings, foreground canopies, collision, interactive objects, displayed models and captions remain untouched. Source integration only; Godot visual review pending.
- Crypt Gallery and Cloister: first localized raster prop pass adds aged bronze rose chimes and a moonstone seal while retaining both original room paintings, foregrounds, collision, relay sequence and activation. Two raster assets included, smoke assertions authored; Godot review pending. Further props remain open.
- Briar Hollow and Weeping Brook: localized material pass adds region-specific textured hook anchors, Briar's mossy resonant bellstone and closed/open rosewood coffers. Five PNGs committed; preserve original paintings, water traversal, interaction geometry, puzzle and reward identity. Source checks and authored smoke assertions only; actual runtime and visual review pending.
- Garden, Garden Arbor, Garden Bridge and Glasshouse: localized textured wrought-iron hook rosettes, three timed rose lanterns and three individually authored flower medallions. Five PNGs included, preserving original paintings, foregrounds, traversal and puzzle behavior. Static checks and authored smoke assertions only; runtime pending.
- Next: assess remaining environment objects and begin equipment material surfaces without altering seeded identity. Use original artwork and meaningful architectural landmarks, preserve approved moor artwork unless explicitly requested, and keep later zones visually distinct without disrupting traversal. See [regional art direction](regional_art_direction.md).

Local texture slices cover the hearth benches, Oath Tree, plaza cobbles and stone fire bowl. Existing collision, prop placement and animated flame are retained. [Asset and verification notes](lanternhaven_visits_and_textures.md)

- Local follow-up implements dark gothic workstation and building materials, a brighter working stash door, intermittent smithing audio, three additional melody notes, reduced preview build time, larger backpack art and click feedback, and subtle footprints on authored soft paths. [Verification and remaining review](town_and_inventory_followup.md)
- Westwood Road's six existing breakables use painted oak crate and iron-banded barrel sprites. Headless tests covered the existing collider and break behavior, and the rendered scene was inspected. [Asset and verification notes](town_and_inventory_followup.md)
- Source recovery: restore Lanternhaven's six historical containers omitted by the latest scene serialization, using the same installed oak and iron raster textures. Center both sprite types over their existing colliders. Preserve original anchors and gameplay; targeted smoke assertions expanded, runtime and NPC clearance review pending.

- Westwood Road now samples the existing painted dirt/road atlas along its original path, excluding background tree and lantern silhouettes. Material integration only; new forest and furniture artwork and runtime review remain open.
- Lanternhaven ledger desk and relic display now use two original offline-rendered 256×200 RGBA material-textured sprites, completing the four existing workstation raster references. Preserve original logical 128×100 footprint, scene anchors and work animation hooks. Source and asset checks only; in-engine visual comparison remains open.
- [ ] Replace simple drawn/geometry-only environmental textures and objects with actual detailed original or appropriately licensed textured raster artwork and sprites. Begin with Lanternhaven objects, terrain and props after finishing the town milestone; then extend to equipment materials and the rest of the world. Do not label procedural shading alone as a completed texture replacement.
- Shared ember rest shrines and Moonwake Frost Reliquary: two original procedural raster textures replace flat stone/iron and crystal body geometry. Animated flame, learned-state dimming, discovery IDs and checkpoint behavior preserved. Source integration and smoke assertions only; runtime pending.
- [ ] Prioritize stone/cobblestone/floors, weathered timber, carved furniture, forged metal, architecture, doors, containers, workstations, foliage, wildlife, fire, water and weather.
- [ ] Add moss, cracks, surface wear, decals, believable depth, restrained shadows and lighting, separated animated water/foliage/cloud layers where appropriate.
- [ ] Replace remaining placeholder wildlife/NPC art with coherent original character artwork; avoid merely recoloring or mirroring existing rooms as new areas.
- [ ] Audit texture scale, alpha edges, filtering, lighting, y-sort, pivots, collision alignment and memory on older hardware.
- [ ] Preserve the approved Ghost Girl likeness and gothic painterly art direction.
- First shared equipment material slice: four neutral procedural raster relief textures for brushed steel, Damascus steel, leather and wood; UV-mapped onto existing blade cross sections, grips, polearm hafts and forged bow limbs. Existing rolled palette, shape, grip details, surface mode and item identity retained; old modular weapons receive a subtle surface refinement, not a new roll or a separate weapon base. The same draw functions serve world and inspection. Source and geometry assertions only; real Godot rendering and performance review pending. Follow-up extends the same neutral raster material overlays to halberd/maul heads and hafts, crescent scythes, mace/morningstar/flail heads and grips, and five ironwood axe models. Object-local UVs retain all measured head/shaft/edge geometry and use existing material selection. New geometry assertions authored; actual Godot review pending. Accessory continuation: reuse neutral raster steel/leather on measured crown bands, rose horns and the existing bandit mask; preserve head attachment, original face/eye pixels, halo FX, item palette and legacy Rosewing Mantle. Existing equipment preview uses the same head layer. Dress/armor art deliberately deferred because baked body frames lack trustworthy fabric masks; do not infer them from hue or approximate geometry. Existing headgear smoke extended with ribbon geometry assertions; runtime pending. Baked equipment art, armor and other weapon-specific surfaces remain open.
- [ ] Preserve modular seeded equipment geometry, layer masks, color channels and cosmetic identity: apply real surface/material textures rather than flatten every seed into a single baked weapon. Shared gameplay and inspection renderers must agree.

## 03 — Animation expansion and refinement

- [ ] Alternate idles, smooth directional walk cycles, dedicated running, start/stop and turn transitions.
- [ ] Refine authored cardinal and diagonal poses with real directional body art; no fake rotated art represented as original. Fix diagonal attack poses specifically, and replace the old, inferior attack animations still selected in live gameplay with the approved fresher animation family (owner screenshots: image 1 preferred, image 2 legacy). Audit every weapon/action/direction selection and remove obsolete fallbacks only when their replacements are validated; preserve the approved likeness, attack timing, hit windows, wrist anchors and recovery.
- [ ] Multiple compatible attack animation alternatives per weapon family, with matching hand/wrist anchors, weapon visibility, FX and grounded movement.
- Owner-directed early combo prototype: twinblade Light ×2 → Heavy now uses two quick rotating cuts (34%, 48% of action time) and a final crosswise sweep (76%), reusing the existing heavy body sprite clip and measured wrist with a procedural weapon-axis motion. Three physical checks share the old 1.30 pre-finisher power/poise budget (0.40/0.40/0.50), retain the 1.25 combo multiplier, existing stamina cost, reach, LOS and once-per-action reward/wear guards; duration +10% for this finisher only. Normal twinblade heavy, unique skills and other weapon families unchanged. No new sprites; source assertions added, runtime animation alignment and combat testing pending. Additional weapon-family finishers should use compatible existing rig geometry before considering new art.
- [ ] Refine light/heavy attacks, combos, dodge/backstep, parry, confirmed riposte, jump takeoff/air/landing and spell-specific casts.
- [ ] Environmental interactions, sitting/resting, inspection, rose-hook traversal and work animations.
- [ ] NPC working, greeting, arguing, gifting, animal interaction; enemy alternate attacks, readable windup, stagger and death.
- [ ] Preserve approved silhouettes and atlas/frame conventions; verify eight-direction presentation and held-equipment alignment in engine.
- [ ] Choose visual variations within compatible action timings, collision and stamina contracts. Do not randomly alter damage or recovery as a side effect of appearance; cancel transitions cleanly.

## 04 — XP and character leveling

- [ ] Add dedicated character XP/level progression, separated from item generation and cosmetic RNG.
- [ ] Award XP for confirmed legitimate enemy defeat, bosses, quests and discoveries, using exactly-once grants for one-time events and safe deduplication for repeatable events.
- [ ] Draft an increasing XP curve; initial proposal: maximum level 50, modest health/stamina/base-stat gains, milestone rewards and talent points from leveling. Balance in a small playable vertical slice before locking values.
- [ ] Prevent trivial enemy farming, duplicate kill callbacks and practice/debug grants from inflating real XP.
- [ ] Make XP subtle and contextual, with optional quiet level-up animation/audio and character-sheet progress. **Presentation foundation:** owner-supplied light pillar and original bell chord, debug-only preview and Low profile; wire to a confirmed durable character-level gain when progression exists. No XP or save changes yet; runtime review pending.
- [ ] Add save-compatible versioned progression data, explicit defaults for legacy saves, backups and atomic durable updates; never reroll or remove owned items during migration.
- [ ] Provide talent reset and future loadouts without resetting equipment or world progression.
- [ ] Keep ordinary equipment, collectible visuals and accessible farming available without mandatory level grinding or ranked participation. Competitive normalization must account for progression.

## 05 — Talent trees and build diversity

- [ ] Build a data-driven talent graph: stable IDs, prerequisites, point costs, allocation/refund validation, tier unlocks and meaningful tradeoffs; no client/UI-only bonuses.
- [ ] Add a clean dedicated talent-tree UI, tooltips, available points, planned selections, reset and eventually loadouts.
- [ ] Support flexible mixed builds rather than mandatory locked classes. Initial branch concepts:
  - **Bloodborne / Path of Crimson:** melee, heavy attacks, poise, critical strikes, lifesteal, parries and confirmed ripostes.
  - **Moonweaver:** elemental spells, damage, area coverage, projectile behavior and recovery.
  - **Nightstalker:** bows/crossbows, piercing, charged/aerial attacks and precision.
  - **Thornbinder:** rose-hook, stagger, control, entanglement and traversal.
  - **Soulkeeper:** spectral summons, companion enhancements and protection.
  - **Pale Guardian:** stamina efficiency, resistance, healing, defensive counters and mitigation.
- [ ] Integrate actual talent effects through shared combat/stat APIs; cap stacking, distinguish on-hit from cosmetic effects, balance hybrids and preserve equipment value.
- [ ] Test prerequisites, overspending, respec, saved allocations, legacy migration and competitive ruleset isolation.

## 06 — Weapon families and combat

- [ ] Audit existing families and animation coverage first; deepen existing classes rather than duplicate names/mechanics.
- [ ] Candidate expansions: greatswords, flails, warhammers, dual daggers, whips, chakrams, staves, spirit lanterns, grimoires and claws. Some families already exist in some form and need refinement, not reimplementation.
- [ ] Distinct combat identity: cleaves, guard breaking, stagger, fast precision, range/control, returning blades, channeling, summons or persistent curses as appropriate.
- [ ] Give every weapon base an innate critical-hit chance and attack speed, in the spirit of Path of Exile. Daggers start at **10% innate critical chance** as the owner-specified reference; other base rates, speed units and critical damage are to be balanced. Make rolled critical-chance modifiers scarce and conservative; avoid excessive stacking. Bind stats to the real attack cadence and confirmed hit resolution, with explicit per-action/projectile rules and reproducible tests. Do not silently reroll existing items or change them through cosmetic effects.
- [ ] Give different bases within the same weapon class genuinely distinct in-world silhouettes, materials and art (especially swords and daggers whose different inventory icons currently resolve to identical geometry). Ensure the equipment renderer, inspect preview, inventory and ground model represent the same base while retaining independent seeded customization.
- [ ] Add a shared status-effect system for both player and enemies: burning, chilled, frozen, electrocuted, poisoned and bleeding. Define application, duration, stacking/refresh, resistance/immunity, caps, damage attribution, readable effects, recovery and boss control limits. Some unique weapons can intentionally inflict bleeding or other thematic ailments. Use explicit on-hit events, not cosmetic particles; ensure periodic damage and repeat hits cannot duplicate kill XP/loot.
- [ ] Implement familiar-specific active/support skills through a shared bounded cooldown and targeting system: short buffs, limited healing and occasional area attacks are examples. Distinguish each familiar, prevent permanent uptime and duplicate grants, and avoid power creep or mandatory familiar selection.
- [ ] Complete light/heavy attacks, alternate poses, dodge counters, range/recovery, telegraphs, sound and talent interactions; ensure true gameplay distinctions are intentional and balanced.
- Chrome first source slice: exceptionally rare independent birth finish, nominal 1 in 10,000 eligible modular single swords, forge daggers, twinblades and dual blades, irrespective of quality. Separate saved boolean validated against a versioned identity ticket; missing key restores false even for winning legacy seeds. Shared blade-only silver reflection raster with bounded moving UVs; existing palette data, geometry, affixes, glow and stats retained, independent of Prismatic. Compact/Inspect label; genuine roll unaffected by test previews. Debug-only Chrome option added to the existing Collector Lens and legacy palette menus; clears with Clear preview, never serialized or counted as genuine Chrome. The five installed SVG rapier blades support a test-only finish within their actual blade outlines (including Nightglass); optional painted versions without masks remain unsupported. Genuine Chrome eligibility and odds unchanged. Smoke assertions added; runtime pending. Chrome continuation extends eligibility and shared animated reflection raster to modular halberds, warmauls, mace/morningstar/flail heads, modular scythes (excluding baked Seraph), and the five existing ironwood axe models. Same birth ticket and legacy-save rule, no retroactive rolls, wood and leather unchanged. Inspection animates the material even with glow disabled. Source-level save/UV assertions extended; Godot visual/runtime review, additional equipment and broader rarity balance remain open. No real scene reflection or verified runtime claimed.
- [ ] Keep rare stat and cosmetic rolls independent. Cosmetic multi-projectile effects cannot create unintended extra damage; deliberate gameplay modifiers need explicit damage budgets and regression tests.
- [ ] Maintain approachable everyday PvE, with optional difficult encounters and fair competitive modes.

## 07 — Equipment, item levels, loot and crafting

- [ ] Remove visible **weapon level** and **item level** from all current tooltips for now, per the latest owner instruction. Keep underlying metadata intact; the longer-term design is one **item level (iLvl)** field visible only while holding ALT, when its display is deliberately reintroduced. Never surface a second weapon-level label.
- [ ] Audit current weapon-level and item-level fields and their consumers before changing any formulas or equip restrictions. Preserve existing stored fields as compatibility inputs where needed; migrate/derive without altering legacy item rolls, ownership, stats, requirements or identity unintentionally.
- [ ] Keep character level separate from item level. Review whether level restrictions serve the collector loop; any gameplay restriction changes require deliberate balance and migration tests.
- [ ] Normal tooltip: name, rarity, damage/core stats, actual weapon class alongside damage (in place of Range), relevant affixes, sockets, visual swatches and necessary special effects. No Range or level text in the ordinary card. ALT: detailed rolls, provenance and palette hover information; iLvl remains hidden for now, then ALT-only if reintroduced. CTRL comparison remains on demand.
- [ ] Restrict new affix generation to compatible equipment families and mechanics: **wand spell power may roll only on wands**, never on swords, bows or other weapons. Audit every base stat and affix pool, retain truly universal modifiers where justified, prevent cross-mechanic clutter and keep critical rolls rare. Preserve all existing saved affixes; do not silently rewrite legacy items. Test new rolls across every family with fixed seeds, excluding debug-forced overrides from genuine loot.
- [ ] Expand meaningful affix tiers and build-defining unique items, equipment sets/set bonuses, jewels, socketing, runewords and controlled crafting/reforging.
- [ ] Preserve independent cosmetic UID and roll identity, meaningful rare visual effects, reproducible looks and large appearance diversity; keep seed IDs and unnecessary palette/motif labels out of the default tooltip.
- [ ] Audit drop rates and scarcity, protected item operations and save integrity; never invent verified uniqueness. Preserve showcase, collection and future authoritative trade identity.
- [ ] Replace colored ground-loot dots with recognizable, appropriately oriented item/weapon art lying on the ground (sword, dagger, bow, etc.). Hover reveals a concise Diablo II/PoE-style name and rarity label; full rolled mods become visible after pickup, not on the ground. Keep the actual generated instance authoritative and preserve seeded appearance, rarity, exact rolls, pickup/collision rules, capacity checks and ground ownership across failed saves. Reuse shared art/cached rendering and cap visible labels to avoid clutter and frame drops.
- [ ] Crafting and commerce must use atomic inventory transactions, transparent costs, confirmation for destructive operations and safe rollback. No forced reroll of a cherished item.

## 08 — Inventory and minimal UI

- Owner-directed UI cleanup: move admin tooling out of gameplay overlay into compact F10 debug-only window; reduce item-roller popup and previews. Remove Illumination and per-item glow-strength selectors; genuine seeded/purchased/debug effects resolve to 70%, obsolete save values retained but ignored. Retain bow body/projectile customization. Equipment FX slider removed; session default multiplier 1.0. Backpack grid retains 11×6 logical cells, now 64px pitch with visible gutters; equipment enlarged slots, cropped icons and preview spacing. Wide screens show side-by-side panels, compact screens use existing tabs to avoid shrinking both. Source implementation and updated smoke assertions; engine/runtime visual verification pending.
- Owner-directed skill bar: five equal compact cells, no light/heavy attack or backpack slot. Bold top number only: 1 equipped unique weapon skill, 2 hook pull, 3 hook traverse, 4 heal, 5 reserved. All icon art fills the inner slot with cropped transparent margins and preserved aspect ratio; bold numbers overlap the artwork on a foreground layer with dark outlines. No separate key row or action names. Dew charges stay outside the strip by health. Number input uses the existing unique skill/hold/release path, including full bow draw, channels, thrown weapons and Eclipse follow-up; no heavy fallback on an empty skill. Legacy Q/R/N and Shift+RMB remain aliases, ordinary attacks and B inventory unchanged. Authored layout/input assertions; Godot import/headless and F5 pending.

- [ ] Remove persistent clutter text such as **P - Inspect** and redundant **Alt + hover skill for details** (including equivalent typographic variants), without removing the inspect action, existing TAB/ALT behaviors, binding, accessibility or discovery via controls/help menu.
- Source implementation: shared item markup now suppresses level and Range labels in hover, inventory details, Collector Lens and comparison. Actual stored iLvl/reach remain unchanged. Other possible display consumers still need audit; runtime review pending.
- Source implementation: narrow hover width 284 (comparison 576), artwork up to 144 high with aspect-preserving model fit, 10px preview margins and cropped/padded genuine nonweapon icons. Existing adaptive screen fit, ALT pinning, CTRL comparison, six palette colors and socket rows retained. Shared details show actual weapon family beside damage, not Range. Remove repeated empty inventory instructions; retain controls/help and Inspect action. Existing compact tooltip smoke assertions updated; Godot import/headless/F5 and other tooltip consumers remain pending.
- Source implementation: compact hover uses an independent full-width 36 logical-pixel palette strip with 24-pixel-wide swatch targets and an inline serif hover caption. Genuine Prismatic items reveal Prismatic, other items show Palette, and a swatch cell reveals its exact RGB hex. No scrolling or hover-driven layout shift. Unique descriptions remain visible without ALT, using a serif italic face. Runtime review pending; separate expanded palette panel remains open.
- [ ] Retain the six bottom dots as the summary of the item's genuine six rolled palette colors. With ALT held, hovering the entire generously padded dot-row hitbox reveals the exact six colors in a compact read-only palette panel. Hover an individual swatch (large padded targets, no precision clicking) for accurate color-specific information. Use glorious Prismatic typography only for genuinely Prismatic items; ordinary palette panels and their borders stay understated. Make genuine Prismatic item frames shinier using the existing seeded palette: six white rolls must yield a predominantly brilliant white frame, not unrelated rainbow hues. Preserve all actual rarity, seed and item data; debug preview remains clearly distinguished. Panel closes/updates correctly when ALT is released, mouse leaves the relevant region, or item changes; moving from dots into popup must not flicker or dismiss it. Keep art readable and avoid screen-edge clipping.
- Equipment slot cleanup (source implemented): remove all persistent empty-slot labels in both scene defaults and runtime refresh; existing raster slot frames, disabled empty-slot state and contextual native hints retained. Occupied icons and custom item hover remain. Remove the redundant corner palette chip (a possible contributor to unwanted black squares); genuine Prismatic border and the six-color item tooltip remain unchanged. Actual black-square root cause and Godot visual review pending. Existing live-preview smoke assertions extended.
- [ ] Repair head accessory attachment on the approved body art: masks and other misaligned attachments must fit the actual face/head, following translation, scale, tilt and all directional frames. Keep the working halo intact; adjust horn alignment specifically for diagonals. Audit idle, movement, attack, jump, dodge and preview views, as well as saved equipment compatibility.
- [ ] Move repetitive key instructions to the controls menu. Show prompts only near valid targets or when contextually needed.
- Compact socket art: original two offline-rendered 64×64 RGBA bronze rosette textures, empty recessed seat and filled blue faceted stone, drawn at 23 logical pixels with linear filtering. Keep 27px pitch, 30px hover row, native hover names, and no new per-frame generation. Runtime visual review pending.
- Compact socket names (including special jewels) are hidden even with ALT held. A 30px-high full-width socket row exposes inserted names and empty counts through a small native hover tooltip while ALT pins the card. Preserve the socket-before-flavour order and full Inspect contents; no scrolling or layout expansion. Source implementation, F5 pending.
- [ ] Keep ordinary tooltips compact, ALT advanced information and CTRL comparison; preserve collector-relevant rarity, swatches and inspect functionality.
- [ ] Subtle optional XP bar, contextual quest indicators, optional damage numbers, configurable HUD visibility, dedicated talent UI.
- Collection vault source pass: use the existing raster theme, 64px list icons, larger 40px physical stash/backpack cells with 6px occupied-item gutters, 30px gap between the grids, and a selected-treasure gallery with cropped original base artwork, genuine six-color palette and quality-tinted frame. Visible counts describe filtered owned treasures only; add Chrome search/filter and labels alongside genuine effects. Preserve all grid footprints/positions, transfer gates, rollback, protection/favorites, exhibition and inspection. No new raster art or live rolled model in the gallery (full appearance remains in Inspect). Existing filter/layout smoke assertions updated; Godot visual/runtime review pending.
- [ ] Improve inventory sorting, searching/filtering, stash navigation, saved loadouts and merchant browsing/preview/selling.
- [ ] Improve controller and keyboard navigation, focus handling and responsive layout, using the existing raster UI theme and genuinely detailed textures.
- [ ] Regression-test input conflicts, modal locks, keyboard shortcuts, cursor-held items, long labels and small screens.

## 09 — Living world and NPCs

- [ ] Integrate and verify the existing town source and actual painted sprites, routines, chance encounters, hearth, cats, merchant and fountain effects.
- [ ] Dedicated work, social and gift animations; more random greetings, small talk, disputes, kindness, apologies and interactions with the environment.
- [ ] Friendships/rivalries, evolving relationships, resident reactions to adventures and player discoveries, dynamic schedules, visits and gathering events. Complete the four remaining screenshot milestone categories in the immediate delivery order above before the texture phase.
- [ ] Traveling merchants, visitors and adventurers, rare inventory, celebrations, supernatural phenomena and unexpected encounters that may unlock optional quests.
- [ ] More wildlife with believable movement and original art.
- [ ] Expand functional merchant stock, preview/sell, blacksmith crafting and other services. Keep prices and currency balance provisional until tested.
- [ ] Give town NPCs new textured, gothic dialogue windows for deliberate player interaction, distinct from unobtrusive overhead ambient chatter. Keep dialogue compact, contextual, optional and safe with input/modal handling.
- [ ] Start the player with one familiar (safe one-time starter grant for new and existing characters that need it; no duplicate or replacement of owned companions). Provide occasional relevant, clean minimal tips in that familiar's own readable color. Use context/cooldowns and dismiss/suppress repeated advice; no permanent clutter or modal interruption. Support gameplay skills through section 06.
- [ ] Ambient events should happen without requiring player interaction; prevent repetitive spam, conflicts, blocking or mandatory dialogue. No simulated loot minting. Persist only state that needs to survive a return visit.

## 10 — Exploration, secrets and dungeons

- [ ] Expand the world map with larger interconnected, genuinely walkable areas, distinct original paintings, meaningful navigation and reciprocal room transitions. Keep the gothic foundation, with a restrained surreal/psychedelic dark-fairytale atmosphere inspired by Alice: Madness Returns (original art and world design, not copied assets). Maintain coherent geography, discoverable routes and clear collision.
- [ ] Hidden paths, destructible obstacles, rose-hook traversal and object pulling, environmental switches and persistent puzzles.
- [ ] Optional bosses, secret rooms, environmental storytelling, new enemy families, rare elites and reasons to revisit previous areas.
- [ ] Make enemies smarter: readable positioning, attack selection, pursuit/disengagement, spacing, obstacle awareness and fair telegraphs. Build genuinely tactical boss fights with distinct patterns, counterplay, phase transitions, encounter-specific decisions and optional high-skill mechanics beyond attacking until health reaches zero. Preserve approachable routine farming and avoid unfair unavoidable attacks. Test phase thresholds, cleanup, status interactions and death/loot/XP exactly once.
- [ ] Tie discoveries and treasures to exploration rather than mandatory high-skill checks; keep save-safe one-time reward claims and collision verification.

## 11 — Endgame, replayability and collection

- [ ] Higher-difficulty optional world variants, modified dungeons, rare boss encounters and boss-specific loot pools without excluding casual collectors from the core tradeable item hunt.
- [ ] Collection completion rewards, exceptionally rare cosmetic appearances, optional challenge arenas, endgame crafting materials and build experimentation.
- [ ] Talent/equipment loadouts and New Game Plus as design candidates; review reset boundaries so owned collections and provenance remain safe.
- Latest owner decision: remove the standalone collection vault/showcase UI. Future player-owned houses become the personal item showcase, with furnishings/display placement and exact stored item identity; housing remains a later milestone after UI and art. Ordinary physical town stash remains storage only. Existing saved vault records, locks, favorites, unresolved records and exhibition assignments are preserved. Existing public displays allow inspection only, no new assignments through the retired vault. Source implementation removes inventory Vault button and remote HUD entry, keeps town grid access, and provides a withdrawal-only list for known unplaced records if necessary. No housing implemented yet. Godot verification pending.
- [ ] Continue social inspection, secure trading architecture and optional verified leaderboards without implying offline items or scores have global authority.

## 12 — Final polish and optimization

- [ ] Original area-specific music and ambient audio; more unique sound cues for weapons, enemies, actions, UI and world events. Add restrained per-enemy/cue pitch variation using a separate presentation RNG and bounded pitch range; preserve readable telegraphs, volume balance, independent settings and gameplay/loot RNG. Avoid stacking excessive simultaneous sounds; pool/reuse audio where appropriate.
- [ ] Refine combat particles, physical impact, hitstop on confirmed hits and accessible effects settings.
- [ ] Keep optimization continuous across all milestones, not just at release. Avoid unnecessarily long startup/room loading and frame drops. Profile loading, memory, frame-time spikes and FPS on representative low-spec hardware; use lazy loading/prewarming, shared textures and caches, bounded ambient work, pooled effects and suitable quality profiles. Set measurable budgets from real baselines, test regressions, and avoid claiming zero frame drops without evidence.
- [ ] Refine existing work continually: inspect actual gameplay and art, fix regressions, improve animation/UI/audio consistency and polish unfinished systems before declaring them complete.
- [ ] Regression coverage, actual Godot headless and F5 tests, save/backup migration and failure-injection tests; verify supported low-spec hardware.
- [ ] Release only with required assets included and a cohesive, playable collector-focused RPG slice.

## Proposed release sequence (flexible planning windows)

| Target | Primary focus |
| --- | --- |
| v3.26–3.30 | **Finish Lanternhaven events:** travelers/merchants, friendships/rivalries, rare celebrations, unexpected quest-potential encounters; refine NPC scale |
| v3.31–3.40 | Existing environmental/material texture work: source advanced; resume remaining artwork after UI completion |
| v3.41–3.45 | **Immediate: finish UI** — tooltip, empty slots, palette hover, stash/merchant/dialogue, responsive layout and HUD consistency. Continuous asset/import/save verification. Then detailed environmental/HUD/item textures and walkable town interiors before new progression work |
| v3.46–3.50 | Animation refinement: replace legacy attacks, fix diagonal actions and head attachments, add alternative poses |
| v3.51–3.60 | Character XP/leveling foundation, save-safe progression and subtle presentation |
| v3.61–3.70 | Talent trees, diverse builds, starter familiar, unique familiar support skills and occasional minimal tips |
| v3.71–3.80 | Weapon classes and distinct base artwork; innate critical chance/attack speed, restricted affix pools and shared status effects |
| v3.81–3.85 | Equipment, recognizable ground-loot art and rarity hover, loot, crafting and collection refinement |
| v3.86–3.90 | Smarter enemy AI, tactical bosses, phase transitions and optional challenge encounters |
| v3.91–3.95 | Expanded gothic/surreal world map, exploration, events, secrets and endgame |
| v3.96–3.99 | More original sound variety, performance profiling, refinement and full release acceptance |
| **v4.0** | **Cohesive RPG release, subject to all release gates** |

The version ranges are flexible planning windows, not a feature count, fixed deadline or promise. Prioritize a small collection-safe playable vertical slice. Immediate order: finish UI, then continue genuinely detailed environmental/HUD/item artwork, then add walkable town interiors. Defer further combo and new character-sprite work, XP and talent systems until these priorities are met. No visual expansion bypasses P0 save/import/runtime blockers. Performance and refinement run throughout. The latest owner instruction hides iLvl for now, preserving its future ALT-only design. Maintain existing master-roadmap safeguards; never treat unchecked items as shipped.

Single-page follow-up: town stash has a direct page picker, Ctrl-click fallback to another fitting page, and Store all for unequipped non-quest items (one atomic save, rollback on failure, no destruction). Backpack sort also rolls back on failed writes. Added synthetic regression assertions; engine execution remains pending.
