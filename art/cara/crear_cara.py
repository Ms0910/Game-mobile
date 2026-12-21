"""
crear_cara.py — Genera la cara del protagonista en Blender: la lámina donde se dibujan ojos y
boca, y las narices (las cejas 3D las construye el juego sobre la lámina: scripts/world/brows.gd).

Uso (desde la raíz del repositorio):

    blender -b --factory-startup -P art/cara/crear_cara.py -- <personaje.obj> <salida.glb> [vistas]

- <personaje.obj>: el OBJ en T-pose que se subió a Mixamo (art/personaje_tpose/personaje_mixamo.zip).
- <salida.glb>: la cara, en el mismo sistema de coordenadas que ese OBJ (metros, Y arriba,
  mirando a +Z), como los peinados. El juego la cuelga del hueso de la cabeza.
- [vistas]: prefijo opcional para guardar renders de las narices.

Qué lleva el .glb:
- «Cara»: copia de la parte delantera de la cara, separada 1,5 mm de la piel. Sus UV son una
  proyección de frente: 1 unidad de UV = FACE_UV_SIZE metros y (0,5; 0,5) es el centro de
  la cara (FACE_CENTER). El juego dibuja encima los ojos y la boca con un shader
  (assets/shaders/cara.gdshader), así que cambiarlos es cambiar parámetros, sin texturas.
- «Nariz_<estilo>»: narices pequeñas en 3D, una por estilo. Están medio hundidas en la
  piel, así que el borde no se ve como una pieza aparte, y sus UV apuntan a un punto de piel
  de la textura del cuerpo: con el mismo material que el cuerpo salen de su mismo color.
"""
import bpy
import bmesh
import math
import sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:]
OBJ_PATH = ARGS[0]
OUT_PATH = ARGS[1]
VIEWS = ARGS[2] if len(ARGS) > 2 else ""

# Coordenadas de Blender tras importar el OBJ: Z arriba, la cara mira a -Y.
HEAD_CENTER = Vector((0.0, 0.008, 0.70))
# Centro de la lámina de la cara (x, z) y tamaño de una unidad de UV, en metros. El shader
# usa los mismos valores (FACE_UV_SIZE) para medir en metros.
FACE_CENTER = (0.0, 0.58)
FACE_UV_SIZE = 0.40
# Zona de la cara que cubre la lámina.
FACE_Z = (0.43, 0.75)
FACE_HALF_WIDTH = 0.175
FACE_LIFT = 0.0015

# Narices: punto de la cara (x, z) y radios (ancho, alto, cuánto sale) en metros, giro hacia
# arriba de la punta (radianes) y cuánto se hunde en la piel (fracción del radio que sale).
NOSE_POINT = (0.0, 0.562)
NOSES = {
    "boton": dict(radii=(0.019, 0.015, 0.014), tilt=0.0, sink=0.45),
    "respingona": dict(radii=(0.015, 0.016, 0.016), tilt=0.45, sink=0.40),
    "ancha": dict(radii=(0.027, 0.014, 0.012), tilt=0.0, sink=0.45),
}
NOSE_SEGMENTS = 12
NOSE_RINGS = 8

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=OBJ_PATH)
body = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
body.name = "Cuerpo"
bm_body = bmesh.new()
bm_body.from_mesh(body.data)
bm_body.transform(body.matrix_world)
bm_body.normal_update()
bm_body.faces.ensure_lookup_table()
bvh = BVHTree.FromBMesh(bm_body)
body_uv = bm_body.loops.layers.uv.active


def surface(p):
    """Punto de la piel más cercano, su normal hacia fuera y el índice de la cara."""
    loc, _n, i, _d = bvh.find_nearest(p)
    f = bm_body.faces[i]
    # Normal suave: media de las normales de los vértices, pesada por cercanía.
    n = Vector()
    for v in f.verts:
        n += v.normal / max(1e-5, (v.co - loc).length)
    n.normalize()
    if n.dot(loc - HEAD_CENTER) < 0:
        n = -n
    return loc, n, i


def front_point(x, z):
    """Punto de la piel delante de la cara en (x, z)."""
    hit = bvh.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)))
    return surface(hit[0])


def uv_at(p, face_index):
    """UV de la textura del cuerpo en el punto p de la cara face_index."""
    f = bm_body.faces[face_index]
    best = min(f.loops, key=lambda l: (l.vert.co - p).length)
    return best[body_uv].uv.copy()


def link(bm, name, material):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def material(name, rgba):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = rgba
    return mat


# --- Lámina de la cara ------------------------------------------------------------------
def in_face(p, n):
    return (FACE_Z[0] < p.z < FACE_Z[1] and abs(p.x) < FACE_HALF_WIDTH
            and p.y < -0.10 and n.y < -0.25)


bm_face = bmesh.new()
uv_face = bm_face.loops.layers.uv.new("UVMap")
vmap = {}
for f in bm_body.faces:
    c = f.calc_center_median()
    if not in_face(c, f.normal if f.normal.dot(c - HEAD_CENTER) > 0 else -f.normal):
        continue
    verts = []
    for v in f.verts:
        if v.index not in vmap:
            n = v.normal if v.normal.dot(v.co - HEAD_CENTER) > 0 else -v.normal
            vmap[v.index] = bm_face.verts.new(v.co + n * FACE_LIFT)
        verts.append(vmap[v.index])
    nf = bm_face.faces.new(verts)
    for loop in nf.loops:
        co = loop.vert.co
        loop[uv_face].uv = (0.5 + (co.x - FACE_CENTER[0]) / FACE_UV_SIZE,
                            0.5 + (co.z - FACE_CENTER[1]) / FACE_UV_SIZE)
bmesh.ops.recalc_face_normals(bm_face, faces=bm_face.faces)
# Que las normales miren hacia fuera (recalc puede elegir el lado contrario).
if sum((f.normal.dot(f.calc_center_median() - HEAD_CENTER) for f in bm_face.faces)) < 0:
    bmesh.ops.reverse_faces(bm_face, faces=bm_face.faces)
face_obj = link(bm_face, "Cara", material("Cara", (1, 1, 1, 1)))
print("cara: %d triangulos" % sum(len(p.vertices) - 2 for p in face_obj.data.polygons))


# --- Narices ----------------------------------------------------------------------------
skin = material("Piel", (0.96, 0.75, 0.62, 1))
nose_loc, nose_n, nose_face = front_point(*NOSE_POINT)
nose_uv = uv_at(nose_loc, nose_face)
up = Vector((0, 0, 1))
up = (up - nose_n * up.dot(nose_n)).normalized()
side = up.cross(nose_n).normalized()
for style, cfg in NOSES.items():
    rx, rz, depth = cfg["radii"]
    # La punta sube con el giro: se gira el eje «hacia fuera» hacia arriba.
    out = (nose_n * math.cos(cfg["tilt"]) + up * math.sin(cfg["tilt"])).normalized()
    up2 = (up - out * up.dot(out)).normalized()
    center = nose_loc + nose_n * depth * (1.0 - cfg["sink"] * 2.0)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rings = []
    for r in range(NOSE_RINGS + 1):
        a = math.pi * r / NOSE_RINGS  # 0 = punta, pi = detrás (dentro de la piel)
        if r in (0, NOSE_RINGS):
            rings.append([bm.verts.new(center + out * depth * math.cos(a))])
            continue
        ring = []
        for s in range(NOSE_SEGMENTS):
            b = 2 * math.pi * s / NOSE_SEGMENTS
            # La parte de abajo un poco más llena (aletas de la nariz).
            low = max(0.0, -math.sin(b))
            p = (center + out * depth * math.cos(a)
                 + side * rx * math.sin(a) * math.cos(b) * (1.0 + 0.15 * low)
                 + up2 * rz * math.sin(a) * math.sin(b))
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for r in range(NOSE_RINGS):
        r0, r1 = rings[r], rings[r + 1]
        for s in range(NOSE_SEGMENTS):
            s2 = (s + 1) % NOSE_SEGMENTS
            if len(r0) == 1:
                vs = [r0[0], r1[s], r1[s2]]
            elif len(r1) == 1:
                vs = [r0[s], r1[0], r0[s2]]
            else:
                vs = [r0[s], r1[s], r1[s2], r0[s2]]
            f = bm.faces.new(vs)
            for loop in f.loops:
                loop[uv].uv = nose_uv
    # Normales hacia fuera de la nariz.
    for f in bm.faces:
        if f.normal.dot(f.calc_center_median() - center) < 0:
            f.normal_flip()
    obj = link(bm, "Nariz_" + style, skin)
    print("nariz %s: %d triangulos" % (style, sum(len(p.vertices) - 2 for p in obj.data.polygons)))

# --- Exportar ---------------------------------------------------------------------------
bpy.ops.object.select_all(action="DESELECT")
for o in bpy.context.scene.objects:
    if o.type == "MESH" and o != body:
        o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT_PATH, use_selection=True, export_format="GLB",
                          export_yup=True)
print("exportado", OUT_PATH)

# --- Vistas de las narices ---------------------------------------------------------------
if VIEWS:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = 480
    scene.render.resolution_y = 480
    body.data.materials.clear()
    body.data.materials.append(skin)
    face_obj.hide_render = True
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 0.30
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    center = Vector((0, -0.2, 0.58))
    for style in NOSES:
        for o in scene.objects:
            if o.name.startswith("Nariz_"):
                o.hide_render = o.name != "Nariz_" + style
        for name, d in [("frente", Vector((0, -1, 0))), ("lado", Vector((1, -0.25, 0)))]:
            cam.location = center + d.normalized() * 2
            cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = "%s_%s_%s.png" % (VIEWS, style, name)
            bpy.ops.render.render(write_still=True)
