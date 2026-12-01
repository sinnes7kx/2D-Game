# UI milestone acceptance

Based on merged main after PRs #240–244. This is a focused verification path, not a completed release.

## Local checks
From the repository root, run `bash GhostGirl2/tools/run_smoke_suite.sh preflight` then `GODOT=/path/to/godot bash GhostGirl2/tools/run_smoke_suite.sh ui` using the supported Godot 4.7.2 engine. The UI mode imports once, checks active UI scripts, executes 12 existing registered smoke scripts and launches the main scene headlessly. Keep the existing quick/full modes and manual CI budget. A failure is a blocker; don't suppress it or treat authored assertions as passing tests.

## Rendered F5 acceptance
Use a backed-up throwaway save with worn, ordinary, protected, genuine Prismatic, socketed, and unplaced recovery items. Exercise:
- 1280×720, wide, and narrow window sizes; open both inventory panels, resize while carrying an item, and verify no lost/duplicated item.
- Mouse, Ctrl+G, arrow/D-pad, confirm/cancel, Ctrl+Tab, text fields, and Escape; verify world movement is locked when grid or modal owns input.
- Destroy confirmation: cancel, window close, then explicit confirm on a disposable item. Default focus Cancel. Protected/equipped items must remain safe. No action may target a changed index.
- Physical stash: search, page jumps, transfer, recovery, P or Shift+right-click inspection, and return to normal storage. While carrying an item, right-click cancels rather than inspecting or dropping.
- ALT palette overlay and CTRL comparison: exact colors, all six cells, socket names, viewport fit, item rebind, hide, and release.
- Both merchants: affordable, insufficient balance, sold, invalid offer, Leave, native modal locks, long lore and compact layout. Confirm only once and verify save rollback on failure.
- Resident remark expiry and room transition cleanup.
- Compare saved item identities, positions, equipment, favorites, locks and records before/after nonmutating actions; verify changed transactions exactly once.

## Status
Source changes and regression assertions added; not Godot parsed, rendered, or playtested in this environment. No mainline CI run assumed. Do not mark the UI gate complete until real engine results and interactive review are recorded.
