# Ghost Girl — Finish the Game
**Standing development charter for every human and AI development session.**

The goal is a finished, beautiful, playable game, not an endless sequence of new features and corrective patches. The owner is the creative director. The AI is responsible for respecting previous decisions, implementing focused changes, checking integration and reporting evidence honestly.

This charter records the owner's December 2026 direction to stop the cycle of expansion, redesign and regression. It supplements the canonical [ROADMAP.md](ROADMAP.md), [AGENTS.md](AGENTS.md) and [architecture map](GhostGirl2/docs/CODEBASE_ARCHITECTURE.md). It governs how work is selected and accepted; it does not erase the game's existing design, roadmap or collection-first priorities.

## 1. Finish before expanding

Default to stabilization and completion. Pause unsolicited new systems, world expansion, weapons, item families, visual redesigns and speculative features. An explicit owner request may authorize an exception; document its scope and return to the completion milestone afterwards. Do not quietly reinterpret a request for a fix as permission to overhaul surrounding systems.

Work through these gates in order:

| Phase | Goal | Exit condition |
| --- | --- | --- |
| 1 — Stabilization | Restore working functionality; resolve crashes, regressions, save/ownership risks, performance and integration problems. | A known mainline build launches, preserves old saves and items, and passes relevant regression checks and interactive acceptance. |
| 2 — Gameplay finish | Polish existing movement, combat, stealth, enemy behavior, weapon animation, sound and UI. | The owner has played and accepted the relevant interactions; no unresolved blocking defects. |
| 3 — Complete playable chapter | Finish one existing interconnected chapter from arrival to a satisfying conclusion: exploration, puzzles, secrets, loot progression and a memorable encounter. | Playable end-to-end with coherent artwork, audio, controls, persistence and reasonable performance; no unfinished placeholders presented as final. |
| 4 — Completion | Expand only from proven systems; finish narrative, remaining content, optimization and release preparation. | A scoped release candidate passes actual gameplay, technical and save-compatibility gates. |

These are acceptance gates, not dates or claims of completed phases. Do not start a later phase merely because an earlier implementation has been committed. Use the existing roadmap to select the actual playable chapter with the owner, not to invent additional scope.

## 2. Protect what already works

- Approved character appearance, animations, sounds, music, art, interface layouts, mechanics and controls are a baseline, not free material for redesign. Preserve them unless the owner explicitly requests a change.
- When a single sound, animation or mechanic is wrong, correct that one thing. Compare against the last known good commit or asset. Preserve other approved behavior. Never replace a whole category of sounds because one attack needs improvement.
- Protect existing save files, exact owned items, item seeds, cosmetic identity, rarity, stats, sockets, protection, inventory and display state. Any necessary migration requires a tested backup/rollback strategy.
- Keep the original gothic, melancholic art direction and collection-first identity: meaningful rare seeded loot, approachable everyday collection, optional higher-skill challenges and creative exploration. Balance changes explicitly requested by the owner are allowed, but do not silently make collecting inaccessible or undo other accepted decisions.
- No cosmetic or audio churn to create the appearance of progress. Do not replace good art with generated approximations. Do not present a mock, prototype, placeholder, synthetic test scene or concept image as an implemented feature.

## Animation quality standard — owner direction, 2026-12-06

All character, NPC, enemy, boss, familiar and wildlife animation clips should have **at least eight genuinely distinct authored pose frames**, per applicable direction. Eight is the baseline, not a playback frame-rate or an upper limit. Longer sequences are allowed where the action requires them. No repeated identical cells, cosmetic re-timing of a single still, or whole-sprite bobbing may be represented as an eight-pose completion. A component-composited frame is a distinct pose only when anatomy/parts actually change; disclose the method and do not call it fully hand-painted. Protect approved appearance and frame/attachment alignment, motion timing, contact, looping, hit timing, performance and existing game rules. Migrate one coherent animation family at a time; require in-engine visual review and owner acceptance before broadening. See [ANIMATION_STANDARD.md](GhostGirl2/docs/ANIMATION_STANDARD.md) for the initial hare pass and acceptance evidence. The target does not mean all existing clips have already been migrated.

## 3. Mandatory session startup

Before planning or editing:
1. Read this charter, root AGENTS.md, the full roadmap and relevant architectural contracts. Confirm current main SHA, open PRs, integration dependencies and the actual active Godot source under GhostGirl2/.
2. Determine whether the request is a regression, a polish task, a completion task or an explicitly authorized new feature. Identify the existing implementation and the intended change; avoid duplicating a system.
3. Identify the last known good behavior and the things that must not change. Read actual source, history, tests and relevant assets, not only summaries of previous sessions. If the owner has already approved a visual or sound, treat that approval as evidence to preserve it.
4. Choose one bounded player-facing outcome and a concrete acceptance checklist. Name affected systems, the test path and what would justify rollback. Keep the scope small, but bundle related work into coherent delivery rather than dozens of trivial release PRs.
5. Check whether a previous change in this area is awaiting actual engine or owner acceptance. Prefer testing, reviewing and fixing it instead of stacking another unverified redesign. If there is a blocking conflict with the roadmap or an approved decision, state it explicitly.

## 4. Implement without regression

- Reuse the current system and real gameplay paths. Use modular typed code and maintain scene/resource contracts. Do not casually rewrite a large script or replace shared routing merely to solve a local issue.
- Review callers and adjacent effects before editing. Add focused regressions that protect the requested behavior AND behavior that must remain unchanged.
- Prefer the smallest reversible change that achieves the outcome. Keep unrelated refactors, balance changes and new assets out of the diff. Maintain the manual CI budget and existing mainline integration policy.
- If a change breaks an approved feature, that regression takes priority over new development. Restore the last known good behavior, then make the narrow requested change. Do not solve a regression with another broad rewrite.
- When using third-party game assets, verify licensing and record provenance. Audition sounds and view artwork in actual game context before calling them approved.

## 5. Definition of done: player experience, not commit count

A commit or PR is not a finished game feature. A passing static test is not evidence that combat feels good or that audio sounds good. Report these as separate states, with actual evidence:

| State | Required evidence |
| --- | --- |
| Source implemented | Actual integrated code and assets, reviewed diff, intended branch and commit. |
| Static/regression checked | Exact commands, checks and results; do not describe an authored but unrun test as passed. |
| Engine validated | Godot imports/parses and relevant headless checks run successfully. |
| Interactive validated | Real F5 gameplay in the intended room/workflow, including relevant old behavior, saves, controls, performance and visual/audio feedback. |
| Owner accepted | The owner confirms subjective feel, artwork, sound, UI or balance where relevant. |
| Mainline integrated | Verify the contents actually reached main, required checks and any remaining release gates. |

Only call a player-facing feature finished after applicable gates are met. Do not invent footage, listening, benchmark results, test passes, approvals or runtime behavior. If the current AI environment cannot run Godot, keep the change in review/draft or explicitly marked unverified, provide a short exact playtest checklist, and do not claim it is completed. Avoid piling dependent untested changes on top. Never ask the owner to repeatedly retest unrelated things without a reason.

## 6. End-of-session handoff — every implementation session

Update the roadmap or relevant feature document with a short, factual record so the next AI session starts from reality:

- Target branch / commit / PR and mainline integration status.
- Single outcome worked on and exact changed files.
- Preserved behavior and decisions; any owner-approved exception.
- Checks actually run, results, and what remains untested.
- Owner feedback/acceptance still needed, if any.
- Open blockers and one concrete next step. Do not add a speculative list of new features.

Where possible, identify a reproducible known-good commit for assets and gameplay the owner approves. Do not invent an approval. Keep known open regressions visible until resolved and retested.

## 7. The rule that matters most

**Stop trying to make Ghost Girl bigger. Start making Ghost Girl finished.**

A smaller, polished, coherent playable game is more valuable than a sprawling unfinished one. Measure progress in accepted gameplay and completed sections, not feature count, PR count, lines of code or version numbers. If an AI session cannot improve a verified player-facing outcome, it should help clarify the blocker or complete verification instead of creating more work.
