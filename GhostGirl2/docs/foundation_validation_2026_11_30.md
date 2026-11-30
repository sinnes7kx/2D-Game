# Foundation validation — 2026-11-30

Starting main commit: `88af9d4b979752c8e4399070f49dd42d3640713f`.
Local Windows checks use official Godot 4.7.2 stable (download SHA512 verified)
and Python 3.13. APPDATA and LOCALAPPDATA point to isolated workspace folders;
these runs do not use the player's private saves. No paid Actions run dispatched.

## Defects reproduced and repaired

| Trigger | Observed failure | Repair and evidence |
| --- | --- | --- |
| Smoke registration audit on fresh main | `cardinal_ranged_frames_smoke.gd` omitted; suite stops before engine import | Register existing test in quick suite; audit passes for all 104 scripts exactly once |
| v216 offline preflight on fresh main | Four assertions require superseded impact signature, glow expressions and wand alignment call | Check current material impact signature, shared render policy and body-grip/rotation/rendered-span calls; retain glow-Off and save rollback checks |
| Godot import and targeted tests of fresh checkout | 79 invalid external texture UID warnings across 13 resources/scenes | Remove only the stale UID hints identified by the engine; existing text paths already loaded the correct textures |

The texture repair preserves all resource paths, local resource IDs, frame mappings,
item fields and other content. An independent comparison strips UID attributes
from before/after text and requires equality. Every referenced texture exists.
Root resource UIDs and script UIDs are unchanged. Generated translation/cache files
are excluded from the change.

## Completed validation

- `python tests/validate_smoke_registration.py`: PASS, 104 registered scripts.
- `python tests/validate_active_source_hygiene.py --self-test`: PASS (self-test and source audit).
- `python tests/v216_offline_preflight.py`: PASS.
- `godot --headless --editor --path GhostGirl2 --import`: exit 0, no logged errors or warnings after cleanup.
- `godot --headless --path GhostGirl2 --script res://tests/<name>.gd`:
  - `cardinal_ranged_frames_smoke`: PASS, 22 synthetic and 20 original installer clips.
  - `v1921_dropdown_compat_smoke`: PASS, current/legacy Button/missing control, Anomaly/reset signals.
  - `weapon_render_contract_smoke`: PASS, geometry, wand identity, eight headings and glow inputs.
  - `v317_town_residents_smoke`: PASS, routes/interactions/frame contract, painted atlases 0/4.

Python paths above are relative to GhostGirl2. The three Python checks are the
runner's preflight stage; they were run directly through `py -3.13` because this
Windows host's Git Bash `python3` alias points to the Microsoft Store stub.

## Remaining release gates

The four v319 painted NPC PNGs are absent; passing fallback behavior does not
complete asset integration. Full 104-test execution, real F5 interaction/visual
review, private legacy-save migration and failure recovery, export checks, and
older-hardware performance remain unverified. No save migration is introduced by
this change and no new downgrade procedure is required. Keep existing save-backup
requirements for any later real-save playtest. Phase 01/M0 is not complete.
