# Lanternhaven — player home

The existing northeast house from PR #236 is the player's home. Its three original 1200×800 room paintings, collision and portal routes are preserved. Press E while facing a nearby object, just like the town doors.

| Floor | Interaction | Effect |
| --- | --- | --- |
| Ground | Fireplace | Toggle existing animated flame and its arrow-fire eligibility; resets on room re-entry |
| Ground | Reading chair, table | Short atmospheric inspection text; no dialogue or new animation |
| Loft | Bed | Restore health, stamina and dew; no checkpoint change, no room reload |
| Loft | Desk, window | Read a short journal note or look outside |
| Cellar | Pantry storage | Open existing ordinary stash via its existing guarded UI |
| Cellar | Preserves, barrels | Short atmospheric inspection text |

No new loot, rewards, item identity, save fields or ownership records. No separate home inventory. Existing storage protections and transaction behavior are unchanged. Housing ownership, actual sitting/sleep poses, customizable furniture and physical item display remain separate roadmap work.

## Verification

The existing v242 hearth/road smoke now checks each home anchor against the authored walkable polygon and furniture polygons, checks prompts/groups, exercises the fireplace toggle and its arrow ignition group, and checks the hidden stash marker. It retains all previous tests. These assertions are authored, not executed in this environment. No Godot binary or network checkout was available here. Do not mark the feature runtime-verified until local preflight and Godot checks pass.

Manual F5: enter the northeast door, face each object and press E; toggle fire twice; test rest with partially depleted resources; go downstairs, open stash, move a disposable item both directions, close it and reload the game to verify exact item identity; walk away and confirm stash cannot reopen remotely; verify all exits and unchanged music. Check the home anchor alignment with the room painting, no interaction conflicts, and that no checkpoint moved or ground item disappeared after bed rest. Check old saves before release.
