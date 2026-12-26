# Reino Micelial — Documento de diseño

> Nombre provisional. Juego de **aventura y combate en tercera persona** para PC, hecho en **Godot 4**.
>
> Hasta diciembre de 2026 era un juego incremental de cosechar hongos (altar, gólems, tienda). Todo eso se quitó; está en
> el historial de git, en el commit `5b0a0f3` y anteriores.

## 1. Qué es ahora

Creas a tu personaje, lo equipas y peleas. Se empieza en el patio de la Ciudad del Alba, donde se prueban el personaje, el equipo y el combate, y
de la ciudad salen cuatro caminos hacia los cuatro mapas.

## 2. Cámara y controles

Tercera persona, con la cámara detrás del personaje. Los controles están en el [README](README.md).

## 3. El mapa

Mide 2.048 × 2.048 m. En el centro está la **Ciudad del Alba** y de ella salen cuatro caminos, uno por puerta, hacia los cuatro mapas.
Cada camino cruza primero el claro que rodea la ciudad (enemigos de nivel 1 a 5) y, a unos 340 m del centro, pasa la sierra y entra en su
zona. De la plaza al final de cada uno hay unos 880 m.

| Zona | Nivel | Por dónde | Cómo es | Lo que cuenta |
|---|---|---|---|---|
| Ciudad del Alba | 1–5 | Centro | Plaza con el Árbol Madre, casas, muralla y prados con granjas | Lo que queda en pie, siete inviernos después del fuego |
| 1. Bosque Viejo | 6–10 | Puerta norte | Pinar con raíces que cruzan el camino, un río ancho y un santuario | De dónde salió la semilla, y lo que vino a buscar la guardia del rey |
| 2. Ciénaga de la Niebla | 11–15 | Puerta oeste | Lagunas oscuras, un terraplén entablado, mangles, niebla y farolillos | El pueblo que se tragó el agua al hundirse el suelo |
| 3. Bosque de los Muertos | 16–20 | Puerta este | Noche de luna, un campo de espadas, cementerio, una nave sin techo y ánimas | Los que ya no encuentran descanso, y la tumba vacía de Liria |
| 4. Tierra Quemada | 21–25 | Puerta Quemada, al sur | Cielo rojo, lava, aldeas en ruinas. Al final, el jefe | Por donde pasó el fuego del rey |

El orden lo marcan los niveles y las misiones, pero se puede salir por cualquier puerta desde el principio.

**La ciudad** (`scripts/world/city.gd`). El Árbol Madre está medio quemado y medio dorado: es la segunda semilla del Corazón de Raíz, la que
plantó la princesa Liria. Delante, su estatua, con velas que alguien sigue encendiendo. De la plaza salen cuatro avenidas y las une una
calle en redondo. Cada barrio se parece a la tierra a la que mira: el norte, verde y con entramados claros; el oeste, húmedo, con charcos y musgo;
el este, con cruces y velas; y el sur, quemado, con ruinas, escombros y barricadas junto a la puerta por la que entró el fuego. Los
estandartes dicen a qué camino lleva cada avenida.

**El Bosque Viejo**, el primer mapa, se lee andando hacia el norte (`scripts/world/landmarks.gd`): granjas, molino y trigales donde aún se vive; el puesto que
la guardia del rey abandonó con prisas; el arco roto de la frontera; las raíces que el bosque levantó para cerrar el paso; los monolitos que marcan el
camino; el Círculo de Piedra, donde Liria aprendió a escuchar la tierra; el puente viejo, y el **Santuario de la Raíz**, donde un guardián de piedra sujeta la
última semilla.

**La Ciénaga de la Niebla**, el segundo, se lee andando hacia el oeste. El camino es un terraplén, a trozos entablado, entre lagunas de agua oscura:

1. **La linde.** Varas con una cinta por cada familia que se fue.
2. **El pueblo ahogado.** Tejados que asoman torcidos, ventanas a oscuras y una cama a la deriva en su balsa. Entre ellos, los palafitos iluminados de los que se quedaron, con sus redes, sus barcas y su pescado a secar.
3. **El Gran Mangle.** Nació la noche en que se paró el Corazón. El camino pasa por debajo, entre sus raíces.
4. **El campanario hundido.** La torre se dobla en la laguna y la campana se oye desde lejos.
5. **La Isla del Sauce.** Un farolillo colgado por cada vecino que no llegó a la ciudad.
6. **La que sostenía el suelo.** El esqueleto de una anguila enorme: dormía arropada por las raíces y, al faltar ella, se hundió la tierra. Se anda por dentro de sus costillas hasta la calavera.
7. **El Último Muelle.** El camino acaba en un lago con cientos de farolillos flotando y, en medio, el Barquero de piedra, con la mano tendida.

**El Bosque de los Muertos**, el tercero, se lee andando hacia el este, con la luna al fondo del camino:

1. **La Puerta de los Difuntos.** Dos pilares con un cadáver de piedra que alza su corazón, y la verja arrancada de sus goznes.
2. **La guardia que no rompió filas.** Cientos de espadas clavadas donde cayó la mano que las llevaba, delante del fuerte que defendían. Sus ánimas siguen de pie.
3. **El Árbol de los Cuervos.** Al pie, lo que los pájaros traen de las casas vacías: la rueca, el arcón, el reloj parado a la hora de la helada.
4. **El cementerio.** Dolientes de piedra, candelas y palas. Liria venía a decir los nombres en voz alta.
5. **La nave sin techo.** Dos portales, arcadas y los bancos puestos: los muertos esperan a que alguien empiece la misa.
6. **La Compaña.** Dos filas de ánimas con su farol que van despacio hacia la tumba (`scripts/world/ghosts.gd`). No hacen daño: si te acercas, se desvanecen.
7. **La tumba de la princesa.** Liria, gigante, con el libro abierto, entre flores blancas. Detrás, la puerta: está abierta desde dentro.

**Las estelas.** Veintidós piedras del micelio repartidas por los caminos cuentan la historia por partes; se leen con la tecla de acción
(`MEMORIES`, en `game_data.gd`).

Cada zona tiene además un sitio apartado, al final de una senda y guardado por enemigos: la Laguna del Alba, el Círculo de Piedra,
la Isla del Sauce, el Árbol de los Cuervos y la Boca del Fuego.

Cada zona tiene su vida: polen, mariposas y pájaros en el claro; hojas que caen y rayos de sol en el bosque; niebla baja,
luciérnagas, fuegos fatuos, garzas y burbujas en la ciénaga; luna, velas, cuervos y ojos que miran en el Bosque de los Muertos; ceniza, chispas y
humo en la Tierra Quemada. Los caminos están alumbrados desde las puertas: faroles cálidos, azulados entre los muertos y braseros al
final. Al pie de los árboles crecen setas que brillan.

Y su sonido: brisa, pájaros y un cuco en el claro; hojas, pájaro carpintero y troncos que crujen en el bosque; grillos, ranas,
burbujas, maderas que crujen y la campana del pueblo hundido en la ciénaga; viento que silba, cuervos, un búho, una campana y lamentos lejanos entre los muertos; fuego, lava y
erupciones en la Tierra Quemada. Al andar, el fondo de una zona se funde con el de la siguiente. Los braseros crepitan y los
pájaros que huyen se oyen.

El río baja en cascada de la sierra del este, cruza el Bosque Viejo de lado a lado, acaba en un lago al oeste y se mete bajo la montaña. En la orilla se hace pie; en
medio cubre, y el protagonista lo cruza a nado o por el puente. Los enemigos no nadan: se quedan en la orilla. La cascada no se
remonta. Se oye desde la orilla más cercana, y la cascada, desde lejos.

La vegetación va por grupos: arboledas y claros, cada arboleda sobre todo de una especie; los árboles grandes en el centro y los
jóvenes y los arbustos en el borde; setas en corros a la sombra, rocas agrupadas y juncos junto al agua.

Nombres, niveles, límites, luz y niebla: `ZONES` y `PLACES` en `game_data.gd`. Qué crece en cada una: `PLAN` en
`planting.gd`. El relieve se hace con `art/mapa/` (ver su [README](art/mapa/README.md)).

Cada zona tiene su música, y otra el jefe; las demás peleas no la cambian (`scripts/world/music.gd`).

En el patio de la salida, dentro de la Puerta Quemada:

| Sitio | Qué hay | Dónde (`game_data.gd`) |
|---|---|---|
| Centro | Salida | `PLAYER_SPAWN` |
| Derecha | **Espejo**: cambia el aspecto | `MIRROR_POS` |
| Izquierda | **Muñeco de práctica** | `DUMMY_POS` |
| Norte, sobre tierra pisada | **Rival** humano | `RIVAL_POS` |
| Derecha, al fondo | **Campamento**: la primera hoguera, el mercader y quien da las primeras misiones | `CAMPFIRES`, `PEOPLE` |

### Hogueras

Hay seis: la del patio, que arde siempre, y una al entrar en cada zona, más otra antes del jefe. Se encienden con G.
Descansar en una cura del todo; al caer se despierta en la última en la que se descansó, sin perder nada; y desde cualquiera se
puede ir a las demás encendidas. Con enemigos encima no se descansa. Al abrir la partida se empieza en la última.

### La historia

Bajo el bosque corre el **micelio**, un hilo blanco que lo une todo y se acuerda de cada uno. Hace siete inviernos el rey perdió a su
hija por el frío, juró que nadie volvería a pasarlo y prendió fuego al **Corazón de Raíz**, en el sur, más allá de la Puerta Quemada. Desde entonces el bosque
arde por debajo: los que siguieron al rey se volvieron ceniza y los muertos no descansan. El protagonista despierta junto a la Puerta Quemada
sin recordar nada. Por eso, si cae, el bosque lo trae de vuelta a una hoguera. En la última, Fresno le cuenta quién era: de la
guardia del rey, y quien le dijo que no la noche del fuego.

| Quién | Dónde | Qué hace |
|---|---|---|
| Abuela Enebro | Campamento | Lo encontró; cuenta la historia y lo manda al Bosque Viejo |
| Fresno | Campamento; al final, en las dos últimas hogueras | Antiguo guardia del rey; enseña a pelear |
| Tomillo | Campamento | Mercader |
| Zarza | Linde del Bosque Viejo | Cazadora |
| Junco | Orilla de la Ciénaga | Barquero |
| Vela | Puerta de los Muertos | Enterradora |

Quien tiene algo que encargar lleva una señal encima. Unas misiones hay que ir a pedirlas y otras empiezan solas al acabar la
anterior. Todos los textos están en `PEOPLE` y `MISSIONS` (`game_data.gd`).

### Monedas

Las dan los enemigos y las misiones. Tomillo vende ocho cosas del nivel del jugador, mejores cuanto más alto; cambian al subir de
nivel o cumplir una misión. Compra lo que sobre por la cuarta parte. Precios: `COINS` y `SHOP`.

## 4. Equipo y estadísticas del personaje

Se abre y se cierra con **C**. Son dos marcos pequeños de piedra y bronce, uno a cada lado del juego, al estilo del visor de
personaje del WoW:

- **El personaje**, a la derecha, en 3D y con todo lo que lleva puesto, sobre negro. Se gira arrastrando, se acerca con la rueda y
  saca el arma con X. A los lados y debajo, los huecos del equipo con su icono; arriba, el nombre y el nivel (al pasar el ratón,
  la experiencia); abajo, los **atributos** (en verde, los que sube el equipo) y lo que significan en **combate**.
- **La mochila**, a la izquierda y apaisada, con un icono por objeto y el canto del color de su rareza. Al elegir uno salen
  debajo los botones de ponérselo y tirarlo.

Al pasar el ratón por un objeto sale su tarjeta, con lo que se gana o se pierde al ponérselo; por un atributo, de dónde sale.
Clic derecho o doble clic se lo pone o se lo quita. Mientras está abierta el personaje no se mueve, el Espejo no se abre y los
enemigos no atacan. Se guarda al cerrarla.

Arriba a la izquierda, siempre a la vista, está la **vida**: una espada con el nombre encima, que se vacía de la punta a la
guarda y se pone roja cuando queda poca. Debajo, una hoja más estrecha es la **energía** de los hechizos. Las
monedas y la experiencia se ven en el menú.

**Huecos (7):** Cabeza, Collar, Capa / alas, Armadura (pecho y piernas, una pieza), Arma,
Anillo y Abalorio. Al elegir un hueco, la mochila enseña solo lo que va en él.

**Rarezas:** Común, Poco común, Rara, Épica y Legendaria (color del borde y del nombre).

**Estadísticas:**

| Grupo | Estadística | Base | Qué hace ahora |
|---|---|---|---|
| Combate | Vida, Ataque, Defensa, Crítico (%) | 100, 5, 0, 5 % | Ataque y Crítico deciden el daño que se hace; Defensa rebaja el que se recibe; Vida es lo que se aguanta (ver «Combate») |
| Movimiento | Velocidad (%) | +0 % | Más rápido al andar |

**Objetos (30):** del gorro de hongo y la rama nudosa (comunes) al espadón y la corona del rey (legendarios). Cualquier
personaje empieza con la **armadura** y el **espadón a dos manos** de iniciado puestos, y en la mochila el **arco**, la
**varita** y siete comunes más. Los demás se consiguen como botín (ver «El botín») o en misiones.

**Se ve todo lo que se lleva**, en los cuatro cuerpos:

- La armadura y las tres armas de iniciado son modelos de Meshy (`art/meshy/README.md`). Las demás armaduras y armas parten
  de ellos: otro color, otra hoja, guarda, setas o cristales (`scripts/world/gear_look.gd`). El mango no cambia nunca, porque
  las manos están ajustadas a él.
- Cascos, colgantes, capas, alas, hombreras, anillos y lo que cuelga del cinto se construyen por código
  (`scripts/world/hero_gear.gd`). El casco recorta el pelo que quedaría dentro.
- Las capas son tela simulada (`scripts/world/hero_cape.gd`): vuelan al correr y al girar, y el arma guardada las sujeta.
- Las piezas épicas y legendarias tienen brillo en el borde, y las mejores sueltan motas de luz.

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

### El arquero de hueso

Un esqueleto con capucha y arco propio (`arquero` en `GameData.ENEMIES`), en el Bosque de los Muertos y la Tierra Quemada, casi
siempre junto a otro que pelea de cerca:

- Te ve a 13 m y se queda entre 7 y 12. Tensa andando de lado o hacia atrás; al llegar al tope, la punta de la flecha destella y al
  poco suelta.
- Apunta a donde vas a estar, pero fija el tiro un instante antes de soltar: cambiando de rumbo entonces, falla. También valen la esquiva
  y el bloqueo.
- Se mueve como un muerto, no como los personajes: encorvado, cojeando con una pierna a rastras, a tirones y con espasmos. Es lento
  (2,4 m/s) y tarda en girarse. No bloquea ni esquiva.
- Si te le echas encima retrocede a trompicones, de cara a ti; tarda 5 s en poder repetirlo. Un golpe fuerte le quita el tiro.
- Al morir cae de rodillas y luego de bruces; se levanta despacio, a tirones.

### El botín

Al morir, el rival suelta un saquito con un objeto de equipo al azar; el color de su luz es el de la rareza. A menos de 2,6 m se
recoge con G: el personaje guarda el arma, se acerca, se agacha, lo coge y se lo guarda en el cinto. El hombre hinca una rodilla y la
mujer se acuclilla, en los mismos tiempos; con la varita en la mano usan la otra. Un golpe lo corta y el botín sigue en el suelo.
Dura 2 minutos, y con la mochila llena (60 objetos) no se puede coger.

Qué suelta cada uno está en `GameData.LOOT`. Para que lo haga un enemigo nuevo: añadirlo ahí y llamar a `LootDrop.spawn` cuando muera.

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

- **Golpes y caídas** (`hero_react.gd`): el tronco cede hacia donde lo empujan; la caída y el levantarse también son por código.
- **Impacto** (`FighterCombat.freeze`): al dar con la espada, los dos se quedan clavados unas centésimas y la cámara da un tirón hacia donde va el tajo.
- **Esquiva** (`hero_dodge.gd`): un salto bajo hacia cualquier lado, sin perder la cara al enemigo cercano. Se puede contestar
  nada más pisar, y si se pide un poco antes de poder, sale en cuanto se puede.
- **Salto** (`hero_jump.gd`): también en guardia, bloqueando, apuntando o preparando un tajo, y en el aire se puede atacar. Corriendo es
  una zancada larga que no pierde el paso. En el aire no se esquiva, y a medio corte espera a que la hoja acabe.

- **Nadar** (`hero_swim.gd`): donde cubre más de 1,2 m se echa a nadar solo. Avanzando va a crol, respirando cada dos brazadas; parado,
  flota de pie. Más despacio que corriendo (3,2 m/s), y con el agua por la cintura andar cuesta el doble. Guarda el arma, y hasta que
  no hace pie no pelea, ni salta, ni recoge nada: el agua sirve para escapar, no para pelear. Los arqueros sí alcanzan. Sin vida, se hunde.

### Hechizos

El hechicero es quien lleva una **varita**: no hay que elegir clase. Los hechizos se aprenden al subir de nivel, gastan **energía** (100, y
4 más por nivel) y tardan en volver. La energía sube sola (4 por segundo) y con cada rayo de la varita que da, más cuanto más cargado: el
rayo es lo que se hace entre hechizo y hechizo.

| Nivel | Hechizo | Cómo | Qué hace |
|---|---|---|---|
| 1 | Orbe de brasa | Se apunta | Estalla al chocar (área de 2,8 m) y deja ardiendo |
| 2 | Nova de escarcha | Alrededor | Área de 5 m: hiere y deja lentos a los que te rodean |
| 4 | Égida lunar | En ti | Para golpes hasta el 35 % de tu vida; si la rompen, estalla |
| 6 | Cadena de centellas | Se apunta | Salta de enemigo en enemigo, hasta cinco |
| 9 | Abrazo del micelio | En el suelo | Área de 3,8 m: atrapa, hiere y te devuelve vida |
| 12 | Paso de luz | En ti | Apareces 8 m más allá y dejas un fogonazo |
| 15 | Vórtice umbrío | En el suelo | Área de 6 m: arrastra al centro y se cierra de golpe |
| 19 | Lluvia de estrellas | En el suelo | Área de 6 m: doce estrellas que estallan |

- **Se combinan:** el vórtice junta a los enemigos para el orbe o las estrellas; las raíces y el frío dan tiempo a cargar el rayo.
- **Al jefe y a los grandes** el frío, las raíces y el vórtice les hacen menos (`yielding`).
- **Libro de hechizos** (H): lo que hace cada uno, los que faltan y su nivel, y qué va en cada casilla de la barra. Los que se aprenden van
  solos a las casillas libres.
- Un enemigo al que hieren desde fuera de su zona ya no vuelve a curarse: persigue unos segundos a quien le ha dado (`Rival.GRUDGE`).

Números en `GameData.SPELLS` y `GameData.ENERGY`.

### Para quien programa

Números de las armas en `GameData.ATTACKS`. `FighterCombat` sirve para cualquiera con el cuerpo del protagonista; a quién puede atacar lo dice
un grupo: `FighterCombat.FOES` (muñeco y rival) o `FighterCombat.HEROES` (el jugador).

### Piezas para reutilizar

Las físicas están en piezas sueltas, en `scripts/world/`. Antes de hacer algo nuevo, mira si ya hay una; y si Godot ya lo trae, se usa lo suyo.

| Pieza | Para qué | Quién la usa | Lo que pone Godot |
|---|---|---|---|
| `Layers` | Capas de choque con nombre | Todos | `layer_names` del proyecto |
| `LineOfFire` | Lo primero que hay en línea recta (blanco, obstáculo o suelo), y si algo tapa la vista | Flechas, rayo, orbe, cadena y arqueros | `intersect_ray` |
| `BodyMotion` | Un cuerpo que anda: velocidad, empujones, choques y suelo; caído, no estorba | Jugador, enemigos; la cápsula, también muñeco y aldeanos | `CharacterBody3D`, `intersect_shape` |
| `Water` | A qué altura está el agua en un sitio y cuánto cubre, sea río, laguna o ciénaga | Nadar, pisadas, salpicaduras, capa y cámara | Nada: el agua se dibuja, pero no es un cuerpo físico |
| `WaterFx` | Ondas, espuma, salpicaduras, goteo y su sonido | Jugador y enemigos | `MultiMesh`, `CPUParticles3D` |
| `Spring` | Lo que se tambalea y vuelve a su sitio, igual a cualquier número de fotogramas | Golpes, carrera, nado, varita, cámara y muñeco | Nada: `SpringBoneSimulator3D` solo vale para huesos (faldón y pelo) |

- **Un arma o un hechizo que dispare:** `LineOfFire.first(...)`, con el grupo de a quién hiere.
- **Algo que pare los disparos:** un `StaticBody3D` en la capa `Layers.SHOTS`. Que además corte el paso, `Layers.WALLS`; que tape la cámara, `Layers.CAMERA`.
- **Alguien que ande** (una mascota, un aldeano que pasea): `BodyMotion.give(...)` y `step(...)` en cada fotograma. Si además nada, `swims = true`.
- **Algo que caiga al agua o la remueva:** `Water.level(...)` para saber dónde está, y `WaterFx.drops(...)` para que salpique.
- Las explosiones y las áreas sí alcanzan detrás de un tronco; solo se para lo que va en línea recta.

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

El suelo usa texturas CC0 de Poly Haven. La ciudad, las ruinas y el Árbol Madre, con sus texturas, se hacen por código ([`art/ciudad/`](art/ciudad/README.md)); la hierba y las tumbas también (`scripts/world/grass.gd` y `art/mapa/`), y
los árboles, las rocas, las matas, los faroles, las setas, la hoguera y el puente son de Meshy, casi todos de su comunidad y CC0
(`art/meshy/`). El muñeco y el fondo de la creación de personaje siguen con formas simples en
`scripts/world/props.gd`. Para la versión final:

- Modelos low-poly propios (Blender) o packs con licencia libre CC0
  (por ejemplo Kenney o Quaternius) como base.
- Paleta: verdes azulados del bosque y violetas mágicos.
- El estilo y los personajes son originales; no se copia el aspecto de otros juegos.

## 8. Lo siguiente (ideas)

1. Los enemigos del mapa: con varita, y uno especial por zona.
2. Talentos, y habilidades para la espada y el arco como las que ya tiene la varita con su libro de hechizos.

## 9. Arquitectura técnica

```
project.godot              Configuración (renderer Forward+)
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
    world.gd               Junta el escenario, la cámara y las interacciones
    terrain.gd             El suelo: a qué altura está, por dónde se puede andar y cómo se dibuja
    buildings.gd           Las construcciones: dibujarlas, chocar con ellas y sus luces
    city.gd                La Ciudad del Alba: plaza, avenidas, casas y muralla
    landmarks.gd           Los sitios con historia de los cuatro caminos, y dónde están las estelas
    grass.gd               Las mallas de la hierba y las flores
    planting.gd            Qué crece y dónde: arboledas, claros, arbustos, setas y rocas
    scenery.gd             Dibuja lo que reparte planting.gd, las tumbas, la hierba y las luces
    river.gd               El río, la laguna y el puente: cauce, agua y tablero
    water.gd               A qué altura está el agua en cada sitio y cuánto cubre
    water_fx.gd            Ondas, espuma, salpicaduras y sonido de quien se mete en el agua
    atmosphere.gd          Cielo, niebla y luz de cada zona
    lamps.gd               Faroles, velas, setas y braseros: qué luces son de verdad en cada momento
    air.gd                 Lo que se mueve en el aire: niebla baja, rayos, partículas, mariposas, ojos, humo
    birds.gd               Pájaros y cuervos que huyen del jugador
    campfire.gd            Una hoguera, apagada o encendida
    camp.gd                El campamento del patio: tiendas, carro, cajas y estandarte
    villager.gd            Los personajes con los que se habla
    footsteps.gd           Las pisadas, según el suelo
    voice.gd               La voz de quien pelea
    music.gd               La música de cada zona y la del jefe
    ambience.gd            Lo que se oye en cada zona: el fondo y los sonidos sueltos
    player.gd              El jugador: movimiento, vida y golpes que recibe
    hero_model.gd          Modelo de los personajes: qué se ve y qué animación toca
    adult_model.gd         El cuerpo adulto en uso: ropa, armas, cara y gestos
    gear_look.gd           Aspecto de cada armadura y cada arma
    hero_gear.gd           Cascos, colgantes, capas, alas, hombreras, anillos y lo del cinto
    hero_cape.gd           La tela de las capas
    forge.gd               Las formas con las que se construyen esas piezas
    hero_combat.gd         Ataques del protagonista adulto: poses, tronco, pies y manos en el arma
    hero_pickup.gd         Agacharse a recoger algo, a la manera de cada complexión
    loot_drop.gd           Botín en el suelo: qué toca, el saquito y su luz
    hero_dodge.gd          Esquivar hacia cualquier lado
    hero_jump.gd           Saltar, parado, corriendo o peleando
    hero_swim.gd           Nadar a crol y mantenerse a flote
    hero_react.gd          Encogerse por un golpe, caer y levantarse
    wand_moves.gd          Los gestos de la varita
    magic_bolt.gd          El rayo de la varita
    spells.gd              Los hechizos del libro: qué hace y cómo se ve cada uno
    ailments.gd            Lo que dejan puesto a un enemigo: arder, el frío y las raíces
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
    action_bar.gd          Barra de abajo: junta el centro, las alas y la cabeza, y las pliega
    skill_core.gd          El centro: las casillas, sus teclas y la experiencia
    skill_slot.gd          Casilla de una habilidad: icono, tecla y recarga
    spell_book.gd          Libro de hechizos, con el que se cambia la barra
    experience_bar.gd      La experiencia hacia el nivel siguiente
    action_wing.gd         Un ala con sus accesos
    wing_button.gd         Acceso a una pantalla
    dragon_toggle.gd       La cabeza del dragón, que pliega las alas
    talk_panel.gd          Conversación con un personaje o en una hoguera
    shop_panel.gd          La tienda
    options_panel.gd       Las opciones: volúmenes, calidad, cámara y pantalla completa
    character_creation.gd  Pantalla de creación: vista previa 3D, nombre y aspecto
    appearance_editor.gd   Filas ◀ valor ▶ del aspecto (creación y Espejo)
    character_panel.gd     Ficha del personaje: huecos de equipo, atributos y mochila
    hero_stage.gd          El personaje en 3D de la ficha
    item_slot.gd           Casilla con el icono de un objeto
    item_card.gd           Tarjeta que sale al pasar el ratón por un objeto o un atributo
    forged_panel.gd        Panel de piedra con canto de bronce
    iron_theme.gd          Colores y letra de la ficha
    sword_bar.gd           Barra con forma de espada: la vida y la energía
    camera_drag.gd         Girar la cámara con clic derecho y acercarla con la rueda
docs/arte/                 Ficha del protagonista y especificaciones de arte
art/amanita/               Fuente del protagonista: script de Blender, .blend, .glb y renders
assets/models/             Modelos que usa el juego (.glb)
tests/
  run_tests.gd             Pruebas del personaje, el equipo, el daño y el guardado
  world_smoke_test.gd      Prueba del mundo 3D: movimiento, Espejo, equipo, muñeco y rival
  loot_test.gd             Prueba del botín: el gesto con los cuatro cuerpos y recogerlo en el mundo
  camp_test.gd             Prueba de las hogueras, el mercader, las monedas y quien da las misiones
  scenery_test.gd          Prueba de los modelos del entorno, lo que se planta, el río y el puente
  swim_test.gd             Prueba de nadar: los cuatro cuerpos, el puente, la cascada y los enemigos
  sound_test.gd            Prueba de las pisadas, el arco, las voces, la música y las opciones
  gear_test.gd             Prueba de que cada objeto se ve puesto con los cuatro cuerpos
  character_creation_test.gd  Prueba de la pantalla de creación de personaje
  action_bar_test.gd       Prueba de la barra de habilidades: las alas, las teclas, la recarga y los accesos
  spells_test.gd           Prueba de los hechizos, la energía y el libro
```

Lo que se guarda vive en `game_state.gd`, separado del mundo 3D, para poder probarlo
sin pantalla y equilibrar números editando solo `game_data.gd`.
