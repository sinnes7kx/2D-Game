# Wordless opening regression registration — verification pending

Base: main `1c6b4e4dfc77c964a8cfff081e77f2fa21bbbcbc` (PR #338 integrated). Mainline inspection found 158 *_smoke.gd files but only 157 quick/full registrations. The existing preflight validator rejects the missing wordless_opening_smoke.gd, so both quick and full currently stop before reaching Godot import.

Register the existing wordless-opening scene fixture once in full, adjacent to opening_crypt_smoke.gd. Keep its existing assertions. Add a success marker after room cleanup and an isolated XDG execution with a bounded 600-frame runtime, fail on a nonzero process status, logged script errors or absent success marker. No gameplay, artwork, save format, timing, item data or CI trigger changes. The full suite remains manual-only in Actions.

Verification: compare current tracked tests to quick/full arrays, confirm UI selection unchanged. Run source preflight and full suite in a clean checkout when Godot 4.7.2 is available. The earlier reference CSV import correction is on main, but its effect on the historical exit-139 crash remains unverified. Local Git checkout cannot resolve github.com and no Godot executable was found. Full roadmap and visual inspection incomplete; this is a narrowly scoped nonvisual regression fix. Do not mark the fixture or opening playable until the engine and F5 acceptance pass.

Rollback: revert this isolated change. Next: verify clean Godot import, then run opening scene regression and actual gameplay.
