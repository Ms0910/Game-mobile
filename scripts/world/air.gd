class_name Air
extends Node3D
## Lo que se mueve en el aire de cada zona: niebla baja, rayos de sol, polen, hojas, luciérnagas, ceniza, mariposas, aves a
## lo lejos, ojos en la oscuridad, burbujas y humo. Todo lo animan los shaders; aquí solo se reparte y se apaga lo que no
## toca en la zona donde se está. Los pájaros que huyen del jugador son de Birds.

## A quién sigue la niebla.
var follow: Node3D
## Para saber dónde hay árboles y tumbas.
var scenery: Scenery

## Partículas: zona, cuántas y lo que pide aire.gdshader. «glow»: se suman a lo de detrás, como una luz.
const FLOATING := [
	{"zone": 0, "count": 260, "side": 78.0, "tall": 26.0, "size": Vector2(0.10, 0.19), "speed": Vector3(0.7, -0.95, 0.3), "wander": 1.6, "color": Color(1.0, 0.62, 0.12), "color2": Color(0.92, 0.32, 0.06), "kind": 1, "spot": Vector3(0, -70, 40)},
	{"zone": 0, "count": 220, "side": 60.0, "tall": 9.0, "size": Vector2(0.09, 0.20), "speed": Vector3(0.5, 0.9, -0.3), "wander": 0.9, "color": Color(1.0, 0.42, 0.10), "color2": Color(1.0, 0.20, 0.04), "kind": 2, "glow": true, "strength": 1.5, "spot": Vector3(0, 28, 62)},
	{"zone": 0, "count": 180, "side": 60.0, "tall": 10.0, "size": Vector2(0.03, 0.07), "speed": Vector3(0.5, -0.35, 0.2), "wander": 0.7, "color": Color(0.34, 0.31, 0.30), "color2": Color(0.55, 0.50, 0.48), "spot": Vector3(0, 28, 70)},
	{"zone": 0, "count": 170, "side": 34.0, "tall": 5.0, "size": Vector2(0.03, 0.065), "speed": Vector3(0.35, 0.05, 0.2), "wander": 0.8, "color": Color(1.0, 0.95, 0.75), "color2": Color(1, 1, 1), "strength": 0.75},
	{"zone": 1, "count": 80, "side": 36.0, "tall": 9.0, "size": Vector2(0.07, 0.13), "speed": Vector3(0.5, -0.75, 0.25), "wander": 1.0, "color": Color(0.42, 0.34, 0.10), "color2": Color(0.40, 0.19, 0.07), "kind": 1},
	{"zone": 1, "count": 110, "side": 30.0, "tall": 6.0, "size": Vector2(0.025, 0.05), "speed": Vector3(0.12, 0.05, 0.1), "wander": 0.6, "color": Color(0.9, 0.95, 0.7), "color2": Color(0.8, 0.9, 0.8), "strength": 0.6},
	{"zone": 2, "count": 130, "side": 44.0, "tall": 2.8, "size": Vector2(0.26, 0.50), "speed": Vector3(0.1, 0.0, 0.08), "wander": 1.6, "color": Color(0.75, 1.0, 0.30), "color2": Color(1.0, 0.85, 0.30), "kind": 2, "glow": true},
	{"zone": 2, "count": 34, "side": 90.0, "tall": 3.2, "size": Vector2(0.7, 1.5), "speed": Vector3(0.12, 0.02, -0.10), "wander": 3.2, "color": Color(0.20, 0.85, 0.75), "color2": Color(0.35, 0.65, 1.0), "kind": 2, "glow": true, "strength": 0.8},
	{"zone": 3, "count": 120, "side": 38.0, "tall": 4.0, "size": Vector2(0.12, 0.28), "speed": Vector3(0.1, 0.16, 0.05), "wander": 0.9, "color": Color(0.45, 0.55, 1.0), "color2": Color(0.65, 0.40, 1.0), "kind": 2, "glow": true},
	{"zone": 4, "count": 300, "side": 34.0, "tall": 9.0, "size": Vector2(0.035, 0.09), "speed": Vector3(0.7, -0.45, 0.35), "wander": 0.7, "color": Color(0.42, 0.37, 0.36), "color2": Color(0.62, 0.56, 0.54)},
	{"zone": 4, "count": 320, "side": 36.0, "tall": 8.0, "size": Vector2(0.14, 0.32), "speed": Vector3(0.8, 1.1, 0.4), "wander": 0.9, "color": Color(1.0, 0.42, 0.10), "color2": Color(1.0, 0.20, 0.04), "kind": 2, "glow": true, "strength": 2.2},
]
## Lo que vuela solo: mariposas en el claro, aves muy arriba y cuervos sobre el bosque muerto.
const FLYING := [
	{"zone": 0, "count": 22, "mesh": "mariposa", "side": 46.0, "radius": 1.8, "pace": 0.75, "high": Vector2(0.5, 1.7), "flaps": 6.5, "size": 1.0,
		"colors": [Color(0.95, 0.75, 0.20), Color(0.92, 0.92, 0.88), Color(0.35, 0.55, 0.95), Color(0.78, 0.36, 0.18)]},
	{"zone": 0, "count": 12, "mesh": "ave", "side": 260.0, "radius": 26.0, "pace": 0.22, "high": Vector2(26.0, 44.0), "flaps": 2.4, "glide": 0.8, "size": 2.0, "colors": [Color(0.12, 0.12, 0.13)]},
	{"zone": 2, "count": 9, "mesh": "ave", "side": 240.0, "radius": 24.0, "pace": 0.20, "high": Vector2(22.0, 38.0), "flaps": 1.9, "glide": 0.75, "size": 2.4, "colors": [Color(0.42, 0.46, 0.46)]},
	{"zone": 3, "count": 16, "mesh": "ave", "side": 200.0, "radius": 15.0, "pace": 0.34, "high": Vector2(14.0, 26.0), "flaps": 2.8, "glide": 0.6, "size": 1.7, "colors": [Color(0.02, 0.02, 0.03)]},
]
## Niebla baja: alturas de las sábanas y hasta dónde llega.
const MIST := [0.25, 0.6, 1.05, 1.6]
const MIST_FAR := 50.0
## Rayos por zona: cuántos y de qué color.
const BEAMS := {1: [330, Color(0.24, 0.21, 0.135)], 2: [90, Color(0.075, 0.075, 0.045)], 3: [120, Color(0.075, 0.08, 0.115)]}
const EYES := {2: [26, Color(0.75, 0.95, 0.15)], 3: [110, Color(1.0, 0.16, 0.05)]}
const SMOKE := 26

## Cada parte con la zona en la que se ve: [nodo, zona].
var _parts: Array[Array] = []
var _mist: MeshInstance3D
var _mist_look := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()
## Fotogramas del principio en los que está todo encendido, para que la gráfica lo prepare al cargar y no a mitad de camino.
var _warm := 4


func _ready() -> void:
	_rng.seed = 31
	for data: Dictionary in FLOATING:
		var node := _swarm(QuadMesh.new(), "aire", data, ["side", "tall", "size", "speed", "wander", "color", "color2", "strength", "kind", "zone", "spot"])
		if data.get("glow", false):
			# Mismo dibujo, pero sumando luz.
			(node.material_override as ShaderMaterial).shader = _glowing()
	for data: Dictionary in FLYING:
		_swarm(load("res://assets/models/fauna/%s.res" % data["mesh"]), "vuelo", data, ["side", "radius", "pace", "high", "flaps", "glide", "size", "zone"])
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.0
	ball.is_hemisphere = true
	ball.radial_segments = 12
	ball.rings = 5
	_swarm(ball, "burbuja", {"zone": 2, "count": 70}, [])
	_build_mist()
	_build_beams()
	_build_eyes()
	_build_smoke()


## Los que brillan usan el mismo shader, sumando la luz y sin que los apague la niebla.
static func _glowing() -> Shader:
	var shader := Shader.new()
	shader.code = (load("res://assets/shaders/aire.gdshader") as Shader).code.replace("render_mode unshaded,", "render_mode unshaded, blend_add, fog_disabled,")
	return shader


## Copias que se colocan solas alrededor de la cámara: cada una solo lleva cuatro dados.
func _swarm(mesh: Mesh, shader: String, data: Dictionary, fields: Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.use_colors = data.has("colors")
	many.mesh = mesh
	many.instance_count = data["count"]
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
		if many.use_colors:
			many.set_instance_color(i, data["colors"][i % data["colors"].size()])
	var node := _show(many, shader, data["zone"])
	for id: String in fields:
		if data.has(id):
			(node.material_override as ShaderMaterial).set_shader_parameter(id, data[id])
	# Están donde esté la cámara, no donde está el nodo.
	node.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	return node


## Láminas con su sitio en el mapa: [punto, ancho, alto, color].
func _cards(list: Array, shader: String, zone: int) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var card := QuadMesh.new()
	# Con cortes, para que el humo se pueda torcer.
	card.subdivide_depth = 7
	many.mesh = card
	many.instance_count = list.size()
	for i in list.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(list[i][1], list[i][2], 1.0)), list[i][0]))
		many.set_instance_color(i, list[i][3])
	_show(many, shader, zone)


func _show(many: MultiMesh, shader: String, zone: int) -> MultiMeshInstance3D:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/%s.gdshader" % shader)
	Terrain.dress(material)
	material.set_shader_parameter("to_light", Atmosphere.to_light(1.0 if zone == 3 else 0.0))
	# Por delante del agua, que también es transparente.
	material.render_priority = 1
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_parts.append([node, zone])
	return node


# --- Lo que tiene sitio en el mapa --------------------------------------------------------

## Un punto al azar de una zona, a no más de `off` metros del camino. En la 0, de alguno de los cuatro.
func _spot(zone: int, off: float) -> Vector3:
	var arm := zone if zone > 0 else _rng.randi_range(1, 4)
	var v := _rng.randf_range(Terrain.BORDER + 10.0, Terrain.END) if zone > 0 else _rng.randf_range(Terrain.GATE, Terrain.BORDER)
	return Terrain.on_ground(Terrain.road(arm, v, _rng.randf_range(-off, off)))


## Los rayos caen en los huecos: junto a un árbol, pero no encima.
func _build_beams() -> void:
	for zone: int in BEAMS:
		var list := []
		var tone: Color = BEAMS[zone][1]
		while list.size() < BEAMS[zone][0]:
			var at := _spot(zone, 60.0)
			# De dos en dos o de tres en tres, como por un claro entre las ramas.
			for i in _rng.randi_range(1, 4):
				var p := Terrain.on_ground(at + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5)), -0.5)
				list.append([p, _rng.randf_range(0.5, 2.2), _rng.randf_range(11.0, 17.0), tone * _rng.randf_range(0.5, 1.2)])
		_cards(list, "sol", zone)


## Al lado de los troncos y detrás de las tumbas.
func _build_eyes() -> void:
	for zone: int in EYES:
		var hides: Array[Vector3] = []
		for cell: Array in scenery.things.values():
			for thing: Array in cell:
				if Terrain.zone_at(thing[0]) == zone and thing[1] > 0.3 and thing[2] != "brasero":
					hides.append(thing[0] + Vector3(cos(thing[0].x), 0, sin(thing[0].x)) * (thing[1] + 0.35))
		var list := []
		for i in mini(EYES[zone][0], hides.size()):
			var at := hides[_rng.randi() % hides.size()]
			if Terrain.road_gap(at.x, at.z) < 9.0:
				continue
			var size := _rng.randf_range(0.26, 0.44)
			list.append([Terrain.on_ground(at, _rng.randf_range(0.7, 1.9)), size, size, EYES[zone][1]])
		_cards(list, "ojos", zone)


func _build_smoke() -> void:
	var list := []
	while list.size() < SMOKE:
		var at := _spot(4, 130.0)
		if Terrain.road_gap(at.x, at.z) > 16.0:
			list.append([at - Vector3(0, 0.5, 0), _rng.randf_range(9.0, 16.0), _rng.randf_range(24.0, 42.0), Color.WHITE])
	_cards(list, "humo", 4)


## Rejilla que se mueve con el jugador de casilla en casilla, para que sus puntos caigan en los del suelo.
func _build_mist() -> void:
	var points := PackedVector3Array()
	var list := PackedInt32Array()
	var n := int(MIST_FAR * 2.0 / Terrain.CELL) + 1
	for high: float in MIST:
		var first := points.size()
		for j in n:
			for i in n:
				points.append(Vector3(i * Terrain.CELL - MIST_FAR, high, j * Terrain.CELL - MIST_FAR))
		for j in n - 1:
			for i in n - 1:
				var a := first + j * n + i
				list.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = list
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mist_look.shader = load("res://assets/shaders/bruma.gdshader")
	Terrain.dress(_mist_look)
	_mist_look.set_shader_parameter("reach", MIST_FAR)
	_mist = MeshInstance3D.new()
	_mist.mesh = mesh
	_mist.material_override = _mist_look
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist.custom_aabb = AABB(Vector3(-MIST_FAR, -200, -MIST_FAR), Vector3(MIST_FAR * 2.0, 400, MIST_FAR * 2.0))
	add_child(_mist)


func _process(_delta: float) -> void:
	if follow == null:
		return
	var here := follow.global_position
	var all := Terrain.shares(here.x, here.z)
	_warm -= 1
	for part in _parts:
		part[0].visible = _warm > 0 or all[part[1]] > 0.02
	_mist.visible = _warm > 0 or all[0] < 0.95
	if _mist.visible:
		_mist.position = Vector3(snappedf(here.x, Terrain.CELL), 0, snappedf(here.z, Terrain.CELL))
		_mist_look.set_shader_parameter("color", Terrain.blend(all, "mist"))
