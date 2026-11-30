# Level-up presentation foundation

The supplied levelup.gdshader (Level Up / Heal Light Pillar, Pixel Dreamer Studio, labeled MIT in the supplied header) is installed under assets/effects/levelup.gdshader. Attribution remains. Only shader-code changes: unshaded rendering and abs() around two signed squared ring distances (negative-base pow is undefined in GLSL). No additional source/license URL was supplied.

Debug builds: F5, open Debug / Admin, press **Preview level-up effect (test only)**. This plays a gold/ivory pillar anchored to the live actor's feet and a single non-positional bell chord. It creates no XP, actual level, reward or save change. A repeated request while active returns the existing node, with no extra cue. Progress advances 0 to 1 over 1.9 seconds and the effect frees with the actor or at expiry. Low profile reduces rect dimensions, energy, ring count and sparkle density. The shader does not read the screen. The cue obeys the existing sound setting, including mute, and is separate from the combat voice pool.

When character progression exists, invoke preload("res://scripts/ui/level_up_effect.gd").play_on(actor) once following a successful durable level gain. Never on load, debug XP or rejected writes; multiple levels in one transaction should use one presentation. The XP milestone remains open.

The two original offline 32 kHz mono 16-bit PCM WAVs: 1.8 s ascending D/F/A bell chord with decaying upper partials, short attack and end fade; 0.38 s layered wood snap with four staggered crack transients, filtered seeded noise and a falling low resonance. Neither uses external recordings or gameplay RNG. No live synthesis; auditory balance remains untested.

The optional uploaded Procedural Idyllic Slash shader (Ali 2025, MIT header) is a configurable polygon/polar/material system, not a configured one-shot arc. Its default preset is a triangle and its chromatic aberration path is explicitly expensive. Existing attack animations already contain aligned slash artwork. Defer until a restrained preset is visually verified against actual attack timing/directions and can replace rather than duplicate existing trails.

Source integration only. Existing registered v194 audio and town/road presentation smoke scripts have added assertions. No Godot renderer, shader compiler, headless suite, interactive F5, save migration or older GPU test was run here. Verify effect at progress 0, mid and 1, full/low profiles, repeat prevention and mute, as well as road texture transitions and existing combat.
