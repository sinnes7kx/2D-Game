# Texture-backed combat VFX

Nine original 96×96 indexed RGBA-equivalent PNG textures with transparent edges, baked from deterministic multi-scale noise, light falloff and colored pigment ramps. No external samples or licensed assets. Runtime Sprite2D layers animate position, rotation, scale and opacity. Ember, lightning, poison, frenzy, blood, stagger, steel, dodge, halo. No per-frame raster generation. Original Rose Hook icon and painted atlas remain the source of truth; these textures do not replace them.

Burn and stagger use existing combat state. Other ailment textures remain available through the existing timed cosmetic cue API until gameplay producers are defined. No new damage or gameplay status rules.

The smoke fixture checks imported texture sizes, Sprite2D ownership, fade and hide, and each defensive effect variant. Visual acceptance requires live Godot playtesting.
