class_name Scenes
extends RefCounted
## Rutas de las escenas y a cuál se va al abrir el juego.

const BOOT := "res://scenes/boot.tscn"
const CHARACTER_CREATION := "res://scenes/character_creation.tscn"
## El bosque (escena principal del juego).
const WORLD := "res://scenes/main.tscn"


## Con un personaje ya creado se va directo al bosque; si no, a crearlo.
static func first_scene(has_character: bool) -> String:
	return WORLD if has_character else CHARACTER_CREATION
