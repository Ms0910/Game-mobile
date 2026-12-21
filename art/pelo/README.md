# Pelo del protagonista

`crear_pelo.py` genera en Blender un peinado ajustado a la cabeza del personaje en T-pose
(`art/personaje_tpose/personaje_mixamo.zip`) y lo exporta como `.glb`. El juego lo cuelga
del hueso de la cabeza (`HeroModel.HAIRS`), así que sigue todas las animaciones de Mixamo
sin riggear nada más.

## Peinados

| Nombre | Cómo es | Triángulos |
|---|---|---|
| `ondulado` (por defecto) | Como el de la ficha del personaje: masa con volumen, mechones gruesos que se ondulan y abren las puntas, remolinos de punta arriba y flequillo de lado | ~10 500 |
| `corto` | Corto y pegado a la cabeza, con flequillo de lado | ~9 300 |

| Archivo | Qué es |
|---|---|
| `crear_pelo.py` | El generador (Blender 5.3) |
| `pelo_<nombre>_*.png` | Vistas en Blender |
| `godot_ondulado_*.png` | El ondulado en Godot, con el color caoba por defecto |
| `../../assets/models/pelo/pelo_<nombre>.glb` | Los peinados que usa el juego |

## Volver a generarlos

Descomprime `personaje_mixamo.zip` en cualquier carpeta y, desde la raíz del repositorio:

```
blender -b --factory-startup -P art/pelo/crear_pelo.py -- <carpeta>/personaje_mixamo.obj assets/models/pelo/pelo_ondulado.glb art/pelo/pelo_ondulado --estilo=ondulado
blender -b --factory-startup -P art/pelo/crear_pelo.py -- <carpeta>/personaje_mixamo.obj assets/models/pelo/pelo_corto.glb art/pelo/pelo_corto
```

El prefijo de las vistas es opcional y, sin `--estilo`, sale el `corto`. Con la misma
semilla (`SEED` de cada peinado) sale siempre el mismo peinado.

## Por qué parece puesto y no pegado

1. **Casquete:** son las propias caras de la cabeza por encima de la línea del pelo,
   separadas 3 mm de la piel en el borde y más hacia dentro (en el ondulado, inflado casi
   tanto como el volumen del pelo). Encaja exacto y nunca se ve piel entre mechones.
2. **Mechones como tejas:** cada uno va más alto cuanto más cerca de la coronilla nace,
   así que donde se pisan siempre queda encima el de arriba.
3. **Remolino** en la coronilla, que es lo que más se ve desde la cámara del juego.
4. **Fila de la línea del pelo:** mechones cortos que tapan el borde del casquete y bajan
   la punta hasta la piel. La piel pasa al pelo poco a poco, sin corte recto.
5. **Volumen que nace de la línea del pelo:** en el ondulado la masa se separa de la
   cabeza poco a poco (`VOLUME`, `VOLUME_RAMP`), así que no parece un casco.
6. **Color de vértice gris:** oscuro en la raíz, claro en la punta. Hace de sombra entre
   mechones. El color real lo pone el juego con `set_hair_color()`.

## Hacer otros peinados

Añade una entrada a `STYLES` en `crear_pelo.py` con los valores que cambien:

- `HAIRLINE`: altura de la línea del pelo alrededor de la cabeza (0 = frente, π = nuca).
- `OVERHANG`: cuánto bajan los mechones por debajo de ella (flequillo, patillas, nuca).
  Para pelo largo, súbelo en la nuca y los lados.
- `LONG_LENGTH`, `LONG_WIDTH`, `LONG_FLAT`: largo, ancho y grosor de los mechones.
- `UNDERSIDE`, `TIP_SHARPNESS`: mechones más redondos y puntas más cortas.
- `VOLUME`: cuánto se separa la masa de la cabeza.
- `CURL_OUT`, `CURL_SIDE`: cuánto se abren las puntas y cuánto se ondula cada mechón.
- `TUFTS`, `TUFT_RISE`: mechones de punta arriba.
- `flow()` y `WHORL`: hacia dónde se peina y dónde está el remolino.

Luego genera el `.glb` con `--estilo=<nombre>` y añádelo a `HAIRS` en
`scripts/world/hero_model.gd`.

## En el juego

- `HeroModel.DEFAULT_HAIR` y `DEFAULT_HAIR_COLOR`: peinado y color con los que empieza
  (`ondulado`, caoba).
- `set_hair("ondulado")` / `set_hair("corto")` / `set_hair("")`: cambia o quita el peinado.
- `set_hair_color(Color(...))`: cambia el color (las cejas lo siguen). Es la base para la
  personalización de cada jugador.
