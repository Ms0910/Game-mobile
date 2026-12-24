class_name Chime
extends RefCounted
## Avisos que suenan igual estés donde estés: subir de nivel, cumplir una misión, encender una hoguera, comerciar y la llegada del jefe. Los hace
## art/sonidos/avisos.js.

const PATH := "res://assets/sounds/avisos/%s.ogg"
const VOLUME := -5.0


## `what`: «nivel», «mision», «jefe», «temblor», «hoguera» o «moneda».
static func play(world: Node, what: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = Sound.stream(PATH % what)
	player.volume_db = VOLUME
	player.bus = Sound.EFFECTS
	player.finished.connect(player.queue_free)
	world.add_child(player)
	player.play()
