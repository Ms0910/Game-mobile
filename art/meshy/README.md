# Peinados y barbas hechos con Meshy

Peinados macizos para los adultos. Hombre: `degradado`, `texturizado`, `bohemio`, `guerrero`, `vikingo`,
`mohicano`, `corto`, `ondulado`, `afro` y `cresta`. Mujer: `cascada`, `lisa`, `paje`, `amazona`, `trenza_lateral` y `corona`. Barbas:
`bigote`, `perilla`, `corta`, `completa`, `larga` y `mago`. Cada modelo, 39 créditos: 9 de la imagen y 30 del
modelo con textura; un peinado y una barba caben en el mismo (`…corto-bigote…`).

1. `vistas.gd` saca cuatro vistas grises de la cabeza (frente, izquierda, espalda y derecha) y su `.obj`:
   `godot --path . -s art/meshy/vistas.gd -- <carpeta> <hombre|mujer|mujer_grande> <ancho> <dy>`
   (hombre: 0.42 y -0.01; pelo largo de mujer: 0.66 y -0.12). Escribe la altura del ojo.
2. Meshy, `image-to-image` (`nano-banana-pro`): la misma lámina con el peinado puesto en naranja vivo y el
   maniquí en gris. El color es lo que luego separa el pelo del cuerpo. La barba, en azul cobalto.
3. Se recorta en cuatro y va a `multi-image-to-3d`, con textura y PBR.
4. `ajustar.py` (Blender) coloca el busto sobre el cuerpo, deja solo el pelo, lo aligera, lo separa de la
   ropa y hace la versión del cuerpo grande. El color queda en gris, para teñirlo. Dos ajustes por variable
   de entorno: `UMBRAL=0.32` si la imagen tiñó también lo rapado (`vikingo`; `cresta`, 0.45) y `OREJA=1` si junto a la
   oreja queda una cuña negra (`lisa`). Para sacar la barba, `PIEZA=barba`; con `LADO=0.05`, sin las patillas
   (`perilla`), y con `CALVO=1` si es larga y va sola en un busto calvo (se coloca por el cráneo).
5. Las texturas van a `assets/textures/pelo/meshy/` (con mipmaps, y el relieve como mapa de normales) y
   `art/adulto/pelo_meshy.gd` guarda el `.res` (con `barba` al final, si es una barba; sus texturas, `hombre_barba_*`). Lo que se apoya en la túnica se mueve con ella. Las coletas
   y trenzas que cuelgan sueltas van en `TAILS`: dónde empiezan a caer y la línea que las separa de la cabeza.
6. Se apunta en `HAIRS` y `HAIRS_BY_BODY` (`scripts/world/hero_model.gd`). El material es
   `assets/shaders/pelo_macizo.gdshader`. Si deja ver el cuero cabelludo, también en `SHAVED`
   (`pelo_meshy.gd`).

`modelo.glb` no está en git (unos 70 MB cada uno): se vuelve a bajar con el id de `metadata.json`.

# Cuerpo y cara hechos con Meshy

La mujer y el hombre, cada uno en normal y grande. La malla sigue siendo la del juego, con sus huesos, sus
gestos y sus estilos de cara: solo se le da la forma y la piel del modelo de Meshy.

1. `vistas_cuerpo.gd` saca las láminas en gris del cuerpo base: `… -- datos=<makehuman/data>/ <carpeta> <hombre|mujer>
   <cuerpo|busto>`. Con `malla` vuelca la malla para el paso 4.
2. Meshy, `image-to-image` (`nano-banana-pro`, 9 créditos cada una): las mismas láminas, acabadas. El cuerpo
   lleva el traje de baño granate y dorado (`…mujer-cuerpo-elfa…`); la cara sale de `…mujer-busto…`.
   El hombre, `…hombre-cuerpo…` (bóxer a juego) y `…hombre-busto…`. La primera petición del
   cuerpo la rechazó la política de contenido de Meshy; salió con una descripción más sencilla.
3. `multi-image-to-3d` con textura y PBR (30 cada uno): tres vistas del cuerpo y cuatro del busto.
4. `calcar.py` (Blender) coloca los dos modelos sobre la malla, la lleva hasta su superficie y pasa el color y
   el relieve a su UV. Deja un `.target` (a `art/adulto/formas/`) y dos texturas (a
   `assets/textures/piel/`). El alfa del color es la tela, que no se tiñe con el tono de piel.
   Las manos no se calcan (las de Meshy están en otra postura y arrugaban la unión de los dedos): son las de
   MakeHuman, y el antebrazo se afina hasta la muñeca. `mend()` repara la tela del bóxer entre los muslos.
5. `crear_adulto.gd` (`solo=mujer marca`, `solo=mujer_grande`, `solo=hombre marca` y `solo=hombre_grande`) construye los cuerpos (`TRACED`).
6. Si cambia la cabeza o los hombros, los peinados de Meshy se vuelven a ajustar desde su paso 1.

# Armadura y armas de iniciado hechas con Meshy

La armadura (una por complexión), el espadón, el arco y la varita. Los modelos originales están en
`2026…_hombre-armadura_…`, `…_mujer-armadura_…` y `…_armas_…`. Costaron 177 créditos en total.

1. **Lámina.** `vistas_ropa.gd` fotografía el cuerpo como maniquí verde y vuelca su malla, sus pesos y sus
   huesos: `godot --path . -s res://art/meshy/vistas_ropa.gd -- <carpeta> <hombre|mujer>`. Con esa lámina se
   pide a Meshy la misma vista con la armadura puesta, y de la imagen, el modelo 3D (multi-image-to-3d).
2. **Vestir.** `blender -b --factory-startup -P art/meshy/vestir.py -- <modelo.glb> <carpeta> <hombre|mujer> <salida>`
   coloca la armadura por lo verde, lo quita, la ciñe a los dos cuerpos (normal y grande), copia los pesos de la
   piel y saca las texturas y la máscara de la piel que queda tapada (`_tapa`).
3. **Al juego.** Se copian las texturas a `assets/textures/equipo/armadura_<sexo>_*.png`, se importan (color, orm y
   relieve con mipmaps y compresión VRAM; tapa, sin ellas) y
   `godot --headless --path . -s res://art/adulto/ropa_meshy.gd -- <salida> <hombre|mujer> armadura` deja los
   `assets/models/equipo/armadura_*.res`.
4. **Armas.** `blender -b --factory-startup -P art/meshy/armas.py -- <modelo.glb> <espada|arco|varita> <salida.glb>`
   las aligera y pone el origen en la empuñadura. Dónde se llevan lo dice `AdultModel.CARRY`.
   A la espada, además, `python3 art/meshy/mango.py assets/models/equipo/espada.glb` le afina el mango (de 6 a 3,7 cm),
   para que los dedos lo rodeen.

Los `.glb` originales tampoco están en git. Tareas de Meshy para volver a bajarlos (multi-image-to-3d o
image-to-3d): espada `01a2a0d5-caab-74ff-a35d-9d2df22efb07`, arco `01a2a0d5-deca-7438-b114-64be83732c16`, varita
`01a2a0d5-f10b-70a3-80ba-7152aad7458a`, armadura de hombre `01a2a0d5-cc90-75cb-857a-a6cb2d42e42e` y de mujer
`01a2a0d6-6e7f-7131-a442-84316e4f59de`.

# Árbol seco hecho con Meshy

El de las zonas oscuras del mapa (`KINDS` en `scripts/world/scenery.gd`). Costó 30 créditos: solo el modelo, porque la lámina se hizo aquí.

1. **Lámina.** `boceto.gd` y `boceto.gdshader` (en la carpeta `…_arbol-seco_…`) construyen el árbol por código
   en un proyecto de Godot aparte: `-- seed=42 envio` saca las cuatro vistas (`vista_arbol.png`). Con otra
   semilla sale otro árbol.
2. **Meshy.** `multi-image-to-3d` con las cuatro vistas, textura y PBR. Tarea `01a2a450-0310-7400-b881-0565a715dfb6`.
3. **Aligerar.** `node art/meshy/aligerar.mjs <modelo.glb> <salida>`, desde una carpeta con los paquetes que
   pide el script: de un millón de triángulos a 14.000 (4.500 y 1.500 de lejos). Quita las ramas sueltas, pasa
   los surcos a la textura de relieve y oscurece la corteza (`want`).
4. **Al juego.** Se copian `color.png` y `relieve.png` a `assets/textures/arboles/arbol_seco_*.png`, se importan (mipmaps
   y compresión VRAM) y `godot --headless --path . -s res://art/meshy/crear_arbol.gd -- <salida>/malla.json arbol_seco 9`
   deja `assets/models/arboles/arbol_seco.res`.
5. **Variantes, sin gastar créditos.** `node art/meshy/corteza.mjs <modelo.glb> <salida>` desenrolla la corteza del
   tronco y la hace repetible (`corteza_color.png` y `corteza_relieve.png`, a `assets/textures/arboles/`). Con ella,
   `godot --headless --path . -s res://art/meshy/variantes.gd` construye los árboles de `TREES`: `arbol_seco_alto`,
   `arbol_seco_inclinado` y `arbol_seco_roto`. Para otro, se copia una entrada, se cambian la semilla y las medidas, y se apunta
   en `KINDS`, de `scripts/world/scenery.gd`, y en `PLAN`, de `scripts/world/planting.gd`, que dice cuántos salen en cada zona.

# Esqueleto arquero, de la comunidad de Meshy

El arquero de hueso del Bosque de los Muertos. No costó créditos: es una publicación de otra persona (Gadus) con licencia **CC0**, así que
se puede usar y cambiar sin condiciones. Se baja a mano, con la sesión iniciada, en formato glb, de
<https://www.meshy.ai/es/posts/01a10d2a-c1c4-775f-ab1d-0f084af7a8a4> (el CLI no sabe bajar modelos de la comunidad), y se guarda como
`20261224_esqueleto-arquero/modelo.glb` (101 MB, no está en git).

1. **Huesos.** `godot --headless --path . -s res://art/adulto/esqueleto_meshy.gd -- huesos <huesos.txt>`, y la lámina de `hombre` con
   `vistas_ropa.gd`, que saca los pesos del cuerpo.
2. **Cortar y enganchar.** `blender -b --factory-startup -P art/meshy/esqueleto.py -- <modelo.glb> <carpeta de vistas_ropa> <huesos.txt>
   <salida>` lo aligera (de 2,4 millones de triángulos a 59.000), le separa el arco, quita la cuerda y la flecha, y reparte los pesos. La
   malla se queda en la postura en la que venía: el paso de ahí al reposo de cada hueso va en la Skin. Las medidas (articulaciones, por
   dónde va el arco…) están arriba del archivo y son de este modelo; para otro hay que volver a tomarlas.
3. **Relieve.** `blender -b --factory-startup -P art/meshy/hornear.py -- <alto.blend> <bajo.blend> <relieve.png>` pasa a la textura el
   detalle que se pierde al aligerarlo.
4. **Al juego.** Las texturas van a `assets/textures/enemigos/esqueleto_*.png` (color, orm, luz y relieve; se importan como las de la
   armadura) y `godot --headless --path . -s res://art/adulto/esqueleto_meshy.gd -- <salida>` deja `assets/models/enemigos/`.
   Lo pone `AdultModel.become("esqueleto")`.

De la comunidad conviene elegir modelos en postura de T o de A y sin nada en las manos: se ahorra el paso 2 casi entero. Y mirar la
licencia de cada uno, que sale debajo del modelo.

# Entorno, de la comunidad de Meshy

Trece modelos de otras personas, todos **CC0**, bajados a mano en glb sin gastar créditos. Cada uno se guarda como
`20261224_<nombre>/modelo.glb` (no están en git).

| Nombre | Publicación (`https://www.meshy.ai/posts/…`) | De | En el juego | Medidas |
|---|---|---|---|---|
| hoguera | [019dd585-7114-7420-8944-ca7cefa6508f](https://www.meshy.ai/posts/019dd585-7114-7420-8944-ca7cefa6508f) | JJPSTUDIO | Las piedras y las brasas de las hogueras | `hoguera 0 1024` |
| farola | [lamppost-01a19f7e-7238-77c4-a0d1-8f0241119355](https://www.meshy.ai/posts/lamppost-01a19f7e-7238-77c4-a0d1-8f0241119355) | klaf | Los faroles del camino | `farola 5000 2048` |
| roca | [rock-01a20f07-dfce-7464-b577-9895d1ddd9b6](https://www.meshy.ai/posts/rock-01a20f07-dfce-7464-b577-9895d1ddd9b6) | ctclark49 | Las rocas | `roca 6000 2048` |
| setas | [019cb013-9606-7475-b489-6156e8065f5f](https://www.meshy.ai/posts/019cb013-9606-7475-b489-6156e8065f5f) | verenysleben | Las setas que brillan | `setas 6000 2048 0.012` |
| puente | [stone-bridge-01a0acbe-bb78-7506-a7fc-2bddb29dc678](https://www.meshy.ai/posts/stone-bridge-01a0acbe-bb78-7506-a7fc-2bddb29dc678) | chadbarrett42 | El puente del río (dos veces, espalda con espalda) | `puente 14000 2048` |
| arbol-viejo | [gnarled-ancient-tree-asset-01a17ed0-3275-7409-87eb-f156e566ad97](https://www.meshy.ai/posts/gnarled-ancient-tree-asset-01a17ed0-3275-7409-87eb-f156e566ad97) | lzandona | Árbol seco grande | `arbol-viejo 16000 2048` |
| abeto | [01a074ba-c9c1-720e-a6af-59137924ec81](https://www.meshy.ai/posts/01a074ba-c9c1-720e-a6af-59137924ec81) | ae86kuwno | Pino | láminas; tronco 1600 |
| pino-alto | [kiefer-01a1eab1-a75f-7072-864c-797528d840bd](https://www.meshy.ai/posts/kiefer-01a1eab1-a75f-7072-864c-797528d840bd) | fxoswald | Pino alto | láminas; tronco 4500 |
| frondoso | [tree-01a1a6e5-7cd7-77db-9917-3e957a9e8cd1](https://www.meshy.ai/posts/tree-01a1a6e5-7cd7-77db-9917-3e957a9e8cd1) | maruankhalile | Árbol de hoja | láminas; tronco 5000 |
| sauce | [01a1cc7b-f5a1-73f9-b82d-bfca0a453c70](https://www.meshy.ai/posts/01a1cc7b-f5a1-73f9-b82d-bfca0a453c70) | vospn24 | Sauce de la ciénaga | láminas; tronco 8000 |
| mata-hojas | [Emerald-Grass-Cluster-01a08d4b-3c63-7170-a476-4ceabd1ac906](https://www.meshy.ai/posts/Emerald-Grass-Cluster-01a08d4b-3c63-7170-a476-4ceabd1ac906) | arda2001bahcesehir | Mata suelta | láminas |
| mata-espigas | [019cb51a-b453-7cc2-a189-3f41175ec542](https://www.meshy.ai/posts/019cb51a-b453-7cc2-a189-3f41175ec542) | verenysleben | Mata suelta | láminas |
| hierba-alta | [01a24e74-55cb-7063-affb-b24efadb702a](https://www.meshy.ai/posts/01a24e74-55cb-7063-affb-b24efadb702a) | jonathanlanguilla | Mata suelta | láminas |

1. **Lo macizo.** `blender -b --factory-startup -P art/meshy/aligerar.py -- …` quita triángulos y pasa a las texturas el color y el
   relieve del original. Medidas: triángulos, tamaño de la textura y, si hace falta, el grano (m) con el que se funde lo que son miles de
   hebras sueltas (el musgo de las setas). Los troncos usan lo mismo, con texturas de 1024.
2. **Lo que tiene hojas.** Aligerarlas las rompe, así que `laminas.py` (con `nube.py`) junta las hojas en grupos, fotografía cada uno y lo
   cambia por láminas cruzadas con esa foto. El tronco sale aparte y pasa por el paso 1.
3. **Al juego.** Color, relieve y orm van a `assets/textures/entorno/` (con `_` en vez de `-`) y
   `godot --headless --path . -s res://art/meshy/crear_entorno.gd` deja `assets/models/entorno/`, con las versiones de lejos. La altura, el
   brillo y cuánto se hunde cada uno están en su `LIST`.
4. **Materiales.** `assets/shaders/entorno.gdshader` (lo macizo: también el cristal del farol, las setas y las brasas) y
   `follaje.gdshader` (las hojas).

Los arbustos (`arbusto` y `enebro`) no son modelos aparte: `crear_entorno.gd` los hace con láminas del árbol de hoja y del pino.

Cómo se colocan: `KINDS` y `LOOSE` en `scripts/world/scenery.gd`, y `PLAN` en `planting.gd`; la hoguera, en `campfire.gd`; el puente, en
`river.gd`.
Los pinos y rocas de antes siguen en `assets/models/plantas/`: el pino lo usa la ficha del personaje.
