"""
render_animations.py — Vista previa de las animaciones de Amanita (V2), renderizada en Blender.

Abre RM_CHR_001_Amanita_V2.blend (creado por create_amanita.py), renderiza con Cycles cada
clip (Idle, Walk, Carry, Harvest, Deliver, Celebrate) desde la cámara de presentación y
compone:

    amanita_v2_animaciones.png    Hoja de contactos: una fila por clip, 6 instantes por fila
    amanita_v2_animaciones.gif    Todos los clips seguidos (los bucles se repiten), 15 fps

Uso (Pillow hace falta para componer la hoja y el GIF):
    python render_animations.py [--blend RUTA] [--out CARPETA] [--samples N] [--size PX] [--step N]
    blender --background --python render_animations.py -- [opciones]
"""

import argparse
import math
import os
import sys
import shutil
import tempfile

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import amanita_anim  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_SHEET = "amanita_v2_animaciones.png"
OUT_GIF = "amanita_v2_animaciones.gif"
LABELS = {
    "Idle": "Reposo (Idle) · bucle",
    "Walk": "Caminar (Walk) · bucle",
    "Carry": "Transportar (Carry) · bucle",
    "Harvest": "Cosechar (Harvest) · una vez",
    "Deliver": "Entregar (Deliver) · una vez",
    "Celebrate": "Celebrar (Celebrate) · una vez",
}
LOOP_REPEATS = {"Idle": 1, "Walk": 3, "Carry": 3}
SHEET_COLS = 6


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    parser = argparse.ArgumentParser(description="Renderiza las animaciones de Amanita.")
    parser.add_argument("--blend", default=os.path.join(HERE, "RM_CHR_001_Amanita_V2.blend"))
    parser.add_argument("--out", default=HERE)
    parser.add_argument("--samples", type=int, default=16)
    parser.add_argument("--size", type=int, default=400)
    parser.add_argument("--step", type=int, default=2, help="renderiza 1 de cada N fotogramas")
    return parser.parse_args(argv)


def setup_camera(scene):
    """Cámara 3/4 como CAM_Preview_3Q pero algo más abierta, para que quepa el salto."""
    cam_data = bpy.data.cameras.new("CAM_Anim_Preview")
    cam_data.lens = 80
    cam = bpy.data.objects.new("CAM_Anim_Preview", cam_data)
    scene.collection.objects.link(cam)
    az, el = math.radians(32), math.radians(12)
    direction = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    target = Vector((0.0, 0.0, 0.58))
    cam.location = target + direction * 3.4
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def frames_to_render(name, step):
    frames, loop = next((f, l) for n, f, l, _ in amanita_anim.CLIPS if n == name)
    last = frames - 1 if loop else frames  # en un bucle el último fotograma repite el primero
    return list(range(0, last + 1, step)), loop


def main():
    args = parse_args()
    bpy.ops.wm.open_mainfile(filepath=args.blend)
    scene = bpy.data.scenes["RM_CHR_001_Amanita"]
    rig = bpy.data.objects["RIG_Amanita"]
    setup_camera(scene)
    scene.render.resolution_x = scene.render.resolution_y = args.size
    scene.render.resolution_percentage = 100
    scene.cycles.samples = args.samples
    scene.render.image_settings.file_format = "PNG"

    tmp = tempfile.mkdtemp(prefix="amanita_anim_")
    rendered = {}
    for name, _, _, _ in amanita_anim.CLIPS:
        rig.animation_data.action = bpy.data.actions[name]
        frames, loop = frames_to_render(name, args.step)
        paths = []
        for f in frames:
            scene.frame_set(f)
            scene.render.filepath = os.path.join(tmp, "%s_%03d.png" % (name, f))
            bpy.ops.render.render(write_still=True, scene=scene.name)
            paths.append(scene.render.filepath)
        rendered[name] = (frames, loop, paths)
        print("Renderizado %-10s %d fotogramas" % (name, len(paths)))
    rig.animation_data.action = bpy.data.actions["Idle"]

    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError:
        print("Sin Pillow: los fotogramas quedan en", tmp)
        return

    def font(size):
        for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                     "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"):
            if os.path.exists(path):
                return ImageFont.truetype(path, size)
        return ImageFont.load_default()

    size = args.size
    label_font = font(max(12, size // 18))

    # Hoja de contactos.
    names = [c[0] for c in amanita_anim.CLIPS]
    pad, title_h = 8, 70
    label_w = int(max(label_font.getlength(LABELS[n]) for n in names)) + 4 * pad
    sheet = Image.new("RGB", (label_w + SHEET_COLS * (size + pad) + pad,
                              title_h + len(names) * (size + pad) + pad), (34, 27, 54))
    draw = ImageDraw.Draw(sheet)
    draw.text((pad * 2, 18), "RM_CHR_001 · Amanita V2 — Animaciones (30 fps)", fill=(245, 236, 220),
              font=font(max(16, size // 12)))
    for r, name in enumerate(names):
        frames, loop, paths = rendered[name]
        y = title_h + r * (size + pad)
        total = next(f for n, f, _, _ in amanita_anim.CLIPS if n == name)
        draw.text((pad * 2, y + size // 2 - 30), LABELS[name], fill=(245, 236, 220), font=label_font)
        draw.text((pad * 2, y + size // 2 + 2), "%d fotogramas · %.2f s" % (total, total / 30.0),
                  fill=(190, 180, 210), font=label_font)
        for c in range(SHEET_COLS):
            i = round(c * (len(paths) - 1) / (SHEET_COLS - 1)) if not loop else \
                round(c * len(paths) / SHEET_COLS) % len(paths)
            img = Image.open(paths[i]).convert("RGB")
            sheet.paste(img, (label_w + pad + c * (size + pad), y))
            draw.text((label_w + pad + c * (size + pad) + 8, y + size - 26), "f %d" % frames[i],
                      fill=(235, 230, 245), font=font(max(11, size // 26)))
    sheet_path = os.path.join(args.out, OUT_SHEET)
    sheet.save(sheet_path)
    print("Hoja:", sheet_path)

    # GIF: todos los clips seguidos, con su nombre.
    gif_frames = []
    for name in names:
        frames, loop, paths = rendered[name]
        sequence = paths * LOOP_REPEATS.get(name, 1)
        if not loop:
            sequence = sequence + [paths[-1]] * 4  # pausa al final de los clips de una vez
        for path in sequence:
            img = Image.open(path).convert("RGB")
            d = ImageDraw.Draw(img)
            d.rounded_rectangle((8, 8, 8 + int(size * 0.7), 8 + size // 12), radius=8, fill=(34, 27, 54))
            d.text((16, 11), LABELS[name], fill=(245, 236, 220), font=font(max(11, size // 22)))
            gif_frames.append(img.quantize(colors=200, method=Image.Quantize.MEDIANCUT))
    gif_path = os.path.join(args.out, OUT_GIF)
    gif_frames[0].save(gif_path, save_all=True, append_images=gif_frames[1:], loop=0,
                       duration=int(1000 * args.step / amanita_anim.FPS), optimize=True)
    print("GIF:", gif_path, len(gif_frames), "fotogramas")
    shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
