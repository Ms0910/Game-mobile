# Modelos libres

Casi todo lo del Bosque de los Muertos viene de colecciones gratuitas; aquí no se modela nada, solo se junta y se pone a su tamaño.

1. `python3 art/libres/preparar.py <carpeta>` baja los modelos y deja sus texturas en `assets/textures/libres/` (4K lo grande, 2K lo demás).
2. `godot --headless --path . --import`
3. `godot --headless --path . -s res://art/libres/crear.gd -- <carpeta> [cuáles, con comas]` monta las piezas (`PIECES`: qué partes, dónde,
   con qué se choca y qué alumbra) y las guarda en `assets/models/ciudad/`, con sus versiones de lejos.
4. `godot --headless --path . -s res://art/libres/crear_animas.gd` saca las ánimas de los personajes del juego, ya vestidos y parados en una postura.

Dónde va cada pieza: `_dead` y `_tomb` en `scripts/world/landmarks.gd`; las espadas, `_plant_swords` en `scripts/world/planting.gd`.

## De dónde son

**Poly Haven** (https://polyhaven.com), licencia **CC0**. Cada uno está en `https://polyhaven.com/a/<nombre>`: `gothic_statue`, `large_iron_gate`,
`large_castle_door`, `modular_fort_01`, `rock_face_01`, `rock_face_02`, `namaqualand_cliff_01`, `dead_tree_trunk_02`, `tree_stump_01`, `tree_stump_02`,
`brass_candleholders`, `Lantern_01`, `antique_estoc`, `kite_shield`, `ornate_war_hammer`,
`rusted_spade_01`, `treasure_chest`, `vintage_grandfather_clock_01`, `spinning_wheel_01`, `painted_wooden_bench` y `marble_bust_01`.

**Three D Scans** (https://threedscans.com), de Oliver Laric: esculturas de museo escaneadas, publicadas **sin restricciones de derechos**. Se usan las
versiones aligeradas de https://github.com/keijiro/ThreeDScans.

| Pieza | Escultura |
|---|---|
| `transi` | `DeChalon`: el transi de René de Chalon, que alza su corazón |
| `doliente` | `Penelope` |
| `guardiana` | `Athena` |
| `pilastra` | `Column03` |
| `busto_1`, `busto_2` | `Plato`, `EpicMetro` |

Vienen sin color: la piedra, el musgo y los churretes los pone `assets/shaders/escultura.gdshader`.
