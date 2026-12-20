# Arte — Reino Micelial

## Protagonista: Espíritu del Hongo (Amanita)

![Ficha del protagonista](ficha_protagonista.png)

La ficha `ficha_protagonista.png` es la referencia oficial del personaje.

El modelo 3D definitivo está en **[`art/amanita/`](../../art/amanita/)** (RM_CHR_001):

![Vistas del modelo](../../art/amanita/amanita_turnaround.png)

| Archivo | Qué es |
|---|---|
| `create_amanita.py` | Script de Blender (bpy) que construye el modelo entero, sin pasos a mano |
| `RM_CHR_001_Amanita.blend` | Escena editable (colecciones GEO, RIG, MATERIALS, CAMERAS) |
| `RM_CHR_001_Amanita.glb` | Exportación glTF 2.0 con malla y esqueleto |
| `amanita_preview.png` | Render de presentación en 3/4 |
| `amanita_turnaround.png` | Lámina frontal, lateral, posterior, superior y 3/4 |

El juego usa una copia del .glb en `assets/models/protagonista.glb`. Si falta,
usa la versión provisional hecha con formas simples (`scripts/world/spirit_model.gd`).

### Regenerar el modelo

```sh
blender --background --python art/amanita/create_amanita.py -- [--out CARPETA] [--samples 64] [--no-render]
# o con el módulo bpy de PyPI (Python 3.11): python art/amanita/create_amanita.py
cp art/amanita/RM_CHR_001_Amanita.glb assets/models/protagonista.glb
```

Datos del modelo: 1 m de alto, sombrero de 0.78 × 0.68 m, **4.924 triángulos**,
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
- Proporciones: alto 1.0; sombrero 0.78 de ancho, 0.68 de fondo y unos 0.34 de alto;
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

- Entre **3.000 y 5.000 triángulos** (suficiente detalle y buen rendimiento en móvil).
- Aplicar escala (**Ctrl + A**) con escala 1.0; origen en los pies, en el centro.
- El personaje **mira hacia −Y en Blender** (vista frontal). Al exportar a glTF llega
  a Godot mirando hacia **+Z**; `AmanitaModel` lo gira media vuelta para que mire
  hacia −Z, que es «delante» en el juego.
- Materiales Principled BSDF: sombrero (roughness 0.4), cuerpo (0.6), capa (0.7), mochila (0.6).
- Texturas: un mapa Base Color, o PBR (Base Color, Normal, Roughness).
- Esqueleto (*armature*) con los nombres de hueso de arriba.
- Exportar en **glTF 2.0 binario (.glb)**.

### Animaciones

El .glb actual no trae animaciones: `scripts/world/amanita_model.gd` mueve los
huesos por código (reposo, caminar, transportar, cosechar, entregar y celebrar).
También inclina el hueso `Cap` hacia atrás para que la cámara del juego, que mira
desde arriba, vea la cara bajo el ala del sombrero.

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
