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

## Briar Hollow and Weeping Brook localized props

Five new original offline procedural material-textured RGBA PNGs: root-wrapped bronze rose anchor and damp moss/silver stone anchor (144×144, rendered 72×72); Briar's weathered resonant bellstone (144×176, rendered 72×88); closed and opened rosewood coffers (144×144, rendered 72×72). The three Briar and five Brook anchor nodes retain the original interaction radius, origin, group, ring and motes. Briar's Bellstone retains the exact position, puzzle solutions, ice feedback, reward IDs, save and rollback logic. Four existing Briar chest instances retain their original loot and open state; both state textures are opt-in. Other rooms keep old drawing behavior. All original paintings, foregrounds, water traversal, collisions and portals remain. Assets are original procedural material renders, not new full paintings. No additional colliders, gameplay RNG or per-frame texture generation.

Extended existing registered v202 smoke with texture dimensions, original paintings, anchor counts and radii, bellstone identity and coffer state textures. Scene transformation was checked to be exactly reversible by removing the new resource/property lines and restoring load_steps. Asset previews inspected. Engine tests, import, F5, blending and older hardware performance remain unverified. All four regions now have localized partial prop passes; broader painted environment work (including Brook water art and actual animation of the painting) remains open.

## Shared shrine material pass

Original offline procedural RGBA art for ember rest shrines (144×144, logical 72×72) and Moonwake Frost Reliquary (176×208, logical 88×104). Weathered carved slate and aged bronze frame, with a separate faceted blue crystal. Existing flame, shadow, active ring, rotating frost glow, motes and learned-state dimming remain. No scene positions, collision, healing/checkpoint actions, interaction groups, discovery IDs, save schema or inventory changes. Shared script means existing ember shrines inherit the new visual. Existing registered v266 smoke extended for texture dimensions and default IDs. Static source comparison confirms the edits are limited to preload and draw code; Godot import/headless/F5 not run. Not a complete painterly replacement.
## Garden paths and Glasshouse localized material pass

Five original offline procedural RGBA prop textures: weathered wrought-iron rose hook rosette (144×144 at 72×72 logical units), dark iron and mauve glass timed-route lantern (128×160 at 64×80), and three distinct rose, lily and iris relief medallions (144×144 at 72×72). The original garden, arbor, bridge and Glasshouse paintings and foregrounds remain untouched. Nine existing anchors receive the opt-in garden material; all radii and positions preserved. Three existing bridge route lanterns retain order dots, illumination, cooldown, chime, flash and route logic. Three Glasshouse blossoms retain pink/white/violet identity even when active, with original lit rings and motes. Other puzzle token types and untextured blossoms retain their former draw code. No collision, portal, time limits, combat, loot or save change. Procedural material artwork, not new full paintings.

Five PNGs committed. Existing v292 smoke extended with room resource identity, anchor counts and radii, blossom texture paths and route lantern order. Four scene diffs checked exactly reversible by stripping presentation-only resource/property lines and restoring load_steps where present. Asset previews inspected. Actual import, Godot headless, F5 interaction and visual quality review pending. No automatic CI dispatched.

## Owner-directed dark art and indoor environments

The latest references are the amber Lanternhaven streetlamp and dark gothic architecture/prop sheet. Their textured surfaces, dark muted values, restrained floral ornament and selective amber lighting are the quality target. Earlier bright pastel props are concept/silhouette references only; no automatic tinting or bulk import. Complete UI first, then replace remaining flat world, HUD and item artwork with genuine detailed raster assets. Preserve dynamic text, meters, seeded colors and gameplay. A reusable interior kit should support distinct walkable town houses with original room compositions, valid reciprocal transitions, collision and y-sort. Start with a residence, study/shop and cellar as proposed candidates, not implemented rooms. No supplied sheets imported in this source-only UI slice.
