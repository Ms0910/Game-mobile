"""Aligera un arma de Meshy, le da su tamaño y pone el origen en la empuñadura, con la punta hacia +Y:
  blender -b --factory-startup -P armas.py -- <modelo.glb> <espada|arco|varita> <salida.glb>
"""
import sys
import bpy, bmesh
import numpy as np

MODEL, KIND, OUT = sys.argv[sys.argv.index("--") + 1:][:3]
# Largo (m, con el cuerpo de 1,75), a qué altura se coge (0 abajo, 1 arriba) y triángulos.
SIZE = {"espada": (1.34, 0.17, 6000), "arco": (1.36, 0.5, 6000), "varita": (0.46, 0.19, 9000)}
length, grip, tris = SIZE[KIND]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=MODEL)
ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
co = np.array([v.co[:] for v in me.vertices])
low, high = co[:, 2].min(), co[:, 2].max()
k = length / (high - low)
at = low + (high - low) * grip
hold = co[np.abs(co[:, 2] - at) < 0.02 * (high - low)]
if KIND == "arco":
    hold = hold[hold[:, 0] < np.median(co[:, 0])]
mid = (hold.min(0) + hold.max(0)) / 2; mid[2] = at
co = (co - mid) * k
me.vertices.foreach_set("co", co.ravel())
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
string = None
if KIND == "arco":
    # La cuerda, tan fina, se rompería al aligerar: fuera, y una nueva.
    c = co[np.abs(co[:, 2]) < 0.05]
    string = c[c[:, 0] > 0.08]
    x, y = string.mean(0)[:2]
    print("cuerda en", x, y, len(string))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if abs(v.co.z) < length * 0.42 and abs(v.co.x - x) < 0.006 and abs(v.co.y - y) < 0.006], context="VERTS")
bm.to_mesh(me); bm.free()
mod = ob.modifiers.new("d", "DECIMATE"); mod.ratio = min(1.0, tris / len(me.polygons)); mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="d")
bm = bmesh.new(); bm.from_mesh(me)
seen, drop = set(), []
for f in bm.faces:
    if f in seen:
        continue
    seen.add(f); isle, stack = [f], [f]
    while stack:
        for e in stack.pop().edges:
            for o in e.link_faces:
                if o not in seen:
                    seen.add(o); isle.append(o); stack.append(o)
    if len(isle) < 16:
        drop += isle
bmesh.ops.delete(bm, geom=drop, context="FACES")
if string is not None:
    ring = lambda z: [bm.verts.new((x + 0.0016 * np.cos(a), y + 0.0016 * np.sin(a), z)) for a in np.arange(6) * np.pi / 3]
    a, b = ring(-length * 0.435), ring(length * 0.435)
    cord = bpy.data.materials.new("cuerda"); cord.use_nodes = True
    cord.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.42, 0.36, 0.27, 1)
    cord.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    me.materials.append(cord)
    for i in range(6):
        f = bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i])); f.material_index = 1
bm.to_mesh(me); bm.free()
for f in me.polygons:
    f.use_smooth = True
for img in bpy.data.images:
    if img.size[0] > 1024:
        img.scale(1024, 1024); img.pack()
ob.name = me.name = KIND
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_tangents=True, export_image_format="JPEG", export_image_quality=92)
print(KIND, len(me.polygons), "triángulos", np.round(np.ptp(np.array([v.co[:] for v in me.vertices]), 0), 3))
