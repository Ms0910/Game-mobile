"""
create_amanita.py — Construye a Amanita (RM_CHR_001), el Espíritu del Hongo de Reino Micelial.

Versión 2 (V2): refinamiento de la V1 (art/amanita/v1/) con las mismas piezas, nombres,
colecciones, proporciones y esqueleto: sombrero más alto y orgánico con borde ondulado y
láminas reales, manchas redondeadas, capa de hojas en tres capas con nervaduras, broche
con espiral en relieve, mochila redondeada (bolsillo, costuras, correas y hebillas de
madera) y acabados más naturales (cuero, vetas de madera y hojas con texturas sutiles).

Construye el modelo con mallas propias (bmesh), lo organiza en colecciones, crea
materiales Principled BSDF, cámaras, un esqueleto básico con pesos, las animaciones de
amanita_anim.py (Idle, Walk, Carry, Harvest, Deliver, Celebrate), y exporta:

    RM_CHR_001_Amanita_V2.blend    Modelo editable (con las acciones de cada animación)
    RM_CHR_001_Amanita_V2.glb      Modelo exportado (glTF 2.0 binario: esqueleto, texturas y animaciones)
    amanita_v2_preview.png         Render de presentación en 3/4 (cámara CAM_Preview_3Q)
    amanita_v2_turnaround.png      Lámina: frontal, lateral, posterior, superior, inferior e isométrica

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

import tempfile

import bpy  # primero bpy: con el módulo de PyPI, bmesh y mathutils se cargan a través de él
import bmesh
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import amanita_anim  # noqa: E402  (animaciones; vive junto a este script)

VERSION = "V2"
OUT_BLEND = "RM_CHR_001_Amanita_V2.blend"
OUT_GLB = "RM_CHR_001_Amanita_V2.glb"
OUT_PREVIEW = "amanita_v2_preview.png"
OUT_TURNAROUND = "amanita_v2_turnaround.png"

# ---------------------------------------------------------------------------
# Medidas principales (metros)
# ---------------------------------------------------------------------------

CAP_A = 0.39          # semiancho del sombrero (X) -> ancho 0.78
CAP_B = 0.34          # semiprofundidad (Y)        -> profundidad 0.68
CAP_Z0 = 0.64         # altura del borde: la parte más ancha es el borde (V1: 0.72, con banda vertical debajo)
CAP_C = 0.375         # altura de la cúpula -> cima en z = 1.015 (V1: 0.28, más plana)
CAP_ROUND = 1.08      # exponente del perfil: algo > 1 da más volumen al centro y lados inclinados
                      # (V1: 0.82, hombros cuadrados)
CAP_DOME_R = 1.0      # radio normalizado de la cúpula en el borde
CAP_SEGMENTS = 36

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
    # nombre: (color sRGB, rugosidad, metálico)
    "MAT_Cap": ("#E34B4B", 0.46, 0.0),        # rojo satinado (con textura de degradado suave)
    "MAT_Spots": ("#FBF3E6", 0.82, 0.0),      # blanco cálido mate
    "MAT_Gills": ("#F1D9B5", 0.8, 0.0),
    "MAT_Gills_Shadow": ("#D2B088", 0.85, 0.0),
    "MAT_Skin": ("#F8E3CB", 0.58, 0.0),       # crema suave
    "MAT_Eyes": ("#34251F", 0.22, 0.0),
    "MAT_Eye_Highlight": ("#FFFFFF", 0.3, 0.0),
    "MAT_Blush": ("#F2A3A0", 0.8, 0.0),
    "MAT_Cape": ("#4E7A45", 0.8, 0.0),        # verde natural
    "MAT_Leaf": ("#83A95B", 0.8, 0.0),        # verde claro (pocas hojas)
    "MAT_Leaf_Olive": ("#71803F", 0.8, 0.0),  # oliva
    "MAT_Leaf_Moss": ("#587A3C", 0.82, 0.0),  # musgo
    "MAT_Leather": ("#8B5A3C", 0.64, 0.0),
    "MAT_Leather_Dark": ("#6A4029", 0.68, 0.0),
    "MAT_Roll": ("#C08B5A", 0.7, 0.0),        # saco enrollado de cuero claro
    "MAT_Stitch": ("#D8BB8C", 0.85, 0.0),     # costuras
    "MAT_Wood": ("#A87549", 0.62, 0.0),
    "MAT_Gold": ("#F5D76E", 0.4, 0.85),       # dorado satinado
    "MAT_Gold_Dark": ("#C9A548", 0.45, 0.85),
}
DOUBLE_SIDED = {"MAT_Cape", "MAT_Leaf", "MAT_Leaf_Olive", "MAT_Leaf_Moss", "MAT_Gills", "MAT_Gills_Shadow",
                "MAT_Stitch"}

# Texturas generadas por el script (se empaquetan en el .blend y se exportan al .glb).
TEXTURED = {
    "MAT_Cap": "TEX_Cap", "MAT_Cape": "TEX_Leaf_Natural", "MAT_Leaf": "TEX_Leaf_Light",
    "MAT_Leaf_Olive": "TEX_Leaf_Olive", "MAT_Leaf_Moss": "TEX_Leaf_Moss",
    "MAT_Leather": "TEX_Leather", "MAT_Leather_Dark": "TEX_Leather_Dark", "MAT_Roll": "TEX_Roll",
    "MAT_Wood": "TEX_Wood",
}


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
            bsdf.inputs["Emission Strength"].default_value = 0.3
        if name == "MAT_Cap":
            # Satinado: una capa de barniz muy suave, sin brillo de plástico.
            bsdf.inputs["Coat Weight"].default_value = 0.08
            bsdf.inputs["Coat Roughness"].default_value = 0.4
            bsdf.inputs["Specular IOR Level"].default_value = 0.35
        if name == "MAT_Skin":
            # Un poco de dispersión para que la piel se vea suave (solo en el render de Blender).
            bsdf.inputs["Subsurface Weight"].default_value = 0.08
            bsdf.inputs["Subsurface Scale"].default_value = 0.01
        if name in TEXTURED:
            tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
            tex.image = make_texture(TEXTURED[name], hex_str)
            tex.location = (bsdf.location.x - 320, bsdf.location.y)
            mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        mat.diffuse_color = hex_color(hex_str)
        mat.roughness = rough
        mat.use_backface_culling = name not in DOUBLE_SIDED
        mats[name] = mat
    return mats


# ---------------------------------------------------------------------------
# Texturas procedurales (numpy): variaciones sutiles que también llegan al .glb
# ---------------------------------------------------------------------------

def hex_srgb(hex_str):
    h = hex_str.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def periodic_noise(w, h, cells_x, cells_y, rng):
    """Ruido de valor suave y repetible en los bordes (la textura no deja costuras)."""
    grid = rng.random((cells_y, cells_x))
    xs = np.arange(w) * cells_x / w
    ys = np.arange(h) * cells_y / h
    x0 = np.floor(xs).astype(int)
    y0 = np.floor(ys).astype(int)
    fx = xs - x0
    fy = ys - y0
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)
    x1, y1 = (x0 + 1) % cells_x, (y0 + 1) % cells_y
    x0, y0 = x0 % cells_x, y0 % cells_y
    top = grid[y0][:, x0] * (1 - fx) + grid[y0][:, x1] * fx
    bottom = grid[y1][:, x0] * (1 - fx) + grid[y1][:, x1] * fx
    return top * (1 - fy)[:, None] + bottom * fy[:, None]


def fbm(w, h, cells, octaves, rng, aspect=1):
    total = np.zeros((h, w))
    amp, norm = 1.0, 0.0
    for k in range(octaves):
        c = cells * 2 ** k
        total += amp * periodic_noise(w, h, c * aspect, c, rng)
        norm += amp
        amp *= 0.5
    return total / norm * 2 - 1  # -1..1


def texture_pixels(name, base, rng):
    """Devuelve una imagen (alto, ancho, 3) en sRGB para cada textura."""
    if name == "TEX_Cap":
        # u = vuelta alrededor, v = de la cima (0) al borde de abajo (1).
        w, h = 512, 256
        v = np.linspace(0, 1, h)[:, None]
        base = base * np.array([0.96, 0.8, 0.78])  # más intenso y saturado que el color plano
        top, rim = hex_srgb("#E24843"), hex_srgb("#B92B2E")
        t_rim = np.clip((v - 0.62) / 0.3, 0, 1) ** 1.5
        t_top = np.clip(1 - v / 0.35, 0, 1) ** 2
        col = base[None, None, :] * (1 - t_rim[..., None]) + rim * t_rim[..., None]
        col = col * (1 - 0.5 * t_top[..., None]) + top * (0.5 * t_top[..., None])
        mottle = 0.03 * fbm(w, h, 4, 3, rng, aspect=2)
        col = np.broadcast_to(col, (h, w, 3)) * (1 + mottle[..., None])
        return col
    if name.startswith("TEX_Leaf"):
        # u = a lo ancho de la hoja (0.5 = nervio central), v = de la base (0) a la punta (1).
        w = h = 256
        x = np.linspace(0, 1, w)[None, :]
        y = np.linspace(0, 1, h)[:, None]
        dx = np.abs(x - 0.5)
        midrib = np.exp(-(dx / 0.016) ** 2) * (1 - 0.6 * y)
        phase = (y - dx * 1.15) * 7.0
        veins = np.exp(-((phase - np.round(phase)) / 0.07) ** 2)
        veins *= np.clip((dx - 0.03) / 0.05, 0, 1) * np.clip((0.46 - dx) / 0.1, 0, 1)
        edge = np.clip((dx - 0.36) / 0.14, 0, 1)
        grain = 0.06 * fbm(w, h, 4, 4, rng)
        shade = (1 + grain) * (1 - 0.14 * edge) * (0.8 + 0.08 * y)
        col = base[None, None, :] * shade[..., None]
        light = np.clip(0.16 * midrib + 0.07 * veins, 0, 1)[..., None]
        return col * (1 - light) + np.array([0.86, 0.9, 0.62]) * light
    if name == "TEX_Wood":
        w = h = 256
        x = np.linspace(0, 1, w, endpoint=False)[None, :]
        warp = 0.35 * fbm(w, h, 3, 3, rng)
        t = x * 7 + warp
        rings = 0.5 + 0.5 * np.sin(2 * np.pi * t)
        fibers = 0.04 * fbm(w, h, 16, 2, rng, aspect=1)
        dark = hex_srgb("#8A5A33")
        k = (rings ** 3 * 0.45)[..., None]
        col = base[None, None, :] * (1 - k) + dark * k
        return col * (1 + fibers[..., None])
    # Cuero: manchas suaves y grano fino.
    w = h = 256
    blotch = fbm(w, h, 3, 3, rng)
    grain = fbm(w, h, 32, 2, rng)
    col = base[None, None, :] * (1 + 0.07 * blotch + 0.035 * grain)[..., None]
    return col


_TEX_DIR = None


def make_texture(name, hex_str):
    global _TEX_DIR
    image = bpy.data.images.get(name)
    if image:
        return image
    rng = np.random.default_rng(sum(map(ord, name)))  # semilla fija: siempre la misma textura
    rgb = np.clip(texture_pixels(name, hex_srgb(hex_str), rng), 0, 1)
    h, w = rgb.shape[:2]
    rgba = np.concatenate([rgb, np.ones((h, w, 1))], axis=2).astype(np.float32)
    image = bpy.data.images.new(name, width=w, height=h, alpha=False)
    image.pixels.foreach_set(rgba.ravel())
    if _TEX_DIR is None:
        _TEX_DIR = tempfile.mkdtemp(prefix="amanita_tex_")
    image.filepath_raw = os.path.join(_TEX_DIR, name + ".png")
    image.file_format = "PNG"
    image.save()
    image.pack()
    image.filepath_raw = "//textures/" + name + ".png"
    return image


# ---------------------------------------------------------------------------
# Utilidades de geometría
# ---------------------------------------------------------------------------

class Part:
    """Malla en construcción con varios materiales (un bmesh + lista de materiales)."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.materials = []
        self.vert_uv = {}     # UV propias por vértice (sombrero y hojas); el resto usa Smart UV
        self.uv_faces = []

    def set_uvs(self, faces, uv_of_vert):
        for v, uv in uv_of_vert.items():
            self.vert_uv[v] = uv
        self.uv_faces.extend(faces)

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


def ellipsoid(part, material, center, radii, segments=16, rings=8, rotation=None, deform=None,
              local_deform=None, exponent=1.0):
    """Esfera UV escalada y orientada. local_deform(local) retoca la forma antes de girarla y
    deform(co) después; exponent < 1 la convierte en una forma de «almohada» redondeada."""
    tmp = bmesh.new()
    bmesh.ops.create_uvsphere(tmp, u_segments=segments, v_segments=rings, radius=1.0)
    rot = rotation if rotation is not None else Matrix.Identity(3)
    for v in tmp.verts:
        c = v.co
        if exponent != 1.0:
            c = Vector(tuple(math.copysign(abs(k) ** exponent, k) for k in c))
        local = Vector((c.x * radii[0], c.y * radii[1], c.z * radii[2]))
        if local_deform:
            local = local_deform(local)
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
    return 1.0 + (rn ** 2) * (0.016 * math.sin(3 * theta + 0.7) + 0.010 * math.sin(5 * theta + 2.1)
                              + 0.006 * math.sin(7 * theta + 0.3))


def rim_wave(theta):
    """Ondulación suave del borde inferior; delante (-90°) queda una cresta que despeja la cara."""
    return (0.010 * math.sin(5 * theta + math.pi) + 0.004 * math.sin(9 * theta + math.pi)
            + 0.003 * math.sin(3 * theta + 0.7))


def cap_point(theta, rn, z):
    k = cap_noise(theta, rn)
    lower = smoothstep(CAP_Z0 + 0.05, CAP_Z0 - 0.01, z) * smoothstep(0.84, 0.93, rn)
    return Vector((CAP_A * rn * k * math.cos(theta), CAP_B * rn * k * math.sin(theta),
                   z + rim_wave(theta) * lower))


def dome_profile(phi):
    """Perfil de la cúpula: ángulo desde arriba -> (radio normalizado, altura)."""
    c = math.cos(phi)
    zf = math.copysign(abs(c) ** CAP_ROUND, c)
    return CAP_DOME_R * math.sin(phi), CAP_Z0 + CAP_C * zf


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


def revolve(part, material, profile, segments, point_fn, uv=False):
    """Superficie de revolución. Con uv=True, u = vuelta y v = posición en el perfil."""
    rings = []
    uv_of = {}
    count = len(profile)
    for index, (rn, z) in enumerate(profile):
        v_coord = index / (count - 1)
        if rn < 1e-6:
            vert = part.bm.verts.new(point_fn(0.0, 0.0, z, 0))
            uv_of[vert] = (None, v_coord)
            rings.append([vert])
        else:
            ring = []
            for j in range(segments):
                vert = part.bm.verts.new(point_fn(2 * math.pi * j / segments, rn, z, j))
                uv_of[vert] = (j / segments, v_coord)
                ring.append(vert)
            rings.append(ring)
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
    if uv:
        part.set_uvs(faces, uv_of)
    return faces


# Borde redondeado que se enrolla por debajo, justo después de la parte más ancha
# (V1: banda casi vertical de 7 cm antes del borde).
RIM_PROFILE = [(0.994, 0.627), (0.978, 0.617), (0.954, 0.612), (0.93, 0.615)]


def build_cap():
    part = Part("MSH_Cap")
    profile = [dome_profile(math.radians(d)) for d in
               (0, 8, 16, 25, 34, 43, 52, 61, 69, 76, 82, 87, 90)]
    profile[0] = (0.0, profile[0][1])
    profile += RIM_PROFILE
    faces = revolve(part, "MAT_Cap", profile, CAP_SEGMENTS, lambda t, rn, z, j: cap_point(t, rn, z), uv=True)
    orient_faces(part, faces, lambda c: c - Vector((0, 0, CAP_Z0 - 0.2)))
    return part


def build_gills():
    """Parte inferior crema con láminas radiales marcadas (pliegues en sierra, sombreado plano)."""
    part = Part("MSH_Cap_Gills")
    rn_out, z_out = RIM_PROFILE[-1]
    rn_in, z_in = 0.34, 0.675
    steps = 3
    profile = []
    for i in range(steps + 1):
        t = i / steps
        profile.append((rn_out + (rn_in - rn_out) * t, z_out + (z_in - z_out) * (t ** 0.8)))
    profile.append((0.0, z_in + 0.01))  # centro cerrado: no se ve el hueco al inclinar el sombrero
    segments = 56

    def point(theta, rn, z, j):
        # Las láminas «cuelgan»: los radios impares bajan, formando pliegues radiales.
        depth = 0.019 * math.sin(math.pi * max(0.0, rn - rn_in) / (rn_out - rn_in)) ** 0.7
        p = cap_point(theta, rn, z)
        return Vector((p.x, p.y, p.z - (depth if j % 2 else 0.0)))

    faces = revolve(part, "MAT_Gills", profile, segments, point)
    shadow = part.mat("MAT_Gills_Shadow")
    for k, f in enumerate(faces):
        f.smooth = False  # aristas nítidas: cada lámina se lee por separado
        if (k % segments) % 2 == 0:
            f.material_index = shadow
    orient_faces(part, faces, lambda c: Vector((0, 0, -1)))
    return part


# Manchas: (azimut en grados, ángulo desde arriba en grados, tamaño angular en radianes).
# Azimut -90 = frente (-Y); 180 = izquierda del espectador (-X).
SPOTS = [
    (-90, 4, 0.235), (-138, 33, 0.165), (-45, 35, 0.185), (-93, 57, 0.14),
    (-163, 60, 0.12), (-20, 61, 0.135), (-122, 80, 0.075), (-63, 81, 0.09),
    (150, 39, 0.175), (36, 40, 0.14), (96, 22, 0.155), (102, 60, 0.12),
    (176, 74, 0.09), (16, 77, 0.08), (-178, 20, 0.1), (134, 77, 0.07),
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

        # Contorno redondeado de 16 vértices y anillo interior de 8: 32 triángulos por mancha.
        n = 16
        radii = [size * (1 + 0.07 * math.sin(2 * (2 * math.pi * k / n) + seed)
                         + 0.04 * math.sin(3 * (2 * math.pi * k / n) + 2 * seed)) for k in range(n)]
        center = part.bm.verts.new(surf(0.0, 0.0, 0.010))
        inner = [part.bm.verts.new(surf(radii[2 * k] * 0.62, 2 * math.pi * (2 * k) / n, 0.0085))
                 for k in range(n // 2)]
        outer = [part.bm.verts.new(surf(radii[k], 2 * math.pi * k / n, -0.002)) for k in range(n)]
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
        hp = p + n * 0.011 + right * -0.010 + up * 0.016
        ellipsoid(part, "MAT_Eye_Highlight", hp, (0.0078, 0.0078, 0.003), 6, 4)
        hp2 = p + n * 0.010 + right * 0.010 + up * -0.016
        ellipsoid(part, "MAT_Eye_Highlight", hp2, (0.0038, 0.0038, 0.002), 5, 3)
        # Mejillas sonrosadas.
        bp, bn = head_surface(side * 0.113, 0.497, 0.0005)
        bright, bup = face_frame(bn)
        oriented_ellipsoid(part, "MAT_Blush", bp, bright, bup, bn, (0.028, 0.017, 0.0035), 8, 3)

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
    # Cuello: une la cabeza con el cuerpo sin un corte brusco (asoma entre las hojas del cuello).
    ellipsoid(part, "MAT_Skin", (0.0, 0.0, 0.435), (0.108, 0.098, 0.055), 10, 5)
    return part


def build_arms():
    part = Part("MSH_Arms")

    def mitten(local):
        # Un poco más gordito hacia la mano, como una manopla.
        t = smoothstep(0.3, -0.8, local.z / 0.08)
        k = 1.0 + 0.16 * t
        return Vector((local.x * k, local.y * k, local.z))

    for side in (-1, 1):
        tilt = math.radians(-22 * side)
        rot = Matrix.Rotation(tilt, 3, "Y") @ Matrix.Rotation(math.radians(-8), 3, "X")
        ellipsoid(part, "MAT_Skin", (side * 0.178, -0.015, 0.25), (0.043, 0.042, 0.08), 12, 6,
                  rotation=rot, local_deform=mitten)
    return part


def build_legs():
    part = Part("MSH_Legs")
    for side in (-1, 1):
        ellipsoid(part, "MAT_Skin", (side * 0.075, 0.0, 0.105), (0.047, 0.047, 0.065), 10, 6)
    return part


def build_feet():
    part = Part("MSH_Feet")

    def foot_shape(local):
        # Punta (-Y) más ancha y abombada, talón algo más estrecho.
        toe = smoothstep(0.1, -0.85, local.y / 0.076)
        heel = smoothstep(0.2, 0.9, local.y / 0.076)
        x = local.x * (1.0 + 0.1 * toe - 0.1 * heel)
        z = local.z * (1.0 + 0.16 * toe) if local.z > 0 else local.z
        return Vector((x, local.y, z))

    for side in (-1, 1):
        rot = Matrix.Rotation(math.radians(8 * side), 3, "Z")  # puntas un poco hacia fuera
        ellipsoid(part, "MAT_Skin", (side * 0.08, -0.028, 0.042), (0.058, 0.076, 0.044), 12, 8,
                  rotation=rot, local_deform=foot_shape,
                  deform=lambda co: Vector((co.x, co.y, max(co.z, 0.0))))  # suela plana
    return part


# ---------------------------------------------------------------------------
# Capa de hojas y broche
# ---------------------------------------------------------------------------

def add_leaf(part, material, base, down, side, normal, length, width, cup, bend, nu=5, nv=5,
             twist=0.0):
    """Hoja ovalada de punta roma, con nervio central en relieve, curvatura propia y UV
    (u a lo ancho, v a lo largo) para la textura de nervaduras."""
    if twist:
        q = Matrix.Rotation(twist, 3, down)
        side, normal = q @ side, q @ normal
    rows = []
    uv_of = {}
    for i in range(nu):
        u = 0.92 * i / (nu - 1)
        half = width * 0.5 * math.sin(math.pi * (0.1 + 0.9 * u)) ** 0.6
        row = []
        for k in range(nv):
            v = -1.0 + 2.0 * k / (nv - 1)
            offset = cup * v * v + bend * u * u + 0.005 * (1 - abs(v)) * math.sin(math.pi * u)
            vert = part.bm.verts.new(base + down * (length * u) + side * (half * v) + normal * offset)
            uv_of[vert] = (0.5 + 0.5 * v, u)
            row.append(vert)
        rows.append(row)
    tip = part.bm.verts.new(base + down * length + normal * bend)
    uv_of[tip] = (0.5, 1.0)
    faces = []
    for a, b in zip(rows, rows[1:]):
        for k in range(nv - 1):
            faces.append(part.face([a[k], a[k + 1], b[k + 1], b[k]], material))
    last = rows[-1]
    for k in range(nv - 1):
        faces.append(part.face([last[k], last[k + 1], tip], material))
    orient_faces(part, faces, lambda c: normal)
    part.set_uvs(faces, uv_of)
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


def jitter(i, k):
    """Variación pseudoaleatoria fija en -1..1 (la capa sale siempre igual)."""
    return math.sin(i * 12.9898 + k * 78.233) * 0.5 + math.sin(i * 4.1 + k * 2.7) * 0.5


# Capas de la capa, de fuera (abajo) hacia el cuello:
# (hojas, desfase°, r arriba, z arriba, r abajo, z abajo, largo, ancho, separación, ahuecado, curva, tonos)
CAPE_LAYERS = [
    (9, 0.0, 0.125, 0.415, 0.25, 0.165, 0.255, 0.19, 0.0, -0.010, 0.026,
     ["MAT_Cape", "MAT_Leaf_Moss", "MAT_Cape", "MAT_Leaf_Olive", "MAT_Leaf_Moss",
      "MAT_Cape", "MAT_Leaf_Olive", "MAT_Cape", "MAT_Leaf_Moss"]),
    (9, 20.0, 0.105, 0.437, 0.215, 0.255, 0.19, 0.155, 0.011, -0.008, 0.02,
     ["MAT_Leaf_Olive", "MAT_Cape", "MAT_Leaf_Moss", "MAT_Cape", "MAT_Leaf_Olive",
      "MAT_Leaf_Moss", "MAT_Cape", "MAT_Leaf_Olive", "MAT_Cape"]),
    (7, 360.0 / 14, 0.083, 0.452, 0.18, 0.345, 0.14, 0.12, 0.021, -0.006, 0.014,
     ["MAT_Leaf_Olive", "MAT_Leaf", "MAT_Cape", "MAT_Leaf_Olive", "MAT_Cape", "MAT_Leaf", "MAT_Leaf_Olive"]),
]


def build_cape():
    """Capa de hojas grandes y redondeadas en tres capas superpuestas (V1: una corona de puntas)."""
    part = Part("MSH_Leaf_Cape")
    for layer, (count, offset, r_top, z_top, r_bot, z_bot, length, width, lift, cup, bend, tones) \
            in enumerate(CAPE_LAYERS):
        for i in range(count):
            theta = math.radians(-90 + offset + i * 360 / count + 5 * jitter(i, layer))
            base, down, side, normal = cone_leaf_frame(theta, r_top, z_top, r_bot, z_bot)
            scale = 1.0 + 0.07 * jitter(i, layer + 3)
            add_leaf(part, tones[i % len(tones)], base + normal * (lift + 0.003 * (i % 2)), down, side,
                     normal, length * scale, width * (1.0 + 0.06 * jitter(i, layer + 7)), cup,
                     bend * (1.0 + 0.25 * jitter(i, layer + 11)), twist=0.12 * jitter(i, layer + 5))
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
    """Broche dorado abombado con borde redondeado y espiral micelial en relieve."""
    part = Part("MSH_Clasp")
    normal = Vector((0.0, -1.0, 0.38)).normalized()
    right = Vector((1.0, 0.0, 0.0))
    up = normal.cross(right).normalized()
    if up.z < 0:
        up = -up
    center = Vector((0.0, -0.17, 0.396))

    def local(theta, r, h, _j):
        return center + right * (r * math.cos(theta)) + up * (r * math.sin(theta)) + normal * h

    segments = 20
    # Campo central algo hundido (oro viejo) y aro exterior abombado (oro).
    field = [(0.0, 0.0115), (0.013, 0.011), (0.025, 0.0095), (0.033, 0.0078)]
    rim = [(0.033, 0.0078), (0.038, 0.0122), (0.0435, 0.0112), (0.0465, 0.0058),
           (0.0455, 0.0), (0.036, -0.004), (0.0, -0.004)]
    faces = revolve(part, "MAT_Gold_Dark", field, segments, local)
    faces += revolve(part, "MAT_Gold", rim, segments, local)
    orient_faces(part, faces, lambda c: c - center)

    def field_height(r):
        return 0.0115 - 0.0037 * (r / 0.033) ** 2

    spiral = []
    for i in range(17):
        t = i / 16
        ang = t * 2.2 * 2 * math.pi
        r = 0.004 + 0.025 * t
        spiral.append(center + right * (r * math.cos(ang)) + up * (r * math.sin(ang))
                      + normal * (field_height(r) + 0.0016))
    sweep_tube(part, "MAT_Gold", spiral, 0.0029, sides=4)
    return part


# ---------------------------------------------------------------------------
# Mochila
# ---------------------------------------------------------------------------

PACK_EXP = 0.5      # forma de almohada: ni caja ni esfera


def pack_outer_y(x, z):
    """Y de la cara exterior (+Y) del cuerpo de la mochila en (x, z)."""
    c, h = PACK_CENTER, PACK_SIZE * 0.5
    a = min(1.0, abs(x - c.x) / h.x) ** (2 / PACK_EXP) + min(1.0, abs(z - c.z) / h.z) ** (2 / PACK_EXP)
    y = h.y * max(0.0, 1.0 - a) ** (PACK_EXP / 2)
    bulge = 0.012 * max(0.0, 1 - ((x - c.x) / h.x) ** 2) * max(0.0, 1 - ((z - c.z) / h.z) ** 2)
    return c.y + y + bulge


def stitch_row(part, points, normal, length=0.0085, width=0.0022):
    """Puntadas: pequeños trazos planos sobre el cuero, a lo largo de una línea."""
    for a, b in zip(points, points[1:]):
        mid = (a + b) * 0.5
        t = (b - a).normalized()
        w = normal.cross(t).normalized()
        quad = [mid - t * length * 0.5 - w * width * 0.5, mid + t * length * 0.5 - w * width * 0.5,
                mid + t * length * 0.5 + w * width * 0.5, mid - t * length * 0.5 + w * width * 0.5]
        f = part.face([part.bm.verts.new(q + normal * 0.0012) for q in quad], "MAT_Stitch")
        f.smooth = False
        orient_faces(part, [f], lambda _c: normal)


def strap_ribbon(part, material, points, across, normal, width, thickness):
    """Correa plana (sección rectangular) a lo largo de una polilínea."""
    rings = []
    for pt in points:
        a, n = across * (width * 0.5), normal * (thickness * 0.5)
        rings.append([part.bm.verts.new(pt + a + n), part.bm.verts.new(pt - a + n),
                      part.bm.verts.new(pt - a - n), part.bm.verts.new(pt + a - n)])
    faces = []
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(4):
            faces.append(part.face([r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k]], material))
    faces.append(part.face(list(reversed(rings[0])), material))
    faces.append(part.face(rings[-1], material))
    centroid = sum(points, Vector()) / len(points)
    for f in faces:
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - centroid) < 0:
            f.normal_flip()
    return faces


def build_backpack():
    """Mochila de cuero redondeada: solapa, bolsillo, costuras, correas con hebillas de madera,
    saco enrollado con espirales y un brote de hojas (V1: cajas biseladas)."""
    part = Part("MSH_Backpack")
    c, s = PACK_CENTER, PACK_SIZE
    h = s * 0.5
    out = Vector((0, 1, 0))

    def body_shape(local):
        y = local.y
        if y > 0:
            y += 0.012 * max(0.0, 1 - (local.x / h.x) ** 2) * max(0.0, 1 - (local.z / h.z) ** 2)
        else:
            y *= 0.85  # la espalda de la mochila, más plana contra el cuerpo
        return Vector((local.x * (1.0 - 0.05 * local.z / h.z), y, local.z))

    # Cuerpo de cuero.
    ellipsoid(part, "MAT_Leather", c, h, 14, 8, exponent=PACK_EXP, local_deform=body_shape)
    # Solapa por arriba y lengüeta que cae sobre la cara exterior.
    ellipsoid(part, "MAT_Leather_Dark", (c.x, c.y + 0.003, c.z + 0.088), (h.x + 0.004, h.y + 0.006, 0.026),
              12, 6, exponent=0.5)
    tongue_z = c.z + 0.048
    tongue_y = pack_outer_y(0.0, tongue_z) + 0.004
    ellipsoid(part, "MAT_Leather_Dark", (0.0, tongue_y, tongue_z), (0.083, 0.009, 0.042), 10, 6,
              exponent=0.6)
    tongue_front = tongue_y + 0.009
    pts = [Vector((-0.068, tongue_front, tongue_z + 0.03 - 0.03 * (1 - (x / 0.068) ** 2) - 0.032))
           for x in [-0.068 + 0.136 * i / 10 for i in range(11)]]
    stitch_row(part, pts, out)
    for sx in (-0.07, 0.07):
        stitch_row(part, [Vector((sx, tongue_front, tongue_z - 0.012 + 0.012 * k)) for k in range(5)], out)
    # Cierre de madera bajo la lengüeta.
    ellipsoid(part, "MAT_Wood", (0.0, tongue_front + 0.004, tongue_z - 0.04), (0.02, 0.008, 0.012), 8, 4,
              exponent=0.6)
    # Bolsillo frontal pequeño con su tapa, costuras y botón de madera.
    pocket_z = c.z - 0.052
    pocket_y = pack_outer_y(0.0, pocket_z) - 0.004
    ellipsoid(part, "MAT_Leather", (0.0, pocket_y, pocket_z), (0.066, 0.022, 0.04), 10, 6, exponent=0.55)
    pocket_front = pocket_y + 0.022
    ellipsoid(part, "MAT_Leather_Dark", (0.0, pocket_front - 0.004, pocket_z + 0.026), (0.07, 0.009, 0.017),
              8, 4, exponent=0.55)
    stitch_row(part, [Vector((-0.06 + 0.12 * i / 8, pocket_front + 0.004, pocket_z + 0.012)) for i in range(9)], out)
    ellipsoid(part, "MAT_Wood", (0.0, pocket_front + 0.006, pocket_z + 0.012), (0.01, 0.006, 0.01), 6, 4)
    # Brote de dos hojas en el bolsillo (detalle de la naturaleza).
    stem = [Vector((0.0, pocket_front + 0.001, pocket_z - 0.03)), Vector((0.0, pocket_front + 0.002, pocket_z - 0.004))]
    sweep_tube(part, "MAT_Leaf", stem, 0.0035, sides=4)
    for side in (-1, 1):
        base = Vector((0.0, pocket_front + 0.003, pocket_z - 0.01))
        direction = Vector((side * 0.8, 0.0, 0.6)).normalized()
        add_leaf(part, "MAT_Leaf", base, direction, Vector((0, 0, 1)).cross(direction).normalized() * side,
                 out, 0.034, 0.02, 0.0015, 0.001, nu=3, nv=3)
    # Correas laterales con hebillas de madera.
    for side in (-1, 1):
        pts = []
        for k in range(5):
            z = c.z - 0.08 + 0.16 * k / 4
            a = min(1.0, abs(z - c.z) / h.z) ** (2 / PACK_EXP)
            x = h.x * max(0.0, 1.0 - a) ** (PACK_EXP / 2) * (1.0 - 0.05 * (z - c.z) / h.z)
            pts.append(Vector((side * (x + 0.003), c.y + 0.008, z)))
        strap_ribbon(part, "MAT_Leather_Dark", pts, Vector((0, 1, 0)), Vector((side, 0, 0)), 0.024, 0.006)
        bevel_box(part, "MAT_Wood", (side * (h.x + 0.008), c.y + 0.008, c.z + 0.012), (0.011, 0.034, 0.026),
                  0.004, 1)
    # Saco enrollado encima, con espirales en los extremos.
    roll_center = Vector((0.0, c.y - 0.005, c.z + s.z * 0.5 + 0.045))
    roll_len = 0.27
    tmp = bmesh.new()
    bmesh.ops.create_cone(tmp, cap_ends=True, segments=14, radius1=0.046, radius2=0.046, depth=roll_len)
    rot = Matrix.Rotation(math.radians(90), 3, "Y")
    for v in tmp.verts:
        v.co = roll_center + rot @ v.co
    part.merge(tmp, "MAT_Roll")
    for side in (-1, 1):
        end = roll_center + Vector((side * (roll_len * 0.5 + 0.002), 0, 0))
        pts = spiral_points(end, Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((side, 0, 0)),
                            0.004, 0.038, 2.0, 11)
        sweep_tube(part, "MAT_Leather_Dark", pts, 0.0035, sides=4)
    # Correas del saco; bajo la derecha asoma una hoja.
    for x in (-0.07, 0.07):
        ring = [roll_center + Vector((x, 0.049 * math.cos(a), 0.049 * math.sin(a)))
                for a in [2 * math.pi * k / 6 for k in range(7)]]
        sweep_tube(part, "MAT_Leather_Dark", ring, 0.006, sides=4, cap_ends=False)
    leaf_base = roll_center + Vector((0.07, 0.02, 0.044))
    leaf_dir = Vector((0.92, 0.25, 0.3)).normalized()
    add_leaf(part, "MAT_Leaf_Olive", leaf_base, leaf_dir, Vector((0, 1, 0)).cross(leaf_dir).normalized(),
             Vector((-0.2, 0.3, 1)).normalized(), 0.065, 0.034, -0.002, 0.004, nu=4, nv=3)
    # Correas de los hombros: de la mochila, por encima de la capa, hacia delante, con hebilla.
    for side in (-1, 1):
        pts = [(side * 0.075, 0.175, 0.405), (side * 0.115, 0.1, 0.432), (side * 0.148, 0.02, 0.418),
               (side * 0.152, -0.05, 0.385), (side * 0.14, -0.1, 0.34)]
        sweep_tube(part, "MAT_Leather_Dark", pts, 0.009, sides=4)
        bevel_box(part, "MAT_Wood", (side * 0.151, -0.052, 0.384), (0.026, 0.012, 0.02), 0.004, 1,
                  rotation=Matrix.Rotation(math.radians(-40), 3, "X"))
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
    if part.uv_faces:
        layer = part.bm.loops.layers.uv.new("UVMap")
        for f in part.uv_faces:
            uvs = [list(part.vert_uv[l.vert]) for l in f.loops]
            known = [uv[0] for uv in uvs if uv[0] is not None]
            if known and max(known) - min(known) > 0.5:  # la cara cruza la costura de la vuelta
                for uv in uvs:
                    if uv[0] is not None and uv[0] < 0.5:
                        uv[0] += 1.0
            known = [uv[0] for uv in uvs if uv[0] is not None]
            for uv in uvs:
                if uv[0] is None:  # vértice del polo
                    uv[0] = sum(known) / len(known)
            for loop, uv in zip(f.loops, uvs):
                loop[layer].uv = uv
    part.bm.to_mesh(mesh)
    part.bm.free()
    for name in part.materials:
        mesh.materials.append(mats[name])
    obj = bpy.data.objects.new(part.name, mesh)
    obj["explicit_uv"] = bool(part.uv_faces)
    collection.objects.link(obj)
    return obj


def unwrap(obj):
    if obj.get("explicit_uv"):
        return  # ya trae UV propias (sombrero y hojas)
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


def build_turnaround_scene(geo_collection, cap_collection, out_path, samples):
    """Lámina de vistas: instancias del MISMO modelo vistas de frente con cámara ortográfica."""
    sheet = bpy.data.scenes.new("SHEET_Turnaround")
    setup_render(sheet, samples)
    setup_world(sheet, "#2B2142", 0.55)
    sheet.render.resolution_x = 2800
    sheet.render.resolution_y = 1000
    root = sheet.collection
    elev = math.radians(35.264)
    views = [
        ("Frontal", geo_collection, Matrix.Identity(4)),
        ("Lateral", geo_collection, Matrix.Rotation(math.radians(-90), 4, "Z")),
        ("Posterior", geo_collection, Matrix.Rotation(math.radians(180), 4, "Z")),
        ("Superior", geo_collection, Matrix.Translation((0, 0, 0.5)) @ Matrix.Rotation(math.radians(90), 4, "X")),
        ("Inferior (láminas)", cap_collection,
         Matrix.Translation((0, 0, 0.5)) @ Matrix.Rotation(math.radians(-90), 4, "X")
         @ Matrix.Translation((0, 0, -0.68))),
        ("Isométrica", geo_collection,
         Matrix.Translation((0, 0, 0.42)) @ Matrix.Rotation(elev, 4, "X") @ Matrix.Rotation(math.radians(-45), 4, "Z")
         @ Matrix.Translation((0, 0, -0.5))),
    ]
    spacing = 1.08
    start_x = -spacing * (len(views) - 1) / 2
    for i, (label, coll, matrix) in enumerate(views):
        inst = bpy.data.objects.new("INST_" + label, None)
        inst.instance_type = "COLLECTION"
        inst.instance_collection = coll
        inst.matrix_world = Matrix.Translation((start_x + i * spacing, 0, 0)) @ matrix
        root.objects.link(inst)
        add_text(root, label, (start_x + i * spacing, 0, -0.17), 0.07)
    add_text(root, "RM_CHR_001 · Amanita V2 — Espíritu del Hongo", (0, 0, 1.12), 0.09)
    cam = add_camera("CAM_Sheet", root, (0, -6, 0.47), (0, 0, 0.47), 6.75)
    sheet.camera = cam
    add_area_light("LGT_Sheet_Key", root, (-3, -5, 4), (0, 0, 0.5), 1100, 5, (1.0, 0.95, 0.88))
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

    # Animaciones (amanita_anim.py): una acción por clip; el esqueleto queda en reposo.
    clips = amanita_anim.create_animations(rig, scene)
    for name, (frames, loop) in clips.items():
        print("Animación %-10s %3d fotogramas (%.2f s) %s" % (
            name, frames, frames / amanita_anim.FPS, "bucle" if loop else "una vez"))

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
    add_area_light("LGT_Key", stage, (-1.6, -2.6, 2.6), target, 240, 1.6, (1.0, 0.95, 0.88))
    add_area_light("LGT_Fill", stage, (2.4, -1.8, 0.7), (0, 0, 0.35), 120, 1.6)
    add_area_light("LGT_Rim", stage, (0.6, 2.6, 2.6), target, 220, 1.5, (0.85, 0.78, 1.0))
    floor_mesh = bpy.data.meshes.new("STG_Floor")
    tmp = bmesh.new()
    bmesh.ops.create_circle(tmp, cap_ends=True, segments=48, radius=14.0)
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

    blend_path = os.path.join(args.out, OUT_BLEND)
    glb_path = os.path.join(args.out, OUT_GLB)

    # Exportación glTF: geometría, esqueleto y todas las acciones (una animación por clip).
    view_layer = bpy.context.view_layer
    for o in view_layer.objects:
        o.select_set(False)
    for o in geo_objects + [rig]:
        o.select_set(True)
    view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=glb_path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_skins=True,
                              export_materials="EXPORT", export_animations=True,
                              export_animation_mode="ACTIONS", export_force_sampling=True,
                              export_optimize_animation_size=False, export_reset_pose_bones=True,
                              export_anim_slide_to_zero=True, export_frame_range=False)
    for o in view_layer.objects:
        o.select_set(False)
    print("Exportado:", glb_path)

    if not args.no_render:
        scene.render.resolution_x = 1200
        scene.render.resolution_y = 1200
        scene.render.filepath = os.path.join(args.out, OUT_PREVIEW)
        bpy.ops.render.render(write_still=True, scene=scene.name)
        print("Render:", scene.render.filepath)
        # Solo el sombrero, para la vista inferior de la lámina (no se enlaza a la escena).
        cap_only = bpy.data.collections.new("SHEET_Cap_Only")
        for name in ("MSH_Cap", "MSH_Cap_Spots", "MSH_Cap_Gills"):
            cap_only.objects.link(objects[name])
        build_turnaround_scene(geo, cap_only, os.path.join(args.out, OUT_TURNAROUND), args.samples)
        print("Lámina:", os.path.join(args.out, OUT_TURNAROUND))

    # Al abrir el .blend: Reposo activo y en bucle (las demás están en el NLA y en el
    # editor de acciones).
    rig.animation_data.action = bpy.data.actions["Idle"]
    scene.frame_start, scene.frame_end, scene.frame_current = 0, clips["Idle"][0] - 1, 0
    bpy.context.preferences.filepaths.save_version = 0  # sin copias .blend1
    bpy.ops.wm.save_as_mainfile(filepath=blend_path, compress=True)
    print("Guardado:", blend_path)


if __name__ == "__main__":
    main()
