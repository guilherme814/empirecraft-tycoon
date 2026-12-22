#!/usr/bin/env python3
"""Build the original Device Empire office prop library in Blender 4.x.

Run from the repository root:
  blender --background --python tools/blender/build_office_library.py

Imports the four existing GLB source models, creates original props, exports only
the new props as individual GLBs, and saves an editable .blend scene.
"""
from pathlib import Path
import math
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = ROOT / "assets" / "models"
OFFICE_DIR = MODEL_DIR / "office"
OUTPUT_DIR = ROOT / "tools" / "blender" / "output"
BLEND_PATH = OUTPUT_DIR / "empirecraft_office_library.blend"

SOURCE_MODELS = (
    MODEL_DIR / "office" / "office_desk_modern.glb",
    MODEL_DIR / "office" / "office_chair_executive.glb",
    MODEL_DIR / "office" / "office_monitor.glb",
    MODEL_DIR / "devices" / "smartphone_premium.glb",
)

def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for block in list(datablocks):
            if block.users == 0:
                datablocks.remove(block)

def collection(name):
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    return col

def move_to(obj, col):
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    col.objects.link(obj)
    return obj

def material(name, color, metallic=0.0, roughness=0.48):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return mat

MAT_DARK = material("Graphite polymer", (0.035, 0.047, 0.065), 0.12, 0.34)
MAT_KEY = material("Keycaps", (0.12, 0.15, 0.19), 0.0, 0.52)
MAT_METAL = material("Brushed aluminium", (0.42, 0.49, 0.57), 0.78, 0.28)
MAT_GREEN = material("Leaf green", (0.055, 0.24, 0.13), 0.0, 0.72)
MAT_CERAMIC = material("Warm ceramic", (0.78, 0.72, 0.61), 0.0, 0.3)
MAT_SOIL = material("Pot soil", (0.12, 0.075, 0.045), 0.0, 0.9)
MAT_WHITE = material("Warm white", (0.82, 0.85, 0.9), 0.0, 0.38)

def finish(obj, name, mat, bevel=0.0):
    obj.name = name
    if obj.type == "MESH" and mat:
        obj.data.materials.clear()
        obj.data.materials.append(mat)
    if bevel and obj.type == "MESH":
        mod = obj.modifiers.new("Soft manufactured edges", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return obj

def cube(name, loc, scale, mat, bevel=0.0, col=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.object
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(obj, name, mat, bevel)
    if col:
        move_to(obj, col)
    return obj

def cylinder(name, loc, radius, depth, mat, col=None, vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc)
    obj = finish(bpy.context.object, name, mat, 0.008)
    if col:
        move_to(obj, col)
    return obj

def sphere(name, loc, scale, mat, col=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, location=loc)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(obj, name, mat)
    if col:
        move_to(obj, col)
    return obj

def export_object(obj, filename):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=str(OFFICE_DIR / filename), export_format="GLB",
                              use_selection=True, export_apply=True, export_materials="EXPORT")

def create_keyboard(col):
    parts = [cube("Keyboard_Base", (0, 0, 0.018), (0.43, 0.135, 0.025), MAT_DARK, 0.012, col)]
    for row in range(4):
        count = 14 if row < 3 else 11
        for key in range(count):
            x = -0.19 + key * 0.028
            y = -0.045 + row * 0.029
            width = 0.022 if row < 3 or key != 5 else 0.09
            parts.append(cube("Keycap", (x, y, 0.036), (width, 0.021, 0.009), MAT_KEY, 0.002, col))
    return parts

def create_mouse(col):
    return [
        sphere("Mouse_Shell", (0, 0, 0.028), (0.038, 0.061, 0.022), MAT_DARK, col),
        cube("Mouse_Seam", (0, 0.002, 0.049), (0.0018, 0.043, 0.001), MAT_METAL, 0.0004, col),
        cylinder("Mouse_Wheel", (0, 0.018, 0.05), 0.005, 0.012, MAT_METAL, col, 16),
    ]

def create_lamp(col):
    objs = [
        cylinder("Lamp_Base", (0, 0, 0.018), 0.075, 0.025, MAT_METAL, col),
        cylinder("Lamp_Stem", (0, 0, 0.115), 0.009, 0.19, MAT_METAL, col),
        sphere("Lamp_Shade", (0, 0, 0.22), (0.075, 0.075, 0.045), MAT_WHITE, col),
    ]
    objs[1].rotation_euler[1] = math.radians(-18)
    return objs

def create_plant(col):
    objs = [
        cylinder("Plant_Pot", (0, 0, 0.055), 0.07, 0.11, MAT_CERAMIC, col),
        cylinder("Plant_Soil", (0, 0, 0.112), 0.061, 0.008, MAT_SOIL, col),
        cylinder("Plant_Stem", (0, 0, 0.22), 0.006, 0.22, MAT_GREEN, col),
    ]
    for i in range(7):
        angle = 2 * math.pi * i / 7
        leaf = sphere("Plant_Leaf", (math.cos(angle) * 0.055, math.sin(angle) * 0.055,
                                     0.22 + (i % 3) * 0.025), (0.025, 0.012, 0.065), MAT_GREEN, col)
        leaf.rotation_euler[2] = angle
        objs.append(leaf)
    return objs

def create_mug(col):
    objs = [
        cylinder("Mug_Body", (0, 0, 0.045), 0.042, 0.085, MAT_CERAMIC, col),
        cylinder("Mug_Inner", (0, 0, 0.09), 0.032, 0.004, MAT_DARK, col),
    ]
    bpy.ops.mesh.primitive_torus_add(major_radius=0.027, minor_radius=0.006, major_segments=24,
                                     minor_segments=10, location=(0.044, 0, 0.052))
    handle = finish(bpy.context.object, "Mug_Handle", MAT_CERAMIC)
    move_to(handle, col)
    objs.append(handle)
    return objs

def join_asset(name, objects, col):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    obj.data.name = name + "_Mesh"
    move_to(obj, col)
    return obj

def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    OFFICE_DIR.mkdir(parents=True, exist_ok=True)
    clear_scene()
    sources = collection("SOURCE - Existing approved GLB models")
    generated = collection("NEW - Original office props")
    for path in SOURCE_MODELS:
        if not path.is_file():
            raise FileNotFoundError(f"Required source model not found: {path}")
        bpy.ops.import_scene.gltf(filepath=str(path))
        imported = list(bpy.context.selected_objects)
        for obj in imported:
            move_to(obj, sources)
        print(f"Imported existing model: {path.name} ({len(imported)} objects)")

    assets = [
        ("office_keyboard", create_keyboard(generated)),
        ("office_mouse", create_mouse(generated)),
        ("office_desk_lamp", create_lamp(generated)),
        ("office_plant", create_plant(generated)),
        ("office_mug", create_mug(generated)),
    ]
    for name, objects in assets:
        obj = join_asset(name, objects, generated)
        export_object(obj, name + ".glb")
        print(f"Exported: assets/models/office/{name}.glb")

    bpy.ops.object.camera_add(location=(3.8, -5.5, 4.0))
    camera = bpy.context.object
    camera.name = "Preview_Camera"
    camera.rotation_euler = (Vector((0, 0, 0.5)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = camera
    bpy.ops.object.light_add(type="AREA", location=(1.5, -2.5, 4.0))
    light = bpy.context.object
    light.name = "Preview_Key_Light"
    light.data.energy = 850
    light.data.shape = "DISK"
    light.data.size = 4.0
    light.rotation_euler = (Vector((0, 0, 0.4)) - light.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.engine = "BLENDER_EEVEE_NEXT"
    bpy.context.scene.render.resolution_x = 1280
    bpy.context.scene.render.resolution_y = 720
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print(f"Saved editable Blender library: {BLEND_PATH}")

if __name__ == "__main__":
    main()
