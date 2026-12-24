class_name BowSound
extends RefCounted
## Cómo suena el arco: la madera al tensarlo, la cuerda al soltar y la flecha al clavarse. Los sonidos los hace
## art/sonidos/arco.js.

const PATH := "res://assets/sounds/arco/%s.ogg"
## Volumen (dB) al tensar, al soltar (floja y tensada del todo) y al clavarse.
const DRAW := -2.0
const LOOSE := Vector2(-9.0, -2.0)
const HIT := -1.0
const VARY := 0.06


static func draw(world: Node, at: Vector3) -> void:
	Sound.play(world, at, Sound.stream(PATH % "tensar"), DRAW, VARY)


## `power`: lo tensado que estaba, de 0 a 1.
static func loose(world: Node, at: Vector3, power: float) -> void:
	Sound.play(world, at, _pick("soltar"), lerpf(LOOSE.x, LOOSE.y, power), VARY)


## Se clava: `stuff`, «cuerpo», «paja» o «suelo».
static func hit(world: Node, at: Vector3, stuff: String) -> void:
	Sound.play(world, at, _pick(stuff), HIT, VARY)


static func _pick(what: String) -> AudioStream:
	return Sound.stream(PATH % (what + ["_a", "_b"].pick_random()))
