# Weapon motion standard: eight source poses and 20 FPS

Follow-up to draft #326; no merge. This is a player presentation change, not a balance change.

## Walking
- Ordinary unarmed cardinal walking returns to the original eight source keys, rather than generated/extra in-betweens. The previous dense walk assets, script and standalone tests remain available. This choice keeps the ordinary gait cadence consistent with eight-frame diagonal and armed walking and reduces unnecessary sprite work.
- The existing paired-carry installer supplies eight approved source poses and per-pose wrist anchors for eligible cardinal weapon families (23 listed families); diagonal aliases retain their existing eight atlas cells and guides. This change does not invent new weapon-specific painted gait art.
- After all directional installers, eight-frame ordinary walk loops have a 20 FPS base and mean weight of 1, so a complete cycle is 0.4 seconds at normal travel speed. Existing movement-speed scaling and phase continuity remain. Slow sneaking, idle, guards and longer/short walk sequences retain their prior elapsed durations. Longer/short rows are not padded or truncated by the timing pass.

## Attacks
- The final timing pass sets existing attack and wand cast clips to a 20 FPS resource base while preserving their per-frame elapsed durations by rescaling the relative weights. The combat action timer remains authoritative. This does not make all attacks display at a literal 20 poses/sec: fast daggers, heavy weapons, bow drawing, recovery and paused/physics-driven stages keep their existing real timing.
- Source-qualified eight-frame grounded modular melee now uses the approved idle_07 recovery pose instead of repeating idle_00 at both endpoints. Restored heavy rows use the same distinct ending and carry guide. Clean impact art, actual grip for each pose, weapon axis, weighted timing and air endpoints remain. No change to hit windows, damage, stats, saves, loot, appearance identity, authored rows or existing longer attack sequences.
- Some ranged/cardinal fallback rows deliberately reuse a pose; some diagonal clips are aliases. Eight slots are not proof of eight distinct poses. No newly painted weapon attacks were authored here.

## Checks and limitations
- Source inspection: base resource has four eight-key unarmed walks; runtime paired-carry lists 23 families. The new synthetic timing assertions cover all 23 x 8 weapon/direction combinations, walking rate and duration, longer sequences, relative weights, unchanged attack elapsed seconds, idempotency and exclusions. Existing melee fixture now checks eight different source images for representative clean light and recovered heavy attacks in all four cardinal directions plus grip alignment.
- These are added assertions, not a completed Godot run. Current environment did not execute Godot, render gameplay, or benchmark hardware. Need run directional and cardinal melee smokes plus full suite and visual review on a real checkout. Audit remaining runtime short/duplicated weapon rows and author missing real poses in follow-up, especially ranged and diagonal fallbacks.
