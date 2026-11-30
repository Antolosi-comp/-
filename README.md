# Coastal City — Stage 2

Original low-poly coastal art block for Godot 4.3+ (verified in 4.6.1, Compatibility renderer). Open project.godot and run: **C** switches between the overview and street cameras; **Esc** pauses/resumes. Stage 1 autoloads and bootstrap remain available. The parked car and pedestrian are static models, not playable characters or vehicles.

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
    python3 -m unittest discover -s tests -p 'test_*.py'
    python3 tools/pack_zip.py --stage 2

Commit the project changes before packaging. The archive is written to releases/gta6_godot_stage_2.zip; it excludes Git metadata and editor caches. Extract it before opening project.godot.
