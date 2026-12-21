# Personaje en T-pose (para riggear en Mixamo)

Modelo de Meshy AI («Normal Physique Character»), generado en T-pose para que el
auto-rig de Mixamo no estire la piel de las axilas.

- `personaje_mixamo.zip`: OBJ + MTL + textura, ~30k triángulos, en metros, con Y
  hacia arriba y mirando hacia +Z. **Es el que se sube a Mixamo.**
- `personaje_tpose.glb`: el mismo modelo optimizado, en glTF.

El FBX que exporta Meshy no sirve directamente: guarda la malla a escala diminuta
dentro de un nodo escalado ×100 y girado, con ~517k triángulos, y Mixamo responde
«unable to map your existing skeleton». Este zip lleva la escala ya aplicada.

Los pasos de Mixamo y las animaciones que necesita el juego están en
[../protagonista_base/README.md](../protagonista_base/README.md#riggear-y-animar-en-mixamo).

## En el juego

Es el protagonista actual (`HeroModel.CURRENT = "mixamo"`). Del «Male Locomotion
Pack» de Mixamo, el juego usa:

| Archivo en `assets/models/personaje/` | Papel |
|---|---|
| `personaje_mixamo.fbx` | Personaje con esqueleto (With Skin) |
| `idle.fbx` | Reposo |
| `walking.fbx` | Caminar (velocidad baja) |
| `run.fbx` (*standard run*) | Correr (a partir del 60 % de la velocidad) |
| `jump.fbx` | Saltar (Espacio o botón A) y celebrar |

Las animaciones del pack no van en el sitio: el juego le quita a la cadera el avance
horizontal al cargarlas. Los giros y desplazamientos laterales del pack están en
`mixamo_extra/` por si se usan más adelante.

## Normales

El OBJ de `personaje_mixamo.zip` tiene las normales con Z arriba (las posiciones van con Y
arriba), y Mixamo las conservó en el FBX. Godot las corrige al importar con
`scripts/import/normales_mixamo.gd`. Si se vuelve a subir a Mixamo un OBJ con las normales
bien, hay que quitar ese script de `personaje_mixamo.fbx.import`.
