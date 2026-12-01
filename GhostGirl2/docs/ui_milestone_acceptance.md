# UI milestone acceptance

The UI-first roadmap is not finished merely because changes reached main. The focused local gate is:

```bash
bash GhostGirl2/tools/run_smoke_suite.sh preflight
bash GhostGirl2/tools/run_smoke_suite.sh ui
```

Set `GODOT` to the Godot 4.7.2 executable if it is not on PATH. Use a disposable checkout and isolated user-data environment; back up the real save before interactive testing. The focused gate does not boot a normal saved game, but some recovery fixtures exercise fixture save paths. It is not a guarantee of environment isolation. It does not replace the full historical suite or interactive F5.

## Interactive acceptance (not executed here)

| Area | Verify in F5 |
| --- | --- |
| Backpack / equipment | Wide and compact windows, Ctrl+Tab, Navigate/Ctrl+G, arrow/controller focus, close and reopen; resize while carrying an item, release without accidental drop. |
| Tooltip | ALT-pin and six exact color values; move between row and popup, release ALT, change items, compare with CTRL, debug vs genuine Prismatic. |
| Physical stash | Search by name/quality/trait, highlight and cycle pages, clear/close, transfer and cancel while carrying, full destination and failed save recovery. |
| Merchant | Compact layout, long descriptions, purchase/leave remain accessible, sold-out and unaffordable offers, canceled and repeated confirmation cannot mint an item. |
| Resident remarks | Deliberate remarks remain separate from ambient speech, readable and clear on room/menu change. |
| Existing save | On a backed-up disposable copy, inspect stored item identities, favorite/protect flags, exact positions and cosmetic appearance before and after reload. |
| Low-end hardware | Check responsiveness and readability with the intended graphics profile; record actual frame-time observations. |

Record the commit, engine version, OS, window dimensions, input device, exact observed failures and whether the fixture or an actual save was used. Keep the UI milestone open until the required acceptance is evidenced. No CI dispatch is required by this change.
