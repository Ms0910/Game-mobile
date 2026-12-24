"""Engancha el esqueleto arquero de Meshy a los huesos del juego y le separa el arco (Blender, sin ventana):

  blender -b --factory-startup -P esqueleto.py -- <modelo.glb> <carpeta de vistas_ropa.gd> <huesos.txt> <salida>

`huesos.txt` lo saca art/adulto/esqueleto_meshy.gd: cada hueso del cuerpo «hombre» y dónde está en reposo. La malla se queda
en la postura en la que la hizo Meshy: lo que se guarda por hueso es el paso de ahí al reposo del juego (<salida>.pasos), que va
en la Skin. Así, con los brazos como los trae, no se deforma nada.

Es una sola pieza, así que el arco, la cuerda y la flecha se cortan por zonas. Las medidas de abajo son de este modelo: x hacia
su izquierda, y arriba, z hacia delante, en metros.

Deja <salida>_cuerpo y <salida>_arco (.verts y .tris), <salida>.pesos, .pasos y .cuerda, y las texturas _color, _orm y _luz (los
ojos). La primera vez guarda alto.blend y bajo.blend al lado, para hornear.py.
"""
import os
import sys
import bpy, bmesh
import numpy as np

MODEL, REF, BONES, OUT = sys.argv[sys.argv.index("--") + 1:][:4]
FOLDER = os.path.dirname(OUT)
TRIS = 64000
TEX = 2048
# De su tamaño al del cuerpo del juego: los ojos, a la misma altura.
SCALE = 0.935
MID = -0.165
FLOOR = -0.95

J = {
    "RightArm": (-.365, .56, -.175), "RightForeArm": (-.545, .33, -.115), "RightHand": (-.285, .225, .065), "RightKnuckles": (-.215, .185, .105),
    "LeftArm": (.035, .56, -.15), "LeftForeArm": (.09, .21, -.095), "LeftHand": (.145, .045, .125), "LeftKnuckles": (.188, -.012, .214),
    "RightUpLeg": (-.275, .05, -.145), "RightLeg": (-.40, -.38, -.145), "RightFoot": (-.465, -.878, -.255), "RightToeBase": (-.52, -.925, -.11),
    "LeftUpLeg": (-.055, .05, -.13), "LeftLeg": (.045, -.38, -.08), "LeftFoot": (.165, -.878, -.17), "LeftToeBase": (.21, -.925, .0),
}
J = {k: np.array(v) for k, v in J.items()}
# El arco, de punta a punta; por dónde lo agarra; y los nudos de la cuerda.
BOW = np.array([(.42, .89, .31), (.38, .80, .30), (.345, .74, .28), (.345, .60, .28), (.36, .50, .29), (.365, .40, .295), (.35, .30, .295), (.30, .20, .275),
                (.255, .10, .245), (.212, .045, .225), (.188, -.012, .214), (.165, -.07, .205), (.165, -.15, .21), (.155, -.22, .21), (.115, -.30, .195),
                (.05, -.40, .16), (-.02, -.50, .125), (-.065, -.60, .10), (-.05, -.69, .115)])
GRIP = np.array((.188, -.012, .214))
GRIP_UP = np.array((.045, .11, .02))
KNOTS = np.array([(.313, .71, .257), (-.045, -.47, .118)])
ARROW = np.array([(-.16, .205, .095), (.60, -.17, .42)])
# Lo que hay de la mano a la cuerda en el juego (HeroCombat.STRING).
STRING = 0.1525


def unit(v):
    return v / np.linalg.norm(v)


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def to_segment(p, a, b):
    """Distancia al segmento y por dónde cae (0 a 1; fuera, sigue)."""
    ab = b - a
    t = (p - a) @ ab / (ab @ ab)
    return np.linalg.norm(p - a - np.clip(t, 0, 1)[:, None] * ab, axis=1), t


def to_line(p, line):
    return np.min([to_segment(p, line[i], line[i + 1])[0] for i in range(len(line) - 1)], axis=0)


# --- El modelo, aligerado
low_path = FOLDER + "/bajo.blend"
if not os.path.exists(low_path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=MODEL)
    ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new(); bm.from_mesh(ob.data)
    # Meshy parte los vértices por las costuras del UV.
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00002)
    bm.to_mesh(ob.data); bm.free()
    bpy.ops.wm.save_as_mainfile(filepath=FOLDER + "/alto.blend")
    mod = ob.modifiers.new("d", "DECIMATE"); mod.ratio = TRIS / len(ob.data.polygons); mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.wm.save_as_mainfile(filepath=low_path)
else:
    bpy.ops.wm.open_mainfile(filepath=low_path)
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
me = ob.data
n = len(me.vertices)
co = np.empty(n * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
p = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)
f = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", f); f = f.reshape(-1, 3)
uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 3, 2)
images = {}
for x in me.materials[0].node_tree.nodes:
    if x.type == "TEX_IMAGE":
        for l in x.outputs[0].links:
            images[l.to_node.type if l.to_node.type != "BSDF_PRINCIPLED" else l.to_socket.name] = x.image


def pixels(img):
    a = np.empty(img.size[0] * img.size[1] * 4, np.float32); img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)[..., :3].copy()


color = pixels(images["Base Color"])

# --- Cortar el arco, la cuerda y la flecha: todo lo que queda delante y no es el antebrazo, la mano ni el pie
x, y, z = p.T
bow_d = to_line(p, BOW)
arrow_d, arrow_t = to_segment(p, *ARROW)
fore_d, fore_t = to_segment(p, J["LeftForeArm"], np.array((.165, .015, .165)))
fore = fore_d < 0.085 - 0.028 * np.clip(fore_t, 0, 1)
up = unit(GRIP_UP)
high = (p - GRIP) @ up
fist = (np.linalg.norm(p - GRIP, axis=1) < 0.095) & (high > -0.058) & (high < 0.052)
front = (x > -.148) & (z > .065) & (y > -.8)
arrow = (arrow_d < 0.0165) & (arrow_t > 0.02)
gone = (front & ~fore & ~fist) | (arrow & front)
bow = front & (bow_d < 0.075) & ~arrow & ~fore & ((high < -0.05) | (high > 0.045))
for a, b in ((KNOTS[0], np.array((-.045, .15, .145))), (np.array((-.045, .15, .13)), KNOTS[1])):
    d, t = to_segment(p, a, b)
    bow &= ~((d < 0.012) & (t > 0.05) & (t < 0.95))


def biggest(faces, count=1, least=0):
    """Los trozos más grandes de esa parte."""
    lab = np.arange(n)
    e = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]]])
    while True:
        m = np.minimum(lab[e[:, 0]], lab[e[:, 1]]); new = lab.copy()
        np.minimum.at(new, e[:, 0], m); np.minimum.at(new, e[:, 1], m); new = new[new]
        if (new == lab).all():
            break
        lab = new
    ids, sizes = np.unique(lab[faces[:, 0]], return_counts=True)
    order = np.argsort(-sizes)
    print("trozos:", sizes[order][:8])
    return np.isin(lab[faces[:, 0]], [ids[i] for i in order[:count] if sizes[i] > least])


# Un trozo pequeño del cuerpo puede haberse quedado suelto (el puño): solo se tiran las migas.
keep = ~gone[f].any(1)
body_f = np.flatnonzero(keep); body_f = body_f[biggest(f[body_f], 6, 150)]
bow_f = np.flatnonzero(bow[f].all(1)); bow_f = bow_f[biggest(f[bow_f], 2, 100)]
print("cuerpo:", len(body_f), "arco:", len(bow_f), "triángulos")

# --- Los huesos: los de vistas_ropa (el orden de la Skin) y dónde están en reposo
names = [b.replace("mixamorig_", "") for b in open("%s/hombre.huesos" % REF).read().split()]
rest = {}
for line in open(BONES):
    k, *r = line.split()
    rest[k.replace("mixamorig_", "")] = np.array([float(v) for v in r]).reshape(-1, 3)
at = {k: v[0] for k, v in rest.items()}  # origen; luego la base, por columnas, y (manos) el hueco del puño


def frame(a, b):
    """Base con el primer eje en `a` y el segundo hacia `b`."""
    a = unit(a); b = unit(b - a * (a @ b))
    return np.stack([a, b, np.cross(a, b)], 1)


def move(src, dst, s0, d0, along=SCALE):
    m = dst @ np.diag([along, SCALE, SCALE]) @ src.T
    return m, d0 - m @ s0


body = (np.eye(3) * SCALE, np.array((-MID * SCALE, -FLOOR * SCALE, 0.15)))
steps = {k: body for k in ("Hips", "Spine", "Spine1", "Spine2", "Neck", "NeckTwist", "Head", "LeftShoulder", "RightShoulder")}
for side, way in (("Left", 1.0), ("Right", -1.0)):
    # Brazo y antebrazo: por el eje del codo, que está doblado; en reposo dobla hacia delante.
    a, b, c, k = (J[side + q] for q in ("Arm", "ForeArm", "Hand", "Knuckles"))
    A, B, C = (at[side + q] for q in ("Arm", "ForeArm", "Hand"))
    hinge = np.cross(b - a, c - b); hinge_to = np.cross(B - A, np.array((0, 0, 1.0)))
    steps[side + "Arm"] = steps[side + "ArmTwist"] = move(frame(b - a, hinge), frame(B - A, hinge_to), a, A, np.linalg.norm(B - A) / np.linalg.norm(b - a))
    steps[side + "ForeArm"] = steps[side + "ForeArmTwist"] = move(frame(c - b, hinge), frame(C - B, hinge_to), b, B, np.linalg.norm(C - B) / np.linalg.norm(c - b))
    # Las manos, por lo que cogen: la izquierda, el arco; la derecha, con el índice arriba.
    hold = rest[side + "Hand"][4:]
    if side == "Left":
        steps["LeftHand"] = move(frame(GRIP_UP, k - c), np.stack([hold[2], hold[1], np.cross(hold[2], hold[1])], 1), GRIP, hold[0])
    else:
        thumb = at[side + "HandIndex1"] - at[side + "HandPinky1"]
        fingers = (at[side + "HandIndex1"] + at[side + "HandPinky1"]) / 2 - C
        steps["RightHand"] = move(frame(k - c, np.array((.35, .9, .1))), frame(fingers, thumb), c, C)
    # Las piernas, con la rodilla hacia donde mira el pie.
    a, b, c, k = (J[side + q] for q in ("UpLeg", "Leg", "Foot", "ToeBase"))
    A, B, C, K = (at[side + q] for q in ("UpLeg", "Leg", "Foot", "ToeBase"))
    flat = np.array((1.0, 0, 1.0))
    toe, toe_to = unit((k - c) * flat), unit((K - C) * flat)
    steps[side + "UpLeg"] = steps[side + "UpLegTwist"] = move(frame(b - a, toe * 0.5 + np.array((0, 0, .5))), frame(B - A, toe_to), a, A, np.linalg.norm(B - A) / np.linalg.norm(b - a))
    steps[side + "Leg"] = steps[side + "LegTwist"] = move(frame(c - b, toe), frame(C - B, toe_to), b, B, np.linalg.norm(C - B) / np.linalg.norm(c - b))
    upright = np.array((0, 1.0, 0))
    steps[side + "Foot"] = move(frame(upright, toe), frame(upright, toe_to), np.array((c[0], FLOOR, c[2])), C * flat)
    steps[side + "ToeBase"] = steps[side + "Foot"]
for q in ("LeftHand", "RightHand"):
    m, t = steps[q]
    print(q, "la muñeca cae a %.1f cm" % (100 * np.linalg.norm(m @ J[q] + t - at[q])))

# --- Pesos
# El hueso, más claro que la ropa: separa la mano del brazalete.
h_, w_ = color.shape[:2]
light = np.zeros(n); times = np.zeros(n)
mids = uv.mean(1); tone = color[np.clip((mids[:, 1] * h_).astype(int), 0, h_ - 1), np.clip((mids[:, 0] * w_).astype(int), 0, w_ - 1)].min(1)
for k in range(3):
    np.add.at(light, f[:, k], tone); np.add.at(times, f[:, k], 1)
light /= np.maximum(times, 1)
hands = np.zeros(n, bool)
raw = np.fromfile("%s/hombre.pesos" % REF, np.float32).reshape(-1, 18)
bp = np.array([[float(v) for v in l.split()[1:]] for l in open("%s/hombre.obj" % REF) if l.startswith("v ")])
bw = np.zeros((len(bp), len(names)))
for k in range(8):
    np.add.at(bw, (np.arange(len(bp)), raw[:, k].astype(int)), raw[:, 8 + k])
W = {k: np.zeros(n) for k in steps}


NEXT = {"Arm": "ForeArm", "ForeArm": "Hand", "UpLeg": "Leg", "Leg": "Foot"}


def share(bone, t):
    """Qué parte se lleva el hueso de giro, según lo lejos que cae por el hueso: como en el cuerpo del juego."""
    side = "Left" if bone.startswith("Left") else "Right"
    a, b = at[bone], at[side + NEXT[bone[len(side):]]]
    own, twist = bw[:, names.index(bone)], bw[:, names.index(bone + "Twist")]
    there = own + twist > 0.6
    s = (bp[there] - a) @ (b - a) / ((b - a) @ (b - a))
    r = twist[there] / (own + twist)[there]
    bins = np.linspace(0, 1, 11)
    mean = [r[np.abs(s - q) < 0.08].mean() if (np.abs(s - q) < 0.08).any() else np.nan for q in bins]
    ok = ~np.isnan(mean)
    return np.interp(t, bins[ok], np.array(mean)[ok])


dx = x - MID
arms = np.zeros(n)
left = np.ones(n)  # lo que queda por repartir
# El carcaj, de una pieza con el pecho.
axis_a, axis_b = np.array((-.13, .07)), np.array((-.40, .80))
q2 = p[:, :2] - axis_a; way2 = (axis_b - axis_a) / np.linalg.norm(axis_b - axis_a)
aside = np.abs(q2[:, 0] * way2[1] - q2[:, 1] * way2[0])
quiver = ((z < -.29) & (aside < .115) & (y > .05)) | ((y > .60) & (x < -.27) & (z < -.21))
W["Spine2"] += quiver; left -= quiver
for side, sign in (("Right", -1.0), ("Left", 1.0)):
    a, b, c = J[side + "Arm"], J[side + "ForeArm"], J[side + "Hand"]
    d1, t1 = to_segment(p, a, b)
    end = c + (c - b) * 0.12
    d2, t2 = to_segment(p, b, end)
    tatters = (x < -.455) & (y > .05) & (y < .5) if side == "Right" else (d2 < .11) & (z > .05) & (x > .03)
    # La mano: lo claro donde acaba el brazalete, y todo lo que hay más allá.
    if side == "Right":
        cuff, close, beyond = np.array((-.262, .218, .08)), .02, .02
        around = (x > -.30) & (x < -.13) & (y > .13) & (y < .28) & (z > .035)
    else:
        cuff, close, beyond = np.array((.158, .025, .158)), .025, .03
        around = np.linalg.norm(p - GRIP, axis=1) < .11
    s = (p - cuff) @ unit(cuff - b)
    hand = around & ((s > beyond) | (s > -close) & (light > .22))
    hands |= hand
    limb = ((d1 < .062) & (y > .2)) | (d2 < (.10 if side == "Right" else .088)) | tatters | hand
    # Lo que ya es del tronco: el costado y la capa.
    limb &= ~((sign * dx < .16) & (d2 > .085) & ~hand) & ~quiver
    if side == "Left":
        limb &= ~((x < .035) & (y < .32)) | hand
    top = np.where(hand, 1.0, ease(-.02, .30, t1) * limb)
    arms = np.maximum(arms, top)
    # En el codo y en la muñeca se pasa de un hueso a otro.
    fold = unit(unit(b - a) + unit(c - b))
    elbow = ease(-.045, .045, (p - b) @ fold) * (d2 < .13)
    if side == "Right":
        elbow = np.maximum(elbow, tatters * ease(.40, .34, y))
    elbow = np.where(hand, 1.0, elbow)
    wrist = hand * 1.0
    w = top * left
    twist = share(side + "Arm", np.clip(t1, 0, 1))
    W[side + "Arm"] += w * (1 - elbow) * (1 - twist); W[side + "ArmTwist"] += w * (1 - elbow) * twist
    s = np.clip((p - b) @ (c - b) / ((c - b) @ (c - b)), 0, 1); twist = share(side + "ForeArm", s)
    W[side + "ForeArm"] += w * elbow * (1 - wrist) * (1 - twist); W[side + "ForeArmTwist"] += w * elbow * (1 - wrist) * twist
    W[side + "Hand"] += w * elbow * wrist
    left = left * (1 - top)
# Las piernas: los huesos y las botas; la falda y la capa las siguen a medias.
for side, sign in (("Right", -1.0), ("Left", 1.0)):
    a, b, c, k = (J[side + q] for q in ("UpLeg", "Leg", "Foot", "ToeBase"))
    d1, t1 = to_segment(p, a, b); d2, t2 = to_segment(p, b, c)
    mine = sign * dx > 0
    limb = (((d1 < .058) & (y < -.02)) | (d1 < .08) & (y < -.30) | (d2 < .10) & (y < -.36) | (y < -.75)) & mine & ((z > -.27) | (y < -.42) & (np.abs(x - (b[0] + (c[0] - b[0]) * t2)) < .085))
    limb |= (y < -.75) & mine
    knee = ease(.05, -.05, (p - b) @ unit(b - c))
    ankle = ease(-.80, -.875, y)
    ball = ease(.0, .06, (p - k) @ unit((k - c) * np.array((1, 0, 1))))
    w = limb * left
    twist = share(side + "UpLeg", np.clip(t1, 0, 1)); W[side + "UpLeg"] += w * (1 - knee) * (1 - twist); W[side + "UpLegTwist"] += w * (1 - knee) * twist
    twist = share(side + "Leg", np.clip(t2, 0, 1)); W[side + "Leg"] += w * knee * (1 - ankle) * (1 - twist); W[side + "LegTwist"] += w * knee * (1 - ankle) * twist
    W[side + "Foot"] += w * knee * ankle * (1 - ball); W[side + "ToeBase"] += w * knee * ankle * ball
    left = left * (1 - limb)
cloth = left * ease(.06, -.35, y) * 0.62
for side, sign in (("Right", -1.0), ("Left", 1.0)):
    W[side + "UpLeg"] += cloth * ease(-.11, .11, sign * dx)
left = left - cloth
# La cabeza: la calavera entera, y la capucha cada vez más.
skull = np.linalg.norm((p - np.array((-.16, .80, -.10))) / np.array((.095, .125, .13)), axis=1) < 1
near = np.abs(dx) < .21
head = np.maximum(ease(.67, .76, y), skull) * near * left
W["Head"] += head; left = left - head
neck = ease(.57, .67, y) * near * left
W["Neck"] += neck; left = left - neck
for side, sign in (("Right", -1.0), ("Left", 1.0)):
    s = 0.85 * ease(.085, .19, sign * dx) * ease(.36, .50, y) * left
    W[side + "Shoulder"] += s; left = left - s
# El tronco, vértebra a vértebra.
marks = [(at[k][1] / SCALE + FLOOR) for k in ("Hips", "Spine", "Spine1", "Spine2")]
stops = [marks[1] - .02, marks[2], marks[3], marks[3] + .06]
for k, name in enumerate(("Hips", "Spine", "Spine1", "Spine2")):
    W[name] += left * np.interp(y, stops, np.eye(4)[k])

# La malla viene soldada donde la capa roza el brazo: esos triángulos se estirarían al levantarlo.
web = (np.ptp(arms[f[body_f]], axis=1) > .75) & (p[f[body_f]].mean(1)[:, 1] < .45)
print("soldaduras quitadas:", web.sum())
body_f = body_f[~web]
body_f = body_f[biggest(f[body_f], 6, 150)]
names_used = [k for k in names if k in W]
w = np.stack([W[k] for k in names_used], 1)
edges = np.concatenate([f[body_f][:, [0, 1]], f[body_f][:, [1, 2]], f[body_f][:, [2, 0]]])
count = np.bincount(edges.ravel(), minlength=n)[:, None]
rigid = (quiver | skull | hands)[:, None]
for _ in range(6):
    s = np.zeros_like(w)
    np.add.at(s, edges[:, 0], w[edges[:, 1]]); np.add.at(s, edges[:, 1], w[edges[:, 0]])
    w = np.where(rigid | (count == 0), w, w * 0.5 + s / np.maximum(count, 1) * 0.5)
order = np.argsort(-w, 1)[:, :8]
top = np.take_along_axis(w, order, 1); top /= top.sum(1, keepdims=True)


# --- Salida
def normals(q, faces):
    c = np.cross(q[faces[:, 1]] - q[faces[:, 0]], q[faces[:, 2]] - q[faces[:, 0]])
    out = np.zeros_like(q)
    for k in range(3):
        np.add.at(out, faces[:, k], c)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]


whole = normals(p, f)


def write(name, q, nn, faces, fuv):
    """Parte los vértices en las costuras; devuelve de cuál viene cada uno."""
    key = np.concatenate([faces.reshape(-1, 1), np.round(fuv.reshape(-1, 2) * 100000)], 1).astype(np.int64)
    _, first, index = np.unique(key, axis=0, return_index=True, return_inverse=True)
    vid = faces.reshape(-1)[first]; vuv = fuv.reshape(-1, 2)[first]
    np.concatenate([q[vid], nn[vid], vuv[:, :1], 1 - vuv[:, 1:]], 1).astype(np.float32).tofile("%s_%s.verts" % (OUT, name))
    index.ravel().astype(np.int32).tofile("%s_%s.tris" % (OUT, name))
    print("%s: %d vértices, %d triángulos" % (name, len(vid), len(faces)))
    return vid


vid = write("cuerpo", p, whole, f[body_f], uv[body_f])
np.concatenate([order[vid], top[vid]], 1).astype(np.float32).tofile(OUT + ".pesos")
with open(OUT + ".pasos", "w") as out:
    for k in names_used:
        m, t = steps[k]
        out.write("mixamorig_%s %s\n" % (k, " ".join("%.7f" % v for v in np.concatenate([m.T.ravel(), t]))))

# El arco: el origen en la mano, a lo largo +Y y la cuerda hacia +X, como el del juego.
Y = unit(KNOTS[0] - KNOTS[1])
X = (KNOTS[0] + KNOTS[1]) / 2 - GRIP
X = unit(X - Y * (X @ Y))
B = np.stack([X, Y, np.cross(X, Y)], 1)
q = (p - GRIP) @ B * SCALE
knots = (KNOTS - GRIP) @ B * SCALE
# La cuerda del juego va más lejos de la mano: se doblan más las palas, sin engordarlas.
extra = STRING - knots[:, 0]


def bend(q):
    q = q.copy()
    for k, sign in ((0, 1), (1, -1)):
        s = np.clip(q[:, 1] / knots[k, 1], 0, 1.3)
        q[:, 0] += np.where(q[:, 1] * sign > 0, extra[k] * s ** 1.6, 0)
        q[:, 2] -= np.where(q[:, 1] * sign > 0, knots[k, 2] * s, 0)
    return q


q = bend(q)
# Lo que tapaba la mano: un cilindro, con el color de lo de al lado.
bf, bu = f[bow_f], uv[bow_f]
close = np.abs((p[bf].mean(1) - GRIP) @ up) < .10
mean_uv = bu[np.argmin(np.where(close, np.abs(light[bf].mean(1) - .07), 9))].mean(0)
line = bend((GRIP + np.outer(np.linspace(-.085, .075, 7), up) - GRIP) @ B * SCALE)
ring = np.linspace(0, 2 * np.pi, 12, endpoint=False)
tube = np.concatenate([c + np.stack([np.cos(ring), 0 * ring, np.sin(ring)], 1) * .0165 for c in line])
tf = []
for i in range(len(line) - 1):
    for k in range(12):
        a, b = i * 12 + k, i * 12 + (k + 1) % 12
        tf += [(a, a + 12, b), (b, a + 12, b + 12)]
tf = np.array(tf)
all_q = np.concatenate([q, tube]); all_f = np.concatenate([bf, tf + n])
write("arco", all_q, normals(all_q, all_f), all_f, np.concatenate([bu, np.broadcast_to(mean_uv, (len(tf), 3, 2))]))
knots = bend(knots)
open(OUT + ".cuerda", "w").write(" ".join("%.5f" % v for v in knots.ravel()))
print("cuerda:", np.round(knots, 3).tolist())


def save(name, a, data=True, size=TEX):
    h, wide = a.shape[:2]
    img = bpy.data.images.new(name, wide, h, alpha=False, is_data=data)
    buf = np.ones((h, wide, 4), np.float32); buf[..., :3] = a
    img.pixels.foreach_set(buf.ravel())
    if wide > size:
        img.scale(size, size)
    img.filepath_raw = "%s_%s.png" % (OUT, name); img.file_format = "PNG"; img.save()


save("color", color, False)
save("orm", pixels(images["SEPARATE_COLOR"]))
# Los ojos, lo único azul vivo, brillan solos.
blue = np.clip((color[..., 2] - 1.25 * color[..., 0] - .06) * 6, 0, 1)[..., None]
print("brilla: %.3f %%" % (100 * (blue > .3).mean()))
save("luz", color * blue, False, 1024)
