# Quarry Market camera study

The owner approved the dark quarry market concept from the Chaos preview and requested a playable version of its low, oblique camera. Use this scene as the visual reference when revisiting that idea. The market should read as a place built into a quarry, with rough cobbles, plum canvas stalls, timber galleries, small amber light pools and a dark tunnel leading deeper. The character should sit below the middle of the screen while the camera leaves room to see the route ahead.

## Run the study

Open `scenes/experiments/quarry_camera_study.tscn` in the Godot editor and press **F6**. Move with WASD or the arrow keys. The study also launches directly from the project directory.

```sh
godot --path GhostGirl2 res://scenes/experiments/quarry_camera_study.tscn
```

## Implementation

- `quarry_camera_study.tscn` owns the illustrated street, the walkable boundary, the actor and the camera. The exterior plate is an original generated texture based on the approved concept, composed for an empty, traversable lane.
- `quarry_camera_study.gd` reuses the established Ghost Girl frames and grounded acceleration. It applies a perspective scale and shorter projected strides uphill. The camera eases after the actor, looks ahead up the street and clamps to the illustration.
- Keep the art and camera experiment isolated from the main world while the owner evaluates readability. The study contains one walkable exterior with no save handling. Angled depth comes from the fixed perspective plate plus live 2D movement and scaling. It is not a rotatable 3D camera.

## Possible Chaos connection

The quarry could become the outlaw settlement entered at 30 Chaos, as proposed in the Chaos preview. The missing courier and supply run through the quarry are candidate objectives. This camera study provides the art and traversal reference only. The Chaos system, town access rules and objectives still need their own gameplay implementation and acceptance.

## Verification

Godot 4.7.2 rendered a walk up the market and toward the bend. An input-driven check verified forward and diagonal travel, camera tracking, depth scaling and collision at the edge of the walkable area. The isolated study remains open for art and camera feedback before any main-game integration.
