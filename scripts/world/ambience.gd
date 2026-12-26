class_name Ambience
extends Node3D
## Lo que se oye en cada zona: un fondo que no para y se funde con el de la siguiente al andar, y sonidos sueltos que llegan
## de algún sitio alrededor del jugador (pájaros, ranas, cuervos, lamentos…). Los braseros crepitan y los pájaros que huyen
## se oyen, y el río suena desde el trozo de orilla más cercano. Los sonidos los hace art/sonidos/ambiente.js; aquí, dónde, cada
## cuánto y a qué volumen. Todo sale por el bus
## «Ambiente».

## A quién rodean los sonidos.
var follow: Node3D
var birds: Birds
## Todas las luces del mapa, para saber dónde hay fuego.
var lamps: Array[Dictionary] = []

const PATH := "res://assets/sounds/ambiente/%s.ogg"
const BUS := &"Ambiente"
## Volumen (dB) del fondo de cada zona, segundos que tarda en aparecer al empezar y lo deprisa que sigue al jugador.
const BEDS := [-5.0, -1.0, -5.0, -3.0, -3.0]
const FADE_IN := 2.5
const CATCH_UP := 0.8
## Sonidos sueltos: cuántas variantes, en qué zonas, segundos entre uno y otro, a qué distancia (m), a qué altura (m) y a qué
## volumen (dB). «where»: solo desde el agua, desde un cuervo posado o desde el campanario hundido.
const CALLS := [
	{"sound": "pajaro", "many": 5, "zones": [0], "every": Vector2(2.0, 7.0), "away": Vector2(10, 34), "high": Vector2(3, 9), "volume": -6.0},
	{"sound": "pajaro", "many": 5, "zones": [1], "every": Vector2(6.0, 16.0), "away": Vector2(18, 45), "high": Vector2(5, 12), "volume": -5.0},
	{"sound": "cuco", "many": 1, "zones": [0, 1], "every": Vector2(28.0, 65.0), "away": Vector2(40, 60), "high": Vector2(6, 12), "volume": 0.0},
	{"sound": "carpintero", "many": 2, "zones": [1], "every": Vector2(16.0, 42.0), "away": Vector2(22, 48), "high": Vector2(4, 9), "volume": -1.0},
	{"sound": "crujido", "many": 3, "zones": [1, 3], "every": Vector2(14.0, 34.0), "away": Vector2(9, 24), "high": Vector2(1, 5), "volume": -9.0},
	{"sound": "rana", "many": 4, "zones": [2], "every": Vector2(1.2, 4.5), "away": Vector2(8, 32), "high": Vector2(0, 0.2), "volume": -4.0, "where": "agua"},
	{"sound": "burbujas", "many": 3, "zones": [2], "every": Vector2(3.0, 9.0), "away": Vector2(4, 16), "high": Vector2(0, 0.1), "volume": -8.0, "where": "agua"},
	{"sound": "chapuzon", "many": 2, "zones": [2], "every": Vector2(16.0, 40.0), "away": Vector2(12, 28), "high": Vector2(0, 0.1), "volume": -5.0, "where": "agua"},
	{"sound": "cuervo", "many": 3, "zones": [2, 3], "every": Vector2(6.0, 17.0), "volume": -3.0, "where": "cuervo"},
	{"sound": "buho", "many": 1, "zones": [3], "every": Vector2(24.0, 55.0), "away": Vector2(28, 50), "high": Vector2(5, 10), "volume": 0.0},
	{"sound": "rama", "many": 2, "zones": [3], "every": Vector2(18.0, 48.0), "away": Vector2(7, 16), "high": Vector2(0, 0.3), "volume": -6.0},
	{"sound": "lamento", "many": 3, "zones": [3], "every": Vector2(26.0, 60.0), "away": Vector2(30, 55), "high": Vector2(1, 2), "volume": 0.0},
	{"sound": "campana", "many": 1, "zones": [3], "every": Vector2(55.0, 120.0), "away": Vector2(50, 60), "high": Vector2(6, 10), "volume": 1.0},
	{"sound": "campana", "many": 1, "zones": [2], "every": Vector2(38.0, 80.0), "volume": 2.0, "where": "campanario"},
	{"sound": "crujido", "many": 3, "zones": [2], "every": Vector2(9.0, 24.0), "away": Vector2(8, 24), "high": Vector2(0, 3), "volume": -10.0},
	{"sound": "lava", "many": 3, "zones": [4], "every": Vector2(1.5, 5.0), "away": Vector2(6, 22), "high": Vector2(0, 0.2), "volume": -7.0},
	{"sound": "erupcion", "many": 2, "zones": [4], "every": Vector2(20.0, 50.0), "away": Vector2(50, 60), "high": Vector2(5, 15), "volume": 3.0},
	{"sound": "crujido", "many": 3, "zones": [4], "every": Vector2(20.0, 45.0), "away": Vector2(10, 24), "high": Vector2(1, 4), "volume": -9.0},
]
## Cuántos sueltos pueden sonar a la vez; hasta dónde llegan (m), a qué distancia suenan a su volumen y cuánto varía el tono.
const VOICES := 10
const REACH := 90.0
const NEAR := 11.0
const VARY := 0.07
## Cuántos braseros crepitan a la vez, desde qué distancia (m) y a qué volumen (dB).
const FIRES := 2
const FIRE_REACH := 24.0
const FIRE := -3.0
## El río y su cascada: hasta dónde llegan (m), a qué distancia suenan a su volumen, y a qué volumen (dB).
const WATER := {"rio": [75.0, 9.0, -3.0], "cascada": [170.0, 22.0, 3.0]}

var _beds: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _fires: Array[AudioStreamPlayer3D] = []
var _river: AudioStreamPlayer3D
var _fall: AudioStreamPlayer3D
## El cauce del río, y por qué punto de él va el sonido.
var _course := []
## Dónde hay fuego.
var _burning: Array[Vector3] = []
## Segundos que le quedan a cada sonido suelto, y la última variante que sonó.
var _next: Array[float] = []
var _last := {}
var _kept := {}
## Cuánto se oye de cada zona.
var _mood := PackedFloat32Array()
var _loud := 0.0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for zone in BEDS.size():
		var bed := AudioStreamPlayer.new()
		bed.stream = _looped("fondo_%d" % zone)
		bed.bus = BUS
		add_child(bed)
		_beds.append(bed)
	for i in VOICES:
		_voices.append(_speaker(REACH, NEAR))
	for i in FIRES:
		var fire := _speaker(FIRE_REACH, 4.0)
		fire.stream = _looped("fuego")
		fire.volume_db = FIRE
		_fires.append(fire)
	_course = River.course(0)
	_river = _water_voice("rio")
	_fall = _water_voice("cascada")
	_fall.position = _fall_at()
	for lamp in lamps:
		if lamp.has("fire"):
			_burning.append(lamp["at"])
	# Se leen todos ya: hacerlo a mitad de camino daría un tirón.
	for one: Dictionary in CALLS + [{"sound": "bandada", "many": 2}, {"sound": "alas", "many": 2}]:
		if one.has("every"):
			_next.append(_rng.randf_range(0.5, one["every"].y))
		for n: int in one["many"]:
			_sound(one["sound"], n + 1)
	if birds:
		birds.fled.connect(_on_birds_fled)


func _water_voice(id: String) -> AudioStreamPlayer3D:
	var voice := _speaker(WATER[id][0], WATER[id][1])
	voice.stream = _looped(id)
	voice.volume_db = WATER[id][2]
	return voice


## Al pie de la cascada: donde el agua más baja de un punto al siguiente.
func _fall_at() -> Vector3:
	var best := 1
	for i in range(1, _course.size()):
		if _course[i - 1][1] - _course[i][1] >= _course[best - 1][1] - _course[best][1]:
			best = i
	return Vector3(_course[best][0].x, _course[best][1] + 1.0, _course[best][0].y)


## El río se oye desde la orilla más cercana, y se para cuando no llega.
func _follow_river(here: Vector3, delta: float) -> void:
	var flat := Vector2(here.x, here.z)
	var near := INF
	var at := Vector3.ZERO
	for one: Array in _course:
		var away := flat.distance_to(one[0]) - float(one[2])
		if away < near:
			near = away
			# De pie en la orilla viene de delante; en el puente, de debajo.
			var middle: Vector2 = one[0]
			var shore := middle + (flat - middle).limit_length(float(one[2]) * 0.8)
			at = Vector3(shore.x, one[1], shore.y)
	_river.position = at if not _river.playing else _river.position.lerp(at, 1.0 - exp(-delta * 4.0))
	for one: Array in [[_river, near, "rio"], [_fall, here.distance_to(_fall.position), "cascada"]]:
		var voice: AudioStreamPlayer3D = one[0]
		var heard: bool = one[1] < WATER[one[2]][0]
		if heard and not voice.playing:
			voice.play(_rng.randf() * voice.stream.get_length())
		elif not heard and voice.playing:
			voice.stop()


func _speaker(reach: float, near: float) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.bus = BUS
	speaker.max_distance = reach
	speaker.unit_size = near
	add_child(speaker)
	return speaker


func _looped(id: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(PATH % id)
	stream.loop = true
	return stream


func _sound(id: String, variant: int) -> AudioStream:
	var path := PATH % ("%s_%d" % [id, variant])
	if not _kept.has(path):
		_kept[path] = load(path)
	return _kept[path]


func _process(delta: float) -> void:
	if follow == null:
		return
	var here := follow.global_position
	_blend(Terrain.shares(here.x, here.z), delta)
	var zone := Terrain.zone_at(here)
	for i in CALLS.size():
		var one: Dictionary = CALLS[i]
		if not zone in one["zones"]:
			continue
		_next[i] -= delta
		if _next[i] <= 0.0:
			_next[i] = _rng.randf_range(one["every"].x, one["every"].y)
			var at := _place(one, here)
			if at != Vector3.INF:
				play(one["sound"], one["many"], at, one["volume"])
	_follow_river(here, delta)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.4
		_tend_fires(here)


## Un fuego que se enciende con la partida en marcha.
func add_fire(at: Vector3) -> void:
	_burning.append(at)


## Los fondos de las zonas entre las que se está, sin que baje el volumen a medio camino.
func _blend(want: PackedFloat32Array, delta: float) -> void:
	if _mood.is_empty():
		_mood = want
	var gap := 0.0
	for zone in _beds.size():
		gap = maxf(gap, absf(want[zone] - _mood[zone]))
	_loud = move_toward(_loud, 1.0, delta / FADE_IN)
	for zone in _beds.size():
		# De golpe si se aparece en otro sitio; y al final también: si no, el otro fondo se quedaría de más, muy bajito.
		_mood[zone] = want[zone] if gap > 0.9 or gap < 0.03 else lerpf(_mood[zone], want[zone], 1.0 - exp(-delta * CATCH_UP))
		var bed := _beds[zone]
		var part := sqrt(_mood[zone]) * _loud
		if part < 0.1:
			bed.stop()
			continue
		bed.volume_db = BEDS[zone] + linear_to_db(part)
		if not bed.playing:
			# Cada vez por un sitio distinto.
			bed.play(_rng.randf() * bed.stream.get_length())


## De dónde llega. Vector3.INF si no hay ningún sitio.
func _place(one: Dictionary, here: Vector3) -> Vector3:
	var where: String = one.get("where", "")
	if where == "cuervo":
		var sitting: Array[Vector3] = []
		if birds:
			for b in birds.birds:
				if b.data == Birds.CROW and b.flying < 0.0:
					sitting.append(b.at)
		return Vector3.INF if sitting.is_empty() else sitting[_rng.randi() % sitting.size()]
	if where == "campanario":
		for it in Buildings.all():
			if it["id"] == "campana_ahogada":
				var bell := (it["where"] as Transform3D).origin + Vector3(0, 13.0, 0)
				return bell if here.distance_to(bell) < REACH else Vector3.INF
	for tries in 8:
		var turn := _rng.randf() * TAU
		var at := Terrain.on_ground(here + Vector3(cos(turn), 0, sin(turn)) * _rng.randf_range(one["away"].x, one["away"].y))
		if where == "agua":
			if at.y > Terrain.WATER - 0.05:
				continue
			at.y = Terrain.WATER
		return at + Vector3(0, _rng.randf_range(one["high"].x, one["high"].y), 0)
	return Vector3.INF


## Toca una variante en ese sitio, sin repetir la última. Si no queda voz libre, calla.
func play(id: String, many: int, at: Vector3, volume: float) -> void:
	for voice in _voices:
		if voice.playing:
			continue
		var variant := _rng.randi_range(1, many)
		if variant == _last.get(id, 0):
			variant = variant % many + 1
		_last[id] = variant
		voice.stream = _sound(id, variant)
		voice.volume_db = volume + _rng.randf_range(-3.0, 0.0)
		voice.pitch_scale = _rng.randf_range(1.0 - VARY, 1.0 + VARY)
		voice.global_position = at
		voice.play()
		return


func _on_birds_fled(at: Vector3, crow: bool) -> void:
	play("alas" if crow else "bandada", 2, at, -2.0)
	if crow:
		play("cuervo", 3, at, -1.0)


## Pone cada fuego en uno de los braseros cercanos. Solo cambia de brasero cuando el suyo ya no se oye.
func _tend_fires(here: Vector3) -> void:
	var near := _burning.filter(func(at: Vector3) -> bool: return here.distance_to(at) < FIRE_REACH)
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return here.distance_squared_to(a) < here.distance_squared_to(b))
	for fire in _fires:
		if fire.playing and here.distance_to(fire.position) > FIRE_REACH + 8.0:
			fire.stop()
		if fire.playing:
			near.erase(fire.position)
	for fire in _fires:
		if not fire.playing and not near.is_empty():
			fire.position = near.pop_front()
			fire.play(_rng.randf() * fire.stream.get_length())
