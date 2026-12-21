# Cara del protagonista

La cara tiene dos partes, las dos colgadas del hueso de la cabeza (como el pelo), así que
siguen todas las animaciones:

- **Ojos, cejas, boca, pecas y rubor:** se dibujan con un shader, al estilo de la ficha del
  personaje (ojos grandes con blanco a los lados, iris que se aclara hacia abajo, pestañas
  gruesas con la punta hacia fuera y dos brillos; cejas gruesas; sonrisa con hoyuelos).
  El shader ([`assets/shaders/cara.gdshader`](../../assets/shaders/cara.gdshader)) los
  pinta sobre una lámina que es una copia de la cara separada 1,5 mm de la piel. No hay texturas: cada rasgo es una
  forma con borde suavizado, nítida a cualquier tamaño. Cambiarlos es cambiar parámetros.
- **Nariz:** pequeña y en 3D, medio hundida en la piel. Usa el mismo material que el
  cuerpo, así que sale del mismo color de piel.

| Archivo | Qué es |
|---|---|
| `crear_cara.py` | Genera la lámina y las narices (Blender 5.3) |
| `godot_*.png` | Cómo se ve en Godot con varias combinaciones, parpadeando y con la cámara del juego |
| `../../assets/models/cara/cara.glb` | Lámina («Cara», ~950 triángulos) y narices («Nariz_boton», «Nariz_respingona», «Nariz_ancha», 168 cada una) |

## Estilos

| Clave en `set_face` | Valores |
|---|---|
| `ojos` | `redondos`, `almendrados`, `grandes`, `felices` |
| `color_ojos` | cualquier `Color` |
| `tamano_ojos` | 1.0 = normal (0,8–1,2 queda bien) |
| `cejas` | `suaves`, `gruesas` (por defecto), `ninguna` (su color sigue al del pelo) |
| `boca` | `sonrisa`, `abierta`, `neutra`, `sorpresa`, `gato` |
| `nariz` | `boton`, `respingona`, `ancha`, `ninguna` |
| `rubor` | 0 a 1 |
| `pecas` | 0 a 1 (0,6 por defecto) |

```gdscript
hero.set_face({"ojos": "almendrados", "color_ojos": Color(0.2, 0.5, 0.3), "boca": "abierta"})
hero.get_face()  # lo que hay puesto, con las mismas claves (para guardarlo)
```

El personaje parpadea solo cada 2–5 s (`BLINK_TIME`, `BLINK_EVERY` en `hero_model.gd`).

## Volver a generar la lámina y las narices

Descomprime `art/personaje_tpose/personaje_mixamo.zip` en cualquier carpeta y, desde la raíz
del repositorio:

```
blender -b --factory-startup -P art/cara/crear_cara.py -- <carpeta>/personaje_mixamo.obj assets/models/cara/cara.glb
```

## Añadir estilos

- **Ojos o bocas nuevos:** en el shader. Cada estilo es una rama en `eye()` o `mouth()`,
  medida en metros desde el centro de la cara. Añade el nombre al final de `EYE_STYLES` o
  `MOUTH_STYLES` en `hero_model.gd`, en el mismo orden.
- **Narices nuevas:** una entrada más en `NOSES` de `crear_cara.py` (radios, giro de la
  punta y cuánto se hunde). Vuelve a generar y añade el nombre a `NOSE_STYLES`.
- **Posición de los rasgos:** `eye_spacing`, `eye_height` y `mouth_height` en el shader.

## Arreglo de la luz del cuerpo

Al hacer la cara salió que el OBJ en T-pose tenía las normales con Z arriba y las posiciones
con Y arriba, y Mixamo las conservó: la cara y el pecho salían oscuros con cualquier luz.
[`scripts/import/normales_mixamo.gd`](../../scripts/import/normales_mixamo.gd) las gira al
importar `personaje_mixamo.fbx`.
