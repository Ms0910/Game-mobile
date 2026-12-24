"""Lo que comparten los guiones que tratan un modelo de Meshy como una nube de puntos: leer el .glb sin pasar por Blender (los hay
de ocho millones de triángulos), sacarle el color a cada punto y escribir un trozo como otro .glb."""
import json
import os
import struct
import tempfile
import numpy as np
import bpy

TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


class Cloud:
    def __init__(self, path):
        with open(path, "rb") as f:
            f.read(12)
            size, _ = struct.unpack("<II", f.read(8))
            self.head = json.loads(f.read(size))
            f.read(8)
            self.data = f.read()
        prim = self.head["meshes"][0]["primitives"][0]
        self.at = self._read(prim["attributes"]["POSITION"])
        self.uv = self._read(prim["attributes"]["TEXCOORD_0"])
        self.tri = self._read(prim["indices"]).reshape(-1, 3).astype(np.int64)
        mat = self.head["materials"][0]
        self.image = self._image(mat["pbrMetallicRoughness"]["baseColorTexture"]["index"])

    def _read(self, i):
        a = self.head["accessors"][i]
        v = self.head["bufferViews"][a["bufferView"]]
        kind, wide = TYPES[a["componentType"]], WIDTH[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = v.get("byteStride", 0)
        item = np.dtype(kind).itemsize * wide
        if step and step != item:
            raw = np.frombuffer(self.data, np.uint8, step * a["count"], start).reshape(-1, step)[:, :item]
            return np.frombuffer(raw.tobytes(), kind).reshape(-1, wide)
        out = np.frombuffer(self.data, kind, a["count"] * wide, start)
        return out.reshape(-1, wide) if wide > 1 else out

    def _image(self, texture):
        i = self.head["images"][self.head["textures"][texture]["source"]]
        v = self.head["bufferViews"][i["bufferView"]]
        start = v.get("byteOffset", 0)
        path = os.path.join(tempfile.mkdtemp(), "t.jpg" if "jpeg" in i["mimeType"] else "t.png")
        with open(path, "wb") as f:
            f.write(self.data[start:start + v["byteLength"]])
        im = bpy.data.images.load(path)
        w, h = im.size
        px = np.empty(w * h * 4, np.float32)
        im.pixels.foreach_get(px)
        os.remove(path)
        # De arriba abajo, como los UV de glTF.
        return (px.reshape(h, w, 4)[::-1, :, :3] * 255).astype(np.uint8)

    def color(self, uv):
        h, w = self.image.shape[:2]
        x = np.clip((uv[:, 0] % 1.0 * w).astype(int), 0, w - 1)
        y = np.clip((uv[:, 1] % 1.0 * h).astype(int), 0, h - 1)
        return self.image[y, x]

    def samples(self, each=1, seed=1):
        """Puntos repartidos por los triángulos: dónde, color y de qué triángulo."""
        rng = np.random.default_rng(seed)
        at, tone, who = [], [], []
        for k in range(each):
            w = rng.random((len(self.tri), 3), np.float32) + (0.0 if k else 0.5)
            w /= w.sum(1, keepdims=True)
            at.append(np.einsum("ijk,ij->ik", self.at[self.tri], w).astype(np.float32))
            tone.append(self.color(np.einsum("ijk,ij->ik", self.uv[self.tri], w)))
            who.append(np.arange(len(self.tri)))
        return np.concatenate(at), np.concatenate(tone), np.concatenate(who)

    def write(self, faces, path):
        """Solo esos triángulos, con las texturas del original."""
        used, tri = np.unique(self.tri[faces], return_inverse=True)
        parts = [self.at[used].astype(np.float32).tobytes(), self.uv[used].astype(np.float32).tobytes(), tri.astype(np.uint32).tobytes()]
        views, blob = [], b""
        def add(raw):
            nonlocal blob
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw)})
            blob += raw + b"\0" * (-len(raw) % 4)
            return len(views) - 1
        for p in parts:
            add(p)
        images = []
        for i in self.head["images"]:
            v = self.head["bufferViews"][i["bufferView"]]
            s = v.get("byteOffset", 0)
            images.append({"mimeType": i["mimeType"], "bufferView": add(self.data[s:s + v["byteLength"]])})
        a = self.at[used]
        head = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
            "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "indices": 2, "material": 0}]}],
            "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(used), "type": "VEC3", "min": a.min(0).tolist(), "max": a.max(0).tolist()},
                {"bufferView": 1, "componentType": 5126, "count": len(used), "type": "VEC2"},
                {"bufferView": 2, "componentType": 5125, "count": tri.size, "type": "SCALAR"}],
            "materials": self.head["materials"][:1], "textures": self.head["textures"], "samplers": self.head.get("samplers", []), "images": images,
            "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
        if not head["samplers"]:
            del head["samplers"]
        text = json.dumps(head).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


def save_image(px, path):
    """px: alto x ancho x 3 o 4, de arriba abajo, 0 a 255."""
    h, w, n = px.shape
    full = np.ones((h, w, 4), np.float32)
    full[..., :n] = px[::-1].astype(np.float32) / 255.0
    im = bpy.data.images.new("salida", w, h, alpha=n == 4)
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(full.ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save(filepath=path)
    bpy.data.images.remove(im)


def look(at, tone, side, size=600):
    """Foto de frente (side 0), de lado (1) o desde arriba (2), para mirar qué hay."""
    x, y, z = [(at[:, 0], -at[:, 1], at[:, 2]), (at[:, 2], -at[:, 1], -at[:, 0]), (at[:, 0], at[:, 2], at[:, 1])][side]
    i = np.clip(((y + 1) * 0.5 * size).astype(int), 0, size - 1) * size + np.clip(((x + 1) * 0.5 * size).astype(int), 0, size - 1)
    out = np.full((size * size, 3), 40, np.uint8)
    order = np.argsort(z, kind="stable")
    out[i[order]] = tone[order]
    return out.reshape(size, size, 3)
