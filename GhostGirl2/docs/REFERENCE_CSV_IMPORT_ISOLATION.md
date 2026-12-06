# Reference CSV import isolation — verification pending

Base: main `704b416febc348e8e55170291f702557b6add156`. Historical failed Godot run: https://github.com/sinnes7kx/2D-Game/actions/runs/45724379954 (exit 139 during import; last logged resource FRAME_ROW_INDEX.csv). This is a lead, not a confirmed root cause.

Both combat_v14 and combat_v143 FRAME_ROW_INDEX.csv files are authored frame-row documentation, not localization input. Godot normally imports CSV as translations. Use narrowly tracked per-file Keep File settings to prevent automatic translation conversion; do not ignore the entire art_sources tree. The original CSVs, all artwork and all eight pre-existing generated translations are retained, so this experiment changes only the import mode. No project settings, gameplay, saves, item identity, animation timing or CI triggers change.

The existing active-source hygiene validator now checks that both source CSVs and their exact Keep File settings are present. This checks configuration, not Godot behavior.

## Acceptance
- In a clean checkout of this branch, run `bash GhostGirl2/tools/run_smoke_suite.sh preflight`.
- With the project's Godot 4.7.2 installed, run `godot --headless --editor --path GhostGirl2 --import` and inspect the exit status and log. Compare with a clean checkout of the base SHA using the same engine and machine. Do not remove any saved game files.
- If import succeeds, run `bash GhostGirl2/tools/run_smoke_suite.sh quick` and verify normal F5 startup, then relevant full regressions as appropriate.
- If the crash persists, record the exact last resource/backtrace and investigate separately; do not claim the CSV was the cause. The manual-only CI budget policy is unchanged.
- Local Godot is unavailable and direct git checkout failed DNS in this session. No runtime test or owner visual acceptance is claimed. Charter and agent guide read; relevant roadmap sections reviewed, but full roadmap and image inspection remain incomplete. This is a narrowly scoped nonvisual draft for verification, not a completed release.

Rollback: revert this isolated commit; original assets and saves are untouched.
