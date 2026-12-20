# Arte — Reino Micelial

## Protagonista: Espíritu del Hongo (Amanita)

![Ficha del protagonista](ficha_protagonista.png)

La ficha `ficha_protagonista.png` es la referencia oficial del personaje.
El juego ya incluye una versión provisional hecha con formas simples
(`scripts/world/spirit_model.gd`) que sigue esta ficha. Cuando llegue el modelo
definitivo, **sustituye a la provisional sin tocar código**.

### Diseño

- Sombrero de amanita **rojo** con **motas blancas grandes** y láminas color tostado por debajo.
- Cuerpo y cara **crema**, ojos grandes ovalados con brillo, mejillas sonrosadas, sonrisa pequeña.
- **Capa de hojas verdes** con **emblema en espiral** en el pecho.
- **Mochila marrón** con un saco enrollado (espirales en los extremos).
- Patitas cortas, bracitos que asoman bajo la capa.
- Proporciones: alto 1.0, ancho del sombrero 0.7 respecto al alto.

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

## Especificaciones del modelo definitivo

### Producción en Blender

- Unos **5.000 triángulos** (suficiente detalle y buen rendimiento en móvil).
- Aplicar escala (**Ctrl + A**) con escala 1.0; origen en los pies, en el centro.
- El personaje **mira hacia −Y en Blender** (que en Godot es −Z, «hacia delante»).
- Materiales Principled BSDF: sombrero (roughness 0.4), cuerpo (0.6), capa (0.7), mochila (0.6).
- Texturas: un mapa Base Color, o PBR (Base Color, Normal, Roughness).
- Esqueleto (*armature*) para las animaciones.
- Exportar en **glTF 2.0 binario (.glb)**, con animaciones incluidas.

### Animaciones

Nombres que el juego reconoce (da igual mayúsculas o minúsculas; vale en español o en inglés):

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
3. Listo: `scripts/world/player.gd` lo detecta, lo escala a la altura correcta
   (`MODEL_HEIGHT`) y reproduce las animaciones con su `AnimationPlayer`.

Si el modelo se ve demasiado grande o pequeño en el mundo, ajusta `WORLD_SCALE`
en `scripts/world/player.gd`.
