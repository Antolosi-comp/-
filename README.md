# Coastal City — Stage 1

A Godot 4.3+ project foundation for an original coastal open-world game. The bootstrap scene uses Compatibility rendering; platform presets are outside Stage 1.

Open project.godot in Godot and run the project. Esc toggles pause. WASD and arrow-key actions are registered for future gameplay. The settings singleton persists master volume in Godot's user directory.

## Validate

    godot --headless --editor --path . --import
    godot --headless --path . --script res://tests/smoke.gd
    godot --headless --path . --quit-after 5

## Package

From the Git checkout, commit project changes before running:

    python3 tools/pack_zip.py --stage 1

The ZIP is written to releases/gta6_godot_stage_1.zip. It excludes Git metadata, editor caches, generated builds, and untracked files. To run the archived project, extract it and import project.godot.
