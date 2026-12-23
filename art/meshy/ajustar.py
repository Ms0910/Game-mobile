"""Saca el pelo de un busto de Meshy y lo ajusta a la cabeza del personaje.
  blender -b --factory-startup -P art/meshy/ajustar.py -- <modelo.glb> <cuerpo.obj> <ancho del encuadre> <y del ojo> <dy> <salida sin extensión> [triángulos] [cuerpo grande.obj]
El busto se pidió gris con el pelo naranja: lo saturado es pelo. Con PIEZA=barba, lo azul, que es la barba
(los dos pueden venir en el mismo busto). El gris (cara, cuello y ropa) sirve
para colocarlo encima del cuerpo de verdad (ICP con escala).
"""
import os
import sys
import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

model, body_path, frame, eye_y, dy, out = sys.argv[sys.argv.index("--") + 1:][:6]
rest = sys.argv[sys.argv.index("--") + 7:]
frame, eye_y, dy = float(frame), float(eye_y), float(dy)
tris = int(rest[0]) if rest else 24000
bpy.ops.wm.read_factory_settings(use_empty=True)

# --- El cuerpo (Y arriba, metros)
bv, bf, part = [], [], ""
for line in open(body_path):
    if line.startswith("o "):
        part = line[2:].strip()
    elif line.startswith("v "):
        bv.append([float(x) for x in line.split()[1:4]])
    elif line.startswith("f ") and part in ("Cuerpo", "Tunica"):
        bf.append([int(x) - 1 for x in line.split()[1:4]])
body = BVHTree.FromPolygons([Vector(v) for v in bv], bf)

# --- El busto
bpy.ops.import_scene.gltf(filepath=model)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
if len(objs) > 1:
    bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
print("busto:", len(me.vertices), "vértices", len(me.polygons), "caras", len(me.materials), "materiales")
n = len(me.vertices)
co = np.empty(n * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
p = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)   # a Y arriba

images = {}
for link_node in me.materials[0].node_tree.nodes:
    if link_node.type == "TEX_IMAGE":
        goes = [l.to_node.type + ":" + l.to_socket.name for l in link_node.outputs[0].links]
        images[goes[0] if goes else "?"] = link_node.image
        print("textura", goes, link_node.image.size[:])
base = next(i for k, i in images.items() if "Base Color" in k)
normal = next((i for k, i in images.items() if "NORMAL_MAP" in k), None)
w, h = base.size
px = np.empty(w * h * 4, np.float32); base.pixels.foreach_get(px); px = px.reshape(h, w, 4)[:, :, :3]
nl = len(me.loops)
uv = np.empty(nl * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
lv = np.empty(nl, int); me.loops.foreach_get("vertex_index", lv)
nf = len(me.polygons)
ls = np.empty(nf, int); me.polygons.foreach_get("loop_start", ls)
fv = lv[ls[:, None] + np.arange(3)]
fuv = uv[ls[:, None] + np.arange(3)]
def sample(t):
    return px[np.clip((t[..., 1] * h).astype(int), 0, h - 1), np.clip((t[..., 0] * w).astype(int), 0, w - 1)]
c = (sample(fuv).sum(1) + sample(fuv.mean(1)) * 3) / 6
BEARD = os.environ.get("PIEZA") == "barba"
WAY = -1 if BEARD else 1
hairness = (c[:, 0] - c[:, 2]) * WAY
# UMBRAL: más alto si la imagen tiñó también lo rapado.
hair = hairness > float(os.environ.get("UMBRAL", 0.16))
# Se alisa con las vecinas (por vértice y vuelta a las caras).
for _ in range(4):
    s = np.zeros(n); k = np.zeros(n)
    for j in range(3):
        np.add.at(s, fv[:, j], hair); np.add.at(k, fv[:, j], 1)
    hair = (s / np.maximum(k, 1))[fv].mean(1) > 0.5
print("naranja, por decilas:", np.round(np.quantile(hairness, np.arange(0, 1.01, 0.1)), 2))
print("caras de pelo: %.1f %%" % (hair.mean() * 100))
# Lo teñido, sea pelo o barba, no sirve para colocarlo.
is_hair = np.zeros(n, bool); is_hair[fv[hair | (np.abs(c[:, 0] - c[:, 2]) > 0.16)].ravel()] = True
# LADO: la barba que no pasa de ahí (sin las patillas sueltas).
SIDE = float(os.environ.get("LADO", 1))

# --- Colocarlo: primero por el encuadre de las imágenes, luego ICP con lo que no es pelo
g = p[~is_hair]
span = g[:, 0].max() - g[:, 0].min()
scale = frame / span
off = np.array([0, eye_y + dy - frame / 2, 0]) - np.array([(g[:, 0].max() + g[:, 0].min()) / 2, g[:, 1].min(), 0]) * scale
b = np.array(bv)
near = b[(b[:, 1] > eye_y + dy - frame / 2)]
off[2] = (near[:, 2].max() + near[:, 2].min()) / 2 - (g[:, 2].max() + g[:, 2].min()) / 2 * scale
# CALVO=1 (barbas largas, que tapan media cara, en un busto calvo): manda el cráneo entero, también para el
# tamaño (el ancho no vale: Meshy les pone los brazos completos).
BALD = os.environ.get("CALVO") == "1"
if BALD:
    crown_b = b[b[:, 1] > b[:, 1].max() - 0.10]
    for _ in range(12):
        crown = g[g[:, 1] > g[:, 1].max() - 0.10 / scale]
        scale = np.ptp(crown_b[:, 2]) / np.ptp(crown[:, 2])
    off = (crown_b.max(0) + crown_b.min(0)) / 2 - (crown.max(0) + crown.min(0)) / 2 * scale
R = np.eye(3)
rng = np.random.default_rng(1)
# La cara pesa más: es lo que se tiene que clavar.
def pick(count):
    q = g @ R.T * scale + off
    face = np.flatnonzero(q[:, 1] > eye_y - (0.05 if BALD else 0.16))
    rest_i = np.flatnonzero((q[:, 1] <= eye_y - 0.16) & (np.abs(q[:, 0]) < 0.17))
    a = rng.choice(face, min(count, len(face)), replace=False)
    r = rng.choice(rest_i, min(count // 3, len(rest_i)), replace=False) if len(rest_i) else a[:0]
    return g[np.concatenate([a, r])]
# También al revés, de la cara de verdad al busto: si no, un busto encogido también «encaja».
face_b = b[(b[:, 1] > eye_y - 0.13) & (b[:, 1] < eye_y + 0.045) & (b[:, 2] > 0.03)]
if BALD:
    face_b = b[(b[:, 1] > eye_y - 0.035) & (np.abs(b[:, 0]) < 0.12)]
g_face = g[(g @ R.T * scale + off)[:, 1] > eye_y - 0.22]
g_face = g_face[rng.choice(len(g_face), min(40000, len(g_face)), replace=False)]
tree_g = KDTree(len(g_face))
for i, v in enumerate(g_face):
    tree_g.insert(Vector(v), i)
tree_g.balance()
def fit(scale, off):
    R = np.eye(3)
    for it in range(60):
        s_ = pick_with(R, scale, off, 1500)
        q = s_ @ R.T * scale + off
        hit = [body.find_nearest(Vector(x)) for x in q]
        t = np.array([v[0] for v in hit]); d = np.array([v[3] for v in hit])
        keep = d <= np.quantile(d, 0.8)
        f_ = face_b[rng.choice(len(face_b), min(1500, len(face_b)), replace=False)]
        back = (f_ - off) @ R / scale
        near_i = np.array([tree_g.find(Vector(x))[1] for x in back])
        d2 = np.linalg.norm(g_face[near_i] - back, axis=1) * scale
        keep2 = d2 <= np.quantile(d2, 0.7)
        A = np.concatenate([s_[keep], g_face[near_i][keep2]]); B = np.concatenate([t[keep], f_[keep2]])
        if it < 20:
            # Al principio solo se desplaza: con la profundidad mal, el giro engaña.
            off = off + (B - (A @ R.T * scale + off)).mean(0)
            continue
        ma, mb = A.mean(0), B.mean(0)
        U, S, Vt = np.linalg.svd((B - mb).T @ (A - ma) / len(A))
        D = np.diag([1, 1, np.sign(np.linalg.det(U @ Vt))])
        R = U @ D @ Vt
        scale = np.trace(np.diag(S) @ D) / ((A - ma) ** 2).sum(1).mean()
        off = mb - scale * R @ ma
    return d[keep].mean() + d2[keep2].mean(), R, scale, off, d[keep].mean(), d2[keep2].mean()
def pick_with(R_, scale_, off_, count):
    global R, scale, off
    R, scale, off = R_, scale_, off_
    return pick(count)
head_y = eye_y
starts = []
for k in ((0.86, 0.93, 1.0, 1.07, 1.15) if BALD else (0.93, 1.0, 1.07)):
    # El tamaño cambia alrededor de los ojos, que en la imagen están en su sitio.
    pivot = np.array([0, head_y, off[2]])
    starts.append((scale * k, pivot + (off - pivot) * k))
error, R, scale, off, e1, e2 = min((fit(*x) for x in starts), key=lambda x: x[0])
print("ajuste: busto a cuerpo %.2f mm, cara a busto %.2f mm, escala %.4f, giro %.2f°" % (
    e1 * 1000, e2 * 1000, scale, np.degrees(np.arccos(np.clip((np.trace(R) - 1) / 2, -1, 1)))))
p = p @ R.T * scale + off

# --- Solo el pelo
for i, v in enumerate(me.vertices):
    v.co = p[i]
bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for i, f in enumerate(bm.faces) if not hair[i] or abs(f.calc_center_median().x) > SIDE
                           or (BEARD and f.calc_center_median().z < 0.0)], context="FACES")
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
# Trozos sueltos pequeños, fuera.
seen, drop = set(), []
for v in bm.verts:
    if v in seen:
        continue
    stack, isle = [v], []
    seen.add(v)
    while stack:
        x = stack.pop(); isle.append(x)
        for e in x.link_edges:
            y = e.other_vert(x)
            if y not in seen:
                seen.add(y); stack.append(y)
    if len(isle) < len(bm.verts) * 0.004:
        drop += isle
bmesh.ops.delete(bm, geom=drop, context="VERTS")
bm.to_mesh(me); bm.free()
mod = ob.modifiers.new("d", "DECIMATE"); mod.ratio = min(1.0, tris / max(len(me.polygons), 1)); mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="d")

# --- Contra la cabeza: lo hundido sale a la superficie y el borde del nacimiento se posa en la piel
bm = bmesh.new(); bm.from_mesh(me)
pushed = 0
move = {}
for v in bm.verts:
    at, nn, _, dist = body.find_nearest(v.co)
    side = (v.co - at).dot(nn)
    if v.is_boundary and dist < 0.012:
        move[v] = at - nn * 0.0012 - v.co
    elif side < 0.0015 and dist < 0.03:
        move[v] = at + nn * 0.0022 - v.co; pushed += 1
for v, m in move.items():
    v.co += m
if BEARD:
    # Las patillas acaban en un corte grueso: hacia arriba se van posando en la piel.
    for v in bm.verts:
        k = np.clip((v.co.y - (eye_y - 0.065)) / 0.04, 0, 1)
        if k > 0 and abs(v.co.x) > 0.04 and not v.is_boundary:
            at, nn, _, dist = body.find_nearest(v.co)
            side = (v.co - at).dot(nn)
            v.co -= nn * max(side - 0.0015, 0.0) * 0.85 * k
print("empujados fuera de la piel:", pushed, "de", len(bm.verts), "| borde:", sum(v.is_boundary for v in bm.verts))
bm.normal_update()
# Dobleces del borde (junto a la oreja) que enseñan el reverso, negro: fuera, y los trocitos sueltos también.
# OREJA=1: junto a la oreja, también los que no tocan el borde (en otro sitio abriría agujeros).
EAR = os.environ.get("OREJA") == "1"
folded = 0
for turn in range(8):
    hair_tree = BVHTree.FromBMesh(bm)
    bad = []
    for f in bm.faces:
        c = f.calc_center_median()
        ear = EAR and abs(c.y - eye_y + 0.011) < 0.021
        if c.y < eye_y - 0.06 or not (ear or any(e.is_boundary for e in f.edges)):
            continue
        at, nn, _, dist = body.find_nearest(c)
        if dist < 0.05 and f.normal.dot(nn) < -0.2 and hair_tree.ray_cast(c + nn * 0.0005, nn, 0.1)[0] is None:
            bad.append(f)
    if not bad:
        break
    folded += len(bad)
    bmesh.ops.delete(bm, geom=bad, context="FACES")
seen, loose = set(), []
for f in bm.faces:
    if f in seen:
        continue
    seen.add(f); isle, stack = [f], [f]
    while stack:
        for e in stack.pop().edges:
            for g_ in e.link_faces:
                if g_ not in seen:
                    seen.add(g_); isle.append(g_); stack.append(g_)
    if len(isle) < 40:
        loose += isle
bmesh.ops.delete(bm, geom=loose, context="FACES")
print("del revés:", folded, "| sueltos:", len(loose))
bm.to_mesh(me); bm.free()
for f in me.polygons:
    f.use_smooth = True
print("pelo:", len(me.vertices), "vértices", len(me.polygons), "triángulos")

# --- Los ojos, despejados: los mechones que caen por delante se corren hacia los lados
def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
v = np.array([q.co[:] for q in me.vertices])
CLEAR, FAR = 0.053, 0.115
for way in (() if BEARD else (1, -1)):
    x = v[:, 0] * way
    front = (v[:, 2] > 0.075) & (x > 0) & (x < FAR)
    band = front & (v[:, 1] < eye_y + 0.004) & (v[:, 1] > eye_y - 0.05)
    if band.any() and x[band].min() < CLEAR:
        a = max(x[band].min(), 0.02)
        w_ = ramp(eye_y + 0.030, eye_y + 0.004, v[:, 1]) * ramp(eye_y - 0.16, eye_y - 0.06, v[:, 1])
        new = np.where(x < a, x + CLEAR - a, CLEAR + (x - a) * (FAR - CLEAR) / (FAR - a))
        v[front, 0] += (way * (new - x) * w_)[front]
        print("mechón fuera del ojo: %.1f mm" % ((CLEAR - a) * 1000))
for i, q in enumerate(me.vertices):
    q.co = v[i]
me.update()

# --- Texturas: el color pasa a gris (el juego lo tiñe) y el relieve, tal cual
gray = px @ np.array([0.45, 0.45, 0.10], np.float32)
mask = (px[:, :, 0] - px[:, :, 2]) * WAY > 0.12
mean, dev = gray[mask].mean(), gray[mask].std()
print("luz media %.3f desv %.3f" % (mean, dev))
gray = np.where(mask, np.clip(0.55 + (gray - mean) / max(dev, 1e-4) * 0.16, 0.05, 1.0), 0.55)
# En el borde se mezcla con el gris del busto y sale pálido: ahí no se aclara.
sat = (px[:, :, 0] - px[:, :, 2]) * WAY / np.maximum(px[:, :, :3].max(2), 1e-3)
pure = np.clip((sat / np.median(sat[mask]) - 0.75) / 0.17, 0, 1)
gray = np.where(gray > 0.5, 0.5 + (gray - 0.5) * pure, gray)
img = bpy.data.images.new("hebras", w, h); img.colorspace_settings.name = "Non-Color"
buf = np.ones((h, w, 4), np.float32); buf[:, :, :3] = gray[:, :, None]
img.pixels.foreach_set(buf.ravel()); img.scale(2048, 2048)
img.filepath_raw = out + "_luz.png"; img.file_format = "PNG"; img.save()
if normal:
    normal.scale(2048, 2048); normal.filepath_raw = out + "_relieve.png"; normal.file_format = "PNG"; normal.save()

def write(out, me):
    me.calc_loop_triangles()
    uvl = me.uv_layers[0].data
    nm = me.corner_normals
    index, rows, faces = {}, [], []
    for t in me.loop_triangles:
        ids = []
        for li in t.loops:
            vi = me.loops[li].vertex_index
            u = uvl[li].uv
            key = (vi, round(u[0], 5), round(u[1], 5))
            if key not in index:
                index[key] = len(rows)
                rows.append((*me.vertices[vi].co, *nm[li].vector, u[0], 1.0 - u[1]))
            ids.append(index[key])
        faces.append(ids)
    np.array(rows, np.float32).tofile(out + ".verts")
    np.array(faces, np.int32).tofile(out + ".tris")
    print("salida:", out, len(rows), "vértices,", len(faces), "triángulos")

# --- Malla en texto para crear_pelo_meshy.gd (posición, uv y triángulos, ya en el espacio del cuerpo)
def loosen(tree, gap):
    """Separa del cuerpo lo que cuelga, hacia delante o hacia atrás. Cada mechón se mueve entero: lo de
    encima, lo mismo que lo de debajo."""
    now = np.array([v.co[:] for v in me.vertices])
    mid = np.array([bv[i] for f in bf for i in f])
    mid = mid[(np.abs(mid[:, 1] - eye_y + 0.27) < 0.02) & (np.abs(mid[:, 0]) < 0.1)][:, 2]
    mid = (mid.min() + mid.max()) / 2
    most = 0.0
    for way in (1.0, -1.0):
        side = np.flatnonzero((now[:, 1] < eye_y - 0.16) & ((now[:, 2] - mid) * way > 0))
        need = np.zeros(len(side))
        for k, i in enumerate(side):
            x, y, z = now[i]
            hit = tree.ray_cast(Vector((x, y, mid + way * 0.5)), Vector((0, 0, -way)), 0.5)[0]
            if hit is not None:
                lack = (hit.z - z) * way + gap * min(1.0, (eye_y - 0.16 - y) / 0.06)
                # Por detrás ya cae bien: solo un poco, y nada junto a los brazos.
                need[k] = min(max(lack, 0.0), 0.03 if way > 0 else 0.008) * np.clip((0.17 - abs(x)) / 0.04, 0, 1)
        have = np.flatnonzero(need > 0)
        for k, i in enumerate(side):
            if len(have):
                d2 = ((now[side[have], :2] - now[i, :2]) ** 2).sum(1)
                me.vertices[i].co.z += way * (need[have] * np.exp(-d2 / (2 * 0.018 ** 2))).max()
        most = max(most, need.max() if len(need) else 0.0)
    me.update()
    print("separado del cuerpo: hasta %.1f mm" % (most * 1000))

if len(rest) > 1:
    loosen(body, 0.010)
write(out, me)

# --- El cuerpo grande tiene la misma cabeza y más hombros y pecho: el pelo se corre lo mismo que la
# piel o la ropa que tiene debajo, buscada a lo largo de su normal.
if len(rest) > 1:
    small = np.array(bv)
    bv, bf, part = [], [], ""
    for line in open(rest[1]):
        if line.startswith("o "):
            part = line[2:].strip()
        elif line.startswith("v "):
            bv.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("f ") and part in ("Cuerpo", "Tunica"):
            bf.append([int(x) - 1 for x in line.split()[1:4]])
    big = BVHTree.FromPolygons([Vector(v) for v in bv], bf)
    at_, move_ = [], []
    for v in small[(small[:, 1] > eye_y - 0.65) & (np.abs(small[:, 0]) < 0.24)]:
        near_, nn, _, _ = body.find_nearest(Vector(v))
        best = None
        for d in (nn, -nn):
            hit, hn, _, dist = big.ray_cast(near_ - d * 0.0005, d, 0.07)
            if hit is not None and hn.dot(nn) > 0.3 and (best is None or dist < best.length):
                best = hit - near_
        if best is not None:
            at_.append(v); move_.append(best[:])
    small, moved = np.array(at_), np.array(move_)
    use = np.arange(len(small))
    print("grande: hasta %.1f mm más ancho" % (np.sqrt((moved ** 2).sum(1)).max() * 1000))
    for v in me.vertices:
        d2 = ((small[use] - np.array(v.co)) ** 2).sum(1)
        w_ = np.exp(-(d2 - d2.min()) / (2 * 0.03 ** 2))
        v.co = np.array(v.co) + (moved[use] * w_[:, None]).sum(0) / w_.sum()
    me.update()
    loosen(big, 0.010)
    write(out + "_grande", me)

