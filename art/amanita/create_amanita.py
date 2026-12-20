"""
create_amanita.py — Reconstruye a Amanita (RM_CHR_001), el Espíritu del Hongo de Reino Micelial.

Construye el modelo con mallas propias (bmesh), lo organiza en colecciones, crea
materiales Principled BSDF, cámaras, un esqueleto básico con pesos, y exporta:

    RM_CHR_001_Amanita.blend    Modelo editable
    RM_CHR_001_Amanita.glb      Modelo exportado (glTF 2.0 binario, con esqueleto)
    amanita_preview.png         Render de presentación en 3/4 (cámara CAM_Preview_3Q)
    amanita_turnaround.png      Lámina de vistas (frontal, lateral, posterior, superior y 3/4)

Uso:
    blender --background --python create_amanita.py -- [--out CARPETA] [--no-render] [--samples N]
    # o con el módulo bpy de PyPI (Python 3.11):
    python create_amanita.py [--out CARPETA] [--no-render] [--samples N]

Convenciones: unidades en metros, Z arriba, el personaje mira hacia -Y (vista frontal de
Blender). Su izquierda es +X (por eso Arm_L está en +X). Altura total: 1 m.
"""

import argparse
import math
import os
import sys

import bpy  # primero bpy: con el módulo de PyPI, bmesh y mathutils se cargan a través de él
import bmesh
from mathutils import Matrix, Vector

# ---------------------------------------------------------------------------
# Medidas principales (metros)
# ---------------------------------------------------------------------------

CAP_A = 0.39          # semiancho del sombrero (X) -> ancho 0.78
CAP_B = 0.34          # semiprofundidad (Y)        -> profundidad 0.68
CAP_Z0 = 0.72         # altura del «ecuador» de la cúpula
CAP_C = 0.28          # semieje vertical de la cúpula -> parte de arriba en z = 1.0
CAP_FLATTEN = 0.82    # < 1 achata la parte de arriba
CAP_SEGMENTS = 32

HEAD_CENTER = Vector((0.0, 0.0, 0.535))
HEAD_R = Vector((0.17, 0.15, 0.155))   # cabeza de 0.34 de ancho

BODY_CENTER = Vector((0.0, 0.0, 0.29))
BODY_R = Vector((0.175, 0.15, 0.17))   # torso de unos 0.35 de ancho

CAPE_TOP_R, CAPE_TOP_Z = 0.115, 0.425
CAPE_BOTTOM_R, CAPE_BOTTOM_Z = 0.25, 0.165   # capa de unos 0.48-0.50 de ancho

PACK_CENTER = Vector((0.0, 0.232, 0.31))
PACK_SIZE = Vector((0.23, 0.12, 0.20))       # mochila de 0.23 de ancho

# ---------------------------------------------------------------------------
# Paleta (sRGB) y materiales
# ---------------------------------------------------------------------------

PALETTE = {
    "MAT_Cap": ("#E34B4B", 0.38, 0.0),
    "MAT_Spots": ("#FFFFFF", 0.5, 0.0),
    "MAT_Gills": ("#F1D9B5", 0.75, 0.0),
    "MAT_Skin": ("#F8E3CB", 0.6, 0.0),
    "MAT_Eyes": ("#34251F", 0.15, 0.0),
    "MAT_Eye_Highlight": ("#FFFFFF", 0.2, 0.0),
    "MAT_Blush": ("#F2A3A0", 0.7, 0.0),
    "MAT_Cape": ("#4E7A45", 0.7, 0.0),
    "MAT_Leaf": ("#83A95B", 0.7, 0.0),
    "MAT_Leather": ("#8B5A3C", 0.6, 0.0),
    "MAT_Leather_Dark": ("#6A4029", 0.65, 0.0),
    "MAT_Wood": ("#A87549", 0.65, 0.0),
    "MAT_Gold": ("#F5D76E", 0.35, 0.7),
}
DOUBLE_SIDED = {"MAT_Cape", "MAT_Leaf"}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_color(hex_str):
    h = hex_str.lstrip("#")
    rgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(srgb_to_linear(c) for c in rgb) + (1.0,)


def make_materials():
    mats = {}
    for name, (hex_str, rough, metal) in PALETTE.items():
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        if hasattr(mat, "use_nodes") and not mat.use_nodes:
            mat.use_nodes = True
        bsdf = next(n for n in mat.node_tree.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled")
        bsdf.inputs["Base Color"].default_value = hex_color(hex_str)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if name == "MAT_Eye_Highlight":
            bsdf.inputs["Emission Color"].default_value = hex_color(hex_str)
            bsdf.inputs["Emission Strength"].default_value = 0.6
        if name == "MAT_Cap":
            # Acabado satinado suave.
            bsdf.inputs["Coat Weight"].default_value = 0.15
            bsdf.inputs["Coat Roughness"].default_value = 0.35
        mat.diffuse_color = hex_color(hex_str)
        mat.roughness = rough
        mat.use_backface_culling = name not in DOUBLE_SIDED
        mats[name] = mat
    return mats


# ---------------------------------------------------------------------------
# Utilidades de geometría
# ---------------------------------------------------------------------------

class Part:
    """Malla en construcción con varios materiales (un bmesh + lista de materiales)."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.materials = []

    def mat(self, material_name):
        if material_name not in self.materials:
            self.materials.append(material_name)
        return self.materials.index(material_name)

    def face(self, verts, material_name):
        f = self.bm.faces.new(verts)
        f.material_index = self.mat(material_name)
        f.smooth = True
        return f

    def merge(self, src, material_name):
        """Copia un bmesh temporal dentro de esta parte."""
        idx = self.mat(material_name)
        vmap = {v: self.bm.verts.new(v.co) for v in src.verts}
        faces = []
        for f in src.faces:
            nf = self.bm.faces.new([vmap[v] for v in f.verts])
            nf.material_index = idx
            nf.smooth = True
            faces.append(nf)
        src.free()
        return faces


def ellipsoid(part, material, center, radii, segments=16, rings=8, rotation=None, deform=None):
    """Esfera UV escalada y orientada. deform(co) -> co permite retocar la forma."""
    tmp = bmesh.new()
    bmesh.ops.create_uvsphere(tmp, u_segments=segments, v_segments=rings, radius=1.0)
    rot = rotation if rotation is not None else Matrix.Identity(3)
    for v in tmp.verts:
        local = Vector((v.co.x * radii[0], v.co.y * radii[1], v.co.z * radii[2]))
        co = Vector(center) + rot @ local
        v.co = deform(co) if deform else co
    return part.merge(tmp, material)


def oriented_ellipsoid(part, material, center, axis_x, axis_y, axis_z, radii, segments=12, rings=6):
    rot = Matrix((axis_x, axis_y, axis_z)).transposed()
    return ellipsoid(part, material, center, radii, segments, rings, rotation=rot)


def bevel_box(part, material, center, size, bevel, segments=3, rotation=None):
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    rot = rotation if rotation is not None else Matrix.Identity(3)
    for v in tmp.verts:
        v.co = Vector(center) + rot @ Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bmesh.ops.bevel(tmp, geom=list(tmp.verts) + list(tmp.edges), offset=bevel, segments=segments,
                    profile=0.5, affect="EDGES", clamp_overlap=True)
    return part.merge(tmp, material)


def sweep_tube(part, material, points, radius, sides=6, cap_ends=True, radii=None):
    """Tubo a lo largo de una polilínea, con marcos que no se retuercen."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    tangents = []
    for i in range(n):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, n - 1)]
        tangents.append((b - a).normalized())
    ref = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
    normal = tangents[0].cross(ref).normalized()
    rings = []
    for i in range(n):
        t = tangents[i]
        normal = (normal - t * normal.dot(t)).normalized()
        binormal = t.cross(normal)
        r = radii[i] if radii else radius
        ring = []
        for k in range(sides):
            ang = 2 * math.pi * k / sides
            ring.append(part.bm.verts.new(pts[i] + (normal * math.cos(ang) + binormal * math.sin(ang)) * r))
        rings.append(ring)
    faces = []
    for i in range(n - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(sides):
            faces.append(part.face([a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]], material))
    if cap_ends:
        faces.append(part.face(list(reversed(rings[0])), material))
        faces.append(part.face(rings[-1], material))
    return faces


def orient_faces(part, faces, desired_dir_fn):
    """Da la vuelta a las caras si su normal no apunta hacia donde se espera."""
    part.bm.normal_update()
    score = sum(f.normal.dot(desired_dir_fn(f.calc_center_median())) for f in faces)
    if score < 0:
        bmesh.ops.reverse_faces(part.bm, faces=faces)


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------------------
# Sombrero
# ---------------------------------------------------------------------------

def cap_noise(theta, rn):
    """Irregularidad orgánica del contorno del sombrero (más fuerte hacia el borde)."""
    return 1.0 + (rn ** 2) * (0.018 * math.sin(3 * theta + 0.7) + 0.012 * math.sin(5 * theta + 2.1)
                              + 0.007 * math.sin(7 * theta + 0.3))


def cap_point(theta, rn, z):
    k = cap_noise(theta, rn)
    wave = (rn ** 8) * 0.006 * math.sin(4 * theta + 1.0)
    return Vector((CAP_A * rn * k * math.cos(theta), CAP_B * rn * k * math.sin(theta), z + wave))


def dome_profile(phi):
    """Perfil de la cúpula: ángulo desde arriba -> (radio normalizado, altura)."""
    c = math.cos(phi)
    zf = math.copysign(abs(c) ** CAP_FLATTEN, c)
    return math.sin(phi), CAP_Z0 + CAP_C * zf


def dome_surface(theta, phi):
    rn, z = dome_profile(phi)
    return cap_point(theta, rn, z)


def dome_normal(theta, phi):
    if phi < math.radians(2):
        return Vector((0, 0, 1))
    e = 1e-3
    d_phi = dome_surface(theta, phi + e) - dome_surface(theta, phi - e)
    d_theta = dome_surface(theta + e, phi) - dome_surface(theta - e, phi)
    n = d_phi.cross(d_theta).normalized()
    if n.dot(dome_surface(theta, phi) - Vector((0, 0, CAP_Z0 - 0.2))) < 0:
        n = -n
    return n


def revolve(part, material, profile, segments, point_fn):
    rings = []
    for rn, z in profile:
        if rn < 1e-6:
            rings.append([part.bm.verts.new(point_fn(0.0, 0.0, z, 0))])
        else:
            rings.append([part.bm.verts.new(point_fn(2 * math.pi * j / segments, rn, z, j))
                          for j in range(segments)])
    faces = []
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1:
            for j in range(segments):
                faces.append(part.face([a[0], b[(j + 1) % segments], b[j]], material))
        elif len(b) == 1:
            for j in range(segments):
                faces.append(part.face([a[j], a[(j + 1) % segments], b[0]], material))
        else:
            for j in range(segments):
                faces.append(part.face([a[j], a[(j + 1) % segments], b[(j + 1) % segments], b[j]], material))
    return faces


RIM_PROFILE = [(0.975, 0.645), (0.95, 0.641), (0.92, 0.646), (0.895, 0.656)]


def build_cap():
    part = Part("MSH_Cap")
    profile = [dome_profile(math.radians(d)) for d in
               (0, 9, 19, 29, 39, 49, 59, 69, 79, 88, 95, 100)]
    profile[0] = (0.0, profile[0][1])
    profile += RIM_PROFILE  # el borde se enrolla hacia dentro
    faces = revolve(part, "MAT_Cap", profile, CAP_SEGMENTS, lambda t, rn, z, j: cap_point(t, rn, z))
    orient_faces(part, faces, lambda c: c - Vector((0, 0, CAP_Z0 - 0.2)))
    return part


def build_gills():
    """Parte inferior crema con láminas radiales (pliegues alternos)."""
    part = Part("MSH_Cap_Gills")
    rn_out, z_out = RIM_PROFILE[-1]
    rn_in, z_in = 0.36, 0.705
    steps = 3
    profile = []
    for i in range(steps + 1):
        t = i / steps
        profile.append((rn_out + (rn_in - rn_out) * t, z_out + (z_in - z_out) * (t ** 0.8)))
    profile.append((0.0, z_in + 0.012))  # centro cerrado: no se ve el hueco al inclinar el sombrero
    segments = 40

    def point(theta, rn, z, j):
        # Las láminas «cuelgan»: los radios impares bajan, formando pliegues radiales.
        depth = 0.015 * math.sin(math.pi * max(0.0, rn - rn_in) / (rn_out - rn_in))
        p = cap_point(theta, rn, z)
        return Vector((p.x, p.y, p.z - (depth if j % 2 else 0.0)))

    faces = revolve(part, "MAT_Gills", profile, segments, point)
    orient_faces(part, faces, lambda c: Vector((0, 0, -1)))
    return part


# Manchas: (azimut en grados, ángulo desde arriba en grados, tamaño angular en radianes).
# Azimut -90 = frente (-Y); 180 = izquierda del espectador (-X).
SPOTS = [
    (-90, 5, 0.21), (-135, 34, 0.17), (-48, 36, 0.175), (-92, 58, 0.13),
    (-160, 61, 0.135), (-18, 61, 0.13), (-121, 80, 0.08), (-61, 81, 0.075),
    (150, 40, 0.16), (38, 39, 0.15), (95, 22, 0.135), (100, 61, 0.125),
    (176, 73, 0.09), (18, 77, 0.085), (-178, 22, 0.11), (135, 77, 0.08),
]


def build_spots():
    part = Part("MSH_Cap_Spots")
    placed = []
    for index, (az, polar, size) in enumerate(SPOTS):
        theta, phi = math.radians(az), math.radians(polar)
        d = Vector((math.sin(phi) * math.cos(theta), math.sin(phi) * math.sin(theta), math.cos(phi)))
        # Evita que dos manchas se pisen: encoge la nueva si hace falta.
        for d2, s2 in placed:
            gap = math.acos(max(-1.0, min(1.0, d.dot(d2))))
            if gap < (size + s2) * 1.05:
                size = max(0.04, gap / 1.05 - s2)
        placed.append((d, size))
        t1 = Vector((0, 0, 1)).cross(d)
        t1 = t1.normalized() if t1.length > 1e-4 else Vector((1, 0, 0))
        t2 = d.cross(t1)
        seed = index * 1.7 + 0.3

        def surf(r_ang, alpha, height):
            dd = (d + t1 * (r_ang * math.cos(alpha)) + t2 * (r_ang * math.sin(alpha))).normalized()
            ph = math.acos(max(-1.0, min(1.0, dd.z)))
            th = math.atan2(dd.y, dd.x)
            return dome_surface(th, ph) + dome_normal(th, ph) * height

        # Contorno de 14 vértices (redondo) y anillo interior de 7: 28 triángulos por mancha.
        n = 14
        radii = [size * (1 + 0.16 * math.sin(2 * (2 * math.pi * k / n) + seed)
                         + 0.09 * math.sin(3 * (2 * math.pi * k / n) + 2 * seed)) for k in range(n)]
        center = part.bm.verts.new(surf(0.0, 0.0, 0.009))
        inner = [part.bm.verts.new(surf(radii[2 * k] * 0.6, 2 * math.pi * (2 * k) / n, 0.0075))
                 for k in range(n // 2)]
        outer = [part.bm.verts.new(surf(radii[k], 2 * math.pi * k / n, -0.003)) for k in range(n)]
        faces = []
        m = n // 2
        for k in range(m):
            k2 = (k + 1) % m
            o0, o1, o2 = outer[2 * k], outer[2 * k + 1], outer[(2 * k + 2) % n]
            faces.append(part.face([center, inner[k], inner[k2]], "MAT_Spots"))
            faces.append(part.face([inner[k], o0, o1], "MAT_Spots"))
            faces.append(part.face([inner[k], o1, inner[k2]], "MAT_Spots"))
            faces.append(part.face([inner[k2], o1, o2], "MAT_Spots"))
        orient_faces(part, faces, lambda c: c - Vector((0, 0, CAP_Z0 - 0.2)))
    return part


# ---------------------------------------------------------------------------
# Cabeza, cuerpo y extremidades
# ---------------------------------------------------------------------------

def head_surface(x, z, offset=0.0):
    """Punto de la cara (lado -Y) a una altura z y posición x, y su normal."""
    u = (x / HEAD_R.x) ** 2 + ((z - HEAD_CENTER.z) / HEAD_R.z) ** 2
    y = -HEAD_R.y * math.sqrt(max(0.0, 1.0 - u))
    p = Vector((x, y, z))
    n = Vector((x / HEAD_R.x ** 2, y / HEAD_R.y ** 2, (z - HEAD_CENTER.z) / HEAD_R.z ** 2)).normalized()
    return p + n * offset, n


def face_frame(normal):
    right = Vector((0, 0, 1)).cross(normal).normalized()  # apunta a +X en la cara
    if right.x < 0:
        right = -right
    up = normal.cross(right).normalized()
    if up.z < 0:
        up = -up
    return right, up


def build_head():
    part = Part("MSH_Head")

    def cheeks(co):
        # Mejillas algo más llenas abajo y frente un poco más plano.
        rel = (co.z - HEAD_CENTER.z) / HEAD_R.z
        widen = 1.0 + 0.05 * smoothstep(0.3, -0.6, rel)
        return Vector((co.x * widen, co.y * (0.97 if co.y < 0 else 1.0), co.z))

    ellipsoid(part, "MAT_Skin", HEAD_CENTER, HEAD_R, segments=18, rings=10, deform=cheeks)

    for side in (-1, 1):
        # Ojos grandes y ovalados.
        p, n = head_surface(side * 0.072, 0.552, 0.002)
        right, up = face_frame(n)
        oriented_ellipsoid(part, "MAT_Eyes", p, right, up, n, (0.029, 0.042, 0.012), 10, 6)
        # Brillos: uno grande arriba a la izquierda (del espectador) y uno pequeño abajo.
        hp = p + n * 0.011 + right * -0.010 + up * 0.015
        ellipsoid(part, "MAT_Eye_Highlight", hp, (0.0105, 0.0105, 0.004), 6, 4)
        hp2 = p + n * 0.010 + right * 0.009 + up * -0.014
        ellipsoid(part, "MAT_Eye_Highlight", hp2, (0.0055, 0.0055, 0.003), 5, 3)
        # Mejillas sonrosadas.
        bp, bn = head_surface(side * 0.113, 0.497, 0.0005)
        bright, bup = face_frame(bn)
        oriented_ellipsoid(part, "MAT_Blush", bp, bright, bup, bn, (0.026, 0.016, 0.004), 8, 3)

    # Sonrisa pequeña.
    smile = []
    for i in range(6):
        x = -0.017 + 0.034 * i / 5
        z = 0.492 + 22.0 * x * x
        smile.append(head_surface(x, z, 0.0025)[0])
    sweep_tube(part, "MAT_Eyes", smile, 0.0026, sides=4)
    return part


def build_body():
    part = Part("MSH_Body")

    def taper(co):
        rel = (co.z - BODY_CENTER.z) / BODY_R.z
        k = 1.0 - 0.22 * max(0.0, rel)
        return Vector((co.x * k, co.y * k, co.z))

    ellipsoid(part, "MAT_Skin", BODY_CENTER, BODY_R, segments=16, rings=9, deform=taper)
    return part


def build_arms():
    part = Part("MSH_Arms")
    for side in (-1, 1):
        tilt = math.radians(-22 * side)
        rot = Matrix.Rotation(tilt, 3, "Y") @ Matrix.Rotation(math.radians(-8), 3, "X")
        ellipsoid(part, "MAT_Skin", (side * 0.178, -0.015, 0.25), (0.043, 0.042, 0.08), 10, 6, rotation=rot)
    return part


def build_legs():
    part = Part("MSH_Legs")
    for side in (-1, 1):
        ellipsoid(part, "MAT_Skin", (side * 0.075, 0.0, 0.105), (0.047, 0.047, 0.065), 8, 5)
    return part


def build_feet():
    part = Part("MSH_Feet")
    for side in (-1, 1):
        ellipsoid(part, "MAT_Skin", (side * 0.08, -0.028, 0.042), (0.058, 0.076, 0.044), 12, 7,
                  deform=lambda co: Vector((co.x, co.y, max(co.z, 0.0))))  # suela plana
    return part


# ---------------------------------------------------------------------------
# Capa de hojas y broche
# ---------------------------------------------------------------------------

def add_leaf(part, material, base, down, side, normal, length, width, cup, bend, nu=5, nv=5):
    """Hoja con nervio central, bordes curvados hacia fuera y punta afilada."""
    rows = []
    for i in range(nu):
        u = i / nu
        half = width * 0.5 * math.sin(math.pi * (0.1 + 0.9 * u)) ** 0.8
        row = []
        for k in range(nv):
            v = -1.0 + 2.0 * k / (nv - 1)
            offset = (cup * v * v + bend * u * u + 0.004 * (1 - abs(v)) * math.sin(math.pi * u))
            row.append(part.bm.verts.new(base + down * (length * u) + side * (half * v) + normal * offset))
        rows.append(row)
    tip = part.bm.verts.new(base + down * length + normal * bend)
    faces = []
    for a, b in zip(rows, rows[1:]):
        for k in range(nv - 1):
            faces.append(part.face([a[k], a[k + 1], b[k + 1], b[k]], material))
    last = rows[-1]
    for k in range(nv - 1):
        faces.append(part.face([last[k], last[k + 1], tip], material))
    orient_faces(part, faces, lambda c: normal)
    return faces


def cone_leaf_frame(theta, r_top, z_top, r_bottom, z_bottom):
    radial = Vector((math.cos(theta), math.sin(theta), 0.0))
    side = Vector((-math.sin(theta), math.cos(theta), 0.0))
    base = radial * r_top + Vector((0, 0, z_top))
    down = (radial * (r_bottom - r_top) + Vector((0, 0, z_bottom - z_top))).normalized()
    normal = down.cross(side).normalized()
    if normal.dot(radial) < 0:
        normal = -normal
    return base, down, side, normal


def build_cape():
    part = Part("MSH_Leaf_Cape")
    # Capa exterior: hojas grandes verde oscuro alrededor del cuerpo.
    count = 10
    for i in range(count):
        theta = math.radians(-90 + i * 360 / count)
        base, down, side, normal = cone_leaf_frame(theta, CAPE_TOP_R, CAPE_TOP_Z, CAPE_BOTTOM_R, CAPE_BOTTOM_Z)
        wobble = 1.0 + 0.06 * math.sin(i * 2.3)
        add_leaf(part, "MAT_Cape", base + normal * (0.004 * (i % 2)), down, side, normal,
                 0.27 * wobble, 0.155, 0.014, 0.03)
    # Cuello: hojas más pequeñas y claras, intercaladas.
    count = 8
    for i in range(count):
        theta = math.radians(-90 + 22.5 + i * 360 / count)
        base, down, side, normal = cone_leaf_frame(theta, 0.085, 0.447, 0.195, 0.33)
        material = "MAT_Leaf" if i % 2 == 0 else "MAT_Cape"
        add_leaf(part, material, base + normal * 0.012, down, side, normal, 0.165, 0.115, 0.01, 0.018)
    return part


def spiral_points(center, axis_x, axis_y, normal, r0, r1, turns, steps, lift=0.0):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * 2 * math.pi
        r = r0 + (r1 - r0) * t
        pts.append(center + axis_x * (r * math.cos(ang)) + axis_y * (r * math.sin(ang)) + normal * lift)
    return pts


def build_clasp():
    """Broche dorado con símbolo micelial (espiral) en el centro del cuello."""
    part = Part("MSH_Clasp")
    normal = Vector((0.0, -1.0, 0.38)).normalized()
    right = Vector((1.0, 0.0, 0.0))
    up = normal.cross(right).normalized()
    if up.z < 0:
        up = -up
    center = Vector((0.0, -0.162, 0.396))
    rot = Matrix((right, up, normal)).transposed()
    tmp = bmesh.new()
    bmesh.ops.create_cone(tmp, cap_ends=True, segments=16, radius1=0.042, radius2=0.042, depth=0.012)
    # Redondeamos solo los dos bordes circulares (antes de colocarlo).
    rims = [e for e in tmp.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-6]
    bmesh.ops.bevel(tmp, geom=rims, offset=0.004, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
    for v in tmp.verts:
        v.co = center + rot @ v.co
    part.merge(tmp, "MAT_Gold")
    spiral = spiral_points(center + normal * 0.0075, right, up, normal, 0.003, 0.029, 2.1, 16)
    sweep_tube(part, "MAT_Cape", spiral, 0.0036, sides=4)
    return part


# ---------------------------------------------------------------------------
# Mochila
# ---------------------------------------------------------------------------

def build_backpack():
    part = Part("MSH_Backpack")
    c, s = PACK_CENTER, PACK_SIZE
    back_y = c.y + s.y * 0.5  # cara exterior (+Y)
    # Cuerpo de cuero.
    bevel_box(part, "MAT_Leather", c, s, 0.028, 2)
    # Solapa por arriba y caída sobre la cara exterior.
    bevel_box(part, "MAT_Leather_Dark", (c.x, c.y + 0.004, c.z + s.z * 0.5 - 0.008), (s.x + 0.01, s.y + 0.012, 0.035), 0.012, 1)
    bevel_box(part, "MAT_Leather_Dark", (c.x, back_y + 0.006, c.z + 0.055), (0.19, 0.016, 0.085), 0.007, 1)
    # Cierre de madera.
    bevel_box(part, "MAT_Wood", (c.x, back_y + 0.019, c.z + 0.02), (0.046, 0.02, 0.03), 0.006, 1)
    # Saco enrollado encima, con espirales en los extremos.
    roll_center = Vector((0.0, c.y - 0.005, c.z + s.z * 0.5 + 0.045))
    roll_len = 0.27
    tmp = bmesh.new()
    bmesh.ops.create_cone(tmp, cap_ends=True, segments=12, radius1=0.046, radius2=0.046, depth=roll_len)
    rot = Matrix.Rotation(math.radians(90), 3, "Y")
    for v in tmp.verts:
        v.co = roll_center + rot @ v.co
    part.merge(tmp, "MAT_Wood")
    for side in (-1, 1):
        end = roll_center + Vector((side * (roll_len * 0.5 + 0.002), 0, 0))
        pts = spiral_points(end, Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((side, 0, 0)),
                            0.004, 0.038, 2.0, 14)
        sweep_tube(part, "MAT_Leather_Dark", pts, 0.0035, sides=4)
    # Correas del saco.
    for x in (-0.07, 0.07):
        ring = [roll_center + Vector((x, 0.049 * math.cos(a), 0.049 * math.sin(a)))
                for a in [2 * math.pi * k / 8 for k in range(9)]]
        sweep_tube(part, "MAT_Leather_Dark", ring, 0.006, sides=4, cap_ends=False)
    # Correas de los hombros: de la mochila, por encima de la capa, hacia delante.
    for side in (-1, 1):
        pts = [(side * 0.075, 0.175, 0.405), (side * 0.115, 0.1, 0.432), (side * 0.148, 0.02, 0.418),
               (side * 0.152, -0.05, 0.385), (side * 0.14, -0.1, 0.34)]
        sweep_tube(part, "MAT_Leather_Dark", pts, 0.009, sides=4)
    # Detalle decorativo: brote de dos hojas en la cara exterior.
    stem = [Vector((0.0, back_y + 0.003, c.z - 0.075)), Vector((0.0, back_y + 0.004, c.z - 0.04))]
    sweep_tube(part, "MAT_Leaf", stem, 0.004, sides=4)
    for side in (-1, 1):
        base = Vector((0.0, back_y + 0.005, c.z - 0.045))
        direction = Vector((side * 0.8, 0.0, 0.6)).normalized()
        add_leaf(part, "MAT_Leaf", base, direction, Vector((0, 0, 1)).cross(direction).normalized() * side,
                 Vector((0, 1, 0)), 0.04, 0.024, 0.002, 0.001, nu=3, nv=3)
    return part


# ---------------------------------------------------------------------------
# Escena: colecciones, objetos, esqueleto, cámaras y luces
# ---------------------------------------------------------------------------

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def new_collection(name, parent):
    coll = bpy.data.collections.new(name)
    parent.children.link(coll)
    return coll


def part_to_object(part, collection, mats):
    mesh = bpy.data.meshes.new(part.name)
    part.bm.normal_update()
    part.bm.to_mesh(mesh)
    part.bm.free()
    for name in part.materials:
        mesh.materials.append(mats[name])
    obj = bpy.data.objects.new(part.name, mesh)
    collection.objects.link(obj)
    return obj


def unwrap(obj):
    view_layer = bpy.context.view_layer
    for o in view_layer.objects:
        o.select_set(False)
    view_layer.objects.active = obj
    obj.select_set(True)
    try:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    except RuntimeError as err:
        print("Aviso: no se pudieron generar UVs para", obj.name, err)
    finally:
        bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


BONES = [
    # nombre, cabeza, cola, padre
    ("Root", (0, 0, 0), (0, 0, 0.08), None),
    ("Pelvis", (0, 0, 0.15), (0, 0, 0.27), "Root"),
    ("Spine", (0, 0, 0.27), (0, 0, 0.42), "Pelvis"),
    ("Head", (0, 0, 0.42), (0, 0, 0.64), "Spine"),
    ("Cap", (0, 0, 0.64), (0, 0, 0.95), "Head"),
    ("Arm_L", (0.15, 0, 0.36), (0.205, -0.01, 0.19), "Spine"),
    ("Arm_R", (-0.15, 0, 0.36), (-0.205, -0.01, 0.19), "Spine"),
    ("Leg_L", (0.075, 0, 0.165), (0.077, 0, 0.06), "Pelvis"),
    ("Leg_R", (-0.075, 0, 0.165), (-0.077, 0, 0.06), "Pelvis"),
    ("Foot_L", (0.077, 0, 0.06), (0.08, -0.095, 0.02), "Leg_L"),
    ("Foot_R", (-0.077, 0, 0.06), (-0.08, -0.095, 0.02), "Leg_R"),
]


def build_rig(collection):
    arm_data = bpy.data.armatures.new("RIG_Amanita")
    arm_obj = bpy.data.objects.new("RIG_Amanita", arm_data)
    collection.objects.link(arm_obj)
    arm_data.display_type = "STICK"
    view_layer = bpy.context.view_layer
    view_layer.objects.active = arm_obj
    arm_obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    edit_bones = {}
    for name, head, tail, parent in BONES:
        eb = arm_data.edit_bones.new(name)
        eb.head = head
        eb.tail = tail
        eb.roll = 0.0
        if parent:
            eb.parent = edit_bones[parent]
        edit_bones[name] = eb
    bpy.ops.object.mode_set(mode="OBJECT")
    arm_obj.select_set(False)
    return arm_obj


def weight_object(obj, rig, weight_fn):
    """weight_fn(co) -> {hueso: peso}. Pesos rígidos donde no debe haber deformación."""
    groups = {}
    for v in obj.data.vertices:
        for bone, w in weight_fn(v.co).items():
            if w <= 0:
                continue
            if bone not in groups:
                groups[bone] = obj.vertex_groups.new(name=bone)
            groups[bone].add([v.index], w, "REPLACE")
    obj.parent = rig
    obj.matrix_parent_inverse = rig.matrix_world.inverted()
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig


def body_weights(co):
    t = smoothstep(0.24, 0.34, co.z)
    return {"Pelvis": 1.0 - t, "Spine": t}


def side_weights(left, right):
    return lambda co: {left: 1.0} if co.x >= 0 else {right: 1.0}


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def add_camera(name, collection, location, target, ortho_scale, ortho=True):
    cam_data = bpy.data.cameras.new(name)
    cam_data.type = "ORTHO" if ortho else "PERSP"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_end = 50
    cam = bpy.data.objects.new(name, cam_data)
    cam.location = location
    collection.objects.link(cam)
    look_at(cam, target)
    return cam


def add_area_light(name, collection, location, target, energy, size, color=(1, 1, 1)):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.size = size
    data.color = color
    light = bpy.data.objects.new(name, data)
    light.location = location
    collection.objects.link(light)
    look_at(light, target)
    return light


def setup_world(scene, hex_str, strength):
    world = bpy.data.worlds.new("WRL_Bosque")
    scene.world = world
    if hasattr(world, "use_nodes") and not world.use_nodes:
        world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.bl_idname == "ShaderNodeBackground")
    bg.inputs["Color"].default_value = hex_color(hex_str)
    bg.inputs["Strength"].default_value = strength


def setup_render(scene, samples):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "Khronos PBR Neutral"
    except TypeError:
        scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"


def build_material_swatches(collection, mats):
    """Muestras de cada material (no se renderizan ni se exportan)."""
    for i, (name, mat) in enumerate(mats.items()):
        mesh = bpy.data.meshes.new("SW_" + name)
        tmp = bmesh.new()
        bmesh.ops.create_uvsphere(tmp, u_segments=16, v_segments=8, radius=0.06)
        for f in tmp.faces:
            f.smooth = True
        tmp.to_mesh(mesh)
        tmp.free()
        mesh.materials.append(mat)
        obj = bpy.data.objects.new("SW_" + name, mesh)
        obj.location = (1.2 + (i % 5) * 0.16, 0.0, 0.1 + (i // 5) * 0.16)
        obj.hide_render = True
        collection.objects.link(obj)


def count_triangles(objects):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    total = 0
    per_object = {}
    for obj in objects:
        eval_obj = obj.evaluated_get(depsgraph)
        mesh = eval_obj.to_mesh()
        mesh.calc_loop_triangles()
        per_object[obj.name] = len(mesh.loop_triangles)
        total += len(mesh.loop_triangles)
        eval_obj.to_mesh_clear()
    return total, per_object


def build_turnaround_scene(geo_collection, out_path, samples):
    """Lámina de vistas: instancias del MISMO modelo vistas de frente con cámara ortográfica."""
    sheet = bpy.data.scenes.new("SHEET_Turnaround")
    setup_render(sheet, samples)
    setup_world(sheet, "#2B2142", 0.55)
    sheet.render.resolution_x = 2400
    sheet.render.resolution_y = 1000
    root = sheet.collection
    views = [
        ("Frontal", Matrix.Identity(4)),
        ("Lateral", Matrix.Rotation(math.radians(-90), 4, "Z")),
        ("Posterior", Matrix.Rotation(math.radians(180), 4, "Z")),
        ("Superior", Matrix.Translation((0, 0, 0.5)) @ Matrix.Rotation(math.radians(90), 4, "X")),
        ("3/4", Matrix.Rotation(math.radians(-38), 4, "Z")),
    ]
    spacing = 1.08
    start_x = -spacing * (len(views) - 1) / 2
    for i, (label, matrix) in enumerate(views):
        inst = bpy.data.objects.new("INST_" + label, None)
        inst.instance_type = "COLLECTION"
        inst.instance_collection = geo_collection
        inst.matrix_world = Matrix.Translation((start_x + i * spacing, 0, 0)) @ matrix
        root.objects.link(inst)
        add_text(root, label, (start_x + i * spacing, 0, -0.17), 0.075)
    add_text(root, "RM_CHR_001 · Amanita — Espíritu del Hongo", (0, 0, 1.12), 0.09)
    cam = add_camera("CAM_Sheet", root, (0, -6, 0.47), (0, 0, 0.47), 5.65)
    sheet.camera = cam
    add_area_light("LGT_Sheet_Key", root, (-3, -5, 4), (0, 0, 0.5), 1400, 5)
    add_area_light("LGT_Sheet_Fill", root, (4, -4, 1.5), (0, 0, 0.5), 450, 4)
    add_area_light("LGT_Sheet_Low", root, (0, -5, 0.1), (0, 0, 0.3), 260, 6)
    add_area_light("LGT_Sheet_Rim", root, (0, 4, 3), (0, 0, 0.5), 700, 5, (0.85, 0.8, 1.0))
    sheet.render.filepath = out_path
    bpy.ops.render.render(write_still=True, scene=sheet.name)


def add_text(collection, text, location, size):
    curve = bpy.data.curves.new("TXT_" + text, "FONT")
    curve.body = text
    curve.size = size
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    obj = bpy.data.objects.new("TXT_" + text, curve)
    obj.location = location
    obj.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.get("MAT_Label") or bpy.data.materials.new("MAT_Label")
    bsdf = next(n for n in mat.node_tree.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = hex_color("#F3E6FF")
    bsdf.inputs["Emission Color"].default_value = hex_color("#F3E6FF")
    bsdf.inputs["Emission Strength"].default_value = 1.0
    curve.materials.append(mat)
    collection.objects.link(obj)
    return obj


# ---------------------------------------------------------------------------
# Programa principal
# ---------------------------------------------------------------------------

def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser(description="Construye a Amanita en Blender.")
    parser.add_argument("--out", default=os.path.dirname(os.path.abspath(__file__)))
    parser.add_argument("--no-render", action="store_true")
    parser.add_argument("--samples", type=int, default=64)
    return parser.parse_args(argv)


def main():
    args = parse_args()
    os.makedirs(args.out, exist_ok=True)
    reset_scene()
    scene = bpy.context.scene
    scene.name = "RM_CHR_001_Amanita"
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0

    root = new_collection("RM_CHR_001_AMANITA", scene.collection)
    geo = new_collection("GEO", root)
    rig_coll = new_collection("RIG", root)
    mat_coll = new_collection("MATERIALS", root)
    cam_coll = new_collection("CAMERAS", root)
    stage = new_collection("STAGE", cam_coll)

    mats = make_materials()
    builders = [build_cap, build_spots, build_gills, build_head, build_body, build_arms,
                build_legs, build_feet, build_cape, build_backpack, build_clasp]
    objects = {}
    for builder in builders:
        part = builder()
        objects[part.name] = part_to_object(part, geo, mats)
    for obj in objects.values():
        unwrap(obj)

    rig = build_rig(rig_coll)
    rigid = {
        "MSH_Cap": "Cap", "MSH_Cap_Spots": "Cap", "MSH_Cap_Gills": "Cap", "MSH_Head": "Head",
        "MSH_Leaf_Cape": "Spine", "MSH_Backpack": "Spine", "MSH_Clasp": "Spine",
    }
    for name, bone in rigid.items():
        weight_object(objects[name], rig, lambda co, b=bone: {b: 1.0})
    weight_object(objects["MSH_Body"], rig, body_weights)
    weight_object(objects["MSH_Arms"], rig, side_weights("Arm_L", "Arm_R"))
    weight_object(objects["MSH_Legs"], rig, side_weights("Leg_L", "Leg_R"))
    weight_object(objects["MSH_Feet"], rig, side_weights("Foot_L", "Foot_R"))

    build_material_swatches(mat_coll, mats)

    # Cámaras: frontal, lateral, posterior, superior y 3/4 isométrica.
    target = (0, 0, 0.5)
    add_camera("CAM_Front", cam_coll, (0, -5, 0.5), target, 1.35)
    add_camera("CAM_Side", cam_coll, (5, 0, 0.5), target, 1.35)
    add_camera("CAM_Back", cam_coll, (0, 5, 0.5), target, 1.35)
    top = add_camera("CAM_Top", cam_coll, (0, 0, 5), (0, 0, 0), 1.0)
    top.rotation_euler = (0, 0, 0)
    elev = math.radians(35.264)
    iso_dir = Vector((math.sin(math.radians(45)) * math.cos(elev), -math.cos(math.radians(45)) * math.cos(elev),
                      math.sin(elev)))
    add_camera("CAM_Iso_3Q", cam_coll, Vector(target) + iso_dir * 6, target, 1.45)
    # Cámara de presentación: 3/4 frontal y algo baja, para que el sombrero no tape la cara.
    hero_az, hero_el = math.radians(32), math.radians(11)
    hero_dir = Vector((math.sin(hero_az) * math.cos(hero_el), -math.cos(hero_az) * math.cos(hero_el),
                       math.sin(hero_el)))
    hero_target = (0.0, 0.0, 0.47)
    hero = add_camera("CAM_Preview_3Q", cam_coll, Vector(hero_target) + hero_dir * 3.4, hero_target, 1.0,
                      ortho=False)
    hero.data.lens = 70
    scene.camera = hero

    # Escenario de presentación (luces y suelo).
    add_area_light("LGT_Key", stage, (-1.6, -2.6, 2.6), target, 260, 1.6)
    add_area_light("LGT_Fill", stage, (2.4, -1.8, 0.7), (0, 0, 0.35), 120, 1.6)
    add_area_light("LGT_Rim", stage, (0.6, 2.6, 2.6), target, 220, 1.5, (0.85, 0.78, 1.0))
    floor_mesh = bpy.data.meshes.new("STG_Floor")
    tmp = bmesh.new()
    bmesh.ops.create_circle(tmp, cap_ends=True, segments=48, radius=3.0)
    tmp.to_mesh(floor_mesh)
    tmp.free()
    floor_mat = bpy.data.materials.new("MAT_Stage_Floor")
    floor_bsdf = next(n for n in floor_mat.node_tree.nodes if n.bl_idname == "ShaderNodeBsdfPrincipled")
    floor_bsdf.inputs["Base Color"].default_value = hex_color("#3A4D3A")
    floor_bsdf.inputs["Roughness"].default_value = 0.95
    floor_mesh.materials.append(floor_mat)
    floor = bpy.data.objects.new("STG_Floor", floor_mesh)
    stage.objects.link(floor)
    setup_world(scene, "#2B2142", 0.6)
    setup_render(scene, args.samples)

    geo_objects = list(objects.values())
    total, per_object = count_triangles(geo_objects)
    print("Triángulos por objeto:")
    for name, tris in per_object.items():
        print("  %-16s %5d" % (name, tris))
    print("Total: %d triángulos" % total)

    blend_path = os.path.join(args.out, "RM_CHR_001_Amanita.blend")
    glb_path = os.path.join(args.out, "RM_CHR_001_Amanita.glb")

    # Exportación glTF: solo la geometría y el esqueleto.
    view_layer = bpy.context.view_layer
    for o in view_layer.objects:
        o.select_set(False)
    for o in geo_objects + [rig]:
        o.select_set(True)
    view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=glb_path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_skins=True,
                              export_animations=False, export_materials="EXPORT")
    for o in view_layer.objects:
        o.select_set(False)
    print("Exportado:", glb_path)

    if not args.no_render:
        scene.render.resolution_x = 1200
        scene.render.resolution_y = 1200
        scene.render.filepath = os.path.join(args.out, "amanita_preview.png")
        bpy.ops.render.render(write_still=True, scene=scene.name)
        print("Render:", scene.render.filepath)
        build_turnaround_scene(geo, os.path.join(args.out, "amanita_turnaround.png"), args.samples)
        print("Lámina:", os.path.join(args.out, "amanita_turnaround.png"))

    bpy.context.preferences.filepaths.save_version = 0  # sin copias .blend1
    bpy.ops.wm.save_as_mainfile(filepath=blend_path, compress=True)
    print("Guardado:", blend_path)


if __name__ == "__main__":
    main()
