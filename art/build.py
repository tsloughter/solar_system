"""Run in Blender's background mode to rebuild the editable model and game scene."""
from math import cos, sin, tau
from pathlib import Path
from random import Random

import bpy

root = Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)

# Compressed spacing and radii for short, readable flights. Blender Z is up.
worlds = [
    ("Sun",     0,    0,  7.0),
    ("Mercury", 54,   3,  1.0),
    ("Venus",   87,  -2,  1.6),
    ("Earth",   122,  4,  1.7),
    ("Mars",    157,  0,  1.2),
    ("Jupiter", 222, -3,  4.2),
    ("Saturn",  290,  4,  3.6),
    ("Uranus",  352, -4,  2.6),
    ("Neptune", 408,  2,  2.5),
]

bpy.ops.mesh.primitive_uv_sphere_add(segments=160, ring_count=96)
globe = bpy.context.object
bpy.ops.object.shade_smooth()
globe.data.name = "Globe"
for name, x, y, radius in worlds:
    body = bpy.data.objects.new(name, globe.data)
    body.location = (x, y, 0)
    body.scale = (radius,) * 3
    bpy.context.collection.objects.link(body)
bpy.data.objects.remove(globe, do_unlink=True)

vertices, faces = [], []
for i in range(384):
    a = tau * i / 384
    for r in (1.2, 2.28):
        vertices.append((r*cos(a), r*sin(a), 0))
    j, k = i*2, (i*2+2) % 768
    faces.append((j, j+1, k+1, k))
mesh = bpy.data.meshes.new("Annulus")
mesh.from_pydata(vertices, [], faces)
rings = bpy.data.objects.new("Rings", mesh)
rings.parent = bpy.data.objects["Saturn"]
bpy.context.collection.objects.link(rings)

rng = Random(241)
for i in range(3):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, location=(180, 0, i*3))
    rock = bpy.context.object
    rock.name = f"Rock{i}"
    for vertex in rock.data.vertices:
        vertex.co *= rng.uniform(.73, 1.15)
        vertex.co.x *= 1.3
        vertex.co.z *= .64

bpy.ops.wm.save_as_mainfile(filepath=str(root / "art/solar.blend"), compress=True)
bpy.ops.export_scene.gltf(
    filepath=str(root / "assets/solar.glb"), export_format="GLB",
    export_materials="NONE", export_animations=False, export_cameras=False,
)
