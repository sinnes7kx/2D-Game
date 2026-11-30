# Ghost Girl — Road to 4.0

**Owner-approved development direction · 2026-11-30**

This is the official forward-looking RPG expansion plan linked from the canonical [Master Development Roadmap](../../ROADMAP.md). It supplements, rather than replaces, the collection-first mission, prior milestones, item identity rules and release gates. Follow [AGENTS.md](../../AGENTS.md) and existing architecture documentation before implementation.

## Product direction and status

Make Ghost Girl a cohesive gothic action RPG with meaningful builds, satisfying animations, an inhabited world and approachable item hunting. Rare seeded item collecting, ownership, showcasing and future trustworthy trading remain the primary long-term loop. Character progression supports it rather than becoming an obligatory grind or substitute for exciting equipment. Optional high-skill combat and rankings remain a separate track.

The owner approved this roadmap's scope and direction. Version windows, level cap, talent names/numbers, individual weapon examples and reward rates are initial design proposals, not locked balance values or release deadlines. Unchecked work is a remaining requirement or review task, not a claim that nothing related exists. Audit active code before adding a new system; extend existing modules. Mark source-present, asset-pending, engine-verified and complete separately.

**Integration checkpoint:** v317–325 town source from [PR #205](https://github.com/sinnes7kx/2D-Game/pull/205) is now merged into main (verified 2026-11-30). It includes resident routines, ambient work, cats, hearth visits, a first daily merchant, chance conversations, gifts and fountain phenomena. Four painted v319 NPC PNGs need committing; actual Godot testing, transaction behavior and visual review remain unverified. Do not equate source presence with a playable release.

## 01 — Foundation and technical cleanup (P0)

- [ ] Commit pending painted NPC sprites and other required external raster/audio assets at correct paths; verify hashes, imports and availability.
- [ ] Resolve outstanding Godot parser, import, scene, shader and runtime issues; test the actual project instead of relying on source inspection.
- [ ] Audit obsolete files, duplicated scripts and legacy systems before safe cleanup. Refactor incrementally with reference checks.
- [ ] Preserve saves, collection vault, favorites, locks, item identities, cosmetics, affixes, sockets, durability, exhibition and existing progress.
- [ ] Verify room transitions, physical collision, player/NPC animation states, equipment and save migrations.
- [ ] Expand automated regression coverage, isolated fixtures, local headless smoke/preflight and F5 acceptance tests; follow existing manual CI budget policy.
- [ ] Keep integration branches based on current main; verify PR base, head, asset availability and merge status.

## 02 — Visual overhaul and real textures

- [ ] Replace simple drawn/geometry-only environmental textures with detailed original or appropriately licensed painted raster textures and sprites.
- [ ] Prioritize stone/cobblestone/floors, weathered timber, carved furniture, forged metal, architecture, doors, containers, workstations, foliage, wildlife, fire, water and weather.
- [ ] Add moss, cracks, surface wear, decals, believable depth, restrained shadows and lighting, separated animated water/foliage/cloud layers where appropriate.
- [ ] Replace remaining placeholder wildlife/NPC art with coherent original character artwork; avoid merely recoloring or mirroring existing rooms as new areas.
- [ ] Audit texture scale, alpha edges, filtering, lighting, y-sort, pivots, collision alignment and memory on older hardware.
- [ ] Preserve the approved Ghost Girl likeness and gothic painterly art direction.
- [ ] Preserve modular seeded equipment geometry, layer masks, color channels and cosmetic identity: apply real surface/material textures rather than flatten every seed into a single baked weapon. Shared gameplay and inspection renderers must agree.

## 03 — Animation expansion and refinement

- [ ] Alternate idles, smooth directional walk cycles, dedicated running, start/stop and turn transitions.
- [ ] Refine authored cardinal and diagonal poses with real directional body art; no fake rotated art represented as original.
- [ ] Multiple compatible attack animation alternatives per weapon family, with matching hand/wrist anchors, weapon visibility, FX and grounded movement.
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
- [ ] Make XP subtle and contextual, with optional quiet level-up animation/audio and character-sheet progress.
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
- [ ] Complete light/heavy attacks, alternate poses, dodge counters, range/recovery, telegraphs, sound and talent interactions; ensure true gameplay distinctions are intentional and balanced.
- [ ] Keep rare stat and cosmetic rolls independent. Cosmetic multi-projectile effects cannot create unintended extra damage; deliberate gameplay modifiers need explicit damage budgets and regression tests.
- [ ] Maintain approachable everyday PvE, with optional difficult encounters and fair competitive modes.

## 07 — Equipment, item levels, loot and crafting

- [ ] Remove visible **weapon level** from normal tooltips and equipment presentation. Use **item level (iLvl)** as the single advanced metadata concept, visible **only while holding ALT**.
- [ ] Audit current weapon-level and item-level fields and their consumers before changing any formulas or equip restrictions. Preserve existing stored fields as compatibility inputs where needed; migrate/derive without altering legacy item rolls, ownership, stats, requirements or identity unintentionally.
- [ ] Keep character level separate from item level. Review whether level restrictions serve the collector loop; any gameplay restriction changes require deliberate balance and migration tests.
- [ ] Normal tooltip: name, rarity, actual weapon class, damage/core stats, relevant affixes, sockets, visual swatches and necessary special effects. ALT: iLvl, detailed rolls, provenance and other existing advanced metadata. CTRL comparison remains on demand.
- [ ] Expand meaningful affix tiers and build-defining unique items, equipment sets/set bonuses, jewels, socketing, runewords and controlled crafting/reforging.
- [ ] Preserve independent cosmetic UID and roll identity, meaningful rare visual effects, reproducible looks and large appearance diversity; keep seed IDs and unnecessary palette/motif labels out of the default tooltip.
- [ ] Audit drop rates and scarcity, protected item operations and save integrity; never invent verified uniqueness. Preserve showcase, collection and future authoritative trade identity.
- [ ] Crafting and commerce must use atomic inventory transactions, transparent costs, confirmation for destructive operations and safe rollback. No forced reroll of a cherished item.

## 08 — Inventory and minimal UI

- [ ] Remove persistent clutter text such as **P - Inspect** (including equivalent typographic variants), without removing the inspect action, binding, accessibility or discovery via controls/help menu.
- [ ] Hide normal weapon-level labels and show item level only on ALT, including comparison and related equipment views; use consistent terminology.
- [ ] Move repetitive key instructions to the controls menu. Show prompts only near valid targets or when contextually needed.
- [ ] Keep ordinary tooltips compact, ALT advanced information and CTRL comparison; preserve collector-relevant rarity, swatches and inspect functionality.
- [ ] Subtle optional XP bar, contextual quest indicators, optional damage numbers, configurable HUD visibility, dedicated talent UI.
- [ ] Improve inventory sorting, searching/filtering, stash navigation, saved loadouts and merchant browsing/preview/selling.
- [ ] Improve controller and keyboard navigation, focus handling and responsive layout, using the existing raster UI theme and genuinely detailed textures.
- [ ] Regression-test input conflicts, modal locks, keyboard shortcuts, cursor-held items, long labels and small screens.

## 09 — Living world and NPCs

- [ ] Integrate and verify the existing town source and actual painted sprites, routines, chance encounters, hearth, cats, merchant and fountain effects.
- [ ] Dedicated work, social and gift animations; more random greetings, small talk, disputes, kindness, apologies and interactions with the environment.
- [ ] Friendships/rivalries, evolving relationships, resident reactions to adventures and player discoveries, dynamic schedules, visits and gathering events.
- [ ] Traveling merchants, visitors and adventurers, rare inventory, celebrations, supernatural phenomena and unexpected encounters that may unlock optional quests.
- [ ] More wildlife with believable movement and original art.
- [ ] Expand functional merchant stock, preview/sell, blacksmith crafting and other services. Keep prices and currency balance provisional until tested.
- [ ] Ambient events should happen without requiring player interaction; prevent repetitive spam, conflicts, blocking or mandatory dialogue. No simulated loot minting. Persist only state that needs to survive a return visit.

## 10 — Exploration, secrets and dungeons

- [ ] Larger interconnected and genuinely walkable areas with distinct original paintings, meaningful navigation and reciprocal room transitions.
- [ ] Hidden paths, destructible obstacles, rose-hook traversal and object pulling, environmental switches and persistent puzzles.
- [ ] Optional bosses, secret rooms, environmental storytelling, new enemy families, rare elites and reasons to revisit previous areas.
- [ ] Tie discoveries and treasures to exploration rather than mandatory high-skill checks; keep save-safe one-time reward claims and collision verification.

## 11 — Endgame, replayability and collection

- [ ] Higher-difficulty optional world variants, modified dungeons, rare boss encounters and boss-specific loot pools without excluding casual collectors from the core tradeable item hunt.
- [ ] Collection completion rewards, exceptionally rare cosmetic appearances, optional challenge arenas, endgame crafting materials and build experimentation.
- [ ] Talent/equipment loadouts and New Game Plus as design candidates; review reset boundaries so owned collections and provenance remain safe.
- [ ] Continue the existing master roadmap's showcase/exhibition, collection vault, social inspection, secure trading architecture and optional verified leaderboards. Do not imply current offline items or scores have global authority.

## 12 — Final polish and optimization

- [ ] Original area-specific music and ambient audio; distinct weapon sound, combat particles, physical impact, hitstop on confirmed hits and accessible effects settings.
- [ ] Texture streaming/cache/import optimization, bounded ambient work, reduced memory, lower-spec graphics profiles and performance budgets.
- [ ] Regression coverage, actual Godot headless and F5 tests, save/backup migration and failure-injection tests; verify supported low-spec hardware.
- [ ] Release only with required assets included and a cohesive, playable collector-focused RPG slice.

## Proposed release sequence (flexible planning windows)

| Target | Primary focus |
| --- | --- |
| v3.26–3.30 | Asset integration, reliability, UI clutter and ALT-only item-level cleanup |
| v3.31–3.40 | Real textures and animation refinement |
| v3.41–3.50 | XP and character leveling foundation |
| v3.51–3.65 | Talent trees and build diversity |
| v3.66–3.80 | Weapon families and combat |
| v3.81–3.90 | Equipment, loot and crafting |
| v3.91–3.99 | World events, exploration and endgame |
| **v4.0** | **Cohesive RPG release, subject to all release gates** |

Prioritize a small collection-safe playable vertical slice over expanding every subsystem at once. Immediate sprint: recover/integrate required assets and verify the existing branch, then remove UI clutter and consolidate item-level presentation; establish the XP data and save foundation once those blockers are resolved. Existing master-roadmap P0 gates take precedence over feature expansion. Scope, version windows and balance may be revised with owner approval; never treat unchecked items as shipped.
