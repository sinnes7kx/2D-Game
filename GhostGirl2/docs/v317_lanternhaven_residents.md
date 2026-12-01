# v3.17 — The residents of Lanternhaven

Four original, individually drawn SVG character sprites (128 × 144, transparent, not recolors of Ghost Girl) and editor-placed NPCs:
- Mirelle, stash keeper — stash courtyard.
- Edrin, blacksmith — workshop approach.
- Yselle, fletcher — near the archery range.
- Vesper, relic merchant — market courtyard.

Approach and face a resident, then press E. Two short contextual remarks cycle through the existing notification HUD. No modal dialogue, quests, commerce, crafting, or item grants are added. Roles are future service hooks, not functional shops. No saved state, loot tables, combat, player sprites or town music changes. The first-pass vector art is front-facing with a subtle idle breath, not a painted directional sprite sheet. All four NPCs have small world-layer feet collisions and are y-sorted with the town's other actors.

## Local validation
- Run `bash GhostGirl2/tools/run_smoke_suite.sh preflight`.
- Import in the existing Godot editor and run `godot --headless --path GhostGirl2 --script res://tests/v317_town_residents_smoke.gd`.
- In F5, enter Lanternhaven from Moonwake Crypt or Sanctum; inspect sprite scale, silhouettes, foot sorting, collision, E prompts and alternating remarks. Leave and re-enter; verify no duplicate NPCs. Confirm stash, archery, shrine, portals and town music still work.

Godot runtime, in-game appearance and interactions require local verification; no CI workflow requested.

## v3.18 — Living residents

The four front sprites remain unchanged. Eight additional side/back SVG poses give the residents cardinal facing (left mirrors right). Each has a small three-stop local route with distinct speed, dwell and initial delay, editor-authored as offsets from home. Motion is physics-swept with world, player and movable-object collisions; blocked steps wait and retry. Residents stop within 125 units of Ghost Girl, resume beyond 155, and pause for four seconds after an interaction. Directional textures and subtle procedural body sway are first-pass movement presentation, not painted frame-by-frame walking or work animations. No real-time clock, shop mechanics, new persistent state or pathfinding. The existing smoke test now checks the extra textures, cardinal selection, actual headless movement, visitor pause and cleanup. Godot runtime and visual playtest not executed in this session.

## v3.19 — Painted NPC animation support

An optional four-PNG art pack supplies original generated painterly sprites for Mirelle, Edrin, Yselle and Vesper. Each atlas is 512 x 864 RGBA, arranged in four columns of 128 x 144 cells and six rows: idle front, idle back, idle right, walk front, walk back, walk right. Left mirrors right. Foot baseline y=130. The new AnimatedSprite2D plays four-frame idle loops at 2 fps and walking loops at 6 fps, driven by real movement and facing. The v318 vector art is hidden only when a valid imported atlas is loaded; otherwise it remains functional. No changes to routes, collision, saves, music or interaction logic.

Install the four PNGs in `GhostGirl2/assets/world/residents/` and let Godot import them. Filenames: `mirelle_v319.png`, `edrin_v319.png`, `yselle_v319.png`, `vesper_v319.png`. The PNG assets are distributed separately because the available GitHub connection cannot directly read local binary files. The smoke test reports the actual number of installed painted atlases; for a complete installation it should report 4/4. Verify F5 and local headless smoke before merging. No engine runtime was executed in this session.

## v3.20 — Living town polish and painted release gate

Each resident has individually authored stop durations and resting gaze directions, stable facing near diagonal boundaries, and a distinct painted animation cadence. A blocked resident waits, then reverses toward its last known stop after three collision attempts. The original safe-town route positions, interaction behavior and save format are retained.

The exact four generated PNG atlases are still outside GitHub until uploaded. Install the supplied asset archive with `python GhostGirl2/tools/install_painted_npcs_v320.py /path/to/GhostGirl_v319_Lanternhaven_Painted_NPC_Assets.zip`. All four SHA256s, PNG headers and dimensions are checked before any writes. Existing different files are not overwritten. Run the same script without an archive to verify installed files. Commit the four PNGs to this PR branch, then import in Godot and run the existing NPC smoke with environment variable GHOSTGIRL_REQUIRE_PAINTED_NPCS=1. The release must report 4/4 before merge; the old artwork is a development fallback only. No engine testing or new CI run was performed.

## v3.21 — Everyday work in Lanternhaven

Four individually drawn decorative stations are editor-owned and y-sorted: a ledger desk, forge anvil, bow bench and relic display. At the linked resident's home stop only, the station runs a small page-turn, ember, bowstring highlight or relic glint effect. Effects stop when walking, talking, obstructed away from the stop, or approached. Effects respect the existing ambient update rate; no additional combat, collision or save state. These are environmental activity cues, not dedicated character work-animation frames or functional shops. Yselle acknowledges a perfect score using the existing fletcher completion flag, without creating or changing any save data. Painted atlas support and strict 4/4 gate are unchanged. Godot runtime and F5 visual review remain outstanding.

## v3.22 — Hearth visits and town cats

Mirelle and Edrin have longer editor-owned walking loops from their workplaces to two separate standing spots near the gathering hearth, with extended resting windows and mutual gaze when both are there. They continue to pause for the player, and work effects still require their home stop. Yselle and Vesper remain near their services. Routes were reviewed against the scene's known static collision bounds but not engine-playtested; the gatherings are opportunistic, not guaranteed timed meetings. Two non-interactive cats, Ash and Amber, have distinct hand-authored vector atlases, four frames each for idle/walk/sleep, bounded editor routes, staggered rest times, and attention toward the approaching player. No collision, new saves, damage or loot. Cat art is vector, not the painted NPC art. The separate v319 NPC PNG pack remains required and is not committed in Git. Smoke assertions added for cat frame sets and resident links; Godot runtime and visual playtest not executed.

## v3.23 — Vesper's daily relic

E near Vesper opens a compact confirmation window with the day's item base, rare quality, price and Rainbow balance. One daily offer cycles across four existing non-unique bases, UTC day selects stock and stat seed; purchased cosmetics retain normal independent rolls. A deliberate Buy button (default focus is Leave) costs one existing Rainbow; no new currency or save keys beyond the existing collected-pickup flag. No purchase occurs if insufficient balance, stale offer, already purchased, no fitting inventory space, unavailable save or distance/room check fails. Failed acquisition refunds the provisional debit. This provisional economy deliberately uses the existing cosmetic currency; pricing should be reviewed in playtest. No sells, stock grid, previews of rolled affixes, or reroll system yet. Merchant logic is local only, not cheat-resistant. The four PNGs remain external, and runtime, full preflight and visual testing remain outstanding.

## v3.24 — Chance encounters and overheard conversations

A room-local encounter director checks nearby residents at 0.4-second intervals. When one is walking or both are at their social resting stops, a clear physics ray and 145-unit proximity can trigger an event (72% chance per new meeting). Pair cooldown is 55 seconds, with a separation latch and five-second global cooldown. Ten weighted scripts support greetings, small talk and rare verbal disagreements; character-specific entries are selected only for the matching pair. The director pauses both routes, faces residents toward each other, advances timed alternating speech, then releases both without changing route progress. Player proximity/interaction preempts the scene; caption text is local, mouse-transparent, hidden when a menu is open or the player is distant. Work effects pause during the encounter. Arguments never become combat, relationships or save flags. The reusable event library can accept more entries independently of the director. No new sprites or voice recordings. Existing painted atlas transfer remains outstanding; no Godot parser/runtime test was executed. Smoke coverage added for explicit hearth conversation, route hold, player interruption, pair cooldown and pair-specific script selection.

## v3.25 — Small kindnesses and unusual nights

Five more weighted encounter scripts (15 total) cover gifts, helping each other and a generic apology. Tea and a wrapped parcel are drawn as brief cosmetic handoff cues during three of the new scripts; these are not actual inventory items or dedicated hand-animation frames. Cats have a 35% chance per eligible approach (45–110 units) to take a short, ray-checked detour of at most 25 units, idle near the player, and return to their exact departure point before resuming the route. A 35-second cooldown limits repetition. A separate fountain effect waits a randomized 100–220 seconds in the room, then shows soft violet lights for 13 seconds, even without player interaction. It has no rewards, collision, quest flags or sound. Rendering follows the ambient performance setting. Smoke assertions added for event selection, fountain lifecycle and cat detour/return. Godot runtime and F5 visual review not executed. The four v319 painted NPC PNGs still require committing separately.

## Compact resident raster experiment

The four resident designs from the earlier generated `Four RPG NPC Sprite Sheets.png` (2048 × 768) are now available directly in Git as `assets/world/residents/lanternhaven_poses.webp`. Twelve distinct original source poses (front, back, right; left mirrored) are cropped, alpha-cleaned and downsampled into a single 192 × 162 transparent atlas with 48 × 54 cells, 4,340 bytes on disk. Columns: Mirelle, Edrin, Yselle, Vesper. The compact texture is scaled to the existing 128 × 144 logical footprint, keeping the old art offset, y sorting, and subtle presentation-only sway. Complete installed v319 animated atlases still take priority; missing or invalid compact assets and other NPCs retain the existing vector fallback. No new walking frames are claimed. No changes to routes, dialogue, collisions, saves, services or player art. The town smoke checks all twelve cells, the active renderer, facing, scale and four resident coverage. The strict `GHOSTGIRL_REQUIRE_PAINTED_NPCS=1` gate still requires all four full v319 atlases; compact poses do not satisfy it. Godot import and F5 visual review remain pending.
