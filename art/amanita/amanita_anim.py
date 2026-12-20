"""Animaciones de Amanita (RM_CHR_001, V2).

Lo usa create_amanita.py: crea una acción de Blender por clip sobre el esqueleto
RIG_Amanita, con clave en cada fotograma (30 fps), y la deja guardada en el .blend
(usuario falso + pista NLA silenciada) para que el exportador glTF la incluya.

Clips (los nombres que reconoce el juego, ver docs/arte/README.md):

    Idle       reposo, respiración y mirada         bucle   96 f  (3,2 s)
    Walk       caminar, paso corto y bamboleo        bucle   20 f  (0,67 s)
    Carry      caminar con la pila de esporas        bucle   24 f  (0,8 s)
    Harvest    agacharse, tirar y levantar la cosecha una vez 40 f (1,33 s)
    Deliver    ofrecer con una reverencia            una vez 36 f  (1,2 s)
    Celebrate  salto con giro y brazos arriba        una vez 54 f  (1,8 s)

Cómo se anima: cada clip es una función fotograma -> parámetros (inclinación de
cadera, balanceo de piernas, brazos, salto, aplastamiento...). Los bucles son sumas
de senos con periodo exacto (el primer y el último fotograma coinciden); los clips de
una vez interpolan poses clave con curvas de Hermite. Encima, el sombrero tiene un
muelle amortiguado que reacciona a los giros de la cabeza y a los saltos (retardo y
rebote, «follow-through»), simulado a 240 Hz.

Ejes, en el espacio del esqueleto (el personaje mira hacia -Y):
    +X izquierda del personaje, -Y delante, +Z arriba.
    Rx(+a) inclina hacia delante lo que apunta arriba (y hacia atrás lo que cuelga).
Los giros se dan en esos ejes y se convierten al espacio local de cada hueso.

Los pies quedan casi planos: el giro de la pierna se deshace en el pie y se añade
solo un poco de punta arriba/abajo. Las piernas compensan la inclinación de la
cadera para seguir verticales al agacharse.
"""

import math

import bpy
from mathutils import Quaternion, Vector

FPS = 30
LEG_LENGTH = 0.105  # de la cadera (Leg_L/R) al tobillo (Foot_L/R)
SPRING_FADE = 8     # fotogramas finales de un clip de una vez en los que el muelle se apaga
TAU = 2.0 * math.pi

PARAMS = (
    "root_z", "root_y", "sq", "spin",
    "pel_x", "pel_y", "pel_z", "sp_x", "sp_y", "sp_z", "hd_x", "hd_y", "hd_z",
    "cap_x", "cap_y", "cap_s",
    "armL_fwd", "armL_out", "armR_fwd", "armR_out",
    "legL", "legR", "legL_out", "legR_out", "footL", "footR",
)


# ---------------------------------------------------------------------------
# Utilidades de curvas
# ---------------------------------------------------------------------------

def keys(f, pts):
    """Interpola poses clave [(fotograma, valor), ...] con Hermite.

    Tangente cero en los extremos y en los máximos o mínimos locales (no se pasa
    de la pose clave); en el resto, la pendiente entre las claves vecinas.
    """
    if f <= pts[0][0]:
        return pts[0][1]
    if f >= pts[-1][0]:
        return pts[-1][1]
    i = 0
    while pts[i + 1][0] < f:
        i += 1

    def tangent(j):
        if j == 0 or j == len(pts) - 1:
            return 0.0
        (fa, va), (fb, vb), (fc, vc) = pts[j - 1], pts[j], pts[j + 1]
        if (vb - va) * (vc - vb) <= 0.0:
            return 0.0
        return (vc - va) / (fc - fa)

    (f0, v0), (f1, v1) = pts[i], pts[i + 1]
    h = f1 - f0
    t = (f - f0) / h
    m0, m1 = tangent(i) * h, tangent(i + 1) * h
    t2, t3 = t * t, t * t * t
    return ((2 * t3 - 3 * t2 + 1) * v0 + (t3 - 2 * t2 + t) * m0
            + (-2 * t3 + 3 * t2) * v1 + (t3 - t2) * m1)


def window(f, f0, f1):
    """1 dentro de [f0, f1] con bordes suaves de 3 fotogramas; 0 fuera."""
    def ss(x):
        x = min(1.0, max(0.0, x))
        return x * x * (3 - 2 * x)
    return ss((f - f0) / 3.0) * ss((f1 - f) / 3.0)


def parabola(f, f0, f1, height):
    """Arco de salto (caída libre) entre f0 y f1."""
    if f <= f0 or f >= f1:
        return 0.0
    u = (2.0 * f - f0 - f1) / (f1 - f0)
    return height * (1.0 - u * u)


def blank():
    return dict.fromkeys(PARAMS, 0.0)


# ---------------------------------------------------------------------------
# Clips
# ---------------------------------------------------------------------------

def idle(f):
    p = blank()
    t = f / 96.0
    breath = math.sin(TAU * 2 * t)
    p["sq"] = -0.014 * breath                   # al inspirar se estira un poco
    p["sp_x"] = -0.018 * breath
    p["pel_y"] = 0.012 * math.sin(TAU * t + 1.0)
    p["sp_y"] = 0.016 * math.sin(TAU * t)
    p["hd_x"] = 0.022 * math.sin(TAU * 2 * t - 0.8)
    p["hd_y"] = 0.05 * math.sin(TAU * t + 0.6)  # ladea la cabeza, curiosa
    p["hd_z"] = 0.08 * math.sin(TAU * t)        # mira a un lado y a otro
    arms = math.sin(TAU * 2 * t - 0.5)
    p["armL_out"] = 0.05 + 0.035 * arms
    p["armR_out"] = 0.05 + 0.035 * math.sin(TAU * 2 * t - 0.8)
    p["armL_fwd"] = 0.03 * math.sin(TAU * t)
    p["armR_fwd"] = -0.03 * math.sin(TAU * t)
    return p


def walk_cycle(f, frames, swing, lean, waddle, bob, arm_swing):
    p = blank()
    ph = TAU * f / frames
    s, c = math.sin(ph), math.cos(ph)
    leg = swing * s
    p["legL"], p["legR"] = leg, -leg
    p["footL"], p["footR"] = 0.3 * leg, -0.3 * leg   # talón al apoyar, punta al empujar
    # Baja al abrir las piernas (lo que sube el tobillo, a 0,105 m de la cadera, para que
    # los pies no floten) y sube un poco al cruzarlas.
    p["root_z"] = -LEG_LENGTH * (1.0 - math.cos(leg)) + bob * (0.5 + 0.5 * math.cos(2 * ph))
    p["pel_x"] = lean
    p["pel_y"] = -waddle * c                          # el peso pasa de un pie al otro
    p["pel_z"] = -0.07 * s                            # la cadera acompaña a la pierna
    p["sp_x"] = 0.02 * math.cos(2 * ph)
    p["sp_y"] = 0.5 * waddle * c
    p["sp_z"] = 0.06 * s                              # el torso gira al revés
    p["hd_x"] = -0.04 + 0.015 * math.cos(2 * ph - 0.5)
    p["hd_y"] = 0.25 * waddle * c
    p["hd_z"] = 0.02 * s
    p["armL_fwd"], p["armR_fwd"] = -arm_swing * s, arm_swing * s
    p["armL_out"] = p["armR_out"] = 0.1 + 0.03 * math.cos(2 * ph)
    return p


def walk(f):
    return walk_cycle(f, 20, swing=0.5, lean=0.06, waddle=0.06, bob=0.012, arm_swing=0.45)


def carry(f):
    # Pasos más cortos y prudentes, cuerpo erguido y brazos abiertos para equilibrar
    # la pila de esporas que lleva sobre el sombrero.
    p = walk_cycle(f, 24, swing=0.38, lean=-0.03, waddle=0.085, bob=0.008, arm_swing=0.0)
    ph = TAU * f / 24
    see_saw = 0.08 * math.sin(ph + 0.6)
    p["armL_out"] = 0.55 + see_saw
    p["armR_out"] = 0.55 - see_saw
    p["armL_fwd"] = 0.28 + 0.05 * math.cos(2 * ph)
    p["armR_fwd"] = 0.28 + 0.05 * math.cos(2 * ph + 0.4)
    p["hd_x"] = -0.08 + 0.01 * math.cos(2 * ph)       # mira un poco hacia arriba
    return p


def harvest(f):
    p = blank()
    # Se agacha sobre todo aplastándose (el sombrero es grande: si se inclina mucho,
    # parece que se cae) y alarga los brazos hacia la seta.
    p["pel_x"] = keys(f, [(0, 0), (7, 0.22), (11, 0.2), (14, 0.25), (17, 0.19), (22, -0.1),
                          (30, 0.02), (40, 0)])
    p["sp_x"] = keys(f, [(0, 0), (7, 0.04), (17, 0.04), (22, -0.04), (32, 0), (40, 0)])
    p["sq"] = keys(f, [(0, 0), (6, 0.14), (14, 0.14), (18, 0.04), (21, -0.08), (26, 0.03),
                       (32, 0), (40, 0)])
    p["root_z"] = parabola(f, 19, 25, 0.04)  # saltito al arrancar la seta (agacharse = aplastarse)
    p["hd_x"] = keys(f, [(0, 0), (7, 0.02), (17, 0.02), (22, -0.16), (30, -0.04), (40, 0)])
    p["hd_z"] = keys(f, [(0, 0), (22, 0), (28, 0.06), (36, 0), (40, 0)])
    # Brazos: bajan a por la seta, dan dos tirones y la levantan a la altura del pecho.
    fwd = keys(f, [(0, 0), (7, 0.85), (11, 0.8), (14, 0.95), (17, 0.75), (22, 1.9), (28, 1.7),
                   (34, 0.4), (40, 0)])
    out = keys(f, [(0, 0), (7, -0.06), (17, -0.06), (22, 0.02), (32, 0.08), (40, 0)])
    p["armL_fwd"] = p["armR_fwd"] = fwd
    p["armL_out"] = p["armR_out"] = out
    p["legL_out"] = p["legR_out"] = keys(f, [(0, 0), (7, 0.08), (17, 0.08), (24, 0), (40, 0)])
    return p


def deliver(f):
    p = blank()
    p["pel_x"] = keys(f, [(0, 0), (6, -0.06), (14, 0.19), (22, 0.17), (30, 0), (36, 0)])
    p["sp_x"] = keys(f, [(0, 0), (6, -0.04), (14, 0.05), (22, 0.04), (30, 0), (36, 0)])
    p["hd_x"] = keys(f, [(0, 0), (6, -0.05), (14, 0.0), (18, 0.08), (22, -0.02), (30, -0.06),
                         (36, 0)])
    p["sq"] = keys(f, [(0, 0), (5, 0.05), (12, -0.03), (22, 0), (36, 0)])
    fwd = keys(f, [(0, 0), (6, 1.2), (14, 1.55), (22, 1.5), (29, 0.3), (36, 0)])
    out = keys(f, [(0, 0), (6, -0.1), (14, -0.03), (22, 0.12), (29, 0.12), (36, 0)])
    p["armL_fwd"] = p["armR_fwd"] = fwd
    p["armL_out"] = p["armR_out"] = out
    return p


def celebrate(f):
    p = blank()
    # Salto grande con una vuelta entera y un saltito de remate.
    p["root_z"] = parabola(f, 8, 26, 0.24) + parabola(f, 31, 37, 0.05)
    p["sq"] = keys(f, [(0, 0), (5, 0.13), (8, -0.1), (12, -0.04), (18, 0), (25, 0), (27.5, 0.15),
                       (31, -0.05), (34, 0), (37, 0.05), (41, 0), (54, 0)])
    p["spin"] = keys(f, [(0, 0), (9, 0), (25, TAU), (54, TAU)])
    p["pel_x"] = keys(f, [(0, 0), (5, 0.2), (8, -0.08), (17, -0.1), (27.5, 0.15), (32, -0.04),
                          (40, 0), (54, 0)])
    p["hd_x"] = keys(f, [(0, 0), (5, 0.08), (10, -0.15), (20, -0.15), (27.5, 0.06), (32, -0.1),
                         (44, -0.05), (54, 0)])
    out = keys(f, [(0, 0), (5, 0), (9, 2.0), (17, 2.25), (25, 2.1), (27.5, 1.65), (32, 2.0),
                   (44, 1.9), (50, 0.4), (54, 0)])
    fwd = keys(f, [(0, 0), (5, -0.35), (9, 0.3), (25, 0.3), (44, 0.3), (50, 0.1), (54, 0)])
    wave = 0.28 * window(f, 31, 47) * math.sin(TAU * (f - 31) / 8.0)   # saluda con los brazos
    p["armL_out"], p["armR_out"] = out + wave, out - wave
    p["armL_fwd"] = p["armR_fwd"] = fwd
    legs = keys(f, [(0, 0), (8, 0), (14, 0.3), (21, 0.3), (26, 0), (54, 0)])
    p["legL"] = p["legR"] = legs
    p["legL_out"] = p["legR_out"] = keys(f, [(0, 0), (9, 0), (14, 0.14), (22, 0.14), (27, 0),
                                             (54, 0)])
    p["footL"] = p["footR"] = keys(f, [(0, 0), (8, 0), (11, -0.25), (22, -0.2), (26, 0), (54, 0)])
    return p


# nombre, fotogramas, bucle, función
CLIPS = [
    ("Idle", 96, True, idle),
    ("Walk", 20, True, walk),
    ("Carry", 24, True, carry),
    ("Harvest", 40, False, harvest),
    ("Deliver", 36, False, deliver),
    ("Celebrate", 54, False, celebrate),
]


# ---------------------------------------------------------------------------
# Muelle del sombrero
# ---------------------------------------------------------------------------

CAP_FREQ = 2.3      # Hz
CAP_DAMPING = 0.32  # fracción del amortiguamiento crítico
CAP_TILT_GAIN = 0.8
CAP_SQUASH_GAIN = 0.45
CAP_MAX_TILT = 0.16
CAP_MAX_SQUASH = 0.07
SUBSTEPS = 8


def add_cap_spring(fn, frames, loop):
    """Devuelve la lista de parámetros por fotograma con el muelle del sombrero."""
    dt = 1.0 / (FPS * SUBSTEPS)
    w = TAU * CAP_FREQ
    k, c = w * w, 2.0 * CAP_DAMPING * w

    def at(f):
        return fn(f % frames) if loop else fn(min(max(f, 0.0), frames))

    def drive(f):
        p = at(f)
        return (p["pel_x"] + p["sp_x"] + p["hd_x"],
                p["pel_y"] + p["sp_y"] + p["hd_y"],
                p["root_z"])

    def accel(f):
        h = 1.0 / SUBSTEPS
        a, b, cc = drive(f - h), drive(f), drive(f + h)
        hs = h / FPS
        return [(a[i] - 2 * b[i] + cc[i]) / (hs * hs) for i in range(3)]

    periods = 4 if loop else 1
    state = [0.0, 0.0, 0.0]   # inclinación x, inclinación y, estiramiento
    vel = [0.0, 0.0, 0.0]
    record = {}
    total = frames * periods
    start_record = frames * (periods - 1)
    for n in range(total * SUBSTEPS + 1):
        f = n / SUBSTEPS
        if n % SUBSTEPS == 0 and f >= start_record:
            record[int(round(f - start_record))] = tuple(state)
        ax, ay, az = accel(f)
        drives = (-CAP_TILT_GAIN * ax, -CAP_TILT_GAIN * ay, -CAP_SQUASH_GAIN * az)
        for i in range(3):
            acc = -k * state[i] - c * vel[i] + drives[i]
            vel[i] += acc * dt
            state[i] += vel[i] * dt

    out = []
    for f in range(frames + 1):
        p = fn(f if not loop else f % frames)
        sx, sy, ss = record[f] if not loop else record[f % frames]
        if not loop:
            # Los clips de una vez acaban exactamente en reposo.
            u = min(1.0, max(0.0, (frames - f) / SPRING_FADE))
            fade = u * u * (3 - 2 * u)
            sx, sy, ss = sx * fade, sy * fade, ss * fade
        # Límite suave: el sombrero nunca se pasa de CAP_MAX_TILT / CAP_MAX_SQUASH, sin topes bruscos.
        p["cap_x"] += CAP_MAX_TILT * math.tanh(sx / CAP_MAX_TILT)
        p["cap_y"] += CAP_MAX_TILT * math.tanh(sy / CAP_MAX_TILT)
        p["cap_s"] += CAP_MAX_SQUASH * math.tanh(ss / CAP_MAX_SQUASH)
        out.append(p)
    return out


# ---------------------------------------------------------------------------
# De parámetros a huesos
# ---------------------------------------------------------------------------

def rx(a):
    return Quaternion((1, 0, 0), a)


def ry(a):
    return Quaternion((0, 1, 0), a)


def rz(a):
    return Quaternion((0, 0, 1), a)


def euler(x, y, z):
    return rz(z) @ ry(y) @ rx(x)


def solve(p):
    """Parámetros -> {hueso: (giro, posición, escala)} en el espacio del esqueleto."""
    pelvis = euler(p["pel_x"], p["pel_y"], p["pel_z"])
    leg_l = ry(-p["legL_out"]) @ rx(-p["legL"])
    leg_r = ry(p["legR_out"]) @ rx(-p["legR"])
    sq, cs = p["sq"], p["cap_s"]
    return {
        "Root": (rz(p["spin"]), Vector((0.0, p["root_y"], p["root_z"])),
                 Vector((1 + sq * 0.5, 1 + sq * 0.5, 1 - sq))),
        "Pelvis": (pelvis, None, None),
        "Spine": (euler(p["sp_x"], p["sp_y"], p["sp_z"]), None, None),
        "Head": (euler(p["hd_x"], p["hd_y"], p["hd_z"]), None, None),
        "Cap": (euler(p["cap_x"], p["cap_y"], 0.0), None,
                Vector((1 - cs * 0.5, 1 - cs * 0.5, 1 + cs))),
        "Arm_L": (ry(-p["armL_out"]) @ rx(-p["armL_fwd"]), None, None),
        "Arm_R": (ry(p["armR_out"]) @ rx(-p["armR_fwd"]), None, None),
        # Las piernas compensan la cadera; los pies deshacen el giro de la pierna.
        "Leg_L": (pelvis.inverted() @ leg_l, None, None),
        "Leg_R": (pelvis.inverted() @ leg_r, None, None),
        "Foot_L": (leg_l.inverted() @ rx(-p["footL"]), None, None),
        "Foot_R": (leg_r.inverted() @ rx(-p["footR"]), None, None),
    }


def to_local(bone, rot, loc, scale):
    """Pasa un giro/posición/escala del espacio del esqueleto al espacio del hueso."""
    m = bone.matrix_local.to_3x3()
    mi = m.inverted()
    q = (mi @ rot.to_matrix() @ m).to_quaternion()
    loc_l = mi @ loc if loc is not None else Vector((0, 0, 0))
    if scale is not None:
        # Escala por ejes del esqueleto -> ejes del hueso (los huesos que se escalan
        # están alineados con los ejes, así que basta con permutar).
        d = (scale.x - 1, scale.y - 1, scale.z - 1)
        scale_l = Vector([1 + sum(abs(mi[i][j]) * d[j] for j in range(3)) for i in range(3)])
    else:
        scale_l = Vector((1, 1, 1))
    return q, loc_l, scale_l


def reset_pose(rig):
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)


def create_animations(rig, scene):
    """Crea las acciones de CLIPS sobre `rig`. Devuelve {nombre: (fotogramas, bucle)}."""
    scene.render.fps = FPS
    scene.render.fps_base = 1.0
    prefs = bpy.context.preferences.edit
    old_interp = prefs.keyframe_new_interpolation_type
    prefs.keyframe_new_interpolation_type = "LINEAR"  # hay clave en cada fotograma

    rig.animation_data_create()
    reset_pose(rig)
    info = {}
    for name, frames, loop, fn in CLIPS:
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        rig.animation_data.action = action
        previous = {}
        for f, params in enumerate(add_cap_spring(fn, frames, loop)):
            for bone_name, (rot, loc, scale) in solve(params).items():
                pb = rig.pose.bones[bone_name]
                q, loc_l, scale_l = to_local(pb.bone, rot, loc, scale)
                prev = previous.get(bone_name)
                if prev is not None and prev.dot(q) < 0.0:
                    q.negate()  # mismo hemisferio que el fotograma anterior
                previous[bone_name] = q.copy()
                pb.rotation_quaternion = q
                pb.location = loc_l
                pb.scale = scale_l
                for path in ("rotation_quaternion", "location", "scale"):
                    pb.keyframe_insert(data_path=path, frame=f, group=bone_name)
        action.use_frame_range = True
        action.frame_start = 0
        action.frame_end = frames
        action.use_cyclic = loop
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, action)
        track.mute = True
        rig.animation_data.action = None
        info[name] = (frames, loop)
    reset_pose(rig)
    prefs.keyframe_new_interpolation_type = old_interp
    return info
