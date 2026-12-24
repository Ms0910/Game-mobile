class_name Terrain
extends Node3D
## El suelo del mapa: cinco zonas de sur a norte (GameData.ZONES). El relieve sale de assets/mapa/, que hace
## art/mapa/crear_mapa.gd.
##
## Nadie choca con el suelo: quien anda pregunta a qué altura está (Terrain.height) y hasta dónde puede subir
## (Terrain.walk). Es más barato que la física y vale igual para cien enemigos.

## Metros entre dos alturas, cuántas hay (ancho y largo) y dónde está la primera (x y z).
const CELL := 2.0
const SIZE := Vector2i(257, 833)
const ORIGIN := Vector2(-256.0, -1568.0)
## Altura del agua de la ciénaga.
const WATER := 0.35
## Cuesta más empinada que se puede subir (metros de subida por metro andado).
const CLIMB := 1.05
## Casillas por lado de cada pedazo de suelo, y hasta dónde se dibujan.
const CHUNK := 32
const FAR := 340.0

static var _heights := PackedFloat32Array()
static var _zones: Image
static var _maps := {}

## Material del suelo.
var ground := ShaderMaterial.new()


static func _load() -> void:
	_heights = (load("res://assets/mapa/alturas.res") as Image).get_data().to_float32_array()
	_zones = (load("res://assets/mapa/zonas.res") as Image).duplicate()
	for fire: Dictionary in GameData.CAMPFIRES:
		_tread(fire["at"], fire["clear"])
	Stream.carve(_heights, _zones)


## Tierra pisada alrededor de una hoguera, y la senda que la une al camino.
static func _tread(at: Vector2, clear: float) -> void:
	var road := Vector2(road_x(at.y), at.y)
	var wide := clear * 0.55
	for j in range(row(at.y - clear), row(at.y + clear) + 1):
		var z := ORIGIN.y + j * CELL
		for i in range(floori((minf(at.x, road.x) - clear - ORIGIN.x) / CELL), ceili((maxf(at.x, road.x) + clear - ORIGIN.x) / CELL) + 1):
			var p := Vector2(ORIGIN.x + i * CELL, z)
			var path := p.distance_to(Geometry2D.get_closest_point_to_segment(p, at, road))
			var worn := maxf(smoothstep(wide + 1.6, wide - 1.2, p.distance_to(at)), smoothstep(3.0, 0.8, path))
			var tone := _zones.get_pixel(i, j)
			tone.r = maxf(tone.r, worn)
			_zones.set_pixel(i, j, tone)


# --- Consultas ------------------------------------------------------------------------

## Por dónde va el camino a esa altura del mapa: recto en el claro y con curvas después.
static func road_x(z: float) -> float:
	return smoothstep(-25.0, -130.0, z) * (72.0 * sin(z / 92.0) + 34.0 * sin(z / 39.0 + 1.0))


static func row(z: float) -> int:
	return clampi(roundi((z - ORIGIN.y) / CELL), 0, SIZE.y - 1)


## Altura a la que se pisa: el suelo, o el tablero del puente.
static func height(x: float, z: float) -> float:
	return maxf(_ground(x, z), Stream.deck(x, z))


## Sigue los mismos triángulos que se dibujan, así que los pies tocan.
static func _ground(x: float, z: float) -> float:
	if _heights.is_empty():
		_load()
	var u := clampf((x - ORIGIN.x) / CELL, 0.0, SIZE.x - 1.001)
	var v := clampf((z - ORIGIN.y) / CELL, 0.0, SIZE.y - 1.001)
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var at := j * SIZE.x + i
	var right := _heights[at + 1]
	var down := _heights[at + SIZE.x]
	if a + b < 1.0:
		var h := _heights[at]
		return h + (right - h) * a + (down - h) * b
	var last := _heights[at + SIZE.x + 1]
	return last + (down - last) * (1.0 - a) + (right - last) * (1.0 - b)


static func on_ground(p: Vector3, above := 0.0) -> Vector3:
	return Vector3(p.x, height(p.x, p.z) + above, p.z)


## Cuánto sube el suelo hacia +x y hacia +z.
static func slope(x: float, z: float) -> Vector2:
	return Vector2(height(x + 1.0, z) - height(x - 1.0, z), height(x, z + 1.0) - height(x, z - 1.0)) * 0.5


## Hacia dónde mira el suelo.
static func normal(x: float, z: float) -> Vector3:
	var lean := slope(x, z)
	return Vector3(-lean.x, 1.0, -lean.y).normalized()


## Rojo: camino. Verde: sitio llano. Azul: zona, de 0 a 1.
static func paint(x: float, z: float) -> Color:
	if _zones == null:
		_load()
	return _zones.get_pixel(clampi(roundi((x - ORIGIN.x) / CELL), 0, SIZE.x - 1), row(z))


## Zona de ese punto, con decimales cerca de la frontera (0 a 4).
static func zone_at(p: Vector3) -> float:
	return paint(p.x, p.z).b * (GameData.ZONES.size() - 1)


## A dónde se llega andando de `from` a `to`: sobre el suelo, sin salir del mapa ni trepar por lo muy empinado
## (se resbala de lado).
static func walk(from: Vector3, to: Vector3) -> Vector3:
	var area := GameData.BOUNDS
	to.x = clampf(to.x, area.position.x, area.end.x)
	to.z = clampf(to.z, area.position.y, area.end.y)
	var move := Vector2(to.x - from.x, to.z - from.z)
	var start := height(from.x, from.z)
	if height(to.x, to.z) - start <= move.length() * CLIMB + 0.001:
		return on_ground(to)
	var up := slope(from.x, from.z).normalized()
	move -= up * maxf(move.dot(up), 0.0)
	var side := Vector3(from.x + move.x, 0, from.z + move.y)
	return on_ground(side if height(side.x, side.z) - start <= move.length() * CLIMB + 0.001 else from)


## A qué distancia da en el suelo algo que va recto desde `from` hacia `way` (`far` si no da).
static func hit(from: Vector3, way: Vector3, far: float, above := 0.0) -> float:
	var step := 0.5
	var gap := from.y - height(from.x, from.z) - above
	if gap <= 0.0:
		return 0.0
	var gone := 0.0
	while gone < far:
		var next := minf(gone + step, far)
		var p := from + way * next
		var left := p.y - height(p.x, p.z) - above
		if left <= 0.0:
			return lerpf(gone, next, gap / (gap - left))
		gap = left
		gone = next
	return far


## Pone a un material los datos del mapa que usa (assets/shaders/mapa.gdshaderinc y nubes.gdshaderinc).
static func dress(material: ShaderMaterial) -> void:
	if _maps.is_empty():
		if _heights.is_empty():
			_load()
		_maps = {"heights": ImageTexture.create_from_image(Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RF, _heights.to_byte_array())), "zones": ImageTexture.create_from_image(_zones),
			"grain": ImageTexture.create_from_image(load("res://assets/mapa/ruido.res")), "origin": ORIGIN, "cell": CELL, "water": WATER}
		_maps["cloud_map"] = _maps["grain"]
	for id: String in _maps:
		material.set_shader_parameter(id, _maps[id])


# --- Lo que se ve -----------------------------------------------------------------------

func _ready() -> void:
	if _heights.is_empty():
		_load()
	ground.shader = load("res://assets/shaders/suelo.gdshader")
	dress(ground)
	dress(_build_water())
	add_child(Stream.new())
	ground.set_shader_parameter("colors", load("res://assets/textures/suelo/suelo_color.webp"))
	ground.set_shader_parameter("reliefs", load("res://assets/textures/suelo/suelo_relieve.webp"))
	var mesh := _grid()
	var wide := CHUNK * CELL
	for cj in (SIZE.y - 1) / CHUNK:
		for ci in (SIZE.x - 1) / CHUNK:
			var low := INF
			var top := -INF
			for j in range(cj * CHUNK, (cj + 1) * CHUNK + 1, 2):
				for i in range(ci * CHUNK, (ci + 1) * CHUNK + 1, 2):
					var h := _heights[j * SIZE.x + i]
					low = minf(low, h)
					top = maxf(top, h)
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.material_override = ground
			piece.position = Vector3(ORIGIN.x + ci * wide, 0, ORIGIN.y + cj * wide)
			# La altura la pone el shader: hay que decirle a Godot cuánto ocupa.
			piece.custom_aabb = AABB(Vector3(0, low - 3.0, 0), Vector3(wide, top - low + 6.0, wide))
			piece.layers = Lamps.PAINTED_LAYER
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.visibility_range_end = FAR + wide
			add_child(piece)


## Rejilla plana que comparten todos los pedazos.
func _grid() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var list := PackedInt32Array()
	var n := CHUNK + 1
	for j in n:
		for i in n:
			points.append(Vector3(i * CELL, 0, j * CELL))
			normals.append(Vector3.UP)
	for j in CHUNK:
		for i in CHUNK:
			var a := j * n + i
			list.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = list
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## El agua de la ciénaga. Devuelve su material.
func _build_water() -> ShaderMaterial:
	# Sobra por los lados: fuera de la ciénaga el suelo queda siempre por encima.
	var from: float = GameData.ZONES[1]["to"] + 60.0
	var to: float = GameData.ZONES[2]["to"] - 60.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE.x * CELL, from - to)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(0, WATER, (from + to) * 0.5)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/agua.gdshader")
	node.material_override = material
	add_child(node)
	return material

