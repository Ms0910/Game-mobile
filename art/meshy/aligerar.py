"""Aligera un modelo macizo de Meshy (piedra, madera, setas) y le vuelve a hornear encima el original (Blender, sin ventana):

  blender -b --factory-startup -P aligerar.py -- <modelo.glb> <salida> <triángulos> <lado de la textura> [fundir]

Deja <salida>.glb (la malla con sus UV nuevos), <salida>_color.jpg, <salida>_relieve.jpg y <salida>_orm.jpg (rugosidad en el verde
y metal en el azul), y <salida>_lejos.glb, la misma malla con muchos menos triángulos. `fundir` es el grano con el que se
funde todo en una sola piel antes de simplificar: para lo que viene en miles de hebras sueltas, que si no no baja. Con 0 triángulos no toca la malla ni los UV: solo saca las texturas a ese tamaño (y _luz.jpg, si brilla).
"""
import sys
import time
import bpy, bmesh

MODEL, OUT, TRIS, SIZE = sys.argv[sys.argv.index("--") + 1:][:4]
TRIS, SIZE = int(TRIS), int(SIZE)
MELT = float(sys.argv[-1]) if len(sys.argv[sys.argv.index("--") + 1:]) > 4 else 0.0
# Qué parte de los triángulos queda en la versión de lejos.
FAR = 0.2
t0 = time.time()


def say(*what):
    print("%5.0f s " % (time.time() - t0), *what, flush=True)


def write(image, path):
    image.filepath_raw = path
    image.file_format = "PNG" if path.endswith("png") else "JPEG"
    image.save(filepath=path, quality=94)


def clean(mesh, least):
    """Quita los trozos sueltos de menos vértices que esos."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    left = set(bm.verts)
    crumbs = []
    while left:
        heap = [left.pop()]
        group = list(heap)
        while heap:
            for e in heap.pop().link_edges:
                for v in e.verts:
                    if v in left:
                        left.discard(v)
                        heap.append(v)
                        group.append(v)
        if len(group) < least:
            crumbs += group
    bmesh.ops.delete(bm, geom=crumbs, context="VERTS")
    bm.to_mesh(mesh)
    bm.free()
    return len(crumbs)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=MODEL)
high = [o for o in bpy.data.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = high
high.select_set(True)
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
say("leído", len(high.data.polygons))
mat = high.data.materials[0]
tree = mat.node_tree
shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")


def source(name):
    """El enlace que alimenta una entrada del material."""
    links = shader.inputs[name].links
    return links[0].from_socket if links else None


def image_of(socket):
    node = socket.node
    while node.type != "TEX_IMAGE":
        node = next(i.links[0].from_node for i in node.inputs if i.links)
    return node.image


maps = {"_color.jpg": source("Base Color"), "_orm.jpg": source("Roughness")}
if TRIS == 0:
    maps["_relieve.jpg"] = source("Normal")
    maps["_luz.jpg"] = source("Emission Color")
    for end, socket in maps.items():
        if socket:
            image = image_of(socket)
            image.scale(SIZE, SIZE)
            write(image, OUT + end)
    low = high
else:
    # Meshy parte los vértices por las costuras del UV.
    bm = bmesh.new()
    bm.from_mesh(high.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
    bm.to_mesh(high.data)
    bm.free()
    say("soldado", len(high.data.vertices))
    low = high.copy()
    low.data = high.data.copy()
    bpy.context.scene.collection.objects.link(low)
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    # Sin UV ni nada que respetar, simplifica mejor.
    while low.data.uv_layers:
        low.data.uv_layers.remove(low.data.uv_layers[0])
    if MELT:
        m = low.modifiers.new("f", "REMESH")
        m.mode = "VOXEL"
        m.voxel_size = MELT
        bpy.ops.object.modifier_apply(modifier="f")
        say("fundido", len(low.data.polygons))
    elif MODEL.endswith("_madera.glb"):
        # Un tronco recortado de su copa: lo suelto se comería los triángulos del tronco.
        say("migas", clean(low.data, 1500))
    m = low.modifiers.new("d", "DECIMATE")
    m.ratio = TRIS / sum(len(p.vertices) - 2 for p in low.data.polygons)
    bpy.ops.object.modifier_apply(modifier="d")
    say("aligerado", len(low.data.polygons), "migas", clean(low.data, 8))
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.002)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in low.data.polygons:
        p.use_smooth = True
    say("UV")
    dest = bpy.data.materials.new("destino")
    dest.use_nodes = True
    node = dest.node_tree.nodes.new("ShaderNodeTexImage")
    dest.node_tree.nodes.active = node
    low.data.materials.clear()
    low.data.materials.append(dest)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 4
    glow = tree.nodes.new("ShaderNodeEmission")
    end_node = next(n for n in tree.nodes if n.type == "OUTPUT_MATERIAL")
    high.select_set(True)
    maps["_relieve.jpg"] = None
    for end, socket in maps.items():
        normal = end == "_relieve.jpg"
        if not normal and socket is None:
            continue
        image = bpy.data.images.new(end, SIZE, SIZE, alpha=False, is_data=end != "_color.jpg")
        node.image = image
        if normal:
            tree.links.new(shader.outputs[0], end_node.inputs[0])
        else:
            # Tal cual viene en la textura, sin luces ni metal de por medio.
            t = socket.node
            while t.type != "TEX_IMAGE":
                t = next(i.links[0].from_node for i in t.inputs if i.links)
            tree.links.new(t.outputs["Color"], glow.inputs["Color"])
            tree.links.new(glow.outputs[0], end_node.inputs[0])
        bpy.ops.object.bake(type="NORMAL" if normal else "EMIT", use_selected_to_active=True, cage_extrusion=0.02, max_ray_distance=0.06, margin=8)
        write(image, OUT + end)
        say("horneado", end)
bpy.ops.object.select_all(action="DESELECT")
low.select_set(True)
bpy.context.view_layer.objects.active = low
bpy.ops.export_scene.gltf(filepath=OUT + ".glb", use_selection=True, export_materials="NONE", export_yup=True)
m = low.modifiers.new("d", "DECIMATE")
m.ratio = FAR
bpy.ops.object.modifier_apply(modifier="d")
bpy.ops.export_scene.gltf(filepath=OUT + "_lejos.glb", use_selection=True, export_materials="NONE", export_yup=True)
say("de lejos", len(low.data.polygons))
say("hecho")
