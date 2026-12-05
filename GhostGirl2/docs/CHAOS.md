# Ghost Girl — Chaos
**Owner-directed design · 2026-12-05 · Planned, not implemented**

This document records the requested morality system. It extends the existing living world and creative gameplay, rather than replacing established combat, item collection, world layout or controls. Follow the [development charter](../../DEVELOPMENT_CHARTER.md), [canonical roadmap](../../ROADMAP.md), [agent instructions](../../AGENTS.md) and actual current source. Finish a coherent, tested playable slice before expanding it.

## 1. Core rules

- Chaos begins at **0** and is an integer clamped to **-50 through +50**. Positive values represent witnessed wrongdoing, negative values represent heroic actions. Both directions use one value; there are not two competing meters.
- An act of evil observed by at least one valid witness adds one Chaos. Multiple witnesses, repeated contact, subsequent discussion or duplicate event delivery do not multiply a single act. Require actual visibility at the time of the harmful act, with clear line of sight and relevant facing/peripheral sight rules. Do not equate mere proximity or hearing with witnessing.
- A completed act of aid, such as actually freeing a trapped rabbit or rescuing a traveler being attacked, subtracts one Chaos. Each distinct rescue counts once. Ordinary legitimate heroic play may reduce Chaos when it actually completes an eligible act of aid; routine fighting or harmless animal handling is not an unlimited morality farm. Define additional eligible acts deliberately.
- Picking up a healthy animal, carrying it safely or gently releasing it is neutral unless it achieves a real rescue. Throwing is possible; a sufficiently hard impact can kill the animal. Count a harmful act at actual harmful contact, not every throw, bounce, animation or suspected intention. Harm by unrelated NPCs/environment does not count as player wrongdoing unless a real player-caused act is established.
- Consequences are recalculated from the current Chaos value. Falling below a threshold lifts that threshold's ongoing effect. Discrete earned rewards, completed jobs, ownership and rescue completion remain persistent; avoid duplicate rewards on repeatedly crossing a tier. No forced permanent lockout.
- All existing saves default to zero if the new value is absent. Store Chaos and the minimum necessary resolved-act/reward flags using the existing atomic progress/save contract. Do not change item seeds, stats, ownership or existing save paths. Failure must not duplicate a reward or count an act twice.

## 2. Positive Chaos: outlaw route

| Chaos | Consequence |
| --- | --- |
| 0–9 | No threshold-driven guard or faction change. |
| +10 | Witness reports have reached town guards; they recognize Ghost Girl and issue warnings. |
| +11 or more | Outlaw factions cease attacking on sight. Conversation becomes possible; a job can earn faction membership and a horns item. This is a faction-specific change, not immunity from all monsters, scripted bosses, hunters or retaliation. |
| +20 | A bounty goes up; hunters can invade intermittently in the wild. |
| +30 | Ordinary town guards refuse entry. A hidden road becomes accessible to the outlaw settlement, with its own merchants and objectives. |
| +40 | Bounty hunters appear more frequently and arrive in stronger groups. |
| +50 | Ordinary town guards attack on sight. |

Thresholds are cumulative; +11 is strictly above +10, not the same threshold. +50 is the cap. A drop to +49 removes the +50 attack-on-sight tier but leaves the +30 gate refusal and +40 bounty pressure; a drop to +29 removes the +30 gate refusal and hidden-road access while retaining the +20 bounty. At +19 the bounty is lifted, at +10 outlaw automatic neutrality ends, and at +9 the guard warning tier ends. The default assumption is that an explicitly committed outlaw membership job and already earned horns remain recorded even if current diplomacy/access changes; exact dialogue for former members can be decided later. An exit from a restricted settlement must remain available, including after reload and threshold changes.

### Bounty encounters

Reuse actual room/encounter ownership and ordinary enemy combat. Invasions are intermittent, bounded wilderness encounters, not a permanent spawn storm or arbitrary teleport onto the player. +40 increases frequency and group strength over +20. Exact timers, probabilities, group sizes and composition are **undecided**. Use legitimate entry locations, warning/approach readability, encounter cleanup and cooldowns. Do not create unavoidable invasions during menus, loading, town respite or puzzle interactions. No need to farm hunters to regain neutral status. No guaranteed rare-item inflation or new global loot claim. Recalculate when Chaos changes; already spawned actors need a fair exit/retreat behavior rather than duplicate rewards or hostile persistence below the relevant tier.

## 3. Negative Chaos: heroic route

| Chaos | Consequence |
| --- | --- |
| -1 through -9 | No threshold-specific town benefit specified. |
| -10 | NPCs appreciate Ghost Girl and sometimes make warm comments during conversations or as she passes. |
| -11 or lower | Trusted access to additional areas in friendly towns, plus a halo item. |
| -20 | Undecided. |
| -30 | Undecided; see persistent HUD rule. |
| -40 | Undecided. |
| -50 | Undecided; minimum Chaos. |

The original negative table contained “20” without a minus sign; treat it as -20 for the pending heroic tier. No additional reward mechanics are approved at -20/-30/-40/-50. Do not make up price discounts, stat buffs, free items or mandatory content. Halo and horns presentation, acquisition specifics beyond the stated trust/job requirement, and former-member reactions remain design details. Preserve ownership of earned items if reputation later changes; decide equip restrictions, if any, with the owner rather than assuming them.

## 4. Minimal presentation

- No always-visible numerical Chaos meter during ordinary play. On an actual increase, briefly show a minimalistic devil icon; on an actual decrease, briefly show a minimalistic angel icon. Fade away without blocking play. At a clamped endpoint where a value did not change, no misleading change popup.
- At **+30 and above**, show a small persistent devil icon that visually evolves through +40 and +50. At **below -30**, show an analogous angel icon that evolves through -40 and -50. This preserves the owner's literal “lower than -30” threshold; if exact symmetry is desired, decide whether to include -30 before implementation.
- No numeric UI unless later explicitly approved. The icons should fit the existing quiet, gothic UI, with distinct shapes and restrained changes, not rely on color alone. Visual tiers must not imply unapproved mechanical rewards.
- Guards, residents and outlaw dialogue should explain actual consequences naturally. Avoid intrusive morality lectures, full-screen prompts, or permanent tutorial overlays.

## 5. Integrate with the world map

The outlaw settlement is a real, optional branch of the explorable world, not a menu-only vendor or an inaccessible scenery room.

```text
Existing friendly town(s)
  | ordinary gates: warning +10, refuse entry +30, attack +50
  |
Existing wilderness routes <----> recurring rescue opportunities
  |                           \--> bounty invasions at +20 / +40
  |
Hidden road (requires +30) <----> Outlaw settlement
                                  merchants, faction jobs, objectives
```

This is a route relationship diagram, **not an approved geographical placement**. Choose an appropriate existing wilderness junction after inspecting the current room/portal graph, rather than inventing the final settlement name or moving existing roads. The hidden branch needs a physical discoverable entrance, working reciprocal exits, return spawn markers, coherent minimap/world-map behavior, original atmospheric room artwork, authored collision, accessible merchants and at least one real faction objective. No artificial bypass that nullifies the gate condition and no trapped player when a threshold changes. Preserve ordinary travel and existing routes; trusted friendly-town areas at -11 should be additional optional access rather than a replacement for neutral-player essentials.

### Animal and traveler encounters

- Start with a trapped rabbit that can actually be freed and safely released, and a distinct ordinary traveler being attacked in the wilderness who can actually be saved. Both must be resolved from real world state, with a unique encounter completion flag or other reliable bounded event identity.
- Extend existing wildlife to support actual pickup, carry, gentle release, throwing, survivable impact and lethal hard impact. Preserve its approved art and behavior when unhandled. Support real collision/impact strength, no duplicated body or invisible stale interaction, no repeated morality changes from one throw.
- Avoid universal changes to decorative critters that make an outdoor scene expensive; convert appropriate interactive wildlife into physical participants and bound active simulation. Reuse existing carry/throw contracts and ensure menus, transitions and saving cannot leave stale attachments or duplicate animals.
- Wild rescue availability must survive ordinary town exclusion and support a path from +50 back toward neutral. Design distinct repeatable rescue encounters with safe event IDs, not repeated credit for the same animal or traveler. No requirement to kill an unbounded number of hunters, visit a refused town, or sacrifice owned items.
- Outlaws are talkable above +10; give them their own faction identity and a real membership job. Do not transform all enemies into NPCs. Existing combat logic must distinguish ordinary hostility, faction neutrality, guard enforcement and bounty hostility without replacing the approved stealth/AI system.

## 6. Implementation anchors (inspected on main 01778130359a6550ee40281a8cfa661a2ebc1fa4)

| Existing system | Integration responsibility |
| --- | --- |
| `scripts/world_critter_v202.gd` | Existing decorative wildlife is a Node2D with roam/flee behavior, no collision, loot or save writes. Preserve visual assets; add bounded interactive animal behavior where required rather than pretending current critters are physically carryable. |
| `scripts/carryable.gd` and existing player carry/throw path | Real planar rigid body and vertical arc, pickup/release, confirmed impacts. Reuse these contracts where appropriate; do not make crate impact visuals alone authorize morality. |
| `scripts/town_resident_v317.gd`, `scripts/town_encounter_director_v324.gd` | Existing resident facing/routes and ambient speech. Extend social responses and explicit witnesses with real perception, not global omniscience. |
| Existing awareness, line-of-sight and enemy faction/combat paths | Reuse actual directional perception/occlusion and authoritative confirmed harm. Inspect current integrated source before adding faction policy. |
| `scripts/game.gd`, `scenes/rooms/`, existing HUD and inventory/progress | Room ownership, encounters, transitions, gate access, minimal notification UI and atomic persistence. Keep morality rules centralized and independent of presentation/loot RNG. |

These are integration directions, not an implementation plan with fabricated file paths or a claim that Chaos exists. Inspect current code, open PRs, and the actual world graph again when the task begins.

## 7. Delivery sequence and acceptance

**Status: planned.** No new gameplay, world map scene, icons, faction job or settlement is delivered by this document.

1. Complete the charter's current stabilization/acceptance milestone. Implement a small pure signed-counter/event policy, save compatibility and deduplication, and the unobtrusive icons; verify caps, boundaries and rollback.
2. Deliver a real animal interaction + witnessed harm + rabbit rescue + traveler rescue playable slice in existing wilderness. Verify actual physics, visibility and deduplicated acts, including repeat visits and save/reload.
3. Add friendly-town responses, gates, outlaw-specific neutrality and a real membership job. Verify boundary changes in both directions, entry/exit/reload, halo/horns identity and one-time rewards.
4. Add wilderness bounties with +20/+40 escalation, physical hidden road and a complete outlaw settlement with original art, vendors and objectives. Test a complete path to +50 and redemption without entering a friendly town. Do not ship disconnected placeholder spaces.
5. Owner review of gameplay, balance, audio/visual presentation and world-map placement before expanding. Implement further heroic tiers only after their design is approved.

Required regression cases: old save starts at 0; clamp to both caps; two or more witnesses count once; obstructed or rear-only witness does not count; no damage from safe handling; lethal hard impact resolves once; no repeat rescue credit; environmental/non-player harm does not blame the player; exact +10/+11/+20/+30/+40/+50 and -10/-11 transitions in both directions; icon fade and endpoint behavior; outlaw vs ordinary enemy hostility; no duplicate item claims; bounty cooldown/cleanup; no gate or reload softlock; actual -50 to +50 persistence and wilderness redemption. Verify in real Godot F5, not just a synthetic fixture. Keep ordinary item collecting, approved assets and saves intact.
