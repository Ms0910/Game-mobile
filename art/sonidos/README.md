# Sonidos

Hechos por síntesis con un script: no hay grabaciones ni nada de terceros.

- `rayo.js`: el rayo de la varita. Desde la raíz del proyecto, `node art/sonidos/rayo.js` vuelve a escribir
  `assets/sounds/rayo/` (hacen falta Node y ffmpeg). Lo que distingue a cada rango (cuánto dura, chasquido, zumbido, trueno,
  golpe grave, eco y volumen) está en la tabla `RANKS`, al principio.

| Archivo | Cuándo suena |
|---|---|
| `toque_N_a`, `toque_N_b` | Un toque, a elegir al azar entre los dos |
| `carga_N` | Mientras se carga, en bucle |
| `listo_N` | Al llegar a la carga completa |
| `cargado_N` | El rayo cargado del todo |

Cuándo se tocan y a qué volumen, en `scripts/world/magic_sound.gd`.
