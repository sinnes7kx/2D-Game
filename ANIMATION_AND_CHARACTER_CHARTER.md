# Ghost Girl RPG — Animation & Character Development Charter

> **Current player-facing priority:** reconstruct and finish the character animation system before broad content or weapon expansion. Preserve the approved character identity, existing gameplay, item ownership and saves. Quality before quantity; finish before expanding.

## Repository and scope

- Repository: [sinnes7kx/2D-Game](https://github.com/sinnes7kx/2D-Game)
- Active Godot project: `GhostGirl2/project.godot`
- Intended location of this document: `GhostGirl2/docs/ANIMATION_AND_CHARACTER_CHARTER.md`
- Scope: Ghost Girl, friendly NPCs, enemies, bosses, familiars and applicable wildlife; movement, actions, weapons, skins, attachments and associated effects.

This charter supplements the [master roadmap](../../ROADMAP.md), [repository instructions](../../AGENTS.md), [development charter](../../DEVELOPMENT_CHARTER.md), [architecture map](CODEBASE_ARCHITECTURE.md) and [art reference guide](../art_sources/ART_REFERENCE_GUIDE.md). It specifies animation and visual acceptance requirements, not a new game or a replacement for existing working systems. Resolve conflicts with the canonical owner directives explicitly.

Ghost Girl is a painterly gothic-fairytale RPG centered on rare seeded item collecting, showcasing and eventual secure trading. Keep the Diablo II-inspired item hunt and accessible everyday PvE; more demanding combat and competition remain optional. Preserve existing item identity and ownership, equipment statistics, approved gameplay, resource paths, scene compatibility and save integrity.

This is a specification, not a claim that the listed animations, tools or tests are complete. The automation application and its task/status protocol are intentionally outside this document.

## 1. Before development: repository and visual reference gate

- Read the canonical documents above and relevant existing animation, weapon and fallback contracts. Inspect the current main commit, open PRs, installed assets and tests before editing.
- Resolve blocking parser errors, merge regressions, crashes and save-integrity issues first. Do not start a parallel controller, renderer, animation library or inventory system.
- Open and **visually inspect the actual image pixels** of approved references and currently installed production artwork. Filenames, dimensions, hashes, binary metadata and descriptions are not visual review.
- Inspect the full atlas and original-resolution crops of representative frames. Compare likeness, proportions, foot contact, perspective, grips and silhouettes. Inspect actual rendered game captures and animated loops when available.
- Use the approved southwest and southeast in-game idle artwork as the primary likeness references, with cardinal idle views for directional perspective. The owner's additional front/back/left/right, locomotion and sword sheets are references to reconstruct, not pre-approved production animations.
- Use the owner's ornate gothic scythe image as the craftsmanship reference for future weapons. Keep new owner-supplied reference files in the repository's `art_sources/` library, document their real paths in its guide and preserve the original files. Do not invent paths for images that have not yet been added.
- If actual image access is unavailable, record the blocker (`IMAGE_ACCESS_BLOCKED`) and defer reference-dependent artwork changes. Do not fabricate visual observations. Record which images were actually opened.

Related existing specifications: [Animation standard](ANIMATION_STANDARD.md), [Walking grounding](WALK_GROUNDING.md), [Animation fallbacks](ANIMATION_FALLBACKS.md), [Weapon motion standard](WEAPON_MOTION_STANDARD.md).

## 2. Approved appearance and production artwork

Preserve Ghost Girl's recognizable face, pale silver-lavender hair, dark expressive eyes, ornate gothic dress, painterly shading, taller silhouette, natural leg length and consistent head-to-body proportions. Preserve the distinct anatomy and visual identity of NPCs and enemies. Natural postural changes are encouraged; resizing or squashing the anatomy is not.

### Standard player atlas

| Property | Requirement |
| --- | --- |
| Canvas | 2048 × 1760 px |
| Layout | 8 columns × 8 directional rows |
| Frame cell | 256 × 220 px |
| Directions | N, NE, E, SE, S, SW, W, NW |
| Poses | Eight genuinely distinct authored poses per standard directional clip |
| Format | Transparent RGBA PNG; clean alpha edges |
| Alignment | Stable authored root, ground reference and frame origin |
| Import | Preserve existing directional row mappings, resource contracts and compatible import settings |

Do not assume historical atlases have the same row order. Verify actual mappings before replacing assets. The table lists required directions, not a new row order. Larger or multiple atlases, and different cell sizes for other characters, are allowed when necessary for long weapons, larger bodies or complex actions; never shrink the character to fit. Eight poses is a minimum quality baseline for applicable clips, not eight FPS. Longer sequences and deliberately weighted frame durations are allowed.

Reconstruct flawed motion in the reference and production sheets. Do not count duplicate poses, whole-sprite translations, scaling, stretching, static rotation, generic bobbing or unrelated action reuse as new animation. Component compositing is acceptable only if it yields genuinely articulated coherent poses; document the method accurately rather than calling composited art independently hand-painted. Preserve source files, clean frame boundaries, correct anatomy, consistent perspective, lighting and silhouettes. Never automatically trim or re-center frames using changing transparent bounds. Preserve accepted assets; remove obsolete playback routes only after compatible replacements are verified.

## 3. Full-body movement standard

Every locomotion frame must be a coherent full-body pose, not moving legs beneath a static torso.

| Body part | Motion requirement |
| --- | --- |
| Head | Subtle step-synchronized bob and natural stabilization; no exaggerated bouncing or changing facial proportions. |
| Shoulders and chest | Counter-rotation against the pelvis, directional lean and subtle idle breathing. |
| Hips and pelvis | Believable weight transfer over the supporting leg, rotation and natural lowering/rising. |
| Arms | Coordinated counter-swing; armed poses adapt to weapon weight and grip. |
| Hands | Anatomical placement, correct frame-specific grips and coordinated secondary hand for two-handed weapons. |
| Legs and feet | Distinct contact, load, passing and swing poses; stable planted feet relative to travel. |
| Hair, clothing, accessories | Restrained, delayed secondary motion and follow-through; stable attachment without flicker. |

Idle should include subtle breathing, blinking and secondary motion without moving the logical root or sliding the planted feet. Do not confuse intentional motion of body parts with accidental whole-sprite displacement.

## 4. Eight-frame walking cycle

Use a complete two-step cycle per direction. The second half reverses the supporting leg and coordinated arm swing. The following schematic represents the gait phases, not production artwork.

```mermaid
flowchart LR
    F1["1 Contact"] --> F2["2 Weight transfer"] --> F3["3 Passing pose"] --> F4["4 Foot lift / swing"]
    F4 --> F5["5 Opposite contact"] --> F6["6 Opposite weight transfer"] --> F7["7 Opposite passing"] --> F8["8 Opposite foot lift"]
    F8 --> F1
```

| Frame | Phase | Required physical pose |
| --- | --- | --- |
| 1 | Contact | Leading foot contacts the ground; the trailing leg completes the previous step. Arms and shoulders counterbalance the legs. |
| 2 | Weight transfer | Weight transfers to the supporting leg; knee bends to absorb the step, hips lower slightly, head and arms respond naturally. |
| 3 | Passing pose | Free foot passes underneath the body; supporting leg carries the load. Hip and shoulder rotation and arm movement continue. |
| 4 | Foot lift and upper-body movement | Free leg advances toward the next contact; supporting heel may lift, body rises subtly, hair and clothing follow. |
| 5 | Opposite contact | Opposite foot contacts the ground; leg and arm relationships reverse. |
| 6 | Opposite weight transfer | New supporting knee absorbs the step; pelvis, shoulders, head and arms coordinate with weight transfer. |
| 7 | Opposite passing pose | Other foot passes beneath the body; supporting leg carries the weight. |
| 8 | Opposite foot lift | Free leg advances and the cycle prepares to return seamlessly to frame 1. |

### Acceptance

- At least one foot supports the body during ordinary walking; running and jumping may have intentional airborne phases.
- During a planted interval, the foot must remain visually stable **relative to the world** as the gameplay body advances. In an in-place atlas, this requires appropriate backward foot travel relative to the sprite root, synchronized with actual movement speed.
- No skating, floor penetration, arbitrary floating, unnatural knee bending, discontinuous stride, changes in anatomy or jumps at the loop seam.
- Head, shoulders, chest, hips, arms and secondary motion participate naturally. A fixed root does not mean a frozen torso.
- All eight directional cycles maintain approved proportions, perspective and frame-specific weapon grip.

## 5. Root, controller and directional continuity

Gameplay movement and collision remain authoritative. Sprite frames never independently move the gameplay body. Use a fixed authored logical root and ground reference; do not hide alignment errors by changing frame origins or shifting the entire sprite between frames.

Stationary actions (idle, guard, charging, stationary casting, interactions and blocked movement) must not introduce unintended root displacement or pixel jitter. Allow genuine movement of limbs, breathing, hair and clothing relative to that root. Preserve intentional gameplay movement for approved dodges, jumps, knockback and traversal.

Preserve the existing WASD eight-direction controller, normalized diagonal speed, simultaneous keys, directional hysteresis, last valid facing and independent movement/aim direction where supported. Do not rewrite the controller simply to improve artwork. Keep existing gamepad/touch support where applicable.

### Collision-aware playback

Choose locomotion using actual resolved movement, not keyboard intent alone. When blocked or movement-disabled, transition to an appropriate stationary pose, retain facing and avoid walking indefinitely in place. Use a supported pushing pose only for actual pushing behavior. Resume locomotion naturally when movement becomes possible.

Preserve normalized gait phase and corresponding left/right foot phase across compatible directional or walk/run transitions. Avoid repeated clip restarts, sprite teleportation, resize, abrupt turn seams and direction flicker. Diagnose artwork alignment, sprite origin, camera movement, pixel snapping, interpolation and gameplay position separately.

## 6. Required action coverage

Author applicable directions and coherent phases for existing supported actions. Do not add a gameplay mechanic merely to satisfy this list.

| Action family | Required coverage and physical intent |
| --- | --- |
| Locomotion | Idle, walk, run, sprint, start, stop, turn; grounded cadence and smooth transitions. |
| Crouch | Enter, hold, crouch-walk, exit; natural knee, hip and torso bending, never squashed anatomy. |
| Dodge / roll / backstep | Anticipation, weight shift, acceleration, controlled recovery; preserve existing movement and invulnerability rules. |
| Jump / landing | Takeoff, ascent, apex, descent, ground contact, knee/torso impact absorption and recovery; retain actual ground state. |
| Melee | Armed idle/walk/run, light attack, supported combos, heavy anticipation, charge start/hold/release/cancel, impact, follow-through and recovery. |
| Defense | Guard, block, parry, riposte and counter; readable action and correct recovery. |
| Ranged / magic | Aim, draw, charge, release, reload, prepare, cast, channel and recover as appropriate. |
| Reactions | Hit, stagger, knockback, stun, death, defeat and revival; respect terminal states. |
| Interactions | Equip/swap/sheath/draw, pickup, carry, throw, interact, heal, item use and existing rose-hook/traversal/special actions. |

## 7. Physical weight and animation timing

Eight authored poses do not imply a fixed FPS or equal time per pose. Use appropriate action-specific frame weights. Idle is restrained and slow; gait playback follows actual speed and stride length; attack timing follows the existing authoritative action phase.

Physical weight comes from coordinated anticipation, loading of the supporting leg, center-of-mass shift, hip and shoulder rotation, acceleration, decisive active movement, follow-through and recovery. The character's hands and arms must react to the weapon's weight. Larger weapons require more visibly committed body mechanics, not merely larger effects or slower playback.

Synchronize rendered poses, physical weapon trajectory, sound, release, hit windows and feedback to the same action phase. Preserve existing stamina, damage, reach, charge thresholds, recovery and hit timing unless a separate gameplay change is approved. Do not invent new timing values solely to fit an animation.

### Light attack versus charged heavy attack

Light attacks should be responsive, precise and physically believable, with compact anticipation and appropriate recovery. Charged heavies show increasing tension, commitment, acceleration, meaningful impact and controlled recovery. Each must have a distinct weapon-specific motion and all required directional clips.

```mermaid
flowchart LR
    R[Ready] --> A[Anticipation] --> C[Charge preparation] --> H[Charge hold]
    H -->|Release| X[Acceleration] --> I[Active impact / release] --> F[Follow-through] --> Y[Recovery] --> R
    H -->|Cancel / permitted interruption| K[Safe cancellation / reaction] --> Y
```

The diagram is conceptual; charge phases may be separate clips and the existing action state machine controls the transitions. A hold loop must not repeatedly trigger release or damage. Heavy attacks do not automatically move the gameplay root. Use intentional movement only when existing mechanics require it.

## 8. Weapon-specific combat identity

Each weapon family must have a recognizable physical fighting style, not the same generic body animation with a different weapon attached. The following describes the intended visual identity, not authorization to change existing damage, attack profiles or balance.

| Family | Combat identity | Light attack motion | Charged heavy motion |
| --- | --- | --- | --- |
| Straight sword | Fluid, elegant, balanced | Controlled diagonal cuts and coordinated wrist motion | Committed sweep with hip/shoulder rotation and follow-through |
| Greatsword | Heavy, deliberate, powerful | Short weighted cut with two-handed grip | Pronounced preparation, full-body acceleration and deliberate recovery |
| Dagger / dirk | Fast, precise, responsive | Compact cuts or quick thrusts | Committed piercing or weapon-specific cut |
| Dual daggers / paired swords | Coordinated, agile | Alternating hand strikes with clear individual trajectories | Coordinated committed attack, preserving both grips |
| Scythe / reaper | Graceful, wide-reaching, rotational | Compact curved cuts following the real blade | Weighty rotational sweep with strong follow-through |
| Spear / trident | Reach, precision, positioning | Quick directed thrust | Deep committed thrust with coordinated hands |
| Halberd / polearm | Versatile, controlled reach | Appropriate thrust or cut | Committed sweep or thrust matching its actual blade geometry |
| Axe | Weighted, decisive | Compact chopping motion | Powerful overhead chop or sweeping cut |
| Hammer / maul | Heavy, physically impactful | Short weighted swing | Crushing committed strike, impact absorption and recovery |
| Twinblade | Rotational, coordinated | Controlled alternating cutting ends | Committed rotational action with both ends tracked |
| Bow | Delicate, precise, tension-driven | Quick draw and release | Full draw, sustained string tension, physical release and recoil |
| Crossbow | Stable, mechanical, deliberate | Aim and release | Supported charged/aimed release; appropriate reload |
| Wand | Elegant, supernatural, expressive | Quick casting gesture and projectile release | Concentrated magical charge and discharge |
| Staff | Grounded, ritualistic, expressive | Controlled casting or approved physical strike | Deliberate channel, release and recovery |

For every enabled family, verify eight-direction armed locomotion, light and heavy attacks, compatible defense/reactions and grip alignment. Bow draw/hold/release must animate the hands, shoulder and string, not reuse an unrelated melee or unarmed pose. Thrusts must read as thrusts. Do not reuse incompatible animations simply to fill a missing direction.

## 9. Weapon placement, layering and modular skins

Separate the authored body pose, physical equipment geometry, cosmetic presentation and gameplay statistics wherever practical. Reuse compatible body animation for different weapon skins only if actual grip, silhouette, geometry, occlusion and attack timing remain valid. Weapons with fundamentally different geometry or fighting style need dedicated presentation data.

Frame-specific metadata, where applicable:

- Primary and secondary hand/grip points; grip orientation and weapon rotation.
- Actual blade tip, cutting-edge geometry, impact point and projectile release position.
- Directional rendering depth, occlusion, handedness and visibility.
- Phase and trajectory information for visual effects.

Two-handed grips must keep both hands in believable contact. Weapons pass naturally in front of or behind the character according to the pose and facing. Never use approximate torso offsets instead of actual hand anchors. Avoid sliding grips, disappearing equipment, wrong weapons, unintended hand changes, detached ornaments and unrelated body clipping. For invalid attachment data, suppress the invalid layer rather than showing the wrong item. Preserve actual item identity and compatible skin selection.

## 10. Actual weapon-trajectory effects

Derive visual trails from the **actual rendered blade, edge, tip or impact trajectory for the specific direction and frame**, including weapon skin geometry and physical timing. Do not choose a generic crescent solely from class or light/heavy category.

| Motion | Effect requirement |
| --- | --- |
| Sword sweep | Wake follows the moving blade, direction and actual arc. |
| Scythe sweep | Wake follows the curved cutting edge, not a shaft-to-tip chord or detached generic crescent. |
| Spear thrust | Narrow forward motion, not a wide sweeping slash. |
| Blunt impact | Weight and appropriate contact response, not an unrelated blade effect. |
| Bow/crossbow | Match draw, release, recoil and projectile launch; do not invent a melee arc. |
| Light vs. heavy | Light effects stay restrained; heavier/longer wakes only when supported by real motion. |

Reject translation-only trails when a stationary weapon is carried through the room. Clear incompatible history on phase reset/restart, equipment change, interruption, occlusion, invalid trajectory or teleport. Bound trail lifetime and sample counts. Preserve actual heavy sweep length rather than mistaking legitimate tip travel for teleportation. Effects must not create additional damage, collisions or gameplay events. Only confirmed contacts may trigger hitstop, contact particles, impact sounds and hit-confirm feedback; misses must not fake contact.

## 11. Action interruption and recovery

Respect existing cancellation and gameplay rules for charge cancellation, damage interruption, allowed dodge windows, airborne attacks/landing, equipment swaps, stagger, stun, knockback, death, scene transitions, pausing and missing animation signals. Terminal states override ordinary presentation fallbacks. Ensure one-shot actions complete or cancel safely without depending solely on animation completion signals. Do not grant extra hits, invulnerability or movement because a clip changes. Never show a living idle while defeated.

## 12. Comprehensive fallback system

Every supported character/action/direction/weapon/skin/equipment combination must resolve to a valid compatible animation or safe state-compatible emergency presentation. Missing art must not crash the game, freeze input, hide the entire character or change gameplay behavior. Extend the existing resolver rather than duplicating it.

### Resolution order

1. Exact character, action, direction, weapon and skin.
2. Same character, action, direction and weapon with a compatible default skin.
3. Compatible animation within the same weapon/grip family, retaining the actual item and valid anchors.
4. Closest compatible direction of the same action, with deterministic tie-breaking; mirror only explicitly approved symmetric artwork and attachment metadata.
5. Registered action-specific fallback.
6. Last-resort validated, state-compatible neutral/emergency pose for this character and equipment, with diagnostic warning.

Reject empty, corrupt or missing clips, invalid frames, incorrect pivots, missing required anchors and unsupported mirroring. Validate registered chains at load time, prevent cycles, bound resolution depth and cache resolved results where practical. Incompatible character, action phase, terminal state or weapon routes are forbidden. Missing production art remains a blocker; a neutral emergency pose is not an accepted replacement for real locomotion or combat art.

### Action-specific registry

| State | Safe compatible fallback |
| --- | --- |
| Idle / breathing / armed idle | Directional idle or validated neutral pose |
| Walk / run / sprint / start / stop / turn | Directional locomotion with speed and stride synchronization |
| Crouch enter / hold / walk / exit | Crouched pose or crouch transition preserving stance and anatomy |
| Dodge / roll / backstep | Evasive pose with correct direction and recovery |
| Jump takeoff / ascent / apex / descent / landing | Phase-specific airborne or landing presentation; retain ground state |
| Light / combo / charged heavy | Same compatible grip family and attack geometry with verified timing; otherwise suppress misleading effects and use safe state-compatible emergency presentation |
| Charge start / hold / release / cancel | Compatible charge/ready/recovery pose; never loop release indefinitely |
| Ranged aim / draw / release / reload | Weapon-specific compatible pose and release phase |
| Cast / channel / release | Casting pose respecting action phase |
| Block / parry / riposte / counter | Defensive/counter pose without additional hits or invulnerability |
| Hit / stagger / knockback / stun | Compatible reaction or held stun pose with safe exit |
| Death / defeat / revival | Compatible terminal pose or revival presentation, never living idle while dead |
| Equip / unequip / swap / sheath / draw | Compatible transition or immediate valid equipped pose |
| Interact / pickup / item use / heal / emote | Compatible interaction or neutral pose with guaranteed completion |
| NPC/enemy movement / attack / special | Character-specific compatible presentation with the same safeguards |

Gameplay state, movement, collision, stamina, damage, hit windows, cooldowns and invulnerability stay authoritative. Preserve facing, pivot, proportions, equipment identity, occlusion and hand contact. Never duplicate gameplay events on clip changes, restarts or fallback resolution. Do not restart a resolved animation every tick. Only enable trails with compatible trajectory and timing metadata. Log each distinct missing key and chosen fallback once; expose coverage gaps in development diagnostics.

## 13. Gothic weapon art and collectible appearances

The supplied scythe is the weapon craftsmanship benchmark: intricate gothic blackened and polished steel, finely engraved silver details, ornamental metalwork, elegant sharp silhouettes, convincing metallic shading, delicate runes and restrained magical illumination. Weapons should look like genuinely collectible artifacts. Avoid cartoonish geometry, flat vector artwork, generic recolors passed off as new designs and excessive neon that hides craftsmanship.

After the relevant animation foundation is approved, develop original designs across the existing weapon families: swords, greatswords, scythes, daggers, dual blades, twinblades, spears, tridents, halberds, axes, mauls, bows, crossbows, wands and staffs. Distinct silhouettes, blade shapes, guards, grips and materials matter more than quantity.

### Required asset deliverables (where applicable)

- High-resolution original master artwork and transparent gameplay sprite.
- Detailed inventory icon; material, engraving, rune and optional emissive masks.
- Grip/attachment coordinates, blade and cutting-edge geometry, handedness, depth and compatible animation mapping.
- Integrated in-game previews and seeded appearance compatibility.
- Original source files, documented creation method and provenance/license where relevant.

Extend the existing reproducible seeded appearance system, not a parallel item identity scheme. Potential appearance channels include blade silhouette, metal/material tone, gradients, engraving and rune placement/color, grip construction/wrapping, guards, pommels, ornaments, gemstones, edge glow and particle signatures. Apply similarly controlled layers for outfits, wings, trinkets and accessories. Only generate compatible combinations. Reuse approved animations where physically appropriate without compromising attachment quality.

Protect existing owned items, identifiers, rarity, affixes, stats, sockets, protection, collection/display state and saved cosmetic seeds. Cosmetic channels must not silently change gameplay power. Preserve any already authorized and balanced intrinsic gameplay properties. No unapproved item rerolls or migrations. Broad weapon expansion waits for the relevant animation gate.

## 14. NPC, enemy and boss personality

Apply equivalent full-body, directional, root, fallback and visual-quality standards to every applicable character. Do not force nonhuman creatures or other body types into Ghost Girl's anatomy or stride. Author species-appropriate poses and directions, using eight genuinely distinct poses per applicable clip as the quality baseline.

Friendly characters require natural idle, movement, turning and interaction. Heavy enemies require convincing momentum and weight transfer; agile characters should move with lighter, faster articulation. Bosses need distinctive movement and readable anticipation, active motion and recovery. Attacks must communicate real timing, without sudden unexplained damage or effects that hide missing poses. Preserve accessible ordinary combat and optional higher-skill challenges.

## 15. Animation inspection and performance

Extend existing production-connected development tools or the animation laboratory rather than building an unrelated mock. Support character, weapon, skin, equipment, direction and action selection; play/pause, frame stepping and adjustable speed; ground line and fixed root markers; hand/grip, blade edge, trajectory and hit-window visualization; onion-skin comparisons, atlas inspection, fallback diagnostics and coverage reporting. Review enlarged and at normal gameplay scale.

Use the actual production resolver, equipment renderer and installed animation resources. Cache compatible resolved animations and textures, avoid per-frame image processing and repeated SpriteFrames construction, avoid needless texture copies, bound particle and trail histories, and keep expensive diagnostics disabled during ordinary play. Preserve current performance settings and low-spec compatibility. Measure frame times, memory and load times before claiming improvements.

## 16. Verification and acceptance

| Gate | Required evidence |
| --- | --- |
| Reference review | Actual image pixels opened; installed and approved references identified; limitations recorded. |
| Structural validation | Atlas/cell dimensions, mapping, transparency, bounds, resource links, distinct poses, valid anchors, coverage and fallback chain validation. Hashes alone cannot prove animation quality. |
| Godot headless | Actual import/parser and relevant test commands executed using an identified engine version; results recorded. |
| Fallback faults | Deliberately remove clips, frames, anchors and skins; test bad keys, unsupported mirrors, cycles and absent completion signals. Verify visible stable characters, correct weapons, safe completion, no duplicate gameplay events or indefinite locks. |
| Gameplay | All applicable directions, gait/turn/blocked movement, crouch, dodge, jump/landing, charge/release, effects, interruptions, reactions, recovery and equipment changes. Protect existing behavior and saves. |
| Visual | Actual revised frame crops, contact sheets, looping previews and real Godot footage at game scale; verify anatomy, head/torso/leg coordination, contact, root, grips, layering, trajectories, timing and loop seams. |
| Performance | Representative frame times, memory and load time when making performance claims. |
| Owner acceptance | Owner approves the actual relevant animation family and in-game appearance before expansion. |

Record the actual repository commit, branch, engine version, commands, results, visual evidence and unresolved blockers in the PR or development handoff. Distinguish source implementation, static checks, Godot headless execution, interactive F5, owner approval and mainline integration. Do not treat authored but unrun tests as passes. Do not fabricate visual captures, results or benchmarks. If tooling or visual access is unavailable, mark the relevant gate incomplete.

## 17. Implementation priority

Work on one coherent animation family at a time. Use this sequence as the animation-specific execution order within the canonical roadmap, not a competing product roadmap. Keep minimum safe fallback behavior and save integrity throughout. Fix regressions before expansion.

| Priority | Milestone | Exit condition |
| --- | --- | --- |
| A00 | Stabilize existing build | Import, blocking regressions and relevant save-safe baseline verified. |
| A01 | Visual reference access | Actual approved and installed art inspected. |
| A02 | Player idle | Approved likeness, stable root and all eight directional idle poses reviewed. |
| A03 | Player walk | Eight full-body cycles with convincing planted feet, loop seams and upper-body motion approved. |
| A04 | Run and transitions | Speed synchronization, turns, blocked movement and gait continuity reviewed. |
| A05 | Fallback reliability | Fault-injection coverage, safe state completion and actual runtime checks. |
| A06 | Crouch, dodge, jump and landing | Natural anatomy, grounding/airborne phases and recovery approved. |
| A07 | Grips and attachments | Directional hand anchors, depth, weapon visibility and compatible skins reviewed. |
| A08 | Weapon combat | Reconstruct the verified priority families: heavy melee, bow light/heavy including charged/airborne release, guard/parry, then remaining attacks. Complete one family at a time. |
| A09 | Trajectory effects | Calibrate actual weapon effects against each accepted motion family, including hit/miss and interruption. |
| A10 | Gothic weapon designs | Add a small reference-quality collection of original designs and deterministic cosmetic variations after relevant player animation approval. |
| A11 | Friendly characters | Individual movement/interaction identity and compatible fallbacks approved. |
| A12 | Enemies and bosses | Distinct physical motion, readable attacks and safe state transitions approved. |
| A13 | Integrated acceptance | Regression, interactive gameplay, item/save integrity, performance and visual signoff. |

A07–A09 may be integrated per weapon family so that pose, attachment, trajectory and timing receive one coherent review. Do not defer essential fallback safeguards or hand alignment until their nominal milestone. New content remains paused while the current core reconstruction is incomplete.

## 18. GitHub development workflow

- Inspect current main and open PRs; finish or verify relevant pending work rather than stacking unverified duplicates.
- Work on reviewable branches and bundle related code, art, metadata, tests and documentation into coherent milestones. Keep source assets and resource identities stable.
- Use the existing manual, budget-safe CI policy. Run local Godot tests where available; do not automatically dispatch CI, push directly to main or merge without approval.
- In each PR, state the bounded outcome, affected actions/directions, reference images actually viewed, artwork method, changed assets, tests actually executed, visual evidence, compatibility risks and rollback plan. Link the relevant acceptance requirements from this charter.
- Keep the art reference guide and architecture documentation accurate. Mark unverified or incomplete work explicitly. Owner approval is required before declaring an animation family finished or advancing to broad expansion.

## Final directive

Ghost Girl must feel alive. Every step, movement, weapon swing, charged attack, dodge, jump, landing and interaction should reflect genuine craftsmanship and physical intention. The objective is not merely to produce more sprites: it is to create beautiful, coherent, reliable animations that make the existing game enjoyable to control.

**Preserve her identity. Reconstruct the flawed motion. Maintain physical consistency. Protect the existing game. Quality before quantity. Finish before expanding.**
