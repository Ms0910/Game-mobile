class_name SwordSound
extends RefCounted
## Cómo suena la espada: el silbido de la hoja, el golpe (según contra qué) y al sacarla y guardarla. Los sonidos los hace
## art/sonidos/espada.js; aquí, cuándo y a qué volumen.

const PATH := "res://assets/sounds/espada/%s.ogg"
## Volumen (dB) del silbido, de los golpes y de la vaina.
const SWING := -5.0
const HIT := 0.0
const SHEATH := -3.0
## Y del aviso antes de atacar.
const WARN := -4.0
## Lo que se adelanta el silbido al corte (s): la hoja ya viene deprisa cuando empieza a cortar.
const LEAD := 0.05
## Lo que varía el tono de un golpe a otro, para que no canse.
const VARY := 0.07

## Los que ya han sonado.
static var _kept := {}


static func stream(what: String) -> AudioStream:
	if not _kept.has(what):
		_kept[what] = load(PATH % what)
	return _kept[what]


## La hoja corta el aire.
static func swing(world: Node, at: Vector3, heavy: bool) -> void:
	_play(world, at, _pick("tajo", heavy), SWING)


## La hoja da en algo: `stuff`, «cuerpo» o «paja».
static func hit(world: Node, at: Vector3, stuff: String, heavy: bool) -> void:
	_play(world, at, _pick("golpe_" + stuff, heavy), HIT)


## Dos hojas que chocan: un golpe parado, o devuelto (`parry`).
static func clash(world: Node, at: Vector3, parry: bool) -> void:
	_play(world, at, "parada" if parry else ["choque_a", "choque_b"].pick_random(), HIT)


## El aire al esquivar.
static func dodge(world: Node, at: Vector3) -> void:
	_play(world, at, "esquiva", SWING)


## El filo, que canta un momento: avisa de que va a atacar.
static func warn(world: Node, at: Vector3) -> void:
	_play(world, at, "aviso", WARN)


## «sacar» o «guardar».
static func sheath(world: Node, at: Vector3, what: String) -> void:
	_play(world, at, what, SHEATH)


static func _pick(what: String, heavy: bool) -> String:
	return what + ("_fuerte" if heavy else ["_a", "_b"].pick_random())


static func _play(world: Node, at: Vector3, what: String, volume: float) -> void:
	MagicSound._play(world, at, stream(what), volume, randf_range(1.0 - VARY, 1.0 + VARY))
