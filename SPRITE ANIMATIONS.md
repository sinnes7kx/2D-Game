## PLAYER CHARACTER AND FRIENDLY/ENEMY CHARACTERS.

## Frame 1 — Contact
The supporting foot makes contact with the ground.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## Frame 2 — Weight transfer
Body weight transfers onto the supporting leg. The head bobs slightly as well as her arms.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## Frame 3 — Passing pose
The free foot passes underneath the body. The head bobs slightly as well as her arms.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

##Frame 4 — Foot lift & upper body movement
The free leg advances toward the next contact. The head bobs slightly as well as her arms. A natural look.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## Frame 5 — Opposite contact
The opposite foot takes over the supporting role. 
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## Frame 6 — Weight transfer
Weight transfers naturally onto the opposite leg.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## Frame 7 — Passing pose
The other foot passes underneath the body.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## Frame 8 — Foot lift
The cycle prepares to return seamlessly to frame one.
Interactive schematic of the intended walking mechanics, not production character artwork. Select any of the eight frames.

## WORKFLOW
* MAINTAIN WEAPON PLACEMENTS / HAND PLACEMENT.
* MAKE SURE SHE DOES NOT MOVE A FEW PIXELS BETWEEN FRAMES WHEN IDLE/CANNOT MOVE.
* NEED SPRITES FOR CROUCHING, DODGING AS WELL AS JUMPING/LANDING.


## FULL-BODY ANIMATION STANDARD

Applies to the player character, friendly NPCs and enemies. Every locomotion frame must be a coherent full-body pose, not animated legs underneath a static torso.

- Head: subtle step-synchronized bob, without exaggerated bouncing.
- Shoulders and chest: natural counter-rotation against the pelvis, with direction-appropriate lean.
- Hips: believable weight transfer over the supporting leg.
- Arms: coordinated counter-swing; armed poses adapt to the weapon's weight and grip.
- Hands: maintain anatomically consistent grips and frame-specific weapon attachment points.
- Hair, clothing and accessories: restrained secondary motion with natural follow-through.
- Idle: subtle breathing through the chest and shoulders without root drift or pixel jitter.

## DIRECTIONAL LOCOMOTION AND ALIGNMENT

- Author eight distinct full-body frames per walking direction (N, NE, E, SE, S, SW, W, NW).
- Preserve approved head, torso and leg proportions throughout all actions.
- Use a consistent root/pivot and ground reference. Keep intentional body motion separate from accidental sprite displacement.
- Synchronize planted-foot motion with actual character speed to prevent foot sliding. Ensure seamless looping.
- Preserve weapon placement and hand contact in every frame.

## ACTION ANIMATIONS

- Crouch: bend knees, hips and torso naturally; never squash or shorten the character.
- Dodge: show anticipation, weight shift, acceleration and controlled recovery.
- Jump and landing: show takeoff, airborne pose, ground contact and impact absorption through knees and torso.
- Light attacks and charged heavy attacks: use weapon-specific full-body anticipation, weight transfer, hip and shoulder rotation, acceleration, impact, follow-through and recovery.
- Attack effects must follow the actual animated weapon trajectory and contact timing. Thrusts must not use generic sweeping arcs.
- Use direction- and equipment-compatible fallbacks for missing animations; never substitute an unrelated weapon pose.

## ACCEPTANCE CHECKS

Review all directions at normal gameplay speed and frame by frame in Godot. Check planted feet, loop seams, root stability, proportions, upper-body coordination, weapon grip and secondary motion. Test movement transitions and action recovery. Animation quality takes priority over new content. Do not mark runtime checks as passed without actually running them.
