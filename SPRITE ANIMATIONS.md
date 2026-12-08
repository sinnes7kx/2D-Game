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


## COMPREHENSIVE ANIMATION FALLBACK SYSTEM

Every supported character, direction, action, weapon family, skin and equipment combination must resolve to a valid animation or a safe compatible presentation. Missing art must never crash the game, leave an invisible character, freeze the controller or introduce unintended combat behavior.

### Resolution order

1. Exact character, action, direction, weapon and skin animation.
2. Same character, action, direction and weapon with the default compatible skin.
3. Compatible animation within the same weapon/grip family, retaining the actual equipped weapon and correct hand anchors.
4. Closest compatible direction of the same action, with deterministic tie-breaking; mirror only explicitly approved symmetric artwork and attachment data.
5. Explicitly registered action-specific fallback from the table below.
6. Last-resort validated neutral pose for the current character and equipment, with a diagnostic warning. Never use an unrelated character or weapon. A neutral emergency pose is not an acceptable production substitute for missing locomotion or combat art.

Reject missing, empty, corrupt or incompatible animations, invalid frames, incorrect pivots, missing attachment data and unsupported mirroring. Validate fallback chains at load time; prevent cycles and bound resolution depth. Pre-cache resolved animations where practical.

### Required fallback coverage

| Animation state | Safe fallback |
| --- | --- |
| Idle / breathing / armed idle | Compatible directional idle or validated neutral pose |
| Walk / run / sprint / start / stop / turn | Compatible directional locomotion, with speed and stride synchronization |
| Crouch enter / hold / walk / exit | Compatible crouched poses or authored crouch transitions; preserve height and stance |
| Dodge / roll / backstep | Compatible evasive action with correct direction and recovery |
| Jump takeoff / ascent / apex / descent / landing | Compatible phase-specific airborne or landing poses; preserve actual ground state |
| Light attack / combo / charged heavy attack | Compatible authored attack from the same grip family and attack geometry, with verified timing; otherwise suppress misleading weapon effects and use safe emergency presentation |
| Charge start / hold / release / cancel | Compatible charge or ready pose and recovery; never loop a release indefinitely |
| Ranged aim / draw / release / reload | Compatible weapon-specific pose and release timing |
| Spell cast / channel / release | Compatible casting pose, respecting channel and release phases |
| Block / parry / riposte / counter | Compatible defensive or counter pose; never grant extra invulnerability or hits |
| Hit reaction / stagger / knockback / stun | Compatible reaction or held stun pose with safe exit |
| Death / defeat / revival | Compatible terminal pose or revival presentation; never fall back to a living idle while dead |
| Equip / unequip / swap / sheath / draw | Compatible transition or immediate valid equipped pose |
| Interact / pickup / use item / heal / emote | Compatible interaction or neutral pose with guaranteed completion |
| NPC and enemy movement / attacks / special abilities | Character-specific compatible fallbacks following the same rules |

Extend this registry whenever new animation states, weapon families or character types are introduced. Distinct directional art remains the production target; fallback is a reliability measure, not a replacement for authored frames.

### Controller and presentation guarantees

- Gameplay state, movement, collision, stamina, damage, hit windows, cooldowns and invulnerability remain authoritative and independent of fallback artwork.
- Never fire duplicate gameplay events when changing animation, restarting a clip or resolving a fallback. One-shot actions must complete or cancel safely even when animation signals are absent.
- Preserve root/pivot, full-body proportions, facing, equipment visibility, grip, layering and cosmetic identity. If attachment data is invalid, suppress the invalid visual layer rather than showing the wrong weapon.
- Only show attack trails and effects when compatible trajectory and timing metadata exist; never invent a generic mismatched arc.
- Preserve normalized gait phase on compatible locomotion transitions and avoid repeated animation restarts every tick.
- Log missing animation keys and chosen fallbacks once per distinct issue, with a development coverage report identifying missing production art.

### Fallback acceptance tests

Test every registered action and all eight directions across supported character and equipment families. Deliberately remove animations, frames and attachment data; test invalid keys, missing skins, unsupported mirrors and cyclic fallback mappings. Verify visible stable characters, correct weapons, safe state completion, no duplicate gameplay events, no indefinite locks, and unchanged combat behavior. Report actual Godot runtime results separately from static validation.
