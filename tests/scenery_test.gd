extends SceneTree
## Los modelos del entorno, lo que se planta, el río y el puente. Ejecutar: godot --headless --path . -s res://tests/scenery_test.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_models()
	_planted()
	_crossing()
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
		check(look != null and look.get_shader_parameter("leaf") != null, "%s tiene su lámina" % look.resource_path.get_file())


## Lo que se planta: ni en el camino ni en el agua, con arboledas y claros, y los sitios apartados con lo suyo.
func _planted() -> void:
	var things := []
	Planting.new().lay(func(id: String, at: Vector3, _turn: float, size: float, _tone: Color) -> void: things.append([id, at, size]))
	var trees := things.filter(func(one: Array) -> bool: return Scenery.KINDS[one[0]].has("crown") or (one[0] as String).begins_with("seco"))
	check(trees.size() > 4000 and things.size() < 40000, "hay bosque, sin pasarse (%d árboles, %d cosas)" % [trees.size(), things.size()])
	check(trees.all(func(one: Array) -> bool: return absf(one[1].x - Terrain.road_x(one[1].z)) > 4.5), "ningún árbol en el camino")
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
		check(here.size() >= 3, "%s tiene lo suyo (%d)" % [place["name"], here.size()])
		check(_reaches(Vector2(Terrain.road_x(at.y + 26.0), at.y + 26.0), at), "y se llega desde el camino")
		check(GameData.ENEMY_SPOTS.any(func(spot: Array) -> bool: return Vector2(Terrain.road_x(spot[1]) + spot[2], spot[1]).distance_to(at) < place["radius"] + 45.0), "y alguien lo guarda")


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
	var z := River.BRIDGE.y + 40.0
	var p := Terrain.on_ground(Vector3(Terrain.road_x(z), 0, z))
	var step := 0.0
	var on_deck := 0
	var wet := false
	var last := p
	for i in 700:
		var goal := Vector3(Terrain.road_x(p.z - 2.0), 0, p.z - 2.0)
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
	check(_far_side(false) == Vector2.INF, "sin el puente no se cruza el río por ningún sitio (%s)" % _far_side(false))


## Se extiende desde la orilla sur por donde se puede andar. Devuelve un punto de la orilla norte, si llega.
func _far_side(over_bridge: bool) -> Vector2:
	const STEP := 2.0
	var seen := {}
	var todo: Array[Vector2i] = [Vector2i(roundi(Terrain.road_x(-790.0) / STEP), -395)]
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
	check(GameData.ENEMY_SPOTS.all(func(spot: Array) -> bool: return River.at(Terrain.road_x(spot[1]) + spot[2], spot[1]).x > 4.0), "ningún enemigo sale del agua")
