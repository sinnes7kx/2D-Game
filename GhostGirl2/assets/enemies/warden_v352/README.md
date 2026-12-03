# Complete Warden animation pack v361

The PNGs are delivered in the separate GhostGirl_Warden_v361_Complete_Animation_Pack.zip. Extract it at the repository root, not inside GhostGirl2, and open the project in Godot to import the assets. The manifest lists their exact SHA256 values.

- Base: four columns, four directions, 1024 x 1024.
- Seven actions: eight columns, four directions, 2048 x 1024 each.
- Cell: 256 x 256. Rows down, right, up, left.
- Idle, walk, guard and hit: 128 added cells, derived by image interpolation and foot-anchored deformation from the approved original painted atlas. These are not new individually painted poses.
- Slash, evade and death: previous action sheets, unchanged.
- Distinct Greatblade and Pike weapon/armor art still needs production.

Strict local art test, after import:

    godot --headless --path GhostGirl2 --script res://tests/warden_art_v361_smoke.gd -- --require-warden-art

Source-only checkouts retain the existing fallback art. Do not treat a successful optional-resource check as proof of the complete art installation.
