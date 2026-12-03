# Rose Hook audio — mechanical hookshot-inspired redesign

Owner rejected the previous harsh synthesized steel-link audio. The redesign uses four original offline synthesized, pre-rendered PCM WAV assets (32 kHz, mono, signed 16-bit): spring-driven launch, double metallic latch, quiet damped ratchet loop and short retract/seat click. Zelda's Hookshot is a broad design reference for the recognizable mechanical snap and retract rhythm; no Nintendo sample, recording, melody, extraction or external asset is used. These are sound-design approximations, not recorded hardware or an auditioned recreation.

| Cue | Duration | Peak dBFS | RMS dBFS |
| --- | ---: | ---: | ---: |
| hook_cast | 0.24 s | -2.38 | -17.12 |
| hook_latch | 0.25 s | -3.48 | -20.25 |
| hook_reel | 0.56 s | -8.87 | -27.79 |
| hook_return | 0.2 s | -5.19 | -16.8 |

Decision: replace the old runtime synthesis for only the hook cues with imported WAVs, reuse the existing cached combat audio routing and hook-owned voice. Keep all other procedural Foley untouched. Launch and latch have lower mix gains; reel runs at -22 dB relative to the existing sound setting and uses short damped links, no high continuous carrier; the return uses its own nonlooping 200 ms cue, not an abruptly interrupted reel loop. Enemy yanks and static tree/switch latches do not sustain the reel. Existing pause, mute, cancellation and hook phase handling retained; no hook physics, controls, cooldown, stats, saves, loot, or unrelated music changes. The four samples total 80176 bytes including WAV headers; no first-use synthesis for them. Rollback: revert this PR; no migration required.

Validation: generated PCM header, duration, level and endpoints measured before upload; existing registered audio smoke expanded for import/routing/loop boundaries and peaks. Subjective listening and Godot runtime/import not available in this environment. Do not mark the audio polish complete until listening to short and long casts, latch, held reel, enemy/switch/tree targets, cancel, pause, mute, and scene change in-game. PR #295 owner standards read from its branch while awaiting merge; no roadmap edit in this audio fix to avoid overlapping its canonical standards patch.
