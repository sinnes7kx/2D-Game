# UI milestone acceptance

The UI changes from PRs #240–246 are on main. This checklist tracks headless coverage and rendered acceptance.

## Local checks
From the repository root, run `bash -n GhostGirl2/tools/run_smoke_suite.sh` and `bash GhostGirl2/tools/run_smoke_suite.sh preflight`. Then run `GODOT=/path/to/godot bash GhostGirl2/tools/run_smoke_suite.sh ui` using Godot 4.7.2. The UI mode imports once, checks 11 active UI scripts, and runs 13 existing smoke fixtures. Fixtures must print a PASS marker and finish without script errors or failed assertions. The main scene and regular save profile are exercised separately during rendered acceptance.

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
On the integration repair branch, Bash syntax and source preflight passed. Godot 4.7.2 imported the project, checked all 11 UI entry points and passed all 13 headless fixtures. The HUD fixture verified that opening the real destruction dialog releases the held reservation, focuses Cancel, blocks movement, and preserves the item and save snapshot on cancellation. It also checked that a protected item cannot open the dialog.

A separate 1280×720 Compatibility-renderer run of the main scene with a throwaway profile verified B to open, Ctrl+G to focus the grid, Escape to close, and identical inventory snapshots before and after. The probe logged a texture leak during shutdown. The plain rendered startup did not log that texture leak. Existing UID fallback messages and a Windows certificate-store warning were also present.

The full manual F5 checklist, controller handling, additional window sizes and older saves still need acceptance. GitHub Actions was left manual.
