class_name Landmarks
extends RefCounted
## Los sitios con historia de los caminos, de la puerta de la ciudad hacia fuera. Los del norte, el Bosque Viejo, cuentan lo que pasó
## antes del fuego: granjas que aún viven, el puesto que abandonó la guardia, el círculo donde la princesa aprendió a escuchar la tierra,
## las raíces que el bosque levantó para cerrar el paso y el santuario donde guardaba su corazón. Las estelas (GameData.MEMORIES) lo
## dicen con palabras.

## Trigales: brazo, de qué distancia a qué distancia del centro, y de qué lado a qué lado del camino (m).
const FIELDS := [[1, 218.0, 266.0, -76.0, -10.5], [1, 226.0, 262.0, 10.5, 40.0], [3, 172.0, 222.0, 12.0, 60.0], [2, 176.0, 214.0, 12.0, 52.0]]
## El santuario del final del bosque.
const SHRINE := Vector2(-26.8, -932.0)

static var _plan: Array[Dictionary] = []


## Si ahí crece trigo.
static func field(x: float, z: float) -> bool:
	var arm := Terrain.arm_of(x, z)
	var p := Terrain.to_arm(arm, x, z)
	for one: Array in FIELDS:
		if one[0] == arm and p.y > one[1] and p.y < one[2]:
			var off := p.x - Terrain.road_u(arm, p.y)
			if off > one[3] and off < one[4]:
				return true
	return false


static func plan() -> Array[Dictionary]:
	if _plan.is_empty():
		_every_road()
		_farms()
		_guard_post()
		_old_forest()
		_shrine()
		_swamp()
		_dead()
		_burnt()
		for one: Dictionary in GameData.MEMORIES:
			if one.has("road"):
				_by_road("estela", one["road"][0], one["road"][1], one["road"][2])
	return _plan


## Dónde está cada estela que se puede leer.
static func memory_at(one: Dictionary) -> Vector3:
	if one.has("at"):
		return Terrain.on_ground(Vector3(one["at"].x, 0, one["at"].y))
	return Terrain.on_ground(Terrain.road(one["road"][0], one["road"][1], one["road"][2]))


# --- Piezas -------------------------------------------------------------------------------

## Junto a un camino, a `off` metros a la derecha de quien sale, de cara a él. `turn`: lo que se gira de más.
static func _by_road(id: String, arm: int, v: float, off: float, turn := 0.0, more := {}) -> void:
	var at := Terrain.road(arm, v, off)
	var way := Terrain.road_way(arm, v)
	var face := way.orthogonal() * signf(off) if off != 0.0 else -way
	_plan.append(Buildings.piece(id, Vector2(at.x, at.z), atan2(face.x, face.y) + turn, more))


static func _near(id: String, center: Vector2, angle: float, away: float, more := {}) -> void:
	# De cara al centro.
	_plan.append(Buildings.piece(id, center + Vector2.from_angle(angle) * away, -PI * 0.5 - angle, more))


# --- Los sitios ----------------------------------------------------------------------------

## A la salida de cada puerta, una señal; y donde acaba el claro, lo que queda de un arco.
static func _every_road() -> void:
	for arm in range(1, 5):
		var soot := {"burnt": 1.0} if arm == 4 else {}
		_by_road("indicador", arm, 146.0, 6.5, 0.0, soot)
		_by_road("arco_ruina", arm, 338.0, 0.0, 0.0, soot)
		_by_road("columna_rota", arm, 330.0, 8.5, 0.0, soot)
		_by_road("columna", arm, 346.0, -8.0, 0.0, soot)
		for v: float in [134.0, 160.0]:
			for side: float in [-1.0, 1.0]:
				_by_road("estandarte_" + City.FLAGS[arm - 1], arm, v, side * 6.0, 0.0, soot)


## Granjas, molino y trigales a la salida del norte.
static func _farms() -> void:
	_by_road("molino", 1, 196.0, -44.0, 0.4)
	var mill: Dictionary = _plan.back()
	var turn: float = mill["turn"]
	_plan.append(Buildings.piece("aspas", mill["at"] + Vector2(sin(turn), cos(turn)) * 4.6, turn, {"high": 8.6, "spins": true}))
	for one: Array in [["casa_4", 174.0, -21.0, 0.2, "f2e6bd"], ["casa_1", 200.0, -22.0, -0.15, "f5d9a8"], ["casa_4", 282.0, -34.0, 0.3, "dfe0b2"]]:
		_by_road(one[0], 1, one[1], one[2], one[3], {"wash": Color(one[4])})
	for one: Array in [["pajar", 210.0, -34.0], ["pajar", 214.0, -29.0], ["pajar", 184.0, -34.0], ["carreta", 188.0, -12.0], ["barriles", 180.0, -13.5], ["pozo", 187.0, -23.0], ["espantapajaros", 240.0, -30.0], ["espantapajaros", 252.0, -52.0],
			["espantapajaros", 243.0, 24.0], ["pajar", 268.0, 22.0], ["pajar", 224.0, 45.0]]:
		_by_road(one[0], 1, one[1], one[2], one[1] * 0.7)
	for one: Array in FIELDS:
		var v: float = one[1]
		while v < one[2]:
			var off: float = one[3] if absf(one[3]) < absf(one[4]) else one[4]
			_by_road("valla", one[0], v, off - signf(off) * 0.8)
			v += 3.3
	_by_road("casa_1", 3, 190.0, -20.0, 0.1, {"wash": Color("d8d0cc")})
	_by_road("pajar", 3, 200.0, -24.0)
	_by_road("espantapajaros", 3, 198.0, 30.0)
	_by_road("casa_4", 2, 192.0, -20.0, -0.1, {"wash": Color("b9cfc4")})
	_by_road("espantapajaros", 2, 196.0, 26.0)
	_by_road("carreta", 2, 204.0, -9.0, 0.6)


## El puesto de la guardia del rey, abandonado con prisas.
static func _guard_post() -> void:
	for one: Array in [["atalaya", 288.0, 11.0, 0.0], ["barricada", 280.0, -5.6, 0.3], ["barricada", 283.0, 6.2, -0.2], ["ruina_2", 296.0, -16.0, 0.1], ["carreta", 292.0, -7.5, 0.8], ["barriles", 291.0, 6.8, 0.0],
			["estandarte_sur", 300.0, 6.2, 0.0], ["estandarte_sur", 300.0, -6.2, 0.0], ["barricada", 306.0, 7.4, 0.9], ["escombro", 304.0, -9.5, 0.0]]:
		_by_road(one[0], 1, one[1], one[2], one[3], {"burnt": 0.45})


## El Bosque Viejo: raíces que cruzan por encima del camino, troncos huecos y piedras con signos que marcan el paso.
static func _old_forest() -> void:
	for one: Array in [[368.0, 1.0], [424.0, 1.25], [512.0, 1.1], [632.0, 1.35], [712.0, 1.15]]:
		_by_road("raiz_arco", 1, one[0], 0.0, one[0], {"size": one[1], "sink": 0.4})
		(_plan.back() as Dictionary)["turn"] = atan2(Terrain.road_way(1, one[0]).x, Terrain.road_way(1, one[0]).y) + 0.18 * sin(one[0])
	for one: Array in [["raiz", 378.0, 10.0, 0.7, 1.3], ["raiz", 418.0, -11.0, 2.0, 1.5], ["raiz", 436.0, 10.0, 0.2, 1.2], ["raiz", 520.0, -11.5, 1.1, 1.6], ["raiz", 548.0, 9.5, 0.4, 1.2], ["raiz", 624.0, 11.0, 2.4, 1.6], ["raiz", 700.0, -10.5, 0.9, 1.4], ["raiz", 720.0, 11.0, 2.7, 1.3],
			["tronco_hueco", 466.0, 15.0, 0.6, 1.1], ["tronco_hueco", 588.0, -14.0, -0.5, 1.2], ["tronco_hueco", 676.0, 15.0, 0.3, 1.0]]:
		_by_road(one[0], 1, one[1], one[2], one[3], {"size": one[4], "sink": 0.25})
	for v: float in [392.0, 448.0, 498.0, 556.0, 612.0, 664.0, 728.0]:
		var side := 1.0 if int(v) % 8 == 0 else -1.0
		_by_road("monolito", 1, v, side * 7.4, sin(v) * 0.2, {"size": 0.75 + 0.25 * absf(sin(v)), "lean": 0.07 * sin(v * 3.0)})
	# El círculo: nueve piedras hincadas y un altar.
	var ring: Vector2 = GameData.PLACES[3]["at"]
	for i in 9:
		_near("monolito", ring, TAU * i / 9.0 + 0.35, 9.5, {"size": 0.95 + 0.18 * sin(i * 2.7), "lean": 0.08 * sin(i * 1.9)})
	_plan.append(Buildings.piece("altar", ring, 0.6, {"size": 0.62}))
	# La laguna: un templete que nadie cuida.
	var pond: Vector2 = GameData.PLACES[2]["at"]
	for i in 5:
		_near("columna" if i in [1, 2] else "columna_rota", pond, 0.9 + i * 0.95, 6.0, {"size": 0.72})
	_plan.append(Buildings.piece("altar", pond, 1.2, {"size": 0.42}))
	# El puente: a cada lado, lo que queda de su puerta.
	for v: float in [742.0, 806.0]:
		for side: float in [-1.0, 1.0]:
			_by_road("columna" if side * (v - 770.0) > 0.0 else "columna_rota", 1, v, side * 6.4)
	_by_road("carreta", 1, 652.0, 6.6, 0.7, {"burnt": 0.5, "lean": 0.12})
	_by_road("barricada", 1, 658.0, -6.8, 0.5, {"burnt": 0.5})


## El Santuario de la Raíz: columnas en redondo, un altar y la guardiana de piedra con la semilla encendida.
static func _shrine() -> void:
	var entry := Terrain.road(1, SHRINE.y * -1.0 + Terrain.CENTER.y - 26.0)
	var way := (Vector2(entry.x, entry.z) - SHRINE).angle()
	_plan.append(Buildings.piece("altar", SHRINE, PI * 0.5 - way, {"size": 1.35}))
	_near("coloso", SHRINE, way + PI, 15.5, {"size": 1.9})
	for i in 14:
		var a := way + TAU * (i + 0.5) / 14.0
		if i in [6, 7]:
			continue
		_near("columna" if i % 3 != 1 else "columna_rota", SHRINE, a, 14.6, {"size": 1.1})
	for side: float in [-1.0, 1.0]:
		_near("arco_ruina", SHRINE, way + side * 1.75, 20.5, {"size": 1.1})
		_near("raiz_arco", SHRINE, way + PI + side * 0.75, 22.0, {"size": 1.6, "sink": 0.6})
	for i in 16:
		_near("vela", SHRINE, way + TAU * i / 16.0, 6.6 + 1.2 * (i % 2))
	for v: float in [822.0, 832.0, 842.0]:
		for side: float in [-1.0, 1.0]:
			_by_road("columna" if v != 832.0 else "columna_rota", 1, v, side * 6.6, 0.0, {"size": 0.9})


## La Ciénaga: el pueblo que se tragó el agua.
static func _swamp() -> void:
	for one: Array in [["casa_3", 404.0, 19.0, 0.3, 1.6, 0.10], ["casa_1", 418.0, -20.0, -0.4, 1.9, -0.13], ["ruina_2", 438.0, 17.0, 0.2, 0.7, 0.05], ["casa_2", 452.0, -24.0, 0.5, 2.3, 0.09], ["molino", 470.0, 34.0, 0.4, 3.0, 0.16], ["campanario", 566.0, 40.0, 0.2, 9.0, -0.14],
			["columna_rota", 520.0, 9.0, 0.0, 0.4, 0.1], ["columna", 610.0, -9.5, 0.0, 0.8, 0.14], ["columna_rota", 668.0, 9.0, 0.0, 0.3, 0.0], ["monolito", 716.0, -8.0, 0.0, 0.3, 0.12], ["arco_ruina", 800.0, 0.0, 0.0, 0.6, 0.0]]:
		_by_road(one[0], 2, one[1], one[2], one[3], {"sink": one[4], "lean": one[5], "wash": Color("9fb5a8"), "dark": true})


## El Bosque de los Muertos: guardianas a los lados del paso y, junto al cementerio, su capilla sin techo de voces.
static func _dead() -> void:
	for v: float in [366.0, 402.0, 548.0]:
		for side: float in [-1.0, 1.0]:
			_by_road("estatua", 3, v, side * 7.0, 0.0, {"size": 1.7})
			_by_road("vela", 3, v, side * 5.0)
	_by_road("capilla", 3, 624.0, 42.0, -0.2, {"burnt": 0.45, "wash": Color("8f8ca6")})
	for one: Array in [["arco_ruina", 566.0, 0.0], ["ruina_1", 440.0, -18.0], ["ruina_2", 680.0, 18.0], ["columna_rota", 500.0, 9.0], ["torre", 760.0, 34.0]]:
		_by_road(one[0], 3, one[1], one[2], 0.1, {"burnt": 0.3, "dark": true})


## La Tierra Quemada: la aldea del sur, por donde pasó el fuego, y las raíces negras del Corazón.
static func _burnt() -> void:
	for one: Array in [["ruina_1", 160.0, 17.0], ["ruina_2", 178.0, -18.0], ["ruina_1", 206.0, -17.0], ["casa_2", 224.0, 21.0], ["ruina_2", 262.0, 17.0], ["ruina_1", 300.0, -18.0], ["atalaya", 316.0, 12.0], ["barricada", 180.0, 6.2], ["barricada", 246.0, -6.4], ["carreta", 214.0, 6.8],
			["escombro", 190.0, 8.0], ["escombro", 274.0, -9.0], ["ruina_2", 392.0, 18.0], ["atalaya", 430.0, -14.0], ["ruina_1", 452.0, 17.0], ["columna_rota", 520.0, 8.5], ["columna", 540.0, -8.5], ["ruina_2", 640.0, -20.0], ["columna_rota", 700.0, 8.5]]:
		_by_road(one[0], 4, one[1], one[2], sin(one[1]) * 0.3, {"burnt": 1.0, "dark": true})
	var heart: Vector2 = GameData.PLACES[1]["at"]
	# Se entra por debajo de una de ellas.
	var entry := Terrain.road(4, heart.y - Terrain.CENTER.y - 34.0)
	var way := (Vector2(entry.x, entry.z) - heart).angle()
	for i in 7:
		_near("raiz_arco", heart, TAU * i / 7.0 + way, 34.0, {"size": 2.1, "sink": 1.0, "burnt": 1.0})
	for i in 9:
		_near("columna_rota", heart, TAU * (i + 0.5) / 9.0 + way, 27.5, {"burnt": 1.0})
