"""Convierte un árbol o una mata de Meshy, con millones de hojas sueltas, en láminas recortadas (Blender, sin ventana):

  blender -b --factory-startup -P laminas.py -- <modelo.glb> <salida> <cuál de KINDS>

La madera (por su color) sale entera en <salida>_madera.glb, para aligerar.py. Lo demás se parte en racimos, y cada racimo se
fotografía de frente y de perfil: <salida>_hojas.webp, con todas las fotos, y <salida>_hojas.json, con las láminas donde van
(en el tamaño del original). UV2.x: lo que las mueve el viento; UV2.y: la luz que les llega.
"""
import json
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from nube import *

MODEL, OUT, KIND = sys.argv[sys.argv.index("--") + 1:][:3]
# wood: verde menos rojo por debajo de lo cual es madera (None: no hay tronco); clumps: racimos; tall: cuánto más altos que anchos;
# atlas: lado de la imagen; gain: luz de la foto; cut: lo que se quita de abajo; pick: de cinco matas, solo la más alta.
KINDS = {
    "abeto": dict(wood=0.045, clumps=150, tall=0.8, atlas=4096, gain=1.35),
    "pino-alto": dict(wood=-0.055, clumps=130, tall=0.7, atlas=4096, gain=1.35),
    "frondoso": dict(wood=0.12, clumps=140, tall=1.0, atlas=4096, gain=1.35),
    "sauce": dict(wood=-0.09, clumps=90, tall=2.4, atlas=4096, gain=1.0),
    "mata-hojas": dict(wood=None, atlas=1024, gain=1.1, cut=0.13),
    "mata-espigas": dict(wood=None, atlas=1024, gain=1.1, cut=0.02),
    "hierba-alta": dict(wood=None, atlas=1024, gain=1.25, cut=0.02, pick=True),
}
K = KINDS[KIND]
SIDE = 2 * K["atlas"]
rng = np.random.default_rng(7)
UP = np.array((0.0, 1.0, 0.0))

cloud = Cloud(MODEL)
grass = K["wood"] is None
at, tone, who = cloud.samples(max(1, min(6, int(24e6 / len(cloud.tri)))))


# Hacia dónde mira cada hoja: la que da al cielo, clara; la de abajo, oscura. Así se distinguen unas de otras.
edge = cloud.at[cloud.tri]
up_side = np.cross(edge[:, 1] - edge[:, 0], edge[:, 2] - edge[:, 0])
up_side = up_side / (np.linalg.norm(up_side, axis=1, keepdims=True) + 1e-12)
out_side = edge.mean(1) * (1, 0, 1)
out_side /= np.linalg.norm(out_side, axis=1, keepdims=True) + 1e-6
light = 0.62 + 0.55 * np.clip(up_side[:, 1] * 0.75 + (up_side * out_side).sum(1) * 0.45, -0.25, 1)
del edge, out_side, up_side
if not grass and KIND != "sauce":
    tone = np.clip(tone * light[who][:, None], 0, 255)


def boxes(p, size):
    """A qué cajita de ese lado cae cada punto, y cuántas hay."""
    q = np.floor((p + 2.0) / size).astype(np.int64)
    key = q[:, 0] * 4096 * 4096 + q[:, 1] * 4096 + q[:, 2]
    return np.unique(key, return_inverse=True, return_counts=True)


if not grass:
    # --- La madera: por color, pero a ojo de brocha gorda, que la textura trae motas.
    mid = cloud.at[cloud.tri].mean(1)
    t = cloud.color(cloud.uv[cloud.tri].mean(1)).astype(np.float32)
    hue = (t[:, 1] - t[:, 0]) / (t.max(1) + 1.0)
    _, box, many = boxes(mid, 0.028)
    wood = (np.bincount(box, hue) / many)[box] < K["wood"]
    # Solo la que se toca con el tronco: se crece desde abajo de cajita en cajita.
    q = np.floor((mid[wood] + 1.2) / 0.03).astype(int)
    room = np.zeros((84, 84, 84), bool)
    room[tuple(q.T)] = True
    seen = np.zeros_like(room)
    low = q[:, 1] <= q[:, 1].min() + 2
    seen[tuple(q[low].T)] = True
    while True:
        more = seen.copy()
        for axis in range(3):
            more |= np.roll(seen, 1, axis) | np.roll(seen, -1, axis)
        more &= room
        if (more == seen).all():
            break
        seen = more
    keep = np.zeros(len(cloud.tri), bool)
    keep[np.flatnonzero(wood)[seen[tuple(q.T)]]] = True
    cloud.write(np.flatnonzero(keep), OUT + "_madera.glb")
    print("madera", keep.sum(), "de", len(keep))
    soft = ~keep[who]
    at, tone = at[soft], tone[soft]
else:
    if K.get("pick"):
        c = np.array([(-0.5, -0.4), (0.0, -0.5), (0.45, -0.35), (-0.45, 0.5), (0.45, 0.5)])
        for _ in range(20):
            near = ((at[::50, None, [0, 2]] - c) ** 2).sum(2).argmin(1)
            c = np.array([at[::50][near == i][:, [0, 2]].mean(0) for i in range(5)])
        near = ((at[:, None, [0, 2]] - c) ** 2).sum(2).argmin(1)
        best = max(range(5), key=lambda i: np.percentile(at[near == i][:, 1], 99.9))
        at, tone = at[near == best], tone[near == best]
        at = at - np.array((c[best][0], 0, c[best][1]), np.float32)
    keep = at[:, 1] > at[:, 1].min() + K["cut"]
    at, tone = at[keep], tone[keep]
tone = np.clip(tone.astype(np.float32) * K["gain"], 0, 255)

# --- Las láminas: qué puntos van en cada una y hacia dónde mira. (quiénes, centro, normal, de lado)
cards = []
if grass:
    # Tres planos cruzados; cada brizna, en el que le pilla más cerca, y alguna repetida para que no clareen.
    # Abajo, donde es tupida, la mata entera en los tres: que no se le vea el hueco.
    thick = at[:, 1] < at[:, 1].min() + 0.32 * (at[:, 1].max() - at[:, 1].min())
    turns = np.arange(3) * np.pi / 3 + 0.2
    far = np.abs(np.stack([at[:, 0] * np.cos(a) + at[:, 2] * np.sin(a) for a in turns], 1))
    for i, a in enumerate(turns):
        n = np.array((np.cos(a), 0, np.sin(a)))
        cards.append((np.flatnonzero((far.argmin(1) == i) | (far[:, i] < 0.10) | thick), np.array((0, at[:, 1].min(), 0)), n))
else:
    grow = np.array((1.0, 1.0 / K["tall"], 1.0), np.float32)
    some = at[rng.choice(len(at), 60000)] * grow
    c = some[rng.choice(len(some), K["clumps"], replace=False)]

    def nearest(p):
        return np.concatenate([((p[i:i + 20000, None] - c) ** 2).sum(2).argmin(1) for i in range(0, len(p), 20000)])
    for _ in range(14):
        near = nearest(some)
        c = np.array([some[near == i].mean(0) if (near == i).any() else some[rng.integers(len(some))] for i in range(len(c))], np.float32)
    # Por cajitas del tamaño de una hoja y con desorden: que el corte entre racimos no salga recto.
    _, box, many = boxes(at, 0.012)
    mid = np.stack([np.bincount(box, at[:, k]) / many for k in range(3)], 1).astype(np.float32)
    own = nearest(mid * grow + rng.normal(0, 0.009, mid.shape).astype(np.float32))[box]
    order = np.argsort(own, kind="stable")
    ends = np.searchsorted(own[order], np.arange(len(c) + 1))
    for i in range(len(c)):
        who = order[ends[i]:ends[i + 1]]
        if len(who) < 200:
            continue
        mid = at[who].mean(0)
        out = np.array((mid[0], 0, mid[2]))
        reach = np.linalg.norm(out)
        out = out / reach if reach > 0.03 else np.array((1.0, 0, 0))
        cards.append((who, mid, (out + UP * 0.45) / np.linalg.norm(out + UP * 0.45)))
        cards.append((who, mid, np.cross(UP, out)))

shots = []
for who, mid, n in cards:
    side = np.cross(UP, n)
    side /= np.linalg.norm(side)
    up = np.cross(n, side)
    p = at[who] - mid
    u, v, d = p @ side, p @ up, p @ n
    if grass:
        box = np.array((u.min(), v.min(), u.max(), v.max()))
    else:
        box = np.array((*np.percentile(u, (0.3, 99.7)), *np.percentile(v, (0.3, 99.7))))[[0, 2, 1, 3]]
    shots.append((who, mid, side, up, n, u, v, d, box))

# --- Se reparten por la imagen: la mayor escala con la que quepan todas.
sizes = np.array([(s[8][2] - s[8][0], s[8][3] - s[8][1]) for s in shots])
rank = np.argsort(-sizes[:, 1])


def pack(scale):
    x = y = row = 0
    where = np.zeros((len(sizes), 2), int)
    for i in rank:
        w, h = np.ceil(sizes[i] * scale).astype(int) + 12
        if x + w > SIDE:
            x, y, row = 0, y + row, 0
        if y + h > SIDE or w > SIDE:
            return None
        where[i] = x + 6, y + 6
        x += w
        row = max(row, h)
    return where


lo, hi = 10.0, SIDE * 1.5
for _ in range(24):
    s = (lo + hi) / 2
    lo, hi = (s, hi) if pack(s) is not None else (lo, s)
scale, where = lo, pack(lo)

pic = np.zeros((SIDE, SIDE, 3), np.uint8)
hit = np.zeros((SIDE, SIDE), bool)
crown = None if grass else (at.min(0) + at.max(0)) / 2
half = None if grass else (at.max(0) - at.min(0)) / 2
if not grass:
    # Lo ancha que es la copa a cada altura.
    r_at = np.hypot(at[:, 0], at[:, 2])
    level = np.clip(((at[:, 1] - at[:, 1].min()) / (2 * half[1]) * 24).astype(int), 0, 23)
    wide = np.array([np.percentile(r_at[level == i], 97) if (level == i).any() else 0.1 for i in range(24)])
mesh = dict(v=[], n=[], uv=[], uv2=[], i=[], far=[])
bottom = at[:, 1].min()
high = at[:, 1].max() - bottom
for k, (who, mid, side, up, n, u, v, d, box) in enumerate(shots):
    inside = (u >= box[0]) & (u <= box[2]) & (v >= box[1]) & (v <= box[3])
    u, v, d, col = u[inside], v[inside], d[inside], tone[who[inside]]
    lo_d, hi_d = np.percentile(d, (3, 97))
    # Lo del fondo, más oscuro.
    col = col * (0.50 + 0.50 * np.clip((d - lo_d) / (hi_d - lo_d + 1e-6), 0, 1))[:, None]
    order = np.argsort(d, kind="stable")
    x = (where[k][0] + (u - box[0]) * scale).astype(int)[order]
    y = (where[k][1] + (box[3] - v) * scale).astype(int)[order]
    col = col[order].astype(np.uint8)
    grid = (3, 4) if grass else (2, 2)
    for dy in range(3):
        for dx in range(3):
            if dx == dy == 1:
                continue
            free = ~hit[np.minimum(y + dy, SIDE - 1), np.minimum(x + dx, SIDE - 1)]
            pic[np.minimum(y + dy, SIDE - 1)[free], np.minimum(x + dx, SIDE - 1)[free]] = col[free]
    pic[y + 1, x + 1] = col
    for dy in range(3):
        for dx in range(3):
            hit[np.minimum(y + dy, SIDE - 1), np.minimum(x + dx, SIDE - 1)] = True
    # La lámina, con el fondo que tienen de media los puntos de cada esquina.
    first = len(mesh["v"])
    nx, ny = (1, 3) if grass else (2, 2)
    for j in range(ny + 1):
        for i in range(nx + 1):
            s, t = i / nx, j / ny
            pu, pv = box[0] + (box[2] - box[0]) * s, box[1] + (box[3] - box[1]) * t
            if grass:
                deep = 0.0
            else:
                w = np.exp(-(((u - pu) / (box[2] - box[0])) ** 2 + ((v - pv) / (box[3] - box[1])) ** 2) * 18.0)[::7]
                deep = float((w * d[::7]).sum() / (w.sum() + 1e-9))
            p = mid + side * pu + up * pv + n * deep
            mesh["v"].append(p.tolist())
            mesh["uv"].append([(where[k][0] + (pu - box[0]) * scale + 1) / SIDE, (where[k][1] + (box[3] - pv) * scale + 1) / SIDE])
            if grass:
                mesh["n"].append([0, 1, 0])
                mesh["uv2"].append([t * t, 0.55 + 0.6 * t])
            else:
                q = (p - crown) / half
                q /= np.linalg.norm(q) + 1e-6
                face = n if n @ (p - crown) > 0 else -n
                m = q * 0.9 + UP * 0.35 + face * 0.08
                mesh["n"].append((m / np.linalg.norm(m)).tolist())
                h = (p[1] - bottom) / high
                r = np.hypot(p[0], p[2]) / max(0.05, wide[int(np.clip(h * 24, 0, 23))])
                hang = np.clip(1.2 - h, 0, 1) if K["tall"] > 2 else 0.35 + 0.65 * h
                mesh["uv2"].append([float(np.clip(r, 0, 1) * hang), float(0.45 + 0.65 * np.clip(max(r, h * h) ** 1.3, 0, 1))])
    for j in range(ny):
        for i in range(nx):
            a = first + j * (nx + 1) + i
            mesh["i"] += [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]
    a, b, c_, e = first, first + nx, first + ny * (nx + 1), first + ny * (nx + 1) + nx
    mesh["far"] += [a, c_, b, b, c_, e]

# --- A la mitad, para que el borde salga suave.
a = hit.reshape(SIDE // 2, 2, SIDE // 2, 2).astype(np.float32)
c = (pic.reshape(SIDE // 2, 2, SIDE // 2, 2, 3) * a[..., None]).sum((1, 3))
a = a.sum((1, 3))
c = c / np.maximum(a, 1)[..., None]
# Lo transparente se rellena con lo de al lado, que si no asoma un borde negro de lejos.
base = c[a > 0].mean(0)
full = np.where((a > 0)[..., None], c, base)
im = bpy.data.images.new("hojas", SIDE // 2, SIDE // 2, alpha=True)
im.alpha_mode = "CHANNEL_PACKED"
im.pixels.foreach_set((np.concatenate([full / 255.0, (a / 4)[..., None]], 2)[::-1]).astype(np.float32).ravel())
im.file_format = "WEBP"
im.save(filepath=OUT + "_hojas.webp", quality=90)
json.dump(mesh, open(OUT + "_hojas.json", "w"))
print(KIND, "láminas", len(shots), "puntos", len(at), "px por unidad", int(scale / 2), "lleno %.2f" % (a > 0).mean(), "alto", bottom, high)
