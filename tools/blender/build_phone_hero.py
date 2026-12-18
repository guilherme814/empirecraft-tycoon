"""Device Empire — Blender 4.x procedural hero smartphone asset.
Run:
  blender --background --python tools/blender/build_phone_hero.py
Outputs:
  assets/3d/generated/device_empire_phone.blend
  assets/3d/generated/device_empire_phone.glb
This is an authored source asset generator; it does not overwrite the in-game procedural fallback.
"""
import bpy
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "3d", "generated")
os.makedirs(OUT, exist_ok=True)

# Deterministic clean scene
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    for block in list(datablocks):
        if block.users == 0:
            datablocks.remove(block)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1200
scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.world.color = (0.012, 0.016, 0.028)

def material(name, color, metallic=0.0, roughness=0.35, emission=None):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness
    if emission:
        bs.inputs["Emission Color"].default_value = (*emission, 1)
        bs.inputs["Emission Strength"].default_value = 0.7
    return m

titanium = material("Titanium | satin graphite", (0.105, 0.125, 0.16), 0.88, 0.24)
glass = material("Ceramic glass | deep obsidian", (0.008, 0.012, 0.022), 0.28, 0.12)
screen = material("OLED | vivid dark display", (0.018, 0.045, 0.095), 0.08, 0.18, (0.015, 0.07, 0.18))
lens = material("Optical glass | sapphire", (0.006, 0.018, 0.045), 0.65, 0.12)
chrome = material("Machined bright titanium", (0.55, 0.62, 0.72), 0.92, 0.2)
accent = material("Status accent | cyan", (0.02, 0.55, 0.85), 0.35, 0.2, (0.01, 0.28, 0.8))

def cube_bevel(name, loc, scale, mat, bevel=0.04, segments=5):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.name = name
    o.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    if bevel:
        mod = o.modifiers.new("Precision edge radii", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.profile = 0.5
        mod2 = o.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
        mod2.keep_sharp = True
    return o

# Coordinate system: phone front faces +Z; upright portrait.
body = cube_bevel("Chassis | unibody titanium", (0, 0, 0), (0.78, 1.58, 0.105), titanium, 0.105, 10)
front = cube_bevel("Front | edge-to-edge ceramic glass", (0, 0, 0.057), (0.744, 1.542, 0.018), glass, 0.092, 10)
display = cube_bevel("OLED panel", (0, -0.005, 0.069), (0.708, 1.475, 0.006), screen, 0.075, 8)
# Dynamic island + camera aperture
island = cube_bevel("Camera island | pill", (0, 0.665, 0.075), (0.205, 0.048, 0.009), glass, 0.023, 8)
bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.012, location=(0.065, 0.665, 0.083))
bpy.context.object.name = "Front camera sapphire"
bpy.context.object.scale = (1, 1, 0.22)
bpy.context.object.data.materials.append(lens)

# Rear camera island with three individually machined lens rings.
rear_plate = cube_bevel("Rear camera island | ceramic", (-0.205, 0.59, -0.062), (0.30, 0.43, 0.026), glass, 0.075, 8)
for i, (x, y) in enumerate([(-0.285, 0.72), (-0.125, 0.72), (-0.205, 0.49)], 1):
    bpy.ops.mesh.primitive_torus_add(major_radius=0.067, minor_radius=0.009, major_segments=48, minor_segments=12, location=(x, y, -0.081))
    ring = bpy.context.object
    ring.name = "Camera %d | machined ring" % i
    ring.data.materials.append(chrome)
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.058, depth=0.012, location=(x, y, -0.081))
    optic = bpy.context.object
    optic.name = "Camera %d | sapphire optic" % i
    optic.data.materials.append(lens)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.012, location=(x+0.012, y+0.012, -0.073))
    glint = bpy.context.object
    glint.name = "Camera %d | optical glint" % i
    glint.scale = (1, 1, 0.22)
    glint.data.materials.append(accent)

# Side controls, antenna breaks and USB-C / speaker details.
cube_bevel("Power key", (0.397, 0.30, 0), (0.022, 0.19, 0.055), chrome, 0.01, 4)
cube_bevel("Volume rocker", (-0.397, 0.38, 0), (0.022, 0.25, 0.055), chrome, 0.01, 4)
cube_bevel("Antenna break | upper", (0, 0.73, 0), (0.72, 0.009, 0.11), chrome, 0.004, 2)
cube_bevel("Antenna break | lower", (0, -0.73, 0), (0.72, 0.009, 0.11), chrome, 0.004, 2)
cube_bevel("USB-C port", (0, -0.794, 0), (0.16, 0.012, 0.045), glass, 0.018, 6)
for i in range(4):
    x = -0.25 + i * 0.06
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.012, depth=0.012, location=(x, -0.795, -0.002), rotation=(math.pi/2, 0, 0))
    bpy.context.object.name = "Speaker perforation %02d" % (i+1)
    bpy.context.object.data.materials.append(glass)

# Studio ground, camera and softboxes for a reusable hero render.
ground = cube_bevel("Studio plinth", (0, 0, -0.19), (4.8, 4.8, 0.12), material("Studio | midnight", (0.012, 0.019, 0.035), 0.25, 0.32), 0.12, 6)
def area(name, loc, power, color, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.color = color
    data.shape = "DISK"
    data.size = size
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = (Vector((0, 0, 0)) - obj.location).to_track_quat("-Z", "Y").to_euler()
area("Key | large softbox", (2.4, -1.8, 3.2), 520, (0.72, 0.84, 1.0), 3.0)
area("Rim | cool strip", (-2.0, 1.2, 1.5), 680, (0.16, 0.48, 1.0), 2.0)
area("Fill | warm edge", (1.0, 2.0, 0.7), 300, (1.0, 0.55, 0.3), 1.5)
cam_data = bpy.data.cameras.new("Hero camera")
cam = bpy.data.objects.new("Hero camera", cam_data)
scene.collection.objects.link(cam)
cam.location = (2.25, -2.8, 3.1)
cam.rotation_euler = (Vector((0, 0, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam_data.lens = 58
scene.camera = cam

# Render settings and output
scene.render.filepath = os.path.join(OUT, "device_empire_phone_hero.png")
scene.view_settings.view_transform = "AgX"
# Save native editable source and export only the product collection objects.
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "device_empire_phone.blend"))
bpy.ops.object.select_all(action="DESELECT")
for obj in list(scene.objects):
    if obj.type == "MESH" and obj.name != "Studio plinth":
        obj.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "device_empire_phone.glb"), export_format="GLB", use_selection=True, export_apply=True)
print("Device Empire Blender asset generated:", OUT)
