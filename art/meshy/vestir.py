"""Saca la ropa de un maniquí verde de Meshy y la ciñe a los dos cuerpos del juego (Blender, sin ventana):

  blender -b --factory-startup -P vestir.py -- <modelo.glb> <carpeta de vistas_ropa.gd> <hombre|mujer> <salida>

Lo verde es cuerpo: sirve para colocarla (ICP con escala) y se quita. Lo que queda se aligera, sale fuera de la
piel, copia los pesos de la piel que tiene debajo y se lleva también al cuerpo grande. Deja <salida>.verts,
.tris y .pesos, <salida>_grande.verts, y las texturas _color, _relieve, _orm y _tapa (en el UV del cuerpo, la piel que
no se ve). Lo pasa al juego art/adulto/ropa_meshy.gd.
"""
import sys
import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

MODEL, REF, SEX, OUT = sys.argv[sys.argv.index("--") + 1:][:4]
TRIS = 42000
TEX = 2048
# Lo que se separa de la piel.
GAP = 0.004
SOLE = 0.012
rng = np.random.default_rng(1)


def obj(path):
    v, f = [], []
    for line in open(path):
        k, *r = line.split()
        if k == "v":
            v.append([float(x) for x in r])
        elif k == "f":
            f.append([int(x) - 1 for x in r])
    return np.array(v), np.array(f)


def normals(p, f):
    # Los vértices repetidos por el UV, con la misma normal.
    n = np.zeros_like(p)
    c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    _, same = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    same = same.ravel()
    total = np.zeros((same.max() + 1, 3))
    for k in range(3):
        np.add.at(total, same[f[:, k]], c)
    n = total[same]
    return n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]


def kdtree(p):
    t = KDTree(len(p))
    for i, x in enumerate(p):
        t.insert(Vector(x), i)
    t.balance()
    return t


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def similar(a, b, scaled=True):
    ma, mb = a.mean(0), b.mean(0)
    u, s, vt = np.linalg.svd((b - mb).T @ (a - ma) / len(a))
    d = np.diag([1, 1, np.sign(np.linalg.det(u @ vt))])
    r = u @ d @ vt
    k = np.trace(np.diag(s) @ d) / ((a - ma) ** 2).sum(1).mean() if scaled else 1.0
    return k * r, mb - k * r @ ma


bpy.ops.wm.read_factory_settings(use_empty=True)
bp, bf = obj("%s/%s.obj" % (REF, SEX))
big, _ = obj("%s/%s_grande.obj" % (REF, SEX))
bn = normals(bp, bf)
volume = np.einsum("ij,ij->i", bp[bf[:, 0]], np.cross(bp[bf[:, 1]], bp[bf[:, 2]])).sum() / 6
print("volumen del cuerpo: %.3f m3" % volume)
if volume < 0:
    bn, bf = -bn, bf[:, ::-1]
names = open("%s/%s.huesos" % (REF, SEX)).read().split()
raw = np.fromfile("%s/%s.pesos" % (REF, SEX), np.float32).reshape(-1, 18)
bw = np.zeros((len(bp), len(names)))
for k in range(8):
    np.add.at(bw, (np.arange(len(bp)), raw[:, k].astype(int)), raw[:, 8 + k])
buv = raw[:, 16:18]
body = BVHTree.FromPolygons(bp.tolist(), bf.tolist())

# --- El modelo
bpy.ops.import_scene.gltf(filepath=MODEL)
ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
n = len(me.vertices)
co = np.empty(n * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
p = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)
nl = len(me.loops)
uv = np.empty(nl * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
fv = np.empty(nl, int); me.loops.foreach_get("vertex_index", fv); fv = fv.reshape(-1, 3)
fuv = uv.reshape(-1, 3, 2)
images = {}
for x in me.materials[0].node_tree.nodes:
    if x.type == "TEX_IMAGE":
        for l in x.outputs[0].links:
            to = l.to_node.type if l.to_node.type != "BSDF_PRINCIPLED" else l.to_socket.name
            images[to] = x.image
print("texturas", {k: i.size[:] for k, i in images.items()})
base = images["Base Color"]
W, H = base.size
px = np.empty(W * H * 4, np.float32); base.pixels.foreach_get(px); px = px.reshape(H, W, 4)[..., :3].copy()
greens = (px[..., 1] > 1.35 * np.maximum(px[..., 0], px[..., 2])) & (px[..., 1] > 0.12)


def at(img, t):
    return img[np.clip((t[..., 1] * H).astype(int), 0, H - 1), np.clip((t[..., 0] * W).astype(int), 0, W - 1)]


green = (at(greens, fuv).sum(1) + 2 * at(greens, fuv.mean(1))) >= 3
for _ in range(2):
    s = np.zeros(n); k = np.zeros(n)
    for j in range(3):
        np.add.at(s, fv[:, j], green); np.add.at(k, fv[:, j], 1)
    green = (s / np.maximum(k, 1))[fv].mean(1) > 0.5
print("verde: %.1f %%" % (100 * green.mean()))

# --- Colocarlo con lo verde: cabeza, codos y manos
g = np.unique(fv[green].ravel())
g = p[g]
scale = np.ptp(bp[:, 1]) / np.ptp(p[:, 1])
A = np.eye(3) * scale
t = np.array([0, bp[:, 1].max() - p[:, 1].max() * scale, 0])
head_b, head_g = bp[bp[:, 1] > bp[:, 1].max() - 0.2], g[g[:, 1] * scale + t[1] > bp[:, 1].max() - 0.2] * scale
t[2] = (head_b[:, 2].max() + head_b[:, 2].min() - head_g[:, 2].max() - head_g[:, 2].min()) / 2
high = g[:, 1] > g[:, 1].max() - 0.25 / scale
for turn in range(50):
    # La mitad de los puntos en la cabeza, la otra en los brazos.
    s_ = np.concatenate([rng.choice(np.flatnonzero(high), 1200), rng.choice(np.flatnonzero(~high), 1200)])
    q = g[s_] @ A.T + t
    hits = [body.find_nearest(Vector(x)) for x in q]
    to = np.array([x[0] for x in hits]); d = np.array([x[3] for x in hits])
    ok = d <= np.quantile(d, 0.85)
    A, t = similar(g[s_][ok], to[ok])
print("colocado: escala %.4f, medio %.1f mm, 90 %% %.1f mm" % (np.cbrt(np.linalg.det(A)), d.mean() * 1000, np.quantile(d, 0.9) * 1000))
p = p @ A.T + t; g = g @ A.T + t
# Los brazos de Meshy no están justo en la misma postura: cada antebrazo, con su mano, se lleva al suyo.
arm = {}
for side, way in (("Left", 1), ("Right", -1)):
    elbow = bp[(bw[:, names.index("mixamorig_%sForeArm" % side)] > 0.3) & (bw[:, names.index("mixamorig_%sArmTwist" % side)] + bw[:, names.index("mixamorig_%sArm" % side)] > 0.2)].mean(0)
    own = g[(g[:, 0] * way > elbow[0] * way - 0.02) & (g[:, 1] < elbow[1] + 0.1)]
    M, m = np.eye(3), np.zeros(3)
    for turn in range(40):
        s_ = own[rng.choice(len(own), 1500)]
        q = s_ @ M.T + m
        hits = [body.find_nearest(Vector(x)) for x in q]
        to = np.array([x[0] for x in hits]); d = np.array([x[3] for x in hits])
        ok = d <= np.quantile(d, 0.85)
        M, m = similar(s_[ok], to[ok], False)
    print(side, "codo", np.round(elbow, 3), "antebrazo: %.1f mm, gira %.1f°, mueve %s mm" % (d.mean() * 1000, np.degrees(np.arccos(np.clip((np.trace(M) - 1) / 2, -1, 1))), np.round((M @ elbow + m - elbow) * 1000, 1)))
    arm[way] = (elbow, M, m)
for way, (elbow, M, m) in arm.items():
    wrist = bp[bw[:, [i for i, x in enumerate(names) if x.startswith("mixamorig_%sHand" % ("Left" if way > 0 else "Right"))]].sum(1) > 0.5].mean(0)
    line = (wrist - elbow) / np.linalg.norm(wrist - elbow)
    k = step(-0.16, 0.05, (p - elbow) @ line) * (p[:, 0] * way > 0.12)
    k = k * step(elbow[0] * way - 0.18, elbow[0] * way - 0.10, p[:, 0] * way)
    # Solo el brazo: las botas también caen por ese lado.
    away = (p - elbow) - ((p - elbow) @ line)[:, None] * line
    k = k * step(0.26, 0.18, np.linalg.norm(away, axis=1)) * step(wrist[1] - 0.30, wrist[1] - 0.22, p[:, 1])
    p = p + ((p @ M.T + m) - p) * k[:, None]

# Las piernas, del largo justo: la suela queda SOLE por debajo del pie.
hip = bp[bw[:, names.index("mixamorig_LeftUpLeg")] > 0.5][:, 1].max() - 0.12
low = np.quantile(p[:, 1], 0.0005)
k = (hip + SOLE) / (hip - low)
print("piernas x%.3f" % k)
p[:, 1] = np.where(p[:, 1] < hip, hip + (p[:, 1] - hip) * k, p[:, 1])

# Cada pierna, encima de la suya: la postura de Meshy no abre los pies lo mismo.
for side, way in (("Left", 1), ("Right", -1)):
    own = bw[:, [i for i, x in enumerate(names) if x.startswith("mixamorig_%s" % side) and ("Leg" in x or "Foot" in x)]].sum(1) > 0.5
    levels = np.arange(0.14, 0.64, 0.04); shift = []
    for y in levels:
        a = p[(np.abs(p[:, 1] - y) < 0.02) & (p[:, 0] * way > 0)]
        b = bp[own & (np.abs(bp[:, 1] - y) < 0.03)]
        shift.append([(np.quantile(b[:, i], 0.02) + np.quantile(b[:, i], 0.98) - np.quantile(a[:, i], 0.02) - np.quantile(a[:, i], 0.98)) / 2 for i in (0, 2)])
    shift = np.array(shift)
    shift = np.stack([np.convolve(np.pad(shift[:, i], 1, "edge"), [0.25, 0.5, 0.25], "valid") for i in (0, 1)], 1)
    print(side, "pierna, mueve (mm)", np.round(shift[[0, 4, 8, -1]] * 1000).tolist())
    k = step(0.86, 0.66, p[:, 1]) * step(0, 0.03, p[:, 0] * way)
    for i, axis in ((0, 0), (1, 2)):
        p[:, axis] += np.interp(p[:, 1], levels, shift[:, i]) * k

# --- Solo la ropa, aligerada
for i in range(3):
    co[:, i] = p[:, i]
me.vertices.foreach_set("co", co.ravel())
bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for f, x in zip(bm.faces, green) if x], context="FACES")
# Meshy parte los vértices por las costuras del UV.
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
bm.to_mesh(me); bm.free()
mod = ob.modifiers.new("d", "DECIMATE"); mod.ratio = min(1.0, TRIS / len(me.polygons)); mod.use_collapse_triangulate = True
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
    if len(isle) < 24:
        drop += isle
print("sueltos:", len(drop))
bmesh.ops.delete(bm, geom=drop, context="FACES")
bm.to_mesh(me); bm.free()
n = len(me.vertices)
q = np.empty(n * 3); me.vertices.foreach_get("co", q); q = q.reshape(-1, 3)
f = np.array([x.vertices[:] for x in me.polygons])
e = np.array([x.vertices[:] for x in me.edges])
print("ropa:", n, "vértices", len(f), "triángulos")


def spread(a, turns, keep=0.5):
    """Media con los vecinos."""
    count = np.bincount(e.ravel(), minlength=n)[:, None]
    for _ in range(turns):
        s = np.zeros_like(a)
        np.add.at(s, e[:, 0], a[e[:, 1]]); np.add.at(s, e[:, 1], a[e[:, 0]])
        a = a * keep + s / np.maximum(count, 1) * (1 - keep)
    return a


def mesh_normals(q):
    c = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
    out = np.zeros_like(q)
    for k in range(3):
        np.add.at(out, f[:, k], c)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


# --- Fuera de la piel, moviendo cada zona entera para que no se marque
def push(q, tree, pn, faces):
    most = 0
    for turn in range(6):
        move = np.zeros_like(q)
        qn = mesh_normals(q)
        for i, x in enumerate(q):
            at_, nn, fi, dist = tree.find_nearest(Vector(x), 0.09)
            if at_ is None:
                continue
            nn = pn[faces[fi]].mean(0); nn /= np.linalg.norm(nn)
            # Lo que mira hacia dentro es el forro.
            if nn @ qn[i] < 0.1:
                continue
            side = (x - np.array(at_)) @ nn
            if side < GAP and (side > -0.075):
                move[i] = nn * (GAP - side)
        most = max(most, np.linalg.norm(move, axis=1).max())
        soft = spread(move, 10, 0.4)
        size = np.linalg.norm(move, axis=1)[:, None]
        q = q + (np.where(size > np.linalg.norm(soft, axis=1)[:, None], move, soft) if turn == 5 else soft * 1.3)
    print("sale hasta %.1f mm" % (most * 1000))
    return q


q = push(q, body, bn, bf)

# --- Al cuerpo grande: cada punto se mueve como la piel de debajo
tree = kdtree(bp)
qn = mesh_normals(q)
delta = big - bp
to_big = np.zeros_like(q); w = np.zeros((n, len(names)))
for i, x in enumerate(q):
    near = tree.find_n(Vector(x), 40)
    ids = np.array([a[1] for a in near]); d = np.array([a[2] for a in near])
    face = bn[ids] @ qn[i]
    k = 1 / (d - d.min() * 0.8 + 0.004) ** 2 * np.clip(face + 0.3, 0.02, 1)
    k /= k.sum()
    to_big[i] = k @ delta[ids]
    w[i] = k @ bw[ids]
Q = q + spread(to_big, 8)
bigtree = BVHTree.FromPolygons(big.tolist(), bf.tolist())
Q = push(Q, bigtree, normals(big, bf), bf)

# --- Pesos: la bota, de una pieza; nada de dedos
for side in ("Left", "Right"):
    toe = names.index("mixamorig_%sToeBase" % side)
    hand = names.index("mixamorig_%sHand" % side)
    for i, x in enumerate(names):
        if x.startswith("mixamorig_%sToe" % side) and i != toe:
            w[:, toe] += w[:, i]; w[:, i] = 0
        if x.startswith("mixamorig_%sHand" % side) and i != hand:
            w[:, hand] += w[:, i]; w[:, i] = 0
w = spread(w, 3)
order = np.argsort(-w, 1)[:, :8]
top = np.take_along_axis(w, order, 1); top /= top.sum(1, keepdims=True)

# --- La piel que no se ve
cloth = BVHTree.FromPolygons(q.tolist(), f.tolist())
hid = np.zeros(len(bp), bool)
for i in range(len(bp)):
    x, nn = Vector(bp[i]), Vector(bn[i])
    out = cloth.ray_cast(x - nn * 0.012, nn, 0.075)[0]
    hid[i] = out is not None
# De la cintura para abajo va todo tapado, también los pliegues.
lower = [i for i, x in enumerate(names) if any(k in x for k in ("Hips", "Leg", "Foot", "Toe")) or x == "mixamorig_Spine"]
hid |= bw[:, lower].sum(1) > 0.5
_, same = np.unique(np.round(bp, 5), axis=0, return_inverse=True); same = same.ravel()
be = np.concatenate([bf[:, [0, 1]], bf[:, [1, 2]], bf[:, [2, 0]]])
be = same[be]
h = np.ones(same.max() + 1, bool); np.logical_and.at(h, same, hid)
print("tapados antes del margen: %.0f %%" % (100 * hid.mean()), {y: round(float(hid[np.abs(bp[:, 1] - y) < 0.05].mean()), 2) for y in (0.1, 0.3, 0.6, 0.9, 1.1, 1.3)})
# Agujeros sueltos, tapados; y luego dos vueltas de margen en los bordes.
for turn in range(2):
    s = np.zeros(len(h)); k = np.zeros(len(h))
    for a, b in ((0, 1), (1, 0)):
        np.add.at(s, be[:, a], h[be[:, b]]); np.add.at(k, be[:, a], 1)
    h = h | (s / np.maximum(k, 1) > 0.74)
for turn in range(2):
    o = h.copy()
    np.logical_and.at(o, be[:, 0], h[be[:, 1]]); np.logical_and.at(o, be[:, 1], h[be[:, 0]])
    h = o
hid = h[same]
size = 1024
mask = np.zeros((size, size), np.float32)
for tri in bf[hid[bf].all(1)]:
    c = buv[tri] * size
    lo = np.maximum(np.floor(c.min(0)).astype(int) - 1, 0); hi = np.minimum(np.ceil(c.max(0)).astype(int) + 1, size)
    X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5)
    a, b, d = c
    area = (b[0] - a[0]) * (d[1] - a[1]) - (b[1] - a[1]) * (d[0] - a[0])
    if abs(area) < 1e-9:
        continue
    u = ((X - a[0]) * (d[1] - a[1]) - (Y - a[1]) * (d[0] - a[0])) / area
    v = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / area
    mask[lo[1]:hi[1], lo[0]:hi[0]][(u > -0.05) & (v > -0.05) & (u + v < 1.05)] = 1
print("piel tapada: %.0f %%" % (100 * hid.mean()))


def save(name, a, data=True):
    h_, w_ = a.shape[:2]
    img = bpy.data.images.new(name, w_, h_, alpha=False, is_data=data)
    buf = np.ones((h_, w_, 4), np.float32); buf[..., :3] = a if a.ndim == 3 else a[..., None]
    img.pixels.foreach_set(buf.ravel())
    if w_ > TEX:
        img.scale(TEX, TEX)
    img.filepath_raw = "%s_%s.png" % (OUT, name); img.file_format = "PNG"; img.save()


# En el juego la v va de arriba abajo.
save("tapa", mask[::-1])


# --- Texturas, sin restos de verde
def fill(img, ok):
    levels = []; c = img * ok[..., None]; k = ok.astype(np.float32)
    while True:
        levels.append((c, k))
        if c.shape[0] <= 4:
            break
        h_ = c.shape[0] // 2
        c = c.reshape(h_, 2, h_, 2, -1).sum((1, 3)); k = k.reshape(h_, 2, h_, 2).sum((1, 3))
        m = np.maximum(k, 1); c = c / m[..., None]; k = k / m
    out = levels[-1][0] / np.maximum(levels[-1][1], 1e-6)[..., None]
    for c, k in levels[-2::-1]:
        out = c + out.repeat(2, 0).repeat(2, 1) * (1 - k)[..., None]
    return out


tint = px[..., 1] > 1.06 * np.maximum(px[..., 0], px[..., 2]) + 0.01
for _ in range(4):
    for axis in (0, 1):
        tint = tint | np.roll(tint, 1, axis) | np.roll(tint, -1, axis)
print("verde en la textura: %.1f %%" % (100 * tint.mean()))
color = fill(px, ~tint)
# El reflejo del maniquí, fuera; y el lino, crudo (en la imagen sale quemado).
stain = (color[..., 1] > 0.9 * color[..., 0]) & (color[..., 2] < 0.85 * color[..., 1]) & (color[..., 1] < 0.45)
color = np.where(stain[..., None], color.max(2)[..., None] * np.array([1, 0.76, 0.6]), color)
lit = step(0.55, 0.8, color.min(2))[..., None]
color = color * (1 - lit) + color * np.array([0.70, 0.65, 0.57]) * lit
save("color", color, False)
for key, name in (("SEPARATE_COLOR", "orm"), ("NORMAL_MAP", "relieve")):
    img = images.get(key)
    if img is None:
        print("falta", key, list(images)); continue
    a = np.empty(img.size[0] * img.size[1] * 4, np.float32); img.pixels.foreach_get(a)
    save(name, a.reshape(img.size[1], img.size[0], 4)[..., :3])

# --- Salida: posición, normal y uv, partiendo los vértices en las costuras
loops = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", loops); loops = loops.reshape(-1, 2)
corner = np.array([x.loop_indices[:] for x in me.polygons])
key = np.concatenate([f.reshape(-1, 1), np.round(loops[corner.reshape(-1)] * 100000)], 1).astype(np.int64)
_, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
vid = f.reshape(-1)[first]; vuv = loops[corner.reshape(-1)[first]]
for name, pos in (("", q), ("_grande", Q)):
    nn = mesh_normals(pos)
    np.concatenate([pos[vid], nn[vid], vuv[:, :1], 1 - vuv[:, 1:]], 1).astype(np.float32).tofile(OUT + name + ".verts")
    print("suela%s %.1f mm" % (name, pos[:, 1].min() * 1000))
index.ravel().astype(np.int32).tofile(OUT + ".tris")
np.concatenate([order[vid], top[vid]], 1).astype(np.float32).tofile(OUT + ".pesos")
print("salida:", len(vid), "vértices", len(f), "triángulos")
