class_name Voice
extends AudioStreamPlayer3D
## La voz de quien pelea: el esfuerzo de los golpes, el dolor y la caída. Los sonidos los hace art/sonidos/voces.js. Va
## dentro del cuerpo, y no se pisa a sí misma.

const PATH := "res://assets/sounds/voces/%s_%s_%s.ogg"
const LINES := {"golpe": ["a", "b", "c"], "fuerte": ["a", "b"], "dolor": ["a", "b", "c"], "caida": ["a"]}
## Volumen (dB) de cada cosa, y cada cuántas veces se oye: en los golpes normales, no siempre.
const VOLUME := {"golpe": -11.0, "fuerte": -7.0, "dolor": -6.0, "caida": -5.0}
const OFTEN := {"golpe": 0.45, "fuerte": 1.0, "dolor": 0.8, "caida": 1.0}
## Lo que espera entre una y otra (s), salvo la caída.
const WAIT := 0.35
const VARY := 0.05

## «masculino» o «femenino», y lo grave que la tiene (1, normal).
var who := "masculino"
var tone := 1.0
var _said := -10.0
var _last := ""


func _init() -> void:
	Sound.place(self)
	bus = &"Voces"
	position.y = 2.2


func say(what: String) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if what != "caida" and (now - _said < WAIT or randf() > float(OFTEN[what])):
		return
	_said = now
	var letters: Array = LINES[what].filter(func(one: String) -> bool: return what + one != _last)
	var letter: String = LINES[what][0] if letters.is_empty() else letters.pick_random()
	_last = what + letter
	stream = Sound.stream(PATH % [who, what, letter])
	volume_db = VOLUME[what]
	pitch_scale = tone * randf_range(1.0 - VARY, 1.0 + VARY)
	play()
