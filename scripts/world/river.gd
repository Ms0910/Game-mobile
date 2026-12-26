class_name River
extends Node3D
## El agua que no es de la ciénaga: el río que cruza el Bosque Viejo de montaña a montaña, con su cascada y su lago, y la laguna
## del claro. El río es demasiado hondo para vadearlo: se pasa por el puente o, quien sabe, nadando (BodyMotion). El cauce lo excava art/mapa/crear_mapa.gd, que
## guarda en assets/mapa/rio.res lo que hay de cada punto a la orilla y a qué altura va el agua; el tablero del puente cuenta
## como suelo (Terrain.height). Si cambias algo de aquí, vuelve a hacer el mapa.

## Cada agua: por dónde pasa (x y z), a qué altura va y medio ancho. «runs»: si corre.
const WATERS := [
	{"runs": true, "course": [
		[Vector2(356.0, -806.0), 25.0, 3.5], [Vector2(330.0, -812.0), 22.0, 4.5], [Vector2(319.0, -816.0), 20.5, 5.0], [Vector2(309.0, -820.0), 8.6, 7.5],
		[Vector2(290.0, -829.0), 7.8, 12.0], [Vector2(256.0, -852.0), 7.4, 9.0], [Vector2(205.0, -872.0), 6.9, 8.0], [Vector2(150.0, -884.0), 6.4, 9.0],
		[Vector2(93.0, -873.0), 5.9, 11.5], [Vector2(58.0, -845.0), 5.6, 13.0], [Vector2(23.0, -817.0), 5.4, 11.5], [Vector2(-34.0, -800.0), 5.2, 9.0],
		[Vector2(-100.0, -810.0), 5.0, 9.5], [Vector2(-160.0, -834.0), 4.9, 12.0], [Vector2(-215.0, -842.0), 4.8, 24.0], [Vector2(-262.0, -836.0), 4.8, 40.0],
		[Vector2(-300.0, -830.0), 4.8, 34.0], [Vector2(-330.0, -826.0), 4.8, 22.0], [Vector2(-356.0, -822.0), 4.8, 12.0],
		[Vector2(-384.0, -820.0), 4.8, 9.0]]},
	{"runs": false, "course": [[Vector2(47.0, -262.0), 1.2, 21.0], [Vector2(65.0, -250.0), 1.2, 17.0]]},
]
## Lo hondo que es, lo que tarda en serlo desde la orilla, y hasta qué hondura se puede andar.
const DEPTH := 2.2
const SHELF := 5.5
const WADE := 1.05
## El puente: dos veces el modelo, espalda con espalda. El centro, a qué altura se asienta, su tamaño (el camino pide más ancho que
## el modelo) y lo que se tuerce el camino al pasar (metros de x por cada metro de z).
const BRIDGE := Vector2(58.0, -845.0)
const LEAN := 0.8
const BASE := 4.5
const SCALE := Vector3(2.3, 1.5, 1.5)
## Altura del tablero en el modelo, cada metro, de la punta alta (el centro) a la baja; medio largo del modelo, y medio ancho entre
## los pretiles (ya a su tamaño).
const DECK := [3.21, 3.20, 3.19, 3.17, 3.15, 3.10, 2.96, 2.71, 2.42, 2.18, 1.89, 1.55, 1.18]
const MODEL := 6.37
const LANE := 2.2
## Medio largo del puente entero.
const HALF := MODEL * 2.0 * 1.5
## Lo que baja la piedra de los pretiles, lo que llega hasta el fondo (el pilar del centro y los dos arranques, de cuándo a cuándo a lo largo) y hasta
## qué altura. Entre medias están los dos arcos, y por ahí se pasa nadando.
const PARAPET := 6.4
const PIERS := [[-5.3, 5.3, 8.0], [12.0, 19.0, 6.1], [-19.0, -12.0, 6.1]]

## Lo que hay a la orilla y la altura del agua, dos números por cada altura del relieve.
static var _near := PackedFloat32Array()


## Hacia dónde va el camino en el puente.
static func along() -> Vector2:
	return Vector2(LEAN, 1.0).normalized()


## Lo que hay hasta la orilla (m; dentro del agua, negativo; 60 si está lejos) y a qué altura va el agua ahí.
static func at(x: float, z: float) -> Vector2:
	if _near.is_empty():
		_near = (load("res://assets/mapa/rio.res") as Image).get_data().to_float32_array()
	var u := clampf((x - Terrain.ORIGIN.x) / Terrain.CELL, 0.0, Terrain.SIZE.x - 1.001)
	var v := clampf((z - Terrain.ORIGIN.y) / Terrain.CELL, 0.0, Terrain.SIZE.y - 1.001)
	var k := (int(v) * Terrain.SIZE.x + int(u)) * 2
	if _near[k] >= 60.0:
		return Vector2(60.0, 0.0)
	var a := u - int(u)
	var b := v - int(v)
	var down := k + Terrain.SIZE.x * 2
	return Vector2(lerpf(lerpf(_near[k], _near[k + 2], a), lerpf(_near[down], _near[down + 2], a), b), _near[k + 1])


## Cuánta agua hay ahí (m). Encima del puente, ninguna.
static func depth(x: float, z: float) -> float:
	var here := at(x, z)
	return maxf(here.y - Terrain.height(x, z), 0.0) if here.x < 1.0 else 0.0


static func wet(x: float, z: float) -> bool:
	return depth(x, z) > 0.05


## Si está en el puente o pegado a él: ahí no crece nada.
static func by_bridge(x: float, z: float) -> bool:
	var p := Vector2(x, z) - BRIDGE
	return absf(p.dot(along())) < HALF + 1.0 and absf(p.dot(along().orthogonal())) < LANE + 2.2


## Altura del tablero del puente en ese punto; fuera de él, -INF.
static func deck(x: float, z: float) -> float:
	var p := Vector2(x, z) - BRIDGE
	if absf(p.x) > 25.0 or absf(p.y) > 25.0 or absf(p.dot(along().orthogonal())) > LANE:
		return -INF
	return deck_at(p.dot(along()))


static func deck_at(gone: float) -> float:
	var t := absf(gone) / SCALE.z - MODEL + 6.0
	if t > DECK.size() - 0.7:
		return -INF
	t = clampf(t, 0.0, DECK.size() - 1.001)
	return BASE + lerpf(DECK[int(t)], DECK[int(t) + 1], fposmod(t, 1.0)) * SCALE.y


## El cauce, suavizado: por cada metro y pico, dónde está, a qué altura y medio ancho.
static func course(water: int) -> Array:
	var list: Array = WATERS[water]["course"]
	var curve := Curve3D.new()
	for i in list.size():
		var before: Vector2 = list[maxi(i - 1, 0)][0]
		var after: Vector2 = list[mini(i + 1, list.size() - 1)][0]
		var way := (after - before) / 6.0
		var p: Vector2 = list[i][0]
		curve.add_point(Vector3(p.x, 0, p.y), Vector3(-way.x, 0, -way.y), Vector3(way.x, 0, way.y))
	var out := []
	for i in list.size() - 1:
		var steps := ceili((list[i][0] as Vector2).distance_to(list[i + 1][0]) / 1.5)
		for s in steps + int(i == list.size() - 2):
			var t := float(s) / steps
			var p := curve.sample(i, t)
			out.append([Vector2(p.x, p.z), lerpf(list[i][1], list[i + 1][1], t), lerpf(list[i][2], list[i + 1][2], t)])
	return out


func _ready() -> void:
	for i in WATERS.size():
		_build_water(course(i), WATERS[i]["runs"])
	_build_bridge()


## Una cinta que sigue el cauce y se mete un poco en la orilla: el shader la deshace donde no hay fondo.
func _build_water(line: Array, runs: bool) -> void:
	const ACROSS := 8
	const PIECE := 40
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/rio.gdshader")
	look.set_shader_parameter("still", 0.0 if runs else 1.0)
	Terrain.dress(look)
	# Alargada por las dos puntas, que son redondas.
	for end: int in [0, -1]:
		var tip: Array = line[end]
		var out: Vector2 = ((tip[0] as Vector2) - (line[1 if end == 0 else -2][0] as Vector2)).normalized()
		for i in 6:
			var part := (i + 1) / 6.0
			var more := [tip[0] + out * (tip[2] + 1.5) * part, tip[1], tip[2]]
			if end == 0:
				line.insert(0, more)
			else:
				line.append(more)
	var gone := PackedFloat32Array([0.0])
	for i in range(1, line.size()):
		gone.append(gone[i - 1] + (line[i][0] as Vector2).distance_to(line[i - 1][0]))
	for first in range(0, line.size() - 1, PIECE):
		var last := mini(first + PIECE, line.size() - 1)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(first, last + 1):
			var side := ((line[mini(i + 1, line.size() - 1)][0] as Vector2) - (line[maxi(i - 1, 0)][0] as Vector2)).normalized().orthogonal()
			for s in ACROSS + 1:
				var off := (s * 2.0 / ACROSS - 1.0) * (float(line[i][2]) + 1.5)
				var spot: Vector2 = line[i][0] + side * off
				tool.set_normal(Vector3.UP)
				# Lo que lleva corrido, para que las ondas bajen con la corriente, y lo que se aparta del centro.
				tool.set_uv(Vector2(gone[i], off))
				tool.add_vertex(Vector3(spot.x, line[i][1], spot.y))
		for i in last - first:
			for s in ACROSS:
				var q := i * (ACROSS + 1) + s
				for o in [q, q + 1, q + ACROSS + 1, q + 1, q + ACROSS + 2, q + ACROSS + 1]:
					tool.add_index(o)
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = Terrain.FAR
		add_child(node)


func _build_bridge() -> void:
	var bridge := Node3D.new()
	bridge.position = Vector3(BRIDGE.x, BASE, BRIDGE.y)
	bridge.rotation.y = atan2(along().x, along().y)
	add_child(bridge)
	for side: float in [-1.0, 1.0]:
		var stone := MeshInstance3D.new()
		stone.mesh = load("res://assets/models/entorno/puente.res")
		stone.scale = SCALE
		stone.rotation.y = 0.0 if side > 0.0 else PI
		stone.position.z = side * MODEL * SCALE.z
		bridge.add_child(stone)
	# Los pretiles frenan a los lados, y los pilares, a quien pasa por debajo.
	var body := StaticBody3D.new()
	for side: float in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		var wall := BoxShape3D.new()
		var top := BASE + 7.0
		wall.size = Vector3(0.6, top - PARAPET, HALF * 2.0 + 0.6)
		shape.shape = wall
		shape.position = Vector3(side * (LANE + 0.3), (top + PARAPET) * 0.5 - BASE, 0)
		body.add_child(shape)
	for pier: Array in PIERS:
		var shape := CollisionShape3D.new()
		var stone := BoxShape3D.new()
		var bottom := BASE - 3.0
		stone.size = Vector3(LANE * 2.0 + 0.6, float(pier[2]) - bottom, float(pier[1]) - float(pier[0]))
		shape.shape = stone
		shape.position = Vector3(0, (float(pier[2]) + bottom) * 0.5 - BASE, (float(pier[0]) + float(pier[1])) * 0.5)
		body.add_child(shape)
	bridge.add_child(body)
