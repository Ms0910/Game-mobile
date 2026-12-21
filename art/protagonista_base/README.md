# Muñeco base (protagonista actual)

Modelo de Meshy AI («Character Turnaround Study»), optimizado a ~31k triángulos.
El juego usa `assets/models/protagonista_base.glb` (ver `HeroModel.CURRENT` en
`scripts/world/hero_model.gd`).

`protagonista_base_mixamo.zip` es el mismo modelo en OBJ + MTL + textura, para
subirlo a [Mixamo](https://www.mixamo.com) (no acepta .glb). Está en metros, con Y
hacia arriba y mirando hacia +Z.

## Riggear y animar en Mixamo

1. **Upload Character** → arrastra el `.zip`.
2. Si no aparece de frente, gíralo con los botones de rotación hasta verle la cara.
3. Coloca los marcadores del auto-rig: barbilla, muñecas, codos, rodillas e ingle.
   «Skeleton LOD»: *Standard Skeleton (65)*.
4. Elige las animaciones. Para el juego:

   | Juego | Busca en Mixamo |
   |---|---|
   | Reposo | *Idle* |
   | Caminar | *Walking* (marca **In Place**) |
   | Caminar cargando | *Carrying* / *Walking With Box* (In Place) — opcional |
   | Cosechar | *Picking Up* |
   | Entregar | *Giving* / *Putting Down* |
   | Celebrar | *Cheering* / *Victory* |

5. **Download** de cada una en formato **FBX Binary**, 30 fps:
   la primera **With Skin**, las demás **Without Skin**.
6. Nombra cada archivo por su papel (`idle.fbx`, `walk.fbx`, `pickup.fbx`…): Mixamo
   llama a todos los clips «mixamo.com» y el nombre del archivo es lo que dice cuál es.
