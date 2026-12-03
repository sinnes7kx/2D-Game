# Integrated Catacomb review build

Consolidates #289–292 (all independently based on main): grounded foley and dodge, mechanical hook, score gain, permanent lantern/hook tools and lighting, original vector layouts and gallery shortcuts, special-enemy footwork. Three overlapping files reconciled: hunter material tag and footwork, darkness smoke ambient and two-gate topology assertions, all roadmap additions. No originals closed, no merge into main, no save changes beyond the already proposed optional bound-tool fields.

## New checks and corrections
- Explicit tangent sign in the footwork helper matches the existing vector fixture, independent of engine orthogonal convention.
- Restore the pike close-distance fallback when its bounded tactic window is unavailable.
- New real-physics fixture extracts actual reconstructed room collision nodes and encounters, uses a disposable dummy player, asserts Warden lateral movement, attack commitment and stationary locked warning, and Occultist retreat. No save touched.
- Register the two prior audio fixtures, the real-enemy movement fixture and the experimental height fixture. The engine is not available here, so no engine test or F5 pass is claimed.

## Overlapping height pilot
Open `res://scenes/dev/height_traversal_lab.tscn` and press F6. Arrow keys move a test avatar along two real collision strata. Walk under the bridge, then ascend a stair from either end to move across the identical projected area at upper level, then descend. Actual separate physics masks and render depth, continuous movement across stair midpoints; no room teleport. Lower and upper-only geometry can occupy the same XY without colliding across strata. The smoke fixture exercises the transition rules and actual physics queries. This lab is not a new dungeon and uses abstract engineering graphics, not final painted art. It is intentionally not linked into the live dungeon. Production actors, spell/projectile contact, hook queries, sound/vision, lighting, target selection, save/respawn, gate placement and enemy navigation still need height-aware integration and real engine validation. No claim of completed live vertical gameplay.

## Run locally
From the repository root: `bash GhostGirl2/tools/run_smoke_suite.sh preflight`, then with supported Godot installed `godot --headless --editor --path GhostGirl2 --import`, `godot --headless --path GhostGirl2 --quit-after 600 --script res://tests/catacomb_mobile_enemy_smoke.gd`, `godot --headless --path GhostGirl2 --quit-after 600 --script res://tests/height_traversal_smoke.gd`, and `bash GhostGirl2/tools/run_smoke_suite.sh full`. Inspect logs for assertion/parse errors, not exit status alone. F5 test the actual catacombs using debug Lanternhaven links; verify lights, old item saves, both gallery gates, backtracking and combat. Manual CI budget policy unchanged.
