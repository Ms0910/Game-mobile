# Reino Micelial 🍄

Juego incremental de fantasía para **Android** e **iOS**, hecho con **Godot 4.5**.
Haz crecer tu red de hongos, crea gólems y purifica el bosque de la Marchitez.

El diseño completo está en [DISEÑO.md](DISEÑO.md).

## Cómo abrirlo

1. Descarga **Godot 4.5** (versión estándar, no hace falta la de .NET): <https://godotengine.org/download>
2. Abre Godot → **Importar** → elige la carpeta de este repositorio (`project.godot`).
3. Pulsa **F5** (o el botón ▶) para jugar en el ordenador.

La ventana de escritorio se abre en vertical a tamaño reducido; el juego está
pensado para 720×1280 y se adapta a otras pantallas.

## Pruebas

La lógica del juego tiene pruebas que se ejecutan sin pantalla:

```bash
godot --headless --path . -s res://tests/run_tests.gd
```

## Exportar a móvil

En Godot: **Editor → Gestionar plantillas de exportación → Descargar**, y luego
**Proyecto → Exportar**.

- **Android:** instala Android Studio (o el SDK de Android y un JDK 17), configura
  las rutas en **Editor → Configuración del editor → Exportar → Android**,
  añade el preset *Android* y exporta un `.apk` para probar en tu móvil
  (o un `.aab` para Google Play).
- **iOS:** necesitas una **Mac con Xcode** y una cuenta de Apple Developer.
  Añade el preset *iOS*, exporta el proyecto de Xcode y compílalo desde ahí.

Guía oficial: <https://docs.godotengine.org/es/4.x/tutorials/export/index.html>

## Estructura

```
scenes/main.tscn        Escena principal
scripts/game_data.gd    Números y contenido del juego (para equilibrar, edita aquí)
scripts/game_state.gd   Estado, simulación, compras, guardado y progreso offline
scripts/main.gd         Interfaz
scripts/*.gd            Tema visual, hongo tocable, fondo animado, formato de números
tests/run_tests.gd      Pruebas de lógica
```
