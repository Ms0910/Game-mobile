# Reino Micelial 🍄

Juego **idle arcade 3D** de fantasía para **Android** e **iOS**, hecho con **Godot 4.5**.
Cosecha hongos mágicos, conviértelos en esencia, invoca gólems ayudantes y purifica
el bosque de la Marchitez.

El diseño completo está en [DISEÑO.md](DISEÑO.md).

## Cómo abrirlo

1. Descarga **Godot 4.5** (versión estándar, no hace falta la de .NET): <https://godotengine.org/download>
2. Abre Godot → **Importar** → elige la carpeta de este repositorio (`project.godot`).
3. Pulsa **F5** (o el botón ▶) para jugar en el ordenador.

**Controles:** arrastra con el ratón (o el dedo en el móvil) para moverte,
o usa las flechas del teclado.

## Pruebas

Se ejecutan sin pantalla:

```bash
# Economía: costes, altar, círculos, mejoras, offline y guardado
godot --headless --path . -s res://tests/run_tests.gd

# Bucle completo en el mundo 3D: joystick, cosechar, entregar, recoger,
# construir, tienda, gólems y purificar
godot --headless --path . --fixed-fps 60 -s res://tests/world_smoke_test.gd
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

## Dónde cambiar cosas

- **Números, costes y posiciones del mapa:** `scripts/game_data.gd`
- **Protagonista:** modelo de Blender en `art/amanita/` (se regenera con
  `create_amanita.py`), usado en el juego desde `assets/models/protagonista.glb` y
  animado en `scripts/world/amanita_model.gd`; ver [docs/arte/README.md](docs/arte/README.md)
- **Aspecto de las demás piezas 3D** (hongos, árboles, casa…): `scripts/world/props.gd`
- **Cámara y luz:** constantes al principio de `scripts/world/world.gd`
- **Interfaz:** `scripts/ui/hud.gd` y `scripts/ui_theme.gd`
