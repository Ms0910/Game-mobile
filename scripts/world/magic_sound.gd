class_name MagicSound
extends RefCounted
## Cómo suena el rayo de la varita, según su rango (GameData.BOLT_RANKS): el zumbido al cargar, el aviso de que ya está y el
## relámpago. Los sonidos los hace art/sonidos/rayo.js, ya con más cuerpo y volumen en cada rango; aquí, cuándo y a qué
## volumen. Cada uno se borra solo.

const PATH := "res://assets/sounds/rayo/%s_%d%s.ogg"
## Volumen (dB) del relámpago y del aviso.
const STRIKE := -1.0
const READY := -4.0
## Lo que varía el tono de un rayo a otro, para que no canse.
const VARY := 0.06

## Sonido de ese rango: «toque» (variantes _a y _b), «cargado», «carga» o «listo».
static func stream(kind: String, rank: int, variant := "") -> AudioStream:
	return Sound.stream(PATH % [kind, clampi(rank, 1, GameData.BOLT_RANKS.size()), variant])


## El rayo sale.
static func strike(world: Node, at: Vector3, rank: int, full: bool) -> void:
	var sound := stream("cargado", rank) if full else stream("toque", rank, ["_a", "_b"].pick_random())
	Sound.play(world, at, sound, STRIKE, VARY)


## Ya está cargado del todo.
static func ready(world: Node, at: Vector3, rank: int) -> void:
	Sound.play(world, at, stream("listo", rank), READY)


## El zumbido de la varita mientras se carga: sube de volumen y de tono, y se calla poco a poco para no dar un chasquido.
class Hum extends AudioStreamPlayer3D:
	## Volumen (dB) y tono, de recién empezado a cargado del todo.
	const VOLUME := Vector2(-20.0, -5.0)
	const PITCH := Vector2(0.85, 1.25)
	## Segundos que tarda en llegar a su volumen o en callarse.
	const EASE := 0.07

	var _rank := 0
	var _want := 0.0
	var _loud := 0.0

	func _init() -> void:
		Sound.place(self)
		top_level = true

	func charge(rank: int, power: float, at: Vector3) -> void:
		global_position = at
		_want = db_to_linear(lerpf(VOLUME.x, VOLUME.y, power))
		pitch_scale = lerpf(PITCH.x, PITCH.y, power)
		if rank != _rank:
			_rank = rank
			stop()
			stream = MagicSound.stream("carga", rank)
			(stream as AudioStreamOggVorbis).loop = true
		if not playing:
			_loud = 0.0
			volume_db = -80.0
			play()

	func hush() -> void:
		_want = 0.0

	func _process(delta: float) -> void:
		if not playing:
			return
		_loud = move_toward(_loud, _want, delta / EASE * maxf(_want, db_to_linear(VOLUME.y)))
		volume_db = linear_to_db(maxf(_loud, 0.0001))
		if _want <= 0.0 and _loud <= 0.0:
			stop()
