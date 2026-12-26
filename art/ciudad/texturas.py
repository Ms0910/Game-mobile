"""Texturas de la ciudad, hechas por código: adoquín, losas, sillares, mampostería, yeso, vigas, tablas, tejas y corteza; y las de la
ciénaga: hueso, carrizo y barbas de musgo.

Uso: pip install numpy scipy pillow && python3 art/ciudad/texturas.py [nombre…]
Deja en assets/textures/ciudad/ dos imágenes por material, que se repiten sin costura: `_color` (el alfa es la altura, de 0 a 1) y
`_relieve` (normales, con el verde hacia arriba). Cada una abarca los metros que dice LOOKS en art/ciudad/crear_ciudad.gd.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 2048
OUT = Path(__file__).resolve().parents[2] / "assets/textures/ciudad"
Y, X = np.mgrid[0:N, 0:N] / N


def noise(seed, low, high=None, slope=1.0):
    """Ruido que se repite: solo lleva ondas de `low` a `high` por imagen. De -1 a 1, más o menos."""
    rng = np.random.default_rng(seed)
    f = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.rfftfreq(N)[None]) * N
    keep = np.where((f >= low) & (f <= (high or N / 3)), 1.0 / np.maximum(f, 1) ** slope, 0)
    out = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((N, N))) * keep, s=(N, N))
    return out / (out.std() * 2.2)


def stretched(seed, fx, fy, spread=0.6):
    """Vetas: ruido alargado, con unas `fx` ondas a lo ancho y `fy` a lo alto."""
    rng = np.random.default_rng(seed)
    a = np.abs(np.fft.fftfreq(N)[:, None]) * N / fy
    b = np.fft.rfftfreq(N)[None] * N / fx
    r = np.hypot(a, b)
    keep = np.exp(-((np.log(np.maximum(r, 1e-3))) ** 2) / (2 * spread**2))
    out = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((N, N))) * keep, s=(N, N))
    return out / (out.std() * 2.2)


def warp(img, dx, dy):
    return map_coordinates(img, [(Y + dy) * N, (X + dx) * N], order=1, mode="wrap")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cells(points, sx=1.0, sy=1.0, bend=0.0, seed=0):
    """Piedras alrededor de cada punto: (cuál es cada una, lo que falta hasta la junta)."""
    wide = np.concatenate([points + [i, j] for j in (-1, 0, 1) for i in (-1, 0, 1)])
    x, y = X + noise(seed + 50, 4, 40) * bend, Y + noise(seed + 51, 4, 40) * bend
    at = np.stack([x.ravel() * sx, y.ravel() * sy], 1)
    where = wide * [sx, sy]
    near, who = cKDTree(where).query(at, k=2)
    a, b = where[who[:, 0]], where[who[:, 1]]
    gap = np.abs(((at - (a + b) / 2) * (b - a)).sum(1)) / np.maximum(np.linalg.norm(b - a, axis=1), 1e-6)
    return (who[:, 0] % len(points)).reshape(N, N), gap.reshape(N, N)


def scattered(nx, ny, jitter, seed, brick=True):
    rng = np.random.default_rng(seed)
    out = []
    for j in range(ny):
        for i in range(nx):
            out.append([(i + 0.5 + (0.5 * (j % 2) if brick else 0) + rng.uniform(-jitter, jitter)) / nx, (j + 0.5 + rng.uniform(-jitter, jitter)) / ny])
    return np.array(out) % 1.0


def courses(rows, blocks, seed, uneven=0.25):
    """Hiladas de sillares: (cuál es cada uno, metros de imagen hasta la junta, y su x e y de 0 a 1)."""
    rng = np.random.default_rng(seed)
    tall = 1 + rng.uniform(-uneven, uneven, rows)
    edge = np.concatenate([[0], np.cumsum(tall) / tall.sum()])
    row = np.clip(np.searchsorted(edge, Y[:, 0], "right") - 1, 0, rows - 1)
    who, gap, u, v = (np.zeros((N, N)) for _ in range(4))
    count = 0
    for r in range(rows):
        lines = np.where(row == r)[0]
        n = blocks + rng.integers(-1, 2) if blocks > 4 else blocks
        wide = 1 + rng.uniform(-0.45, 0.45, n)
        cut = np.concatenate([[0], np.cumsum(wide) / wide.sum()])
        x = (X[0] + rng.random()) % 1.0
        col = np.clip(np.searchsorted(cut, x, "right") - 1, 0, n - 1)
        left, right = x - cut[col], cut[col + 1] - x
        up, down = Y[lines, 0] - edge[r], edge[r + 1] - Y[lines, 0]
        who[lines] = count + col
        gap[lines] = np.minimum(np.minimum(left, right)[None], np.minimum(up, down)[:, None])
        u[lines] = (left / (left + right))[None]
        v[lines] = (up / (up + down))[:, None]
        count += n
    return who.astype(int), gap, u, v


def per(who, seed, low=0.0, high=1.0):
    """Un número al azar para cada piedra."""
    return np.random.default_rng(seed).uniform(low, high, who.max() + 1)[who]


def tint(base, *more):
    """Color de base, y otros que se mezclan según su mapa: [(color, cuánto)]."""
    out = np.ones((N, N, 3)) * np.array(base)
    for color, much in more:
        out += (np.array(color) - out) * np.clip(much, 0, 1)[..., None]
    return out


def save(name, color, height, depth):
    """`depth`: lo hondo que es el relieve, en partes de la imagen."""
    height = (height - height.min()) / (height.max() - height.min())
    # Las hendiduras quedan más oscuras: allí llega menos luz.
    hollow = np.clip(gaussian_filter(height, 14, mode="wrap") - height, 0, 1)
    color = np.clip(color * (1 - 0.9 * hollow[..., None]), 0, 1)
    gy, gx = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) * 0.5, (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
    n = np.stack([-gx * depth * N, -gy * depth * N, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    rgba = np.concatenate([color, np.clip(height, 0.01, 1)[..., None]], -1)
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT / f"{name}_color.webp", quality=90, method=4, exact=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(OUT / f"{name}_relieve.webp", quality=92, method=4)
    print(name)


def stone_grain(seed):
    pits = noise(seed, 90, 700, 0.6)
    return noise(seed + 1, 6, 300, 1.1) * 0.55 + pits * 0.35 - smooth(0.75, 1.3, noise(seed + 2, 60, 260, 0.4)) * 0.8


def adoquin():
    who, gap = cells(scattered(15, 17, 0.24, 3), 15, 17, 0.004, 3)
    top = smooth(-0.02, 0.21, gap + noise(4, 30, 200) * 0.02)
    grain = stone_grain(5)
    lean = per(who, 8, -0.5, 0.5) * (X * 15 % 1 - 0.5) + per(who, 9, -0.5, 0.5) * (Y * 17 % 1 - 0.5)
    high = top * (0.72 + per(who, 6, 0, 0.28)) + top * (grain * 0.055 + lean * 0.10)
    sand = noise(10, 20, 500, 0.8)
    high = np.maximum(high, 0.22 + sand * 0.05)
    joint = 1 - smooth(0.24, 0.36, high)
    moss = joint * smooth(-0.1, 0.6, noise(11, 2, 14))
    tone = per(who, 7)
    color = tint((0.40, 0.375, 0.345), ((0.53, 0.485, 0.42), smooth(0.55, 1, tone)), ((0.315, 0.31, 0.31), smooth(0.4, 0, tone)), ((0.46, 0.38, 0.32), per(who, 12) > 0.92))
    color *= (1 + grain * 0.17 + noise(13, 2, 10) * 0.10)[..., None]
    color = color + (tint((0.20, 0.165, 0.125), ((0.17, 0.225, 0.07), moss)) * (1 + sand * 0.25)[..., None] - color) * joint[..., None]
    # Lo gastado de encima, más claro.
    color *= (1 + 0.20 * smooth(0.72, 0.98, high))[..., None]
    save("adoquin", color, high, 0.030)


def losas():
    who, gap, u, v = courses(6, 5, 21, 0.3)
    bend = noise(22, 3, 60) * 0.0035
    who, gap = (warp(who.astype(float), bend, bend.T) + 0.5).astype(int), warp(gap, bend, bend.T)
    grain = stone_grain(23)
    chip = noise(24, 12, 90) * 0.006
    top = smooth(0.002, 0.013, gap + chip)
    crack = smooth(0.020, 0.0, np.abs(noise(25, 2, 30, 1.4))) * (per(who, 26) > 0.68)
    high = top * (0.80 + per(who, 27, 0, 0.12) + grain * 0.05) - crack * 0.22
    high = np.maximum(high, 0.38 + noise(28, 20, 400) * 0.04)
    joint = 1 - smooth(0.42, 0.62, high)
    tone = per(who, 29)
    color = tint((0.50, 0.47, 0.42), ((0.61, 0.555, 0.47), smooth(0.5, 1, tone)), ((0.385, 0.38, 0.375), smooth(0.4, 0, tone)))
    color *= (1 + grain * 0.13 + noise(30, 2, 12) * 0.12)[..., None]
    moss = smooth(0.0, 0.7, noise(31, 2, 12))
    color += (tint((0.21, 0.18, 0.14), ((0.17, 0.23, 0.08), moss)) - color) * joint[..., None]
    save("losas", color, high, 0.020)


def sillar():
    who, gap, u, v = courses(8, 4, 41, 0.18)
    grain = stone_grain(42)
    chip = smooth(0.2, 1.2, noise(43, 10, 60)) * 0.012
    top = smooth(0.003, 0.016, gap - chip * 0.6)
    chisel = stretched(44, 150, 40, 0.5) * 0.05
    belly = (1 - (2 * u - 1) ** 4) * (1 - (2 * v - 1) ** 4)
    high = top * (0.66 + 0.10 * belly + per(who, 45, 0, 0.16) + grain * 0.085 + chisel)
    high = np.maximum(high, 0.30 + noise(46, 20, 500) * 0.05)
    joint = 1 - smooth(0.34, 0.52, high)
    tone = per(who, 47)
    color = tint((0.56, 0.52, 0.45), ((0.66, 0.60, 0.49), smooth(0.45, 1, tone)), ((0.43, 0.42, 0.41), smooth(0.45, 0, tone)), ((0.58, 0.46, 0.35), per(who, 48) > 0.92))
    color *= (1 + grain * 0.16)[..., None]
    # Churretes de lluvia.
    drip = smooth(0.1, 1.1, stretched(49, 26, 2.2, 0.5) + noise(50, 1, 5) * 0.5)
    color *= (1 - 0.34 * drip)[..., None]
    lichen = smooth(0.62, 0.95, noise(51, 8, 160, 0.9) + noise(52, 2, 6) * 0.35)
    color += (np.array([0.60, 0.58, 0.40]) - color) * (lichen * 0.45 * top)[..., None]
    color += (np.array([0.44, 0.40, 0.33]) * (1 + noise(53, 40, 500) * 0.2)[..., None] - color) * (joint * 0.85)[..., None]
    save("sillar", color, high, 0.026)


def mamposteria():
    who, gap = cells(scattered(9, 15, 0.36, 61), 9, 15 * 0.92, 0.006, 61)
    grain = stone_grain(62)
    top = smooth(-0.02, 0.17, gap + noise(63, 20, 120) * 0.035)
    lean = per(who, 64, -0.6, 0.6) * (X * 9 % 1 - 0.5) + per(who, 65, -0.6, 0.6) * (Y * 15 % 1 - 0.5)
    high = top * (0.62 + per(who, 66, 0, 0.30) + grain * 0.10 + lean * 0.12)
    mortar = 0.30 + noise(67, 10, 400) * 0.06
    joint = 1 - smooth(0.0, 0.10, high - mortar)
    high = np.maximum(high, mortar)
    tone = per(who, 68)
    color = tint((0.47, 0.44, 0.39), ((0.61, 0.54, 0.43), smooth(0.55, 1, tone)), ((0.36, 0.355, 0.35), smooth(0.42, 0, tone)), ((0.50, 0.39, 0.30), per(who, 69) > 0.90))
    color *= (1 + grain * 0.2)[..., None]
    color += (np.array([0.55, 0.50, 0.42]) * (1 + noise(70, 5, 500) * 0.16)[..., None] - color) * joint[..., None]
    color *= (1 - 0.25 * smooth(0.1, 1.1, stretched(71, 20, 3, 0.5)))[..., None]
    save("mamposteria", color, high, 0.032)


def yeso():
    lumps = noise(81, 3, 40, 1.4) * 0.5 + stretched(82, 30, 60, 0.7) * 0.22 + noise(83, 80, 700, 0.5) * 0.12
    crack = smooth(0.012, 0.0, np.abs(noise(84, 2, 26, 1.3))) * smooth(-0.1, 0.5, noise(85, 2, 6))
    # Desconchones que dejan ver el ladrillo.
    hole = smooth(0.80, 0.86, noise(86, 3, 60, 1.35) + noise(87, 30, 200) * 0.05)
    who, gap, u, v = courses(26, 12, 88, 0.05)
    brick = smooth(0.0012, 0.005, gap)
    high = (0.78 + lumps * 0.07 - crack * 0.18) * (1 - hole) + hole * (0.30 + brick * (0.20 + per(who, 89, 0, 0.08)))
    color = tint((0.83, 0.77, 0.66), ((0.73, 0.65, 0.53), smooth(-0.2, 1.0, noise(90, 2, 14))), ((0.88, 0.84, 0.75), smooth(0.2, 1.0, noise(91, 3, 30))))
    color *= (1 + noise(92, 60, 700, 0.5) * 0.05 - 0.28 * smooth(0.2, 1.3, stretched(93, 24, 2.0, 0.5)))[..., None]
    color *= (1 - 0.5 * crack)[..., None]
    red = tint((0.52, 0.29, 0.20), ((0.60, 0.38, 0.26), per(who, 94)), ((0.55, 0.50, 0.43), 1 - brick)) * (1 + noise(95, 40, 500) * 0.2)[..., None]
    color += (red - color) * hole[..., None]
    rim = hole * (1 - hole) * 4
    color *= (1 - 0.3 * rim)[..., None]
    save("yeso", color, high, 0.018)


def _wood(seed, fx):
    """Veta a lo alto de la imagen: (relieve, anillos)."""
    bend = stretched(seed, 5, 2, 0.5) * 0.02 + stretched(seed + 1, 14, 5, 0.5) * 0.004
    rings = np.sin(2 * np.pi * (X + bend) * fx + noise(seed + 2, 2, 8) * 5)
    fiber = stretched(seed + 3, 260, 7, 0.5)
    split = smooth(0.75, 1.15, stretched(seed + 4, 60, 2.6, 0.4))
    return fiber * 0.5 + rings * 0.16 - split * 1.3, split, rings, fiber


def viga():
    high, split, rings, fiber = _wood(101, 9)
    hew = noise(106, 6, 26, 1.0) * 0.30
    color = tint((0.235, 0.158, 0.100), ((0.36, 0.255, 0.165), smooth(-0.6, 1.0, fiber + rings * 0.5)), ((0.33, 0.30, 0.265), smooth(0.1, 1.2, noise(107, 2, 18)) * 0.7))
    color *= (1 - 0.6 * split + 0.16 * noise(108, 3, 40))[..., None]
    save("viga", color, high * 0.5 + hew, 0.012)


def tablas():
    boards = 7
    rng = np.random.default_rng(121)
    wide = 1 + rng.uniform(-0.22, 0.22, boards)
    cut = np.concatenate([[0], np.cumsum(wide) / wide.sum()])
    col = np.clip(np.searchsorted(cut, X[0], "right") - 1, 0, boards - 1)
    who = np.tile(col, (N, 1))
    gap = np.tile(np.minimum(X[0] - cut[col], cut[col + 1] - X[0]), (N, 1))
    high, split, rings, fiber = _wood(122, 16)
    off = rng.random(boards)
    shift = ((np.arange(N)[:, None] + (off[col] * N).astype(int)[None]) % N)
    high, split, rings, fiber = (np.take_along_axis(m, shift, 0) for m in (high, split, rings, fiber))
    edge = smooth(0.0008, 0.007, gap + noise(127, 10, 80) * 0.0012)
    tone = per(who, 128)
    color = tint((0.33, 0.235, 0.155), ((0.46, 0.335, 0.225), smooth(-0.6, 1.0, fiber + rings * 0.5)), ((0.42, 0.385, 0.335), smooth(0.35, 1, tone) * 0.65))
    color *= (0.80 + 0.36 * per(who, 129))[..., None] * (1 - 0.55 * split)[..., None] * (0.35 + 0.65 * edge)[..., None]
    # Dos clavos en cada tabla, arriba y abajo.
    nail = np.zeros((N, N))
    for i in range(boards):
        for y in (0.06, 0.56):
            for side in (0.25, 0.75):
                d = np.hypot(X - (cut[i] + (cut[i + 1] - cut[i]) * side), Y - y - off[i] * 0.02)
                nail = np.maximum(nail, smooth(0.0052, 0.0036, d))
    color += (np.array([0.13, 0.115, 0.11]) - color) * nail[..., None]
    save("tablas", color, edge * (0.6 + per(who, 130, 0, 0.12)) + high * 0.09 * edge + nail * 0.07, 0.022)


def tejas():
    rows, cols = 10, 12
    rng = np.random.default_rng(141)
    best = np.zeros((N, N))
    who = np.zeros((N, N), int)
    along = np.zeros((N, N))
    # Cada fila monta sobre la de abajo: gana la teja que queda más alta.
    for r in range(rows + 2):
        shift = 0.5 * (r % 2)
        c = np.floor(X * cols + shift).astype(int) % cols
        u = (X * cols + shift) % 1.0
        number = (r % rows) * cols + c
        slip = rng.uniform(-0.10, 0.10, rows * cols + cols) if r == 0 else slip
        turn = rng.uniform(-0.09, 0.09, rows * cols + cols) if r == 0 else turn
        # y va hacia abajo: la punta redonda de la teja está en t = 1.
        t = (Y * rows - (r - 1.0) + slip[number] + turn[number] * (u - 0.5)) / 1.75
        tip = 1 - 0.13 * (2 * np.abs(u - 0.5)) ** 2.6
        inside = (t > 0) & (t < tip) & (np.abs(u - 0.5) < 0.485)
        arch = 1 - (2 * (u - 0.5)) ** 2
        h = np.where(inside, 0.22 + 0.52 * t + 0.16 * arch, 0)
        h *= np.where(inside, smooth(0, 0.035, tip - t) * 0.15 + 0.85, 1)
        win = h > best
        best = np.where(win, h, best)
        who = np.where(win, number, who)
        along = np.where(win, t, along)
    grain = stone_grain(142)
    tone = per(who, 143)
    color = tint((0.42, 0.235, 0.170), ((0.55, 0.325, 0.22), smooth(0.55, 1, tone)), ((0.29, 0.20, 0.175), smooth(0.4, 0, tone)), ((0.46, 0.37, 0.29), per(who, 144) > 0.90))
    color *= (1 + grain * 0.2)[..., None]
    moss = smooth(0.35, 0.9, noise(145, 3, 60, 1.1) + (0.75 - along) * 0.5)
    color += (np.array([0.215, 0.245, 0.10]) * (1 + noise(146, 60, 500) * 0.3)[..., None] - color) * (moss * 0.75)[..., None]
    color *= (0.55 + 0.5 * smooth(0.30, 0.62, along))[..., None]
    save("tejas", color, best + grain * 0.02 + moss * 0.02, 0.040)


def corteza():
    bend = stretched(161, 7, 3, 0.5) * 0.022 + noise(162, 6, 40) * 0.006
    x = X + bend
    who, gap = cells(scattered(11, 5, 0.42, 163), 11, 5 * 0.55, 0.0, 163)
    who, gap = (warp(who.astype(float), bend, noise(164, 3, 20) * 0.02) + 0.5).astype(int), warp(gap, bend, noise(164, 3, 20) * 0.02)
    ridge = smooth(-0.03, 0.20, gap + stretched(165, 60, 14, 0.6) * 0.09)
    fiber = stretched(166, 120, 9, 0.6)
    plate = noise(167, 14, 120, 0.9)
    high = ridge * (0.62 + per(who, 168, 0, 0.18) + fiber * 0.10 + plate * 0.09) + stretched(169, 9, 2, 0.5) * 0.08
    deep = 1 - smooth(0.15, 0.55, high)
    color = tint((0.36, 0.305, 0.245), ((0.52, 0.46, 0.375), smooth(0.55, 0.95, high + plate * 0.1)), ((0.115, 0.085, 0.065), deep))
    color *= (1 + fiber * 0.16 + plate * 0.10)[..., None]
    moss = smooth(0.25, 0.9, noise(170, 2, 40, 1.2)) * smooth(0.35, 0.7, high)
    color += (np.array([0.27, 0.31, 0.12]) * (1 + noise(171, 60, 600) * 0.3)[..., None] - color) * (moss * 0.55)[..., None]
    save("corteza", color, high, 0.060)


def roca():
    """Roca sin labrar, con vetas, grietas finas y liquen."""
    broad = noise(191, 2, 14, 1.6)
    veins = np.abs(warp(noise(192, 3, 30, 1.5), noise(193, 2, 12) * 0.05, noise(194, 2, 12) * 0.05))
    crack = 1 - smooth(0.0, 0.035, veins + smooth(-0.2, 0.6, noise(195, 2, 8)) * 0.2)
    chips = noise(196, 8, 60, 1.5)
    high = np.clip(0.62 + broad * 0.16 + chips * 0.16 + stone_grain(197) * 0.05 - crack * 0.35, 0, 1)
    color = tint((0.40, 0.395, 0.375), ((0.47, 0.44, 0.38), smooth(-0.4, 0.8, broad)), ((0.31, 0.32, 0.33), smooth(0.1, 0.9, noise(198, 3, 40)) * 0.7))
    color = color * (0.86 + 0.24 * high + 0.10 * noise(199, 40, 500, 0.6))[..., None] * (1 - 0.45 * crack)[..., None]
    lichen = smooth(0.62, 0.82, noise(200, 8, 90, 1.0)) * smooth(0.0, 0.6, noise(201, 2, 9))
    color = color * (1 - lichen * 0.55)[..., None] + np.array((0.62, 0.62, 0.50)) * (lichen * 0.55)[..., None]
    save("roca", color, high, 0.030)


def hueso():
    """Hueso viejo: fibras a lo largo, grietas finas, poros y manchas de turba."""
    fiber = stretched(211, 150, 6, 0.6)
    crack = smooth(0.85, 1.25, stretched(212, 38, 3, 0.45) + noise(213, 6, 40) * 0.2)
    pores = smooth(0.70, 1.2, noise(214, 70, 260, 0.4)) * smooth(-0.3, 0.7, noise(215, 2, 10))
    broad = noise(216, 2, 16, 1.4)
    high = np.clip(0.66 + broad * 0.12 + fiber * 0.05 - crack * 0.34 - pores * 0.24, 0, 1)
    color = tint((0.60, 0.555, 0.44), ((0.70, 0.665, 0.56), smooth(-0.2, 0.9, broad)), ((0.36, 0.30, 0.19), smooth(0.0, 0.95, noise(217, 2, 26, 1.2)) * 0.75))
    color *= (1 + fiber * 0.07)[..., None] * (1 - 0.62 * crack)[..., None] * (1 - 0.45 * pores)[..., None]
    save("hueso", color, high, 0.026)


def carrizo():
    """Techo de carrizo: cañas a lo largo de la caída, en cuatro capas que montan una sobre otra."""
    rows = 4
    cane = stretched(221, 190, 5, 0.45)
    thick = stretched(222, 60, 4, 0.5)
    ragged = noise(223, 24, 200, 0.7) * 0.028 + stretched(224, 120, 3, 0.5) * 0.02
    t = (Y * rows + ragged * rows) % 1.0
    who = np.floor(Y * rows + ragged * rows).astype(int) % rows
    high = 0.30 + 0.50 * t + cane * 0.10 + thick * 0.07
    high *= 0.35 + 0.65 * smooth(1.0, 0.93, t)
    old = noise(225, 2, 30, 1.2)
    color = tint((0.40, 0.335, 0.215), ((0.52, 0.45, 0.30), smooth(-0.3, 1.1, cane)), ((0.27, 0.245, 0.185), smooth(-0.1, 0.9, old + per(who, 226, -0.2, 0.2))))
    color *= (0.45 + 0.62 * smooth(0.0, 0.45, t))[..., None] * (1 + thick * 0.12)[..., None]
    moss = smooth(0.25, 0.85, noise(227, 3, 60, 1.1) + (t - 0.5) * 0.4)
    color += (np.array([0.175, 0.215, 0.085]) * (1 + noise(228, 60, 500) * 0.3)[..., None] - color) * (moss * 0.7)[..., None]
    save("carrizo", color, high, 0.040)


def barba():
    """Barba de musgo que cuelga de las ramas: una lámina con transparencia."""
    from PIL import ImageDraw, ImageFilter
    rng = np.random.default_rng(231)
    w, h = 1024, 2048
    img = Image.new("RGBA", (w, h), (92, 104, 74, 0))
    draw = ImageDraw.Draw(img)
    for i in range(420):
        x0 = rng.normal(0.5, 0.17)
        if not 0.05 < x0 < 0.95:
            continue
        # Las del medio llegan más abajo.
        long = (1.0 - (abs(x0 - 0.5) * 2) ** 1.6 * 0.75) * rng.uniform(0.35, 0.97)
        phase, wave, side = rng.uniform(0, 6.3), rng.uniform(5, 13), rng.normal(0, 0.05)
        light = rng.uniform(0.5, 1.15) * (0.55 + 0.45 * i / 420)
        tone = np.array([112, 124, 88]) * light
        last = None
        for k in range(70):
            s = k / 69
            p = ((x0 + side * s + 0.012 * np.sin(phase + s * wave) * (0.3 + s)) * w, s * long * h)
            if last is not None:
                draw.line([last, p], fill=tuple(int(c * (1 - 0.25 * s)) for c in tone) + (255,), width=max(2, int(8 * (1 - s))))
                if rng.random() < 0.55:
                    a = rng.uniform(-1.1, 1.1)
                    q = (p[0] + np.sin(a) * 26, p[1] + abs(np.cos(a)) * 30)
                    draw.line([p, q], fill=tuple(int(c * 0.92) for c in tone) + (255,), width=3)
            last = p
    img.filter(ImageFilter.GaussianBlur(0.7)).resize((512, 1024), Image.LANCZOS).save(OUT.parent / "plantas/barba.png")
    print("barba")


def ruido():
    """Manchas grandes y pequeñas en gris, para el musgo, el barro y el hollín de obra.gdshader."""
    img = np.clip(0.5 + noise(181, 1, 400, 1.35) * 0.45, 0, 1)
    Image.fromarray((img * 255).astype(np.uint8), "L").resize((1024, 1024), Image.LANCZOS).save(OUT / "ruido.webp", quality=95)
    print("ruido")


ALL = {f.__name__: f for f in (adoquin, losas, sillar, mamposteria, yeso, viga, tablas, tejas, corteza, ruido, roca, hueso, carrizo, barba)}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(3) as pool:
        for job in [pool.submit(ALL[name]) for name in sys.argv[1:] or ALL]:
            job.result()
