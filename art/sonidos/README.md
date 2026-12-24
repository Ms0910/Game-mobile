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

- `espada.js`: la espada. `node art/sonidos/espada.js` vuelve a escribir `assets/sounds/espada/`.

| Archivo | Cuándo suena |
|---|---|
| `tajo_a`, `tajo_b`, `tajo_fuerte` | La hoja corta el aire (el fuerte, en el tercer tajo) |
| `golpe_cuerpo_*` | Da a alguien con armadura |
| `golpe_paja_*` | Da al muñeco |
| `choque_a`, `choque_b`, `parada` | Un golpe bloqueado, y uno devuelto justo a tiempo |
| `esquiva` | El paso rápido |
| `aviso` | El filo que canta cuando el rival va a atacar |
| `sacar`, `guardar` | Al sacarla y al guardarla |

Cuándo se tocan y a qué volumen, en `scripts/world/sword_sound.gd`.

- `ambiente.js`: lo que se oye en las cinco zonas del mapa. `node art/sonidos/ambiente.js` vuelve a escribir
  `assets/sounds/ambiente/`; con nombres detrás (`node art/sonidos/ambiente.js rana fondo_2`), solo esos.

| Archivo | Qué es |
|---|---|
| `fondo_0` … `fondo_4` | Lo que no para en cada zona, en estéreo y en bucle de 24 s |
| `pajaro`, `cuco`, `carpintero`, `bandada` | Claro del Alba y Bosque Viejo |
| `crujido`, `rama` | Troncos que se mecen y ramas que se parten |
| `rana`, `burbujas`, `chapuzon` | Ciénaga |
| `cuervo`, `alas`, `buho`, `lamento`, `campana` | Bosque de los Muertos (los cuervos, también en la Ciénaga) |
| `lava`, `erupcion`, `fuego` | Tierra Quemada (`fuego`, en bucle, el de los braseros) |

Dónde, cada cuánto y a qué volumen suenan, en `scripts/world/ambience.gd`.

- `piezas.js`: lo que usan todos (ruido, filtros, chispas, trueno, eco, escribir el archivo).
