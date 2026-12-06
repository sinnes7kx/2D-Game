# Bow charge, weapon eligibility and neutral combat

Owner feedback: bow spins freely, heavy bow draw shows an old body, non-wands roll wand stats, enemies stall at close range, wildlife and NPCs cannot be killed.

- All longbows use the forged visual rig. Rendered bow axes are limited to ±30 degrees about the current measured wrist/body pose. World shot heading, damage, stamina, and cooldowns are unchanged.
- Prefer staged, wrist-matched diagonal heavy bow art instead of a reused cardinal side body. This is existing artwork, not newly authored draw cells. Cardinal and airborne heavy bow painting remains outstanding.
- New physical weapon affixes exclude spell power, cast speed and charged spell power; existing saved rolls and explicitly designed bow projectile modifiers are retained.
- Ordinary hunters can start a telegraphed attack at point blank; wraiths stop rushing during cooldown, overlapping wraith hits retain line of sight checks, blocked occultists can commit, pike retreats get a cooldown.
- Ambient wildlife (moths, hares, crows, foxes), town cats and town resident actors have separate neutral target groups and hurtboxes. Direct player melee, arrows/bolts, wand shots, thrown daggers, Moonfall, Grasping Roses and ground relic attacks use the new target rules. No enemy encounter membership or loot. Neutral death disables interaction, movement and hitboxes, fades the actor and lasts until the room is reloaded; this is intentionally not permanent so town services can recover. No new death art or aggression/reputation system.
- Other bespoke NPC actor classes and all special skill paths have not been exhaustively audited.

## Regression checklist
1. Run `godot --headless --path GhostGirl2 --script res://tests/bow_affix_neutral_smoke.gd` and the existing mirrored_melee_bow_smoke.gd.
2. Hold heavy bow and sweep aim in a full circle while standing and airborne. Verify the rig stays on the wrist, no legacy side pose on diagonals, correct actual release direction and uninterrupted charge time.
3. Generate rare weapons of every style and verify spell-only affixes are absent from physical weapons. Verify older explicitly saved rolls and bow-specific projectile modifiers survive.
4. Push against wraiths, occultists, pikes, ordinary hunters, and corners; verify attack tells occur without enemy overlap stalls.
5. Kill a hare, crow, cat and a town resident using melee, arrows and wand. Verify wall obstruction, one death, non-interactable state, no encounter/loot changes; exit and re-enter to restore services. Check hidden/scheduled residents cannot be damaged.
6. Verify player-only damage does not change hostile lock-on, parry or sneak targeting. Test full project in its target Godot version before merging.

No Godot executable available in the editing environment; tests are committed but unexecuted.
