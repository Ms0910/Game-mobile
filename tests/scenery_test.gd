extends SceneTree
## Los modelos del entorno, lo que se planta, el río y el puente. Ejecutar: godot --headless --path . -s res://tests/scenery_test.gd

var _checks := 0
var _failures := 0
var _seen_models := {}


func _initialize() -> void:
	_models()
	_city()
	_planted()
	_crossing()
	_swamp()
	_dead()
	_banks()
	print("%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(mini(_failures, 1))


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FALLO: " + what)


func _models() -> void:
	var paths: Array = Scenery.KINDS.values().map(func(kind: Dictionary) -> String: return kind["path"])
	paths += Scenery.LOOSE.keys().map(func(id: String) -> String: return "entorno/" + id)
	for path: String in paths:
		var mesh: Mesh = load(Scenery.DIR + path + ".res")
		check(mesh != null and mesh.surface_get_material(0) != null, "%s tiene malla y material" % path)
	for zone in Planting.PLAN.size():
		check((Planting.PLAN[zone]["trees"].merged(Planting.PLAN[zone]["bushes"]) as Dictionary).keys().all(func(id: String) -> bool: return Scenery.KINDS.has(id)), "en la zona %d solo se planta lo que existe" % zone)
	check(Scenery.LOOSE.values().all(func(plan: Array) -> bool: return plan.size() == Planting.PLAN.size()), "las matas dicen cuántas van en cada zona")
	for look in Scenery.leaves():
		check(look == Grass.look or look != null and look.get_shader_parameter("leaf") != null, "%s tiene su lámina" % look.resource_path.get_file())


## Lo que se planta: ni en el camino ni en el agua, con arboledas y claros, y los sitios apartados con lo suyo.
func _planted() -> void:
	var things := []
	Planting.new().lay(func(id: String, at: Vector3, _turn: float, size: float, _tone: Color) -> void: things.append([id, at, size]))
	var trees := things.filter(func(one: Array) -> bool: return Scenery.KINDS[one[0]].has("crown") or (one[0] as String).begins_with("seco"))
	check(trees.size() > 4000 and things.size() < 40000, "hay bosque, sin pasarse (%d árboles, %d cosas)" % [trees.size(), things.size()])
	check(trees.all(func(one: Array) -> bool: return Terrain.road_gap(one[1].x, one[1].z) > 4.5), "ningún árbol en los caminos")
	check(things.all(func(one: Array) -> bool: return not City.inside(one[1].x, one[1].z) and not Buildings.covers(one[1].x, one[1].z)), "ni en la ciudad ni dentro de una casa")
	check(trees.all(func(one: Array) -> bool: return River.at(one[1].x, one[1].z).x > 0.5), "ni en el agua")
	check(things.all(func(one: Array) -> bool: return not River.by_bridge(one[1].x, one[1].z) or one[0] == "roca"), "ni en el puente crece nada")
	# En cuadros de 40 m del bosque: unos llenos y otros casi vacíos.
	var plots := {}
	for one: Array in trees:
		if one[1].z < -470.0 and one[1].z > -780.0 and absf(one[1].x) < 200.0:
			var plot := Vector2i(floori(one[1].x / 40.0), floori(one[1].z / 40.0))
			plots[plot] = plots.get(plot, 0) + 1
	var full := plots.values().filter(func(n: int) -> bool: return n >= 16).size()
	var bare := 10 * 8 - plots.values().filter(func(n: int) -> bool: return n > 6).size()
	check(full >= 10 and bare >= 10, "el bosque tiene espesuras y claros (%d y %d)" % [full, bare])
	for place: Dictionary in GameData.PLACES:
		if not place.has("trail"):
			continue
		var at: Vector2 = place["at"]
		var here := things.filter(func(one: Array) -> bool: return Vector2(one[1].x, one[1].z).distance_to(at) < place["radius"] + 3.0)
		var pieces := Buildings.all().filter(func(it: Dictionary) -> bool: return (it["at"] as Vector2).distance_to(at) < place["radius"] + 3.0)
		check(here.size() + pieces.size() >= 3, "%s tiene lo suyo (%d)" % [place["name"], here.size() + pieces.size()])
		var arm := Terrain.arm_of(at.x, at.y)
		var from := Terrain.road(arm, Terrain.to_arm(arm, at.x, at.y).y - 26.0)
		check(_reaches(Vector2(from.x, from.z), at), "y se llega desde el camino")
		check(GameData.ENEMY_SPOTS.any(func(spot: Array) -> bool: return _spot(spot).distance_to(at) < place["radius"] + 45.0), "y alguien guarda %s" % place["name"])


static func _spot(spot: Array) -> Vector2:
	var at := Terrain.road(spot[1], spot[2], spot[3])
	return Vector2(at.x, at.z)


## La ciudad: llana, se entra por las cuatro puertas y por ningún otro sitio, y no se tapan ni los caminos ni las hogueras.
func _city() -> void:
	for id: String in Buildings.all().map(func(it: Dictionary) -> String: return it["id"]):
		if not _seen_models.has(id):
			_seen_models[id] = true
			check(ResourceLoader.exists(Buildings.DIR % id), "existe el modelo «%s»" % id)
	var bump := 0.0
	for i in 400:
		var way := Vector2.from_angle(i * 2.4) * sqrt(i / 400.0) * City.RADIUS
		bump = maxf(bump, absf(Terrain.height(Terrain.CENTER.x + way.x, Terrain.CENTER.y + way.y)))
	check(bump < 0.01, "la ciudad es llana (%.3f)" % bump)
	var shut := 0
	for i in 360:
		var way := Vector2.from_angle(TAU * i / 360.0)
		if minf(absf(way.x), absf(way.y)) * City.RADIUS < 9.0:
			continue
		var closed := false
		for r in range(104, 128):
			for half in 2:
				var p := Terrain.CENTER + way * (r + half * 0.5)
				closed = closed or Buildings.covers(p.x, p.y, 0.4)
		shut += int(not closed)
	check(shut == 0, "la muralla no tiene huecos (%d)" % shut)
	for arm in range(1, 5):
		var blocked := 0
		# El del norte acaba en el altar del santuario; el del este, a los pies de Liria; y el del sur, donde el jefe.
		for v in range(34, {1: 850, 2: int(Terrain.END) - 5, 3: 858, 4: int(GameData.PLACES[1]["at"].y - Terrain.CENTER.y)}[arm]):
			var at := Terrain.road(arm, v)
			blocked += int(Buildings.covers(at.x, at.z, 0.7))
		check(blocked == 0, "por el camino %d se pasa (%d m tapados)" % [arm, blocked])
	for spot: Array in GameData.ENEMY_SPOTS:
		check(not Buildings.covers(_spot(spot).x, _spot(spot).y, 0.7), "%s no sale dentro de una casa" % spot[0])
	for fire: Dictionary in GameData.CAMPFIRES:
		check(not Buildings.covers(fire["at"].x, fire["at"].y, 2.4), "%s tiene sitio" % fire["name"])
	check(not Buildings.covers(GameData.PLAYER_SPAWN.x, GameData.PLAYER_SPAWN.z, 1.5), "donde se empieza no hay nada")
	for one: Dictionary in GameData.MEMORIES:
		var at := Landmarks.memory_at(one)
		check(one["text"].size() > 0 and River.at(at.x, at.z).x > 1.0 and Terrain.slope(at.x, at.z).length() < 0.9, "«%s» se puede leer" % one["title"])


## La ciénaga: el terraplén va en seco entre las lagunas, que no se cruzan sin nadar, y a cada lado está lo que cuenta su historia.
func _swamp() -> void:
	var wet := 0
	for v in range(400, 860):
		var at := Terrain.road(2, v)
		wet += int(Water.depth(Terrain.on_ground(at)) > 0.0)
	check(wet == 0, "por el terraplén no se moja nadie (%d m)" % wet)
	var ids := Buildings.all().map(func(it: Dictionary) -> String: return it["id"])
	for id: String in ["palafito_1", "palafito_2", "palafito_3", "campana_ahogada", "mangle_gigante", "costillas", "craneo", "barquero", "farolillo_colgante", "cintas"]:
		check(id in ids, "en la ciénaga hay %s" % id)
	var dry := 0
	for it in Buildings.all():
		if it["id"].begins_with("ahogada") or it["id"].begins_with("palafito") or it["id"].begins_with("barca"):
			var at: Vector3 = (it["where"] as Transform3D).origin
			dry += int(Terrain.height(at.x, at.z) > Terrain.WATER - 0.1)
	check(dry == 0, "las casas ahogadas, los palafitos y las barcas están en el agua (%d fuera)" % dry)
	var pier: Vector2 = GameData.PLACES[8]["at"]
	check(_reaches(Vector2(Terrain.road(2, 800.0).x, Terrain.road(2, 800.0).z), pier), "se llega andando al último muelle")
	check(not _reaches(pier, Landmarks.FERRYMAN), "hasta el Barquero no se llega andando")


## El Bosque de los Muertos: cada sitio con lo suyo, las filas de la guardia, y se llega andando hasta los pies de Liria, pero no a la tumba.
func _dead() -> void:
	var ids := Buildings.all().map(func(it: Dictionary) -> String: return it["id"])
	for id: String in ["puerta_difuntos", "torre_muerta", "reloj_parado", "rueca", "doliente", "guardiana", "transi", "arcada", "muro_puerta", "banco_misa", "candelabro", "liria_piedra", "tumba"]:
		check(id in ids, "entre los muertos hay %s" % id)
	var swords := []
	Planting.new().lay(func(id: String, at: Vector3, _turn: float, _size: float, _tone: Color) -> void:
		if id in ["estoque", "escudo_guardia", "martillo_guardia"]:
			swords.append(at))
	check(swords.size() > 400 and swords.size() < 1300, "la guardia sigue en su sitio (%d)" % swords.size())
	check(swords.all(func(at: Vector3) -> bool: return Landmarks.ranks(at.x, at.z, 1.0) and Terrain.road_gap(at.x, at.z) > 5.0), "en filas y sin pisar el camino")
	var tomb: Vector2 = GameData.PLACES[9]["at"]
	check(_reaches(Vector2(Terrain.road(3, 800.0).x, Terrain.road(3, 800.0).z), Vector2(Terrain.road(3, 857.0).x, Terrain.road(3, 857.0).z)), "se llega andando a los pies de Liria")
	var uneven := 0.0
	for i in 200:
		var p := tomb + Vector2.from_angle(i * 2.4) * sqrt(i / 200.0) * 24.0
		uneven = maxf(uneven, absf(Terrain.height(p.x, p.y) - Terrain.height(tomb.x, tomb.y)))
	check(uneven < 0.3, "la explanada de la tumba es llana (%.2f)" % uneven)
	var ghosts := Ghosts.new()
	root.add_child(ghosts)
	ghosts._ready()
	var lost := 0
	for many in ghosts._walkers:
		for i in many.instance_count:
			var at := many.get_instance_transform(i).origin
			lost += int(Terrain.road_gap(at.x, at.z) > 3.5 or absf(at.y - Terrain.height(at.x, at.z)) > 0.1)
	check(ghosts._walkers.size() == 4 and lost == 0, "la Compaña va por el camino (%d perdidas)" % lost)
	ghosts.free()


## Andando casi en línea recta, sin rodear nada.
func _reaches(from: Vector2, to: Vector2) -> bool:
	var p := Terrain.on_ground(Vector3(from.x, 0, from.y))
	for i in 1200:
		var left := Vector2(to.x - p.x, to.y - p.z)
		if left.length() < 3.0:
			return true
		p = Terrain.walk(p, p + Vector3(left.x, 0, left.y).normalized() * 0.25)
	return false


## Siguiendo el camino se cruza el puente, sin escalones y sin mojarse. Por ningún otro sitio se pasa el río.
func _crossing() -> void:
	var v := absf(River.BRIDGE.y - Terrain.CENTER.y) - 40.0
	var p := Terrain.on_ground(Terrain.road(1, v))
	var step := 0.0
	var on_deck := 0
	var wet := false
	var last := p
	for i in 700:
		var goal := Terrain.road(1, Terrain.to_arm(1, p.x, p.z).y + 2.0)
		p = Terrain.walk(p, p + Vector3(goal.x - p.x, 0, goal.z - p.z).normalized() * 0.15)
		step = maxf(step, absf(p.y - last.y))
		last = p
		if River.deck(p.x, p.z) > -INF:
			on_deck += 1
			wet = wet or Terrain.height(p.x, p.z) > River.deck(p.x, p.z) + 0.01
		wet = wet or River.wet(p.x, p.z)
	check(p.z < River.BRIDGE.y - 30.0, "por el camino se pasa al otro lado (z %.0f)" % p.z)
	check(on_deck > 220, "se va por encima del puente (%d pasos)" % on_deck)
	check(not wet, "ni se moja ni asoma el suelo por el tablero")
	check(step < 0.16, "sin escalones (el mayor, %.2f m)" % step)
	var middle := Terrain.height(River.BRIDGE.x, River.BRIDGE.y) - River.at(River.BRIDGE.x, River.BRIDGE.y).y
	check(middle > 3.0, "el puente pasa bien por encima del agua (%.1f m)" % middle)
	check(_far_side(false) == Vector2.INF, "quien no nada no cruza el río sin el puente (%s)" % _far_side(false))


## Se extiende desde la orilla sur por donde se puede andar. Devuelve un punto de la orilla norte, si llega.
func _far_side(over_bridge: bool) -> Vector2:
	const STEP := 2.0
	var seen := {}
	var todo: Array[Vector2i] = [Vector2i(roundi(Terrain.road(1, 720.0).x / STEP), -395)]
	seen[todo[0]] = true
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		var from := Terrain.on_ground(Vector3(cell.x * STEP, 0, cell.y * STEP))
		if from.z < -925.0:
			return Vector2(from.x, from.z)
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + way
			if seen.has(next) or next.y * STEP > -770.0:
				continue
			var to := Vector3(next.x * STEP, 0, next.y * STEP)
			if not over_bridge and River.deck(to.x, to.z) > -INF:
				continue
			var got := Terrain.walk(from, to)
			if absf(got.x - to.x) + absf(got.z - to.z) < 0.1:
				seen[next] = true
				todo.append(next)
	return Vector2.INF


## Quien se mete en la orilla puede salir, en medio cubre demasiado y por todo el cauce hay agua.
func _banks() -> void:
	var stuck := 0
	var dry := 0
	var shallow := 0
	for water in River.WATERS.size():
		var line := River.course(water)
		for i in range(0, line.size() - 1, 4):
			var at: Vector2 = line[i][0]
			if River.deck(at.x, at.y) > -INF or absf(at.x) > 300.0:
				continue
			dry += int(not River.wet(at.x, at.y))
			shallow += int(River.WATERS[water]["runs"] and River.depth(at.x, at.y) < River.WADE and at.distance_to(River.BRIDGE) > 12.0)
			for side: float in [-1.0, 1.0]:
				var way := ((line[i + 1][0] as Vector2) - at).normalized().orthogonal() * side
				var from := at + way * (float(line[i][2]) - 1.5)
				var q := Terrain.on_ground(Vector3(from.x, 0, from.y))
				for n in 60:
					q = Terrain.walk(q, q + Vector3(way.x, 0, way.y) * 0.12)
				stuck += int(River.at(q.x, q.z).x < 1.0)
	check(dry == 0, "hay agua en todo el cauce (%d puntos secos)" % dry)
	check(shallow == 0, "en medio del río cubre demasiado para andar (%d puntos)" % shallow)
	check(stuck <= 2, "de la orilla se sale por cualquier sitio (%d sin salida)" % stuck)
	check(River.at(0.0, 0.0).x >= 60.0 and River.deck(0.0, 0.0) == -INF, "lejos no hay río ni puente")
	check(GameData.ENEMY_SPOTS.all(func(spot: Array) -> bool: return River.at(_spot(spot).x, _spot(spot).y).x > 4.0), "ningún enemigo sale del agua")
