class_name Music
extends Node
## La música: cada zona tiene su pieza, que suena entera y luego deja un rato solo con el ambiente. Al pelear entra la del
## combate (o la del jefe) y al acabar sigue la de la zona por donde iba. Las piezas las hace art/sonidos/musica.js.

const PATH := "res://assets/sounds/musica/%s.ogg"
const BUS := &"Musica"
## Volumen (dB) de la de las zonas y de las de pelea.
const CALM := -9.0
const FIGHT := -8.0
## Silencio antes de la primera pieza, y entre una y la siguiente (s).
const FIRST := 1.5
const REST := Vector2(20.0, 45.0)
## Lo que tardan en entrar y en salir (s): la de la zona y la de pelea.
const CALM_FADE := Vector2(3.0, 2.5)
const FIGHT_FADE := Vector2(0.5, 3.0)
## Lo que sigue la de pelea cuando ya no pelea nadie (s): puede que venga otro.
const HOLD := 4.0

## La zona en la que se está (su número en GameData.ZONES), y contra quién se pelea: «», «combate» o «jefe».
var zone := 0
var fight := ""

var _calm := AudioStreamPlayer.new()
var _fight := AudioStreamPlayer.new()
## Lo que suena en cada uno, lo alto que va (0 a 1) y lo que falta para la siguiente pieza.
var _calm_zone := -1
var _fight_id := ""
var _calm_part := 0.0
var _fight_part := 0.0
var _rest := FIRST
var _hold := 0.0


func _ready() -> void:
	for player: AudioStreamPlayer in [_calm, _fight]:
		player.bus = BUS
		add_child(player)
	_calm.finished.connect(func():
		_calm_zone = -1
		_rest = randf_range(REST.x, REST.y))
	# Leídas ya, para que no dé un tirón al empezar una pelea.
	for id: String in ["combate", "jefe"]:
		(Sound.stream(PATH % id) as AudioStreamOggVorbis).loop = true


## Lo que se oye ahora: «zona_N», «combate», «jefe» o «» si calla.
func playing() -> String:
	if _fight.playing:
		return _fight_id
	return "zona_%d" % _calm_zone if _calm.playing and not _calm.stream_paused else ""


func _process(delta: float) -> void:
	_hold = HOLD if fight != "" else maxf(_hold - delta, 0.0)
	if fight != "" and fight != _fight_id:
		_fight_id = fight
		_fight_part = 0.0
		_fight.stream = Sound.stream(PATH % fight)
		_fight.play()
	var fighting := _hold > 0.0
	_fight_part = move_toward(_fight_part, 1.0 if fighting else 0.0, delta / (FIGHT_FADE.x if fighting else FIGHT_FADE.y))
	_fight.volume_db = FIGHT + linear_to_db(maxf(_fight_part, 0.0001))
	if _fight_part <= 0.0 and _fight.playing:
		_fight.stop()
		_fight_id = ""
	_tend_calm(delta, fighting)


func _tend_calm(delta: float, fighting: bool) -> void:
	if _calm_zone < 0:
		_rest -= 0.0 if fighting else delta
		if _rest <= 0.0:
			_calm_zone = zone
			_calm.stream = Sound.stream(PATH % ("zona_%d" % zone))
			_calm.stream_paused = false
			_calm_part = 1.0
			_calm.volume_db = CALM
			_calm.play()
		return
	var wanted := not fighting and _calm_zone == zone
	_calm_part = move_toward(_calm_part, 1.0 if wanted else 0.0, delta / (CALM_FADE.x if wanted else CALM_FADE.y))
	_calm.volume_db = CALM + linear_to_db(maxf(_calm_part, 0.0001))
	if _calm_part > 0.0:
		_calm.stream_paused = false
	elif _calm_zone != zone:
		# Ya es otra zona: la suya empieza enseguida.
		_calm.stop()
		_calm_zone = -1
		_rest = FIRST
	else:
		_calm.stream_paused = true
