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

## El Barquero de piedra, en mitad del lago del final de la ciénaga.
const FERRYMAN := Vector2(-909.0, -117.5)
## Dónde flotan los farolillos de los que se fueron: alrededor de qué punto, hasta qué distancia y cuántos.
const DRIFT := [[Vector2(-886.0, -115.0), 62.0, 190], [Vector2(-446.0, -36.0), 46.0, 26], [Vector2(-456.0, 62.0), 40.0, 18], [Vector2(-613.0, -117.3), 46.0, 34], [Vector2(-562.0, -12.0), 34.0, 14]]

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


## De través en el camino, de cara a quien llega de la ciudad.
static func _across(id: String, v: float, off: float, more := {}, turn := 0.0, arm := 3) -> void:
	var at := Terrain.road(arm, v, off)
	var way := -Terrain.road_way(arm, v)
	_plan.append(Buildings.piece(id, Vector2(at.x, at.z), atan2(way.x, way.y) + turn, more))


## El campo de la guardia: entre qué puntos del camino, y desde y hasta dónde a cada lado (m).
const RANKS := Vector2(437.0, 528.0)
const RANKS_OFF := Vector2(5.6, 33.0)


## Si ahí formó la guardia.
static func ranks(x: float, z: float, more := 0.0) -> bool:
	var p := Terrain.to_arm(3, x, z)
	return p.y > RANKS.x - more and p.y < RANKS.y + more and Terrain.arm_of(x, z) == 3 and Terrain.road_gap(x, z) < RANKS_OFF.y + more


static func _near(id: String, center: Vector2, angle: float, away: float, more := {}) -> void:
	if more.get("afloat", false) and id.begins_with("barca") or id == "farol_agua":
		while away < 60.0 and Terrain.height(center.x + cos(angle) * away, center.y + sin(angle) * away) > Terrain.WATER - 0.25:
			away += 1.0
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


## La Ciénaga, de la linde al final: las cintas de los que se fueron, el pueblo ahogado y las casas de los que se quedaron, el Gran
## Mangle, el campanario, el sauce de los nombres, los huesos de la que sostenía el suelo y el muelle donde espera el Barquero.
static func _swamp() -> void:
	for one: Array in [[352.0, -6.6], [361.0, 6.8], [372.0, -6.4], [384.0, -6.8], [404.0, -6.6], [600.0, 6.4], [650.0, -6.4], [784.0, 6.6]]:
		_by_road("cintas", 2, one[0], one[1], sin(one[0]))
	_drowned_village()
	# Se pasa entre sus raíces.
	_along_road("mangle_gigante", 512.0, 0.0)
	_float("campana_ahogada", 562.0, 43.0, -0.5)
	for one: Array in [["ahogada_4", 580.0, 34.0, 0.7], ["ahogada_1", 543.0, 47.0, -0.4], ["ahogada_3", 551.0, -44.0, 0.5], ["barca", 553.0, 21.0, 1.1], ["barca_farol", 569.0, 27.0, 2.6], ["balsa", 542.0, -27.0, 0.8], ["farol_agua", 556.0, 14.5, 0.0], ["farol_agua", 540.0, -17.0, 0.0]]:
		_float(one[0], one[1], one[2], one[3])
	_willow()
	_bones()
	_last_pier()


static func _float(id: String, v: float, off: float, turn := 0.0, more := {}) -> void:
	# Si ahí la orilla queda en seco, se busca agua un poco más allá o más acá.
	if absf(off) > 12.0:
		for i in 25:
			var try := off + ceilf(i * 0.5) * (1.0 if i % 2 else -1.0) * signf(off)
			var at := Terrain.road(2, v, try)
			if absf(try) > 12.0 and Terrain.height(at.x, at.z) < Terrain.WATER - 0.25:
				off = try
				break
	_by_road(id, 2, v, off, turn, {"afloat": true}.merged(more))
	if id.begins_with("ahogada") or id.begins_with("campana"):
		(_plan.back() as Dictionary)["wash"] = Color("8f9c84")


## A lo largo del camino: su +Z, hacia donde se aleja de la ciudad.
static func _along_road(id: String, v: float, off: float, more := {}, turn := 0.0) -> void:
	_float(id, v, off, 0.0, more)
	var way := Terrain.road_way(2, v)
	(_plan.back() as Dictionary)["turn"] = atan2(way.x, way.y) + turn


static func _drowned_village() -> void:
	for one: Array in [
			# Al norte del camino.
			["ahogada_4", 410.0, 40.0, 0.4], ["palafito_1", 428.0, 27.0, 0.15], ["ahogada_1", 430.0, 52.0, -0.5], ["palafito_2", 446.0, 32.0, -0.2], ["ahogada_2", 456.0, 58.0, 0.3], ["ahogada_3", 468.0, 40.0, -0.3], ["palafito_3", 484.0, 29.0, 0.1],
			["ahogada_1", 494.0, 50.0, 0.6], ["ahogada_4", 442.0, 80.0, 0.9], ["ahogada_3", 482.0, 78.0, 0.2], ["muelle", 437.0, 17.5, PI], ["muelle", 474.0, 17.5, PI + 0.1], ["barca_farol", 441.5, 21.5, 1.9], ["barca", 433.5, 19.5, 1.4], ["balsa", 457.0, 24.0, 0.5],
			["barca", 478.0, 22.5, 1.75], ["barca_farol", 462.0, 45.0, 0.6], ["farol_agua", 430.0, 20.0, 0.0], ["farol_agua", 452.0, 16.5, 0.6], ["farol_agua", 466.0, 27.0, 0.0], ["farol_agua", 492.0, 19.0, 0.0],
			# Al sur.
			["ahogada_2", 424.0, -46.0, 0.4], ["palafito_3", 438.0, -30.0, -0.1], ["ahogada_3", 452.0, -50.0, 0.5], ["palafito_2", 463.0, -31.0, 0.2], ["ahogada_1", 446.0, -76.0, 1.1], ["ahogada_4", 474.0, -54.0, -0.6], ["muelle", 450.0, -17.5, PI], ["barca", 454.0, -22.0, 1.2],
			["barca_farol", 446.0, -21.5, 2.0], ["balsa", 432.0, -24.0, -0.4], ["farol_agua", 442.0, -16.0, 0.0], ["farol_agua", 470.0, -21.0, 0.0]]:
		_float(one[0], one[1], one[2], one[3])
	for one: Array in [["redes", 417.0, 8.2, 0.1], ["secadero", 460.0, 8.4, 0.2], ["redes", 484.0, 9.0, -0.15], ["secadero", 428.0, -8.2, 0.1], ["barriles", 462.5, -7.6, 0.3], ["carreta", 412.0, -8.0, 0.8]]:
		_by_road(one[0], 2, one[1], one[2], one[3])


## La isla del sauce: un farolillo por cada nombre.
static func _willow() -> void:
	var isle: Vector2 = GameData.PLACES[4]["at"]
	for i in 26:
		var a := i * 2.4
		_near("farolillo_colgante", isle, a, 1.9 + 5.6 * sqrt(i / 26.0), {"high": 2.1 + 1.5 * absf(sin(i * 1.7)), "size": 0.9 + 0.3 * absf(sin(i * 2.3))})
	for i in 10:
		_near("vela", isle, TAU * i / 10.0 + 0.2, 3.1 + 0.6 * (i % 2))
	for one: Array in [["cintas", 1.2, 10.5], ["cintas", 3.9, 10.5], ["banco", 2.4, 7.5], ["banco", 5.6, 7.5]]:
		_near(one[0], isle, one[1], one[2])
	for one: Array in [["barca", 0.4, 23.0], ["barca_farol", 2.95, 23.0], ["farol_agua", 3.4, 19.0], ["farol_agua", 5.3, 19.5]]:
		_near(one[0], isle, one[1], one[2], {"afloat": true})


## Se pasa por dentro de sus costillas, de la cola a la cabeza.
static func _bones() -> void:
	for one: Array in [["vertebras", 664.0, 13.0, 0.4, 0.7], ["vertebras", 676.0, -11.5, -0.3, 0.8]]:
		_float(one[0], one[1], one[2], one[3], {"size": one[4]})
	var v := 686.0
	for size: float in [0.74, 0.82, 0.91, 0.98, 1.04, 1.06, 1.02, 0.95, 0.87, 0.78]:
		v += 2.75 * size
		_along_road("costillas_rotas" if v > 726.0 and v < 732.0 or v > 694.0 and v < 698.0 else "costillas", v, 0.0, {"size": size})
		v += 2.75 * size
	_by_road("craneo", 2, 757.0, -15.5, 0.85, {"size": 1.9, "sink": 0.5})
	_float("vertebras", 744.0, -10.5, 0.9, {"size": 0.85})


## El camino acaba en el agua, y en mitad del lago espera el Barquero.
static func _last_pier() -> void:
	var v := 802.0
	var i := 0
	while v < 850.0:
		for side: float in [-1.0, 1.0]:
			_along_road("pretil_farol" if (i + int(side > 0.0)) % 3 == 0 else "pretil", v, side * 2.95, {}, PI if side < 0.0 else 0.0)
		v += 4.05
		i += 1
	var pier: Vector2 = GameData.PLACES[8]["at"]
	var entry := Terrain.road(2, 850.0)
	var way := (Vector2(entry.x, entry.z) - pier).angle()
	for k in range(1, 12):
		# Abierto por donde se llega y por donde se embarca.
		if k != 6:
			_near("pretil_farol" if k in [5, 7, 2, 10] else "pretil", pier, way + TAU * k / 12.0, 7.5, {"afloat": true})
			(_plan.back() as Dictionary)["turn"] += PI * 0.5
	for k in 9:
		_near("vela", pier, way + PI + (k - 4) * 0.32, 5.6)
	for side: float in [-1.0, 1.0]:
		_near("cintas", pier, way + side * 1.25, 5.4)
		_near("banco", pier, way + side * 1.9, 5.0)
	_near("barca_farol", pier, way + PI + 0.48, 11.4, {"afloat": true})
	(_plan.back() as Dictionary)["turn"] += PI
	_near("barca", pier, way + PI - 1.1, 11.5, {"afloat": true})
	_plan.append(Buildings.piece("barquero", FERRYMAN, PI * 0.5 + 0.06, {"afloat": true}))


## El Bosque de los Muertos: la puerta, el campo donde la guardia se quedó en su sitio, lo que guardan los cuervos, el cementerio, la nave
## sin techo, el paso de la Compaña y, contra la montaña, la tumba que el rey le hizo a Liria. Las espadas las clava Planting y las ánimas
## son de Ghosts.
static func _dead() -> void:
	for v: float in [350.0, 366.0, 382.0]:
		for side: float in [-1.0, 1.0]:
			_by_road("guardiana", 3, v, side * 7.2, 0.0, {"size": 1.45, "lean": 0.05 * side if v == 366.0 else 0.0})
			_by_road("candelabro_bajo", 3, v + 1.2, side * 6.0, 0.3)
	_across("puerta_difuntos", 392.0, 0.0)
	for side: float in [-1.0, 1.0]:
		_across("muro_corto_%d" % (1 if side < 0.0 else 2), 392.0, side * 10.0, {"sink": 1.2, "size": 0.85})
		_across("muro_%d" % (1 if side < 0.0 else 2), 393.0, side * 20.5, {"sink": 2.6, "lean": 0.03 * side})
		_across("muro_corto_2", 396.0, side * 34.0, {"sink": 4.4, "lean": 0.07 * side}, 0.25 * side)
	# El fuerte que defendían, detrás de las filas.
	_by_road("torre_muerta", 3, 486.0, 54.0, 0.4, {"sink": 1.5})
	_by_road("muro_1", 3, 471.0, 50.0, 0.1, {"sink": 2.4})
	_by_road("muro_corto_2", 3, 500.5, 51.0, -0.2, {"sink": 3.6, "lean": 0.06})
	for side: float in [-1.0, 1.0]:
		_by_road("guardiana", 3, 431.0, side * 8.0, 0.0, {"size": 1.5})
	var crows: Vector2 = GameData.PLACES[5]["at"]
	var from := Terrain.road(3, Terrain.to_arm(3, crows.x, crows.y).y - 26.0)
	var way := (Vector2(from.x, from.z) - crows).angle()
	for one: Array in [["reloj_parado", 0.75, 5.6, {"size": 1.25, "lean": 0.10}], ["rueca", 1.25, 6.0, {"size": 1.3}], ["arcon", -0.75, 5.8, {"size": 1.35}], ["banco_misa", 1.9, 6.4, {"size": 1.3}],
			["quinque", 0.98, 5.0, {}], ["quinque", -0.45, 5.6, {}], ["quinque", -1.1, 5.1, {}], ["busto_3", -1.45, 6.2, {}], ["candelabro", -1.9, 5.8, {}], ["quinque", 2.5, 5.0, {}], ["reloj_parado", 2.9, 6.4, {"lean": -0.22}]]:
		_near(one[0], crows, way + float(one[1]), one[2], one[3])
		# De espaldas al tronco, hacia quien llega.
		(_plan.back() as Dictionary)["turn"] += PI
	var note: Vector2 = Vector2(497.0, -178.5)
	_plan.append(Buildings.piece("estela", note, PI * 0.5 - way))
	# El cementerio.
	for side: float in [-1.0, 1.0]:
		_by_road("pilastra", 3, 580.0, side * 5.6)
		_by_road("busto_%d" % (1 if side < 0.0 else 2), 3, 580.0, side * 5.6, 0.0, {"high": 1.48})
	for one: Array in [["doliente", 592.0, 9.5, 1.7], ["doliente", 618.0, -9.0, 1.9], ["transi", 606.0, 17.0, 1.35], ["busto_3", 598.0, -8.0, 1.3], ["guardiana", 625.0, 9.0, 1.4],
			["pala", 600.5, 8.2, 1.0], ["pala", 611.0, -7.4, 1.0], ["tocon_1", 588.0, -14.0, 1.2], ["tocon_2", 622.0, 16.5, 1.3], ["tronco_caido", 583.0, 19.0, 1.4],
			["candelabro", 594.4, 7.6, 1.0], ["candelabro", 615.5, -7.2, 1.0], ["candelabro_bajo", 620.4, -7.0, 1.2], ["quinque", 601.4, 7.4, 1.0], ["quinque", 610.2, -6.6, 1.0]]:
		_by_road(one[0], 3, one[1], one[2], 0.0, {"size": one[3]})
	_by_road("capilla", 3, 624.0, 42.0, -0.2, {"burnt": 0.45, "wash": Color("8f8ca6")})
	# La nave: dos portales, y entre ellos las arcadas, con los bancos mirando a donde estuvo el altar.
	_across("muro_puerta", 638.0, 0.0, {"size": 1.55, "sink": 0.5})
	_across("muro_puerta", 688.5, 0.0, {"size": 1.55, "sink": 1.2}, PI)
	for i in 3:
		for side: float in [-1.0, 1.0]:
			_by_road("arcada", 3, 648.6 + i * 14.4, side * 8.6, 0.0, {"sink": 0.9 if i != 1 or side > 0.0 else 2.6})
	for i in 7:
		for side: float in [-1.0, 1.0]:
			var fallen := (i * 3 + int(side)) % 5 == 0
			_across("banco_misa", 646.0 + i * 4.6, side * (4.4 + 0.3 * sin(i * 2.1)), {"size": 1.45, "lean": 1.45 if fallen else 0.0, "high": 0.25 if fallen else 0.0}, PI + 0.12 * sin(i * 4.0 + side))
			if i % 2 == 0:
				_by_road("candelabro", 3, 648.6 + i * 4.8, side * 5.9, i * 0.7, {"size": 1.1})
	for side: float in [-1.0, 1.0]:
		_by_road("doliente", 3, 683.0, side * 5.4, 0.0, {"size": 1.35})
	# El paso de la Compaña, entre peñas y candelas.
	for i in 6:
		for side: float in [-1.0, 1.0]:
			_by_road(["guardiana", "transi", "doliente"][(i + int(side > 0.0)) % 3], 3, 706.0 + i * 17.0, side * 6.8, 0.0, {"size": 1.5, "lean": 0.04 * sin(i * 3.0 + side)})
			for k in 3:
				_by_road("candelabro_bajo" if (i + k) % 3 else "quinque", 3, 708.5 + i * 17.0 + k * 4.6, side * (5.2 + 0.3 * sin(i + k * 2.0)), i + k)
	for one: Array in [["farallon_1", 716.0, -17.0, 2.2, 0.0], ["penasco", 734.0, -20.0, 1.5, 0.2], ["farallon_2", 752.0, -15.0, 3.0, 0.5], ["farallon_1", 768.0, -18.0, 2.4, -0.3], ["penasco", 790.0, 19.0, 1.5, 0.0],
			["farallon_2", 806.0, -16.0, 3.4, 0.0], ["farallon_1", 812.0, 17.0, 2.3, 0.3], ["penasco", 828.0, -20.0, 1.7, -0.2], ["farallon_1", 832.0, 21.0, 2.8, 0.0]]:
		_by_road(one[0], 3, one[1], one[2], one[4], {"size": one[3], "sink": 0.8})
	_tomb()


## La tumba de Liria: su padre la quiso tan grande que se viera desde la ciudad. La puerta está abierta desde dentro.
static func _tomb() -> void:
	var middle: Vector2 = GameData.PLACES[9]["at"]
	_across("tumba", 888.0, 0.0, {"size": 1.4, "sink": 0.3})
	for side: float in [-1.0, 1.0]:
		_across("muro_corto_1", 889.0, side * 12.0, {"size": 1.6, "sink": 0.6})
		_across("torre_muerta", 886.0, side * 25.5, {"sink": 0.8, "size": 1.4})
		_across("transi", 881.0, side * 7.0, {"size": 2.8})
		_across("candelabro", 882.5, side * 4.6, {"size": 1.4})
		_across("pilastra", 842.0, side * 6.4, {"size": 1.6})
		_across("candelabro", 842.0, side * 6.4, {"high": 2.36, "size": 1.2})
	var face := -Terrain.road_way(3, 862.0)
	_plan.append(Buildings.piece("liria_piedra", middle, atan2(face.x, face.y), {"size": 7.6, "sink": 0.35}))
	for i in 18:
		var a := TAU * (i + 0.5) / 18.0
		_near("candelabro" if i % 3 == 0 else "candelabro_bajo", middle, a, 8.6 + 0.6 * sin(i * 2.4), {"size": 1.3})
	var back := face.angle()
	for i in 10:
		# Las que la lloran, en corro; se deja abierto por donde se llega.
		var a := back + lerpf(0.55, TAU - 0.55, i / 9.0)
		if absf(angle_difference(a, back + PI)) > 0.6:
			_near(["doliente", "guardiana"][i % 2], middle, a, 17.5, {"size": 2.0})
	for one: Array in [["farallon_1", 1.15, 27.0, 3.0], ["penasco", 1.55, 29.0, 1.9], ["farallon_1", -1.2, 27.0, 3.2], ["penasco", -1.6, 29.0, 1.9]]:
		_near(one[0], middle, back + float(one[1]), one[2], {"size": one[3], "sink": 1.2})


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
