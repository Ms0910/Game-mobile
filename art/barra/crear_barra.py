"""Hace el arte de la barra de habilidades (assets/textures/barra): la cabeza del dragón, las alas, el marco y los emblemas.

  blender -b --factory-startup --python art/barra/crear_barra.py                    todo
  blender -b --factory-startup --python art/barra/crear_barra.py -- dragon ala      solo esas piezas

La cabeza se esculpe con volúmenes que se funden unos con otros; lo demás son relieves. Todo lleva el mismo metal y las mismas
luces. Las medidas de los relieves van en píxeles de la interfaz (1600x900); se dibujan a SCALE veces ese tamaño.
"""
import os
import sys

import bpy
import numpy as np
import openvdb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "textures", "barra")
SCALE = 2
# Con BORRADOR=1 en el entorno sale en unos segundos, con menos detalle.
DRAFT = os.environ.get("BORRADOR") == "1"
SAMPLES = 12 if DRAFT else 48

# Color, metal, aspereza y brillo propio de cada materia.
IRON = ((0.075, 0.070, 0.068), 1.0, 0.50, 0.0)
BRONZE = ((0.33, 0.195, 0.085), 1.0, 0.40, 0.0)
GOLD = ((0.60, 0.40, 0.165), 1.0, 0.32, 0.0)
ROOT = ((0.115, 0.066, 0.036), 0.15, 0.62, 0.0)
LEATHER = ((0.034, 0.013, 0.010), 0.0, 0.52, 0.0)
BONE = ((0.50, 0.40, 0.26), 0.0, 0.45, 0.0)
HORN = ((0.085, 0.066, 0.052), 0.35, 0.36, 0.0)
DARK = ((0.012, 0.010, 0.009), 0.0, 0.85, 0.0)
EYE = ((0.13, 0.62, 0.30), 0.0, 0.3, 0.75)
# Las de los poderes, que se encienden.
FIRE = ((0.95, 0.16, 0.02), 0.0, 0.4, 0.75)
FLAME = ((1.0, 0.58, 0.12), 0.0, 0.4, 1.1)
ICE = ((0.22, 0.62, 0.95), 0.1, 0.22, 0.55)
MOON = ((0.50, 0.66, 1.0), 0.1, 0.25, 0.75)
SPARK = ((0.12, 0.62, 1.0), 0.0, 0.3, 1.0)
MOSS = ((0.24, 0.72, 0.14), 0.0, 0.4, 0.65)
SUN = ((1.0, 0.72, 0.26), 0.0, 0.3, 0.9)
SHADE = ((0.36, 0.10, 0.80), 0.1, 0.3, 0.75)
ROSE = ((1.0, 0.36, 0.78), 0.0, 0.3, 0.85)


# --- Ruido y mezclas -------------------------------------------------------------------

def noise(x, y, seed=0):
    xi, yi = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    u, v = x - xi, y - yi
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)

    def at(a, b):
        n = np.sin(a * 127.1 + b * 311.7 + seed * 74.7) * 43758.5453
        return n - np.floor(n)

    return (at(xi, yi) * (1 - u) + at(xi + 1, yi) * u) * (1 - v) + (at(xi, yi + 1) * (1 - u) + at(xi + 1, yi + 1) * u) * v


def fbm(x, y, seed=0):
    return sum(noise(x * 2 ** i, y * 2 ** i, seed + i) * 0.5 ** (i + 1) for i in range(4)) / 0.9375


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def scales(u, v):
    """Escamas en filas que se montan unas sobre otras, hacia abajo: 0 en las juntas, 1 en lo alto."""
    best = np.zeros_like(u)
    row = np.floor(v)
    for i in (1, 0, -1):
        r = row + i
        cx = np.floor(u + 0.5 * (r % 2)) + 0.5 - 0.5 * (r % 2)
        dx, dy = u - cx, v - (r + 0.75)
        d = np.sqrt((dx * 1.05) ** 2 + (dy * 0.62) ** 2) / 0.62
        inside = d < 1
        lift = (0.45 + 0.55 * np.clip(-dy * 0.8 + 0.4, 0, 1)) * np.sqrt(np.clip(1 - d ** 4, 0, 1)) + 0.12 * step(0.10, 0.0, np.abs(dx))
        best = np.where(inside, lift, best)
    return best


# --- Escenario ---------------------------------------------------------------------------

def stage():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("cielo")
    scene.world = world
    world.use_nodes = True
    nodes, links = world.node_tree.nodes, world.node_tree.links
    # Lo que refleja el metal: claro y cálido arriba, oscuro y algo verde abajo.
    coord = nodes.new("ShaderNodeTexCoord")
    split = nodes.new("ShaderNodeSeparateXYZ")
    ramp = nodes.new("ShaderNodeValToRGB")
    add = nodes.new("ShaderNodeMath")
    add.operation = "MULTIPLY_ADD"
    add.inputs[1].default_value = 0.5
    add.inputs[2].default_value = 0.5
    links.new(coord.outputs["Generated"], split.inputs[0])
    links.new(split.outputs["Y"], add.inputs[0])
    links.new(add.outputs[0], ramp.inputs[0])
    links.new(ramp.outputs[0], nodes["Background"].inputs[0])
    ramp.color_ramp.elements[0].color = (0.020, 0.034, 0.030, 1)
    ramp.color_ramp.elements[1].color = (1.0, 0.86, 0.66, 1)
    for at, color in ((0.42, (0.06, 0.06, 0.06, 1)), (0.62, (0.34, 0.30, 0.26, 1)), (0.80, (1.5, 1.25, 0.95, 1))):
        ramp.color_ramp.elements.new(at).color = color
    nodes["Background"].inputs[1].default_value = 0.9
    return scene


def metal():
    """El mismo material para todo: color y materia por vértice, cantos gastados y rincones sucios."""
    mat = bpy.data.materials.new("forja")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    out = nodes["Principled BSDF"]
    color, kind = nodes.new("ShaderNodeAttribute"), nodes.new("ShaderNodeAttribute")
    color.attribute_name, kind.attribute_name = "tinte", "materia"
    split = nodes.new("ShaderNodeSeparateColor")
    links.new(kind.outputs["Color"], split.inputs[0])
    links.new(color.outputs["Color"], out.inputs["Base Color"])
    links.new(split.outputs[0], out.inputs["Metallic"])
    links.new(split.outputs[1], out.inputs["Roughness"])
    links.new(color.outputs["Color"], out.inputs["Emission Color"])
    links.new(split.outputs[2], out.inputs["Emission Strength"])
    return mat


def lamp(kind, at, power, color, size=1.0):
    data = bpy.data.lights.new("luz", kind)
    data.energy, data.color = power, color
    if kind == "SUN":
        data.angle = size
    one = bpy.data.objects.new("luz", data)
    bpy.context.collection.objects.link(one)
    from mathutils import Vector
    one.rotation_euler = Vector(at).to_track_quat("Z", "Y").to_euler()


def shoot(name, verts, faces, tint, kind, width, height, center=(0.0, 0.0), scale=SCALE, unit=1.0):
    """Foto de frente (se mira desde +Z) de `width` x `height` píxeles de la interfaz; cada uno mide `unit`."""
    scene = stage()
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces) if len(faces) < 1000 else fill(mesh, verts, faces)
    mesh.shade_smooth()
    for label, data in (("tinte", tint), ("materia", kind)):
        layer = mesh.attributes.new(label, "FLOAT_COLOR", "POINT")
        layer.data.foreach_set("color", np.concatenate([data, np.ones((len(data), 1))], 1).astype(np.float32).ravel())
    mesh.materials.append(metal())
    scene.collection.objects.link(bpy.data.objects.new(name, mesh))
    lamp("SUN", (-0.45, 0.95, 1.0), 3.4, (1.0, 0.88, 0.70), 0.25)
    lamp("SUN", (0.9, 0.25, 0.7), 0.9, (0.55, 0.78, 0.80), 0.4)
    lamp("SUN", (0.0, -1.0, 0.35), 0.35, (0.45, 0.95, 0.65), 0.6)
    lens = bpy.data.cameras.new("foto")
    lens.type = "ORTHO"
    lens.ortho_scale = max(width, height) * unit
    lens.clip_end = 1e5
    eye = bpy.data.objects.new("foto", lens)
    eye.location = (center[0], center[1], 1000.0 * unit)
    scene.collection.objects.link(eye)
    scene.camera = eye
    scene.render.resolution_x, scene.render.resolution_y = int(width * scale), int(height * scale)
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("hecho:", name)


def fill(mesh, verts, faces):
    n = faces.shape[1]
    mesh.vertices.add(len(verts))
    mesh.vertices.foreach_set("co", verts.astype(np.float32).ravel())
    mesh.loops.add(len(faces) * n)
    mesh.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
    mesh.polygons.add(len(faces))
    mesh.polygons.foreach_set("loop_start", np.arange(len(faces), dtype=np.int32) * n)
    mesh.update(calc_edges=True)


def worn(tint, kind, bend, dirt=1.0):
    """Los cantos (bend > 0) más claros y pulidos; los rincones (bend < 0), sucios y con algo de verdín."""
    up = np.clip(bend, 0, 1)[:, None]
    down = np.clip(-bend, 0, 1)[:, None] * dirt
    metallic = kind[:, :1]
    tint = tint * (1 + 0.9 * up * metallic) + 0.05 * up * metallic
    grime = np.array([[0.020, 0.028, 0.022]])
    glow = kind[:, 2:3] > 0
    tint = np.where(glow, tint, tint * (1 - 0.85 * down) + grime * 0.85 * down)
    kind = kind.copy()
    kind[:, 1:2] = np.clip(kind[:, 1:2] - 0.12 * up + 0.35 * down, 0.12, 1)
    kind[:, 0:1] = metallic * (1 - 0.7 * down)
    return tint, kind


# --- Relieves -----------------------------------------------------------------------------

class Relief:
    """Un relieve de `w` x `h` píxeles, con el origen arriba a la izquierda. Cada pieza se pone encima de lo que hay."""

    def __init__(self, w, h, fine=2.0):
        self.w, self.h, self.fine = w, h, fine
        self.x, self.y = np.meshgrid(np.arange(int(w * fine)) / fine, np.arange(int(h * fine)) / fine)
        self.x, self.y = self.x.astype(np.float32), self.y.astype(np.float32)
        self.z = np.full(self.x.shape, -1e3, np.float32)
        self.tint = np.zeros(self.x.shape + (3,), np.float32)
        self.kind = np.zeros(self.x.shape + (3,), np.float32)

    def lay(self, d, stuff, base=0.0, high=3.0, soft=3.0, extra=0.0, shade=1.0):
        """Donde `d` < 0: sube de `base` a `base + high` en `soft` píxeles, redondeado. `extra` es relieve de más."""
        t = np.clip(-d / soft, 0, 1)
        z = base + high * np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) + extra
        on = (d < 0) & (z > self.z)
        self.z = np.where(on, z, self.z)
        self.tint[on] = (np.array(stuff[0], np.float32) * np.broadcast_to(shade, on.shape)[..., None])[on]
        self.kind[on] = stuff[1:]
        return self

    def dig(self, d, deep, soft=2.0, stuff=None):
        """Hunde lo que ya hay donde `d` < 0."""
        t = step(0, soft, -d)
        self.z = np.where(self.z > -500, self.z - deep * t, self.z)
        if stuff:
            on = (d < -soft * 0.5) & (self.z > -500)
            self.tint[on] = stuff[0]
            self.kind[on] = stuff[1:]
        return self

    def cut(self, d):
        self.z = np.where(d < 0, -1e3, self.z)
        return self

    def shoot(self, name, dirt=1.0):
        on = self.z > -500
        low = np.where(on, self.z, -2.0)
        # Lo que sobresale o se hunde respecto a lo de alrededor.
        blur = low.copy()
        for _ in range(int(3 * self.fine)):
            blur = (blur + np.roll(blur, 1, 0) + np.roll(blur, -1, 0) + np.roll(blur, 1, 1) + np.roll(blur, -1, 1)) / 5
        bend = np.clip((low - blur) * 0.9, -1, 1)
        index = np.full(on.shape, -1, np.int64)
        index[on] = np.arange(on.sum())
        a, b, c, d = index[:-1, :-1], index[1:, :-1], index[1:, 1:], index[:-1, 1:]
        full = (a >= 0) & (b >= 0) & (c >= 0) & (d >= 0)
        faces = np.stack([a[full], b[full], c[full], d[full]], 1)
        verts = np.stack([self.x[on], -self.y[on], self.z[on]], 1)
        tint, kind = worn(self.tint[on], self.kind[on], bend[on], dirt)
        shoot(name, verts, faces, tint, kind, self.w, self.h, (self.w / 2, -self.h / 2), 3 if self.w < 80 else SCALE)

    # Distancias (negativas por dentro).
    def circle(self, x, y, r):
        return np.hypot(self.x - x, self.y - y) - r

    def box(self, x, y, w, h, r=0.0, turn=0.0):
        """Centro, tamaño, esquinas redondeadas y giro (grados)."""
        a = np.radians(turn)
        px, py = self.x - x, self.y - y
        px, py = px * np.cos(a) + py * np.sin(a), -px * np.sin(a) + py * np.cos(a)
        qx, qy = np.abs(px) - w / 2 + r, np.abs(py) - h / 2 + r
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r

    def cone(self, a, b, ra, rb):
        """Trazo de `a` a `b` que va de un grosor a otro."""
        ax, ay, bx, by = *a, *b
        dx, dy = bx - ax, by - ay
        t = np.clip(((self.x - ax) * dx + (self.y - ay) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
        return np.hypot(self.x - ax - dx * t, self.y - ay - dy * t) - (ra + (rb - ra) * t)

    def stroke(self, points, radii):
        """Trazo por varios puntos, con el grosor de cada uno."""
        d = np.full(self.x.shape, 1e3, np.float32)
        for i in range(len(points) - 1):
            d = np.minimum(d, self.cone(points[i], points[i + 1], radii[i], radii[i + 1]))
        return d

    def shape(self, points):
        """Polígono."""
        p = np.array(points, np.float32)
        d = np.full(self.x.shape, 1e9, np.float32)
        s = np.ones(self.x.shape, np.float32)
        for i in range(len(p)):
            a, b = p[i], p[i - 1]
            ex, ey = b - a
            wx, wy = self.x - a[0], self.y - a[1]
            t = np.clip((wx * ex + wy * ey) / max(ex * ex + ey * ey, 1e-9), 0, 1)
            d = np.minimum(d, (wx - ex * t) ** 2 + (wy - ey * t) ** 2)
            c1, c2, c3 = self.y >= a[1], self.y < b[1], ex * wy > ey * wx
            s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
        return s * np.sqrt(d)


def curve(points, count=24):
    """Curva suave que pasa por los puntos."""
    p = np.array([points[0]] + list(points) + [points[-1]], float)
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, count, endpoint=False):
            out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2
                              + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return out + [p[-1]]


# --- Las piezas -----------------------------------------------------------------------------

def dragon():
    """La cabeza, de frente. Se esculpe la mitad y se refleja. x: a un lado; y: arriba; z: hacia quien mira."""
    cell = 0.024 if DRAFT else 0.0125
    lo, hi = np.array([-0.04, -1.42, -0.75]), np.array([1.62, 1.62, 1.72])
    n = np.ceil((hi - lo) / cell).astype(int)
    x, y, z = np.meshgrid(*[(lo[i] + np.arange(n[i]) * cell).astype(np.float32) for i in range(3)], indexing="ij")

    def ball(c, r):
        k = np.sqrt(((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2 + ((z - c[2]) / r[2]) ** 2)
        return (k - 1) * min(r)

    def cone(a, b, ra, rb):
        a, b = np.array(a, np.float32), np.array(b, np.float32)
        e = b - a
        t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1] + (z - a[2]) * e[2]) / float(e @ e), 0, 1)
        return np.sqrt((x - a[0] - e[0] * t) ** 2 + (y - a[1] - e[1] * t) ** 2 + (z - a[2] - e[2] * t) ** 2) - (ra + (rb - ra) * t)

    def horn(points, ra, rb, rings=0.0, power=0.8):
        line = curve(points, 14)
        d = np.full(x.shape, 1e3, np.float32)
        last = len(line) - 1
        size = lambda i: (ra + (rb - ra) * (i / last) ** power) * (1 + rings * (0.5 + 0.5 * np.cos(i * np.pi)) * (1 - i / last))
        for i in range(last):
            d = np.minimum(d, cone(line[i], line[i + 1], size(i), size(i + 1)))
        return d

    # El cráneo, el hocico (ancho y chato por la punta) y los pómulos.
    head = ball((0, 0.22, 0.05), (0.60, 0.52, 0.62))
    head = smin(head, cone((0, 0.10, 0.50), (0, -0.30, 1.12), 0.36, 0.235), 0.16)
    head = smin(head, ball((0.13, -0.33, 1.20), (0.17, 0.16, 0.20)), 0.10)
    head = smin(head, ball((0.47, -0.04, 0.30), (0.22, 0.20, 0.34)), 0.14)
    # Los belfos, que caen a los lados de la boca.
    head = smin(head, cone((0.23, -0.44, 1.02), (0.43, -0.34, 0.42), 0.115, 0.15), 0.08)
    # Las cejas: bajas en el centro y altas fuera, para que mire mal.
    brow = horn([(0.09, 0.14, 0.98), (0.27, 0.27, 0.86), (0.50, 0.44, 0.60), (0.80, 0.70, 0.30)], 0.115, 0.03, 0.0, 1.6)
    # Las cuencas, y los ojos dentro.
    slant = (y - 0.115) - (x - 0.31) * 0.42
    socket = np.sqrt(((x - 0.32) / 0.155) ** 2 + (slant / 0.072) ** 2 + ((z - 0.86) / 0.30) ** 2)
    head = np.maximum(head, -(socket - 1) * 0.095)
    eye = ball((0.315, 0.10, 0.62), (0.15, 0.12, 0.13))
    head = smin(head, brow, 0.05)
    # La ternilla de la nariz y los ollares.
    for i in range(5):
        t = i / 4
        at = np.array([0, 0.02 + 0.62 * t, 1.12 - 0.50 * t ** 1.3])
        head = smin(head, cone(at, at + np.array([0, 0.15 + 0.10 * t, 0.10]), 0.085, 0.012), 0.05)
    head = smin(head, horn([(0.06, -0.20, 1.34), (0.17, -0.20, 1.36), (0.27, -0.30, 1.27)], 0.06, 0.05), 0.05)
    nostril = np.sqrt(((x - 0.165 - (y + 0.33) * 0.5) / 0.052) ** 2 + ((y + 0.325) / 0.085) ** 2 + ((z - 1.40) / 0.16) ** 2)
    head = np.maximum(head, -(nostril - 1) * 0.05)
    # Arrugas del hocico.
    crease = np.abs(np.sin((y + 0.55 * x) * 26.0)) * step(0.05, 0.16, x) * step(0.34, 0.20, x) * step(0.75, 0.95, z) * step(-0.20, -0.08, y) * step(0.08, 0.0, y)
    head = head - 0.016 * crease

    # La quijada, con la boca entreabierta.
    jaw = cone((0, -0.62, 0.20), (0, -0.90, 0.86), 0.30, 0.165)
    jaw = smin(jaw, cone((0.42, -0.36, 0.20), (0.15, -0.86, 0.84), 0.15, 0.10), 0.10)
    mouth = ball((0, -0.66, 0.78), (0.285, 0.115, 0.62))
    head = np.maximum(head, -mouth)
    jaw = np.maximum(jaw, -mouth)
    tongue = cone((0, -0.80, 0.40), (0, -0.75, 0.93), 0.12, 0.07)

    # Los dientes: los colmillos, más largos.
    teeth = np.full(x.shape, 1e3, np.float32)
    for at, long, r in (((0.055, -0.50, 1.22), 0.12, 0.032), ((0.135, -0.50, 1.20), 0.27, 0.048), ((0.215, -0.52, 1.10), 0.15, 0.036),
                        ((0.27, -0.52, 0.98), 0.19, 0.040), ((0.31, -0.50, 0.84), 0.13, 0.034)):
        teeth = np.minimum(teeth, cone(at, (at[0] * 0.96, at[1] - long, at[2] + 0.02), r, 0.004))
    for at, long, r in (((0.05, -0.80, 0.98), 0.09, 0.028), ((0.125, -0.80, 0.94), 0.19, 0.040), ((0.20, -0.78, 0.82), 0.12, 0.034)):
        teeth = np.minimum(teeth, cone(at, (at[0] * 1.04, at[1] + long, at[2] + 0.04), r, 0.004))

    # Los cuernos: dos grandes, dos detrás, y las púas de la cara y la barba.
    horns = horn([(0.27, 0.56, 0.22), (0.62, 0.92, 0.02), (1.02, 1.02, 0.02), (1.24, 1.26, 0.22), (1.20, 1.55, 0.44)], 0.175, 0.012, 0.13)
    horns = np.minimum(horns, horn([(0.10, 0.66, 0.20), (0.24, 1.02, 0.02), (0.44, 1.32, 0.05)], 0.10, 0.008, 0.10))
    spikes = np.full(x.shape, 1e3, np.float32)
    for line, r in (([(0.58, 0.30, 0.15), (0.98, 0.40, 0.0), (1.40, 0.70, 0.05)], 0.115), ([(0.60, 0.08, 0.15), (0.98, 0.04, 0.0), (1.34, 0.20, 0.0)], 0.10),
                    ([(0.56, -0.14, 0.20), (0.90, -0.26, 0.05), (1.20, -0.22, 0.05)], 0.09), ([(0.48, -0.36, 0.25), (0.74, -0.58, 0.12), (0.98, -0.64, 0.14)], 0.08),
                    ([(0.20, -0.86, 0.62), (0.30, -1.08, 0.58), (0.42, -1.20, 0.60)], 0.06), ([(0.0, -0.94, 0.84), (0.0, -1.16, 0.86), (0.0, -1.36, 1.0)], 0.075)):
        spikes = np.minimum(spikes, horn(line, r, 0.006, 0.08))

    # Las escamas, mirando desde delante; más pequeñas hacia el hocico.
    small = step(0.95, 0.45, z)
    skin = 0.052 * scales(x * 7.5, (y - 0.25 * np.abs(x)) * 7.5) * small + 0.018 * scales(x * 14, y * 14) * (1 - small) * step(1.32, 1.15, z)
    away = step(0.02, 0.10, (socket - 1) * 0.15) * step(0.0, 0.08, brow)
    head = head - skin * away
    jaw = jaw - 0.034 * scales(x * 9, y * 9)
    # La gorguera de escamas grandes sobre la que va montada.
    collar = np.sqrt((x / 1.04) ** 2 + ((y + 0.06) / 0.98) ** 2 + ((z + 0.42) / 0.36) ** 2)
    collar = (collar - 1) * 0.36 - 0.05 * scales(x * 4.2, y * 4.2)

    parts = [(head, BRONZE), (jaw, BRONZE), (eye, EYE), (teeth, BONE), (horns, HORN), (spikes, HORN), (tongue, DARK), (collar, IRON)]
    body = smin(smin(head, jaw, 0.03), smin(horns, spikes, 0.02), 0.045)
    for d in (eye, teeth, tongue, collar):
        body = np.minimum(body, d)

    grid = openvdb.FloatGrid(1.0)
    grid.copyFromArray(np.clip(body / cell, -3, 3).astype(np.float32))
    verts, tris, quads = grid.convertToPolygons(isovalue=0.0, adaptivity=0.0)
    faces = quads[:, ::-1].astype(np.int64)
    # La materia de cada vértice: la de la pieza más cercana.
    cells = np.clip(np.round(verts).astype(int), 0, n - 1)
    near = np.stack([d[cells[:, 0], cells[:, 1], cells[:, 2]] for d, _ in parts], 1)
    which = near.argmin(1)
    tint = np.array([s[0] for _, s in parts])[which]
    kind = np.array([s[1:] for _, s in parts])[which]
    # Lo que sobresale: comparando el volumen con él mismo, desenfocado.
    blur = np.clip(body, -0.06, 0.06)
    for _ in range(3):
        for axis in range(3):
            blur = (np.roll(blur, 2, axis) + blur + np.roll(blur, -2, axis)) / 3
    bend = np.clip(blur[cells[:, 0], cells[:, 1], cells[:, 2]] * 46.0, -1, 1)
    verts = verts * cell + lo
    # Las puntas de los cuernos, de bronce; y el iris, con la pupila en vertical.
    tip = step(0.85, 1.35, np.hypot(verts[:, 0], verts[:, 1]))[:, None] * np.isin(which, (4, 5))[:, None]
    tint = tint * (1 - tip) + np.array(BRONZE[0]) * tip
    kind = kind * (1 - tip) + np.array(BRONZE[1:]) * tip
    pupil = (which == 2) & (np.abs(verts[:, 0] - 0.325 - (verts[:, 1] - 0.115) * 0.25) < 0.026)
    tint[pupil], kind[pupil] = DARK[0], DARK[1:]
    # El iris se apaga hacia fuera, y el metal tiene manchas y zonas mates.
    away = np.hypot(verts[:, 0] - 0.315, (verts[:, 1] - 0.10) * 1.4)
    old = 0.45 + 0.95 * fbm(verts[:, 0] * 5 + 9, verts[:, 1] * 5 + verts[:, 2] * 3)
    tint = np.where(kind[:, 2:3] > 0, tint * (1.35 - 0.95 * step(0.03, 0.14, away))[:, None], tint * old[:, None])
    kind[:, 1] = np.clip(kind[:, 1] + 0.30 * (fbm(verts[:, 0] * 9, verts[:, 1] * 9 + verts[:, 2] * 5, 4) - 0.4), 0.15, 1)
    tint, kind = worn(tint, kind, bend)

    # La otra mitad, y la cabeza algo inclinada hacia delante.
    half = verts[:, 0] >= -cell
    verts[:, 0] = np.maximum(verts[:, 0], 0)
    keep = half[faces].all(1) & (verts[faces][:, :, 0].max(1) > 0)
    faces = faces[keep]
    other = verts * np.array([-1, 1, 1])
    faces = np.concatenate([faces, faces[:, ::-1] + len(verts)])
    verts = np.concatenate([verts, other])
    tint, kind = np.concatenate([tint, tint]), np.concatenate([kind, kind])
    a = np.radians(8)
    verts = np.stack([verts[:, 0], verts[:, 1] * np.cos(a) - verts[:, 2] * np.sin(a) * 0.6, verts[:, 1] * np.sin(a) + verts[:, 2] * np.cos(a)], 1)
    shoot("dragon", verts, faces, tint, kind, 180, 176, (0, 0.08), 3, 2.95 / 176)


def nucleo():
    """El marco del centro: una placa de escamas de hierro con el canto de bronce, raíces por los bordes y garras en las puntas."""
    r = Relief(792, 128)
    d = r.box(396, 64, 760, 112, 6)
    for x in (16, 776):
        for y in (8, 120):
            d = np.maximum(d, -r.circle(x, y, 15))
    r.lay(d, IRON, 0, 4, 5, 2.6 * scales(r.x / 12, r.y / 12) + 1.2 * fbm(r.x / 5, r.y / 5), 0.6 + 0.8 * fbm(r.x / 22, r.y / 22))
    r.lay(np.abs(d + 6) - 5, BRONZE, 3, 5, 5, 0.8 * fbm(r.x / 4, r.y / 4, 3), 0.6 + 0.8 * fbm(r.x / 14, r.y / 14, 5))
    r.dig(np.abs(d + 6) - 1.0, 2.0, 1.0)
    r.lay(np.abs(d + 14) - 1.2, GOLD, 3, 2.4, 1.2)
    for flip in (0, 1):
        for up in (0, 1):
            fx = lambda p: [((792 - a) if flip else a, (128 - b) if up else b) for a, b in p]
            wave = [(x, 13 + 4.6 * np.sin(x * 0.075 + up * 1.7)) for x in range(44, 330, 6)]
            thick = [1.5 + 3.0 * np.sin(np.pi * min(1, (i + 3) / 26)) * (1 - 0.72 * i / len(wave)) for i in range(len(wave))]
            bark = 0.9 * np.sin(r.x * 0.9 + r.y * 1.7 + 3 * fbm(r.x / 9, r.y / 9))
            r.lay(r.stroke(fx(wave), thick), ROOT, 6, 5, 4, bark, 0.7 + 0.8 * fbm(r.x / 6, r.y / 6))
            other = [(x, 13 - 4.2 * np.sin(x * 0.075 + up * 1.7)) for x in range(58, 250, 6)]
            r.lay(r.stroke(fx(other), [2.4 * (1 - 0.7 * i / len(other)) for i in range(len(other))]), ROOT, 5, 4, 3, bark, 0.6 + 0.8 * fbm(r.x / 6, r.y / 6))
            for x, side in ((88, 1), (160, -1), (236, 1)):
                twig = curve([(x, 14), (x + 12, 14 + 7 * side), (x + 24, 15 + 5 * side), (x + 27, 14 + 1 * side)], 6)
                r.lay(r.stroke(fx(twig), list(np.linspace(2.1, 0.7, len(twig)))), ROOT, 6, 4, 2.5, bark * 0.5)
        for y in (38, 64, 90):
            mx = lambda a: (792 - a) if flip else a
            claw = curve([(10, y - 2), (20, y - 7), (33, y - 4), (44, y + 7)], 8)
            r.lay(r.stroke([(mx(a), b) for a, b in claw], list(np.linspace(8.5, 0.7, len(claw)))), HORN, 7, 9, 8)
            r.lay(r.box(mx(12), y - 2, 21, 20, 9), IRON, 7, 9, 9, 2.0 * scales(r.x / 6, r.y / 6), 1.3)
    r.shoot("nucleo")


def ala():
    """El ala izquierda; la derecha es la misma, reflejada. Nace a la derecha del dibujo, por detrás del marco."""
    r = Relief(356, 168)
    shoulder, elbow, wrist = (352, 70), (232, 34), (118, 26)
    tips = [(8, 60), (24, 130), (100, 157), (196, 160), (290, 158)]
    joints = [wrist, wrist, wrist, (150, 29), (236, 36)]
    bend = [(58, 34), (62, 68), (104, 92), (168, 96), (264, 96)]
    edge = [shoulder, elbow, wrist] + curve([wrist, bend[0], tips[0]], 8)
    rim = tips + [(356, 150)]
    for i in range(len(rim) - 1):
        a, b = np.array(rim[i]), np.array(rim[i + 1])
        hub = np.array([190.0, 74.0])
        mid = (a + b) / 2
        edge += curve([a, mid + (hub - mid) * 0.17, b], 10)
    skin = r.shape([tuple(p) for p in edge + [(356, 150), (356, 70)]])
    bones = [curve([joints[i], bend[i], tips[i]], 12) for i in range(5)]
    near = np.min([r.stroke(b, [0.0] * len(b)) for b in bones], 0)
    # La piel se comba entre los dedos, con pliegues y venas.
    fold = 5.0 * np.exp(-near / 13) + 1.0 * np.sin(near * 0.55 + 4 * fbm(r.x / 40, r.y / 40)) * np.exp(-near / 26)
    vein = np.clip(1 - np.abs(fbm(r.x / 26, r.y / 26, 8) - 0.5) * 22, 0, 1)
    r.lay(skin, LEATHER, 0, 3, 3, fold + 0.55 * vein + 0.8 * fbm(r.x / 3, r.y / 3), 0.55 + 1.1 * fbm(r.x / 30, r.y / 30))
    r.lay(np.abs(skin + 2.2) - 1.8, BRONZE, 2, 2.2, 1.8, 0.4 * fbm(r.x / 3, r.y / 3), 0.8)
    old = 0.6 + 0.8 * fbm(r.x / 12, r.y / 12, 5)
    for i, b in enumerate(bones):
        size = np.linspace(5.2, 2.0, len(b)) + 1.6 * np.exp(-((np.arange(len(b)) - len(b) / 2) / 1.6) ** 2)
        r.lay(r.stroke(b, list(size)), BRONZE, 5, 6, 5, 0.5 * fbm(r.x / 3, r.y / 3), old)
        way = np.array(tips[i], float) - np.array(b[-6])
        way /= np.hypot(*way)
        r.lay(r.cone(np.array(tips[i]) - way * 9, np.array(tips[i]) + way * 7, 4.2, 0.6), HORN, 7, 5, 4)
    arm = curve([shoulder, (290, 44), elbow, (176, 24), wrist], 10)
    r.lay(r.stroke(arm, list(np.linspace(12, 7.5, len(arm)))), IRON, 8, 9, 10, 2.2 * scales(r.x / 8, r.y / 8), 1.1)
    r.lay(np.abs(r.stroke(arm, list(np.linspace(12, 7.5, len(arm)))) + 1.6) - 1.6, BRONZE, 10, 3, 1.6, 0.0, old)
    for at, size in ((elbow, 11.5), (wrist, 10.5)):
        r.lay(r.circle(*at, size), BRONZE, 14, 7, 8, 0.0, old)
        r.lay(r.circle(*at, size * 0.42), GOLD, 20, 4, 4)
    for line in ([(116, 22), (106, 9), (88, 5)], [(124, 20), (128, 9), (122, 2)], [(234, 26), (240, 14), (234, 5)]):
        horn = curve(line, 8)
        r.lay(r.stroke(horn, list(np.linspace(5, 0.6, len(horn)))), HORN, 12, 6, 5)
    r.shoot("ala")


def casilla():
    """El marco de una habilidad. Por dentro queda hueco: ahí van el icono y la recarga."""
    r = Relief(64, 64)
    out = np.maximum(r.box(32, 32, 56, 56, 3), r.box(32, 32, 65, 65, 2, 45))
    hole = np.maximum(r.box(32, 32, 44, 44, 2), r.box(32, 32, 53, 53, 1, 45))
    ring = np.maximum(out, -hole)
    r.lay(ring, IRON, 0, 5, 3.5, 0.9 * fbm(r.x / 4, r.y / 4), 0.8 + 0.6 * fbm(r.x / 9, r.y / 9))
    r.lay(np.abs(out + 1.6) - 1.5, BRONZE, 3, 2.4, 1.5, 0.4 * fbm(r.x / 3, r.y / 3), 0.6 + 0.8 * fbm(r.x / 9, r.y / 9, 2))
    r.lay(np.abs(hole - 1.2) - 1.2, GOLD, 3, 2.4, 1.2, 0.0, 0.85)
    for sx in (-1, 1):
        for sy in (-1, 1):
            at = lambda a, b: (32 + sx * a, 32 + sy * b)
            for p, q in ((at(25, 25), at(12, 27.5)), (at(25, 25), at(27.5, 12))):
                r.lay(r.cone(p, q, 3.4, 0.5), BRONZE, 5, 4, 3, 0.6 * scales(r.x / 4, r.y / 4))
            r.lay(r.cone(at(25.5, 25.5), at(16.5, 16.5), 3.0, 0.5), HORN, 7, 4, 3)
            r.lay(r.circle(*at(25, 25), 3.6), GOLD, 8, 3.4, 3.4, 0.0, 0.9)
    r.shoot("casilla")


def medallon():
    """El aro de cada acceso de las alas, con el fondo de hierro hundido."""
    r = Relief(60, 60)
    turn = np.arctan2(r.y - 30, r.x - 30)
    far = np.hypot(r.x - 30, r.y - 30)
    for i in range(8):
        a = np.radians(45 * i + 22.5)
        tip = 29.0 if i % 2 else 27.5
        r.lay(r.cone((30 + 22 * np.cos(a), 30 + 22 * np.sin(a)), (30 + tip * np.cos(a), 30 + tip * np.sin(a)), 3.6, 0.6), HORN, 1, 3, 3)
    r.lay(far - 24.5, IRON, 0, 3, 4, 0.8 * fbm(r.x / 5, r.y / 5), 0.35 + 0.35 * fbm(r.x / 9, r.y / 9))
    r.lay(np.abs(far - 22) - 3.4, BRONZE, 2, 5, 3.4, 1.0 * np.sin(turn * 26 + far * 0.9), 0.6 + 0.8 * fbm(r.x / 9, r.y / 9))
    r.lay(np.abs(far - 18.2) - 0.9, GOLD, 2, 2, 0.9, 0.0, 0.8)
    r.shoot("medallon")


def experiencia():
    """El canal de la experiencia, con una muesca cada décima parte."""
    r = Relief(728, 24)
    out = r.box(364, 12, 716, 16, 7)
    hole = r.box(364, 12, 692, 8, 4)
    r.lay(np.maximum(out, -hole), BRONZE, 0, 4, 3, 0.5 * fbm(r.x / 4, r.y / 4), 0.6 + 0.8 * fbm(r.x / 12, r.y / 12))
    r.lay(np.abs(hole - 0.9) - 0.9, GOLD, 2, 1.8, 0.9, 0.0, 0.8)
    for i in range(1, 10):
        x = 18 + 692 * i / 10
        r.lay(r.cone((x, 3.5), (x, 9.5), 2.4, 0.5), BRONZE, 3, 3, 2)
        r.lay(r.cone((x, 20.5), (x, 14.5), 2.4, 0.5), BRONZE, 3, 3, 2)
    for x in (12, 716):
        r.lay(r.box(x, 12, 15, 15, 1, 45), BRONZE, 4, 4, 5)
        r.lay(r.circle(x, 12, 4), GOLD, 7, 4, 4)
    r.shoot("experiencia")


# --- Emblemas --------------------------------------------------------------------------------

def bust(r, x, y, k, base=0.0, stuff=GOLD):
    """Un personaje con yelmo, de medio cuerpo."""
    body = np.maximum(r.box(x, y + 15 * k, 25 * k, 20 * k, 9 * k), r.y - (y + 20 * k))
    r.lay(body, stuff, base, 4 * k, 5 * k)
    r.lay(r.box(x, y, 14 * k, 17 * k, 6.5 * k), stuff, base + 2.5, 5 * k, 6 * k)
    r.dig(np.minimum(r.box(x, y + 0.5 * k, 10 * k, 2.6 * k, 1), r.box(x, y + 4 * k, 2.2 * k, 8 * k, 1)), 4, 1, DARK)
    r.lay(r.cone((x, y - 7 * k), (x, y - 12 * k), 2.2 * k, 0.6), stuff, base + 3, 3, 2)


def star(x, y, a, b, points, turn=-90.0):
    out = []
    for i in range(points * 2):
        t = np.radians(turn + 180.0 / points * i)
        q = b if i % 2 else a
        out.append((x + q * np.cos(t), y + q * np.sin(t)))
    return out


def em_inventario(r):
    r.lay(np.abs(r.box(24, 9, 14, 12, 6)) - 1.8, BRONZE, 0, 3, 1.8)
    r.lay(r.box(24, 28, 32, 30, 8), GOLD, 0, 6, 8, 0.6 * fbm(r.x / 4, r.y / 4), 0.8)
    r.lay(np.maximum(r.box(24, 19, 34, 18, 8), -r.circle(24, 48, 21)), GOLD, 4, 4, 4)
    r.lay(r.box(24, 28, 6, 13, 2), BRONZE, 8, 3, 2)
    r.dig(r.box(24, 30, 2, 5, 0.5), 4, 0.8, DARK)
    for x in (13, 35):
        r.lay(r.box(x, 36, 7, 9, 2), BRONZE, 6, 3, 2)


def em_personaje(r):
    bust(r, 24, 18, 1.35)


def em_equipo(r):
    d = r.shape([(9, 9), (17, 6), (20, 12), (28, 12), (31, 6), (39, 9), (43, 19), (36, 22), (35, 33), (31, 43), (24, 46), (17, 43), (13, 33), (12, 22), (5, 19)])
    r.lay(d, GOLD, 0, 6, 7)
    r.dig(np.abs(r.x - 24) + np.maximum(14 - r.y, 0) * 9 - 0.9, 2.5, 0.8)
    for y in (27, 33, 39):
        r.dig(np.maximum(np.abs(r.y - y - np.abs(r.x - 24) * 0.25) - 0.8, d + 2), 2.0, 0.7)
    for x in (11, 37):
        r.lay(r.circle(x, 14, 5.5), BRONZE, 5, 4, 5)


def em_talentos(r):
    for line, a, b in (([(24, 45), (23, 34), (24, 25)], 3.6, 2.8), ([(24, 32), (15, 26), (11, 17)], 2.4, 1.6), ([(24, 32), (33, 26), (37, 17)], 2.4, 1.6),
                       ([(24, 27), (24, 18), (24, 10)], 2.4, 1.6), ([(24, 44), (16, 44), (9, 46)], 2.6, 0.8), ([(24, 44), (32, 44), (39, 46)], 2.6, 0.8)):
        c = curve(line, 8)
        r.lay(r.stroke(c, list(np.linspace(a, b, len(c)))), BRONZE, 0, 4, 3)
    for x, y, k in ((11, 15, 5.4), (37, 15, 5.4), (24, 8, 6.2)):
        r.lay(r.circle(x, y, k), GOLD, 3, 5, 5)


def em_menu(r):
    r.lay(np.maximum(np.maximum(r.box(24, 30, 32, 36), -r.box(24, 38, 16, 30, 8)), -1e3), GOLD, 0, 5, 3)
    for x in (10, 19.5, 28.5, 38):
        r.lay(r.box(x, 9, 6, 9, 0.5), GOLD, 0, 5, 3)
    for x in (18.5, 24, 29.5):
        r.lay(r.box(x, 37, 1.8, 22), BRONZE, 0, 2, 1)
    for y in (31, 38):
        r.lay(r.box(24, y, 15, 1.8), BRONZE, 0, 2.4, 1)
    r.dig(np.abs(r.y - 16) - 0.7, 2, 0.7)


def em_hechizos(r):
    for s in (-1, 1):
        fx = lambda p: [(24 + s * (a - 24), b) for a, b in p]
        r.lay(r.shape(fx([(24, 15), (32, 10), (45, 11), (45, 39), (32, 38), (24, 43)])), BRONZE, 0, 3, 3)
        r.lay(r.shape(fx([(24.4, 14), (32, 8), (42, 9), (42, 35), (32, 35), (24.4, 40)])), GOLD, 2, 4, 4, 0.0, 1.1)
        for y in (30, 26):
            r.dig(r.cone(*fx([(28, y + 2), (38, y - 0.5)]), 0.7, 0.7), 2, 0.6)
    r.dig(np.abs(r.x - 24) - 0.7, 3, 0.7, DARK)
    r.lay(r.shape(star(24, 17, 10, 3.6, 4)), GOLD, 8, 4, 3, 0.0, 1.35)


def em_misiones(r):
    r.lay(r.shape([(11, 8), (37, 8), (35, 24), (37, 40), (11, 40), (13, 24)]), GOLD, 0, 3, 2, 0.8 * fbm(r.x / 5, r.y / 5), 0.9)
    for y in (8, 40):
        r.lay(r.box(24, y, 32, 7, 3.5), BRONZE, 2, 5, 3.5)
        for x in (7, 41):
            r.lay(r.circle(x, y, 3.6), GOLD, 4, 4, 3.6)
    r.lay(r.cone((24, 16), (24, 26), 3.4, 1.6), HORN, 3, 3, 2)
    r.lay(r.circle(24, 32, 2.6), HORN, 3, 3, 2)


def em_grupo(r):
    bust(r, 12, 21, 0.92, 0, BRONZE)
    bust(r, 36, 21, 0.92, 0, BRONZE)
    bust(r, 24, 24, 1.12, 6)


def em_amigos(r):
    for x, stuff, base in ((15, BRONZE, 0), (33, GOLD, 4)):
        r.lay(np.maximum(r.box(x, 41, 25, 24, 10), r.y - 46), stuff, base, 5, 6)
        r.lay(r.circle(x, 22, 7.2), stuff, base + 3, 6, 7)
    d = np.minimum(np.minimum(r.circle(20.4, 6.6, 4.6), r.circle(27.6, 6.6, 4.6)), r.shape([(16.2, 8.6), (31.8, 8.6), (24, 17)]))
    r.lay(d, GOLD, 4, 4, 4, 0.0, 1.2)


def em_opciones(r):
    a = np.arctan2(r.y - 24, r.x - 24)
    far = np.hypot(r.x - 24, r.y - 24)
    d = far - (16.0 + 4.6 * np.clip(np.cos(a * 8) * 2.4, -1, 1) * 0.5 + 2.3)
    r.lay(np.maximum(d, 7.5 - far), GOLD, 0, 6, 4)
    r.dig(np.abs(far - 12.5) - 1.0, 2.5, 0.8)
    r.lay(np.abs(far - 7.2) - 1.6, BRONZE, 4, 4, 1.6)


def em_bloqueo(r):
    d = r.shape(curve([(24, 3), (42, 8), (41, 25), (34, 38), (24, 46)], 6) + curve([(24, 46), (14, 38), (7, 25), (6, 8), (24, 3)], 6))
    r.lay(d, IRON, 0, 7, 12, 0.6 * fbm(r.x / 4, r.y / 4), 2.4)
    r.lay(np.abs(d + 2.4) - 2.4, GOLD, 3, 4, 2.4)
    r.lay(np.maximum(np.minimum(np.abs(r.x - 24), np.abs(r.y - 20)) - 2.0, d + 3), BRONZE, 6, 3, 2)
    r.lay(r.circle(24, 20, 6), GOLD, 8, 5, 6)


def em_esquiva(r):
    d = r.shape([(18, 4), (31, 4), (30.5, 22), (36, 28), (44, 32), (44.5, 40), (17, 40)])
    r.lay(d, GOLD, 0, 6, 6, 0.6 * fbm(r.x / 4, r.y / 4), 0.8)
    r.lay(r.box(24.5, 7, 16, 6, 2), BRONZE, 5, 3, 3)
    r.lay(r.box(31, 41, 29, 4.4, 1.5), BRONZE, 4, 3, 2)
    r.lay(np.maximum(np.abs(r.y - 27 + r.x * 0.1) - 1.7, d + 0.5), BRONZE, 5, 2, 1.5)
    for y, a in ((14, 4), (23, 1), (32, 4)):
        r.lay(r.cone((14, y), (a, y), 1.9, 0.4), GOLD, 0, 3, 1.8)


def em_salto(r):
    r.lay(r.shape([(24, 2), (38, 18), (30, 18), (30, 27), (18, 27), (18, 18), (10, 18)]), GOLD, 2, 6, 5)
    for s in (-1, 1):
        for i, (x, y) in enumerate(((21, 24), (18, 31), (13, 37))):
            c = curve([(24 + s * 3, 40 - i), (24 + s * (x * 0.55), y + 2), (24 + s * x, y - 7)], 8)
            r.lay(r.stroke(c, list(3.0 * np.sin(np.linspace(0.5, 3.0, len(c))) + 0.4)), BRONZE, 3 - i, 4, 3)
    r.lay(r.box(24, 42, 20, 4, 2), GOLD, 3, 3, 2)


def em_arma(r):
    p = lambda t, o: (24 + (t + o) * 0.7071, 24 + (o - t) * 0.7071)
    r.lay(r.shape([p(6, -5), p(6, 5), p(-24, 4), p(-29, 0), p(-24, -4)]), LEATHER, 0, 6, 5, 0.7 * fbm(r.x / 4, r.y / 4), 4.0)
    for t in (5, -8, -24):
        r.lay(r.box(*p(t, 0), 12 if t > 0 else 10, 5, 1, 45), GOLD, 3, 5, 3)
    r.lay(r.cone(p(9, 0), p(21, 0), 2.4, 2.2), BRONZE, 3, 4, 2.4, 0.8 * np.sin((r.x - r.y) * 1.6))
    r.lay(r.cone(p(9.5, -10), p(9.5, 10), 2.3, 2.3), GOLD, 5, 4, 2.3)
    r.lay(r.circle(*p(24, 0), 4.2), GOLD, 4, 5, 4.2)


# --- Emblemas del hechicero ------------------------------------------------------------------

def em_brasa(r):
    out = curve([(24, 1), (30, 12), (39, 17), (42, 29), (35, 42), (24, 46)], 6) + curve([(24, 46), (13, 42), (6, 30), (10, 18), (16, 21), (17, 10), (24, 1)], 6)
    r.lay(r.shape(out), FIRE, 0, 6, 9, 0.9 * fbm(r.x / 4, r.y / 6))
    r.lay(r.shape(curve([(25, 15), (31, 24), (34, 32), (29, 41), (23, 43)], 6) + curve([(23, 43), (15, 38), (15, 29), (21, 27), (25, 15)], 6)), FLAME, 4, 4, 6)
    r.lay(r.circle(24, 35, 5.4), SUN, 7, 5, 5, 0.0, 1.5)


def em_escarcha(r):
    for i in range(6):
        a = np.radians(60 * i - 90)
        p = lambda far, side=0.0: (24 + far * np.cos(a) - side * np.sin(a), 24 + far * np.sin(a) + side * np.cos(a))
        r.lay(r.cone(p(2), p(21), 2.3, 1.5), ICE, 0, 5, 2.2)
        for far, long in ((9, 6), (15, 5)):
            for s in (-1, 1):
                r.lay(r.cone(p(far), p(far + long * 0.75, s * long), 1.7, 0.6), ICE, 0, 4, 1.8)
        r.lay(r.shape([p(23.5), p(20, 2.4), p(16.5), p(20, -2.4)]), MOON, 3, 4, 2)
    r.lay(r.shape([(24 + 6.4 * np.cos(np.radians(60 * i)), 24 + 6.4 * np.sin(np.radians(60 * i))) for i in range(6)]), MOON, 4, 5, 5, 0.0, 1.3)


def em_egida(r):
    d = r.circle(24, 24, 21)
    r.lay(d, SHADE, -2, 1, 1, 0.0, 0.10)
    r.lay(np.abs(d + 2) - 2, GOLD, 0, 5, 2)
    r.lay(np.maximum(r.circle(22.5, 24, 14), -r.circle(29.5, 20.5, 11.8)), MOON, 1, 6, 5)
    r.lay(r.shape(star(32, 21, 6.5, 2.2, 4)), SUN, 2, 5, 3)
    for i in range(8):
        a = np.radians(45 * i + 22.5)
        r.lay(r.circle(24 + 19 * np.cos(a), 24 + 19 * np.sin(a), 2.1), MOON, 4, 3, 2)


def em_cadena(r):
    knots = [(9, 10), (37, 17), (12, 31), (40, 39)]
    for (ax, ay), (bx, by) in zip(knots, knots[1:]):
        dx, dy = bx - ax, by - ay
        n = np.hypot(dx, dy)
        px, py = -dy / n, dx / n
        path = [(ax, ay)] + [(ax + dx * t + px * o, ay + dy * t + py * o) for t, o in ((0.30, 3.6), (0.42, -3.6), (0.62, 3.2), (0.74, -2.6))] + [(bx, by)]
        r.lay(r.stroke(path, [2.0] * len(path)), SPARK, 0, 4, 2)
    for x, y in knots:
        r.lay(r.circle(x, y, 6.2), IRON, 2, 3, 3, 0.0, 2.0)
        r.lay(r.circle(x, y, 4.2), SPARK, 4, 5, 4, 0.0, 1.35)


def em_raices(r):
    for line, a in (([(24, 47), (14, 41), (7, 30), (10, 18), (18, 15), (19, 22)], 3.8), ([(24, 47), (34, 41), (41, 30), (38, 18), (30, 15), (29, 22)], 3.8),
                    ([(24, 47), (18, 38), (15, 31), (18, 27)], 2.6), ([(24, 47), (30, 38), (33, 31), (30, 27)], 2.6)):
        c = curve(line, 8)
        r.lay(r.stroke(c, list(np.linspace(a, 0.8, len(c)))), ROOT, 0, 5, 3, 0.8 * fbm(r.x / 2, r.y / 5), 2.6)
    r.lay(r.cone((24, 39), (24, 27), 3.0, 2.2), BONE, 2, 4, 2.4)
    r.lay(np.maximum(r.box(24, 25, 24, 26, 12), r.y - 26), MOSS, 3, 7, 8)
    for x, y, k in ((20, 19, 1.9), (28, 17.5, 2.3), (24, 23, 1.6)):
        r.lay(r.circle(x, y, k), SUN, 10, 2, 1.6)
    for x, y in ((8, 9), (40, 8), (24, 5)):
        r.lay(r.circle(x, y, 1.7), MOSS, 0, 3, 1.7, 0.0, 1.5)


def em_paso(r):
    for i, y in enumerate((14, 21, 28, 35)):
        c = curve([(2 + 3 * abs(i - 1.5), y + 1.5), (14, y + 0.8), (27, y - (i - 1.5) * 1.6)], 8)
        r.lay(r.stroke(c, list(np.linspace(0.4, 2.1, len(c)))), SUN, 0, 3, 1.8, 0.0, 0.5 + 0.12 * i)
    r.lay(r.shape(star(32, 24, 16, 4.6, 4)), SUN, 2, 7, 6)
    r.lay(r.shape(star(32, 24, 9.5, 4.2, 4, -45.0)), GOLD, 1, 5, 4)
    r.lay(r.circle(32, 24, 3.8), SUN, 8, 4, 4, 0.0, 1.6)


def em_vortice(r):
    for i in range(3):
        c = []
        for t in np.linspace(0, 1, 26):
            a = np.radians(120 * i + 300 * t)
            far = 22.0 * (1 - t) ** 0.9 + 5.0 * t
            c.append((24 + far * np.cos(a), 24 + far * np.sin(a)))
        r.lay(r.stroke(c, list(4.4 * np.sin(np.linspace(0.12, 2.6, len(c))) + 0.5)), SHADE, 0, 5, 4, 0.0, 0.7 + 0.3 * i)
    r.lay(np.abs(r.circle(24, 24, 7.6)) - 1.6, ROSE, 4, 4, 1.6)
    r.lay(r.circle(24, 24, 6.2), DARK, 3, 1, 2)


def em_estrellas(r):
    for x, y, k, tint in ((31, 32, 11.5, ROSE), (12, 27, 7.0, SPARK), (35, 11, 6.0, SUN)):
        for o in (-0.42, 0.0, 0.42):
            r.lay(r.cone((x + o * k, y - o * k * 0.6), (x + o * k - k * 1.25 * (1 - abs(o)), y - o * k * 0.6 - k * 2.0 * (1 - abs(o) * 0.8)), k * 0.24, 0.3), tint, 0, 3, 1.8, 0.0, 0.55)
        r.lay(r.shape(star(x, y, k, k * 0.45, 5, -100.0)), tint, 3, 5, 4)


# --- Emblemas del guerrero ---------------------------------------------------------------------

def sword(r, x, y, k, turn, base=2.0, stuff=IRON, shade=2.2):
    """Una espada con la punta a `turn` grados (0 = arriba) y la cruz en (x, y)."""
    a = np.radians(turn)
    p = lambda along, side: (x + (along * np.sin(a) + side * np.cos(a)) * k, y + (-along * np.cos(a) + side * np.sin(a)) * k)
    d = r.shape([p(0, -3), p(20, -2.6), p(26, 0), p(20, 2.6), p(0, 3)])
    r.lay(d, stuff, base, 4, 2.8 * k, 0.0, shade)
    r.lay(r.cone(p(-1, 0), p(-10, 0), 1.7 * k, 1.7 * k), LEATHER, base, 4, 1.7 * k, 0.0, 4.0)
    r.lay(r.cone(p(0, -7), p(0, 7), 1.9 * k, 1.9 * k), GOLD, base + 1.5, 4, 1.9 * k)
    r.lay(r.circle(*p(-11, 0), 2.7 * k), GOLD, base + 1, 4, 2.7 * k)


def em_sismo(r):
    for s in (-1, 1):
        for x, h, w in ((8, 13, 6), (16, 20, 6)):
            r.lay(r.shape([(24 + s * (x - w), 46), (24 + s * (x + 1), 46 - h), (24 + s * (x + w), 46)]), ROOT, 0, 6, 4, 0.8 * fbm(r.x / 3, r.y / 3), 4.0)
        c = [(24, 36), (24 + s * 7, 33), (24 + s * 12, 38), (24 + s * 21, 34)]
        r.lay(r.stroke(c, [2.4, 2.0, 1.6, 0.6]), FLAME, 4, 4, 2)
    sword(r, 24, 12, 0.98, 180, 6)
    r.lay(r.shape(star(24, 37, 9, 3.4, 6)), SUN, 5, 4, 4)


def em_grito(r):
    r.lay(np.maximum(r.box(13, 25, 22, 30, 10), r.x - 20), GOLD, 0, 6, 7, 0.5 * fbm(r.x / 4, r.y / 4), 0.85)
    r.lay(r.shape([(12, 15), (24, 17), (18, 24), (24, 31), (12, 34)]), DARK, 5, 1, 1)
    for y in (17.5, 30):
        r.lay(r.cone((13, y), (22, y + (1.5 if y < 24 else -1)), 1.7, 1.1), BONE, 5, 3, 1.6)
    r.dig(r.box(10, 15, 7, 2.6, 1, 14), 4, 1, DARK)
    for i, far in enumerate((9, 16, 23)):
        a = np.arctan2(r.y - 24, r.x - 19)
        r.lay(np.maximum(np.abs(np.hypot(r.x - 19, r.y - 24) - far) - (2.4 - 0.4 * i), np.abs(a) * far - far * 0.80), FIRE if i else FLAME, 1, 4, 2.2, 0.0, 1.3 - 0.2 * i)


def em_roble(r):
    d = r.shape(curve([(24, 3), (42, 8), (41, 25), (34, 38), (24, 46)], 6) + curve([(24, 46), (14, 38), (7, 25), (6, 8), (24, 3)], 6))
    r.lay(d, ROOT, 0, 7, 10, 1.6 * fbm(r.x / 1.6, r.y / 9), 3.4)
    r.lay(np.abs(d + 2) - 2, BRONZE, 3, 4, 2)
    leaf = curve([(24, 8), (29, 12), (27, 15), (34, 18), (30, 22), (35, 27), (29, 29), (27, 35), (24, 37)], 5) + curve([(24, 37), (21, 35), (19, 29), (13, 27), (18, 22), (14, 18), (21, 15), (19, 12), (24, 8)], 5)
    r.lay(r.shape(leaf), SUN, 6, 5, 6)
    r.dig(r.cone((24, 12), (24, 37), 0.8, 1.2), 3, 0.8, BRONZE)
    r.lay(r.cone((24, 36), (24, 42), 1.6, 1.6), GOLD, 7, 3, 1.6)


def em_embestida(r):
    for y, a, k in ((12, 6, 1.6), (20, 0, 2.0), (30, 1, 2.0), (38, 8, 1.6)):
        r.lay(r.cone((22, y), (a, y), k, 0.3), FLAME, 0, 3, 1.8, 0.0, 0.8)
    r.lay(r.shape([(18, 5), (36, 14), (47, 25), (36, 36), (18, 45), (25, 25)]), BRONZE, 0, 5, 6, 0.6 * fbm(r.x / 4, r.y / 4))
    sword(r, 15, 25, 1.15, 90, 5)


def em_torbellino(r):
    for i in range(3):
        c = []
        for t in np.linspace(0, 1, 20):
            a = np.radians(120 * i + 150 * t - 30)
            c.append((24 + (21 - 4 * t) * np.cos(a), 24 + (21 - 4 * t) * np.sin(a)))
        r.lay(r.stroke(c, list(np.linspace(0.4, 3.6, len(c)))), MOON, 0, 4, 3, 0.0, 0.9)
        a = np.radians(120 * i + 128)
        x, y = 24 + 17 * np.cos(a), 24 + 17 * np.sin(a)
        r.lay(r.shape([(x + 6.5 * np.cos(a), y + 6.5 * np.sin(a)), (x - 7 * np.sin(a), y + 7 * np.cos(a)), (x - 6.5 * np.cos(a), y - 6.5 * np.sin(a))]), MOON, 1, 4, 3)
    sword(r, 21, 28, 0.62, 45, 4)


def em_onda(r):
    for far, k, tint, shade in ((0, 1.0, ICE, 0.8), (-9, 0.72, ICE, 0.45)):
        x = 14 + far
        d = np.maximum(r.circle(x, 24, 25 * k + 5), -r.circle(x - 9 * k, 24, 26 * k + 5))
        r.lay(d, tint, 0 - far * -0.1, 6, 6, 0.0, shade)
    d = np.maximum(r.circle(14, 24, 30), -r.circle(9.5, 24, 30.8))
    r.lay(d, MOON, 5, 4, 2.4, 0.0, 1.3)
    for y, a in ((13, 9), (24, 3), (35, 9)):
        r.lay(r.cone((26, y), (a, y), 1.4, 0.3), MOON, 0, 3, 1.4, 0.0, 0.7)


def em_reto(r):
    for i in range(4):
        a = np.radians(90 * i + 45)
        p = lambda far, side: (24 + far * np.cos(a) - side * np.sin(a), 24 + far * np.sin(a) + side * np.cos(a))
        r.lay(r.shape([p(13, 0), p(20, 6.5), p(19, 2.4), p(30, 2.4), p(30, -2.4), p(19, -2.4), p(20, -6.5)]), FIRE, 0, 5, 3)
    r.lay(np.abs(r.circle(24, 24, 12)) - 2.0, GOLD, 2, 5, 2)
    sword(r, 24, 30.5, 0.80, 0, 5)


def em_montana(r):
    for pts, shade in (([(1, 45), (14, 17), (25, 45)], 3.0), ([(23, 45), (36, 14), (47, 45)], 3.0), ([(9, 46), (25, 3), (41, 46)], 4.2)):
        d = r.shape(pts)
        r.lay(d, ROOT, 0 if shade < 4 else 3, 7, 8, 1.8 * fbm(r.x / 3, r.y / 3), shade)
    r.lay(r.shape([(25, 3), (30.4, 17.5), (27, 15.5), (24.5, 20), (22, 15), (19.4, 18)]), BONE, 8, 3, 3)
    r.lay(r.stroke([(24, 21), (21, 28), (27, 33), (23, 39), (27, 46)], [0.6, 1.8, 2.0, 2.2, 2.6]), FLAME, 8, 3, 2)
    r.lay(r.stroke([(27, 33), (33, 38), (34, 45)], [1.4, 1.4, 1.8]), FLAME, 8, 3, 1.6)


# --- Emblemas del arquero ------------------------------------------------------------------------

def arrow(r, a, b, k=1.0, base=2.0, tint=IRON, shade=2.4, shaft=ROOT):
    """Una flecha de `a` a `b` (la punta)."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = np.hypot(dx, dy)
    dx, dy = dx / n, dy / n
    p = lambda along, side: (b[0] + dx * along - dy * side, b[1] + dy * along + dx * side)
    r.lay(r.cone(a, p(-5 * k, 0), 1.35 * k, 1.35 * k), shaft, base, 3, 1.35 * k, 0.0, 3.4 if shaft is ROOT else 1.0)
    r.lay(r.shape([p(0, 0), p(-9 * k, 4.6 * k), p(-6.6 * k, 0), p(-9 * k, -4.6 * k)]), tint, base + 1.5, 4, 2.4 * k, 0.0, shade)
    for s in (-1, 1):
        for i in range(2):
            q = -n + (1 + i * 3.6) * k
            r.lay(r.shape([p(q + 4 * k, s * 0.6 * k), p(q, s * 4.4 * k), p(q - 2.6 * k, s * 4.4 * k), p(q + 1.2 * k, s * 0.6 * k)]), GOLD, base + 0.5, 3, 1.4 * k)


def em_perforante(r):
    for x, k in ((13, 0.8), (24, 1.0), (35, 0.8)):
        r.lay(np.abs(np.hypot((r.x - x) / 0.42, r.y - (48 - x)) - 11 * k) - 1.9, SUN, 0, 4, 2, 0.0, 0.6)
    arrow(r, (5, 43), (46, 2), 1.25, 4, SUN, 1.1)


def em_helada(r):
    for i in range(6):
        a = np.radians(60 * i + 15)
        x, y = 31 + 15 * np.cos(a), 17 + 15 * np.sin(a)
        r.lay(r.cone((31, 17), (x, y), 2.0, 1.0), ICE, 0, 4, 2)
        for s in (-1, 1):
            b = a + s * 0.7
            r.lay(r.cone((31 + 9 * np.cos(a), 17 + 9 * np.sin(a)), (31 + 9 * np.cos(a) + 5 * np.cos(b), 17 + 9 * np.sin(a) + 5 * np.sin(b)), 1.5, 0.6), ICE, 0, 3, 1.5)
    arrow(r, (5, 43), (36, 12), 1.25, 4, MOON, 1.2)


def em_corzo(r):
    r.lay(r.shape(curve([(24, 46), (18, 40), (15, 30), (16, 25), (24, 23)], 6) + curve([(24, 23), (32, 25), (33, 30), (30, 40), (24, 46)], 6)), BRONZE, 2, 7, 8, 0.6 * fbm(r.x / 3, r.y / 3), 1.4)
    for s in (-1, 1):
        r.lay(r.shape(curve([(24 + s * 8, 26), (24 + s * 14, 23), (24 + s * 20, 26), (24 + s * 14, 30), (24 + s * 8, 29)], 5)), BRONZE, 1, 4, 3)
        c = curve([(24 + s * 4, 25), (24 + s * 8, 17), (24 + s * 14, 12), (24 + s * 14, 2)], 8)
        r.lay(r.stroke(c, list(np.linspace(2.3, 0.8, len(c)))), BONE, 1, 4, 2.2)
        r.lay(r.cone((24 + s * 6.4, 19), (24 + s * 4, 7), 1.7, 0.5), BONE, 1, 4, 1.7)
        r.lay(r.cone((24 + s * 13, 13), (24 + s * 21, 7), 1.6, 0.5), BONE, 1, 4, 1.6)
        r.lay(r.circle(24 + s * 5, 31, 1.9), MOSS, 8, 3, 1.8, 0.0, 1.4)
    r.lay(r.box(24, 42.5, 6, 4, 2), DARK, 8, 2, 2)


def em_abanico(r):
    for turn in (-56, 56, -28, 28, 0):
        a = np.radians(turn)
        far = 40 if turn == 0 else 37
        arrow(r, (24 + 8 * np.sin(a), 47 - 8 * np.cos(a)), (24 + far * np.sin(a), 44 - far * np.cos(a)), 0.86, 5 - abs(turn) * 0.05, SUN, 0.9)


def em_halcon(r):
    eye = curve([(2, 25), (12, 14), (26, 11), (38, 17), (46, 27)], 6) + curve([(46, 27), (35, 34), (24, 36), (12, 33), (2, 25)], 6)
    d = r.shape(eye)
    r.lay(d, DARK, 0, 2, 2)
    r.lay(np.abs(d) - 1.9, GOLD, 1, 5, 2)
    r.lay(r.circle(24, 23.5, 10.4), SUN, 1, 5, 6)
    r.lay(np.abs(r.circle(24, 23.5, 7.6)) - 0.8, FIRE, 4, 3, 0.8)
    r.lay(r.circle(24, 23.5, 4.6), DARK, 6, 2, 2)
    r.lay(r.circle(26, 21.4, 1.5), MOON, 8, 2, 1.4, 0.0, 1.6)
    c = curve([(1, 15), (14, 4), (30, 3), (46, 14)], 8)
    r.lay(r.stroke(c, list(3.0 * np.sin(np.linspace(0.4, 2.9, len(c))) + 0.4)), BRONZE, 3, 5, 3)
    for x, y in ((14, 44), (24, 47), (33, 43)):
        r.lay(r.cone((x + (24 - x) * 0.25, 35), (x, y), 2.2, 0.4), GOLD, 0, 4, 2)


def em_ascua(r):
    out = curve([(30, 1), (37, 8), (46, 13), (46, 26), (37, 34), (28, 32)], 6) + curve([(28, 32), (19, 28), (16, 19), (21, 13), (25, 13), (30, 1)], 6)
    r.lay(r.shape(out), FIRE, 0, 6, 8, 0.9 * fbm(r.x / 4, r.y / 6))
    r.lay(r.shape(curve([(33, 10), (39, 18), (39, 25), (32, 28)], 6) + curve([(32, 28), (25, 25), (25, 19), (33, 10)], 6)), FLAME, 4, 4, 5)
    arrow(r, (4, 44), (36, 12), 1.25, 7, SUN, 1.3)


def em_veneno(r):
    arrow(r, (4, 45), (31, 18), 1.2, 1, BONE, 1.2)
    # La gota que cae de la punta, con su calavera de esporas.
    out = curve([(33, 2), (39, 14), (45, 24), (43, 35), (33, 40)], 6) + curve([(33, 40), (23, 35), (21, 24), (27, 14), (33, 2)], 6)
    r.lay(r.shape(out), MOSS, 4, 7, 8, 0.4 * fbm(r.x / 4, r.y / 5), 1.4)
    for s in (-1, 1):
        r.lay(r.circle(33 + s * 4.6, 25, 2.9), DARK, 10, 2, 2)
    r.lay(r.box(33, 33, 6.4, 2.2, 1), DARK, 10, 2, 1.4)
    r.lay(r.circle(29.5, 15.5, 1.5), MOON, 11, 2, 1.4, 0.0, 1.4)
    for x, y, k in ((16, 9, 3.0), (9, 20, 2.0), (40, 45, 1.9), (22, 44, 2.6)):
        r.lay(r.circle(x, y, k), MOSS, 3, 3, k, 0.0, 1.4)


def em_zarzal(r):
    for line, a in (([(3, 44), (6, 28), (20, 24), (26, 10), (18, 5)], 3.0), ([(45, 44), (42, 28), (28, 26), (20, 14), (30, 4)], 3.0), ([(6, 44), (20, 36), (32, 38), (45, 30)], 2.8)):
        c = curve(line, 8)
        r.lay(r.stroke(c, list(np.linspace(a, 1.0, len(c)))), MOSS, 0, 5, 3, 0.6 * fbm(r.x / 2, r.y / 3), 0.6)
        for i in range(4, len(c) - 3, 5):
            (x0, y0), (x1, y1) = c[i - 1], c[i + 1]
            n = np.hypot(x1 - x0, y1 - y0)
            s = 1 if (i // 5) % 2 else -1
            nx, ny = -(y1 - y0) / n * s, (x1 - x0) / n * s
            r.lay(r.cone(c[i], (c[i][0] + nx * 7, c[i][1] + ny * 7), 1.7, 0.3), BONE, 1, 4, 1.6)
    for x, y in ((13, 14), (37, 17), (24, 42)):
        for i in range(5):
            a = np.radians(72 * i - 90)
            r.lay(r.circle(x + 2.9 * np.cos(a), y + 2.9 * np.sin(a), 2.4), ROSE, 5, 3, 2.2)
        r.lay(r.circle(x, y, 1.7), SUN, 8, 2, 1.6)


def em_lluvia(r):
    r.lay(np.abs(np.hypot((r.x - 24) / 2.7, r.y - 41) - 6.8) - 1.4, SUN, 0, 4, 1.6, 0.0, 0.7)
    for x, y, k in ((10, 27, 0.72), (39, 25, 0.72), (17, 36, 0.9), (32, 38, 0.9), (24, 44, 1.1)):
        arrow(r, (x + 5 * k + 1, y - 25 * k - 1), (x, y), k * 1.05, 2 + k * 2, SUN, 1.0)


# --- Emblemas de las clases ------------------------------------------------------------------------

def em_clase_guerrero(r):
    d = r.shape(curve([(24, 5), (40, 9), (39, 25), (33, 36), (24, 43)], 6) + curve([(24, 43), (15, 36), (9, 25), (8, 9), (24, 5)], 6))
    r.lay(d, IRON, 0, 5, 9, 0.6 * fbm(r.x / 4, r.y / 4), 1.7)
    r.lay(np.abs(d + 1.8) - 1.8, BRONZE, 2, 4, 1.8)
    sword(r, 10.5, 37.5, 1.24, 45, 6)
    sword(r, 37.5, 37.5, 1.24, -45, 8)


def em_clase_arquero(r):
    c = curve([(10, 1), (15, 9), (33, 13), (38, 24), (33, 35), (15, 39), (10, 47)], 8)
    r.lay(r.stroke(c, list(0.9 + 2.5 * np.sin(np.linspace(0.05, 3.09, len(c))))), GOLD, 2, 6, 3, 0.5 * fbm(r.x / 3, r.y / 3))
    r.lay(r.box(37.6, 24, 6.4, 10, 2), LEATHER, 5, 4, 3, 0.0, 4.0)
    for y in (3, 45):
        r.lay(r.cone((11, y), (6, 24), 0.75, 0.75), BONE, 1, 2, 0.75)
    arrow(r, (6, 24), (47, 24), 1.15, 7, IRON, 2.6)


def em_clase_hechicero(r):
    r.lay(r.cone((9, 45), (28, 21), 2.8, 2.0), ROOT, 1, 6, 2.6, 0.9 * np.sin((r.x - r.y) * 1.3), 4.0)
    for t in (0.2, 0.86):
        r.lay(r.box(9 + 19 * t, 45 - 24 * t, 7, 3.4, 1.4, 38), GOLD, 4, 4, 2)
    r.lay(r.shape(star(33, 15, 15, 4.4, 4)), SPARK, 2, 5, 5, 0.0, 0.9)
    r.lay(r.shape([(33, 5), (39, 14), (33, 26), (27, 14)]), MOON, 5, 6, 5, 0.0, 1.3)
    for x, y, k in ((12, 13, 4.6), (42, 33, 4.0), (20, 5, 2.8)):
        r.lay(r.shape(star(x, y, k, k * 0.3, 4)), MOON, 0, 4, 2)


def emblem(name):
    def make():
        r = Relief(48, 48, 3.0)
        globals()["em_" + name](r)
        r.shoot(name, 0.8)
    return make


PIECES = {f.__name__: f for f in (dragon, nucleo, ala, casilla, medallon, experiencia)}
PIECES.update({n[3:]: emblem(n[3:]) for n in list(globals()) if n.startswith("em_")})

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in wanted or PIECES:
        PIECES[name]()
