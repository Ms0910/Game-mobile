"""Baja los modelos libres (Poly Haven, CC0, y Three D Scans) y deja sus texturas en assets/textures/libres/, con sus .import.
Uso: python3 art/libres/preparar.py <carpeta de trabajo> [cuáles…]      (hace falta Pillow; la carpeta no va a git)
Después: godot --headless --path . --import   y   godot --headless --path . -s res://art/libres/crear.gd -- <la misma carpeta>"""
import json, os, subprocess, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

# De Poly Haven: hasta qué tamaño de textura (4k, lo que se ve de cerca y en grande).
HAVEN = {
    'gothic_statue': '4k', 'large_iron_gate': '4k', 'large_castle_door': '4k', 'modular_fort_01': '4k', 'rock_face_01': '4k', 'rock_face_02': '4k',
    'namaqualand_cliff_01': '2k', 'dead_tree_trunk_02': '2k', 'tree_stump_01': '2k', 'tree_stump_02': '2k',
    'brass_candleholders': '2k', 'Lantern_01': '2k', 'antique_estoc': '2k', 'kite_shield': '2k', 'ornate_war_hammer': '2k',
    'rusted_spade_01': '2k', 'treasure_chest': '2k', 'vintage_grandfather_clock_01': '2k', 'spinning_wheel_01': '2k', 'painted_wooden_bench': '2k', 'marble_bust_01': '2k',
}
# De Three D Scans, en la versión aligerada de keijiro (https://github.com/keijiro/ThreeDScans).
SCANS = ['DeChalon', 'Penelope', 'Athena', 'Column03', 'Plato', 'EpicMetro']
# Materiales de partes que no se usan, o que no llevan lámina.
SPARE = ['brass_candleholders_01', 'Lantern_01_glass', 'vintage_grandfather_clock_01_glass']
OUT = 'assets/textures/libres/'
MOLD = {'color': 'assets/textures/entorno/roca_color.jpg.import', 'relieve': 'assets/textures/entorno/roca_relieve.jpg.import', 'orm': 'assets/textures/entorno/roca_orm.jpg.import'}


def get(url, path=None):
    data = urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'asset-fetch/1.0'}), timeout=100).read()
    if path:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'wb').write(data)
    return data


def haven(work, name, size):
    path = f'{work}/ph/{name}/{name}.gltf'
    if not os.path.exists(path):
        file = json.loads(get('https://api.polyhaven.com/files/' + name))['gltf'][size]['gltf']
        for part, one in file['include'].items():
            get(one['url'], f'{work}/ph/{name}/{part}')
        get(file['url'], path)
    said = json.load(open(path))
    uri = lambda slot: f"{work}/ph/{name}/" + said['images'][said['textures'][slot['index']]['source']]['uri'] if slot else None
    for look in said['materials']:
        if look['name'] in SPARE:
            continue
        pbr = look.get('pbrMetallicRoughness', {})
        for kind, slot in (('color', pbr.get('baseColorTexture')), ('orm', pbr.get('metallicRoughnessTexture')), ('relieve', look.get('normalTexture'))):
            if slot:
                keep(uri(slot), f"{look['name']}_{kind}", kind, 2048 if 'plaster' in look['name'] or 'trim_1' in look['name'] else int(size[0]) * 1024)


def scan(work, name):
    folder = f'{work}/ThreeDScans/Assets/ThreeDScans/{name}/'
    keep(folder + name + '_normals.png', name.lower() + '_relieve', 'relieve', 2048)
    keep(folder + name + '_occlusion.png', name.lower() + '_orm', 'orm', 2048)


def keep(source, name, kind, most):
    path = f'{OUT}{name}.webp'
    image = Image.open(source)
    image = image.convert('RGBA' if kind == 'color' and image.mode in ('RGBA', 'LA', 'P') else 'RGB')
    if image.width > most:
        image = image.resize((most, most * image.height // image.width), Image.LANCZOS)
    image.save(path, quality=88, method=4)
    if not os.path.exists(path + '.import'):
        params = open(MOLD[kind]).read().split('[params]')[1]
        open(path + '.import', 'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://{path}"\n\n[params]' + params)
    print(path, image.size, os.path.getsize(path) // 1024, 'KB', flush=True)


if __name__ == '__main__':
    work, only = sys.argv[1], sys.argv[2:]
    os.makedirs(OUT, exist_ok=True)
    if not os.path.exists(work + '/ThreeDScans'):
        subprocess.run(['git', 'clone', '-q', '--depth', '1', 'https://github.com/keijiro/ThreeDScans', work + '/ThreeDScans'], check=True)
    with ThreadPoolExecutor(4) as pool:
        jobs = [pool.submit(haven, work, n, s) for n, s in HAVEN.items() if not only or n in only] + [pool.submit(scan, work, n) for n in SCANS if not only or n in only]
        for job in jobs:
            job.result()
