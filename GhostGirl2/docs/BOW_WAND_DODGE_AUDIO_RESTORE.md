# Bow, wand and dodge audio restoration

Owner correction: preserve the approved earlier sounds. The shared grounded-foley dispatcher introduced in bc871ba581fe was taking priority over existing renderers. Restore the former renderer routing for bow draw/nock/normal/heavy release, metal arrow contact, all five wand cues, dodge, evade and perfect dodge; return the ordinary dodge volume to -19 dB and restore the old charged-bow air layer. Keep the current movement, dodge invulnerability, stamina, cooldowns, damage, elemental effects and unrelated audio unchanged. Ordinary immediate bow attacks alone receive a new 115 ms dry string snap; partial heavy draws retain the old normal release. Perfect dodge uses the same legacy air-sweep sample as ordinary dodge at its existing event volume, not a new synthesized effect.

## Candidate external sound libraries

- https://opengameart.org/content/medieval-sound-effects-weapon-textures — CC0, recorded weapon textures; audition bow and handling sounds.
- https://opengameart.org/content/medieval-sound-effects-weapon-impacts — CC0, recorded weapon impacts.
- https://opengameart.org/content/magic-spell-sfx — CC0 spell candidates.
- https://opengameart.org/content/150-combat-sound-effects — collection lists CC0; confirm individual source provenance before importing.
- https://kenney.nl/assets/rpg-audio — CC0 game-ready RPG foley.

These are candidates, not imported or auditioned assets. Before adopting any sound, verify its individual license and author, preserve provenance and original license text, audition in actual combat, normalize levels, and avoid changing already approved cues. No paid assets or proprietary game rips. The immediate patch uses existing source renderers and one original light-shot cue only.

## Acceptance

Existing registered smoke tests extended for routing, cached streams and light-shot PCM. No Godot execution, acoustic audition, F5 or CI claimed. No save schema changes. Verify light/partial/full bow shots, wand cast/release/hit, normal dodge and perfect dodge during play before merging.
