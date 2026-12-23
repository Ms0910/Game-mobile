class_name HeroFace
extends RefCounted
## Expresiones de los adultos. Cada una es una mezcla de los gestos de la cara (las formas «gesto_…»
## de art/adulto/rasgos.gd) y se pasa de una a otra poco a poco. Encima de la que toque van
## movimientos pequeños que la mantienen viva. AdultModel la lleva y le pone los pesos a la malla.

## Expresión → {gesto: peso}. "" es la cara tranquila.
const MOODS := {
	"": {},
	"alegre": {"sonreir": 0.75, "ensenar": 0.35, "ojos_entornados": 0.12, "cejas_arriba": 0.25},
	"risa": {"sonreir": 0.70, "ensenar": 0.45, "abrir": 0.38, "ojos_entornados": 0.30, "cejas_arriba": 0.40},
	"amable": {"sonreir": 0.45, "cejas_arriba": 0.12},
	"triste": {"caer": 0.55, "cejas_dentro": 0.95, "ojos_entornados": 0.12},
	"enfado": {"cejas_abajo": 1.0, "nariz": 0.55, "apretar": 0.35, "caer": 0.30, "ojos_entornados": 0.12},
	"sorpresa": {"abrir": 0.40, "redondear": 0.25, "ojos_abiertos": 1.0, "cejas_arriba": 1.0},
	"miedo": {"abrir": 0.20, "caer": 0.45, "ojos_abiertos": 1.0, "cejas_dentro": 1.0, "cejas_arriba": 0.35},
	"esfuerzo": {"apretar": 0.55, "cejas_abajo": 0.55, "nariz": 0.35, "ojos_entornados": 0.22},
	"concentrado": {"apretar": 0.25, "cejas_abajo": 0.35, "ojos_entornados": 0.10},
	"jadeo": {"abrir": 0.22, "cejas_dentro": 0.20, "nariz": 0.12},
}
const GESTURES := ["abrir", "sonreir", "caer", "redondear", "ensenar", "apretar", "ojos_abiertos",
	"ojos_entornados", "cejas_abajo", "cejas_dentro", "cejas_arriba", "nariz"]
## Rapidez con la que cambia la cara (los ojos y las cejas, antes que la boca).
const RATE := 9.0
const FAST_RATE := 14.0
## Movimientos pequeños: cuánto, y cada cuántos segundos cambian.
const FIDGET := {"sonreir": 0.05, "apretar": 0.10, "cejas_arriba": 0.08, "cejas_abajo": 0.05}
const FIDGET_EVERY := Vector2(1.2, 3.5)
## Respiración con la boca abierta (jadeo), en vueltas por segundo.
const PANT_RATE := 1.6

## Con false no hay movimientos pequeños (pruebas).
var restless := true
## Peso actual de cada gesto.
var now := {}

var _base := ""
var _mood := ""
var _left := 0.0
var _fidget := {}
var _fidget_wait := 1.0
var _time := 0.0


func _init() -> void:
	for gesture in GESTURES:
		now[gesture] = 0.0


## La expresión de fondo, la que queda cuando se acaba la de show.
func rest(mood: String) -> void:
	_base = mood


## Pone una expresión durante unos segundos.
func show(mood: String, seconds: float) -> bool:
	if not MOODS.has(mood):
		push_warning("No existe la expresión «%s» (hay: %s)." % [mood, ", ".join(MOODS.keys())])
		return false
	_mood = mood
	_left = seconds
	return true


## La que se ve ahora.
func mood() -> String:
	return _mood if _left > 0.0 else _base


func update(delta: float) -> void:
	_time += delta
	_left = maxf(_left - delta, 0.0)
	_fidget_wait -= delta
	if _fidget_wait <= 0.0:
		_fidget_wait = randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
		for gesture in FIDGET:
			_fidget[gesture] = randf() * float(FIDGET[gesture])
	var wanted: Dictionary = MOODS[mood()]
	for gesture: String in GESTURES:
		var goal := float(wanted.get(gesture, 0.0))
		if gesture == "abrir" and mood() == "jadeo":
			goal *= 0.75 + 0.45 * sin(_time * TAU * PANT_RATE)
		if restless:
			goal += float(_fidget.get(gesture, 0.0))
		var fast := gesture.begins_with("ojos") or gesture.begins_with("cejas")
		now[gesture] = lerpf(now[gesture], goal, 1.0 - exp(-delta * (FAST_RATE if fast else RATE)))
