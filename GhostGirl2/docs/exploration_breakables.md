# Exploration destructibles

Adds 24 ordinary room-local breakables: two oak crates, two iron-banded barrels and two rubble piles in each of Moonthorn Woods, Briar Hollow, Reliquary Path and Blackbrick Court. Existing Lanternhaven and Westwood Road props remain unchanged. No new art claimed; uses installed textures, shared capped impact FX and existing audio. Wood remains 8 durability, rubble 14; ordinary weapon contact and rose-hook break behavior are shared, but fire ignition alone does not destroy stone. Props reappear on room reload and do not mint loot, grant XP, damage enemies, change quests or write saves.

## Source placement verification

- moonthorn_woods: 6 props, nearest positioned gameplay/spawn anchor 124 units, nearest authored wall rectangle 180 units (center to edge).
- briar_hollow: 6 props, nearest positioned gameplay/spawn anchor 117 units, nearest authored wall rectangle 147 units (center to edge).
- reliquary_path: 6 props, nearest positioned gameplay/spawn anchor 120 units, nearest authored wall rectangle 100 units (center to edge).
- blackbrick_court: 6 props, nearest positioned gameplay/spawn anchor 196 units, nearest authored wall rectangle 77 units (center to edge).

All new pairs are at least 60 units apart and use a 24-unit collider. Geometry checks are limited to authored rectangle walls and positioned scene anchors; do not infer actual painted walkability or runtime navigation from them.

## Testing

Registered `exploration_breakables_smoke.gd` once in the existing quick suite. It checks room counts, seed uniqueness, spawn/portal clearance, material tags, damage, ignition, hook break, one-time destruction, deferred collision release and cleanup. Assertions are not executed here. Run repository preflight and Godot headless smoke, then F5 all four rooms with melee, bow, wand and hook; review art alignment, route clearance, respawn, impact audio, performance and unchanged quest/loot access. No save migration required. PR #237 remains independent; this change targets main.

## Fragile vessels follow-up

Adds 16 more objects (eight urns, eight bottles) to the same four rooms, for 40 additional props in this PR. Original shaded SVG vessel sprites are interim artwork, not a finished painterly raster pass. Urns use 5 durability, bottles 2, both radius 15. Both use the shared damage/hook interface and stone contact tag, distinct ceramic/glass shards and cached deterministic shatter sounds. Ignition alone only breaks wood. All earlier scenery remains unchanged. No loot, quest, XP, home objects or saves touched.

New source placement checks:
- moonthorn_woods: 4 vessels, minimum 121 units to positioned anchors, 154 to wall rectangles.
- briar_hollow: 4 vessels, minimum 120 units to positioned anchors, 108 to wall rectangles.
- reliquary_path: 4 vessels, minimum 178 units to positioned anchors, 180 to wall rectangles.
- blackbrick_court: 4 vessels, minimum 235 units to positioned anchors, 77 to wall rectangles.

Updated registered smoke checks all 40 unique props, vessel durability, fragile radius, shatter dispatch, audio generation and ignition exclusion. Godot runtime/import, full preflight and F5 visual/audio assessment still pending. Future furniture, windows, chandeliers, hidden rooms and safe rare loot remain planned.
