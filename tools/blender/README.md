# Blender environment asset library

Editable Blender workflow for original office, retail, and factory props used by EmpireCraft Tycoon.

## What it does

- Imports the existing approved GLBs: modern desk, executive chair, monitor, and premium smartphone.
- Keeps imported sources in a separate collection and does not overwrite them.
- Creates five original office props: keyboard, mouse, desk lamp, potted plant, and mug.
- Creates three original retail props: checkout counter, device display pedestal, and modular wall shelf.
- Creates three original factory props: assembly bench, server rack, and industrial robot arm.
- Exports each generated prop as an individual GLB 2.0 file into its matching `assets/models/` family.
- Saves an editable Blender scene to `tools/blender/output/empirecraft_office_library.blend`.

All new geometry is authored by this project. No third-party model is downloaded or silently bundled.

## Requirements and run

Requires Blender 4.2 or newer and the repository checkout. From the repository root:

    blender --background --python tools/blender/build_office_library.py

Open `tools/blender/output/empirecraft_office_library.blend` in Blender to inspect and refine the source and generated collections.

## Approval before shipping

The script exports new GLBs, but does not approve them for the game. Before adding them to the runtime catalog:

1. Inspect scale, pivots, normals, materials, and triangle counts in Blender.
2. Run the Asset Forge validator.
3. Register each asset in `tools/empire_asset_forge/catalog/assets.json` with license `Original`, origin `Created in-house`, and the generated file path.
4. Run `eaf.py validate`, `eaf.py approve <id>`, and `eaf.py export`.
5. Integrate only the approved assets that improve the relevant scene; preserve procedural fallback.
6. Run Godot headless tests, UI smoke test, Android export, and a physical-device visual/performance check.

The first integration should reuse the existing `AssetCatalog` and baked-mesh path where possible. Repeated props should share materials and be combined when practical to avoid one draw call per small object.