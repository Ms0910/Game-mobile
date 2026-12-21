# Pelo del protagonista

`crear_pelo.py` genera en Blender un peinado ajustado a la cabeza del personaje en T-pose
(`art/personaje_tpose/personaje_mixamo.zip`) y lo exporta como `.glb`. El juego lo cuelga
del hueso de la cabeza (`HeroModel.HAIRS`), así que sigue todas las animaciones de Mixamo
sin riggear nada más.

| Archivo | Qué es |
|---|---|
| `crear_pelo.py` | El generador (Blender 5.3) |
| `pelo_corto_*.png` | Vistas en Blender |
| `godot_*.png` | Cómo se ve en Godot, de cerca y con la cámara del juego |
| `../../assets/models/pelo/pelo_corto.glb` | El peinado que usa el juego (~9 300 triángulos) |

## Volver a generarlo

Descomprime `personaje_mixamo.zip` en cualquier carpeta y, desde la raíz del repositorio:

```
blender -b --factory-startup -P art/pelo/crear_pelo.py -- <carpeta>/personaje_mixamo.obj assets/models/pelo/pelo_corto.glb art/pelo/pelo_corto
```

El último argumento (prefijo de las vistas) es opcional. Con la misma semilla (`SEED`)
sale siempre el mismo peinado.

## Por qué parece puesto y no pegado

1. **Casquete:** son las propias caras de la cabeza por encima de la línea del pelo,
   separadas 3 mm de la piel en el borde y 16 mm hacia dentro. Encaja exacto y nunca se
   ve piel entre mechones.
2. **Mechones como tejas:** cada uno va más alto cuanto más cerca de la coronilla nace,
   así que donde se pisan siempre queda encima el de arriba y no se atraviesan.
3. **Remolino** en la coronilla, que es lo que más se ve desde la cámara del juego.
4. **Fila de la línea del pelo:** mechones cortos que tapan el borde del casquete y bajan
   la punta hasta la piel. La piel pasa al pelo poco a poco, sin corte recto.
5. **Color de vértice gris:** oscuro en la raíz, claro en la punta. Hace de sombra entre
   mechones. El color real lo pone el juego con `set_hair_color()`.

## Hacer otros peinados

Copia el script y cambia, sobre todo:

- `HAIRLINE`: altura de la línea del pelo alrededor de la cabeza (0 = frente, π = nuca).
- `OVERHANG`: cuánto bajan los mechones por debajo de ella (flequillo, patillas, nuca).
- La longitud de los mechones (`random.uniform(0.15, 0.26)` en la capa principal). Para
  pelo largo, sube `OVERHANG` en la nuca y los lados.
- `flow()`: hacia dónde se peina (raya, flequillo de lado, hacia atrás…).
- `WHORL`: dónde está el remolino.

Luego añade el `.glb` a `HAIRS` en `scripts/world/hero_model.gd`.

## En el juego

- `HeroModel.DEFAULT_HAIR` y `DEFAULT_HAIR_COLOR`: peinado y color con los que empieza.
- `set_hair("corto")` / `set_hair("")`: pone o quita el peinado.
- `set_hair_color(Color(...))`: cambia el color (las cejas lo siguen). Es la base para la personalización de
  cada jugador.
