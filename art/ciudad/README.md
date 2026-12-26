# La ciudad y las ruinas

Todo se hace por código: no hay modelos ni texturas de fuera.

1. **Texturas.** `pip install numpy scipy pillow && python3 art/ciudad/texturas.py [nombre…]` dibuja cada material a 2048 px, sin costura, y
   lo deja en `assets/textures/ciudad/`: `_color` (el alfa es la altura) y `_relieve` (normales).
2. **Modelos.** `godot --headless --path . -s res://art/ciudad/crear_ciudad.gd [-- nombre…]` levanta las casas, la muralla, el Árbol Madre, las
   estatuas y lo demás, y los deja en `assets/models/ciudad/` con sus materiales. Sin nombres, todos: tarda unos segundos. Las piezas con las que se
   construye (sillares, vigas, tejados, curvas, torneados) están en `taller.gd`. Cada malla lleva apuntado con qué se choca (`solids`) y
   dónde da luz (`glows`).
3. **La Ciénaga.** `godot --headless --path . -s res://art/ciudad/crear_cienaga.gd [-- nombre…]` hace, con las mismas piezas y en la misma carpeta, lo del
   segundo mapa: palafitos, casas ahogadas, barcas, el Gran Mangle, el esqueleto, el Barquero, los mangles, los nenúfares y los farolillos. Aquí el agua está
   en y = 0, y se colocan con `afloat`.

El material de la obra es `assets/shaders/obra.gdshader`: pinta la piedra, la madera y el yeso según el mundo, y en cada pieza se puede
cambiar el color del yeso (`wash`) y lo quemada que está (`burnt`). La tela, la hiedra y la paja, `tela.gdshader`. Las hojas y las
barbas de musgo, `follaje.gdshader`.

Dónde va cada cosa: la ciudad, `scripts/world/city.gd`; los caminos, `scripts/world/landmarks.gd`. Las pone `scripts/world/buildings.gd`.
