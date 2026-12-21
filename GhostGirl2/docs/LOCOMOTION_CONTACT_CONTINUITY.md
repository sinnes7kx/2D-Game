# Locomotion contact continuity and art review

Follow-up to merged #352. This branch is deliberately not a replacement character-art drop.

## Runtime presentation changes

- Eight-pose distance-driven walking retains the corresponding support beat when a directional row uses different explicitly reviewed contact-frame indices. Weighted phase and reverse-playback hysteresis survive the turn. Adjacent support beats use a proportional mapping; no division by a zero-length gap.
- Ordinary idle may retain the prior gait phase for up to 0.18 seconds, so quick stop/start inputs do not always restart the same foot. Long rests, equipment-family changes, actions, blocking menus and teleports clear it. This is phase continuity, not a new painted start/stop transition.
- Terrain foley and footprint stamping use the same world-space contact point (root-relative lateral estimate of six units). Footprint orientation remains body-facing, even during backpedal. No footprint/damage gameplay rules or movement stats changed.
- Direction retargeting no longer restarts the action serial or drops a committed manual pose clock. A changed clip still breaks weapon trail joins, avoiding a false cutting bridge.

## Actual installed frame audit

After importing the project with Godot, run:

```sh
godot --headless --path GhostGirl2 --script res://tools/export_combat_frame_audit.gd -- --locomotion
```

The existing combat audit stays unchanged without the flag. Locomotion mode writes full-size sheets, separate bottom-64-pixel sheets and report.json in user://locomotion_frame_audit. It inspects 13 movement families over eight requested headings, identifies the resolved clip, directional fallbacks, distinct pixel hashes, repeated lower bands, frame weights, silhouette bounds and eligibility for the eight-frame contact clock. Teal/rose bands above the cells indicate first/second support cues, not artwork. The 0/4 default is explicitly reported as provisional; do not treat lower-band hashes, bounding boxes or cue colors as evidence of correct anatomy or foot planting.

The supplied cropped feet audit shows why front/back alternation needs artist attention, while side rows exhibit more visible extension and lift. It is not a full-resolution replacement body atlas. No source pixels, wrists, weapon models or approved idle proportions are modified here. Dedicated painted run, strafe, natural crouch and improved front/back walk rows remain open.

## Verification

A separate Python reproduction of the remap equations passed 50,176 round trips, 2,368 support anchor checks and 784 monotonic cycle checks across all ordered frame pairs. Godot fixtures were extended for shifted support guides, world contact placement, short-rest expiration, and paused committed aim retargeting. The Godot binary is unavailable and DNS resolution for the engine download is blocked in the current environment. No Godot suite, renderer or audio verification is claimed. The manual Actions workflow remains opt-in and was not dispatched.

Before accepting: run the quick and full smoke suites; export the locomotion sheets; visually review front/back, all diagonal variants, short repeated stops, backpedal, weapon alignment, crouch and sprint; verify no contacts during blocked movement; review retargeted attacks during hitstop. Keep this branch draft pending those tests.

## Owner-supplied runtime QA — 2026-12-15

Tested the uploaded archive of PR #353 (head 42827e2907bc456a6d300a162e100cc2ba9098a8) with owner-supplied Godot 4.5.1.stable.official.f62fdbde1 in a disposable Linux/XDG home. No project configuration downgrade. The supplementary archive named GhostGirl2(2).zip is RAR5 and contains 37 missing world-art files. Restored those exact owner-supplied images to the local test checkout, including the missing Lanternhaven material atlas that prevented the original checkout from loading main.tscn correctly. These large assets are not added to Git by this commit; the bare checkout still needs them.

Fixed two test defects confirmed by real execution: the motion-standard fixture unintentionally included SpriteFrames' empty default animation, and the crouch fixture redeclared a local pose variable. The corrected directional playback fixture and crouch integration fixture passed, as did the unchanged grounded visual motion fixture (actual wall collision) and weapon render contract fixture. Clean imported local project started for 120 frames with no script/resource errors after restoring the town atlas. The crouch fixture passed all six PASS checkpoints with the actual main scene and isolated save, including eight-way input, equipment restoration, grounded render root, locked-on backpedal and parry. It also passed the same six checkpoints using OpenGL Compatibility under Xvfb/Mesa llvmpipe with four genuine framebuffer captures. ALSA was unavailable, falling back to dummy audio; visual captures do not constitute an audible or interactive player test.

The installed locomotion audit executed and exported all 104 requested rows with eight cells each (832 samples); all eight lower-band hashes distinct within each row. The equipped families share some underlying source body frames, so these are not 832 independently painted poses. The 0/4 contact guides and six-unit lateral estimates remain provisional. No character, combat, item, save or world-art content altered by this source commit.

The official quick runner stopped in offline preflight before running fixtures because its historical collector_lens_v179.gd string check expects SCYTHE_GLOW.rolled_level(value), which is no longer present. Do not waive this gate or claim the quick/full suites passed. UID fallback and shutdown ObjectDB warnings also remain. Godot 4.7 validation, audio, broader room/gameplay checks, and authored animation refinement remain open. No paid Actions dispatch. Keep PR draft.
