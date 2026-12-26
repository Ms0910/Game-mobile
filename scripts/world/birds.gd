class_name Birds
extends Node3D
## Pájaros que picotean en el suelo y cuervos posados en los árboles secos y las tumbas: echan a volar cuando el jugador se
## acerca. Solo hay unos pocos, siempre alrededor de él.

## Una bandada echa a volar.
signal fled(at: Vector3, crow: bool)

## De quién huyen.
var follow: Node3D
var scenery: Scenery

## Cuántos caben, a qué distancia aparecen y desaparecen (m), y cada cuánto se buscan sitios nuevos.
const MOST := 40
const NEAR := 24.0
const FAR := 80.0
const EVERY := 0.6
## Bandadas de cada clase: en qué zonas, cuántos a la vez, a qué distancia se asustan, tamaño y colores.
const SMALL := {"scare": 7.5, "size": 0.62, "colors": [Color(0.34, 0.25, 0.17), Color(0.22, 0.24, 0.28), Color(0.45, 0.30, 0.20)], "flaps": 34.0, "speed": 7.5}
const CROW := {"scare": 12.0, "size": 1.25, "colors": [Color(0.025, 0.025, 0.032)], "flaps": 17.0, "speed": 6.5}
const FLOCKS := 3
## Lo alto que es cada modelo donde se posan los cuervos.
const TOPS := {"lapida": 1.06, "cruz": 1.28}

class Bird:
	var data: Dictionary
	var at: Vector3
	var yaw := 0.0
	var speed := Vector3.ZERO
	## Lo que lleva volando (s); -1, posado.
	var flying := -1.0
	var open := 0.0
	var beat := 0.0
	var peck := 0.0
	var wait := 0.0
	var tone := Color.WHITE
	var flock := 0

var birds: Array[Bird] = []
var _many := MultiMesh.new()
var _wait := 0.0
var _next := 1
var _perches := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.use_custom_data = true
	_many.mesh = load("res://assets/models/fauna/pajaro.res")
	_many.instance_count = MOST
	_many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(node)
	# Se buscan ya las ramas: recorrer los modelos a mitad de camino daría un tirón.
	for id: String in Scenery.KINDS:
		if id.begins_with("seco"):
			_perches_of(id)


func _process(delta: float) -> void:
	if follow == null:
		return
	var here := follow.global_position
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		birds = birds.filter(func(b: Bird) -> bool: return b.at.distance_to(here) < FAR and b.flying < 9.0)
		var zone := Terrain.zone_at(here)
		if zone <= 1:
			_land_flock(here)
		elif zone <= 3:
			_perch_crows(here, 12 if zone == 3 else 4)
	for bird in birds:
		_move(bird, here, delta)
	_draw()


func _draw() -> void:
	_many.visible_instance_count = birds.size()
	for i in birds.size():
		var b := birds[i]
		var basis := Basis(Vector3.UP, b.yaw)
		if b.open > 0.0 and b.speed.length() > 0.1:
			basis = basis.slerp(Basis.looking_at(b.speed, Vector3.UP), b.open).orthonormalized()
		_many.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * float(b.data["size"])), b.at))
		_many.set_instance_color(i, b.tone)
		_many.set_instance_custom_data(i, Color(b.open, b.beat, b.peck, 0))


func _move(b: Bird, here: Vector3, delta: float) -> void:
	if b.flying < 0.0:
		if b.at.distance_to(here) < b.data["scare"]:
			fled.emit(b.at, b.data == CROW)
			_scare(b.flock, here)
			return
		b.wait -= delta
		b.peck = move_toward(b.peck, 0.0, delta * 5.0)
		if b.wait <= 0.0:
			b.wait = _rng.randf_range(0.4, 2.6)
			if b.data == CROW:
				b.yaw += _rng.randf_range(-0.8, 0.8)
			elif _rng.randf() < 0.6:
				b.peck = 1.0
			else:
				# Un saltito.
				b.yaw += _rng.randf_range(-1.2, 1.2)
				b.at = Terrain.on_ground(b.at + Basis(Vector3.UP, b.yaw) * Vector3(0, 0, -0.16))
		return
	b.flying += delta
	if b.flying < 0.0:
		return
	b.open = move_toward(b.open, 1.0, delta * 6.0)
	# Bate más deprisa al salir; los cuervos planean a ratos.
	var calm := smoothstep(0.8, 3.0, b.flying)
	b.beat = fposmod(b.beat + delta * float(b.data["flaps"]) * lerpf(1.25, 0.75, calm), TAU)
	b.speed.y = lerpf(b.speed.y, lerpf(3.6, 0.9, calm), delta * 2.0)
	b.speed = b.speed.rotated(Vector3.UP, delta * 0.35 * sin(b.flying * 0.9 + b.flock))
	b.at += b.speed * delta
	b.at.y = maxf(b.at.y, Terrain.height(b.at.x, b.at.z) + 0.4)


## Sale volando la bandada entera, cada uno con su retraso y lejos del jugador.
func _scare(flock: int, here: Vector3) -> void:
	for b in birds:
		if b.flock != flock or b.flying >= 0.0 or b.wait > 50.0:
			continue
		var away := Vector3(b.at.x - here.x, 0, b.at.z - here.z).normalized().rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		b.speed = (away + Vector3.UP * 0.7) * float(b.data["speed"]) * _rng.randf_range(0.85, 1.2)
		b.flying = -0.001 if b.at.distance_to(here) < b.data["scare"] else -_rng.randf_range(0.05, 0.4)
		b.yaw = atan2(-away.x, -away.z)
		# Ya está avisado: `flying` va subiendo hasta que le toca salir.
		b.wait = 100.0
	for b in birds:
		if b.flock == flock and b.wait > 50.0:
			b.flying = maxf(b.flying, 0.0)


func _add(data: Dictionary, at: Vector3, flock: int) -> void:
	if birds.size() >= MOST:
		return
	var b := Bird.new()
	b.data = data
	b.at = at
	b.flock = flock
	b.yaw = _rng.randf() * TAU
	b.beat = _rng.randf() * TAU
	b.wait = _rng.randf() * 2.0
	b.tone = (data["colors"] as Array).pick_random()
	birds.append(b)


func _count_flocks(data: Dictionary) -> int:
	var seen := {}
	for b in birds:
		if b.data == data and b.flying < 0.0:
			seen[b.flock] = true
	return seen.size()


func _land_flock(here: Vector3) -> void:
	if _count_flocks(SMALL) >= FLOCKS:
		return
	var away := _rng.randf_range(NEAR, FAR * 0.65)
	var turn := _rng.randf() * TAU
	var at := here + Vector3(cos(turn), 0, sin(turn)) * away
	if _rng.randf() < 0.65:
		# Casi siempre en el camino, donde la hierba no los tapa.
		var arm := Terrain.arm_of(here.x, here.z)
		at = Terrain.road(arm, absf(Terrain.to_arm(arm, here.x, here.z).y + away * signf(turn - PI)), _rng.randf_range(-2.0, 2.0))
	if Buildings.covers(at.x, at.z, 1.5):
		return
	if Terrain.slope(at.x, at.z).length() > 0.4 or not GameData.BOUNDS.grow(-40.0).has_point(Vector2(at.x, at.z)):
		return
	_next += 1
	for i in _rng.randi_range(4, 8):
		_add(SMALL, Terrain.on_ground(at + Vector3(_rng.randfn(0, 1.3), 0, _rng.randfn(0, 1.3))), _next)


func _perch_crows(here: Vector3, most: int) -> void:
	var sitting := 0
	for b in birds:
		sitting += int(b.data == CROW and b.flying < 0.0)
	if sitting >= most:
		return
	# Un sitio cualquiera de los de alrededor, que no esté ya cogido.
	var spots: Array[Array] = []
	var cell := Vector2i(floori(here.x / Scenery.CELL), floori(here.z / Scenery.CELL))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			for thing: Array in scenery.things.get(cell + Vector2i(dx, dy), []):
				var away: float = here.distance_to(thing[0])
				if away > NEAR and away < FAR * 0.8 and ((thing[2] as String).begins_with("seco") or TOPS.has(thing[2])):
					spots.append(thing)
	if spots.is_empty():
		return
	var thing: Array = spots[_rng.randi() % spots.size()]
	_next += 1
	if TOPS.has(thing[2]):
		var top: Vector3 = (thing[3] as Transform3D) * Vector3(0, TOPS[thing[2]], 0)
		if birds.all(func(b: Bird) -> bool: return b.at.distance_to(top) > 0.5):
			_add(CROW, top, _next)
		return
	var perches := _perches_of(thing[2])
	for i in _rng.randi_range(1, 4):
		var at: Vector3 = (thing[3] as Transform3D) * perches[_rng.randi() % perches.size()]
		if birds.all(func(b: Bird) -> bool: return b.at.distance_to(at) > 0.6):
			_add(CROW, at, _next)


## Ramas donde cabe un cuervo: puntos altos del modelo que miran hacia arriba.
func _perches_of(id: String) -> Array:
	if not _perches.has(id):
		var mesh: Mesh = load(Scenery.DIR + Scenery.KINDS[id]["path"] + ".res")
		var tall := mesh.get_aabb().end.y
		var found := []
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			# Con uno de cada tres sobra.
			for i in range(0, points.size(), 3):
				if points[i].y > tall * 0.45 and points[i].y < tall * 0.9 and normals[i].y > 0.85:
					found.append(points[i])
		_perches[id] = found if not found.is_empty() else [Vector3(0, tall * 0.8, 0)]
	return _perches[id]
