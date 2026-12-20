# Arte — Reino Micelial

## Protagonista: Espíritu del Hongo (Amanita)

![Ficha del protagonista](ficha_protagonista.png)

La ficha `ficha_protagonista.png` es la referencia oficial del personaje.

El modelo 3D definitivo está en **[`art/amanita/`](../../art/amanita/)** (RM_CHR_001, versión 2):

![Vistas del modelo](../../art/amanita/amanita_v2_turnaround.png)

| Archivo | Qué es |
|---|---|
| `create_amanita.py` | Script de Blender (bpy) que construye el modelo entero, sin pasos a mano |
| `amanita_anim.py` | Las animaciones (lo usa `create_amanita.py`) |
| `render_animations.py` | Renderiza la vista previa de las animaciones (hoja y GIF) |
| `RM_CHR_001_Amanita_V2.blend` | Escena editable (colecciones GEO, RIG, MATERIALS, CAMERAS), texturas empaquetadas y una acción por animación |
| `RM_CHR_001_Amanita_V2.glb` | Exportación glTF 2.0 con malla, esqueleto, texturas y 6 animaciones |
| `amanita_v2_preview.png` | Render de presentación en 3/4 |
| `amanita_v2_turnaround.png` | Lámina frontal, lateral, posterior, superior, inferior (láminas) e isométrica |
| `amanita_v2_animaciones.png` | Hoja de contactos de las animaciones (6 instantes por clip) |
| `amanita_v2_animaciones.gif` | Las animaciones seguidas, en movimiento |
| `v1/` | La primera versión (archivos y script), para comparar |

**Cambios de la V2:** sombrero más alto y redondeado (cúpula convexa, más ancha en
el borde, borde ondulado y enrollado), láminas radiales marcadas en dos tonos,
manchas redondeadas en blanco cálido mate, capa de hojas grandes y redondeadas en
tres capas con tonos musgo, oliva y verde natural y nervaduras, broche dorado
abombado con espiral en relieve, mochila redondeada con solapa, bolsillo, costuras,
correas laterales con hebillas de madera y saco de cuero enrollado, manos y pies más
orgánicos, cuello que une cabeza y cuerpo, y texturas sutiles (degradado del sombrero,
cuero, vetas de madera y hojas).

El juego usa una copia del .glb en `assets/models/protagonista.glb` (todavía la V2
sin animaciones: las animaciones aún no están integradas en el juego). Si falta,
usa la versión provisional hecha con formas simples (`scripts/world/spirit_model.gd`).

### Regenerar el modelo

```sh
blender --background --python art/amanita/create_amanita.py -- [--out CARPETA] [--samples 64] [--no-render]
# o con el módulo bpy de PyPI (Python 3.11): python art/amanita/create_amanita.py
python art/amanita/render_animations.py    # vista previa de las animaciones (necesita Pillow)
cp art/amanita/RM_CHR_001_Amanita_V2.glb assets/models/protagonista.glb   # al integrarlo
```

Datos del modelo: 1.02 m de alto, sombrero de 0.78 × 0.68 × 0.42 m, **6.626 triángulos**
(la V1 tenía 4.924; la V2 añade detalle sin quitar nada),
11 mallas (`MSH_Cap`, `MSH_Cap_Spots`, `MSH_Cap_Gills`, `MSH_Head`, `MSH_Body`,
`MSH_Arms`, `MSH_Legs`, `MSH_Feet`, `MSH_Leaf_Cape`, `MSH_Backpack`, `MSH_Clasp`),
materiales Principled BSDF y esqueleto `RIG_Amanita` con los huesos `Root`,
`Pelvis`, `Spine`, `Head`, `Cap`, `Arm_L/R`, `Leg_L/R` y `Foot_L/R`. Sombrero,
capa, mochila y broche tienen pesos rígidos (no se deforman); el cuerpo pasa
suavemente de `Pelvis` a `Spine`.

### Diseño

- Sombrero de amanita **rojo** con **motas blancas grandes** y láminas color tostado por debajo.
- Cuerpo y cara **crema**, ojos grandes ovalados con brillo, mejillas sonrosadas, sonrisa pequeña.
- **Capa de hojas verdes** con **emblema en espiral** en el pecho.
- **Mochila marrón** con un saco enrollado (espirales en los extremos).
- Patitas cortas, bracitos que asoman bajo la capa.
- Proporciones: alto 1.0; sombrero 0.78 de ancho, 0.68 de fondo y unos 0.4 de alto;
  cabeza 0.34, torso 0.36, capa 0.48 y mochila 0.23 de ancho.

### Paleta

| Uso | Color |
|---|---|
| Sombrero | `#E34B4B` |
| Cuerpo | `#F8E3CB` |
| Capa | `#4E7A45` |
| Mochila | `#8B5A3C` |
| Láminas / saco | `#D9A66B` |
| Detalles dorados | `#F5D76E` |
| Motas / brillos | `#FFFFFF` |
| Magia (nivel 3) | `#9B7BFF` |
| Acento azul | `#66E0FF` |

### Etapas de progresión

El aspecto cambia según la suma de niveles de mejora comprados en la Herbolaria:

| Nivel | Cuándo | Aspecto |
|---|---|---|
| 1 · Inicial | Al empezar | Diseño base |
| 2 · Mejorado | 6 niveles de mejora | Hojas y una flor sobre el sombrero |
| 3 · Avanzado | 18 niveles de mejora | Además, hongos mágicos violetas que brillan |

## Especificaciones (para retocar el modelo o hacer otro)

### Producción en Blender

- Entre **3.000 y 7.000 triángulos** (suficiente detalle y buen rendimiento en móvil).
- Aplicar escala (**Ctrl + A**) con escala 1.0; origen en los pies, en el centro.
- El personaje **mira hacia −Y en Blender** (vista frontal). Al exportar a glTF llega
  a Godot mirando hacia **+Z**; `AmanitaModel` lo gira media vuelta para que mire
  hacia −Z, que es «delante» en el juego.
- Materiales Principled BSDF: sombrero satinado (roughness 0.46), manchas mate (0.82),
  piel (0.58), hojas (0.8), cuero (0.64), madera (0.62), oro satinado (0.4, metálico 0.85).
- Texturas: un mapa Base Color por material (el script las genera y las empaqueta).
- Esqueleto (*armature*) con los nombres de hueso de arriba.
- Exportar en **glTF 2.0 binario (.glb)**.

### Animaciones

![Animaciones](../../art/amanita/amanita_v2_animaciones.png)

`art/amanita/RM_CHR_001_Amanita_V2.glb` trae 6 animaciones hechas en Blender
(`amanita_anim.py`), a 30 fps, con clave en cada fotograma para los 11 huesos
(giro, posición y escala):

| Clip | Duración | Qué hace |
|---|---|---|
| `Idle` | 96 f · 3,2 s · bucle | Respira (se estira y encoge un poco), ladea la cabeza y mira a los lados |
| `Walk` | 20 f · 0,67 s · bucle | Pasitos cortos con bamboleo de cadera, brazos contrarios a las piernas y rebote |
| `Carry` | 24 f · 0,8 s · bucle | Camina erguido y con cuidado, brazos abiertos para equilibrar la pila de esporas |
| `Harvest` | 40 f · 1,33 s · una vez | Se agacha, da dos tirones, arranca la seta con un saltito y la sube al pecho |
| `Deliver` | 36 f · 1,2 s · una vez | Levanta los brazos, ofrece con una reverencia, asiente y vuelve |
| `Celebrate` | 54 f · 1,8 s · una vez | Se agacha, salta con una vuelta entera y los brazos arriba, aterriza, saluda |

- El sombrero tiene un muelle amortiguado: se retrasa y rebota al girar la cabeza o
  al saltar, y se aplasta un poco al aterrizar.
- Los bucles cierran exactos (el último fotograma es igual al primero) y los clips
  de una vez empiezan y acaban en la pose de reposo, para mezclarlos sin saltos.
- Los pies no se hunden en el suelo más de 7 mm (talón al apoyar en `Walk`).
- Animación en el sitio: `Root` solo se mueve en altura (saltos y rebote) y gira en
  `Celebrate`; el juego mueve al personaje.
- En el .blend, `Idle` está activa al abrirlo; las demás están en el editor de
  acciones y en pistas NLA silenciadas.

Al integrarlas en el juego (todavía no se ha hecho) hay que tener en cuenta:
- Godot importa los clips sin bucle: hay que activar el bucle de `Idle`, `Walk` y
  `Carry` en la importación (o por código).
- Los clips animan también el hueso `Cap` (el muelle), así que la inclinación del
  sombrero hacia atrás que pone el juego para la cámara se tendría que sumar encima.

Ahora mismo, `scripts/world/amanita_model.gd` mueve los huesos por código (reposo,
caminar, transportar, cosechar, entregar y celebrar), porque el .glb del juego no
trae animaciones. También inclina el hueso `Cap` hacia atrás para que la cámara del
juego, que mira desde arriba, vea la cara bajo el ala del sombrero.

Si un .glb trae animaciones, se usan esas. Nombres que el juego reconoce (da igual
mayúsculas o minúsculas; vale en español o en inglés):

| Animación | Nombre en el .glb | Tipo |
|---|---|---|
| Reposo | `Idle` o `Reposo` | Bucle |
| Caminar | `Walk` o `Caminar` | Bucle |
| Transportar (caminar con esporas) | `Carry` o `Transportar` | Bucle (opcional: si falta, usa Caminar) |
| Cosechar | `Pickup`, `Harvest` o `Cosechar` | Una vez |
| Entregar en el altar | `Deliver` o `Entregar` | Una vez |
| Celebrar (mejora o desbloqueo) | `Celebrate` o `Celebrar` | Una vez |

### Cómo ponerlo en el juego

1. Guarda el archivo como **`assets/models/protagonista.glb`**.
2. Abre el proyecto en Godot (lo importa solo).
3. Listo: `scripts/world/player.gd` crea un `AmanitaModel`, que lo escala a la
   altura correcta (`HEIGHT`), lo orienta y lo anima.

Si el modelo se ve demasiado grande o pequeño en el mundo, ajusta `HEIGHT` en
`scripts/world/amanita_model.gd` o `WORLD_SCALE` en `scripts/world/player.gd`.
Los adornos de los niveles 2 y 3 van pegados al hueso `Cap` (`BoneAttachment3D`).
