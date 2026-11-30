# Coastal City — Stage 4

Open `project.godot` in Godot and run the main scene. Play as Mara or Nico; they keep independent position, camera angles, inventory data and stance during the session. Save/load across sessions and an inventory UI are not included. The background pedestrian is still static.

| Action | Keyboard / mouse | Gamepad | Touch |
| --- | --- | --- | --- |
| Move / look | WASD or arrows / mouse | Left / right sticks | Left joystick / right-side swipe |
| Walk / sprint | Hold Alt / Shift | Partial stick / hold L3 | Partial joystick / hold SPRINT |
| Jump, vault or rise in water | Space | A (south) | JUMP / RISE |
| Crouch / stand | Ctrl | B (east) | DUCK / STAND |
| Shoulder camera / Bodycam | C | RB | CAM |
| Switch Mara / Nico | Tab | Y (north) | HERO |
| Enter or exit coupe / buy item | E | X (west) | USE |
| Handbrake / drift (in coupe) | Hold Space | Hold A (south) | Hold BRAKE |
| Pause / resume | Esc | Start | II |

Jump toward the low crate beyond the south sidewalk to vault it. Follow the ramp south of the block into the test lagoon to swim. The shoulder camera retracts near walls. The original Stage 2 overview is available by running `scenes/world/test_block.tscn` directly.

The touch overlay appears automatically on mobile or on touch-capable displays. Run `godot --path . -- --touch` to display it on a desktop. Verification uses simulated multitouch and gamepad events; physical mobile devices and gamepads have not been tested.

## Drive or visit Tideline Market

Approach the orange coupe just north of Mara's starting spot. Use the interaction prompt to enter, then use the movement controls to steer, accelerate and brake/reverse. Hold the handbrake while turning to drift. **C** switches between chase and hood cameras. Slow down before stepping out; the game checks both sides for a clear exit. Hard collisions bend the hood, darken the paint and reduce top speed. The engine synthesizes its own audio as speed changes.

Across the street, walk through the open doorway under the striped awning. Buy a **$5 snack** at the checkout or **$3 water** from the coral vending machine. Each hero starts with $20 and keeps their own purchases for the session. Items are not yet consumable.

## Asset pipeline

The eight procedural models (road, sidewalk, three building styles, palm, car and pedestrian) ship as 24 GLBs. Regenerate with Blender 4.5:

    blender --background -t 2 --python-exit-code 1 --python tools/blender_gen/generate.py

Visual LODs are authored at 0–34 m, 34–57 m and 57 m+. The LOD0 GLB contains a simplified collision-only proxy (Godot's -colonly suffix), which stays active at all distances. The meshes use UVs and flat materials; the exporter selects WebP for textures if added later. No downloaded assets are needed to build or run the block.

For optional external assets, verify the license on the source page first, then use the direct HTTPS asset link and a trusted SHA-256. The downloader preserves author, source, license and conversion notes alongside the output:

    python3 tools/asset_downloader.py --help

The downloader accepts self-contained GLB, geometry-only OBJ (converted using Blender), and PNG/JPG/WebP textures. Imported third-party art should be reviewed separately before distribution.

## Validate and package

    godot --headless --editor --path . --import
    godot --headless --path . --script res://tests/smoke.gd
    godot --headless --path . --script res://tests/block.gd
    godot --headless --path . --script res://tests/player.gd
    godot --headless --path . --script res://tests/activities.gd
    python3 -m unittest discover -s tests -p 'test_*.py'
    python3 tools/pack_zip.py --stage 4

Commit the project changes before packaging. The archive is written to releases/gta6_godot_stage_4.zip; it excludes Git metadata and editor caches. Extract it before opening project.godot.
