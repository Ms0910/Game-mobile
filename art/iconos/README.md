# Iconos de los objetos

`godot --path . -s res://art/iconos/crear_iconos.gd` hace el icono de cada objeto de `GameData.GEAR` y lo deja en
`assets/textures/iconos/<id>.png` (abre una ventana unos segundos: hay que dibujarlos). Con `-- anillo_ambar capa_hojas` hace
solo esos.

Un maniquí se pone el objeto, se esconde el cuerpo y se le saca una foto con el fondo transparente, así que el icono es
siempre lo mismo que se ve puesto. Hay que volver a pasarlo con un objeto nuevo o si cambia el aspecto de alguno. Desde dónde
se mira cada hueco y cuánto se acerca está en `VIEWS`. El marco, el fondo y el color de la rareza los pone la interfaz
(`scripts/ui/item_slot.gd`).

Los arcos se aclaran un poco (`_lighten`): son finos y de madera oscura, y en pequeño no se distinguirían del fondo.

Los iconos se importan con mipmaps (`mipmaps/generate=true` en su `.import`), para que se vean bien pequeños.
