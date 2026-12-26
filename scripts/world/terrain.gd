class_name Terrain
extends Node3D
## El suelo del mapa: la ciudad y su claro en el centro (zona 0) y, desde sus cuatro puertas, un camino a cada una de las otras cuatro
## zonas (GameData.ZONES). El relieve sale de assets/mapa/, que hace art/mapa/crear_mapa.gd.
##
## Cada brazo se mide con dos números: `v`, lo que se aleja del centro de la ciudad, y `u`, lo que se aparta a la derecha según se sale.
##
## Nadie choca con el suelo: quien anda pregunta a qué altura está (Terrain.height) y hasta dónde puede subir
## (Terrain.walk). Es más barato que la física y vale igual para cien enemigos.

## Metros entre dos alturas, cuántas hay (ancho y largo) y dónde está la primera (x y z).
const CELL := 2.0
const SIZE := Vector2i(1025, 1025)
const ORIGIN := Vector2(-1024.0, -1094.0)
## El centro de la ciudad (x y z), y hacia dónde sale el brazo de cada zona: el bosque al norte, la ciénaga al oeste, los muertos al
## este y la tierra quemada al sur. La 0 es el centro.
const CENTER := Vector2(0.0, -70.0)
const OUT: Array[Vector2] = [Vector2.ZERO, Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]
## Desde dónde y hasta dónde va cada camino, y dónde empieza cada zona (v, m).
const GATE := 122.0
const BORDER := 340.0
const END := 880.0
## Las curvas de cada camino: [ancho, largo, fase] de dos ondas.
const BENDS := [[], [], [[84.0, 128.0, 0.6], [30.0, 57.0, 2.0]], [[92.0, 146.0, 2.4], [34.0, 66.0, 0.3]], [[70.0, 118.0, 4.0], [38.0, 60.0, 1.2]]]
## Altura del agua de la ciénaga.
const WATER := 0.35
## Cuesta más empinada que se puede subir (metros de subida por metro andado).
const CLIMB := 1.05
## Lo que hay que estar por debajo del tablero del puente para ir por debajo de él (m), y lo más que sube el agua de un paso a otro
## para quien nada: una cascada no se remonta.
const UNDER := 1.2
const FALLS := 0.4
## Casillas por lado de cada pedazo de suelo, y hasta dónde se dibujan.
const CHUNK := 32
const FAR := 340.0
## De cerca, una malla fina; desde aquí, otra con una casilla de cada cuatro, que llega hasta las montañas del fondo.
const FINE := 210.0
const COARSE := 4
const HORIZON := 1500.0

static var _heights := PackedFloat32Array()
static var _zones: Image
static var _shares: Image
static var _maps := {}

## Material del agua de la ciénaga.
var swamp: ShaderMaterial
## Material del suelo.
var ground := ShaderMaterial.new()


static func _load() -> void:
	_heights = (load("res://assets/mapa/alturas.res") as Image).get_data().to_float32_array()
	_zones = load("res://assets/mapa/zonas.res")
	_shares = load("res://assets/mapa/reparto.res")


# --- Consultas ------------------------------------------------------------------------

## A qué brazo pertenece ese punto (1 a 4).
static func arm_of(x: float, z: float) -> int:
	var p := Vector2(x, z) - CENTER
	if absf(p.x) > absf(p.y):
		return 3 if p.x > 0.0 else 2
	return 4 if p.y > 0.0 else 1


## Hacia la derecha de quien sale por ese brazo.
static func aside(arm: int) -> Vector2:
	return Vector2(-OUT[arm].y, OUT[arm].x)


## (u, v) de ese punto en ese brazo, y al revés.
static func to_arm(arm: int, x: float, z: float) -> Vector2:
	var p := Vector2(x, z) - CENTER
	return Vector2(p.dot(aside(arm)), p.dot(OUT[arm]))


static func from_arm(arm: int, u: float, v: float) -> Vector2:
	return CENTER + aside(arm) * u + OUT[arm] * v


## Lo que se aparta el camino de ese brazo a esa distancia del centro: sale recto por la puerta y luego hace curvas.
static func road_u(arm: int, v: float) -> float:
	var free := smoothstep(130.0, 310.0, v)
	if arm != 1:
		return free * (BENDS[arm][0][0] * sin(v / BENDS[arm][0][1] + BENDS[arm][0][2]) + BENDS[arm][1][0] * sin(v / BENDS[arm][1][1] + BENDS[arm][1][2]))
	var z := CENTER.y - v
	free *= 118.0 * sin(z / 150.0) + 46.0 * sin(z / 61.0 + 1.0)
	var over := z - River.BRIDGE.y
	return free if absf(over) > 120.0 else lerpf(free, River.BRIDGE.x + over * River.LEAN, smoothstep(120.0, 45.0, absf(over)))


## Un punto del camino de ese brazo, o apartado `off` metros a la derecha de quien sale. Sin altura.
static func road(arm: int, v: float, off := 0.0) -> Vector3:
	var p := from_arm(arm, road_u(arm, v), v)
	if off != 0.0:
		p += road_way(arm, v).orthogonal() * -off
	return Vector3(p.x, 0, p.y)


## Hacia dónde va el camino ahí, saliendo de la ciudad (x y z).
static func road_way(arm: int, v: float) -> Vector2:
	return (OUT[arm] + aside(arm) * (road_u(arm, v + 1.0) - road_u(arm, v - 1.0)) * 0.5).normalized()


## Lo que hay de ese punto al centro del camino más cercano (m).
static func road_gap(x: float, z: float) -> float:
	var arm := arm_of(x, z)
	var p := to_arm(arm, x, z)
	if p.y > END + 40.0:
		return INF
	var bend := (road_u(arm, p.y + 1.0) - road_u(arm, p.y - 1.0)) * 0.5
	return absf(p.x - road_u(arm, p.y)) / sqrt(1.0 + bend * bend)


## El camino del norte, el del Bosque Viejo, a esa altura del mapa.
static func road_x(z: float) -> float:
	return road_u(1, CENTER.y - z)


static func row(z: float) -> int:
	return clampi(roundi((z - ORIGIN.y) / CELL), 0, SIZE.y - 1)


## Altura a la que se pisa: el suelo, o el tablero del puente.
static func height(x: float, z: float) -> float:
	return maxf(_ground(x, z), River.deck(x, z))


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


## Lo que tiene debajo quien está ahí: el tablero del puente si va por encima, o el suelo si va por debajo.
static func floor_at(p: Vector3) -> float:
	var deck := River.deck(p.x, p.z)
	return maxf(_ground(p.x, p.z), deck) if p.y > deck - UNDER else _ground(p.x, p.z)


static func on_ground(p: Vector3, above := 0.0) -> Vector3:
	return Vector3(p.x, height(p.x, p.z) + above, p.z)


## Cuánto sube el suelo hacia +x y hacia +z.
static func slope(x: float, z: float) -> Vector2:
	return Vector2(height(x + 1.0, z) - height(x - 1.0, z), height(x, z + 1.0) - height(x, z - 1.0)) * 0.5


## Hacia dónde mira el suelo.
static func normal(x: float, z: float) -> Vector3:
	var lean := slope(x, z)
	return Vector3(-lean.x, 1.0, -lean.y).normalized()


## Rojo: camino. Verde: sitio llano.
static func paint(x: float, z: float) -> Color:
	if _zones == null:
		_load()
	return _zones.get_pixel(clampi(roundi((x - ORIGIN.x) / CELL), 0, SIZE.x - 1), row(z))


## Cuánto de cada zona hay en ese punto (cinco números que suman 1): en las fronteras se mezclan.
static func shares(x: float, z: float) -> PackedFloat32Array:
	if _shares == null:
		_load()
	var c := _shares.get_pixel(clampi(roundi((x - ORIGIN.x) / CELL), 0, SIZE.x - 1), row(z))
	return PackedFloat32Array([maxf(1.0 - c.r - c.g - c.b - c.a, 0.0), c.r, c.g, c.b, c.a])


static func share(x: float, z: float, zone: int) -> float:
	return shares(x, z)[zone]


## Un dato de GameData.ZONES (número o color) mezclado según lo que haya de cada zona.
static func blend(all: PackedFloat32Array, key: String) -> Variant:
	var out: Variant = GameData.ZONES[0][key] * all[0]
	for i in range(1, all.size()):
		out += GameData.ZONES[i][key] * all[i]
	return out


## La zona que manda en ese punto (0 a 4).
static func zone_at(p: Vector3) -> int:
	var all := shares(p.x, p.z)
	var best := 0
	for i in range(1, all.size()):
		if all[i] > all[best]:
			best = i
	return best


## A dónde se llega andando de `from` a `to`: sobre el suelo, sin salir del mapa, meterse en lo hondo del río ni trepar por lo muy
## empinado (se resbala de lado). Con `swims`, lo hondo no lo para y pasa por debajo del puente. Devuelve el suelo que tiene debajo,
## aunque flote.
static func walk(from: Vector3, to: Vector3, swims := false) -> Vector3:
	var area := GameData.BOUNDS
	to.x = clampf(to.x, area.position.x, area.end.x)
	to.z = clampf(to.z, area.position.y, area.end.y)
	if _barred(from, to, swims):
		# Por la orilla, en la dirección que se pueda.
		var along := Vector3(to.x, 0, from.z)
		if _barred(from, along, swims):
			along = Vector3(from.x, 0, to.z)
		if _barred(from, along, swims):
			return Vector3(from.x, _tread(from.x, from.z, from.y, swims), from.z)
		to = along
	var move := Vector2(to.x - from.x, to.z - from.z)
	var start := _tread(from.x, from.z, from.y, swims)
	if _tread(to.x, to.z, from.y, swims) - start > move.length() * CLIMB + 0.001:
		var up := Vector2(_tread(from.x + 1.0, from.z, from.y, swims) - _tread(from.x - 1.0, from.z, from.y, swims),
				_tread(from.x, from.z + 1.0, from.y, swims) - _tread(from.x, from.z - 1.0, from.y, swims)).normalized()
		move -= up * maxf(move.dot(up), 0.0)
		to = Vector3(from.x + move.x, 0, from.z + move.y)
		if _tread(to.x, to.z, from.y, swims) - start > move.length() * CLIMB + 0.001:
			to = from
	return Vector3(to.x, _tread(to.x, to.z, from.y, swims), to.z)


## Altura a la que se pisa; quien nada puede ir por debajo del puente.
static func _tread(x: float, z: float, y: float, swims: bool) -> float:
	return floor_at(Vector3(x, y, z)) if swims else height(x, z)


## Si el agua no le deja dar ese paso: a quien anda, por honda; a quien nada, por la cascada.
static func _barred(from: Vector3, to: Vector3, swims: bool) -> bool:
	if not swims:
		return _too_deep(from, to)
	var here := Water.level(from)
	return here > -INF and Water.level(Vector3(to.x, from.y, to.z)) > here + FALLS


## Si ese paso lleva a donde cubre demasiado. De lo hondo siempre se puede salir.
static func _too_deep(from: Vector3, to: Vector3) -> bool:
	var deep := Water.depth(Vector3(to.x, height(to.x, to.z), to.z))
	return deep > River.WADE and deep >= Water.depth(Vector3(from.x, height(from.x, from.z), from.z))


## A qué distancia da en el suelo algo que va recto desde `from` hacia `way` (`far` si no da). Por debajo del puente pasa.
static func hit(from: Vector3, way: Vector3, far: float, above := 0.0) -> float:
	var step := 0.5
	var gap := from.y - floor_at(from) - above
	if gap <= 0.0:
		return 0.0
	var gone := 0.0
	while gone < far:
		var next := minf(gone + step, far)
		var p := from + way * next
		var left := p.y - floor_at(p) - above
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
		_maps = {"heights": ImageTexture.create_from_image(Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RF, _heights.to_byte_array())), "zones": ImageTexture.create_from_image(_zones), "shares": ImageTexture.create_from_image(_shares),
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
	swamp = _build_water()
	dress(swamp)
	add_child(River.new())
	ground.set_shader_parameter("colors", load("res://assets/textures/suelo/suelo_color.webp"))
	ground.set_shader_parameter("reliefs", load("res://assets/textures/suelo/suelo_relieve.webp"))
	ground.set_shader_parameter("cobble", load("res://assets/textures/ciudad/adoquin_color.webp"))
	ground.set_shader_parameter("cobble_relief", load("res://assets/textures/ciudad/adoquin_relieve.webp"))
	ground.set_shader_parameter("flags", load("res://assets/textures/ciudad/losas_color.webp"))
	ground.set_shader_parameter("flags_relief", load("res://assets/textures/ciudad/losas_relieve.webp"))
	var fine := _grid(1)
	var coarse := _grid(COARSE)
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
			for near: bool in [true, false]:
				var piece := MeshInstance3D.new()
				piece.mesh = fine if near else coarse
				piece.material_override = ground
				piece.position = Vector3(ORIGIN.x + ci * wide, 0, ORIGIN.y + cj * wide)
				# La altura la pone el shader: hay que decirle a Godot cuánto ocupa.
				piece.custom_aabb = AABB(Vector3(0, low - 3.0, 0), Vector3(wide, top - low + 6.0, wide))
				piece.layers = Lamps.PAINTED_LAYER
				piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				piece.visibility_range_begin = 0.0 if near else FINE
				piece.visibility_range_end = FINE if near else HORIZON
				add_child(piece)


## Rejilla plana que comparten todos los pedazos, con un punto cada `skip` casillas. Alrededor lleva un faldón que baja (en VERTEX.y, lo
## que baja), para que no se vea una rendija entre la fina y la gruesa.
func _grid(skip: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var list := PackedInt32Array()
	var side := CHUNK / skip
	var n := side + 3
	for j in n:
		for i in n:
			var edge := i == 0 or j == 0 or i == n - 1 or j == n - 1
			points.append(Vector3(clampi(i - 1, 0, side) * skip * CELL, -2.0 * skip if edge else 0.0, clampi(j - 1, 0, side) * skip * CELL))
			normals.append(Vector3.UP)
	for j in n - 1:
		for i in n - 1:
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
	var from := BORDER - 60.0
	var to := END + 100.0
	var middle := from_arm(2, 0.0, (from + to) * 0.5)
	var plane := PlaneMesh.new()
	plane.size = Vector2(to - from, 760.0)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(middle.x, WATER, middle.y)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/agua.gdshader")
	node.material_override = material
	add_child(node)
	return material

