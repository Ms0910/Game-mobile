extends RefCounted
## Marca del micelio: raíces que crecen por la piel desde la mano izquierda, suben por el brazo y
## vuelven a salir por el cuello hasta la mejilla y la sien. Se hacen crecer sobre la superficie en
## 3D y se pintan en una textura con las UV del cuerpo, así que no se cortan en las costuras.
## r = trazo (borde suave, 1 en el centro), g = cuándo aparece al crecer (0 la mano, 1 la sien).

const SIZE := 2048
const CELL := 0.008
const STEP := 0.004
## Los cortes de rayos se hacen en grande: Godot descarta los de triángulos y tramos diminutos.
const BIG := 100.0

var _mesh := TriangleMesh.new()
var _segments := []
var _grid := {}
var _guide := []
## Donde no entra: [centro, radio] (ojos y boca).
var _avoid := []
## Cuánto serpentean y cuánto tira de ellas la guía.
var _wander := 0.30
var _follow := 0.10
var _rng := RandomNumberGenerator.new()


func _init(geo: Dictionary, joints: Dictionary, eye: Vector3) -> void:
	_rng.seed = 7
	var soup := PackedVector3Array()
	for i in geo["t"]:
		soup.append(geo["p"][i] * BIG)
	_mesh.create_from_faces(soup)
	var hand: Vector3 = joints["LeftHand"]
	var knuckles: Vector3 = joints["LeftHandMiddle1"]
	var elbow: Vector3 = joints["LeftForeArm"]
	var shoulder: Vector3 = joints["LeftArm"]
	var mouth := Vector3(0, eye.y - 0.068, eye.z)
	_avoid = [[eye, 0.021], [Vector3(-eye.x, eye.y, eye.z), 0.021], [mouth, 0.034]]
	# Brazo: salen del dorso de la mano y siguen hacia el hombro.
	_guide = [knuckles, hand, elbow, shoulder, shoulder + Vector3(0, 0.12, 0)]
	_wander = 0.42
	_follow = 0.075
	for k in 5:
		_seed(hand.lerp(knuckles, 0.4), (elbow - hand).normalized(), k / 5.0 * TAU, 0.0012 if k % 2 == 0 else 0.0008, 0.52, 0.0, 0.6)
	# Cuello: salen de debajo de la túnica, por la izquierda, hacia la mandíbula, la mejilla y la sien.
	# Por debajo de las vendas siguen hasta el hombro.
	_wander = 0.30
	_follow = 0.15
	for k in 5:
		_seed(elbow.lerp(hand, 0.30), (elbow - hand).normalized(), (k + 0.3) / 5.0 * TAU, 0.0013 if k % 2 == 0 else 0.0009, 0.40, 0.25, 0.65)
	_follow = 0.14
	var neck: Vector3 = joints["Neck"]
	_guide = [neck + Vector3(0.05, -0.03, 0.04), Vector3(0.062, eye.y - 0.085, eye.z - 0.075), Vector3(0.062, eye.y - 0.02, eye.z - 0.045), Vector3(0.052, eye.y + 0.07, eye.z - 0.03)]
	for k in 6:
		_seed(neck + Vector3(0, 0.0, 0.03), Vector3.UP, 0.75 + k * 0.24, 0.0012 if k % 2 == 0 else 0.0008, 0.20 + 0.02 * (k % 3), 0.55, 1.0)
	for s in _segments.size():
		var seg: Array = _segments[s]
		var a := Vector3i((seg[0].min(seg[1]) - Vector3.ONE * 0.0026) / CELL)
		var b := Vector3i((seg[0].max(seg[1]) + Vector3.ONE * 0.0026) / CELL)
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				for z in range(a.z, b.z + 1):
					var key := Vector3i(x, y, z)
					if not _grid.has(key):
						_grid[key] = []
					_grid[key].append(s)


func _hit(from: Vector3, to: Vector3) -> Dictionary:
	var hit := _mesh.intersect_segment(from * BIG, to * BIG)
	if not hit.is_empty():
		hit["position"] /= BIG
	return hit


## Empieza una raíz alrededor de `at`: con el eje hacia arriba, el ángulo 0 es delante y PI/2 la
## izquierda del personaje.
func _seed(at: Vector3, axis: Vector3, turn: float, width: float, length: float, from: float, to: float) -> void:
	var ahead := (Vector3.BACK - axis * axis.dot(Vector3.BACK)).normalized()
	var out := ahead * cos(turn) + axis.cross(ahead) * sin(turn)
	var hit := _hit(at + out * 0.15, at)
	if not hit.is_empty():
		_grow(hit["position"], hit["normal"], axis, width, length, 0.0, length, from, to, 0)


## Hacia dónde tira la raíz en p: a lo largo de la guía (los puntos por los que tiene que pasar).
func _pull(p: Vector3) -> Vector3:
	var best := INF
	var dir := Vector3.UP
	for i in _guide.size() - 1:
		var ab: Vector3 = _guide[i + 1] - _guide[i]
		var k := clampf((p - _guide[i]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(_guide[i] + ab * k)
		if d < best:
			best = d
			dir = ab.normalized()
	return dir


## Una raíz: avanza pegada a la piel, tuerce a su aire sin perder el rumbo y echa ramas más finas.
func _grow(p: Vector3, n: Vector3, heading: Vector3, width: float, left: float, done: float, whole: float, from: float, to: float, depth: int) -> void:
	var sway := _rng.randf_range(-1.0, 1.0)
	var total := left
	while left > 0.0:
		sway = clampf(sway + _rng.randf_range(-0.7, 0.7), -1.0, 1.0)
		var flat := (heading - n * heading.dot(n)).normalized()
		var pull := _pull(p)
		pull = (pull - n * pull.dot(n)).normalized()
		flat = (flat + pull * _follow).normalized().rotated(n, sway * _wander)
		for zone in _avoid:
			var away: Vector3 = p - zone[0]
			if away.length() < float(zone[1]):
				return
		var ahead := p + flat * STEP
		var hit := _hit(ahead + n * 0.006, ahead - n * 0.010)
		if hit.is_empty():
			return
		var next: Vector3 = hit["position"]
		var thin := width * lerpf(0.30, 1.0, left / total)
		_segments.append([p, next, thin, lerpf(from, to, clampf(done / whole, 0.0, 1.0))])
		n = (n + (hit["normal"] as Vector3)).normalized()
		heading = flat
		p = next
		left -= STEP
		done += STEP
		if depth < 3 and _rng.randf() < 0.085:
			var fork := (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(0.5, 1.0)
			_grow(p, n, heading.rotated(n, fork), width * _rng.randf_range(0.45, 0.75), minf(left, _rng.randf_range(0.025, 0.10)), done, whole, from, to, depth + 1)


func paint(geo: Dictionary) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(SIZE * SIZE * 2)
	var tris: PackedInt32Array = geo["t"]
	var p: PackedVector3Array = geo["p"]
	var uv: PackedVector2Array = geo["uv"]
	for t in range(0, tris.size(), 3):
		var a := tris[t]
		var b := tris[t + 1]
		var c := tris[t + 2]
		# Solo las caras que tienen alguna raíz cerca.
		var low := Vector3i(p[a].min(p[b]).min(p[c]) / CELL)
		var high := Vector3i(p[a].max(p[b]).max(p[c]) / CELL)
		var near := false
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					near = near or _grid.has(Vector3i(x, y, z))
		if not near:
			continue
		var ua := uv[a] * SIZE
		var ub := uv[b] * SIZE
		var uc := uv[c] * SIZE
		var area := (ub - ua).cross(uc - ua)
		if absf(area) < 1e-6:
			continue
		var from := ua.min(ub).min(uc) - Vector2.ONE * 1.5
		var to := ua.max(ub).max(uc) + Vector2.ONE * 1.5
		for y in range(maxi(0, int(from.y)), mini(SIZE - 1, int(to.y)) + 1):
			for x in range(maxi(0, int(from.x)), mini(SIZE - 1, int(to.x)) + 1):
				var q := Vector2(x + 0.5, y + 0.5)
				var v := (q - ua).cross(uc - ua) / area
				var w := (ub - ua).cross(q - ua) / area
				# Un poco por fuera de la cara, para que no haya cortes en las costuras.
				if v < -0.12 or w < -0.12 or v + w > 1.12:
					continue
				var at := p[a] + (p[b] - p[a]) * v + (p[c] - p[a]) * w
				var hit := _nearest(at)
				if hit.x <= 0.0:
					continue
				var i := (y * SIZE + x) * 2
				var level := int(hit.x * 255.0)
				if level > bytes[i]:
					bytes[i] = level
					bytes[i + 1] = int(hit.y * 255.0)
	_spread(bytes)
	return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RG8, bytes)


## Lleva el orden de crecimiento (g) a los píxeles vacíos de alrededor de cada raíz: si se quedaran
## a 0, al filtrar la textura los bordes saldrían antes que la raíz, a trozos. Lo lejano, a 255.
static func _spread(bytes: PackedByteArray) -> void:
	const BLOCKS := [2, 4, 8, 16, 32]
	var sums := []
	for size in BLOCKS:
		sums.append({})
	for i in SIZE * SIZE:
		if bytes[i * 2] == 0:
			continue
		for b in BLOCKS.size():
			var key := Vector2i(i % SIZE, i / SIZE) / int(BLOCKS[b])
			sums[b][key] = (sums[b].get(key, Vector2.ZERO) as Vector2) + Vector2(bytes[i * 2 + 1], 1.0)
	for i in SIZE * SIZE:
		if bytes[i * 2] != 0:
			continue
		bytes[i * 2 + 1] = 255
		var at := Vector2i(i % SIZE, i / SIZE)
		if not sums[-1].has(at / int(BLOCKS[-1])):
			continue
		for b in BLOCKS.size():
			var sum: Vector2 = sums[b].get(at / int(BLOCKS[b]), Vector2.ZERO)
			if sum.y > 0.0:
				bytes[i * 2 + 1] = int(sum.x / sum.y)
				break


func _nearest(at: Vector3) -> Vector2:
	var best := Vector2.ZERO
	for s in _grid.get(Vector3i(at / CELL), []):
		var seg: Array = _segments[s]
		var ab: Vector3 = seg[1] - seg[0]
		var k := clampf((at - seg[0]).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var d := at.distance_to(seg[0] + ab * k)
		var level := clampf(1.0 - d / (float(seg[2]) * 1.9), 0.0, 1.0)
		if level > best.x:
			best = Vector2(level, seg[3])
	return best
