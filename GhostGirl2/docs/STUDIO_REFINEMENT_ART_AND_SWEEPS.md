# Studio refinement: animation continuity and observed weapon trails

This is a source refinement on draft PR #351, not a released or runtime-verified update. The existing game uses clean v110 cardinal poses and a v111 weapon-ready atlas. The owner supplied a new WebP reference with the same eight-by-eight layout. Do not silently substitute it for existing body frames or invalidate weapon guides without a pixel comparison and in-engine review.

## Reference intake (measured from the owner-provided WebP)
- File: weapon_ready_locomotion_2048x1760(1).webp
- SHA-256: dde617ff5ea0df453a54f65a4da51efd45bf4e083f265bc922ed37963be60a56
- RGBA, 2048 × 1760, 64 cells of 256 × 220, all 64 distinct decoded RGBA hashes.
- Row order: idle front/back/left/right, walk front/back/left/right. Four cardinal directions, not eight-direction coverage.
- At alpha >= 128, no occupied cell-border pixel in any of the 64 cells. Bottom occupied y (zero-based inclusive): 209–212.
- Alpha-threshold silhouette heights (px): idle front 191–194, back 192–193, left/right 192–195; walk front 185–187, back/left/right 182–183.
- These measurements do not prove foot contact, wrist alignment, matching source art, or natural animation. Preserve the reference intact; no inferred hand coordinates or newly drawn body poses were installed.

## Source changes
- A new timed action explicitly begins at pose zero, even if its clip is identical to the last action. Resume and retarget preserve phase. A presentation serial prevents trails joining distinct attacks on the same clip.
- Blade trails sample only the visible rig span; no additional interpolated rotations. Scythe trails follow the actual inner cutting edge. Retain the existing light/heavy opacity, lifespan, and visual phase gates for now.
- Segment gaps and root/wrist discontinuities stop joins; the next actual authored pose may join within its weighted duration and fading lifetime, so slow heavy poses are not rejected by the ordinary sampling gap. Legitimate long-blade travel is no longer rejected solely for exceeding a fixed tip distance. Invalid/nonfinite spans are ignored. Room/teleport reset clears active trails.
- Ordinary headless suite now rejects logged script errors as well as nonzero process exit. Final startup check uses a disposable XDG home (Linux).
- Added targeted synthetic assertions to existing directional playback and weapon render contract tests. No gameplay damage, attack duration, stamina, loot rarity, save schema, environment art or weapon art changes in this pass.

## Acceptance gate
Run the existing local quick and full suites with Godot 4.7.2, then inspect repeated light and heavy attacks, missed attacks, paused/restarted actions, all eight headings, spear thrusts, scythe light/heavy sweeps, low FPS and room transitions in the renderer. Compare the supplied WebP with the current source rows and inspect foot-contact and wrist guides before installing replacement art. Crouch currently derives poses by lower-body compression; independently authored crouch frames are still needed to meet the owner's natural long-legged pose requirement. The available environment could not resolve the Godot download or GitHub clone host. No Godot tests, CI runs, or full playtest completed here.

## Eight-pose foot-motion reference and gait timing
The supplied Frame1.svg through Frame8.svg share a fixed pivot (170,181) and ground line y=181. The two foot ellipse centers alternate support at y=179 and lift to y=166 (third and seventh beats). Near-foot centers, in order: (149,179), (160,179), (169,179), (183,179), (196,175), (188,176), (174,166), (157,171). Far-foot centers: (196,175), (188,176), (174,166), (157,171), (149,179), (160,179), (169,179), (183,179). The diagrams are a schematic, not painted replacement frames. The existing supplied painted atlas visibly has distinct foot poses, but exact support identity, world stride length, and diagonal/backpedal art require further visual calibration.

Ordinary eight-frame walk and sneak loops now advance using actual post-collision travel and their weighted source cycle duration. Support cues use the starts of frames 0 and 4 as provisional reference beats (weighted phase), not an unrelated 56/68/39-unit footstep clock. The driver owns the animation clock while moving and restores regular playback on locomotion/action selection. Older non-eight-frame walk clips retain the previous fallback. No new body poses or sprite pixels are generated, no weapon/attack timings change, and no movement speed, collision or save data changes. The nominal stride calibration is intentionally preserved for normal walk and sneak; the previous visual speed cap is removed only for eight-frame distance-driven locomotion. Extreme speed bonuses, contact timing for each art row, and crouch proportions require rendered acceptance. Synthetic regression cases cover both contact boundaries, weighted timing, zero movement, transition to ordinary playback, and frame-rate partition invariance. Godot not executed in this session.

The independent finite-precision arithmetic review found that reconstructing each tick from the engine's frame-progress value could miss a boundary at an exact full weighted cycle. The driver now retains an independent double-precision phase across ordinary directional gait changes, drops it when leaving gait ownership, and includes a regression for the 144-tick exact-cycle case.
