"""Blender background helper: export selected mesh objects as one GLB.
Run: blender -b source.blend --python blender_batch_export.py -- --out ../exports/device.glb
This is an example utility; it does not run as part of the game build.
"""
import bpy, sys
from pathlib import Path

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
out = Path(args[args.index("--out") + 1]).resolve() if "--out" in args else Path("exports/model.glb").resolve()
out.parent.mkdir(parents=True, exist_ok=True)
selected = [o for o in bpy.context.selected_objects if o.type in {"MESH", "EMPTY"}]
if not selected:
    raise SystemExit("Selecione ao menos um objeto Mesh/Empty antes de exportar.")
bpy.ops.export_scene.gltf(
    filepath=str(out), export_format="GLB",
    use_selection=True, export_apply=True,
    export_materials="EXPORT", export_texcoords=True,
    export_normals=True, export_tangents=True,
)
print(f"GLB exportado: {out} ({len(selected)} objetos selecionados)")
