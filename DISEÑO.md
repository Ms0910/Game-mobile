# Reino Micelial — Documento de diseño

> Nombre provisional. Juego **idle arcade 3D** de fantasía para Android e iOS, hecho en **Godot 4**.

## 1. Premisa

Eres el pequeño espíritu de un hongo ancestral que despierta en un bosque encantado
consumido por **la Marchitez**, una niebla gris que lo apaga todo.
Cosechas hongos mágicos, conviertes sus esporas en **esencia** en el Altar de esporas,
y con esa esencia construyes, invocas **gólems** ayudantes y purificas el bosque
zona por zona.

**Tono:** fantasía acogedora y misteriosa. Bosque al anochecer, hongos
bioluminiscentes, criaturas mágicas amables. Relajante, sin presión.

## 2. Género y cámara

- **Idle arcade 3D:** mundo 3D low-poly con **cámara isométrica** en diagonal que sigue al jugador.
- **Controles:** un dedo. Tocas en cualquier parte de la pantalla y arrastras
  (joystick flotante). En el ordenador, también con las flechas del teclado.
- **Pantalla vertical** (720×1280 de referencia).
- Todas las acciones son **por proximidad**: cosechar, entregar, recoger y pagar
  ocurren solas al pasar por encima. No hay botones que pulsar en el mundo.

## 3. Bucle principal

```
Pasar por la parcela → los hongos saltan a tu pila de esporas (encima de la cabeza)
        ↓
Pisar la zona de Entrega del altar → las esporas vuelan al cristal
        ↓
El altar las convierte en esencia → montón de cristales violetas
        ↓
Pisar el montón → recoges la esencia
        ↓
Pisar un círculo rúnico → pagas esencia poco a poco → se desbloquea algo
```

Los **gólems** hacen el mismo recorrido (parcela → altar) solos y en bucle,
y siguen trabajando mientras no juegas.

## 4. Recursos

| Recurso | Cómo se obtiene | Para qué sirve |
|---|---|---|
| **Espora verde** | Hongos lunares (Claro) | Se lleva al altar: 1 de esencia |
| **Espora azul** | Hongos de rocío (Bosquecillo) | Se lleva al altar: 3 de esencia |
| **Esencia** | El altar, a partir de esporas | Moneda: círculos rúnicos y mejoras |
| **Cristal** *(futuro)* | Gruta de Cristal | Gólems y herramientas avanzadas |
| **Esporas ancestrales** *(futuro)* | Prestigio (Fructificación) | Bonificaciones permanentes |

## 5. El mapa (prototipo)

```
                 norte (-z)
        ┌───────────────────────────┐
        │   [Gruta de Cristal]      │  ← Próximamente
        │   Hongos de rocío (azul)  │  ← cubierto por la Marchitez
        │  ~~~~~ niebla gris ~~~~~  │
        │  (Purificar el bosquecillo)│ ← círculo rúnico, 150
        │                           │
        │ Hongos lunares   Altar ◆  │
        │                Entrega ○ ◇ Montón de esencia
        │        ☺ (inicio)         │
        │ Herbolaria ⌂  (Herbolaria) (Invocar gólem)
        └───────────────────────────┘
                 sur (+z)
```

Todas las posiciones están en `scripts/game_data.gd` y se pueden mover sin tocar código.

## 6. Parcelas de hongos

| Parcela | Huecos | Vuelve a crecer | Espora | Requisito |
|---|---|---|---|---|
| **Hongos lunares** | 12 (3×4) | 6 s | Verde (1) | — |
| **Hongos de rocío** | 12 (4×3) | 8 s | Azul (3) | Purificar el bosquecillo |

## 7. Círculos rúnicos

Te paras encima y se va pagando la esencia (en algo más de un segundo, o lo que
tengas). Puedes pagar a medias y volver después: lo pagado se guarda.

| Círculo | Coste | Desbloquea | Aparece tras |
|---|---|---|---|
| **Herbolaria** | 20 | La tienda de mejoras | Desde el inicio |
| **Invocar gólem** | 40, ×1,7 cada vez (máx. 6) | Un gólem de musgo | Herbolaria |
| **Purificar el bosquecillo** | 150 | Quita la niebla y abre los hongos de rocío | Herbolaria |
| **Gruta de Cristal** | — | *Próximamente* | Purificar |

## 8. Gólems

- **Gólem de musgo** (prototipo): lleva 4 esporas, camina a 2,6 m/s
  (el jugador va a 5 m/s). Elige la parcela más valiosa que tenga hongos,
  cosecha hasta llenarse y lo lleva al altar.
- *Futuro:* gólem de piedra (lleva más, más lento), gólem de cristal (potencia a
  los cercanos), gólem fúngico (fabrica gólems), gólem ancestral.

## 9. La Herbolaria (mejoras por niveles)

Se abre al pisar el círculo dorado «Tienda» delante de la casa.

| Mejora | Efecto por nivel | Coste inicial | Crecimiento | Máx. |
|---|---|---|---|---|
| Cesta de mimbre | +2 de carga | 15 | ×1,75 | 10 |
| Botas de musgo | +10 % velocidad | 25 | ×1,7 | 8 |
| Abono de luciérnaga | Los hongos crecen un 12 % antes | 35 | ×1,8 | 8 |
| Runas del altar | +25 % de esencia por espora | 60 | ×2 | 10 |
| Brazos de piedra | Gólems: +2 de carga | 80 | ×1,8 | 8 |
| Savia vigorizante | Gólems: +15 % velocidad | 80 | ×1,8 | 8 |

Las dos últimas solo aparecen cuando tienes al menos un gólem.

## 10. Otras tiendas *(futuro)*

| Tienda | Personaje | Vende |
|---|---|---|
| **La Forja del Enano** | Enano herrero | Herramientas para gólems (picos de cristal, botas de musgo…) |
| **El Mercader Zorro** | Zorro viajero | Ofertas raras y temporales (ideal para anuncios con recompensa) |
| **El Archivo Druida** | Druida | Investigaciones que desbloquean mecánicas |

## 11. Prestigio: la Fructificación *(futuro)*

Al llegar al Corazón del Bosque, la red puede **fructificar**: el bosque se reinicia
pero se ganan **Esporas ancestrales** para un árbol de talentos permanente
(gólems más rápidos, Marchitez más débil, más horas de progreso offline…).

## 11 bis. Equipo y estadísticas del personaje

Se abre con el botón **Equipo** de la barra de arriba. La cámara se pone delante del
personaje y lo encuadra entero entre los huecos de equipo. Debajo (móvil) o a la derecha
(PC) está la hoja con el detalle del objeto elegido, las **Estadísticas** y la **Mochila**.
Mientras está abierta el personaje no se mueve, y la tienda y el Espejo no se abren.
Se guarda al cerrarla.

**Huecos (7):** Cabeza, Collar, Capa / alas, Armadura (pecho y piernas, una pieza), Arma,
Anillo y Abalorio. Al tocar un hueco, la mochila enseña solo lo que va en él.

**Rarezas:** Común, Poco común, Rara, Épica y Legendaria (color del borde y del nombre).

**Estadísticas:**

| Grupo | Estadística | Base | Qué hace ahora |
|---|---|---|---|
| Combate | Vida, Ataque, Defensa, Crítico (%) | 100, 5, 0, 5 % | Se ven; listas para cuando haya combate |
| Bosque | Carga | 8 | Esporas que llevas (se suma a la Cesta de mimbre) |
| Bosque | Velocidad (%) | +0 % | Se suma a las Botas de musgo |
| Bosque | Esencia por espora (%) | +0 % | Se suma a las Runas del altar |

**Objetos (19, de dos a seis por hueco):** del gorro de hongo y la rama nudosa (comunes) a la
hoz de cristal (legendaria). Cualquier personaje empieza con la **armadura** (+5 defensa, +10 vida)
y el **espadón a dos manos** (+5 ataque) de iniciado puestos, y en la mochila el **arco** (+3 ataque,
+3 % crítico), la **varita** (+3 ataque, +3 % esencia) y siete comunes más. Las partidas de antes
(guardado v4) reciben los de iniciado en la mochila al cargarse. Todavía no hay forma de conseguir más en el juego: la API ya está
(`Game.add_gear`) para la tienda, recompensas o botín.

**Modelos 3D:** los de iniciado se ven puestos (campo `model` de cada objeto; los demás aún no
tienen). La armadura es de cada cuerpo (`assets/models/equipo/`) y se mueve con sus huesos; el espadón
y el arco van a la espalda y la varita, en la mano derecha (`AdultModel.CARRY`). Cómo se hacen:
`art/meshy/README.md`.

Todo el contenido (huecos, rarezas, estadísticas, objetos y equipo inicial) está en
`scripts/game_data.gd`; la lógica, en `scripts/equipment.gd`.

## 12. Sistemas transversales

- **Creación de personaje** al empezar una partida: nombre (2 a 16 letras; vale cualquier
  idioma, con números, espacios, guiones y apóstrofos) y aspecto, con el personaje en 3D
  que se gira arrastrando y un encuadre de cara o de cuerpo entero. Hay nombre y aspecto
  al azar. Hasta pulsar «Comenzar» solo se edita una copia: no se guarda nada a medias.
- **Guardado automático** cada 10 s, al completar un círculo, al crear el personaje, al
  salir del Espejo y al salir o minimizar la app. Se escribe en un archivo temporal que
  luego sustituye a la partida, y la partida anterior queda como copia: si un guardado
  se corta (batería, cierre forzado) se carga la copia.
- **Versiones del guardado:** cada partida lleva `version` (ahora la 4, con el equipo). Al cambiar el formato se migra
  en vez de borrar: las partidas v2 (sin nombre) conservan el progreso y el aspecto, y la
  pantalla de creación solo pide el nombre.
- **Progreso offline** (máx. 8 h): los gólems siguen trabajando. Se calcula con su
  ritmo real (distancia a la parcela, carga, velocidad) limitado por lo que crecen
  los hongos, y todo se deja en el montón del altar para recogerlo al volver.
- **Números grandes** abreviados: `1.50K`, `3.20M`… y después `aa`, `ab`…
- **Monetización (futuro):** anuncios con recompensa opcionales y una compra para
  quitar anuncios. Nada de muros de pago.

## 13. Arte

### Protagonista: el Espíritu del Hongo (Amanita)

La referencia oficial es la ficha [`docs/arte/ficha_protagonista.png`](docs/arte/ficha_protagonista.png):
sombrero rojo de amanita con motas blancas, cuerpo crema, ojos grandes, capa de
hojas con emblema en espiral y mochila con saco enrollado.

- **Modelo 3D (RM_CHR_001, V2):** hecho en Blender con un script de Python
  (`art/amanita/create_amanita.py`): unos 6.600 triángulos, esqueleto de 11 huesos,
  materiales Principled BSDF con texturas sutiles, .blend, .glb, render y lámina de vistas.
  La V2 refina la V1 (guardada en `art/amanita/v1/`): sombrero de amanita más alto y
  orgánico, capa de hojas en tres capas, mochila de cuero redondeada y mejores acabados.
  El juego lo usa desde `assets/models/protagonista.glb`.
- **Animaciones:** procedurales sobre los huesos (`scripts/world/hero_model.gd`):
  reposo, caminar, transportar, cosechar, entregar y celebrar, y las 3 etapas de
  progresión (Inicial, Mejorado y Avanzado) según las mejoras compradas, con los
  adornos pegados al hueso del sombrero. El sombrero se inclina un poco hacia atrás
  para que la cámara, desde arriba, vea la cara.
- **Animaciones de Blender (aún sin integrar en el juego):** el .glb de `art/amanita/`
  ya trae `Idle`, `Walk`, `Carry`, `Harvest`, `Deliver` y `Celebrate`
  (`art/amanita/amanita_anim.py`), con los nombres que el juego reconoce.
- **Reserva:** si falta el .glb, se usa la versión hecha con formas simples
  (`scripts/world/spirit_model.gd`). Especificaciones en
  [`docs/arte/README.md`](docs/arte/README.md).
- Cuando el jugador se queda quieto, el espíritu se gira para mirar a la cámara.

### Resto del mundo

El resto (gólems, hongos, árboles, edificios) sigue con formas simples en
`scripts/world/props.gd`. Para la versión final:

- Modelos low-poly propios (Blender) o packs con licencia libre CC0
  (por ejemplo Kenney o Quaternius) como base.
- Paleta: verdes azulados del bosque, violetas mágicos y acentos brillantes
  (verde espora, azul rocío, violeta esencia), con el rojo y crema del protagonista.
- El estilo y los personajes son originales; no se copia el aspecto de otros juegos.

## 14. Alcance de la versión 2 (prototipo 3D)

- [x] Mundo 3D con cámara isométrica que sigue al jugador
- [x] Joystick táctil flotante (y teclado en el ordenador)
- [x] Cosechar y apilar esporas sobre la cabeza
- [x] Altar: entrega, conversión en esencia y montón para recoger
- [x] Círculos rúnicos: Herbolaria, Invocar gólem (×6), Purificar, Gruta (próximamente)
- [x] Gólems que cosechan y transportan solos
- [x] Herbolaria con 6 mejoras por niveles
- [x] Niebla de la Marchitez que desaparece al purificar
- [x] Consejos de tutorial en pantalla
- [x] Guardado automático y progreso offline
- [x] Protagonista modelado en Blender, con esqueleto y animaciones procedurales
- [x] Creación de personaje (nombre y aspecto) y Espejo para cambiar el aspecto después

Siguiente versión (ideas en orden de prioridad):

1. Gólems y escenario con modelos propios, como el del protagonista.
2. Gruta de Cristal con el gólem de cristal.
3. La Forja del Enano.
4. Prestigio y árbol de talentos.
5. Mercader Zorro y anuncios con recompensa.

## 15. Arquitectura técnica

```
project.godot              Configuración (vertical, renderer Compatibility)
scenes/boot.tscn           Arranque: va a la creación de personaje o al bosque
scenes/character_creation.tscn  Creación de personaje
scenes/main.tscn           El bosque (nodo World)
scripts/
  boot.gd                  Script del arranque
  scenes.gd                Rutas de las escenas
  game_data.gd             Contenido, números y posiciones del mapa
  game_state.gd            Autoload «Game»: economía, personaje, guardado y offline (sin nada visual)
  character_profile.gd     El personaje: nombre y aspecto, validación y formato de guardado
  equipment.gd             Equipo: mochila, objetos puestos, bonos de estadísticas y guardado
  number_format.gd         Formato de números grandes
  ui_theme.gd              Tema visual de la interfaz
  world/
    world.gd               Construye el escenario y gestiona las interacciones
    player.gd              El jugador: movimiento y modelo (.glb o provisional)
    hero_model.gd          Protagonista de Blender (.glb): orientación, adornos y animación de huesos
    spirit_model.gd        Modelo provisional del protagonista (si falta el .glb)
    golem.gd               IA de los gólems
    mushroom_patch.gd      Parcela de hongos que vuelven a crecer
    altar.gd               Altar de esporas
    unlock_pad.gd          Círculo rúnico
    carry_stack.gd         Pila de esporas sobre la cabeza
    props.gd               Piezas 3D provisionales (formas simples)
  ui/
    hud.gd                 Interfaz: esencia, carga, tienda, Espejo, menú, avisos
    character_creation.gd  Pantalla de creación: vista previa 3D, nombre y aspecto
    appearance_editor.gd   Filas ◀ valor ▶ del aspecto (creación y Espejo)
    character_panel.gd     Pantalla del personaje: huecos de equipo, estadísticas y mochila
    joystick.gd            Joystick táctil flotante
docs/arte/                 Ficha del protagonista y especificaciones de arte
art/amanita/               Fuente del protagonista: script de Blender, .blend, .glb y renders
assets/models/             Modelos que usa el juego (.glb)
tests/
  run_tests.gd             Pruebas de la economía, el personaje y el guardado
  world_smoke_test.gd      Prueba del bucle completo en el mundo 3D
  character_creation_test.gd  Prueba de la pantalla de creación de personaje
```

La economía vive en `game_state.gd`, separada del mundo 3D, para poder probarla
sin pantalla y equilibrar números editando solo `game_data.gd`.
