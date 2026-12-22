# Cara del protagonista

La cara tiene tres partes, todas colgadas del hueso de la cabeza (como el pelo), así que
siguen todas las animaciones:

- **Ojos, boca, pecas y rubor:** se dibujan con un shader, con proporciones normales en vez
  de ojos de muñeco: párpados con forma (el de arriba más alto hacia dentro, el rabillo un
  poco subido), iris que no llena el ojo, blanco sombreado en las esquinas y bajo el
  párpado, lagrimal rosado, pestañas finas y pliegue del párpado. La boca son labios del
  color de la piel algo más rosados, con arco de Cupido, sin contorno: se funden con la
  piel en vez de verse pintados. El shader ([`assets/shaders/cara.gdshader`](../../assets/shaders/cara.gdshader)) los
  pinta sobre una lámina que es una copia de la cara separada 1,5 mm de la piel. No hay texturas: cada rasgo es una
  forma con borde suavizado, nítida a cualquier tamaño. Cambiarlos es cambiar parámetros.
- **Cejas:** en 3D, como la nariz. Cada estilo es una tira curva que sigue la piel de la
  frente, gruesa y redondeada junto a la nariz, en punta hacia la cola y abultada en el
  centro, así que le da la luz y se ve de perfil. Su shader
  ([`assets/shaders/ceja.gdshader`](../../assets/shaders/ceja.gdshader)) le dibuja pelos (de
  pie al inicio, tumbados hacia la cola), cada uno con su tono, con brillo de pelo (una banda
  que sigue la dirección de los pelos) y el contorno con pelos sueltos. No vienen de
  Blender: [`scripts/world/brows.gd`](../../scripts/world/brows.gd) las construye en el
  juego sobre la lámina de la cara, que ya sigue la forma de la piel. Su color sigue al del
  pelo, un poco más oscuro.
- **Nariz:** pequeña y en 3D, medio hundida en la piel. Usa el mismo material que el
  cuerpo, así que sale del mismo color de piel.
- **Orejas:** las humanas son las del cuerpo. Las puntiagudas y las de elfo
  ([`scripts/world/ears.gd`](../../scripts/world/ears.gd)) son formas de mezcla (blend
  shapes) de la propia malla del cuerpo, calculadas en el juego al cargarla: estiran la parte
  de arriba de la oreja humana hacia arriba, hacia atrás y hacia fuera y la estrechan hasta
  acabar en punta. Las puntiagudas solo un poco (unos 4 cm); las de elfo mucho más (unos
  15 cm) y abiertas hacia fuera, para que asomen por encima del pelo también de frente. Como
  es la misma piel, no hay costura y conservan el color, la sombra de los pliegues y la
  translucidez de la oreja.
- **Complexión:** masculina (la malla tal cual) o femenina. La femenina
  ([`scripts/world/body_shape.gd`](../../scripts/world/body_shape.gd)) es otra forma de mezcla
  del cuerpo, como las orejas, y se suma a ellas: misma malla, piel, huesos y animaciones, así
  que el pelo, la cara y la barba encajan igual. Como el personaje tiene proporciones chibi, la
  diferencia es solo de silueta: cintura más estrecha, barriga un poco más plana, caderas un
  poco más anchas por fuera, hombros más caídos, y cuello, brazos, manos, pantorrillas y pies
  más finos alrededor de sus huesos (la cabeza no se toca). En la cara (`feminine` en el
  shader) las pestañas son más gruesas y con cola en el rabillo, y los labios algo más llenos y
  rosados. Cada complexión tiene sus peinados (`HeroModel.HAIRS_BY_BODY`) y solo la masculina
  lleva barba (`HeroModel.BEARDED_BODIES`): lo aplica `CharacterProfile.choices`, también al
  cargar una partida. Al cambiar de complexión se pone el peinado por defecto de la nueva
  (`HeroModel.BODY_HAIRS`: `ondulado` u `ondas`) o, si ya se había llevado antes, el peinado y
  la barba que tenía.
- **Constitución:** normal (la malla tal cual) o grande, más alta y musculosa, independiente de la
  complexión: salen cuatro cuerpos, y cada uno que no es la malla tal cual es su propia
  forma de mezcla (`cuerpo_femenino`, `cuerpo_grande`, `cuerpo_femenino_grande`; la
  femenina grande es la grande aplicada encima de la femenina). La grande, también en
  `body_shape.gd` (`STRONG`, más suave con la complexión femenina), cambia los volúmenes:
  trapecio, pecho, espalda ancha, cintura en V, barriga plana, cuello, muslos y pantorrillas más
  gruesos, y brazos con forma: más gruesos en el deltoides y en lo alto del antebrazo, y más
  finos en el codo y la muñeca (si engordan por igual, en un cuerpo tan corto se ven gordos).
  Las proporciones se cambian en los huesos (`HeroPose`), así que valen para todos los clips:
  hombros más anchos corriendo el brazo entero hacia fuera (`SHOULDER_OUT`), piernas más
  largas (`LEGS`, con la cadera más alta para que el pie siga en el suelo) y la cabeza algo
  menor respecto al cuerpo (`STRONG_HEAD`, desde el cuello: si solo se encoge la cabeza, la piel de
  la barbilla tapa la boca). Con `HeroModel.BUILD_SCALE`, mide un 7,5 % más
  (`BUILD_HEIGHT`; si se cambia algo de esto, hay que volver a medirlo). El tronco de la malla tiene muy pocos vértices, así que la
  definición (borde del pecho, abdominales, columna, omóplatos, bíceps, tríceps y gemelos)
  no es geometría: la dibuja `piel.gdshader` con un relieve por píxel (`muscle_relief`,
  bump mapping con derivadas de pantalla) a partir de la posición de cada punto en la
  T-pose, que va en `CUSTOM0` de la malla. Con la complexión femenina el relieve es más
  suave y sin pectorales (`HeroModel.MUSCLE`). La forma se suaviza sobre la propia malla y
  se deshacen los triángulos que se dan la vuelta: la malla tiene muchos triángulos muy
  finos que, con cualquier cambio, se doblan y se ven como grietas. Se calcula una vez al
  cargar (unos 0,3 s en PC).
- **Piel:** el cuerpo (con las orejas) y las narices usan
  [`assets/shaders/piel.gdshader`](../../assets/shaders/piel.gdshader), que imita cómo la
  luz entra en la piel (el renderizador Compatibility no tiene dispersión de verdad):
  - **Borde de la sombra cálido:** la luz envuelve más en rojo que en verde y azul, así
    que donde la luz pasa a sombra, y en el borde de las sombras proyectadas, la piel se ve
    rojiza. Es lo que más la hace parecer piel y no plástico.
  - **Zonas:** nariz, orejas, codos, nudillos, rodillas y pies, más rosados. Frente, nariz y
    barbilla, con algo más de brillo. Orejas y dedos, finos. En el cuerpo las calcula
    `HeroModel` al cargar (`SKIN_ZONES`, `EAR_BOX`) a partir de la postura en reposo y
    los huesos, y las guarda en el color de vértice de una copia de su malla (mismos
    vértices y en el mismo orden). En las narices y las orejas de elfo van fijas.
  - **Orejas translúcidas:** a contraluz se iluminan de rojo (también las de elfo).
  - **Poros y surcos:** un relieve fino (`piel_relieve.png`) que inclina la luz y oscurece un
    poco los huecos. La luz roja casi no lo ve, porque dentro de la piel se difumina: por eso
    parece blanda. De lejos se funde solo.
  - **Color que no es plano:** manchas suaves con más sangre y con más melanina
    (`piel_manchas.png`). Además la piel clara refleja menos que la textura (`albedo_level`):
    con las luces del juego se quemaba a blanco.
  - **Pecas:** un rasgo del personaje (`pecas`: `ninguna`, `pocas`, `bastantes` o `muchas`, en
    `HeroModel.FRECKLES`). Salen en las mejillas y la nariz; con muchas, también en la frente,
    los hombros y los brazos. Cada peca de la textura tiene su altura: al subir la cantidad
    baja el corte, salen más y las que ya estaban crecen (`freckle_amount`).
  - **Brillo de dos capas**, una ancha y suave en todo el cuerpo y otra más nítida en la frente,
    la nariz y la barbilla, que se rompe en los poros; y **pelusilla**, un borde claro muy
    suave del lado de la luz.

  Las dos texturas las genera [`crear_piel.gd`](crear_piel.gd) y se repiten sin costura. El
  shader las proyecta por los tres ejes desde la posición de cada punto en la T-pose
  (`CUSTOM0` y `CUSTOM1` de la malla), así que no dependen de las UV ni se mueven al animarse.
  - **Sombra de los pliegues:** más oscuro, y algo rojizo, bajo la barbilla, en el cuello,
    detrás y dentro de las orejas, entre los dedos, entre las piernas y en las axilas.
    [`crear_sombras_piel.gd`](crear_sombras_piel.gd) la calcula una vez fuera del juego:
    lanza 48 rayos desde cada vértice del cuerpo con la física de Godot (tarda un par de
    segundos) y la guarda en `assets/models/personaje/personaje_mixamo_ao.res`, un píxel
    por vértice. `HeroModel` la pone en el alfa del color de vértice al cargar, así que al
    jugar no cuesta nada. Las axilas, abiertas en la T-pose, se añaden como zona
    (`ARMPIT`). Si cambia la malla del cuerpo, hay que volver a calcularla
    (`godot --headless --path . -s res://art/cara/crear_sombras_piel.gd`); si no coincide
    el número de vértices, el juego no la usa.

- **Narices:** [`scripts/world/noses.gd`](../../scripts/world/noses.gd) las construye en el
  juego como un trozo de la piel de la cara levantado con la forma de la nariz (puente, punta,
  aletas y orificios), igual que las cejas. En el borde vuelve a quedar a ras, así que no se ve
  dónde empieza y los poros y las pecas siguen de la mejilla a la nariz. Las bolas
  (`Nariz_*`) de `cara.glb` ya no se ven: solo se usa de ellas el color de la piel (su UV).
- **Tamaño de los rasgos:** la cabeza es grande, así que los ojos, la boca y las cejas se dibujan
  más grandes que sus medidas (`EYE_SCALE` y `MOUTH_SCALE` en `cara.gdshader`, `PLACE` en
  `brows.gd`) y la cabeza de todos los cuerpos se encoge un 9 % (`HeroPose.HEAD`; la altura
  total no cambia, la compensa `HeroModel.BUILD_SCALE`).
- **Color de piel:** `set_skin_color` tiñe la textura del cuerpo (el `skin_tint` del shader
  de piel) para que su tono medio sea el pedido, y con ella la nariz y las orejas de elfo.
  La lámina de la cara tiñe igual los labios, las sombras y el rubor, para que
  no queden pintados encima. La textura solo se puede oscurecer: el tono más claro es el
  suyo (`SKIN_TEXTURE_TONE`).

| Archivo | Qué es |
|---|---|
| `crear_cara.py` | Genera la lámina (Blender 5.3) |
| `crear_piel.gd` | Genera las texturas de poros y de manchas de la piel (Godot) |
| `crear_sombras_piel.gd` | Calcula la sombra de los pliegues del cuerpo (Godot) |
| `godot_cara.png` | La cara por defecto (ojos normales, cejas naturales, sonrisa) |
| `godot_cara_*.png`, `godot_cejas_finas.png` | Otras combinaciones de ojos, cejas y boca |
| `godot_cejas_perfil.png` | De perfil: las cejas (aquí las finas) salen de la frente |
| `godot_orejas_elfo*.png` | Orejas y cejas de elfo de frente, de tres cuartos y de lado |
| `godot_orejas.png` | Humanas, puntiagudas y de elfo (con cejas de elfo), de frente, de tres cuartos, de lado y de espaldas |
| `godot_piel.png` | Antes y después del shader de piel: de frente, y de espaldas a contraluz (la oreja de elfo se ilumina) |
| `godot_pieles.png` | Varios colores de piel (trigueña, morena, oscura, muy oscura, verde élfico, lavanda) |
| `../../assets/textures/piel/` | Las texturas de la piel (`piel_relieve.png`, `piel_manchas.png`) |
| `godot_parpadeo.png`, `godot_juego.png` | A medio parpadeo y a la distancia de la cámara del juego |
| `../../assets/models/cara/cara.glb` | Lámina («Cara», ~950 triángulos) y narices («Nariz_*», que ya no se ven) |

## Estilos

| Clave en `set_face` | Valores |
|---|---|
| `ojos` | `normales` (por defecto), `almendrados`, `grandes`, `caidos` |
| `color_ojos` | cualquier `Color` |
| `tamano_ojos` | 1.0 = normal (0,8–1,2 queda bien) |
| `cejas` | `naturales` (por defecto), `rectas`, `arqueadas`, `gruesas`, `finas`, `elfo` (largas, con arco suave y la cola en punta hacia la sien), `ninguna` |
| `boca` | `sonrisa` (por defecto), `abierta` (con dientes), `neutra`, `sorpresa`, `picara` (media sonrisa) |
| `nariz` | `boton` (por defecto), `respingona`, `ancha`, `ninguna` |
| `orejas` | `humanas` (por defecto), `puntiagudas` (un poco largas, punta suave), `elfo` (largas y afiladas, asoman por encima del pelo) |
| `barba` | `ninguna` (por defecto), `sombra`, `bigote`, `perilla`, `corta`, `completa`, `larga`, `mago` (las genera [`art/pelo/crear_pelo.gd`](../pelo/README.md#barbas)) |
| `rubor` | 0 a 1 |
| `pecas` | `ninguna` (por defecto), `pocas`, `bastantes`, `muchas` (también en los hombros) |

```gdscript
hero.set_face({"ojos": "almendrados", "color_ojos": Color(0.2, 0.5, 0.3), "boca": "abierta"})
hero.get_face()  # lo que hay puesto, con las mismas claves (para guardarlo)
hero.set_skin_color(Color(0.66, 0.43, 0.29))  # tono medio de la piel
```

Los colores de piel del Espejo están en `SKIN_COLORS` de `scripts/game_data.gd`: siete
naturales, de clara a muy oscura, y tres de fantasía (verde élfico, azul y lavanda).

El personaje parpadea solo cada 2–5 s (`BLINK_TIME`, `BLINK_EVERY` en `hero_model.gd`).

## Volver a generar la lámina

Descomprime `art/personaje_tpose/personaje_mixamo.zip` en cualquier carpeta y, desde la raíz
del repositorio:

```
blender -b --factory-startup -P art/cara/crear_cara.py -- <carpeta>/personaje_mixamo.obj assets/models/cara/cara.glb
```

## Añadir estilos

- **Ojos o bocas nuevos:** en el shader. Un ojo es una rama más en `eye_shape()` (semiancho,
  altura de cada párpado y cuánto sube el rabillo) y una boca, una llamada más a `lips()`
  en `mouth()` (ancho, cuánto sube cada comisura, cuánto se abre y grosor de cada labio),
  todo en metros desde el centro de la cara. Añade el nombre al final de `EYE_STYLES` o
  `MOUTH_STYLES` en `hero_model.gd`, en el mismo orden.
- **Cejas nuevas:** una entrada más en `STYLES` de `brows.gd` (inicio, punto de control
  de la curva y cola, grosor, cuánto sale de la piel y cuánto adelgaza la cola), y el
  nombre en `BROW_STYLES` de `hero_model.gd` para que salga en el Espejo. No hace falta
  Blender.
- **Orejas nuevas:** una entrada más en `STYLES` de `ears.gd` (cuánto y hacia dónde se
  alarga la punta, desde qué altura se estira, cuánto se estrecha y dónde queda la punta) y
  el nombre en `EAR_STYLES` de `hero_model.gd`. La forma se añade sola a la malla del cuerpo.
- **Narices nuevas:** una entrada más en `STYLES` de `noses.gd` (punta, aletas, puente y
  orificios) y el nombre en `NOSE_STYLES` de `hero_model.gd`. No hace falta Blender.
- **Posición de los rasgos:** `eye_spacing`, `eye_height` y `mouth_height` en el shader. Si
  se mueven o agrandan los ojos, hay que cambiar también `PLACE` en `brows.gd`, que lleva las
  cejas a su sitio.

## Arreglo de la luz del cuerpo

Al hacer la cara salió que el OBJ en T-pose tenía las normales con Z arriba y las posiciones
con Y arriba, y Mixamo las conservó: la cara y el pecho salían oscuros con cualquier luz.
[`scripts/import/normales_mixamo.gd`](../../scripts/import/normales_mixamo.gd) las gira al
importar `personaje_mixamo.fbx`.
