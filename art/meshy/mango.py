"""Afina el mango de la espada para que los dedos puedan rodearlo: Meshy lo hizo de 6 cm y una mano cierra en 3,5.
    python3 art/meshy/mango.py assets/models/equipo/espada.glb
Solo cambia el ancho entre el pomo y la guarda (y sus normales); lo demás del .glb queda igual. Se puede repetir: lleva
el mango a la medida de SIZE, no lo encoge cada vez. Luego hay que importar (--import)."""
import json
import struct
import sys

import numpy as np

# Medio ancho y medio grueso del mango (m), entre qué alturas está y lo que tarda en pasar a la guarda y al pomo.
SIZE = np.array([0.0185, 0.0155])
FROM, TO, BLEND = -0.145, 0.130, 0.020


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


path = sys.argv[1]
data = bytearray(open(path, "rb").read())
head = struct.unpack("<I", data[12:16])[0]
doc = json.loads(data[20:20 + head])
start = 20 + head + 8


def view(name):
    acc = doc["accessors"][doc["meshes"][0]["primitives"][0]["attributes"][name]]
    at = start + doc["bufferViews"][acc["bufferView"]].get("byteOffset", 0) + acc.get("byteOffset", 0)
    return np.frombuffer(data, "<f4", acc["count"] * 3, at).reshape(-1, 3), acc


points, acc = view("POSITION")
normals, _ = view("NORMAL")
y = points[:, 1]
inside = smooth(FROM - BLEND, FROM, y) * (1 - smooth(TO, TO + BLEND * 0.5, y))
# La medida de ahora, a cada altura: el mango del modelo se va estrechando hacia el pomo.
levels = np.linspace(FROM, TO, 12)
for axis, size in ((0, SIZE[0]), (2, SIZE[1])):
    now = [np.abs(points[np.abs(y - l) < 0.014, axis]).max() for l in levels]
    scale = 1 + (size / np.interp(y, levels, now) - 1) * inside
    points[:, axis] *= scale
    normals[:, axis] /= scale
normals /= np.linalg.norm(normals, axis=1, keepdims=True)
acc["min"], acc["max"] = [float(v) for v in points.min(0)], [float(v) for v in points.max(0)]
text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
rest = bytes(data[20 + head:])
open(path, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + len(rest)) + struct.pack("<I4s", len(text), b"JSON") + text + rest)
print("mango:", 2 * np.abs(points[np.abs(y) < 0.05]).max(0)[[0, 2]])
