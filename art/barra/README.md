# Arte de la barra de habilidades

`blender -b --factory-startup --python art/barra/crear_barra.py` hace todas las piezas y las deja en `assets/textures/barra/`. Detrás de
`--` se pueden pedir solo algunas (`-- dragon ala`), y con `BORRADOR=1` en el entorno salen en unos segundos, con menos detalle. El juego
solo usa los PNG: Blender no hace falta para jugar ni para exportar.

- **dragon:** la cabeza, esculpida con volúmenes que se funden unos con otros. Si cambian los ojos de sitio, hay que ajustar `EYES` en
  `scripts/ui/dragon_toggle.gd`.
- **nucleo, ala, casilla, medallon, experiencia:** relieves. Las medidas van en píxeles de la interfaz (1600x900), y son las mismas que usan
  los scripts de `scripts/ui/`: si cambia el tamaño de un dibujo, hay que cambiarlo allí. El ala es la izquierda; la derecha se refleja.
- **Emblemas** (`em_…`): los de las alas llevan el nombre de su acceso (`GameData.SYSTEMS`), y los de las habilidades, el de su «icon»
  (`GameData.SKILLS` y `SPELLS`). Para uno nuevo, basta una función `em_nombre`. Los de las clases se llaman `clase_…` («emblem» en `GameData.CLASSES`). Los de los poderes usan materias que se encienden
  (`FIRE`, `ICE`, `SPARK`…).

Todo lleva el mismo metal, los mismos cantos gastados y las mismas luces (`metal`, `worn` y `shoot`). Los PNG se importan con mipmaps
(`mipmaps/generate=true` en su `.import`), para que se vean bien pequeños.
