"""Pasa a un mapa de normales el detalle que pierde un modelo de Meshy al aligerarlo (Blender, sin ventana):

  blender -b --factory-startup -P hornear.py -- <alto.blend> <bajo.blend> <relieve.png>

Los dos .blend los deja esqueleto.py la primera vez. Conserva los UV del original, así que el color sigue valiendo.
"""
import sys
import bpy

HIGH, LOW, OUT = sys.argv[sys.argv.index("--") + 1:][:3]
SIZE = 2048

bpy.ops.wm.open_mainfile(filepath=HIGH)
high = [o for o in bpy.data.objects if o.type == "MESH"][0]
high.name = "alto"
with bpy.data.libraries.load(LOW) as (there, here):
    here.objects = [o for o in there.objects if o == "Mesh_0"]
low = here.objects[0]
bpy.context.scene.collection.objects.link(low)
for p in low.data.polygons:
    p.use_smooth = True
image = bpy.data.images.new("relieve", SIZE, SIZE, alpha=False, is_data=True)
mat = bpy.data.materials.new("destino")
mat.use_nodes = True
node = mat.node_tree.nodes.new("ShaderNodeTexImage")
node.image = image
mat.node_tree.nodes.active = node
low.data.materials.clear()
low.data.materials.append(mat)
s = bpy.context.scene
s.render.engine = "CYCLES"
s.cycles.device = "CPU"
s.cycles.samples = 1
bpy.ops.object.select_all(action="DESELECT")
high.select_set(True)
low.select_set(True)
bpy.context.view_layer.objects.active = low
bpy.ops.object.bake(type="NORMAL", use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.02, margin=8, normal_space="TANGENT")
image.filepath_raw = OUT
image.file_format = "PNG"
image.save()
print("relieve:", OUT)
