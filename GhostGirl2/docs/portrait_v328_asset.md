# Portrait asset v328

Place the supplied extracted atlas at `GhostGirl2/assets/ui/expressions_v328.png`. The user-provided artwork is supplied as a separate asset ZIP because the repository connector could not transfer the attached binary image bytes. The HUD detects the imported texture at runtime; existing shipped portraits remain usable until the new atlas is copied in.

Dimensions: 1440 × 768, 6 columns × 3 rows, 240 × 256 pixels per tile. Rows 0 and 1 contain five expressions each (neutral, shy, surprised, teary, worried; gentle, sad, determined, faint smile, eyes lowered), row 2 contains the six actual blink frames. No generated face substitutions or redraws. Blink interval 4.5–9.5 s, duration 305 ms, only neutral idle portrait. Injury/low-health and explicit expressions retain priority.
