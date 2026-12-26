# Reino Micelial

Juego de **aventura y combate en tercera persona** para **PC**, hecho con **Godot 4.7**.
Crea tu personaje, elige su clase (guerrero, arquero o hechicero), equípalo y pelea contra un muñeco de práctica o un rival humano.

El diseño completo está en [DISEÑO.md](DISEÑO.md).

## Cómo abrirlo

1. Descarga **Godot 4.7** (versión estándar, no hace falta la de .NET): <https://godotengine.org/download>
2. Abre Godot → **Importar** → elige la carpeta de este repositorio (`project.godot`).
3. Pulsa **F5** (o el botón ▶) para jugar en el ordenador.

**Controles:**

| | |
|---|---|
| Moverse | WASD, flechas, stick izquierdo o cruceta del mando (el clic izquierdo no mueve) |
| Girar la cámara | Clic derecho y arrastrar, stick derecho, o Q/E (la cámara rodea al personaje; R/F para inclinar) |
| Acercar / alejar | Rueda del ratón |
| Saltar | **Espacio** o botón **A** del mando |
| Nadar | Entra andando donde cubre: nada solo, y parado se queda a flote. Nadando no se pelea, ni se salta, ni se recoge nada |
| Atacar | **Clic izquierdo**, **J** o botón **X** del mando; mantén para encadenar tajos (guerrero), tensar el arco (arquero) o cargar la varita (hechicero) |
| Bloquear (el guerrero) | Mantener **V** o **K**, o **LB** del mando; justo a tiempo, para el golpe del todo y hace tambalearse al rival |
| Esquivar | **Mayús** o **L**, o **RB** del mando: un paso rápido hacia donde andas, o hacia atrás si estás quieto |
| Sacar / guardar el arma | **X** o botón **Y** del mando |
| Recoger, hablar y descansar | **G**, botón **B** del mando o el botón que sale en pantalla |
| Ficha del personaje | **C** o botón **Atrás** del mando: arrastra para girarlo, rueda para acercarlo, clic derecho o doble clic para ponerse o quitarse algo, **X** para sacar el arma |
| Barra de habilidades | **1** a **0**, o clic en su casilla (mantén para bloquear o cargar) |
| Poderes de tu clase | Su número en la barra. Los que se ponen en el suelo: mantén la tecla para mover el círculo con el ratón y suéltala para lanzarlo |
| Libro de poderes | **H**, o el libro del ala derecha: elige un poder y pulsa un número, o arrástralo a su casilla; clic derecho en la casilla, o arrastrarlo fuera, lo quita |
| Plegar o desplegar las alas | Clic en la cabeza del dragón |
| Menú | Botón ≡, **Esc** o **Start** del mando |
| Pantalla completa | **F11** o **Alt+Intro** |

**Pantalla:** se abre en una ventana de 1280×720 que se puede redimensionar (la interfaz está dibujada para 1600×900).

## Pruebas

Se ejecutan sin pantalla:

```bash
# Personaje, clases, equipo, daño y guardado (también las partidas de antes de las clases)
godot --headless --path . -s res://tests/run_tests.gd

# Mundo 3D: movimiento, cámara, Espejo, equipo, muñeco y rival
# (al final, «-- aspecto» o «-- combate» hace solo esa mitad)
godot --headless --path . --fixed-fps 60 -s res://tests/world_smoke_test.gd

# Creación de personaje: clase, nombre, aspecto, vista previa, encuadre y paso al bosque
# (al final, «-- arquero» acaba empezando con esa clase)
godot --headless --path . --fixed-fps 60 -s res://tests/character_creation_test.gd

# El cuerpo al atacar con la espada, el arco y la varita: pasos hacia cualquier lado sin resbalar y sin dejar de apuntar
# (al final, «-- femenino grande varita» hace solo ese cuerpo y esa arma)
godot --headless --path . --fixed-fps 60 -s res://tests/aim_test.gd

# Espada: con los cuatro cuerpos, las dos manos siguen en el mango durante todo el combo y el tronco no va rígido
godot --headless --path . --fixed-fps 60 -s res://tests/sword_test.gd

# Botín: el rival lo suelta al morir y los cuatro cuerpos lo recogen (al final, «-- gesto» o «-- mundo» hace solo esa mitad)
godot --headless --path . --fixed-fps 60 -s res://tests/loot_test.gd

# Sonido y opciones: una pisada por paso y según el suelo, el arco, las voces, la música de cada momento y las opciones
godot --headless --path . --fixed-fps 60 -s res://tests/sound_test.gd
# Hogueras, mercader, monedas y personajes
godot --headless --path . --fixed-fps 60 -s res://tests/camp_test.gd

# Equipo: cada objeto se ve puesto con los cuatro cuerpos, y la capa no atraviesa la espalda
godot --headless --path . --fixed-fps 60 -s res://tests/gear_test.gd

# Fluidez con la espada: corriendo, atacando y volviendo a correr, nada da tirones (a 74 fotogramas a propósito)
godot --headless --path . --fixed-fps 74 -s res://tests/fluid_test.gd

# Carrera: el pie que pisa no patina a ninguna velocidad, y arrancar, girar y parar no da tirones
godot --headless --path . --fixed-fps 60 -s res://tests/stride_test.gd

# Impacto y esquiva: al dar, los dos se quedan clavados un instante, y se esquiva hacia los cuatro lados sin resbalar ni dar tirones
godot --headless --path . --fixed-fps 60 -s res://tests/impact_test.gd

# Salto: también atacando y en guardia, sin tirones en las piernas (con los cuatro cuerpos)
godot --headless --path . --fixed-fps 60 -s res://tests/jump_test.gd

# Nadar: los cuatro cuerpos cruzan el río sin tirones, bajo el puente se pasa, y los enemigos se quedan en la orilla
# (al final, «-- cuerpos» o «-- agua» hace solo esa mitad)
godot --headless --path . --fixed-fps 60 -s res://tests/swim_test.gd

# Sacar y guardar la espada y el arco, parado y corriendo: ni las manos, ni los codos ni el arma dan tirones
godot --headless --path . --fixed-fps 60 -s res://tests/draw_test.gd

# Arquero de hueso: avisa antes de soltar, se le puede esquivar, retrocede de cerca, no dispara al dejar la pelea, y se mueve como
# un muerto (cojea sin patinar, a tirones, y cae de bruces)
godot --headless --path . --fixed-fps 60 -s res://tests/archer_test.gd

# Entorno: los modelos cargan, la ciudad está cerrada y se pasa por sus puertas, hay bosque y claros, y el puente cruza el río sin escalones ni mojarse; quien no nada, solo pasa por él
godot --headless --path . -s res://tests/scenery_test.gd

# Físicas: los troncos paran flechas y hechizos, los caídos no estorban, y los muelles van igual a cualquier número de fotogramas
godot --headless --path . --fixed-fps 60 -s res://tests/physics_test.gd

# Preparación del mundo: el maniquí se prueba todo el equipo, y el juego sigue al acabar
godot --headless --path . --fixed-fps 60 -s res://tests/warm_up_test.gd

# Barra de habilidades: las alas, los números, la recarga y los accesos
godot --headless --path . --fixed-fps 60 -s res://tests/action_bar_test.gd

# Poderes del hechicero y el libro de las tres clases: lo que hace cada uno, la energía, el círculo y cambiar la barra
# (al final, «-- fuego control» hace solo esas partes: base, fuego, control, luz, libro)
godot --headless --path . --fixed-fps 60 -s res://tests/spells_test.gd

# Poderes del guerrero y del arquero (partes: espada1, espada2, espada3, arco1, arco2, arco3, arco4)
godot --headless --path . --fixed-fps 60 -s res://tests/powers_test.gd
```

Las pruebas no escriben en la partida real (la de guardado usa
`user://prueba_guardado.json`).

## Exportar

En Godot: **Editor → Gestionar plantillas de exportación → Descargar**, y luego
**Proyecto → Exportar**:

- **Windows / macOS / Linux:** añade el preset *Windows Desktop* (o *macOS* / *Linux*)
  y exporta. En Windows sale un `.exe`; activa **Embed PCK** para que el juego entero
  quede en un solo archivo. Solo hacen falta las plantillas de exportación.

`export_presets.cfg` está en `.gitignore`: cada uno crea sus presets en su equipo.

Guía oficial: <https://docs.godotengine.org/es/4.x/tutorials/export/index.html>

## Dónde cambiar cosas

- **Clases:** `CLASSES` en `scripts/game_data.gd`: arma, estadísticas al empezar («stats») y por nivel («growth»), energía, movimientos,
  barra y equipo con los que empieza, y lo que se lee al elegirla. Qué arma puede llevar cada una lo dice su modelo («weapon»,
  `GameData.can_wear`) y lo hace cumplir `Equipment.equip`, por donde pasa todo lo que se equipa. En las pruebas, `TestDresser.arm`
  (`tests/dresser.gd`) pone cualquier arma cambiando la clase
- **Números y posiciones del mapa:** `scripts/game_data.gd`. Zonas (nivel, luz, niebla y límites), `ZONES`; qué crece en cada
  una, `PLAN` en `scripts/world/planting.gd`; relieve y caminos, `art/mapa/README.md`. Luces, `_light_up`
  en `scripts/world/scenery.gd`; partículas, niebla baja y rayos, las listas de `scripts/world/air.gd`; pájaros,
  `scripts/world/birds.gd`. Al probar desde el editor, las teclas
  6, 7, 8, 9 y 0 llevan al principio de cada zona
- **La ciudad y los sitios con historia:** dónde va cada casa, `scripts/world/city.gd`; granjas, ruinas, santuario y demás,
  `scripts/world/landmarks.gd`; lo que dicen las estelas, `MEMORIES` en `scripts/game_data.gd`; los modelos y sus texturas, `art/ciudad/README.md`.
  El empedrado se dibuja en `assets/shaders/suelo.gdshader`, con las mismas medidas que `city.gd`. Tras cambiarlos, pasa `tests/scenery_test.gd`
- **Gráficos:** el juego dibuja con Forward+ (Vulkan o Direct3D 12). La luz, la niebla y los efectos de cada zona, `ZONES` y
  `scripts/world/atmosphere.gd`; qué efectos lleva cada calidad, `QUALITY` en `scripts/settings.gd`. En un equipo sin Vulkan,
  Godot pasa solo a OpenGL y se ve más sencillo
- **Con qué se choca y qué para los disparos:** las capas, en `scripts/world/layers.gd`; el grosor de cada árbol o roca, «solid» (al
  andar) y «trunk» (los disparos) en `KINDS`, en `scripts/world/scenery.gd`
- **Rival:** vida, daño, ritmo y distancias en `RIVAL`, en `scripts/game_data.gd`; cómo se comporta, en `scripts/world/rival.gd`
- **Protagonista:** modelos de Meshy AI aligerados (~30k triángulos,
  texturas de 1024 px), en `scripts/world/hero_model.gd`. Cuál se usa lo elige
  `CURRENT` en ese archivo:
  - `"adulto"` (el actual): hombre y mujer adultos, vestidos y con animaciones, hechos con los datos
    CC0 de MakeHuman. Lo maneja `scripts/world/adult_model.gd` y se construye con `art/adulto/` (ver su
    README). Los demás se conservan y vuelven cambiando `CURRENT` en `scripts/world/hero_model.gd`.
  - `"mixamo"` (el anterior): personaje en T-pose riggeado en Mixamo, con animaciones
    de reposo, caminar, correr y saltar (al celebrar), en `assets/models/personaje/`.
    Las animaciones de cada modelo se declaran en `ANIMATIONS`; el resto del pack de
    Mixamo (giros y desplazamientos laterales) está en `art/personaje_tpose/mixamo_extra/`.
  - `"base"`: muñeco base sin esqueleto (`assets/models/protagonista_base.glb`).
  - `"amanita"`: Amanita sin esqueleto (`assets/models/amanita_meshy.glb`).

  Los modelos sin esqueleto se animan por código moviendo el cuerpo entero. El modelo
  anterior de Blender sigue en `art/amanita/`; ver [docs/arte/README.md](docs/arte/README.md)
- **Cuerpo al atacar (espada, arco y varita):** pasos, cadera e inclinación del tronco, por código, en
  `scripts/world/hero_stride.gd` (constantes al principio). Los brazos y el arma, en `scripts/world/hero_combat.gd`;
  los hechizos de la varita (guardia de duelo, cuatro toques encadenados, cargar y lanzar), en `scripts/world/wand_moves.gd`:
  cada complexión los hace a su manera (`STYLES`: la masculina, a golpes; la femenina, con la muñeca), en los mismos tiempos.
  El tronco va suelto, vértebra a vértebra, y se mece en guardia: `LOOSE` en `hero_combat.gd` y «alive» en `STYLES`.
- **Rayo de la varita (el ataque del hechicero):** a qué da y cómo se ve, en `scripts/world/magic_bolt.gd` (constantes al
  principio) con los shaders `rayo`, `destello` y `onda` de `assets/shaders/`. Alcance, daño y carga, en
  `GameData.ATTACKS`. Tiene cinco rangos (`GameData.BOLT_RANKS`), cada uno con su color y su forma (`MagicBolt.RANKS`): al
  probar el juego, **Ctrl + 1 a 5** cambia de rango (no en el exportado). Jugando, sube con el nivel.
  Cómo suena cada rango, en `scripts/world/magic_sound.gd` (volúmenes) y `art/sonidos/` (el script que hace los sonidos).
- **Poderes:** de qué clase es cada uno («class»), sus números (nivel, energía, recarga, daño, alcance y radio) y sus textos, en
  `GameData.SPELLS`; la energía, en «energy» de cada clase. Lo que hace y cómo se ve cada uno, en `scripts/world/sword_powers.gd` (guerrero),
  `bow_powers.gd` (arquero) y `spells.gd` (hechicero, y lo que comparten); lo que dejan puesto (arder, frío y raíces), en
  `scripts/world/ailments.gd`; los shaders, `sello`, `orbe`, `egida` y `vortice`. Para uno nuevo: su ficha en `SPELLS`, un caso en
  el `launch` de su clase, su emblema (`art/barra/README.md`) y su sonido (`art/sonidos/hechizos.js`). El gesto se elige con «move»
  (`SwordMoves.POWERS` o `WandMoves`; con el arco, siempre tensar).
  Al probar el juego, **Ctrl + H** los enseña todos (no en el exportado). Tras cambiarlos, pasa `tests/spells_test.gd` y `tests/powers_test.gd`
- **Libro de poderes:** `scripts/ui/spell_book.gd` y el pergamino, `assets/shaders/libro.gdshader`
- **Sonido ambiente:** qué suena en cada zona, cada cuánto, desde dónde y a qué volumen, en `scripts/world/ambience.gd`
  (`BEDS` y `CALLS`, al principio). Los sonidos se hacen con `art/sonidos/ambiente.js`. Sale por el bus «Ambiente»
  (`default_bus_layout.tres`): su volumen sube o baja todo a la vez.
- **Creación de personaje:** la primera vez (o tras «Reiniciar partida») el juego empieza
  en `scenes/character_creation.tscn` (`scripts/ui/character_creation.gd`): clase
  (`scripts/ui/class_page.gd`), aspecto y nombre, con el personaje en 3D vestido y armado como su clase. El claro
  donde está de pie, sus luces y el gesto de cada clase, `scripts/ui/creation_stage.gd`. La escena de arranque, `scenes/boot.tscn`, decide si
  se va ahí o directo al bosque. El nombre (2 a 16 letras) y sus reglas están en
  `scripts/character_profile.gd`.
- **Pelo y cara del protagonista:** se generan con los scripts de `art/pelo/` y `art/cara/`
  (ver sus README). Se eligen al crear el personaje y luego se cambian en el **Espejo**,
  el círculo azul a la derecha de la salida: complexión (masculina o femenina), constitución
  (normal o grande, más alta y musculosa; las dos se combinan), peinado (los de hombre son corto,
  ondulado, afro, cresta, degradado, texturizado, bohemio, guerrero, vikingo, mohicano y calvo; los de mujer, cascada,
  lisa, paje, amazona, trenza al hombro y corona trenzada), color del pelo, color de piel, pecas, cejas, ojos,
  color de ojos, nariz, boca, barba (solo con la complexión masculina: de tres días, bigote,
  perilla, corta, completa, larga o de mago) y orejas (humanas, puntiagudas o de elfo; las de elfo van bien con las cejas de
  elfo). Los dos sitios usan el
  mismo editor, `scripts/ui/appearance_editor.gd`, dividido en ventanas: Cuerpo, Piel (color y pecas), Marcas (la del micelio, su color y la cicatriz; solo con el adulto), Pelo (con la
  barba), Ojos (con las cejas) y Cara; los estilos se pasan con flechas y los colores se eligen de una fila de muestras. La cámara
  enseña el cuerpo entero en la ventana Cuerpo y la cara en las demás. Qué rasgos van
  en cada ventana se cambia en `WINDOWS`, en ese archivo. Los colores que se pueden elegir están en
  `HAIR_COLORS`, `SKIN_COLORS` y `EYE_COLORS` de `scripts/game_data.gd`.
- **Partida guardada:** `user://save.json` (en Windows,
  `%APPDATA%\Godot\app_userdata\Reino Micelial\`), con su copia `save.bak.json`. El formato
  y la migración entre versiones están en `scripts/game_state.gd` (`SAVE_VERSION`).
- **Mirada, manos y alcance del protagonista:** `scripts/world/hero_gestures.gd` (posturas de la mano en
  `HANDS`); qué mira en el bosque, `_update_look` en `scripts/world/world.gd`
- **Movimientos de la espada y el arco:** `scripts/world/sword_moves.gd` y `MOVES` en `scripts/world/hero_combat.gd` (por dónde pasa el arma,
  cómo acompaña el cuerpo y cuándo corta). Cómo se cierra la mano en la espada: `SWORD_GRIP` en
  `scripts/world/adult_model.gd` y las posturas `mango` y `mango_mujer` de `HANDS`. Cada tajo empieza con la velocidad que ya
  traía la hoja; lo que se mueve al correr está en `RUN_*`.
  La soltura del tronco está en `COIL_*` (cadera, cintura, pecho y hoja llegan una detrás de otra) y el balanceo en guardia,
  en `SWAY*` y `SHIFT*`. Los tajos de cada cuerpo están en `sword_moves.gd` (la mujer pelea de perfil, con otra guardia y otro combo) y
  la distancia a la que se queda del enemigo, en `MELEE_GAP` y `KEEP*` de `fighter_combat.gd`. Tras cambiarlos, pasa `tests/sword_test.gd` y `tests/fluid_test.gd`.
  Lo rápido que el cuerpo coge velocidad y frena, `PICK_UP` en `scripts/world/player.gd`
- **Cómo se nota un golpe:** el sonido de la espada, en `scripts/world/sword_sound.gd`; cómo cede el cuerpo, en
  `scripts/world/hero_react.gd`; hacia dónde empuja cada tajo, `ways` en `sword_moves.gd`; y cuánto se tambalea el rival,
  `stagger` en `RIVAL` (`scripts/game_data.gd`)
- **Opciones:** lo que vale cada una de entrada y lo que cambia cada calidad, `scripts/settings.gd`; la pantalla,
  `scripts/ui/options_panel.gd`
- **Pisadas, arco, voces y música:** cuándo y a qué volumen, en `scripts/world/footsteps.gd`, `bow_sound.gd`, `voice.gd` y
  `music.gd`; los sonidos, en `art/sonidos/`
- **Ficha del personaje:** lo que sale en ella, `scripts/ui/character_panel.gd`; el visor en 3D (luces, fondo y encuadre),
  `scripts/ui/hero_stage.gd`; la espada de la vida y la energía, `_build_life` en
  `scripts/ui/hud.gd` y `assets/shaders/espada.gdshader`; colores y letra, `scripts/ui/iron_theme.gd`; el marco, `assets/shaders/marco.gdshader`; y los iconos,
  `art/iconos/README.md`
- **Cómo se ve el equipo:** colores y hojas de armas y armaduras, `scripts/world/gear_look.gd`; cascos, colgantes, capas, alas
  y demás, `scripts/world/hero_gear.gd`; el peso y el vuelo de las capas, `scripts/world/hero_cape.gd`
- **Bloquear, parar y esquivar:** cuánto protege, los tiempos y cada cuánto se puede, `DEFENSE` en `scripts/game_data.gd`; la
  postura, «bloqueo» en `sword_moves.gd`
- **Los enemigos:** quiénes son, su aspecto y sus números, `ENEMIES` en `scripts/game_data.gd`; dónde está cada uno y de qué
  nivel, `ENEMY_SPOTS`; lo que sueltan, `LOOT` (el objeto sale con el nivel del que lo suelta). Solo tienen cuerpo los que están
  cerca del jugador (`FAR` y `GONE` en `scripts/world/rival.gd`)
- **Los que pelean con arco:** `"weapon": "arco"` en su entrada de `ENEMIES`; las distancias que guardan, `keep`, y lo que aguantan
  antes de soltar, `hold`; cómo pelean, `_shoot` en `scripts/world/rival.gd`. Los que no son personas llevan `being`: otra malla con
  los mismos huesos, de `assets/models/enemigos/` (cómo se hizo el esqueleto, en `art/meshy/README.md`). Su manera de moverse es
  `scripts/world/hero_undead.gd`: lo encorvado (`HUNCH`, `CROOKED`), la cojera (`LEGS`), los tirones (`LURCH`, `HEAVE`), los brazos
  (`ARMS`, `DANGLE`) y los espasmos (`TWITCH`)
- **Niveles:** lo que cuesta subir y lo que da cada enemigo, `XP`; lo que se gana, «growth» y «energy» de cada clase; lo que crecen los enemigos,
  `FOE_GROWTH`; y los objetos, `GEAR_GROWTH` (todo en `scripts/game_data.gd`). Cada `LEVELS_PER_BOLT` niveles sube la varita de rango
- **Misiones:** la lista, en orden, con lo que piden y lo que dan, `MISSIONS` en `scripts/game_data.gd`; la que se repite al
  final, `LAST_MISSION`; cómo avanzan, `mission_event` en `scripts/game_state.gd`
- **El jefe final (Rey de Ceniza):** `rey` en `ENEMIES` (el golpe al suelo, `quake`; la furia a media vida, `rage`) y su sitio,
  `BOSS`; cómo pelea, `_pound` en `scripts/world/rival.gd`
- **Historia y personajes:** lo que dicen, su aspecto y dónde están, `PEOPLE` y `MISSIONS` en `scripts/game_data.gd`.
- **Hogueras:** dónde están, `CAMPFIRES` en el mismo archivo. **Monedas y tienda:** `COINS` y `SHOP`.
- **Árboles, rocas y matas:** cuáles salen en cada zona, cuántos y lo juntos que van, `PLAN` en `scripts/world/planting.gd`; de dónde salen
  los modelos y cómo se cambian, `art/meshy/README.md`. **Río, laguna y puente:** `WATERS` y `BRIDGE` en `scripts/world/river.gd`.
- **Nadar:** la velocidad, `GameData.SWIM_SPEED`; desde dónde se nada y cuánto frena el agua, las constantes de `scripts/world/body_motion.gd`; la
  brazada, el batido y el flotar, las tablas de `scripts/world/hero_swim.gd`; ondas, espuma y sonidos, `scripts/world/water_fx.gd`.
  Tras cambiarlos, vuelve a hacer el relieve (`art/mapa/README.md`) y pasa `tests/scenery_test.gd`
- **Avisos sonoros** (subir de nivel, misión, hoguera, monedas, jefe): `scripts/world/chime.gd` y `art/sonidos/avisos.js`
- **Lo listo que es el rival:** cada cuánto bloquea o se aparta y lo que tarda en reaccionar, `wits` en `RIVAL`
  (`scripts/game_data.gd`); qué hace en cada momento, `scripts/world/rival.gd`
- **Cómo corre el protagonista:** `STYLES` en `scripts/world/hero_run.gd`, uno por complexión y constitución (ritmo,
  zancada, inclinación, bote, balanceo de la cadera, brazos, muñecas); la soltura, en `LATE` (lo que tarda el movimiento en
  llegar a cada parte) y `UNEVEN`. El pie que pisa va siempre a la velocidad del cuerpo. Tras
  cambiarlo, pasa `tests/stride_test.gd`
- **Recoger el botín:** cómo se agacha cada complexión y los tiempos, en `STYLES` y las constantes de
  `scripts/world/hero_pickup.gd`; qué suelta cada enemigo y con qué probabilidad, `LOOT` en `scripts/game_data.gd`; el
  saquito y su luz, `scripts/world/loot_drop.gd`. Tras cambiarlo, pasa `tests/loot_test.gd`
- **Expresiones del protagonista:** `MOODS` en `scripts/world/hero_face.gd`. **Rebote del faldón, las coletas y la
  trenza:** `SKIRT` y `HAIR` en `scripts/world/hero_springs.gd`
- **Aspecto de las piezas 3D sencillas** (muñeco, letreros…): `scripts/world/props.gd`
- **Cámara (tercera persona):** constantes al principio de `scripts/world/world.gd`
- **Lo que pesan los golpes:** lo que se quedan clavados los dos, `bite` en `GameData.ATTACKS` y las constantes `…_HOLD` de
  `scripts/world/fighter_combat.gd`; lo que cede el cuerpo, `scripts/world/hero_react.gd`; el tirón de la cámara, `KICK` y `PUNCH` en `world.gd`
- **Movimiento de la esquiva:** `scripts/world/hero_dodge.gd`
- **Movimiento del salto** (altura, lo que dura, piernas y brazos): `scripts/world/hero_jump.gd`
- **Que no dé tirones al pelear o equiparse:** al entrar en el mundo, `scripts/world/warm_up.gd` lo dibuja todo una vez detrás de
  un telón. El equipo, los enemigos y los sonidos nuevos entran solos; un efecto nuevo se añade en `_show_effects`. La caché de shaders
  de Godot, que se quitó cuando el juego iba con OpenGL (con una tarjeta AMD tardaba más en leerla que en no tenerla), vuelve a estar puesta con Forward+
- **Barra de habilidades:** lo que hay al empezar, «bar» de cada clase en `scripts/game_data.gd` (lo que ponga el jugador, `Game.skill_bar`, se guarda); las habilidades, `SKILLS`; y los accesos de las
  alas, `SYSTEMS` (los que aún no están en el juego llevan `ready: false` y salen apagados). Para una habilidad nueva: su ficha en
  `SKILLS`, lo que hace en `World._use_skill` y cuándo se puede en `Player.skill_state`. Para un acceso nuevo o al terminar uno: `SYSTEMS` y
  `Hud.open_system`. Lo que tardan las alas, `FOLD_TIME` en `scripts/ui/action_bar.gd`, y su tamaño, `SCALE` (el de la vida, `LIFE_SCALE` en `hud.gd`). El dibujo se hace con Blender: `art/barra/README.md`.
  Tras cambiarlo, pasa `tests/action_bar_test.gd`
- **Interfaz:** `scripts/ui/hud.gd` y `scripts/ui_theme.gd`
