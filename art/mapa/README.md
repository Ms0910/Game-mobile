# El mapa

De dónde sale el terreno. Las zonas (nombre, nivel, límites y luz) están en `ZONES`, en `scripts/game_data.gd`.

1. **Relieve.** `godot --headless --path . -s res://art/mapa/crear_mapa.gd -- plano.png` calcula alturas, caminos, cuánto hay de cada zona (`reparto.res`) y la orilla
   del río (`rio.res`), y las deja en `assets/mapa/`. Tarda unos 15 segundos. Lo de después de `--` es opcional: guarda el plano visto desde arriba, con el norte arriba.
   Hay que volver a pasarlo si cambian `PLACES`, `CAMPFIRES`, `CLEARING`, el sitio del rival, los caminos
   (`BENDS`, `GATE`, `BORDER` y `END`, en `scripts/world/terrain.gd`) o el río (`WATERS` y `BRIDGE`, en `scripts/world/river.gd`). De `PLACES`, los que llevan `trail` tienen senda. Lo ondulado de cada zona son `BASE` y `HILLS`; las sierras, `RIDGE`; el hueco por el que pasa cada
   camino, `PASS`; las lagunas de la ciénaga, `POOLS`, y el terraplén que las cruza, `DIKE`. La ciudad es llana y está a altura 0.

   Los cuatro brazos salen del centro (`Terrain.CENTER`): 1 al norte, 2 al oeste, 3 al este y 4 al sur, y se mide en ellos por la distancia al
   centro y lo que se está a la derecha de quien sale (`Terrain.road`, `to_arm` y `from_arm`).
2. **Texturas del suelo.** `crear_suelo.gd` apila siete en dos tiras, que Godot importa como `Texture2DArray` (7 cortes en
   vertical, mipmaps y compresión VRAM). Son de [Poly Haven](https://polyhaven.com/textures), CC0, en JPG de 1K (`diff` y
   `nor_gl`), en este orden: 0 `leafy_grass`, 1 `forest_leaves_03`, 2 `mud_forest`, 3 `dry_decay_leaves`,
   4 `burned_ground_01` (una por zona), 5 `rock_face_03` (paredes, y también las rocas sueltas) y 6 `stony_dirt_path`
   (camino). El tono de cada una se ajusta en `TINT`, en `assets/shaders/suelo.gdshader`.
3. **Láminas de las plantas.** `node hojas.mjs <salida>`, desde una carpeta con `pngjs`, dibuja la rama de pino, las hojas y una
   mata de hierba. La hierba del mapa ya no la usa: son briznas de verdad (`scripts/world/grass.gd` y `assets/shaders/hierba.gdshader`). Van a `assets/textures/plantas/`.
4. **Plantas, rocas y tumbas.** `godot --headless --path . -s res://art/mapa/crear_plantas.gd` las construye y las deja en
   `assets/models/plantas/`; los faroles, velas, setas y braseros, en `assets/models/luces/`, y la mariposa y los pájaros, en
   `assets/models/fauna/`. Los árboles secos son de Meshy: `art/meshy/README.md`.

Qué sale en cada zona y lo junto que va lo dice `PLAN`, en `scripts/world/planting.gd`; se reparten al abrir el mundo, siempre igual.
Nada va por igual: un ruido decide dónde hay arboleda y dónde claro, otro de qué especie es, y lo pequeño se coloca alrededor de lo
grande.

**Luces.** Hay cientos y casi ninguna es de verdad: al abrir el mundo, `Scenery` pinta su luz (y la sombra al pie de árboles y rocas)
en una imagen de un punto por metro que usan el suelo y la hierba, y cada una lleva su resplandor. `Lamps` solo enciende de verdad
las más cercanas al jugador (cuántas, según la calidad), para los personajes y los árboles.

**Aire.** Las partículas, mariposas, aves lejanas y burbujas las mueven los shaders (`aire`, `vuelo`, `burbuja`) alrededor de la cámara:
no cuestan nada al procesador y se añaden con una línea en las listas de `Air`.
