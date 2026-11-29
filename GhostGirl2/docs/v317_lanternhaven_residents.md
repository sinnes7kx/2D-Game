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
