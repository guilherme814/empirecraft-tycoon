# Blender office asset library

Editable Blender workflow for the Device Empire / EmpireCraft Tycoon office scene.

## What it does

- Imports the existing approved GLBs: modern desk, executive chair, monitor, and premium smartphone.
- Keeps imported sources in a separate collection and does not overwrite them.
- Builds five original PBR office props: keyboard, mouse, desk lamp, potted plant, and mug.
- Exports the new props as individual GLB 2.0 files into assets/models/office/.
- Saves an editable Blender scene to tools/blender/output/empirecraft_office_library.blend.

All new geometry is authored by this project. No third-party model is downloaded or silently bundled.

## Requirements and run

Requires Blender 4.2 or newer and the repository checkout. From the repository root:

    blender --background --python tools/blender/build_office_library.py

Open tools/blender/output/empirecraft_office_library.blend in Blender to inspect and refine the source collection and generated props.

## Approval before shipping

The script exports new GLBs, but does not approve them for the game. Before adding them to the runtime catalog:

1. Inspect scale, pivots, normals, materials, and triangle counts in Blender.
2. Run the Asset Forge validator.
3. Register each asset in tools/empire_asset_forge/catalog/assets.json with license Original, origin Created in-house, and the generated file path.
4. Run eaf.py validate, eaf.py approve <id>, and eaf.py export.
5. Confirm the objects are placed in OfficeScene and are included only where they add visual value.
6. Run Godot headless tests, UI smoke test, Android export, and a physical-device visual/performance check.

The first integration should use the existing AssetCatalog and baked-mesh path where possible, preserving the procedural fallback. Each prop is joined into one mesh before export to avoid one draw call per key or leaf.
