class_name City
extends RefCounted
## La Ciudad del Alba, en el centro del mapa: qué hay y dónde. La plaza con el Árbol Madre y la princesa; cuatro avenidas, una por
## camino; una calle en redondo, y la muralla con sus cuatro puertas. Cada barrio se parece a la tierra a la que mira: el norte vive del
## bosque, el oeste está mojado y lleno de gente que huyó de la ciénaga, el este vela a sus muertos y el sur ardió con la Puerta Quemada.
##
## Aquí se mide desde el centro (Terrain.CENTER): x hacia el este y y hacia el sur.

const PLAZA := 31.0
## La muralla tiene 16 lados: radio de sus esquinas, donde van las torres, y lo que hay del centro a la mitad de cada lado.
const SIDES := 16
const RADIUS := 118.0
const APOTHEM := 115.7
## Medio ancho de las avenidas, y la calle en redondo: su radio y su medio ancho.
const AVENUE := 4.5
const RING := 66.0
const RING_HALF := 3.6
## Hasta aquí es ciudad: no se siembra nada por su cuenta.
const EDGE := 124.0
## El patio donde se empieza: sin casas.
const YARD := Rect2(-25.0, 37.0, 50.0, 57.0)

## Casas, con lo que ocupan (ancho y fondo).
const HOUSES := {"casa_1": Vector2(8.6, 8.4), "casa_2": Vector2(10.8, 8.0), "casa_3": Vector2(8.0, 9.4), "casa_4": Vector2(9.6, 8.0), "casa_5": Vector2(9.8, 9.4), "casa_6": Vector2(9.2, 9.0)}
const RUINS := {"ruina_1": Vector2(8.4, 7.4), "ruina_2": Vector2(10.2, 7.0)}
## Lo grande, que se pone primero: [qué, dónde, de cara a qué punto, lo que ocupa].
const GREAT := [
	["capilla", Vector2(-57.0, -57.0), Vector2.ZERO, Vector2(16.0, 21.0)],
	["campanario", Vector2(33.0, -33.0), Vector2.ZERO, Vector2(7.4, 7.4)],
	["posada", Vector2(35.5, 32.5), Vector2.ZERO, Vector2(15.4, 10.4)],
	["fragua", Vector2(-34.0, 31.0), Vector2.ZERO, Vector2(10.4, 8.4)],
]
## Tono del yeso en cada barrio (norte, oeste, este y sur), y su estandarte.
const WASH := [[Color("f2e6bd"), Color("dfe0b2"), Color("f5d9a8")], [Color("b9cfc4"), Color("a9c0c4"), Color("cfd2b8")], [Color("c9c4d4"), Color("b4b1c6"), Color("d8d0cc")], [Color("eec39c"), Color("d9a98a"), Color("f0d2b0")]]
const FLAGS := ["norte", "oeste", "este", "sur"]

static var _plan: Array[Dictionary] = []
static var _greens: Array[Array] = []
static var _taken: Array[Array] = []
static var _rng := RandomNumberGenerator.new()


static func inside(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(Terrain.CENTER) < EDGE


## Empedrado: la plaza, las avenidas, la calle en redondo y lo que sale por las puertas. Lo mismo, dibujado, en suelo.gdshader.
static func paved(x: float, z: float) -> bool:
	var p := Vector2(x, z) - Terrain.CENTER
	var r := p.length()
	if r < PLAZA or absf(r - RING) < RING_HALF:
		return true
	return r < 135.0 and minf(absf(p.x), absf(p.y)) < AVENUE


## El barrio: 0 norte, 1 oeste, 2 este, 3 sur (los brazos de Terrain, empezando en 0).
static func quarter(p: Vector2) -> int:
	return Terrain.arm_of(p.x + Terrain.CENTER.x, p.y + Terrain.CENTER.y) - 1


## Las piezas de la ciudad (Buildings).
static func plan() -> Array[Dictionary]:
	if _plan.is_empty():
		_rng.seed = 1207
		_heart()
		for one: Array in GREAT:
			_build(one[0], one[1], _toward(one[1], one[2]), one[3])
		_walls()
		_houses()
		_streets()
		_yards()
	return _plan


## Árboles, matas, tumbas y velas de la ciudad, para Scenery: [qué, x, z, giro, tamaño, tono].
static func greens() -> Array[Array]:
	plan()
	return _greens


# --- Piezas ------------------------------------------------------------------------------

static func _put(id: String, p: Vector2, turn := 0.0, more := {}) -> void:
	_plan.append(Buildings.piece(id, p + Terrain.CENTER, turn, more))


static func _grow(id: String, p: Vector2, size: float, tone: Color, turn := -100.0) -> void:
	_greens.append([id, p.x + Terrain.CENTER.x, p.y + Terrain.CENTER.y, _rng.randf() * TAU if turn < -99.0 else turn, size, tone])


## Giro para que lo de `from` mire a `to`.
static func _toward(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


## Lo mismo, y apunta el sitio para que no se le ponga nada encima.
static func _build(id: String, p: Vector2, turn: float, size: Vector2, more := {}) -> void:
	_put(id, p, turn, more)
	_taken.append([p, size * 0.5, turn])


## Esquinas de un rectángulo girado.
static func _corners(p: Vector2, half: Vector2, turn: float) -> Array:
	var right := Vector2(cos(turn), -sin(turn))
	var front := Vector2(sin(turn), cos(turn))
	return [p - right * half.x - front * half.y, p + right * half.x - front * half.y, p + right * half.x + front * half.y, p - right * half.x + front * half.y]


## Si cabe ahí sin pisar otra casa, una calle ni el patio.
static func _fits(p: Vector2, size: Vector2, turn: float, on_street := false) -> bool:
	var half := size * 0.5
	var corners := _corners(p, half, turn)
	if not on_street:
		for i in 4:
			for k in 5:
				var q: Vector2 = (corners[i] as Vector2).lerp(corners[(i + 1) % 4], k / 4.0)
				var r := q.length()
				if r < PLAZA + 1.0 or r > 108.5 or absf(r - RING) < RING_HALF + 0.7 or minf(absf(q.x), absf(q.y)) < AVENUE + 0.9 or YARD.has_point(q):
					return false
	for other: Array in _taken:
		if p.distance_to(other[0]) > half.length() + (other[1] as Vector2).length():
			continue
		# Se pisan si no hay ninguna recta que los separe.
		var there := _corners(other[0], other[1], other[2])
		var apart := false
		for angle: float in [turn, turn + PI * 0.5, other[2], other[2] + PI * 0.5]:
			var axis := Vector2(cos(angle), -sin(angle))
			var a := corners.map(func(q: Vector2) -> float: return q.dot(axis))
			var b := there.map(func(q: Vector2) -> float: return q.dot(axis))
			if a.max() < b.min() or b.max() < a.min():
				apart = true
				break
		if not apart:
			return false
	return true


# --- La ciudad -----------------------------------------------------------------------------

## La plaza: el Árbol Madre en su bancal y, delante, la princesa mirando hacia la puerta por la que entró el fuego.
static func _heart() -> void:
	_put("alcorque", Vector2.ZERO)
	_put("arbol_madre", Vector2.ZERO, 0.0, {"sink": -0.7})
	_put("pedestal", Vector2(0, 17.2))
	_put("estatua", Vector2(0, 17.2), 0.0, {"high": 2.7})
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		_put("farola_ciudad", Vector2.from_angle(a) * 27.5, PI * 0.5 - a)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_put("banco", Vector2.from_angle(a) * 14.2, PI * 0.5 - a)
	# El mercado, a los dos lados de la plaza.
	for i in 5:
		for side: float in [0.0, PI]:
			var a := side + (i - 2) * 0.27 + (0.135 if i < 2 else -0.135) * 0.0
			if absf(i - 2) < 1:
				continue
			var p := Vector2.from_angle(a) * 23.6
			_put("puesto", p, _toward(p, Vector2.ZERO) + _rng.randf_range(-0.06, 0.06))
			if i % 2 == 0:
				var q := Vector2.from_angle(a + 0.12) * 25.4
				_put("barriles", q, _rng.randf() * TAU)
	_put("pozo", Vector2(-17.5, -17.5))
	_put("carreta", Vector2(20.0, -16.0), 2.2)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0 + 0.1
		_grow("arbusto", Vector2.from_angle(a) * 8.0, _rng.randf_range(0.35, 0.55), Color(0.95, 0.85, 0.5))
	for i in 14:
		var a := PI * 0.5 + (i - 6.5) * 0.055
		_put("vela", Vector2.from_angle(a) * (20.9 + 0.4 * (i % 3)), _rng.randf() * TAU)


## Muralla, torres y las cuatro puertas. La del sur y lo que tiene al lado ardieron.
static func _walls() -> void:
	for i in SIDES:
		var a := TAU * i / SIDES
		var out := Vector2.from_angle(a)
		var turn := PI * 0.5 - a
		var soot := smoothstep(0.55, 1.0, out.y) * 0.85
		if i % 4 == 0:
			_put("puerta", out * APOTHEM, turn, {"burnt": 1.0 if i == 4 else 0.0})
			for side: float in [-1.0, 1.0]:
				_put("muralla_corta", out * APOTHEM + out.orthogonal() * side * 16.9, turn, {"burnt": soot})
		else:
			_put("muralla", out * APOTHEM, turn, {"burnt": soot})
		var corner := a + PI / SIDES
		_put("torre", Vector2.from_angle(corner) * RADIUS, PI * 0.5 - corner, {"burnt": smoothstep(0.55, 1.0, sin(corner)) * 0.85})


static func _houses() -> void:
	# A los lados de cada avenida, y luego en redondo: de cara a la plaza, a la calle y a la muralla.
	for arm in 4:
		var out := Terrain.OUT[arm + 1]
		var side := out.orthogonal()
		for way: float in [-1.0, 1.0]:
			for v: float in [38.0, 48.5, 57.0, 75.5, 86.0, 96.5, 104.0]:
				_house(out * v + side * way * 10.2, PI + atan2(side.x * way, side.y * way))
	for ring: Array in [[37.5, false], [56.0, true], [76.0, false], [89.5, true], [102.0, false]]:
		var r: float = ring[0]
		var a := 0.0
		while a < TAU:
			var p := Vector2.from_angle(a) * r
			# Se prueba a cada paso: donde quepa una, queda.
			_house(p, PI * 0.5 - a + (0.0 if ring[1] else PI))
			a += 1.6 / r


static func _house(p: Vector2, turn: float) -> void:
	var where := quarter(p)
	var fire := smoothstep(28.0, 95.0, p.y) if where == 3 else 0.0
	var kinds := RUINS if fire > 0.0 and _rng.randf() < fire * 0.62 else HOUSES
	var id: String = kinds.keys()[_rng.randi() % kinds.size()]
	turn += _rng.randf_range(-0.035, 0.035)
	if not _fits(p, kinds[id] as Vector2 + Vector2(0.5, 0.3), turn):
		return
	var more := {"wash": WASH[where][_rng.randi() % 3]}
	if fire > 0.0:
		more["burnt"] = clampf(fire * _rng.randf_range(0.7, 1.2), 0.0, 1.0)
		# Donde ya no vive nadie no hay luz.
		more["dark"] = more["burnt"] > 0.5
	_build(id, p, turn, kinds[id], more)
	_doorstep(p, kinds[id], turn, where, fire)


## Lo que cada barrio deja delante de sus casas.
static func _doorstep(p: Vector2, size: Vector2, turn: float, where: int, fire: float) -> void:
	var front := Vector2(sin(turn), cos(turn))
	var right := Vector2(cos(turn), -sin(turn))
	var at := p + front * (size.y * 0.5 + 0.7) + right * size.x * 0.36 * (1.0 if _rng.randf() < 0.5 else -1.0)
	if fire > 0.35:
		if _rng.randf() < 0.55:
			_small("escombro", at, 2.4, {"burnt": 0.8, "size": _rng.randf_range(0.6, 1.0)})
		return
	var dice := _rng.randf()
	match where:
		0:
			if dice < 0.45:
				_grow("arbusto", at, _rng.randf_range(0.45, 0.7), Color(0.85, 0.85, 0.5))
			elif dice < 0.62:
				_small("barriles", at, 1.8)
		1:
			if dice < 0.35:
				_small("barriles", at, 1.8)
			elif dice < 0.75:
				_grow("setas", at, _rng.randf_range(0.6, 1.1), Color(0.25, 0.9, 0.7))
		2:
			if dice < 0.65:
				_small("vela", at, 0.8)
		3:
			if dice < 0.3:
				_small("carreta", at, 2.6, {"burnt": 0.4})


static func _small(id: String, at: Vector2, wide: float, more := {}) -> void:
	var turn := _rng.randf() * TAU
	if minf(absf(at.x), absf(at.y)) > AVENUE - 0.6 and _fits(at, Vector2.ONE * wide, turn, true):
		_build(id, at, turn, Vector2.ONE * wide, more)


## Farolas, estandartes y guirnaldas de las avenidas, y las farolas de la calle en redondo.
static func _streets() -> void:
	for arm in 4:
		var out := Terrain.OUT[arm + 1]
		var side := out.orthogonal()
		var turn := atan2(out.x, out.y)
		for i in 9:
			var v := 36.0 + i * 9.0
			if absf(v - RING) < RING_HALF + 1.0:
				continue
			var way := 1.0 if i % 2 == 0 else -1.0
			if arm == 3 and v > 58.0 and v < 88.0:
				# En el patio se pelea y se dispara: las farolas, a los lados.
				_put("farola_ciudad", out * v + side * way * 11.5, turn + PI * 0.5)
				continue
			var ash := {"burnt": 0.8, "dark": true} if arm == 3 and v > 80.0 else {}
			_put("farola_ciudad", out * v + side * way * (AVENUE + 0.45), turn + PI * 0.5, ash)
			_put("estandarte_" + FLAGS[arm], out * v - side * way * (AVENUE + 0.45), turn + PI, ash)
		if arm < 2:
			for v: float in [43.0, 52.0, 80.0, 92.0]:
				_put("guirnalda", out * v, turn, {"high": 6.9})
	for i in 20:
		var a := TAU * (i + 0.5) / 20.0
		var p := Vector2.from_angle(a) * (RING - RING_HALF - 0.4)
		if minf(absf(p.x), absf(p.y)) > AVENUE + 2.0 and not YARD.has_point(p):
			_put("farola_ciudad", p, PI * 0.5 - a, {"burnt": 0.7, "dark": true} if p.y > 40.0 else {})


## Los huecos entre las casas: huerto y arboleda al norte, setas y sauces al oeste, tumbas al este, y al sur, lo quemado.
static func _yards() -> void:
	for i in 420:
		var r := sqrt(_rng.randf_range(0.10, 0.86)) * RADIUS
		var p := Vector2.from_angle(_rng.randf() * TAU) * r
		var where := quarter(p)
		if YARD.grow(-1.0).has_point(p) or not _fits(p, Vector2(2.6, 2.6), 0.0):
			continue
		_taken.append([p, Vector2(1.5, 1.5), 0.0])
		var dice := _rng.randf()
		match where:
			0:
				if dice < 0.42:
					_grow("hojas" if dice < 0.3 else "pino", p, _rng.randf_range(0.5, 0.85), Color(1.0, 0.85, 0.45))
				else:
					_grow("arbusto", p, _rng.randf_range(0.6, 1.1), Color(0.9, 0.9, 0.5))
			1:
				if dice < 0.14:
					_grow("sauce", p, _rng.randf_range(0.5, 0.7), Color(0.55, 0.55, 0.38))
				elif dice < 0.7:
					_grow("setas", p, _rng.randf_range(0.7, 1.7), Color(0.25, 0.9, 0.7) if dice < 0.45 else Color(0.35, 0.7, 1.0))
				else:
					_put("barriles", p, dice * 20.0)
			2:
				if dice < 0.12:
					_grow("seco_alto", p, _rng.randf_range(0.5, 0.65), Color(0.62, 0.58, 0.74))
				else:
					# De dos en dos, mirando al árbol.
					var turn := _toward(p, Vector2.ZERO)
					for k in 2:
						_grow("cruz" if _rng.randf() < 0.3 else "lapida", p + Vector2(cos(turn), -sin(turn)) * (k - 0.5) * 1.5, _rng.randf_range(0.9, 1.2), Color(0.68, 0.76, 0.86), turn)
					if dice < 0.6:
						_put("vela", p + Vector2(sin(turn), cos(turn)) * 0.9, dice * 9.0)
			3:
				if p.y > 45.0 or dice < 0.4:
					_put("escombro", p, dice * 20.0, {"burnt": 0.9, "size": _rng.randf_range(0.6, 1.1)})
				else:
					_grow("seco_roto", p, _rng.randf_range(0.4, 0.55), Color(0.32, 0.29, 0.30))
	# El patio: lo que dejó la noche en que ardió la puerta.
	for one: Array in [["barricada", Vector2(-9.5, 96.0), 0.2], ["barricada", Vector2(9.0, 98.5), -0.25], ["escombro", Vector2(-17.0, 100.0), 0.0], ["escombro", Vector2(18.5, 101.0), 2.0], ["carreta", Vector2(-18.0, 88.0), 0.9],
			["estandarte_sur", Vector2(-7.5, 104.0), PI], ["estandarte_sur", Vector2(7.5, 104.0), PI]]:
		_put(one[0], one[1], one[2], {"burnt": 0.8})
