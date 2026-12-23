"""Calca un cuerpo y un busto de Meshy sobre la malla del juego (Blender, sin ventana):

  blender -b --factory-startup -P calcar.py -- <malla.txt> <cuerpo.glb> <busto.glb> <salida> [ver]

La malla.txt la vuelca vistas_cuerpo.gd (… malla). La malla del juego conserva sus vértices, sus UV,
sus huesos y sus gestos: solo se mueve hasta la superficie de Meshy. Deja <salida>.target (lo que se
mueve cada vértice, en el formato de MakeHuman) y <salida>_color.png y _relieve.png (UV del juego). El
alfa del color es la tela; las cejas se borran, que las pinta el juego.
Los ojos, el interior de la boca y las orejas no se calcan: siguen a lo que los rodea.
"""
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ARGS = sys.argv[sys.argv.index("--") + 1:]
TEX = 4096
BODY = 13380
# Lo más lejos que puede estar la superficie de Meshy, y vueltas de suavizado del movimiento.
REACH = 0.035
TURNS = 30


def read(path):
    v, w, t, f, marks = [], [], [], [], {}
    for line in open(path):
        k, *r = line.split()
        if k == "v":
            v.append([float(x) for x in r[:3]]); w.append([float(x) for x in r[3:]])
        elif k == "t":
            t.append([float(x) for x in r])
        elif k == "f":
            f.append([tuple(int(x) for x in c.split("/")) for c in r])
        else:
            marks[k] = np.array([float(x) for x in r])
    return np.array(v), np.array(w), np.array(t), f, marks


def load(path):
    """GLB de Meshy → un objeto en el espacio del juego (Y arriba, mirando a +Z)."""
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in old]
    obs = [o for o in new if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    m = ob.matrix_world.copy()
    ob.parent = None
    # De Z arriba (Blender) a Y arriba.
    ob.data.transform(Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))) @ m)
    ob.matrix_world = Matrix.Identity(4)
    return ob


def points(ob):
    a = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


def tree(ob):
    ob.data.calc_loop_triangles()
    return BVHTree.FromPolygons([v.co[:] for v in ob.data.vertices], [t.vertices[:] for t in ob.data.loop_triangles])


def normals(p, faces):
    n = np.zeros_like(p)
    for f in faces:
        i = [c[0] for c in f]
        k = np.cross(p[i[2]] - p[i[0]], p[i[-1]] - p[i[1]])
        for j in i:
            n[j] += k
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def fit(ob, target, low, high):
    """Escala, gira y mueve ob para que cuadre con los puntos target (ICP con recorte)."""
    p = points(ob)
    top, base = p[:, 1].max(), p[:, 1].min()
    s = (high - low) / (top - base)
    if low > 0.5:  # busto: el corte de abajo no es fiable, se usa el ancho de la cabeza
        head_t = target[target[:, 1] > high - 0.13]
        for _ in range(6):
            head_p = p[p[:, 1] > top - 0.13 / s]
            s = np.ptp(head_t[:, 2]) / np.ptp(head_p[:, 2])
    mid = p[p[:, 1] > top - 0.13 / s]
    mt = target[target[:, 1] > high - 0.13]
    move = np.array([0, high - top * s, (mt[:, 2].max() + mt[:, 2].min()) / 2 - (mid[:, 2].max() + mid[:, 2].min()) / 2 * s])
    M = np.eye(4); M[:3, :3] *= s; M[:3, 3] = move
    pick = target[np.linspace(0, len(target) - 1, min(4000, len(target))).astype(int)]
    bvh = tree(ob)
    for turn in range(40):
        inv = np.linalg.inv(M)
        q = pick @ inv[:3, :3].T + inv[:3, 3]
        near = np.array([bvh.find_nearest(Vector(x))[0][:] for x in q])
        d = np.linalg.norm(near - q, axis=1)
        ok = d < np.quantile(d, 0.8)
        a, b = near[ok], pick[ok]
        ca, cb = a.mean(0), b.mean(0)
        u, z, vt = np.linalg.svd((a - ca).T @ (b - cb))
        fix = np.diag([1, 1, np.sign(np.linalg.det(vt.T @ u.T))])
        rot = vt.T @ fix @ u.T
        k = (z * np.diag(fix)).sum() / ((a - ca) ** 2).sum()
        M = np.eye(4); M[:3, :3] = rot * k; M[:3, 3] = cb - rot @ ca * k
    ob.data.transform(Matrix(M.tolist()))
    q = np.array([bvh.find_nearest(Vector(np.linalg.solve(M, np.append(x, 1))[:3]))[3] for x in pick]) * k
    print("ajuste %s: escala %.3f, medio %.1f mm, 90%% %.1f mm" % (ob.name, k, q.mean() * 1000, np.quantile(q, .9) * 1000))
    return ob


def neighbours(count, faces):
    a, b = [], []
    for f in faces:
        for i in range(len(f)):
            x, y = f[i][0], f[(i + 1) % len(f)][0]
            a += [x, y]; b += [y, x]
    return np.array(a), np.array(b)


def smooth(d, conf, ea, eb, turns, hold):
    """Difumina el movimiento por la malla; donde hay confianza, tira de su valor."""
    out = d * conf[:, None]
    n = np.bincount(ea, minlength=len(d)).astype(float)
    for _ in range(turns):
        s = np.stack([np.bincount(ea, out[eb, k], len(d)) for k in range(3)], 1) / np.maximum(n, 1)[:, None]
        k = (conf * hold)[:, None]
        out = s * (1 - k) + d * k
    return out


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    v, w, uv, faces, marks = read(ARGS[0])
    eye, mouth = marks["o"], marks["b"]
    used = np.zeros(len(v), bool)
    for f in faces:
        for c in f:
            used[c[0]] = True
    skin = v[used]
    body = fit(load(ARGS[1]), skin, skin[:, 1].min(), skin[:, 1].max())
    bust_low = eye[1] - 0.24
    bust = fit(load(ARGS[2]), skin[skin[:, 1] > bust_low], bust_low, skin[:, 1].max())
    trees = [tree(body), tree(bust)]
    ea, eb = neighbours(len(v), faces)

    # Cuánto es del busto (cabeza y cuello alto) y cuánto del cuerpo.
    face = step(eye[1] - 0.205, eye[1] - 0.105, v[:, 1])
    # Los hombros, del cuerpo, que lleva los tirantes buenos.
    face *= 1 - step(0.055, 0.080, np.abs(v[:, 0])) * (1 - step(eye[1] - 0.115, eye[1] - 0.085, v[:, 1]))
    # Lo que no se calca: ojos, orejas, dentro de la boca, manos (la de Meshy está en otra postura y arruga la
    # unión de los dedos: la mano entera, con su forma, sigue a la muñeca) y dedos de los pies.
    ax = np.abs(v[:, 0])
    free = np.ones(len(v))
    r = np.linalg.norm((np.stack([ax, v[:, 1], v[:, 2]], 1) - eye) / np.array([0.021, 0.013, 0.03]), axis=1)
    free *= step(0.95, 1.5, r)
    r = np.linalg.norm((v - mouth) / np.array([0.034, 0.018, 1]), axis=1)
    inner = (r < 1) & (v[:, 2] < mouth[2] - 0.006 - v[:, 0] ** 2 * 24)
    free[inner] = 0
    n0 = normals(v, faces)
    side = (ax > 0.062) & (np.abs(v[:, 1] - (eye[1] - 0.018)) < 0.045) & (v[:, 2] < eye[2] - 0.06) & (v[:, 2] > eye[2] - 0.15)
    free[side] = 0
    free *= 1 - np.clip(w[:, 1] * 1.4, 0, 1)
    hand = step(0.25, 0.85, w[:, 2])
    free *= 1 - step(0.05, 0.40, w[:, 2])
    # Lo que mira hacia dentro (nariz, labios, entre los dedos): tiene su propia piel delante.
    me = BVHTree.FromPolygons(v.tolist(), [[c[0] for c in f] for f in faces])
    near = np.abs(v[:, 1] - (eye[1] - 0.05)) < 0.06
    for i in np.nonzero(used)[0]:
        x, normal = Vector(v[i]), Vector(n0[i])
        hit = me.ray_cast(x + normal * 0.0008, normal, 0.016 if near[i] else 0.010)
        if hit[0]:
            free[i] = 0
        # El forro de la boca y la nariz: lo que de frente tapa la propia cara.
        elif ax[i] < 0.05 and mouth[1] - 0.05 < v[i][1] < eye[1] - 0.03 and v[i][2] > mouth[2] - 0.10 \
                and me.ray_cast(x + Vector((0, 0, 0.0008)), Vector((0, 0, 1)), 0.2)[0]:
            free[i] = 0
        # Y el canto de los labios, lo que se ve por la rendija: tiene el otro labio encima o debajo.
        elif ax[i] < 0.034 and abs(v[i][1] - mouth[1]) < 0.012 and v[i][2] > mouth[2] - 0.03 \
                and any(me.ray_cast(x + normal * 0.0008, Vector((0, up, 1)).normalized(), 0.012)[0] for up in (-1, 1)):
            free[i] = 0
    free[~used] = 0

    p = v.copy()
    for reach, turns, hold in [(REACH, TURNS, 0.25), (0.02, 12, 0.5), (0.012, 5, 0.75), (0.008, 2, 0.9)]:
        n = normals(p, faces)
        d = np.zeros_like(p); conf = np.zeros(len(p))
        for i in np.nonzero(free > 0)[0]:
            got, total = np.zeros(3), 0.0
            for part, share in ((0, 1 - face[i]), (1, face[i])):
                if share < 0.01:
                    continue
                best = None
                x, normal = Vector(p[i]), Vector(n[i])
                for way in (normal, -normal):
                    hit = trees[part].ray_cast(x, way, reach)
                    if hit[0] and hit[1].dot(normal) > 0.35 and (best is None or hit[3] < best[1]):
                        best = (hit[0] - x, hit[3])
                hit = trees[part].find_nearest(x, reach)
                if hit[0] and hit[1].dot(normal) > 0.35 and (best is None or hit[3] < best[1] * 0.6):
                    best = (hit[0] - x, hit[3])
                if best:
                    got += np.array(best[0]) * share; total += share
            if total > 0.98:
                d[i] = got / total; conf[i] = free[i]
        p = p + smooth(d, conf, ea, eb, turns, hold)
        print("vuelta: sin sitio %d, queda %.2f mm" % (((free > 0.5) & (conf == 0)).sum(), np.linalg.norm(d[conf > 0.5], axis=1).mean() * 1000))
    move = p - v
    for s in (1, -1):
        arm = v[:, 0] * s > 0.1
        wrist = v[used & arm & (w[:, 2] > 0.3) & (w[:, 2] < 0.7)].mean(0)
        far = np.linalg.norm(v - wrist, axis=1)
        ring = used & arm & (w[:, 2] < 0.02) & (far > 0.09) & (far < 0.12)
        mean = move[ring].mean(0)
        print("la mano sigue al antebrazo", int(ring.sum()), np.round(mean * 1000, 1), "mm")
        # El antebrazo se va afinando hasta la muñeca, sin escalón.
        k = (np.maximum(1 - step(0.0, 0.12, far), step(0.0, 0.3, w[:, 2])) * arm)[:, None]
        move = move * (1 - k) + mean * k
    # Simetría: las dos mitades iguales, para que valgan las mismas poses.
    kd = KDTree(int(used.sum())); ids = np.nonzero(used)[0]
    for i in ids:
        kd.insert(Vector(v[i]), int(i))
    kd.balance()
    mirror = np.array([kd.find(Vector((-v[i][0], v[i][1], v[i][2])))[1] for i in ids])
    move[ids] = (move[ids] + move[mirror] * [-1, 1, 1]) / 2
    # Los ojos y las piezas auxiliares siguen a la piel que tienen cerca; cada ojo, entero.
    kd = KDTree(len(ids))
    for k, i in enumerate(ids):
        kd.insert(Vector(v[i]), int(i))
    kd.balance()
    for i in np.nonzero(~used)[0]:
        near = kd.find_n(Vector(v[i]), 6)
        k = np.array([1 / (x[2] + 0.002) for x in near])
        move[i] = (move[[x[1] for x in near]] * k[:, None]).sum(0) / k.sum()
    for s in (1, -1):
        c = eye * [s, 1, 1]
        around = used & (np.linalg.norm(v - c, axis=1) < 0.024) & (v[:, 2] > eye[2] - 0.02)
        ball = np.linalg.norm(v - (c - [0, 0, 0.008]), axis=1) < 0.021
        mean = move[around].mean(0)
        move[ball & ~used] = mean
        k = (1 - step(0.8, 1.6, np.linalg.norm((v - c) / [0.021, 0.013, 0.03], axis=1)))[:, None]
        move = np.where(used[:, None], move * (1 - k) + mean * k, move)
    # Dientes, encías y lengua, enteros: lo que los labios (hacia dentro, si hace falta, pero no hacia fuera).
    box = (np.abs(v[:, 0]) < 0.040) & (np.abs(v[:, 1] - mouth[1]) < 0.040) & (v[:, 2] > mouth[2] - 0.10) & (v[:, 2] < mouth[2] - 0.002)
    lips = used & (np.linalg.norm((v - mouth) / [0.024, 0.012, 0.012], axis=1) < 1) & (free > 0.5)
    mean = move[lips].mean(0) * [0, 1, 1] - [0, 0, 0.0022]
    print("la boca se mueve", np.round(mean * 1000, 1), "mm")
    move[box & ~used] = mean
    p = v + move
    with open(ARGS[3] + ".target", "w", newline="\n") as f:
        f.write("# Calcado de Meshy (art/meshy/calcar.py)\n")
        for i in range(len(v)):
            if np.linalg.norm(move[i]) > 2e-5:
                f.write("%d %.5f %.5f %.5f\n" % (i, *(move[i] * 10)))
    print("mueve de media %.1f mm, máximo %.1f mm" % (np.linalg.norm(move[used], axis=1).mean() * 1000, np.linalg.norm(move[used], axis=1).max() * 1000))
    bake(p, uv, faces, face - hand, body, bust, eye + move[np.argmin(np.linalg.norm(v - eye, axis=1))])
    if "ver" in ARGS:
        bpy.ops.wm.save_as_mainfile(filepath=ARGS[3] + ".blend")


def fill(img, ok):
    """Rellena lo que no está en ok con lo que tiene alrededor (de pequeño a grande)."""
    levels = []
    c, k = img * ok[..., None], ok.astype(np.float32)
    while True:
        levels.append((c, k))
        if c.shape[0] <= 4:
            break
        h = c.shape[0] // 2
        c = c.reshape(h, 2, h, 2, -1).sum((1, 3)); k = k.reshape(h, 2, h, 2).sum((1, 3))
        m = np.maximum(k, 1)
        c = c / m[..., None]; k = k / m
    base = levels[-1][0] / np.maximum(levels[-1][1], 1e-6)[..., None]
    for c, k in levels[-2::-1]:
        up = base.repeat(2, 0).repeat(2, 1)
        up = blur(up, 1)
        base = c + up * (1 - k)[..., None]
    return base


def blur(a, r):
    for axis in (0, 1):
        s = a.copy()
        for i in range(1, r + 1):
            s += np.roll(a, i, axis) + np.roll(a, -i, axis)
        a = s / (2 * r + 1)
    return a


def mend(img3, inside, y, ax):
    """Entre los muslos, Meshy deja la tela del bóxer negra de sombra y el ribete casi blanco. El ribete va
    siempre a la misma altura, así que ella dice qué es cada punto estropeado: ribete, con las franjas de la
    parte sana, o tela, con la de alrededor."""
    r, g = img3[..., 0], img3[..., 1]
    top = img3.max(2); sat = (top - img3.min(2)) / np.maximum(top, 1e-3)
    legs = inside & (y > 0.6) & (y < 0.80)
    red = inside & (y > 0.6) & (y < 1.0) & (r > g * 2.1) & (r > 0.33) & (sat > 0.7)
    good = legs & (ax > 0.06) & (ax < 0.16)
    gold = good & (top > 0.80) & (sat > 0.40) & (g > r * 0.75)
    if gold.sum() < 1000 or not red.any():
        # Sin perneras (el traje de la mujer), nada que arreglar.
        return img3
    low, high = np.quantile(y[gold], 0.01), np.quantile(y[gold], 0.99) + 0.0012
    steps = np.linspace(low, high, 15)
    stripes = np.array([np.median(img3[good & (y >= a) & (y < b)], axis=0) for a, b in zip(steps[:-1], steps[1:])])
    middle = (steps[1:] + steps[:-1]) / 2
    trim = np.stack([np.interp(y, middle, stripes[:, k]) for k in range(3)], -1)
    bad = legs & (ax < 0.06) & (y > low) & ((sat < 0.36) | (top < 0.33) | ((y > high) & ~red) | ((y < high) & (ax < 0.030)))
    bad = (blur(bad.astype(np.float32)[..., None], 6)[..., 0] > 0.10) & legs & (y > low)
    edge = step(high + 0.0006, high - 0.0006, y)[..., None]
    new = fill(img3, red & ~bad) * (1 - edge) + trim * edge
    soft = np.maximum(blur(bad.astype(np.float32)[..., None], 3), bad[..., None]) * (inside & (y > low))[..., None]
    return img3 * (1 - soft) + new * soft


def dress(img3, inside, y, ax, eye):
    """El color con la tela en el alfa y la piel de alrededor limpia de sus restos."""
    img3 = mend(img3, inside, y, ax)
    mixed = np.ones((TEX, TEX, 4), np.float32); mixed[..., :3] = img3
    r, g, b = img3[..., 0], img3[..., 1], img3[..., 2]
    lum = r * 0.3 + g * 0.59 + b * 0.11
    skin = inside & (y < eye[1] - 0.12)
    red = (r > g * 2.1) & (y < eye[1] - 0.15) & (y > 0.6) & inside
    tone = np.median(img3[skin & (r < g * 1.7)], axis=0)
    print("piel media (sRGB):", tone)
    near_red = blur(blur(red.astype(np.float32)[..., None], 14), 14)[..., 0] > 0.04
    gold = near_red & (lum > (tone @ [0.3, 0.59, 0.11]) * 1.17) & inside & (y < eye[1] - 0.15)
    cloth = (red | gold).astype(np.float32)[..., None]
    # Los huecos pequeños dentro de la tela también son tela.
    cloth = np.maximum(cloth, (blur(blur(cloth, 12), 12) > 0.62).astype(np.float32))
    cloth = blur(np.clip((blur(cloth, 5) - 0.3) * 3, 0, 1), 1)
    # Sombras y restos de la tela en la piel de alrededor.
    on = cloth[..., 0]
    halo = (blur(blur(cloth, 25), 25)[..., 0] > 0.002) & (on < 0.5) & ((r > g * 1.45) | (lum < (tone @ [0.3, 0.59, 0.11]) * 0.80))
    halo = blur(halo.astype(np.float32)[..., None], 4)[..., 0] > 0.05
    clean = fill(img3, inside & ~halo & (on < 0.02))
    k_ = (blur(halo.astype(np.float32)[..., None], 2)[..., 0] * (1 - on))[..., None]
    mixed[..., :3] = img3 * (1 - k_) + clean * k_
    mixed[..., 3] = cloth[..., 0]
    return mixed


def bake(p, uv, faces, face, body, bust, eye):
    me = bpy.data.meshes.new("malla")
    me.from_pydata(p.tolist(), [], [[c[0] for c in f] for f in faces])
    layer = me.uv_layers.new(name="uv")
    layer.data.foreach_set("uv", np.array([uv[c[1]] for f in faces for c in f]).ravel())
    me.shade_smooth()
    ob = bpy.data.objects.new("malla", me)
    bpy.context.scene.collection.objects.link(ob)
    mat = bpy.data.materials.new("m"); mat.use_nodes = True
    me.materials.append(mat)
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    mat.node_tree.nodes.active = node
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.samples = 1; sc.cycles.device = "CPU"
    sc.render.threads_mode = "FIXED"; sc.render.threads = 8
    bk = sc.render.bake
    bk.use_selected_to_active = True; bk.margin = 0
    bk.use_pass_direct = False; bk.use_pass_indirect = False; bk.use_pass_color = True
    out = {}
    for src in (body, bust):
        for m in src.data.materials:
            for x in m.node_tree.nodes:
                if x.type == "BSDF_PRINCIPLED":
                    for link in list(x.inputs["Metallic"].links):
                        m.node_tree.links.remove(link)
                    x.inputs["Metallic"].default_value = 0
        for kind in ("DIFFUSE", "NORMAL"):
            img = bpy.data.images.new("%s_%s" % (src.name, kind), TEX, TEX, alpha=True, is_data=kind == "NORMAL")
            node.image = img
            bpy.ops.object.select_all(action="DESELECT")
            src.select_set(True); ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
            # Pegado y, para lo que se quede sin nada, desde más lejos.
            for extrusion, reach in ((0.005, 0.012), (0.020, 0.050)):
                img.pixels.foreach_set(np.zeros(TEX * TEX * 4, np.float32))
                bk.cage_extrusion = extrusion; bk.max_ray_distance = reach
                bpy.ops.object.bake(type=kind)
                a = np.empty(TEX * TEX * 4, np.float32); img.pixels.foreach_get(a)
                a = a.reshape(TEX, TEX, 4)
                if (src.name, kind) in out:
                    old = out[src.name, kind]
                    a = np.where(old[..., 3:] > 0.5, old, a)
                out[src.name, kind] = a
    # En el UV: dónde está cada punto y cuánto es del busto.
    col = me.color_attributes.new("peso", "FLOAT_COLOR", "POINT")
    # face: del busto (+) o de la mano (-); va sumado a 1 porque lo negativo no se hornea.
    col.data.foreach_set("color", np.concatenate([face[:, None] + 1, p[:, 1:2], np.abs(p[:, 0:1]), np.ones((len(p), 1))], 1).astype(np.float32).ravel())
    nt = mat.node_tree
    attr = nt.nodes.new("ShaderNodeVertexColor"); attr.layer_name = "peso"
    emit = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(attr.outputs["Color"], emit.inputs["Color"])
    nt.links.new(emit.outputs[0], nt.nodes["Material Output"].inputs["Surface"])
    bk.use_selected_to_active = False
    img = bpy.data.images.new("peso", TEX, TEX, is_data=True, float_buffer=True)
    node.image = img
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
    bpy.ops.object.bake(type="EMIT")
    a = np.empty(TEX * TEX * 4, np.float32); img.pixels.foreach_get(a)
    at = a.reshape(TEX, TEX, 4)
    k, y, ax = np.clip(at[..., 0:1] - 1, 0, 1), at[..., 1], at[..., 2]
    inside = at[..., 3] > 0.5
    hand = np.clip(1 - at[..., 0:1], 0, 1) * inside[..., None]
    # El ojo de Meshy que asoma en el párpado de abajo y lo que se sale de sus cejas: fuera, por su color.
    two = out[bust.name, "DIFFUSE"]
    near = (k[..., 0] > 0.9) & inside
    lum2 = two[..., :3] @ [0.3, 0.59, 0.11]
    base = np.median(two[near][:, :3], axis=0)
    under = near & (np.hypot((ax - eye[0]) / 0.021, (y - eye[1]) / 0.017) < 1) & (y < eye[1])
    under &= (two[..., 0] < two[..., 1] * base[0] / base[1] * 0.90) | (lum2 < base @ [0.3, 0.59, 0.11] * 0.62)
    under = blur(under.astype(np.float32)[..., None], 9)[..., 0] > 0.02
    dark = near & (y > eye[1] + 0.0085) & (y < eye[1] + 0.042) & (ax > 0.004) & (ax < 0.072) & (lum2 < base @ [0.3, 0.59, 0.11] * 0.84)
    dark = blur(dark.astype(np.float32)[..., None], 8)[..., 0] > 0.05
    dark &= y > eye[1] + 0.0080
    for kind, name in (("DIFFUSE", "color"), ("NORMAL", "relieve")):
        one, two = out[body.name, kind], out[bust.name, kind]
        if kind == "DIFFUSE":
            # Los tirantes verdes de la lámina del busto, no.
            teal = (two[..., 1:2] > two[..., 0:1] * 0.93).astype(np.float32)
            two[..., 3:] *= blur(teal, 6) < 0.02
        a1, a2 = (one[..., 3:] > 0.5) * (1 - k), (two[..., 3:] > 0.5) * k
        total = a1 + a2
        ok = (total[..., 0] > 0.4) & inside
        img3 = (one[..., :3] * a1 + two[..., :3] * a2) / np.maximum(total, 1e-6)
        print(name, "sin nada: %.2f %%" % (100 * (inside & ~ok).sum() / inside.sum()))
        if kind == "DIFFUSE":
            brow = (k[..., 0] > 0.9) & (y > eye[1] + 0.0105) & (y < eye[1] + 0.034) & (ax > 0.005) & (ax < 0.062)
            ok &= ~(brow | dark)
        ok &= ~under
        img3 = fill(img3, ok)
        if kind == "DIFFUSE":
            # La sombra de los ojos, más suave: la mitad de lo que oscurece.
            soft = np.clip(1.6 - np.hypot((ax - eye[0]) / 0.028, (y - eye[1]) / 0.022), 0, 1) * (k[..., 0] > 0.5)
            lid = np.hypot((ax - eye[0]) / 0.0185, (y - eye[1]) / 0.0085)
            soft *= np.clip((lid - 1.0) / 0.35, 0, 1) * 0.62
            around = fill(img3, ok & (k[..., 0] > 0.5) & (np.hypot((ax - eye[0]) / 0.040, (y - eye[1]) / 0.028) > 1))
            img3 = np.maximum(img3, img3 * (1 - soft[..., None]) + around * soft[..., None])
        # En la mano, de Meshy solo el tono: sus dedos y sus uñas caen en otro sitio.
        if kind == "NORMAL":
            img3 = img3 * (1 - hand) + np.array([0.5, 0.5, 1.0], np.float32) * hand
        else:
            m = inside.astype(np.float32)[..., None]
            tone = blur(blur(img3 * m, 50), 50) / np.maximum(blur(blur(m, 50), 50), 1e-3)
            img3 = img3 * (1 - hand) + tone * hand
        mixed = np.ones((TEX, TEX, 4), np.float32); mixed[..., :3] = img3
        if kind == "DIFFUSE":
            if "ver" in ARGS:
                np.savez(ARGS[3] + "_tela.npz", img=img3.astype(np.float32), inside=inside, y=y, ax=ax, eye=eye)
            mixed = dress(img3, inside, y, ax, eye)
        img = bpy.data.images.new(name, TEX, TEX, alpha=True, is_data=kind == "NORMAL")
        img.alpha_mode = "CHANNEL_PACKED"
        img.pixels.foreach_set(mixed.astype(np.float32).ravel())
        img.filepath_raw = "%s_%s.png" % (ARGS[3], name); img.file_format = "PNG"; img.save()


main()
