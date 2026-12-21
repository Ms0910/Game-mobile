"""
crear_pelo.py — Genera un peinado ajustado a la cabeza del protagonista, en Blender.

Uso (desde la raíz del repositorio):

    blender -b --factory-startup -P art/pelo/crear_pelo.py -- <personaje.obj> <salida.glb> [vistas]

- <personaje.obj>: el OBJ en T-pose que se subió a Mixamo (art/personaje_tpose/personaje_mixamo.zip).
- <salida.glb>: el peinado, en el mismo sistema de coordenadas que ese OBJ (metros, Y arriba,
  mirando a +Z). El juego lo cuelga del hueso de la cabeza (ver HeroModel.HAIRS).
- [vistas]: prefijo opcional para guardar renders de frente, lado, detrás y arriba.

Cómo se hace para que el pelo parezca puesto y no pegado encima:
1. Casquete: se copian las caras de la cabeza que quedan por encima de la línea del pelo,
   así que encaja exacto. Se separa de la piel muy poco en el borde y más hacia dentro, de
   modo que el borde no tiene escalón y nunca se ve piel entre los mechones.
2. Mechones: tiras afiladas que nacen dentro del casquete y crecen pegadas a la cabeza
   siguiendo un remolino en la coronilla. Se paran en la línea del pelo (el flequillo baja
   un poco por la frente, separándose de la piel).
3. Color de vértice: oscuro en la raíz y el casquete, claro en las puntas. Hace de sombra
   entre mechones. El color real del pelo lo pone el juego (multiplica a este gris).
"""
import bpy
import bmesh
import math
import random
import sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ALL_ARGS = sys.argv[sys.argv.index("--") + 1:]
ARGS = [a for a in ALL_ARGS if not a.startswith("--estilo=")]
STYLE = next((a.split("=", 1)[1] for a in ALL_ARGS if a.startswith("--estilo=")), "corto")
OBJ_PATH = ARGS[0]
OUT_PATH = ARGS[1]
VIEWS = ARGS[2] if len(ARGS) > 2 else ""

SEED = 7

# --- Medidas de la cabeza (coordenadas de Blender tras importar el OBJ: Z arriba, la
# cara mira a -Y) ----------------------------------------------------------------------
HEAD_CENTER = Vector((0.0, 0.008, 0.73))
HEAD_RADIUS = 0.30
# Remolino de la coronilla: de aquí sale el pelo en todas direcciones.
WHORL = Vector((0.03, 0.10, 0.945))

# Línea del pelo: altura (z) según el ángulo alrededor de la cabeza (0 = frente, pi = nuca).
HAIRLINE = [
    (0.00, 0.800),  # frente
    (0.55, 0.790),
    (0.90, 0.735),  # sienes
    (1.15, 0.665),  # patillas, delante de la oreja
    (1.42, 0.690),  # encima de la oreja (la oreja acaba en z = 0,66)
    (1.95, 0.685),  # detrás de la oreja
    (2.35, 0.590),
    (math.pi, 0.530),  # nuca
]
# Cuánto pueden pasar los mechones por debajo de la línea del pelo.
OVERHANG = [
    (0.00, 0.080),  # flequillo sobre la frente
    (0.60, 0.060),
    (0.95, 0.025),
    (1.15, 0.030),  # patillas
    (1.42, 0.015),  # casi sin tapar la oreja
    (1.95, 0.015),
    (2.35, 0.030),
    (math.pi, 0.035),
]

LOCKS = 80  # mechones largos (además de la fila de la línea del pelo)
LOCK_SIDES = 5  # lados de la sección de cada mechón
LOCK_RINGS = 6  # anillos a lo largo de cada mechón
CAP_LIFT_EDGE = 0.003  # separación del casquete en el borde
CAP_LIFT_IN = 0.016  # separación del casquete hacia dentro
CAP_BLEND = 0.050  # distancia en la que pasa de una a otra
CAP_DECIMATE = 0.18  # fracción de triángulos del casquete que se conserva
LAYER_MIN = 0.002  # altura sobre el casquete del mechón más alejado de la coronilla
LAYER_MAX = 0.012  # y del más cercano
CROWN_LOCKS = 7  # mechones del remolino de la coronilla
FILL_GAP = 0.03  # distancia a partir de la cual un trozo de casquete cuenta como hueco
FILL_TRIES = 2500
# Mechones largos: largo, ancho y grosor (fracción del ancho), mínimo y máximo.
LONG_LENGTH = (0.15, 0.26)
LONG_WIDTH = (0.065, 0.085)
LONG_FLAT = (0.24, 0.30)
# Volumen: cuánto se separa la masa de pelo de la cabeza arriba, y en cuánta altura sobre
# la línea del pelo llega a ese máximo (0 = pegado a la cabeza).
VOLUME = 0.0
VOLUME_RAMP = 0.10
# Ondas: cuánto se separan las puntas de la cabeza y cuánto se ondula cada mechón de lado.
CURL_OUT = 0.0
CURL_SIDE = 0.0
# Mechones de punta en lo alto de la cabeza, y cuánto se levantan.
TUFTS = 0
TUFT_RISE = 0.0
# Sección de los mechones: cuánto se hincha la parte de abajo (0 = plana) y cuánto se
# afila la punta (mayor = punta más corta y redonda).
UNDERSIDE = 0.35
TIP_SHARPNESS = 3.0
# Separación de los mechones cortos de la línea del pelo.
EDGE_SPACING = 0.034

# Peinados. Cada uno cambia algunos de los valores de arriba; «corto» los deja como están.
STYLES = {
    "corto": {},
    # Como el de la ficha del personaje: masa con volumen, mechones gruesos que se ondulan
    # y abren las puntas, remolinos de punta arriba y flequillo de lado sobre la frente.
    "ondulado": {
        "SEED": 11,
        "LOCKS": 55,
        "LOCK_SIDES": 6,
        "LOCK_RINGS": 7,
        "LONG_LENGTH": (0.17, 0.27),
        "LONG_WIDTH": (0.100, 0.130),
        "LONG_FLAT": (0.38, 0.46),
        "UNDERSIDE": 0.70,
        "TIP_SHARPNESS": 2.2,
        "EDGE_SPACING": 0.045,
        "VOLUME": 0.034,
        "VOLUME_RAMP": 0.11,
        "CURL_OUT": 0.022,
        "CURL_SIDE": 0.016,
        "TUFTS": 6,
        "TUFT_RISE": 0.024,
        "LAYER_MAX": 0.016,
        "FILL_GAP": 0.034,
        "HAIRLINE": [
            (0.00, 0.800),
            (0.55, 0.790),
            (0.90, 0.735),
            (1.15, 0.680),
            (1.42, 0.712),  # encima de la oreja, más alto: la masa tiene volumen
            (1.95, 0.705),
            (2.35, 0.590),
            (math.pi, 0.530),
        ],
        "OVERHANG": [
            (0.00, 0.105),  # flequillo hasta cerca de las cejas
            (0.60, 0.080),
            (0.95, 0.040),
            (1.15, 0.045),  # patillas
            (1.42, 0.004),  # deja ver la oreja
            (1.95, 0.008),
            (2.35, 0.055),
            (math.pi, 0.060),  # nuca
        ],
    },
}
if STYLE not in STYLES:
    sys.exit("Peinado desconocido: %s (hay: %s)" % (STYLE, ", ".join(STYLES)))
globals().update(STYLES[STYLE])
random.seed(SEED)


def interp(table, x):
    x = abs(x)
    for (x0, y0), (x1, y1) in zip(table, table[1:]):
        if x <= x1:
            t = (x - x0) / (x1 - x0)
            t = t * t * (3 - 2 * t)
            return y0 + (y1 - y0) * t
    return table[-1][1]


def angle(p):
    """0 delante (-Y), +-pi detrás."""
    return math.atan2(p.x, -p.y)


def hairline_z(p):
    return interp(HAIRLINE, angle(p))


def in_head(p):
    return (p - HEAD_CENTER).length < HEAD_RADIUS and p.z > 0.45


def volume(p):
    """Separación extra de la masa de pelo en p: 0 en la línea del pelo, VOLUME arriba."""
    if VOLUME <= 0.0:
        return 0.0
    t = min(1.0, max(0.0, (p.z - hairline_z(p) + 0.015) / VOLUME_RAMP))
    return VOLUME * t * t * (3 - 2 * t)


# --- Escena -----------------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=OBJ_PATH)
body = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
body.name = "Cuerpo"

bm_body = bmesh.new()
bm_body.from_mesh(body.data)
bm_body.transform(body.matrix_world)
bm_body.normal_update()
bvh = BVHTree.FromBMesh(bm_body)


def surface(p):
    """Punto de la piel más cercano y su normal (hacia fuera)."""
    loc, normal, _i, _d = bvh.find_nearest(p)
    if normal.dot(loc - HEAD_CENTER) < 0:
        normal = -normal
    return loc, normal.normalized()


# --- 1. Casquete ------------------------------------------------------------------------
cap_faces = [f for f in bm_body.faces
             if in_head(f.calc_center_median()) and f.calc_center_median().z > hairline_z(f.calc_center_median())]
bm_sel = bmesh.new()
vmap = {}
for f in cap_faces:
    verts = []
    for v in f.verts:
        if v.index not in vmap:
            vmap[v.index] = bm_sel.verts.new(v.co)
        verts.append(vmap[v.index])
    bm_sel.faces.new(verts)

# El borde sale en dientes de sierra (sigue las caras de la piel): se alisa y se vuelve a
# pegar a la piel.
for _ in range(8):
    moved = {}
    for v in bm_sel.verts:
        if not v.is_boundary:
            continue
        ns = [e.other_vert(v).co for e in v.link_edges if e.is_boundary]
        if len(ns) == 2:
            moved[v] = (v.co * 2 + ns[0] + ns[1]) / 4
    for v, co in moved.items():
        v.co = surface(co)[0]

# Menos triángulos: el casquete casi no se ve, lo tapan los mechones.
cap_mesh = bpy.data.meshes.new("Casquete")
bm_sel.to_mesh(cap_mesh)
cap_obj = bpy.data.objects.new("Casquete", cap_mesh)
bpy.context.scene.collection.objects.link(cap_obj)
dec = cap_obj.modifiers.new("dec", "DECIMATE")
dec.ratio = CAP_DECIMATE
bm_hair = bmesh.new()
bm_hair.from_object(cap_obj, bpy.context.evaluated_depsgraph_get())
bpy.data.objects.remove(cap_obj)
bm_hair.normal_update()

# Distancia de cada vértice al borde (por las aristas): el casquete se separa de la piel
# poco en el borde y más hacia dentro.
dist = {v: math.inf for v in bm_hair.verts}
frontier = [v for v in bm_hair.verts if v.is_boundary]
for v in frontier:
    dist[v] = 0.0
while frontier:
    nxt = []
    for v in frontier:
        for e in v.link_edges:
            o = e.other_vert(v)
            d = dist[v] + e.calc_length()
            if d < dist[o]:
                dist[o] = d
                nxt.append(o)
    frontier = nxt

cap_color = {}
for v in bm_hair.verts:
    t = min(1.0, dist[v] / CAP_BLEND)
    t = t * t * (3 - 2 * t)
    loc, n = surface(v.co)
    # Con volumen, el casquete se infla casi tanto como la masa de pelo, para que nunca se
    # vea hueco entre los mechones.
    v.co = loc + n * (CAP_LIFT_EDGE + (CAP_LIFT_IN - CAP_LIFT_EDGE) * t + volume(loc) * 0.85 * t)
    cap_color[v] = 0.40 + 0.10 * t
cap_boundary = [v.co.copy() for v in bm_hair.verts if v.is_boundary]
print("casquete: %d caras" % len(bm_hair.faces))


# --- 2. Mechones ------------------------------------------------------------------------
def flow(p, n):
    """Dirección del pelo en p: se aleja del remolino, pegada a la superficie."""
    r = p - WHORL
    d = r.normalized()
    # Cerca de la coronilla el pelo gira en espiral (remolino) en vez de salir en estrella.
    d += n.cross(r).normalized() * 1.1 * max(0.0, 1.0 - r.length / 0.16)
    # El flequillo se peina un poco hacia un lado (raya a la derecha del personaje).
    front = max(0.0, math.cos(angle(p)))
    d += Vector((-0.55, 0, 0)) * front ** 2
    # Hacia abajo cuanto más lejos de la coronilla.
    d += Vector((0, 0, -0.6)) * max(0.0, (WHORL.z - p.z) / 0.3)
    d -= n * d.dot(n)
    if d.length < 1e-6:
        d = Vector((0, -1, 0)) - n * n.dot(Vector((0, -1, 0)))
    return d.normalized()


def random_point_on(faces, areas, total):
    r = random.uniform(0, total)
    acc = 0.0
    for f, a in zip(faces, areas):
        acc += a
        if acc >= r:
            break
    vs = [v.co for v in f.verts]
    w = [random.random() for _ in vs]
    s = sum(w)
    return surface(sum((c * (wi / s) for c, wi in zip(vs, w)), Vector()))[0]


def sample_roots(count, gap):
    faces = list(bm_hair.faces)
    areas = [f.calc_area() for f in faces]
    total = sum(areas)
    roots = []
    tries = 0
    while len(roots) < count and tries < count * 400:
        tries += 1
        loc = random_point_on(faces, areas, total)
        # Pocas raíces pegadas al borde, salvo en el flequillo: de eso se encarga la fila
        # de la línea del pelo.
        if loc.z - hairline_z(loc) < 0.03 and math.cos(angle(loc)) < 0.7:
            continue
        if all((loc - q).length > gap for q in roots):
            roots.append(loc)
    return roots


def edge_roots(spacing, inset):
    """Raíces en fila justo por dentro de la línea del pelo."""
    pts = []
    for p in cap_boundary:
        if all((p - q).length > spacing for q in pts):
            pts.append(p)
    roots = []
    for p in pts:
        loc, n = surface(p)
        # Hacia dentro = contra el sentido del pelo.
        roots.append(surface(loc - flow(loc, n) * inset)[0])
    return roots


def grow(root, length, jitter_amount):
    pts = [root]
    p = root.copy()
    travelled = 0.0
    step = 0.008
    jitter = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))) * jitter_amount
    while travelled < length:
        loc, n = surface(p)
        d = flow(loc, n) + jitter - n * jitter.dot(n)
        p = loc + d.normalized() * step
        travelled += step
        loc2, _n2 = surface(p)
        if loc2.z < hairline_z(loc2) - interp(OVERHANG, angle(loc2)):
            break
        pts.append(loc2)
    return pts


def resample(pts, count):
    lengths = [0.0]
    for a, b in zip(pts, pts[1:]):
        lengths.append(lengths[-1] + (b - a).length)
    total = lengths[-1]
    out = []
    for i in range(count):
        target = total * i / (count - 1)
        j = 0
        while j < len(lengths) - 2 and lengths[j + 1] < target:
            j += 1
        seg = lengths[j + 1] - lengths[j]
        t = 0.0 if seg < 1e-9 else (target - lengths[j]) / seg
        out.append(pts[j].lerp(pts[j + 1], t))
    return out


col_layer = bm_hair.loops.layers.color.new("Col")
uv_layer = bm_hair.loops.layers.uv.new("UVMap")
for f in bm_hair.faces:
    for loop in f.loops:
        c = cap_color[loop.vert]
        loop[col_layer] = (c, c, c, 1.0)
        loop[uv_layer].uv = (0.0, 0.0)


covered = []  # puntos por donde ya pasa algún mechón


def layer_for(root):
    """Altura del mechón según lo cerca que nazca de la coronilla."""
    t = min(1.0, (root - WHORL).length / 0.42)
    return LAYER_MIN + (LAYER_MAX - LAYER_MIN) * (1.0 - t)


def add_lock(root, length, width, flatness, tuck, layer, jitter_amount, tuft=0.0):
    """Un mechón: tira aplanada que se afila hacia la punta. Devuelve False si no cabe.

    layer: altura sobre el casquete. Es la misma en todo el mechón, y es mayor cuanto más
    cerca de la coronilla nace: así, donde dos mechones se pisan, siempre va encima el que
    viene de más arriba (como las tejas) y no se atraviesan.
    tuck: 0..1, cuánto baja la punta hacia la piel (los de la línea del pelo).
    tuft: cuánto se levanta la punta de la cabeza (mechones de punta).
    """
    raw = grow(root, length, jitter_amount)
    covered.extend(raw[1:])
    if len(raw) < 4:
        return False
    pts = resample(raw, LOCK_RINGS)
    thick = width * flatness
    tint = random.uniform(0.86, 1.0)
    # Hacia qué lado se ondula este mechón.
    wave = random.choice((-1.0, 1.0)) * random.uniform(0.6, 1.0) if CURL_SIDE > 0 else 0.0
    centers = []
    normals = []
    for i, p in enumerate(pts):
        s = i / (len(pts) - 1)
        loc, n = surface(p)
        # Por debajo de la línea del pelo (flequillo) se separa un poco de la piel.
        below = max(0.0, hairline_z(loc) - loc.z)
        base = CAP_LIFT_IN * 0.55 - (CAP_LIFT_IN * 0.55 - 0.0025) * tuck * s ** 1.5
        rise = min(1.0, s / 0.25)
        rise = rise * rise * (3 - 2 * rise)
        lift = base + layer * rise + 0.15 * below + volume(loc)
        # Las puntas se abren hacia fuera (ondas), salvo en la fila de la línea del pelo.
        flare = min(1.0, max(0.0, (s - 0.45) / 0.55))
        lift += CURL_OUT * flare * flare * (1.0 - tuck) + tuft * s ** 1.4
        if i == 0:
            # La raíz queda dentro del casquete.
            lift = CAP_LIFT_IN * 0.4 + volume(loc) * 0.6
        centers.append(loc + n * lift)
        normals.append(n)
    # Onda de lado: el mechón se curva hacia un lado y la punta vuelve un poco.
    if wave:
        for i in range(1, len(centers)):
            s = i / (len(centers) - 1)
            t = (centers[min(i + 1, len(centers) - 1)] - centers[i - 1]).normalized()
            side = t.cross(normals[i]).normalized()
            centers[i] = centers[i] + side * wave * CURL_SIDE * math.sin(math.pi * s * 1.25)
    rings = []
    for i, c in enumerate(centers):
        s = i / (len(centers) - 1)
        n = normals[i]
        nxt = centers[min(i + 1, len(centers) - 1)]
        prv = centers[max(i - 1, 0)]
        t = (nxt - prv).normalized()
        b = t.cross(n).normalized()
        nn = b.cross(t).normalized()
        # Ancha casi todo el largo y afilada al final.
        taper = (1.0 - s ** TIP_SHARPNESS) ** 0.7 * (0.8 + 0.2 * min(1.0, s * 4.0))
        if i == len(pts) - 1:
            rings.append([bm_hair.verts.new(c)])
            continue
        ring = []
        for a in range(LOCK_SIDES):
            ang = 2 * math.pi * a / LOCK_SIDES
            up = math.sin(ang)
            # Sección como una hoja: lomo arriba, casi plana por debajo.
            off = b * math.cos(ang) * width * 0.5 * taper + nn * up * thick * 0.5 * taper * (1.0 if up > 0 else UNDERSIDE)
            ring.append(bm_hair.verts.new(c + off))
        rings.append(ring)

    def shade(i):
        s = i / (len(rings) - 1)
        v = (0.52 + 0.48 * s ** 0.7) * tint
        return (v, v, v, 1.0)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for a in range(LOCK_SIDES):
            a2 = (a + 1) % LOCK_SIDES
            vs = [r0[a], r0[a2], r1[0]] if len(r1) == 1 else [r0[a], r0[a2], r1[a2], r1[a]]
            f = bm_hair.faces.new(vs)
            for loop in f.loops:
                ii = i if loop.vert in r0 else i + 1
                loop[col_layer] = shade(ii)
                idx = r0.index(loop.vert) if loop.vert in r0 else (r1.index(loop.vert) if len(r1) > 1 else a)
                loop[uv_layer].uv = (idx / LOCK_SIDES, ii / (len(rings) - 1))
    return True


made = 0
cap_list = list(bm_hair.faces)
cap_areas = [f.calc_area() for f in cap_list]
cap_total = sum(cap_areas)
# Mechones largos repartidos por toda la cabeza. Cada uno, más bajo cuanto más lejos de
# la coronilla nace.
for root in sample_roots(LOCKS, 0.034):
    made += add_lock(root, random.uniform(*LONG_LENGTH), random.uniform(*LONG_WIDTH),
                     random.uniform(*LONG_FLAT), 0.0, layer_for(root), 0.12)
# Remolino: mechones que nacen en la coronilla y giran tapándola (es lo que más se ve con
# la cámara del juego, desde arriba).
for k in range(CROWN_LOCKS):
    a = 2 * math.pi * k / CROWN_LOCKS
    loc, n = surface(WHORL)
    tangent = n.cross(Vector((1, 0, 0))).normalized()
    root = surface(loc + Matrix.Rotation(a, 3, n) @ tangent * 0.018)[0]
    made += add_lock(root, random.uniform(0.11, 0.15), random.uniform(0.060, 0.075),
                     random.uniform(0.24, 0.30), 0.0, LAYER_MAX + 0.003, 0.05)
# Mechones de punta en lo alto, por encima de todo (los remolinos rebeldes de la ficha).
tufts = 0
while tufts < TUFTS:
    p = random_point_on(cap_list, cap_areas, cap_total)
    if p.z < 0.84 or (p - WHORL).length > 0.20:
        continue
    if add_lock(p, random.uniform(0.07, 0.10), random.uniform(0.080, 0.100),
                random.uniform(0.42, 0.50), 0.0, LAYER_MAX + 0.006, 0.20, TUFT_RISE):
        made += 1
    tufts += 1
# Fila de la línea del pelo: mechones cortos, por debajo de todos, que tapan el borde del
# casquete y bajan la punta hasta la piel: la piel pasa al pelo poco a poco, sin corte.
for root in edge_roots(EDGE_SPACING, 0.035):
    made += add_lock(root, random.uniform(0.05, 0.08), random.uniform(0.040, 0.052),
                     random.uniform(0.20, 0.24), 1.0, LAYER_MIN * 0.5, 0.10)
# Huecos: donde el casquete quede a la vista, otro mechón que nazca un poco más arriba.
filled = 0
for _ in range(FILL_TRIES):
    p = random_point_on(cap_list, cap_areas, cap_total)
    if p.z - hairline_z(p) < 0.015:
        continue
    if any((p - q).length < FILL_GAP for q in covered):
        continue
    root = surface(p - flow(*surface(p)) * 0.035)[0]
    if add_lock(root, random.uniform(0.10, 0.18), random.uniform(LONG_WIDTH[0] * 0.92, LONG_WIDTH[1] * 0.94),
                random.uniform(*LONG_FLAT), 0.0, layer_for(root), 0.10):
        made += 1
        filled += 1
print("huecos rellenados: %d" % filled)

bmesh.ops.recalc_face_normals(bm_hair, faces=bm_hair.faces)
mesh = bpy.data.meshes.new("Pelo")
bm_hair.to_mesh(mesh)
for poly in mesh.polygons:
    poly.use_smooth = True
hair = bpy.data.objects.new("Pelo", mesh)
bpy.context.scene.collection.objects.link(hair)
print("mechones: %d, triangulos: %d" % (made, sum(len(p.vertices) - 2 for p in mesh.polygons)))

# Material: gris por color de vértice (el juego le pone el color).
mat = bpy.data.materials.new("Pelo")
mat.use_nodes = True
nodes = mat.node_tree.nodes
bsdf = nodes.get("Principled BSDF")
attr = nodes.new("ShaderNodeVertexColor")
attr.layer_name = "Col"
mat.node_tree.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.7
hair.data.materials.append(mat)

# --- Exportar ---------------------------------------------------------------------------
bpy.ops.object.select_all(action="DESELECT")
hair.select_set(True)
bpy.context.view_layer.objects.active = hair
bpy.ops.export_scene.gltf(filepath=OUT_PATH, use_selection=True, export_format="GLB",
                          export_yup=True, export_vertex_color="ACTIVE",
                          export_all_vertex_colors=False)
print("exportado", OUT_PATH)

# --- Vistas -----------------------------------------------------------------------------
if VIEWS:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.display.shading.show_cavity = True
    scene.display.shading.show_shadows = True
    scene.render.resolution_x = 640
    scene.render.resolution_y = 640
    # El cuerpo en color piel; el pelo por color de vértice teñido de castaño.
    skin = [0.96, 0.75, 0.62]
    col = body.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for d in col.data:
        d.color = (*skin, 1.0)
    hair_rgb = (0.30, 0.17, 0.09)
    hc = hair.data.color_attributes["Col"]
    for d in hc.data:
        g = d.color[0]
        d.color = (hair_rgb[0] * g * 2, hair_rgb[1] * g * 2, hair_rgb[2] * g * 2, 1.0)
    for me, attr_ in [(body.data, col), (hair.data, hc)]:
        me.color_attributes.active_color = attr_
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 0.72
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    center = Vector((0, 0, 0.71))
    views = [("frente", Vector((0, -1, 0))), ("lado", Vector((1, 0, 0))),
             ("detras", Vector((0, 1, 0))), ("tres_cuartos", Vector((0.7, -1, 0.35))),
             ("arriba", Vector((0.0, -0.5, 1)))]
    for name, d in views:
        cam.location = center + d.normalized() * 3
        cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = VIEWS + "_" + name + ".png"
        bpy.ops.render.render(write_still=True)
