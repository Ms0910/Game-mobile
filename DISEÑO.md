# Reino Micelial — Documento de diseño

> Nombre provisional. Juego incremental de fantasía para Android e iOS, hecho en **Godot 4**.

## 1. Premisa

Eres el espíritu de un hongo ancestral que despierta bajo un bosque encantado
consumido por **la Marchitez**, una corrupción gris que lo apaga todo.
Haces crecer tu red de micelio, das vida a **gólems** con lo que cultivas y,
juntos, purificáis el bosque zona por zona.

**Tono:** fantasía acogedora y misteriosa. Bosque nocturno, hongos
bioluminiscentes, criaturas mágicas amables. Relajante, sin presión.

## 2. Bucle principal

```
Tocar el hongo → Esporas → Cultivar hongos (producción pasiva)
      ↓
Esporas + materiales → Crear gólems → Asignarlos a tareas
      ↓
Gólems → recolectan, fabrican o purifican zonas
      ↓
Zona purificada → nuevos hongos, materiales, tiendas y mejoras
```

La decisión estratégica central es **cómo repartir los gólems**:
más producción ahora (recolectar) o avanzar en el mapa (purificar).

## 3. Recursos

| Recurso | Cómo se obtiene | Para qué sirve |
|---|---|---|
| **Esporas** | Tocando el hongo, hongos cultivados, gólems | Moneda básica |
| **Musgo** | Gólems de musgo recolectando | Crear gólems, mejoras |
| **Piedra** | Gólems de piedra recolectando | Crear gólems, mejoras |
| **Cristal** *(futuro)* | Gólems en la Gruta de Cristal | Gólems y herramientas avanzadas |
| **Raíz antigua** *(futuro)* | Corazón del Bosque | Gólem ancestral |
| **Esencia** | Purificando zonas | Mejoras mágicas y tiendas avanzadas |
| **Esporas ancestrales** *(futuro)* | Prestigio (Fructificación) | Bonificaciones permanentes |

## 4. Gólems

Los gólems son ayudantes que nacen del micelio. Cada uno puede estar
**recolectando** o **purificando** (salvo los fabricantes, que siempre fabrican).

| Gólem | Coste base | Recolectando | Purificando | Notas |
|---|---|---|---|---|
| **Gólem de musgo** | 30 esporas | +1 esporas/s, +0,25 musgo/s | 1 /s | Disponible desde el inicio |
| **Gólem de piedra** | 400 esporas, 30 musgo | +3 esporas/s, +0,3 piedra/s | 5 /s | Se desbloquea al purificar el Claro |
| **Gólem fúngico** | 2.000 esporas, 80 musgo, 40 piedra | — | — | **Fabrica gólems de musgo** (1 cada 20 s por gólem). Se desbloquea con el *Ritual de la Raíz* |
| **Gólem de cristal** *(futuro)* | Cristal | Canaliza esencia | Potencia a gólems cercanos | Gruta de Cristal |
| **Gólem ancestral** *(futuro)* | Raíz antigua | — | — | **Fabrica gólems fúngicos** |

El coste de cada gólem crece de forma exponencial con cada unidad comprada
(`coste = base × crecimiento^cantidad`).

## 5. Zonas del bosque

Cada zona tiene una **barra de Marchitez**. Los gólems que purifican la reducen.
Al llegar al 100 % la zona queda purificada: da esencia y desbloquea contenido.
Solo se purifica una zona a la vez (la primera sin completar).

| # | Zona | Marchitez | Recompensa | Desbloquea |
|---|---|---|---|---|
| 1 | **Claro Musgoso** | 150 | 5 esencia | Cantera, gólem de piedra, nuevas mejoras |
| 2 | **Cantera de los Susurros** | 15.000 | 25 esencia | Seta de la cantera *(en V1 también es el fin del contenido)* |
| 3 | **Pantano de Luciérnagas** *(futuro)* | — | — | Hongos bioluminiscentes multiplicadores |
| 4 | **Gruta de Cristal** *(futuro)* | — | — | Cristal, gólem de cristal |
| 5 | **Corazón del Bosque** *(futuro)* | — | — | Árbol ancestral, prestigio |

## 6. Hongos cultivados

Generadores pasivos de esporas.

| Hongo | Coste base | Producción | Zona |
|---|---|---|---|
| **Champiñón lunar** | 10 esporas (×1,15) | 0,5 esporas/s | Claro Musgoso |
| **Seta de la cantera** | 400 esporas, 5 piedra (×1,17) | 6 esporas/s | Cantera |

## 7. Tiendas

| Tienda | Personaje | Vende | Versión |
|---|---|---|---|
| **La Herbolaria** | Bruja anciana | Mejoras de hongos, toque y gólems | V1 |
| **La Forja del Enano** | Enano herrero | Herramientas para gólems (picos de cristal, botas de musgo…) | Futuro |
| **El Mercader Zorro** | Zorro viajero | Ofertas raras y temporales (ideal para anuncios con recompensa) | Futuro |
| **El Archivo Druida** | Druida | Investigaciones que desbloquean mecánicas | Futuro |

### Mejoras de la Herbolaria (V1)

| Mejora | Coste | Efecto | Requisito |
|---|---|---|---|
| Dedos verdes | 50 esporas | Toque ×2 | — |
| Abono de luciérnaga | 300 esporas | Hongos ×2 | — |
| Savia vigorizante | 800 esporas, 40 musgo | Gólems de musgo recolectan ×2 | — |
| Runas de purificación | 1.500 esporas, 5 esencia | Purificación ×2 | Claro purificado |
| Ritual de la Raíz | 2.500 esporas, 100 musgo, 50 piedra | Desbloquea el gólem fúngico | Claro purificado |
| Toque resonante | 10.000 esporas | Cada toque suma el 5 % de tus esporas/s | — |
| Martillos de piedra | 20.000 esporas, 200 piedra | Gólems de piedra recolectan ×2 | Claro purificado |
| Micelio profundo | 100.000 esporas, 20 esencia | Toda la producción ×1,5 | Cantera purificada |

## 8. Prestigio: la Fructificación *(futuro)*

Al llegar al Corazón del Bosque, la red puede **fructificar**: todo se reinicia,
pero se ganan **Esporas ancestrales**, que se gastan en un **árbol de talentos
micelial** con mejoras permanentes, por ejemplo:

- Los gólems empiezan con +1 nivel.
- La Marchitez es un 10 % más débil.
- El progreso offline dura más horas.

## 9. Sistemas transversales

- **Guardado automático** cada 10 segundos y al salir o minimizar la app.
- **Progreso offline:** al volver se simula el tiempo ausente (máximo 8 horas)
  y se muestra un resumen de lo ganado.
- **Números grandes:** formato abreviado (`1.50K`, `3.20M`, `4.10B`… y después `aa`, `ab`…).
  En V1 se usan números de coma flotante de doble precisión (hasta ~1e308),
  más que suficiente para el prototipo. Si el prestigio lo requiere, se migrará
  a una representación mantisa + exponente.
- **Monetización (futuro):** anuncios con recompensa opcionales
  (por ejemplo, “×2 ganancias durante 4 horas”) y una compra para quitar anuncios.
  Nada de muros de pago.

## 10. Alcance de la versión 1 (prototipo)

Incluido:

- [x] Esporas, musgo, piedra y esencia
- [x] Zonas: Claro Musgoso y Cantera de los Susurros
- [x] Gólems: musgo, piedra y fúngico (con asignación recolectar/purificar)
- [x] Hongos: champiñón lunar y seta de la cantera
- [x] Tienda: la Herbolaria
- [x] Guardado automático y progreso offline
- [x] Formato de números grandes
- [x] Interfaz vertical para móvil con arte provisional dibujado por código

Siguiente versión (ideas en orden de prioridad):

1. Arte y sonido definitivos (hongo, gólems, fondos por zona).
2. Pantano de Luciérnagas y Gruta de Cristal, con el gólem de cristal.
3. La Forja del Enano (herramientas para gólems).
4. Prestigio y árbol de talentos.
5. Mercader Zorro y anuncios con recompensa.
6. Logros y estadísticas.

## 11. Arquitectura técnica

```
project.godot          Configuración (vertical 720×1280, renderer Compatibility)
scenes/main.tscn       Escena principal
scripts/
  game_data.gd         Definiciones estáticas: hongos, gólems, zonas, mejoras
  game_state.gd        Autoload «Game»: estado, simulación, compras, guardado y offline
  number_format.gd     Formato de números grandes
  main.gd              Interfaz (construida por código)
  mushroom_button.gd   Hongo tocable dibujado por código
  background.gd        Fondo animado del bosque
  ui_theme.gd          Tema visual
tests/run_tests.gd     Pruebas de lógica en modo headless
```

Ritmo medido con un jugador simulado: Claro purificado en ~2 min y Cantera
en ~12 min. Es un punto de partida; se ajusta en `game_data.gd`.

Toda la lógica vive en `game_state.gd`, separada de la interfaz, para poder
probarla sin pantalla y equilibrar números editando solo `game_data.gd`.
