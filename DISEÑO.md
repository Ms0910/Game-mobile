# Reino Micelial — Documento de diseño

> Nombre provisional. Juego de **aventura y combate en tercera persona** para PC, hecho en **Godot 4**.
>
> Hasta diciembre de 2026 era un juego incremental de cosechar hongos (altar, gólems, tienda). Todo eso se quitó; está en
> el historial de git, en el commit `5b0a0f3` y anteriores.

## 1. Qué es ahora

Creas a tu personaje, lo equipas y peleas. De momento es un claro del bosque donde se prueban el personaje, el equipo y el
combate; la historia, el mapa y los objetivos están por decidir.

## 2. Cámara y controles

Tercera persona, con la cámara detrás del personaje. Los controles están en el [README](README.md).

## 3. El mapa

| Sitio | Qué hay | Dónde (`game_data.gd`) |
|---|---|---|
| Centro | Salida | `PLAYER_SPAWN` |
| Derecha | **Espejo**: cambia el aspecto | `MIRROR_POS` |
| Izquierda | **Muñeco de práctica** | `DUMMY_POS` |
| Norte, sobre tierra pisada | **Rival** humano | `RIVAL_POS` |

## 4. Equipo y estadísticas del personaje

Se abre con el botón **Equipo** de la barra de arriba. La cámara se pone delante del
personaje y lo encuadra entero entre los huecos de equipo. Debajo (móvil) o a la derecha
(PC) está la hoja con el detalle del objeto elegido, las **Estadísticas** y la **Mochila**.
Mientras está abierta el personaje no se mueve, el Espejo no se abre y el rival no ataca.
Se guarda al cerrarla.

**Huecos (7):** Cabeza, Collar, Capa / alas, Armadura (pecho y piernas, una pieza), Arma,
Anillo y Abalorio. Al tocar un hueco, la mochila enseña solo lo que va en él.

**Rarezas:** Común, Poco común, Rara, Épica y Legendaria (color del borde y del nombre).

**Estadísticas:**

| Grupo | Estadística | Base | Qué hace ahora |
|---|---|---|---|
| Combate | Vida, Ataque, Defensa, Crítico (%) | 100, 5, 0, 5 % | Ataque y Crítico deciden el daño que se hace; Defensa rebaja el que se recibe; Vida es lo que se aguanta (ver «Combate») |
| Movimiento | Velocidad (%) | +0 % | Más rápido al andar |

**Objetos (19, de dos a seis por hueco):** del gorro de hongo y la rama nudosa (comunes) a la
hoz de cristal (legendaria). Cualquier personaje empieza con la **armadura** (+5 defensa, +10 vida)
y el **espadón a dos manos** (+5 ataque) de iniciado puestos, y en la mochila el **arco** (+3 ataque,
+3 % crítico), la **varita** (+4 ataque) y siete comunes más. Las partidas de antes
(guardado v4) reciben los de iniciado en la mochila al cargarse. Todavía no hay forma de conseguir más en el juego: la API ya está
(`Game.add_gear`) para recompensas o botín.

**Modelos 3D:** los de iniciado se ven puestos (campo `model` de cada objeto; los demás aún no
tienen). La armadura es de cada cuerpo (`assets/models/equipo/`) y se mueve con sus huesos; el espadón
y el arco van a la espalda y la varita, en la mano derecha (`AdultModel.CARRY`). Cómo se hacen:
`art/meshy/README.md`.

Todo el contenido (huecos, rarezas, estadísticas, objetos y equipo inicial) está en
`scripts/game_data.gd`; la lógica, en `scripts/equipment.gd`.

## 5. Combate

### El muñeco

Un **muñeco de práctica** junto al claro (`GameData.DUMMY_POS`) para probar las armas de iniciado. Aguanta 150
de vida, enseña el daño y su barra, guarda las flechas clavadas, se cae al quedarse sin vida y se levanta solo. No da nada.

### El rival

Un humano (`Rival`) con el mismo cuerpo, armadura, espadón y tajos que el jugador. Espera en su sitio y:

- Ataca si te acercas a 5,5 m o le das. Anuncia cada golpe echando la espada atrás despacio, para poder apartarse, y
  encadena de uno a tres tajos.
- Un crítico o un golpe fuerte le corta el ataque.
- Si te alejas más de 11 m de su sitio, vuelve y recupera la vida.
- Sin vida cae, cuenta una **victoria** (se ve en el menú) y se levanta a los 4 s. Después te deja en paz hasta que te
  alejes y vuelvas, o le pegues.

Sus números están en `GameData.RIVAL`. Solo usa la espada.

### La vida del jugador

- La Defensa rebaja cada golpe: con 25 quitan la mitad (`Game.damage_taken`).
- A los 5 s sin recibir golpes se cura poco a poco.
- Sin vida cae, y se levanta a los 3 s con toda la vida. No se pierde nada.

### Las armas

| Arma | Al pulsar | Al mantener |
|---|---|---|
| Espadón | Tajo; se encadenan tres (×1, ×1, ×1,8) | Sigue encadenando |
| Arco | Flecha poco tensada (desde ×0,7) | Tensa hasta ×1,8 y dispara al soltar |
| Varita | Chispa (×1) | Carga un orbe que explota (×2,6) y sale al soltar |

- **Daño:** Ataque × lo de la tabla, ±15 %; los críticos quitan el doble (`Game.attack_damage`).
- **Apuntar:** con el ratón, a donde esté el puntero; con teclado o mando, hacia donde mira la cámara, con más ayuda.
- El arma sale de la espalda al atacar y vuelve a los 7 s sin usarla, con X o al abrir una pantalla.
- **Animaciones por código** (`hero_combat.gd`): cada movimiento es una lista de poses del arma y del tronco, y las
  manos la siguen. Se pueden cambiar por clips de Mixamo respetando cuándo corta (`cutting`) y cuándo dispara (`fired`).
- Las armas sin modelo 3D (rama nudosa, bastón, hoz) todavía no atacan. Falta el sonido.

- **Golpes y caídas** (`hero_react.gd`): el tronco cede hacia donde lo empujan; la caída y el levantarse también son por código.

Números en `GameData.ATTACKS`. `FighterCombat` sirve para cualquiera con el cuerpo del protagonista; a quién puede atacar lo dice
un grupo: `FighterCombat.FOES` (muñeco y rival) o `FighterCombat.HEROES` (el jugador).

## 6. Creación y guardado

- **Creación de personaje** al empezar una partida: nombre (2 a 16 letras; vale cualquier
  idioma, con números, espacios, guiones y apóstrofos) y aspecto, con el personaje en 3D
  que se gira arrastrando y un encuadre de cara o de cuerpo entero. Hay nombre y aspecto
  al azar. Hasta pulsar «Comenzar» solo se edita una copia: no se guarda nada a medias.
- **Guardado automático** cada 10 s, al derribar al rival, al crear el personaje, al
  salir del Espejo y al salir. Se escribe en un archivo temporal que
  luego sustituye a la partida, y la partida anterior queda como copia: si un guardado
  se corta (batería, cierre forzado) se carga la copia.
- **Versiones del guardado:** cada partida lleva `version` (ahora la 6). Al cambiar el formato se migra en vez de borrar:
  las de la época de los hongos conservan el personaje y el equipo, y queda una copia tal cual en `save.v5.json`.

## 7. Arte

- **Personajes:** hombre y mujer adultos (`adult_model.gd`), con cuerpos, peinados, armadura y armas de Meshy. Cómo se
  hacen: `art/adulto/` y `art/meshy/README.md`.
- **Anteriores:** Amanita, el Espíritu del Hongo (`art/amanita/`, [ficha](docs/arte/ficha_protagonista.png)), y el muñeco de
  Mixamo siguen en el proyecto, sin usar.

### Resto del mundo

Los árboles, las rocas y el muñeco siguen con formas simples en
`scripts/world/props.gd`. Para la versión final:

- Modelos low-poly propios (Blender) o packs con licencia libre CC0
  (por ejemplo Kenney o Quaternius) como base.
- Paleta: verdes azulados del bosque y violetas mágicos.
- El estilo y los personajes son originales; no se copia el aspecto de otros juegos.

## 8. Lo siguiente (ideas)

1. Decidir la premisa, el nombre y los objetivos.
2. Rivales con arco y con varita, y varios a la vez.
3. Esquivar o bloquear.
4. Botín: conseguir equipo al ganar.
5. Sonido.

## 9. Arquitectura técnica

```
project.godot              Configuración (renderer Compatibility)
scenes/boot.tscn           Arranque: va a la creación de personaje o al bosque
scenes/character_creation.tscn  Creación de personaje
scenes/main.tscn           El bosque (nodo World)
scripts/
  boot.gd                  Script del arranque
  scenes.gd                Rutas de las escenas
  game_data.gd             Contenido, números y posiciones del mapa
  game_state.gd            Autoload «Game»: personaje, equipo, victorias y guardado (sin nada visual)
  character_profile.gd     El personaje: nombre y aspecto, validación y formato de guardado
  equipment.gd             Equipo: mochila, objetos puestos, bonos de estadísticas y guardado
  ui_theme.gd              Tema visual de la interfaz
  world/
    world.gd               Construye el escenario y gestiona las interacciones
    player.gd              El jugador: movimiento, vida y golpes que recibe
    hero_model.gd          Modelo de los personajes: qué se ve y qué animación toca
    adult_model.gd         El cuerpo adulto en uso: ropa, armas, cara y gestos
    hero_combat.gd         Ataques del protagonista adulto: poses, tronco, pies y manos en el arma
    hero_react.gd          Encogerse por un golpe, caer y levantarse
    fighter_combat.gd      Qué hace el ataque con cada arma, a quién da y cuánto quita
    rival.gd               Rival humano: cuándo se acerca, ataca y se retira
    training_dummy.gd      Muñeco de práctica
    health_bar.gd          Barra de vida flotante
    projectile.gd          Flechas y hechizos en el aire
    bow.gd                 Arco con cuerda que se tensa, y la flecha
    combat_fx.gd           Números de daño, chispas, explosión y estela
    spirit_model.gd        Modelo provisional del protagonista (si falta el .glb)
    props.gd               Piezas 3D provisionales (formas simples)
  ui/
    hud.gd                 Interfaz: vida, Espejo, menú, avisos
    character_creation.gd  Pantalla de creación: vista previa 3D, nombre y aspecto
    appearance_editor.gd   Filas ◀ valor ▶ del aspecto (creación y Espejo)
    character_panel.gd     Pantalla del personaje: huecos de equipo, estadísticas y mochila
    joystick.gd            Joystick táctil flotante
docs/arte/                 Ficha del protagonista y especificaciones de arte
art/amanita/               Fuente del protagonista: script de Blender, .blend, .glb y renders
assets/models/             Modelos que usa el juego (.glb)
tests/
  run_tests.gd             Pruebas del personaje, el equipo, el daño y el guardado
  world_smoke_test.gd      Prueba del mundo 3D: movimiento, Espejo, equipo, muñeco y rival
  character_creation_test.gd  Prueba de la pantalla de creación de personaje
```

Lo que se guarda vive en `game_state.gd`, separado del mundo 3D, para poder probarlo
sin pantalla y equilibrar números editando solo `game_data.gd`.
