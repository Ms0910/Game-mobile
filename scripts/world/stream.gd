class_name Stream
extends Node3D
## El arroyo del final del Bosque Viejo: nace en la pared de roca, pasa bajo el puente del camino y acaba en una laguna junto a
## la ciénaga. El cauce lo excava Terrain al cargar el mapa; el tablero del puente cuenta como suelo (Terrain.height).

## Por dónde pasa (x y z), a qué altura va el agua y medio ancho.
const COURSE := [
	[Vector2(17.0, -580.0), 7.9, 1.8], [Vector2(9.0, -579.5), 6.8, 1.7], [Vector2(0.0, -577.0), 4.3, 1.8], [Vector2(-7.0, -570.5), 2.7, 2.5],
	[Vector2(-13.2, -562.4), 1.95, 3.1], [Vector2(-19.0, -554.8), 1.5, 2.9], [Vector2(-27.0, -550.5), 0.85, 3.0], [Vector2(-36.0, -553.5), 0.6, 8.0],
]
const DEPTH := 0.7
## Lo empinada que es la orilla.
const BANK := 0.8
## El puente: el centro, a qué altura se asienta, su tamaño (el camino pide más ancho que el modelo) y hacia dónde baja.
const BRIDGE := Vector2(-13.2, -562.4)
const BASE := 1.3
const SCALE := Vector3(1.8, 1.25, 1.25)
const DOWN := Vector2(-0.8, -0.6)
## Altura del tablero en el modelo, cada metro, de la punta alta a la baja; medio largo, y medio ancho entre los pretiles (ya a
## su tamaño).
const DECK := [3.21, 3.20, 3.19, 3.17, 3.15, 3.10, 2.96, 2.71, 2.42, 2.18, 1.89, 1.55, 1.18]
const HALF := 6.0
const LANE := 1.75

static var _line := PackedVector2Array()
static var _area := Rect2()


static func _ready_line() -> void:
	for one: Array in COURSE:
		_line.append(one[0])
	_area = Rect2(_line[0], Vector2.ZERO)
	for p in _line:
		_area = _area.expand(p)
	_area = _area.grow(16.0)


## Lo que hay hasta la orilla (m; dentro del agua, negativo) y a qué altura va el agua ahí. Lejos, [INF, 0].
static func at(x: float, z: float) -> Vector2:
	if _line.is_empty():
		_ready_line()
	var p := Vector2(x, z)
	var best := Vector2(INF, 0.0)
	if not _area.has_point(p):
		return best
	for i in _line.size() - 1:
		var a := _line[i]
		var way := _line[i + 1] - a
		var t := clampf((p - a).dot(way) / way.length_squared(), 0.0, 1.0)
		var gap := p.distance_to(a + way * t) - lerpf(COURSE[i][2], COURSE[i + 1][2], t)
		if gap < best.x:
			best = Vector2(gap, lerpf(COURSE[i][1], COURSE[i + 1][1], t))
	return best


static func wet(x: float, z: float) -> bool:
	var here := at(x, z)
	return here.x < 0.6 and Terrain.height(x, z) < here.y - 0.05


## Altura del tablero del puente en ese punto; fuera de él, -INF.
static func deck(x: float, z: float) -> float:
	var p := Vector2(x, z) - BRIDGE
	if absf(p.x) > 10.0 or absf(p.y) > 10.0 or absf(p.dot(DOWN.orthogonal())) > LANE:
		return -INF
	return _deck_at(p.dot(DOWN))


static func _deck_at(along: float) -> float:
	var t := along / SCALE.z + HALF
	if t < -0.3 or t > DECK.size() - 0.7:
		return -INF
	t = clampf(t, 0.0, DECK.size() - 1.001)
	return BASE + lerpf(DECK[int(t)], DECK[int(t) + 1], fposmod(t, 1.0)) * SCALE.y


## Excava el cauce en el relieve y le pone grava.
static func carve(heights: PackedFloat32Array, zones: Image) -> void:
	if _line.is_empty():
		_ready_line()
	var from := Vector2i(((_area.position - Terrain.ORIGIN) / Terrain.CELL).floor())
	var to := Vector2i(((_area.end - Terrain.ORIGIN) / Terrain.CELL).ceil())
	for j in range(from.y, to.y + 1):
		for i in range(from.x, to.x + 1):
			var p := Terrain.ORIGIN + Vector2(i, j) * Terrain.CELL
			var here := at(p.x, p.y)
			if here.x == INF:
				continue
			var k := j * Terrain.SIZE.x + i
			var h := heights[k]
			if here.x < 0.0:
				h = here.y - DEPTH * smoothstep(0.0, 1.3, -here.x) - 0.1
			else:
				h = minf(h, here.y + 0.05 + here.x * BANK)
				# Donde el terreno queda más bajo que el agua, un ribazo que la sujeta.
				h = maxf(h, here.y + 0.12 - maxf(here.x - 2.5, 0.0) * 0.6)
			# El camino llega al puente a la altura del tablero, y por debajo no asoma.
			var q := p - BRIDGE
			var along := q.dot(DOWN)
			var aside := absf(q.dot(DOWN.orthogonal()))
			var end := (HALF + 0.3) * SCALE.z
			if absf(along) <= end + 0.5 and aside < LANE + 2.4:
				h = minf(h, _deck_at(clampf(along, -end + 0.05, end - 0.05)) - lerpf(0.25, 0.04, smoothstep(end - 2.5, end - 0.5, absf(along))))
			if absf(along) > end - 1.5 and aside < LANE + 3.5 and absf(along) < end + 6.0:
				var lip := _deck_at(signf(along) * (end - 0.05)) - 0.04
				h = lerpf(lip, h, smoothstep(end + 2.0, end + 6.0, absf(along)) if aside < LANE + 1.5 else 0.6)
			heights[k] = h
			if here.x < 0.8:
				var tone := zones.get_pixel(i, j)
				tone.r = maxf(tone.r, 0.85)
				zones.set_pixel(i, j, tone)


## El agua y el puente.
func _ready() -> void:
	if _line.is_empty():
		_ready_line()
	_build_water()
	_build_bridge()


func _build_water() -> void:
	var curve := Curve2D.new()
	for i in _line.size():
		var way := (_line[mini(i + 1, _line.size() - 1)] - _line[maxi(i - 1, 0)]) / 6.0
		curve.add_point(_line[i], -way, way)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(curve.get_baked_length() / 1.0)
	const ACROSS := 4
	for i in steps + 1:
		var gone := curve.get_baked_length() * i / steps
		var p := curve.sample_baked(gone)
		var way := (curve.sample_baked(gone + 0.3) - curve.sample_baked(gone - 0.3)).normalized()
		var here := at(p.x, p.y)
		# Se mete un poco en la orilla, y el shader la deshace donde no hay fondo.
		var half := 1.2 - here.x
		for s in ACROSS + 1:
			var spot := p + way.orthogonal() * half * (s * 2.0 / ACROSS - 1.0)
			tool.set_normal(Vector3.UP)
			# Lo que lleva corrido, para que las ondas bajen con la corriente, y lo deprisa que va.
			tool.set_uv(Vector2(gone, (s * 2.0 / ACROSS - 1.0) * half))
			tool.add_vertex(Vector3(spot.x, here.y, spot.y))
	for i in steps:
		for s in ACROSS:
			var q := i * (ACROSS + 1) + s
			for o in [q, q + 1, q + ACROSS + 1, q + 1, q + ACROSS + 2, q + ACROSS + 1]:
				tool.add_index(o)
	var pond := PlaneMesh.new()
	pond.size = Vector2.ONE * (float(COURSE[-1][2]) + 1.5) * 2.0
	for one: Array in [[tool.commit(), Vector3.ZERO], [pond, Vector3(_line[-1].x, COURSE[-1][1], _line[-1].y)]]:
		var node := MeshInstance3D.new()
		node.mesh = one[0]
		node.position = one[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var look := ShaderMaterial.new()
		look.shader = load("res://assets/shaders/arroyo.gdshader")
		look.set_shader_parameter("still", 1.0 if one[0] == pond else 0.0)
		Terrain.dress(look)
		node.material_override = look
		add_child(node)


func _build_bridge() -> void:
	var bridge := Node3D.new()
	bridge.position = Vector3(BRIDGE.x, BASE, BRIDGE.y)
	bridge.rotation.y = atan2(DOWN.x, DOWN.y)
	add_child(bridge)
	var stone := MeshInstance3D.new()
	stone.mesh = load("res://assets/models/entorno/puente.res")
	stone.scale = SCALE
	bridge.add_child(stone)
	# Los pretiles: frenan a los lados y tapan el paso por debajo.
	var body := StaticBody3D.new()
	for side: float in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		var wall := BoxShape3D.new()
		wall.size = Vector3(0.6, 7.0, HALF * 2.0 * SCALE.z + 0.6)
		shape.shape = wall
		shape.position = Vector3(side * (LANE + 0.3), 2.5, 0)
		body.add_child(shape)
	bridge.add_child(body)
