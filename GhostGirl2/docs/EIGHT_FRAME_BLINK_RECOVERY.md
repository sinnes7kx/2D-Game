# Eight-frame animation follow-up: blink recovery

This is a small follow-up to draft PR #325. It leaves crouch and the separate hare draft #324 unchanged. It uses existing approved source art; no new painted poses or gameplay changes.

## Source inventory at parent e0715f9feee9bc6e102b13542b41523edef08267

The base `resources/ghost_girl_frames.tres` has 82 entries: 19 below eight frames (four 2-frame, five 4-frame, five 6-frame and five 7-frame), 50 eight-frame, three nine-frame and ten sixteen-frame. Three nine-frame wand idles repeat texture references. The extra-animation JSON has 236 eight-frame and 10 sixteen-frame entries, counting both texture lists and atlas frame_count. These are source counts, not a census of the final runtime SpriteFrames: installers, overrides and aliases can change the effective clips. Distinct resource references are not proof of distinct rendered artwork.

## Change

All four cardinal explicit blink clips now use source poses 01–07, then 00. Previously pose 07 was omitted. Split the old 06 recovery beat into equal 06/07 beats; the total weight remains 7 at 13 FPS, closed-eye beats and final neutral beat retain their original timing. No extra textures are loaded by this resource. The existing directional smoke fixture now verifies frame count, source order, pixel uniqueness, loop flag and timing. Repository tree inspection confirms 32 source files with eight different blob hashes per direction; runtime pixel assertions and rendered approval remain pending.

## Remaining work

- Inspect runtime-installed player clips, especially wand locomotion, hook launch/hold and throwing. Do not pad with repeated frames or remove existing longer authored sequences.
- Validate diagonal fallbacks and weapon/effect anchors in actual gameplay; diagonal idle can already substitute for a blink, so this patch does not claim eight dedicated directional blink clips.
- Continue wildlife after visual approval of the separate hare draft; crow, fox and moth need their own pose passes.
- Run the updated directional smoke and full suite under the project-targeted engine, then verify low-spec performance and natural in-game appearance. No engine execution or new render was performed for this follow-up.
