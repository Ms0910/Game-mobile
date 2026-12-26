class_name Planting
extends RefCounted
## Qué crece y dónde. Nada se reparte por igual: hay arboledas y claros, cada arboleda es sobre todo de una especie, los árboles
## grandes van en el centro y los jóvenes y los arbustos en el borde, las setas salen en corros a la sombra, las rocas en grupos y
## los juncos junto al agua. Siempre sale igual. Scenery dibuja lo que se decide aquí.

## Por zona. «trees»: qué árboles y cuánto de cada uno; «open» y «thick»: cuántas casillas de STEP tienen árbol en un claro y en una
## arboleda; «edge»: desde qué valor del ruido hay arboleda (más bajo, más bosque); «bushes»: qué arbustos, y «skirt», cuántos al pie de
## los árboles; «thicket», cuántos sueltos; «rocks»: grupos de rocas; «setas»: en qué parte de los árboles hay un corro, y sus colores.
## «tone»: tono de las hojas; «grass», «tall» y «blade»: cuánta hierba, cómo de alta y de qué color.
const PLAN := [
	{"trees": {"hojas": 4.0, "pino": 1.6, "pino_alto": 1.2}, "open": 0.018, "thick": 0.55, "edge": 0.13, "bushes": {"arbusto": 3.0, "enebro": 1.0},
		"skirt": 0.75, "thicket": 0.30, "rocks": 0.10, "setas": 0.0, "colors": [],
		"tone": Color(0.92, 0.88, 0.62), "grass": 1.0, "tall": 0.9, "blade": Color(0.86, 0.90, 0.50)},
	{"trees": {"pino": 4.0, "pino_alto": 2.4, "hojas": 2.4}, "open": 0.04, "thick": 0.76, "edge": -0.04, "bushes": {"arbusto": 2.0, "enebro": 2.0},
		"skirt": 0.55, "thicket": 0.30, "rocks": 0.13, "setas": 0.10, "colors": [Color(0.25, 0.85, 0.75), Color(0.45, 0.65, 1.0)],
		"tone": Color(0.76, 0.72, 0.62), "grass": 0.75, "tall": 1.1, "blade": Color(0.60, 0.60, 0.40)},
	{"trees": {"sauce": 1.6, "mangle_1": 1.8, "mangle_2": 1.4, "mangle_3": 1.2, "seco_inclinado": 0.6, "seco_roto": 0.5}, "open": 0.03, "thick": 0.36, "edge": 0.02,
		"bushes": {"arbusto": 2.0, "enebro": 0.6}, "skirt": 0.45, "thicket": 0.20, "rocks": 0.09, "setas": 0.45,
		"colors": [Color(0.25, 0.90, 0.70), Color(0.30, 0.75, 1.0)],
		"tone": Color(0.62, 0.50, 0.40), "grass": 0.8, "tall": 1.9, "blade": Color(0.62, 0.46, 0.30)},
	{"trees": {"seco": 1.6, "seco_alto": 1.6, "seco_viejo": 1.3, "seco_inclinado": 1.3, "seco_roto": 1.2}, "open": 0.04, "thick": 0.36, "edge": 0.0,
		"bushes": {"enebro": 1.0}, "skirt": 0.22, "thicket": 0.06, "rocks": 0.10, "setas": 0.26,
		"colors": [Color(0.62, 0.38, 1.0), Color(0.36, 0.60, 1.0)],
		"tone": Color(0.62, 0.58, 0.74), "grass": 0.38, "tall": 1.0, "blade": Color(0.33, 0.34, 0.46)},
	{"trees": {"seco_alto": 1.5, "seco_inclinado": 1.0, "seco_roto": 2.0}, "open": 0.015, "thick": 0.26, "edge": 0.08,
		"bushes": {}, "skirt": 0.0, "thicket": 0.0, "rocks": 0.24, "setas": 0.0, "colors": [],
		"tone": Color(0.32, 0.29, 0.30), "grass": 0.05, "tall": 0.8, "blade": Color(0.16, 0.13, 0.13)},
]
## Lado de las casillas donde cabe un árbol, un arbusto suelto y un grupo de rocas (m).
const STEP := 6.0
const BUSH_STEP := 7.0
const ROCK_STEP := 15.0
## Lo que queda libre a los lados del centro del camino, y la franja en la que se adorna (m).
const ROAD_FREE := 5.0
const ROADSIDE := Vector2(6.0, 14.0)
## Por dónde va entablado el camino de la ciénaga (de qué v a qué v).
const PLANKS := [[422.0, 500.0], [538.0, 594.0], [640.0, 672.0], [790.0, 855.0]]
## Hasta dónde se siembra a los lados de cada brazo (m).
const REACHED := 330.0

static var _groves := _noise(101, 0.0105, 3)
static var _species := _noise(103, 0.0085, 2)
static var _meadows := _noise(107, 0.028, 2)

var _add: Callable
var _rng := RandomNumberGenerator.new()
var _homes: Array[Vector2] = []
## Árboles ya puestos, por casillas de STEP: [punto, radio que ocupan].
var _taken := {}
## Los árboles, para lo que crece a su alrededor: [punto, qué es, tamaño, radio del tronco, zona, lo dentro que está de la arboleda].
var _trees := []


static func _noise(number: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = number
	n.frequency = frequency
	n.fractal_octaves = octaves
	return n


# --- Consultas ------------------------------------------------------------------------

## Lo dentro que está ese punto de una arboleda: 0, en un claro; 1, en lo espeso.
static func wood(x: float, z: float, zone: int) -> float:
	var edge: float = PLAN[zone]["edge"]
	return smoothstep(edge - 0.10, edge + 0.14, _groves.get_noise_2d(x, z))


## Prado: 0, hierba rala; 1, alta y tupida. `kind` da otras manchas distintas.
static func meadow(x: float, z: float, kind := 0) -> float:
	return smoothstep(-0.28, 0.30, _meadows.get_noise_2d(x + kind * 700.0, z))


## El tono cambia por manchas: unas arboledas más amarillas y otras más verdes.
static func shade(tone: Color, x: float, z: float) -> Color:
	var warm := _species.get_noise_2d(x * 2.0 + 3000.0, z * 2.0)
	return Color(tone.r * (1.0 + 0.45 * warm), tone.g * (1.0 + 0.08 * warm), tone.b * (1.0 - 0.45 * warm))


## La zona de lo que crece ahí. En las fronteras se mezclan: sale una u otra según el dado.
static func zone_near(x: float, z: float, dice := 0.5) -> int:
	var all := Terrain.shares(x, z)
	for i in range(1, all.size()):
		if dice < all[i]:
			return i
		dice -= all[i]
	return 0


# --- Repartir ----------------------------------------------------------------------------

## Llama a `add` (qué, dónde, giro, tamaño, tono) por cada cosa.
func lay(add: Callable) -> void:
	_add = add
	_rng.seed = 77
	_places()
	_grow_trees()
	_grow_around_trees()
	_grow_bushes()
	_drop_rocks()
	_dress_banks()
	_flood()
	_lay_planks()
	_plant_swords()


## Las filas de la guardia: cada espada, donde cayó la mano que la llevaba. Alguna falta, alguna se ha vencido, y de vez en cuando un escudo.
func _plant_swords() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var v := Landmarks.RANKS.x
	while v < Landmarks.RANKS.y:
		var way := Terrain.road_way(3, v)
		var off := Landmarks.RANKS_OFF.x
		while off < Landmarks.RANKS_OFF.y:
			for side: float in [-1.0, 1.0]:
				var at := Terrain.road(3, v + rng.randf_range(-0.25, 0.25), side * (off + rng.randf_range(-0.25, 0.25)))
				var dice := rng.randf()
				if dice < 0.16 or not Landmarks.ranks(at.x, at.z) or Buildings.covers(at.x, at.z, 0.4) or Terrain.paint(at.x, at.z).r > 0.3:
					continue
				var turn := atan2(-way.x, -way.y) + rng.randf_range(-0.35, 0.35)
				_add.call("escudo_guardia" if dice > 0.88 else ("martillo_guardia" if dice > 0.83 else "estoque"), Terrain.on_ground(at), turn, rng.randf_range(1.25, 1.5), Color.WHITE)
			off += 1.8
		v += 2.3


func _grid(step: float, put: Callable) -> void:
	var area := GameData.BOUNDS
	for j in int(area.size.y / step):
		for i in int(area.size.x / step):
			var x := area.position.x + (i + _rng.randf_range(0.08, 0.92)) * step
			var z := area.position.y + (j + _rng.randf_range(0.08, 0.92)) * step
			# Entre dos brazos solo hay montañas, y en la ciudad planta City.
			if _is_reached(x, z) and not City.inside(x, z):
				put.call(x, z)


## Si desde algún camino se llega a ver de cerca.
static func _is_reached(x: float, z: float) -> bool:
	var p := Terrain.to_arm(Terrain.arm_of(x, z), x, z)
	# En las cumbres no: de lejos la montaña se dibuja más basta y quedarían en el aire.
	return absf(p.x) < REACHED and p.y < Terrain.END + 60.0 and Terrain.height(x, z) < 38.0


## Si ahí se puede plantar algo que ocupa ese radio.
func _is_free(x: float, z: float, radius: float, steep := 0.85) -> bool:
	if Terrain.road_gap(x, z) < ROAD_FREE + radius * 0.85:
		return false
	var at := Vector2(x, z)
	if GameData.CLEARING.grow(2.5).has_point(at):
		return false
	var paint := Terrain.paint(x, z)
	if paint.r > 0.12 or paint.g > 0.3 or River.at(x, z).x < 1.0 + minf(radius, 1.5):
		return false
	for fire: Dictionary in GameData.CAMPFIRES:
		if at.distance_to(fire["at"]) < fire["clear"]:
			return false
	if Terrain.slope(x, z).length() > steep:
		return false
	if City.inside(x, z) or Landmarks.field(x, z) or Landmarks.ranks(x, z, 2.0) or Buildings.covers(x, z, 0.6 + radius * 0.6):
		return false
	return Terrain.share(x, z, 2) < 0.3 or Terrain.height(x, z) > Terrain.WATER - 0.25


func _put(id: String, x: float, z: float, size: float, tone: Color, turn := _rng.randf() * TAU) -> void:
	_add.call(id, Terrain.on_ground(Vector3(x, 0, z)), turn, size, tone)


func _tone(zone: int, x: float, z: float) -> Color:
	var tone := shade(PLAN[zone]["tone"], x, z) * _rng.randf_range(0.82, 1.12)
	tone.a = 1.0
	return tone


## La especie que manda en esa mancha, y de vez en cuando otra.
func _pick_tree(kinds: Dictionary, x: float, z: float) -> String:
	var best := ""
	var most := -1.0
	var i := 0
	for id: String in kinds:
		var likes := pow(clampf(0.5 + 1.3 * _species.get_noise_2d(x + i * 517.0, z - i * 233.0), 0.05, 1.0), 2.5)
		# Un sorteo con papeletas: gana quien saca más.
		var score := pow(_rng.randf(), 1.0 / (float(kinds[id]) * likes))
		if score > most:
			most = score
			best = id
		i += 1
	return best


func _grow_trees() -> void:
	_grid(STEP, func(x: float, z: float) -> void:
		var dice := _rng.randf()
		# Lo más espeso de todo: así casi todas las casillas vacías salen baratas.
		if dice > 0.80:
			return
		var zone := zone_near(x, z, _rng.randf())
		var plan: Dictionary = PLAN[zone]
		var deep := wood(x, z, zone)
		if dice > lerpf(plan["open"], plan["thick"], deep):
			return
		var id := _pick_tree(plan["trees"], x, z)
		var kind: Dictionary = Scenery.KINDS[id]
		var span: Vector2 = kind["size"]
		# Los viejos, en lo espeso o solos en mitad del prado; en el borde, los jóvenes.
		var old := absf(deep - 0.35) / 0.65
		var size := lerpf(span.x, span.y, clampf(_rng.randf() * 0.6 + old * 0.45, 0.0, 1.0))
		var crown := float(kind.get("crown", 3.0)) * size
		if not _is_free(x, z, crown):
			return
		var cell := Vector2i(floori(x / STEP), floori(z / STEP))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for other: Array in _taken.get(cell + Vector2i(dx, dy), []):
					if Vector2(x, z).distance_to(other[0]) < (crown + other[1]) * 0.50:
						return
		if not _taken.has(cell):
			_taken[cell] = []
		_taken[cell].append([Vector2(x, z), crown])
		_trees.append([Vector2(x, z), id, size, float(kind["solid"]) * size, zone, deep])
		_put(id, x, z, size, _tone(zone, x, z) if id != "sauce" else Color(0.50, 0.44, 0.36) * _rng.randf_range(0.85, 1.12)))


func _bush(zone: int, x: float, z: float, size: float) -> void:
	var kinds: Dictionary = PLAN[zone]["bushes"]
	if kinds.is_empty() or not _is_free(x, z, 0.9 * size):
		return
	var tone := _tone(zone, x, z)
	# Alguno, encendido de otoño.
	if zone < 2 and _rng.randf() < 0.10:
		tone = Color(tone.r * 1.5, tone.g * 0.72, tone.b * 0.55)
	_put(_pick_tree(kinds, x, z), x, z, size, tone)


func _grow_around_trees() -> void:
	for tree: Array in _trees:
		var at: Vector2 = tree[0]
		var plan: Dictionary = PLAN[tree[4]]
		var deep: float = tree[5]
		var foot: float = tree[3]
		var crown := float(Scenery.KINDS[tree[1]].get("crown", 3.0)) * float(tree[2])
		# En el borde de la arboleda, más maleza; dentro hay menos luz.
		var fringe := 1.0 - absf(deep - 0.4) * 0.9
		if _rng.randf() < float(plan["skirt"]) * fringe:
			var side := _rng.randf() * TAU
			for i in _rng.randi_range(1, 4):
				var p := at + Vector2.from_angle(side + _rng.randf_range(-0.8, 0.8)) * (foot + _rng.randf_range(0.9, maxf(1.6, crown * 0.8)))
				_bush(tree[4], p.x, p.y, _rng.randf_range(0.5, 1.15))
		if tree[1] in ["pino", "hojas"] and _rng.randf() < 0.22 * fringe:
			var p := at + Vector2.from_angle(_rng.randf() * TAU) * (crown + _rng.randf_range(0.5, 2.5))
			if _is_free(p.x, p.y, 1.2):
				_put(tree[1], p.x, p.y, _rng.randf_range(0.30, 0.48), _tone(tree[4], p.x, p.y))
		if _rng.randf() < float(plan["setas"]) * lerpf(0.5, 1.3, deep):
			_mushrooms(tree[4], at, foot)


## Un corro al pie del árbol, a un lado: una grande y las demás cada vez más pequeñas.
func _mushrooms(zone: int, at: Vector2, foot: float) -> void:
	var colors: Array = PLAN[zone]["colors"]
	var tone: Color = colors[_rng.randi() % colors.size()]
	var side := _rng.randf() * TAU
	var size := lerpf(0.8, 1.9, pow(_rng.randf(), 2.0))
	for i in _rng.randi_range(2, 6):
		var p := at + Vector2.from_angle(side + (0.0 if i == 0 else _rng.randf_range(-0.9, 0.9))) * (foot + 0.3 + 0.25 * size + (0.0 if i == 0 else _rng.randf_range(0.0, 1.5)))
		if Terrain.road_gap(p.x, p.y) > 3.5 and not Buildings.covers(p.x, p.y) and River.at(p.x, p.y).x > 0.6 and (zone != 2 or Terrain.height(p.x, p.y) > Terrain.WATER):
			_put("setas", p.x, p.y, size, tone)
		size = maxf(0.3, size * _rng.randf_range(0.45, 0.8))


## Matorrales: en manchas por el prado, y a los lados del camino.
func _grow_bushes() -> void:
	_grid(BUSH_STEP, func(x: float, z: float) -> void:
		var dice := _rng.randf()
		if dice > 0.45:
			return
		var zone := zone_near(x, z)
		var off := Terrain.road_gap(x, z)
		var many: float = PLAN[zone]["thicket"] * smoothstep(0.55, 0.95, meadow(x, z, 1)) * 1.5
		if off > ROADSIDE.x and off < ROADSIDE.y:
			many += float(PLAN[zone]["thicket"]) * 0.6
		if dice > many:
			return
		_bush(zone, x, z, _rng.randf_range(0.7, 1.3))
		for i in _rng.randi_range(0, 3):
			var p := Vector2(x, z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.2, 2.6)
			_bush(zone, p.x, p.y, _rng.randf_range(0.45, 0.95)))


## Una grande medio hundida, varias pequeñas a su lado y algo de maleza. Salen más donde hay cuesta.
func _drop_rocks() -> void:
	_grid(ROCK_STEP, func(x: float, z: float) -> void:
		var dice := _rng.randf()
		var zone := zone_near(x, z)
		if dice > float(PLAN[zone]["rocks"]) * (1.0 + 2.5 * smoothstep(0.25, 0.7, Terrain.slope(x, z).length())):
			return
		var size := lerpf(0.7, 2.1, pow(_rng.randf(), 1.6))
		if not _is_free(x, z, size, 1.05):
			return
		_rock(zone, x, z, size)
		var side := _rng.randf() * TAU
		for i in _rng.randi_range(1, 4):
			var little := size * _rng.randf_range(0.18, 0.45)
			var p := Vector2(x, z) + Vector2.from_angle(side + _rng.randf_range(-1.1, 1.1)) * (size * 1.05 + little + _rng.randf_range(0.0, 1.2))
			if _is_free(p.x, p.y, little, 1.05):
				_rock(zone, p.x, p.y, little)
		if _rng.randf() < 0.6:
			var p := Vector2(x, z) - Vector2.from_angle(side) * (size * 1.1 + 0.5)
			_bush(zone, p.x, p.y, _rng.randf_range(0.5, 0.9)))


func _rock(zone: int, x: float, z: float, size: float) -> void:
	var tone := Color.WHITE.lerp(Color(0.80, 0.70, 0.68), zone / 4.0) * _rng.randf_range(0.82, 1.12)
	# El alfa es el color que conserva: el musgo se pierde camino de la Tierra Quemada.
	tone.a = 1.0 - clampf((zone - 1) / 3.0, 0.0, 1.0)
	_add.call("roca", Terrain.on_ground(Vector3(x, 0, z), -0.10 * size), _rng.randf() * TAU, size, tone)


## La orilla: rocas en el agua y fuera, más grandes en la cascada, y sauces donde está quieta.
func _dress_banks() -> void:
	for water in River.WATERS.size():
		var line := River.course(water)
		for i in range(2, line.size() - 1, 3):
			var at: Vector2 = line[i][0]
			var side := ((line[i + 1][0] as Vector2) - at).normalized().orthogonal()
			var fall := absf(float(line[i + 1][1]) - float(line[i][1])) > 0.15
			for way: float in [-1.0, 1.0]:
				if _rng.randf() < (0.95 if fall else 0.24):
					var p := at + side * way * (float(line[i][2]) + _rng.randf_range(-1.6, 1.2))
					if Terrain.road_gap(p.x, p.y) > 8.0:
						for n in _rng.randi_range(1, 3):
							_rock(0, p.x, p.y, _rng.randf_range(0.8, 1.9) if fall else lerpf(0.25, 1.1, pow(_rng.randf(), 2.0)))
							p += Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, 1.8)
				if _rng.randf() < 0.07 and float(line[i][2]) > 11.0:
					var p := at + side * way * (float(line[i][2]) + _rng.randf_range(3.5, 7.0))
					if _is_free(p.x, p.y, 4.0):
						_put("sauce", p.x, p.y, _rng.randf_range(0.75, 1.1), Color(0.62, 0.62, 0.40) * _rng.randf_range(0.9, 1.1))


## Lo que crece y flota en las lagunas de la ciénaga: mangles con las raíces dentro, nenúfares y farolillos.
func _flood() -> void:
	const SWAMP := 2
	var lake: Vector2 = Landmarks.DRIFT[0][0]
	_homes.clear()
	for it in Buildings.all():
		for kind: String in ["palafito", "ahogada", "campana", "muelle", "costillas", "craneo", "barca", "balsa"]:
			if it["id"].begins_with(kind):
				var at: Vector3 = (it["where"] as Transform3D).origin
				_homes.append(Vector2(at.x, at.z))
	_grid(8.0, func(x: float, z: float) -> void:
		var dice := _rng.randf()
		if dice > 0.5 or Terrain.arm_of(x, z) != SWAMP or Terrain.share(x, z, SWAMP) < 0.6:
			return
		var deep := Terrain.WATER - Terrain.height(x, z)
		# El lago del Barquero, despejado por el medio.
		if deep < 0.15 or dice > lerpf(0.05, 0.42, wood(x, z, SWAMP)) or Vector2(x, z).distance_to(lake) < 66.0 or Terrain.road_gap(x, z) < 13.0 or _near_homes(Vector2(x, z)):
			return
		for place: Dictionary in GameData.PLACES:
			if Vector2(x, z).distance_to(place["at"]) < place["radius"] + 5.0:
				return
		var id := _pick_tree({"mangle_1": 1.4, "mangle_2": 1.8, "mangle_3": 1.0}, x, z)
		_add.call(id, Vector3(x, Terrain.WATER, z), _rng.randf() * TAU, _rng.randf_range(0.75, 1.2), _tone(SWAMP, x, z).lerp(Color.WHITE, 0.6)))
	_grid(4.5, func(x: float, z: float) -> void:
		var dice := _rng.randf()
		if dice > 0.6 or Terrain.arm_of(x, z) != SWAMP or Terrain.road_gap(x, z) > 85.0 or Terrain.road_gap(x, z) < 4.0:
			return
		# A corros, y donde cubre algo.
		if dice > 0.75 * smoothstep(0.55, 0.9, meadow(x, z, 12)) or Terrain.height(x, z) > Terrain.WATER - 0.12 or Buildings.covers(x, z, 0.8):
			return
		_add.call("nenufares", Vector3(x, Terrain.WATER, z), _rng.randf() * TAU, _rng.randf_range(0.7, 1.25), Color.WHITE * _rng.randf_range(0.8, 1.1)))
	for one: Array in Landmarks.DRIFT:
		var left: int = one[2]
		for tries in 900:
			if left == 0:
				break
			var p: Vector2 = one[0] + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * float(one[1])
			if Terrain.height(p.x, p.y) > Terrain.WATER - 0.2 or Terrain.road_gap(p.x, p.y) < 4.5 or Buildings.covers(p.x, p.y, 0.7):
				continue
			left -= 1
			_add.call("farolillo", Vector3(p.x, Terrain.WATER, p.y), _rng.randf() * TAU, _rng.randf_range(0.95, 1.4), Color.WHITE)


## Un mangle ahí taparía una casa, una barca o el campanario.
func _near_homes(p: Vector2) -> bool:
	return _homes.any(func(home: Vector2) -> bool: return p.distance_to(home) < 11.0)


## El camino de la ciénaga, entablado donde pisa el agua: tablones atravesados, alguno perdido.
func _lay_planks() -> void:
	for run: Array in PLANKS:
		var v: float = run[0]
		while v < run[1]:
			v += _rng.randf_range(0.33, 0.37)
			if _rng.randf() < 0.045:
				continue
			var at := Terrain.road(2, v, _rng.randf_range(-0.14, 0.14))
			var way := Terrain.road_way(2, v)
			_add.call("tablon", Terrain.on_ground(at), atan2(way.x, way.y) + _rng.randf_range(-0.035, 0.035), _rng.randf_range(0.97, 1.06), Color.WHITE * _rng.randf_range(0.62, 0.95))


## Los sitios apartados: lo que tienen en el centro y alrededor.
func _places() -> void:
	for place: Dictionary in GameData.PLACES:
		var center: Vector2 = place["at"]
		for part: Array in place.get("ring", []) + place.get("middle", []):
			for i: int in part[1]:
				var a: float = i * TAU / float(part[1]) + 0.35
				var p := center + Vector2.from_angle(a) * float(part[2])
				if part[2] > 0.0 and Terrain.paint(p.x, p.y).r > 0.5:
					continue
				var zone := zone_near(p.x, p.y)
				var size := float(part[3]) * (1.0 if part[2] == 0.0 else _rng.randf_range(0.85, 1.12))
				var tone := Color(0.68, 0.76, 0.86)
				match part[0]:
					"roca":
						_rock(zone, p.x, p.y, size)
						continue
					"setas":
						tone = PLAN[zone]["colors"][i % 2]
					"sauce":
						tone = Color(0.55, 0.50, 0.38)
					"seco_viejo":
						tone = PLAN[zone]["tone"]
				# De cara al centro.
				_put(part[0], p.x, p.y, size, tone, PI * 0.5 - a)
