extends SceneTree
## Los modelos del entorno, el arroyo y el puente. Ejecutar: godot --headless --path . -s res://tests/scenery_test.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_models()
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
	for zone in Scenery.PLANTING.size():
		check(Scenery.PLANTING[zone]["kinds"].keys().all(func(id: String) -> bool: return Scenery.KINDS.has(id)), "en la zona %d solo se planta lo que existe" % zone)
	check(Scenery.LOOSE.values().all(func(plan: Array) -> bool: return plan.size() == Scenery.PLANTING.size()), "las matas dicen cuántas van en cada zona")
	for look in Scenery.leaves():
		check(look != null and look.get_shader_parameter("leaf") != null, "%s tiene su lámina" % look.resource_path.get_file())


## Siguiendo el camino se cruza el puente, sin escalones y sin mojarse.
func _crossing() -> void:
	var p := Terrain.on_ground(Vector3(Terrain.road_x(-540.0), 0, -540.0))
	var step := 0.0
	var on_deck := 0
	var wet := false
	var last := p
	for i in 420:
		var goal := Vector3(Terrain.road_x(p.z - 2.0), 0, p.z - 2.0)
		p = Terrain.walk(p, p + Vector3(goal.x - p.x, 0, goal.z - p.z).normalized() * 0.15)
		step = maxf(step, absf(p.y - last.y))
		last = p
		if Stream.deck(p.x, p.z) > -INF:
			on_deck += 1
			wet = wet or Terrain.height(p.x, p.z) > Stream.deck(p.x, p.z) + 0.01
		wet = wet or Stream.wet(p.x, p.z)
	check(p.z < -575.0, "por el camino se pasa al otro lado (z %.0f)" % p.z)
	check(on_deck > 90, "se va por encima del puente (%d pasos)" % on_deck)
	check(not wet, "ni se moja ni asoma el suelo por el tablero")
	check(step < 0.16, "sin escalones (el mayor, %.2f m)" % step)


## Quien cae al agua puede salir, y en el fondo hay agua.
func _banks() -> void:
	var stuck := 0
	var dry := 0
	for i in 60:
		var part := i / 59.0 * (Stream.COURSE.size() - 1.001)
		var a: Array = Stream.COURSE[int(part)]
		var b: Array = Stream.COURSE[int(part) + 1]
		var at: Vector2 = (a[0] as Vector2).lerp(b[0], part - int(part))
		if Stream.deck(at.x, at.y) > -INF:
			continue
		if not Stream.wet(at.x, at.y):
			dry += 1
		var out := false
		for side: float in [-1.0, 1.0]:
			var way: Vector2 = (b[0] - a[0]).normalized().orthogonal() * side
			var q := Terrain.on_ground(Vector3(at.x, 0, at.y))
			for n in 100:
				q = Terrain.walk(q, q + Vector3(way.x, 0, way.y) * 0.12)
			out = out or Stream.at(q.x, q.z).x > 1.5
		if not out:
			stuck += 1
	check(dry == 0, "hay agua en todo el cauce (%d puntos secos)" % dry)
	check(stuck == 0, "se sale del agua por cualquier sitio (%d sin salida)" % stuck)
	check(Stream.at(0.0, 0.0).x == INF and Stream.deck(0.0, 0.0) == -INF, "lejos no hay arroyo ni puente")
	check(GameData.ENEMY_SPOTS.all(func(spot: Array) -> bool: return Stream.at(Terrain.road_x(spot[1]) + spot[2], spot[1]).x > 4.0), "ningún enemigo sale del agua")
