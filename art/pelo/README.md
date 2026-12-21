# Pelo del protagonista

Cada peinado es un `.glb` ajustado a la cabeza del personaje en T-pose
(`art/personaje_tpose/personaje_mixamo.zip`). El juego lo cuelga del hueso de la cabeza
(`HeroModel.HAIRS`), así que sigue todas las animaciones de Mixamo sin riggear nada más.
Hay dos generadores:

- `crear_pelo.py` (Blender): `corto` y `ondulado`.
- `crear_pelo.gd` (Godot, sin Blender): todos los demás.

![Los diez peinados](godot_peinados.png)

![El largo, la melena, la coleta y el moño de lado](godot_peinados_lado.png)

## Peinados

Salen en el Espejo en este orden:

| Nombre | Cómo es | Generador | Triángulos |
|---|---|---|---|
| `corto` | Corto y pegado a la cabeza, con flequillo de lado | Blender | ~9 300 |
| `ondulado` (por defecto) | Como el de la ficha del personaje: masa con volumen, mechones gruesos que se ondulan y abren las puntas, remolinos de punta arriba y flequillo de lado | Blender | ~10 500 |
| `rapado` | Rapado al uno: mechones diminutos y planos pegados a la cabeza | Godot | ~20 000 |
| `largo` | Hasta media espalda, con raya al lado y mechones que enmarcan la cara | Godot | ~33 000 |
| `melena` | Hasta la barbilla, con flequillo recto y las puntas hacia dentro | Godot | ~28 000 |
| `coleta` | Peinado hacia atrás hasta una goma en la nuca, con coleta | Godot | ~21 500 |
| `mono` (Moño) | Peinado hacia atrás hasta un moño en lo alto de la cabeza | Godot | ~19 300 |
| `afro` | Masa redonda de rizos | Godot | ~20 000 |
| `cresta` | Los lados rapados y una fila de pinchos de la frente a la nuca | Godot | ~21 000 |
| `calvo` | Sin pelo (no tiene malla) | — | 0 |

| Archivo | Qué es |
|---|---|
| `crear_pelo.py` | El generador de Blender (Blender 5.3) |
| `crear_pelo.gd` | El generador de Godot |
| `pelo_<nombre>_*.png` | Vistas en Blender del corto y del ondulado |
| `godot_ondulado_*.png` | El ondulado en Godot, con el color caoba por defecto |
| `godot_peinados.png`, `godot_peinados_lado.png` | Todos los peinados en Godot |
| `../../assets/models/pelo/pelo_<nombre>.glb` | Los peinados que usa el juego |

## Volver a generarlos

### Con Godot: rapado, largo, melena, coleta, moño, afro y cresta

Desde la raíz del repositorio:

```
godot --headless --path . -s res://art/pelo/crear_pelo.gd -- todos
godot --headless --path . -s res://art/pelo/crear_pelo.gd -- largo coleta
godot --headless --path . --import
```

El generador mide la cabeza en la misma malla del personaje que usa el juego, así que no
necesita el OBJ. Tarda unos segundos. Con la última orden, Godot importa los `.glb` nuevos
(también vale abrir el proyecto en el editor). Cada peinado tiene su semilla (`seed`) y
sale siempre igual.

### Con Blender: corto y ondulado

Descomprime `personaje_mixamo.zip` en cualquier carpeta y, desde la raíz del repositorio:

```
blender -b --factory-startup -P art/pelo/crear_pelo.py -- <carpeta>/personaje_mixamo.obj assets/models/pelo/pelo_ondulado.glb art/pelo/pelo_ondulado --estilo=ondulado
blender -b --factory-startup -P art/pelo/crear_pelo.py -- <carpeta>/personaje_mixamo.obj assets/models/pelo/pelo_corto.glb art/pelo/pelo_corto
```

El prefijo de las vistas es opcional. Sin `--estilo`, sale el `corto`. Con la misma
semilla (`SEED` de cada peinado), sale siempre el mismo peinado.

## Por qué parece puesto y no pegado

1. **Casquete:** es la piel de la cabeza por encima de la línea del pelo, separada 3 mm en
   el borde y más hacia dentro (con volumen, casi tanto como la masa de pelo). Encaja
   exacto y nunca se ve piel entre los mechones.
2. **Mechones como tejas:** cada uno va más alto cuanto más cerca de la coronilla nace,
   así que donde se pisan siempre queda encima el de arriba. En el pelo recogido es al
   revés: va encima el que nace más lejos de la goma.
3. **Remolino** en la coronilla, que es lo que más se ve desde la cámara del juego.
4. **Fila de la línea del pelo:** mechones cortos que tapan el borde del casquete y bajan
   la punta hasta la piel. La piel pasa al pelo poco a poco, sin corte recto.
5. **Volumen que nace de la línea del pelo:** en el ondulado la masa se separa de la
   cabeza poco a poco (`VOLUME`, `VOLUME_RAMP`), así que no parece un casco.
6. **Color de vértice gris:** oscuro en la raíz, claro en la punta. Hace de sombra entre
   mechones, y el juego lo multiplica por el color del pelo (`set_hair_color()`). Solo lo
   traen los peinados de Godot: el exportador de Blender no lo guardó en el corto ni en el
   ondulado, que se ven de un color liso.

## Lo que añade el generador de Godot

- **Mapa de la cabeza:** desde el centro de la cabeza se lanzan rayos contra la malla del
  personaje y se guarda dónde está la piel en cada dirección. Así los mechones siguen el
  cráneo y no se meten por debajo de las orejas.
- **Pelo que cae (`largo`, `melena`):** al pasar por lo más ancho de la cabeza, o al llegar
  a la línea del pelo por los lados, el mechón deja de seguir la piel y cae recto. Va por
  fuera de todo lo que tiene debajo: orejas, mejillas y hombros. Lo que asoma más abajo,
  como las orejas, lo aparta un poco antes, para que no haga escalón. Debajo va una
  cortina por las dos caras, tapada por dos capas de mechones, para que no se vea a
  través. Las orejas de elfo asoman por el pelo.
- **Pelo recogido (`coleta`, `mono`):** los mechones se peinan hacia la goma en vez de
  salir de la coronilla. En la línea del pelo nacen afilados y metidos en la piel, para
  que la frente quede limpia. La coleta son mechones alrededor de un eje que sale hacia
  atrás y cae, y el moño, una bola con mechones enrollados. La goma es otra malla
  («Goma», rosa) con su propio material: `set_hair` no le pone el del pelo.
- **Afro:** el casquete se infla hasta una esfera alrededor de la cabeza, con bultos de
  rizos grandes y pequeños, más oscuros entre rizos.
- **Cresta:** el rapado, más una fila de pinchos aplanados de lado por el centro.

El pelo largo va pegado a la cabeza, como los demás. Como el personaje tiene la cabeza
grande, acaba a la altura de los hombros y no atraviesa la espalda al andar ni al correr.

## Hacer otros peinados

**En Godot:** añade una entrada a `STYLES` en `crear_pelo.gd` con los valores que cambien
de `BASE`. Allí está explicado cada uno: línea del pelo, largo y ancho de los mechones,
volumen, `flow`; `drape` y `hem` para el pelo que cae; `goma` y `tail` o `bun` para el
recogido… Después añádela a `ALL_STYLES`, genérala y ponla en `HAIRS`, en
`scripts/world/hero_model.gd`. Si el nombre lleva tilde, pon cómo se enseña en
`GameData.STYLE_NAMES`.

**En Blender:** añade una entrada a `STYLES` en `crear_pelo.py` con los valores que cambien:

- `HAIRLINE`: altura de la línea del pelo alrededor de la cabeza (0 = frente, π = nuca).
- `OVERHANG`: cuánto bajan los mechones por debajo de ella (flequillo, patillas, nuca).
- `LONG_LENGTH`, `LONG_WIDTH`, `LONG_FLAT`: largo, ancho y grosor de los mechones.
- `UNDERSIDE`, `TIP_SHARPNESS`: mechones más redondos y puntas más cortas.
- `VOLUME`: cuánto se separa la masa de la cabeza.
- `CURL_OUT`, `CURL_SIDE`: cuánto se abren las puntas y cuánto se ondula cada mechón.
- `TUFTS`, `TUFT_RISE`: mechones de punta arriba.
- `flow()` y `WHORL`: hacia dónde se peina y dónde está el remolino.

Luego genera el `.glb` con `--estilo=<nombre>` y añádelo a `HAIRS`.

## En el juego

- `HeroModel.DEFAULT_HAIR` y `DEFAULT_HAIR_COLOR`: peinado y color con los que empieza
  (`ondulado`, caoba).
- `set_hair("largo")`, `set_hair("coleta")`…: cambia el peinado. `set_hair("calvo")` y
  `set_hair("")` lo quitan.
- `set_hair_color(Color(...))`: cambia el color (las cejas lo siguen).
- En el Espejo se elige entre todos los de `HAIRS`, en su orden.
