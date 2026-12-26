# Sonidos

Hechos por síntesis con un script: no hay grabaciones ni nada de terceros.

- `rayo.js`: el rayo de la varita. Desde la raíz del proyecto, `node art/sonidos/rayo.js` vuelve a escribir
  `assets/sounds/rayo/` (hacen falta Node y ffmpeg o, si no está, Blender: `BLENDER`, en `piezas.js`). Lo que distingue a cada rango (cuánto dura, chasquido, zumbido, trueno,
  golpe grave, eco y volumen) está en la tabla `RANKS`, al principio.

| Archivo | Cuándo suena |
|---|---|
| `toque_N_a`, `toque_N_b` | Un toque, a elegir al azar entre los dos |
| `carga_N` | Mientras se carga, en bucle |
| `listo_N` | Al llegar a la carga completa |
| `cargado_N` | El rayo cargado del todo |

Cuándo se tocan y a qué volumen, en `scripts/world/magic_sound.gd`.

- `hechizos.js`: los de los poderes de las tres clases, en `assets/sounds/hechizos/`; con nombres detrás, solo esos. Cada uno se llama como su
  poder (`GameData.SPELLS`), y los hay de más para cuando algo estalla: `brasa_estalla`, `egida_rota`, `vortice_cierra` y
  `estrella_a` y `_b`. Los toca `scripts/world/spells.gd`.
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
| `rio`, `cascada` | El agua que corre, en bucle de 12 s |

Dónde, cada cuánto y a qué volumen suenan, en `scripts/world/ambience.gd`.

- `pasos.js`: cuatro pisadas de cada suelo (`hierba`, `tierra`, `hojas`, `barro`, `agua`, `ceniza`) en `assets/sounds/pasos/`.
  Cuándo suenan, en `scripts/world/footsteps.gd`.
- `nado.js`: las brazadas, la zambullida, el agua al flotar y al salir, en `assets/sounds/agua/`. Los toca `scripts/world/water_fx.gd`.
- `avisos.js`: subir de nivel, cumplir una misión, el jefe, su golpe al suelo, encender una hoguera y las monedas. Escribe
  `assets/sounds/avisos/`; cuándo suenan, `scripts/world/chime.gd`.
- `arco.js`: el arco (`tensar`, `soltar_*`) y dónde se clava la flecha (`cuerpo_*`, `paja_*`, `suelo_*`), en
  `assets/sounds/arco/`. Los toca `scripts/world/bow_sound.gd`.
- `voces.js`: el esfuerzo de los golpes, el dolor y la caída, de hombre y de mujer, en `assets/sounds/voces/`. Los toca
  `scripts/world/voice.gd`.
- `musica.js`: una pieza por zona (`zona_0` … `zona_4`), la del jefe y una de combate que ahora no suena, en `assets/sounds/musica/`. Con
  nombres detrás, solo esas. Tarda cerca de un minuto. Todas parten del tema del Claro, que se va haciendo más oscuro. Las
  notas están escritas en `SONGS`; cuándo suena cada una, en `scripts/world/music.gd`.

- `piezas.js`: lo que usan todos (ruido, filtros, chispas, trueno, eco, escribir el archivo).
