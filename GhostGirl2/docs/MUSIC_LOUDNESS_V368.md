# Music loudness calibration v368

Measured the original PCM WAV files from the repository at bc871ba581fe9ab4320f4504431168362b2e1df8. All five are mono 16-bit, 16 kHz. Analysis uses 400 ms non-overlapping RMS blocks, drops blocks below -60 dBFS, then excludes blocks more than 10 dB below the preliminary active mean. This is a practical RMS proxy, not a standardized LUFS or listening test. Natural note dynamics and silence are unchanged.

| Track | Source active RMS dBFS | Peak dBFS | Fixed trim dB | Adjusted active RMS dBFS |
|---|---:|---:|---:|---:|
| Lanternhaven | -24.36 | -12.06 | 0.00 | -24.36 |
| Exploration | -16.70 | -3.61 | -7.66 | -24.36 |
| Woods | -16.32 | -3.61 | -8.05 | -24.37 |
| Depths | -16.59 | -3.61 | -7.78 | -24.37 |
| Ashen Catacombs | -19.32 | -6.38 | -5.04 | -24.36 |

Reference choice: preserve the established quiet town track and attenuate louder scores; the user's existing music setting remains the sole common volume control. No WAV modification, runtime analysis or additional audio player. The existing base gain, playback positions, loops, transitions and ambience settings are preserved. Re-measure if any score WAV is replaced. Runtime listening remains necessary: environmental masking and different arrangements may affect perceived loudness even after RMS matching.

The later Sanctum reprise, *The Last Vigil*, measures −25.26 dBFS active RMS and −10.17 dBFS peak using the same method. Its −0.60 dB runtime trim leaves active passages about 1.5 dB below the surrounding Catacomb score. Godot verifies routing and loop playback. Listening in the live mix remains open.
