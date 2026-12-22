# Pelo del protagonista

Cada peinado es un `.glb` ajustado a la cabeza del personaje en T-pose
(`art/personaje_tpose/personaje_mixamo.zip`). El juego lo cuelga del hueso de la cabeza
(`HeroModel.HAIRS`), así que sigue todas las animaciones de Mixamo sin riggear nada más.
Hay dos generadores:

- `crear_pelo.py` (Blender): `corto` y `ondulado`.
- `crear_pelo.gd` (Godot, sin Blender): todos los demás.

![Los diez peinados](godot_peinados.png)

![El largo, la melena, la coleta y el moño de lado](godot_peinados_lado.png)

## Cómo se ve: el shader del pelo

El pelo y la barba usan [`assets/shaders/pelo.gdshader`](../../assets/shaders/pelo.gdshader).
No lleva texturas: lo saca todo del UV de los mechones (x da la vuelta al mechón e y va de
la raíz a la punta, así que la tangente sigue el mechón).

- **Hebras:** bandas finas a lo largo de cada mechón, de grosor y tono variables, que se
  juntan hacia la punta. De lejos, cuando son más finas que un píxel, se funden en el color
  medio y no parpadean.
- **Brillo de pelo (Kajiya-Kay):** en vez de un punto de luz, una banda que cruza los
  mechones. Lleva dos: una estrecha y clara, y otra más ancha del color del pelo, corrida
  hacia la punta. Las hebras la rompen en hilos.
- **Raíz más oscura que la punta:** sale del gris del color de vértice o, en los peinados de
  Blender, que no lo traen, del propio UV.
- **Luz por los bordes y luz que atraviesa un poco:** la sombra no corta en seco y el pelo
  oscuro no queda como una mancha.
- **Rizos:** lo que no es un mechón (casquetes, la cortina del pelo largo, el afro) lleva
  `UV = (0, -1)` (`CAP_UV`). Ahí el shader dibuja rizos pequeños con un brillo suave y
  redondo.

La barba usa el mismo shader, con las hebras más marcadas y menos brillo. Su sombra
([`assets/shaders/barba_sombra.gdshader`](../../assets/shaders/barba_sombra.gdshader))
dibuja puntitos de pelo cortado. Las cejas
([`assets/shaders/ceja.gdshader`](../../assets/shaders/ceja.gdshader)) tienen el mismo
brillo de pelo, que sigue la dirección de sus pelos, y cada pelo con su propio tono.

## Peinados

Cada complexión tiene los suyos (`HeroModel.HAIRS_BY_BODY`): `corto`, `ondulado`, `rapado`,
`afro`, `cresta` y `calvo` son de hombre; los demás, de mujer. Salen en el Espejo en este orden:

| Nombre | Cómo es | Generador | Triángulos |
|---|---|---|---|
| `corto` | Corto y pegado a la cabeza, con flequillo de lado | Blender | ~9 300 |
| `ondulado` (por defecto) | Como el de la ficha del personaje: masa con volumen, mechones gruesos que se ondulan y abren las puntas, remolinos de punta arriba y flequillo de lado | Blender | ~10 500 |
| `rapado` | Rapado al uno: mechones diminutos y planos pegados a la cabeza | Godot | ~20 000 |
| `largo` | Hasta media espalda, con raya al lado y mechones que enmarcan la cara | Godot | ~33 000 |
| `ondas` | Largo con volumen, raya al lado y ondas que bajan a la vez por todo el pelo (el de por defecto con el cuerpo femenino) | Godot | ~50 000 |
| `flequillo` | Largo y liso con flequillo recto hasta las cejas | Godot | ~35 000 |
| `melena` | Hasta la barbilla, con flequillo recto y las puntas hacia dentro | Godot | ~28 300 |
| `coleta` | Peinado hacia atrás hasta una goma en la nuca, con coleta | Godot | ~21 500 |
| `coletas` | Dos coletas, a los lados por encima de las orejas, con raya en medio | Godot | ~29 000 |
| `trenza` | Peinado hacia atrás hasta la nuca, con una trenza de tres mechones que baja por la espalda | Godot | ~23 000 |
| `mono` (Moño) | Peinado hacia atrás hasta un moño en lo alto de la cabeza | Godot | ~19 300 |
| `monos` (Dos moños) | Dos moños pequeños en lo alto, uno a cada lado, con raya en medio | Godot | ~25 500 |
| `afro` | Masa redonda de rizos | Godot | ~20 000 |
| `cresta` | Los lados rapados y una fila de pinchos de la frente a la nuca | Godot | ~21 000 |
| `calvo` | Sin pelo (no tiene malla) | — | 0 |

| Archivo | Qué es |
|---|---|
| `crear_pelo.py` | El generador de Blender (Blender 5.3) |
| `crear_pelo.gd` | El generador de Godot (peinados y barbas) |
| `pelo_<nombre>_*.png` | Vistas en Blender del corto y del ondulado |
| `godot_ondulado_*.png` | El ondulado en Godot, con el color caoba por defecto |
| `godot_peinados.png`, `godot_peinados_lado.png` | Todos los peinados en Godot |
| `godot_barbas.png`, `godot_barba_mago.png` | Las barbas en Godot |
| `../../assets/models/pelo/pelo_<nombre>.glb` | Los peinados que usa el juego |
| `../../assets/models/barba/barba_<nombre>.glb` | Las barbas que usa el juego |

## Volver a generarlos

### Con Godot: rapado, largo, ondas, flequillo, melena, coleta, coletas, trenza, moño, dos moños, afro y cresta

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
- **Dos gomas (`coletas`, `monos`):** con `gomas` en vez de `goma`, cada mechón se peina
  hacia la más cercana, así que sale sola una raya en medio, y cada goma lleva su coleta o
  su moño.
- **Trenza:** tres mechones que se cruzan alrededor de un eje que baja por la espalda, sin
  tocarla. Cada uno sigue la curva de una trenza de verdad (de lado `sin(t)`, hacia fuera
  `sin(2t) / 2`, desfasados un tercio de vuelta), así que pasan por encima y por debajo uno
  del otro por turnos. Debajo va un alma más oscura, y al final otra goma y un mechón suelto.
- **Ondas (`waves`, `wave_freq`):** en el pelo que cae, todos los mechones ondulan a la vez
  (en fase con la altura), de lado y hacia fuera, nunca hacia dentro, porque ahí está el
  cuerpo. Sin `waves`, cada mechón tiene su propia onda suave (`sway`).
- **La cortina parece pelo liso:** lleva UV de mechón en vez de rizos, así que lo que asome
  entre mechones no se ve como una mancha oscura.
- **Afro:** el casquete se infla hasta una esfera alrededor de la cabeza, con bultos de
  rizos grandes y pequeños, más oscuros entre rizos.
- **Cresta:** el rapado, más una fila de pinchos aplanados de lado por el centro.

El pelo largo va pegado a la cabeza, como los demás. Como el personaje tiene la cabeza
grande, acaba a la altura de los hombros y no atraviesa la espalda al andar ni al correr.

## Hacer otros peinados

**En Godot:** añade una entrada a `STYLES` en `crear_pelo.gd` con los valores que cambien
de `BASE`. Allí está explicado cada uno: línea del pelo, largo y ancho de los mechones,
volumen, `flow`; `drape` y `hem` para el pelo que cae; `goma` y `tail` o `bun` para el
recogido… Después añádela a `ALL_STYLES`, genérala y ponla en `HAIRS` y en la
lista de su complexión (o en las dos) de `HAIRS_BY_BODY`, en `scripts/world/hero_model.gd`. Si el nombre lleva tilde, pon cómo se enseña en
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

Luego genera el `.glb` con `--estilo=<nombre>` y añádelo a `HAIRS` y a `HAIRS_BY_BODY`.

## Barbas

![Las barbas](godot_barbas.png)

![La barba de mago, con pelo largo canoso y orejas de elfo](godot_barba_mago.png)

`crear_pelo.gd` también genera las barbas, como
`../../assets/models/barba/barba_<nombre>.glb` (`-- barbas` las hace todas, `-- barba_corta`
solo una, y `-- todos` hace también los peinados). En el Espejo salen en este orden:

| Nombre | Cómo es | Triángulos |
|---|---|---|
| `ninguna` (por defecto) | Sin barba | 0 |
| `sombra` («De tres días») | Solo la sombra de la barba, con puntitos de pelo cortado | ~4 200 |
| `bigote` | Bigote de mechones finos que van de comisura a comisura | ~1 500 |
| `perilla` | El bigote, y la barbilla subiendo por los lados de la boca hasta él | ~6 900 |
| `corta` | Barba recortada por mejillas, mandíbula y barbilla, con bigote | ~24 000 |
| `completa` | Más espesa, con los mechones cayendo por debajo de la mandíbula | ~27 500 |
| `larga` | La completa, más una barba que baja en pico hasta el pecho | ~36 000 |
| `mago` («De mago») | Muy larga, hasta la barriga: ondula, adelanta la punta y lleva un bigote que cae por los lados de la boca hasta ella | ~42 000 |

Cómo están hechas:

- **Mapa de la barbilla:** un segundo mapa de la piel, desde dentro de la cabeza a la
  altura de la boca, que ve bien la mandíbula y la parte de debajo de la barbilla.
- **Región:** una máscara de borde suave dice dónde crece (`BEARD_TOP` es la línea de las
  mejillas). Deja un hueco para la boca (`MOUTH_Y`, `MOUTH_HOLE`, la de
  `assets/shaders/cara.gdshader`), algo más grande que los labios para que ningún mechón los
  toque, y no baja al cuello. En las barbas con bigote (`band = false`) tampoco cubre la
  franja de encima del labio: ahí va el bigote.
- **Bigote:** mechones finos curvados (`_mustache`), cada uno de una pieza de una comisura a
  la otra (sin raya en medio), más gruesos y oscuros en el centro y en punta a los lados, por
  encima de la barba. Lo llevan el bigote, la perilla, la corta, la completa y la larga; la
  de mago lo lleva caído hasta la barba.
- **«Barba»:** casquete separado 2,5 mm de la piel en el borde (por encima de la lámina de
  la cara) y más hacia dentro, con mechones cortos que caen hacia abajo. El borde del casquete sigue la línea de la máscara, sin escalones.
- **«Sombra»:** la piel sin afeitar, semitransparente (alfa en el color de vértice) y con
  puntitos de pelo cortado, justo por debajo de la lámina de la cara, así la boca se dibuja
  encima. En la
  de tres días es lo único que hay; en las demás asoma 6 mm por el borde para que la barba
  no acabe en un corte.
- **Barba larga y de mago:** dos capas de mechones que nacen en la parte de abajo de la
  barba (mandíbula y barbilla) y bajan juntándose en punta. Los de los lados acaban más
  arriba, así que sale en pico, y todos ondulan a la vez (`wave`). Debajo va un alma más
  oscura. Ningún punto se acerca al pecho a menos de 3,5 cm (`_body_front`).
- **Se mueve con la piel:** la barbilla y la mandíbula siguen en parte al cuello (al correr
  se separan hasta 4 cm del hueso de la cabeza), así que la barba no puede ir pegada a la
  cabeza como el pelo. Cada vértice guarda en el UV2 qué vértice de la piel tiene debajo,
  y el juego (`HeroModel._skin_beard_mesh`) le copia sus pesos de hueso y usa la misma
  `Skin` que el cuerpo. Cerca de la boca (por encima de `BEARD_RIGID_TOP`) va con la
  cabeza, como la lámina de la cara, para no separarse de la boca dibujada.

Para hacer otra barba, añade una entrada a `BEARD_STYLES` en `crear_pelo.gd` (y a
`ALL_BEARDS`) con los valores que cambien de `BEARD_BASE`, y su nombre a
`HeroModel.BEARD_STYLES`. Si los índices de vértice del cuerpo cambian (otro modelo u otra
importación del FBX), hay que volver a generar las barbas.

## En el juego

- `HeroModel.DEFAULT_HAIR` y `DEFAULT_HAIR_COLOR`: peinado y color con los que empieza
  (`ondulado`, caoba).
- `set_face({"barba": "corta"})`: cambia la barba (`"ninguna"` la quita). Sigue el color
  del pelo, un poco más oscuro.
- `set_hair("largo")`, `set_hair("coleta")`…: cambia el peinado. `set_hair("calvo")` y
  `set_hair("")` lo quitan.
- `set_hair_color(Color(...))`: cambia el color (las cejas lo siguen).
- En el Espejo se elige entre los de `HAIRS` que son de su complexión (`HAIRS_BY_BODY`), en su
  orden. La barba solo sale con la masculina (`BEARDED_BODIES`).
