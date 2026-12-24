class_name Sound
extends RefCounted
## Toca un sonido en un sitio del mundo. Lo usan SwordSound, MagicSound, BowSound y Footsteps, que dicen cuál y cuándo.

const EFFECTS := &"Efectos"
## A qué distancia de la cámara suenan a su volumen (m): lo que hay más o menos hasta el personaje.
const NEAR := 6.0

## Los que ya han sonado, para no volver a leerlos del disco.
static var _kept := {}


static func stream(path: String) -> AudioStream:
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]


## `vary`: lo que cambia el tono de una vez a otra, para que no canse. Se borra solo al acabar.
static func play(world: Node, at: Vector3, sound: AudioStream, volume := 0.0, vary := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	place(player)
	player.stream = sound
	player.volume_db = volume
	player.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	player.finished.connect(player.queue_free)
	world.add_child(player)
	player.global_position = at
	player.play()


static func place(player: AudioStreamPlayer3D) -> void:
	player.bus = EFFECTS
	player.unit_size = NEAR
	player.max_db = 0.0
	# Sin apagar los agudos con la distancia: los chasquidos se perderían.
	player.attenuation_filter_cutoff_hz = 20500.0
