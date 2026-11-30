# Regional gothic art direction

Owner request: areas after the woods and town should change art direction to fit Ghost Girl's theme. This is not a request to discard existing approved character or room art. Keep warm village lanterns and misty woods as the contrast, then deepen the architectural and material identity of later zones.

| Area | Art direction |
| --- | --- |
| Moonwake Crypt / Crypt Gallery | Weathered limestone, burial niches, old bronze, dim candle pools and carved memorials. |
| Sanctum / cloister | Tall pointed arches, pale moonlit tracery, worn flagstones and restrained ivory accents. |
| Garden paths / glasshouse | Overgrown black iron, dying roses, dark reflective water and fractured glass. |
| Briar Hollow / Weeping Brook | Tangled roots, dark damp rock, silvery water and weathered ruins. |
| Later Sepulchres | Three separate material/composition identities: burial nave, rose mosaic, slate compass. |
| Hollow Veil Moor | Retain approved original painting; consider only compatible independent props and localized effects. |

## Initial implementation
Three original offline raster-rendered 800×600 indexed PNG backgrounds replace flat SVG references in the Sepulchre scenes. Authored distinct tile sizes, orientations, inlaid motifs, niche compositions and local candle pools. No external imagery or recolored/mirrored room assets. Raster textures are procedurally authored, not hand-painted concept art. They retain the 1600×1200 logical world by sprite scale 2 and explicit camera-size metadata; other rooms keep their existing camera behavior. All scene nodes except the background resource and its presentation properties are unchanged. Existing SVGs retained. No gameplay, enemy, loot or save changes.

Added assertions to existing v266 smoke for resource identity, logical extent, origin, depth and spawn position. Generated PNG dimensions, palette variation and previews checked. Godot import, camera traversal, readability during encounters, art quality at actual zoom and runtime performance are not yet verified. Do not mark the visual milestone complete.

## Moonwake eastern armory and Sanctum exhibition

The existing armory was a geometry-only `_draw()` backdrop. It is now one separately authored offline raster texture with worn staggered limestone slabs, chipped mortar joints, two distinct carved moon/rose mosaics, six pointed north-wall recesses, aged glass and recessed eastern candle niches. The original seam overlap (-42), wing width (1310), height (1590), position (2290,0), z-index (-49), eight setting rings, collision and gameplay remain intact. The main crypt painting is retained. The PNG is 676×795, scaled 2× to its original logical extent; no added per-frame shader or particles. The original draw code is available in Git history.

Six existing Sanctum displays now share a transparent 216×374 raster tabernacle: pointed arch, restrained black-marble texture, carved rose relief and weathered bronze edging. It renders in a 108×187 logical rectangle without changing the model anchor, caption, provenance, rarity illumination, stored item ownership or interaction. Original room paintings and foreground layers are preserved. No new rooms or full painted backdrop replacements claimed. Existing v207 synthetic smoke assertions extended for raster dimensions, alpha, seam geometry and original background path; not executed. Actual visual blending with original room art and older hardware performance remain unverified.

## Crypt Gallery rose chimes and Cloister moon seal

Two original offline raster-rendered RGBA prop textures replace the flat puzzle symbols in these existing painted rooms. The Gallery's three hookable chimes share a 128×160 aged bronze bell with an engraved rose, drawn in a 64×80 logical rectangle at the existing hook origin. Sequence dots, completed-state arc, flash, audio, hook collision and relay code remain. The Cloister's 192×192 engraved moonstone/quatrefoil plate is drawn at 96×96 logical pixels, with active glow retained. The plate's texture is an optional scene property; other rooms keep their former presentation. These are procedural material-textured prop assets, not newly hand-painted room backgrounds. Existing paintings, foreground canopies, collider shapes, portals, item and puzzle persistence are unchanged.

The existing registered v266 smoke now checks artwork size, retained room resource paths, original chime sequence, positions and collision radii, Cloister plate position and default untextured behavior. Source checks and generated asset previews only; Godot import, headless, F5 visuals/readability and performance remain unverified. Crypt Gallery and Cloister are partial texture passes, not complete. Next: inspect additional remaining props, then Briar Hollow and Weeping Brook. No automated CI dispatched.
