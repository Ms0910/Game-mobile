extends Node
## Primera escena del juego (vacía): Game ya cargó la partida, así que aquí solo se decide
## si se empieza creando el personaje o directamente en el bosque.


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred(Scenes.first_scene(Game.has_character()))
