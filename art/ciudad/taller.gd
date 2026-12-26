
extends RefCounted
## Con lo que se construyen los modelos de la ciudad y de los sitios con historia: junta cajas, paredes con huecos, tejados, arcos,
## torres y tubos en una sola malla, con una superficie por material. Las UV van en metros y las normales de las aristas, suavizadas.
##
## Solo se usa al construir (art/ciudad/crear_ciudad.gd); el juego carga las mallas ya hechas.

## Dónde se está construyendo: todo lo que se añade pasa por aquí.
var at := Transform3D.IDENTITY
## Tono con el que se pinta lo que se añade; el alfa es lo quemado que está (1: nada).
var paint := Color.WHITE
## Con lo que se choca: [centro, tamaño, giro].
var solids := []
## Lo que da luz: [dónde, cuánta].
var glows := []
var rng := RandomNumberGenerator.new()
## Lo que se agranda lo que se está haciendo: la textura no se estira con ello.
var grow := 1.0
var _heaps := {}


class Heap:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	## Segundas UV de las hojas: lo que se mueven y la luz que les llega.
	var uv2 := PackedVector2Array()


func _init(number := 1) -> void:
	rng.seed = number


## Construye algo en otro sitio y vuelve.
func inside(where: Transform3D, make: Callable) -> void:
	var before := at
	at = at * where
	make.call()
	at = before


static func turned(angle: float, x := 0.0, y := 0.0, z := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle), Vector3(x, y, z))


static func moved(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


func _point(heap: Heap, p: Vector3, n: Vector3, uv: Vector2) -> void:
	heap.points.append(at * p)
	heap.normals.append((at.basis * n).normalized())
	heap.uvs.append(uv * grow)
	heap.colors.append(paint)


func _heap(stuff: String) -> Heap:
	if not _heaps.has(stuff):
		_heaps[stuff] = Heap.new()
	return _heaps[stuff]


func glow(where: Vector3, power := 1.0) -> void:
	glows.append([at * where, power])


func solid(center: Vector3, size: Vector3, turn := 0.0) -> void:
	var there := at * Transform3D(Basis(Vector3.UP, turn), center)
	solids.append([there.origin, size * at.basis.get_scale(), there.basis.get_euler().y])


## Cuadrilátero a, b, c, d en el sentido de las agujas del reloj visto desde fuera, con sus UV.
func quad(stuff: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uvs: Array, normals := []) -> void:
	var heap := _heap(stuff)
	var from := heap.points.size()
	var n := (c - a).cross(b - a).normalized()
	if normals.is_empty():
		normals = [n, n, n, n]
	for i in 4:
		_point(heap, [a, b, c, d][i], normals[i], uvs[i])
	heap.index.append_array([from, from + 1, from + 2, from, from + 2, from + 3])


## Cara plana de cualquier forma (convexa), en el sentido de las agujas del reloj. La textura va por `right` y `down`.
func face(stuff: String, points: Array, right: Vector3, down: Vector3, shift := Vector2.ZERO) -> void:
	var heap := _heap(stuff)
	var from := heap.points.size()
	var n: Vector3 = ((points[2] as Vector3) - points[0]).cross((points[1] as Vector3) - points[0]).normalized()
	for p: Vector3 in points:
		_point(heap, p, n, Vector2(p.dot(right), p.dot(down)) + shift)
	for i in range(1, points.size() - 1):
		heap.index.append_array([from, from + i, from + i + 1])


## Caja con las aristas matadas. La veta (lo alto de la textura) va por el lado más largo, o por `grain` (0, 1 o 2: x, y, z).
func box(stuff: String, center: Vector3, size: Vector3, turn := Vector3.ZERO, bevel := 0.02, grain := -1) -> void:
	var before := at
	at = at * Transform3D(Basis.from_euler(turn), center)
	var h := size * 0.5
	bevel = minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.45)
	if grain < 0:
		grain = size.max_axis_index()
	var heap := _heap(stuff)
	var from := heap.points.size()
	var shift := Vector2(rng.randf(), rng.randf()) * 7.0
	# Seis caras algo metidas; cada punto lo comparten los biseles, y así la arista brilla redonda.
	var at_corner := {}
	for axis in 3:
		for way: float in [1.0, -1.0]:
			var a := (axis + 1) % 3
			var b := (axis + 2) % 3
			var n := Vector3.ZERO
			n[axis] = way
			var first := heap.points.size()
			for corner: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var p := Vector3.ZERO
				p[axis] = way * h[axis]
				p[a] = corner[0] * (h[a] - bevel)
				p[b] = corner[1] * (h[b] - bevel)
				# A lo largo de la veta, la v.
				var uv := Vector2(p[a], p[b])
				if grain == a:
					uv = Vector2(p[b], p[a])
				elif grain == axis and b != 1:
					uv = Vector2(p[b], p[a]) if a == 1 else uv
				if grain == 1 or (grain == axis and (a == 1 or b == 1)):
					uv.y = -uv.y
				_point(heap, p, n, uv + shift)
				var signs := Vector3i.ZERO
				signs[axis] = int(way)
				signs[a] = int(corner[0])
				signs[b] = int(corner[1])
				at_corner[[axis, signs]] = heap.points.size() - 1
			var order := [0, 2, 1, 0, 3, 2] if way > 0.0 else [0, 1, 2, 0, 2, 3]
			for o: int in order:
				heap.index.append(first + o)
	if bevel > 0.004:
		for axis in 3:
			var a := (axis + 1) % 3
			var b := (axis + 2) % 3
			for sa: int in [-1, 1]:
				for sb: int in [-1, 1]:
					var ids := []
					for along: int in [-1, 1]:
						var signs := Vector3i.ZERO
						signs[axis] = along
						signs[a] = sa
						signs[b] = sb
						ids.append(at_corner[[a, signs]])
						ids.append(at_corner[[b, signs]])
					# ids: cara a y cara b en una punta, y en la otra.
					var list := [ids[0], ids[2], ids[1], ids[1], ids[2], ids[3]] if sa * sb > 0 else [ids[0], ids[1], ids[2], ids[1], ids[3], ids[2]]
					for o: int in list:
						heap.index.append(o)
		for sx: int in [-1, 1]:
			for sy: int in [-1, 1]:
				for sz: int in [-1, 1]:
					var signs := Vector3i(sx, sy, sz)
					var ids := [at_corner[[0, signs]], at_corner[[1, signs]], at_corner[[2, signs]]]
					heap.index.append_array([ids[0], ids[2], ids[1]] if sx * sy * sz > 0 else [ids[0], ids[1], ids[2]])
	at = before


## Viga de un punto a otro.
func beam(stuff: String, from: Vector3, to: Vector3, wide: float, deep: float, facing := Vector3.BACK, bevel := 0.018) -> void:
	var way := (to - from).normalized()
	var side := way.cross(facing).normalized()
	if side.length() < 0.5:
		side = way.cross(Vector3.RIGHT).normalized()
	var before := at
	at = at * Transform3D(Basis(side, way, side.cross(way)), (from + to) * 0.5)
	box(stuff, Vector3.ZERO, Vector3(wide, from.distance_to(to), deep), Vector3.ZERO, bevel, 1)
	at = before


## Pared que mira a +Z, con el pie en y = 0 y centrada en x. `holes`: huecos (x del centro, y de abajo, ancho, alto), con las jambas de
## `reveal` metros hacia dentro hechas de `jamb`.
func wall(stuff: String, wide: float, high: float, holes: Array = [], reveal := 0.22, jamb := "") -> void:
	var xs := [-wide * 0.5, wide * 0.5]
	var ys := [0.0, high]
	for hole: Rect2 in holes:
		xs.append_array([hole.position.x - hole.size.x * 0.5, hole.position.x + hole.size.x * 0.5])
		ys.append_array([hole.position.y, hole.end.y])
	xs.sort()
	ys.sort()
	var shift := Vector2(rng.randf(), 0.0) * 9.0
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			if xs[i + 1] - xs[i] < 0.001 or ys[j + 1] - ys[j] < 0.001:
				continue
			var middle := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5)
			if holes.any(func(hole: Rect2) -> bool: return absf(middle.x - hole.position.x) < hole.size.x * 0.5 and middle.y > hole.position.y and middle.y < hole.end.y):
				continue
			face(stuff, [Vector3(xs[i], ys[j + 1], 0), Vector3(xs[i + 1], ys[j + 1], 0), Vector3(xs[i + 1], ys[j], 0), Vector3(xs[i], ys[j], 0)], Vector3.RIGHT, Vector3.DOWN, shift)
	for hole: Rect2 in holes:
		var l := hole.position.x - hole.size.x * 0.5
		var r := l + hole.size.x
		var b := hole.position.y
		var t := hole.end.y
		var look := jamb if jamb != "" else stuff
		var back := Vector3(0, 0, -reveal)
		for side: Array in [[Vector3(l, t, 0), Vector3(l, b, 0)], [Vector3(r, b, 0), Vector3(r, t, 0)], [Vector3(r, t, 0), Vector3(l, t, 0)], [Vector3(l, b, 0), Vector3(r, b, 0)]]:
			var p: Vector3 = side[0]
			var q: Vector3 = side[1]
			face(look, [p, p + back, q + back, q], Vector3.BACK, (q - p).normalized(), shift)


## Agua de un tejado: de la cumbrera (a, b) al alero (d, c), algo vencida, con su grueso y las tejas pequeñas hacia abajo.
func slope(stuff: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, thick := 0.14, sag := 0.10, under := "tablas") -> void:
	const ROWS := 7
	const COLS := 9
	var n := (c - a).cross(b - a).normalized()
	var down := (d - a).length()
	var shift := Vector2(rng.randf() * 5.0, 0.0)
	var heap := _heap(stuff)
	var from := heap.points.size()
	var spots := []
	for r in ROWS:
		var t := r / float(ROWS - 1)
		for k in COLS:
			var s := k / float(COLS - 1)
			var p := a.lerp(b, s).lerp(d.lerp(c, s), t)
			# La cumbrera se vence por el medio, y el alero levanta un poco.
			p -= n * sag * sin(s * PI) * (1.0 - 0.4 * t)
			p += n * sag * 0.9 * pow(t, 3.0)
			spots.append(p)
	for r in ROWS:
		for k in COLS:
			var p: Vector3 = spots[r * COLS + k]
			var right: Vector3 = spots[r * COLS + mini(k + 1, COLS - 1)] - spots[r * COLS + maxi(k - 1, 0)]
			var low: Vector3 = spots[mini(r + 1, ROWS - 1) * COLS + k] - spots[maxi(r - 1, 0) * COLS + k]
			var s := k / float(COLS - 1)
			var t := r / float(ROWS - 1)
			_point(heap, p + n * thick, low.cross(right).normalized(), Vector2((a.lerp(b, s).lerp(d.lerp(c, s), t) - a).dot((b - a).normalized()), t * down) + shift)
	for r in ROWS - 1:
		for k in COLS - 1:
			var i := from + r * COLS + k
			heap.index.append_array([i, i + 1, i + COLS, i + 1, i + COLS + 1, i + COLS])
	# Por debajo, tablas; y el canto del alero y de los lados.
	var last := (ROWS - 1) * COLS
	for r in ROWS - 1:
		for k in COLS - 1:
			var i := r * COLS + k
			var q := [spots[i + 1], spots[i], spots[i + COLS], spots[i + COLS + 1]]
			face(under, q, (b - a).normalized(), (d - a).normalized())
	for k in COLS - 1:
		var p: Vector3 = spots[last + k]
		var q: Vector3 = spots[last + k + 1]
		face(stuff, [p + n * thick, q + n * thick, q, p], (b - a).normalized(), -n, Vector2(0, 0.1))
	for r in ROWS - 1:
		var i := r * COLS
		var p: Vector3 = spots[i]
		var q: Vector3 = spots[i + COLS]
		face(under, [p + n * thick, q + n * thick, q, p], n, (d - a).normalized())
		p = spots[i + COLS - 1]
		q = spots[i + COLS * 2 - 1]
		face(under, [q + n * thick, p + n * thick, p, q], n, (d - a).normalized())


## Cuerpo de revolución: `profile`, los (radio, altura) de abajo arriba. `wrap`: metros de textura que dan la vuelta (0: los suyos).
func lathe(stuff: String, profile: Array, sides := 24, wrap := 0.0, hard := false, from_angle := 0.0, sweep := TAU) -> void:
	var heap := _heap(stuff)
	var gone := 0.0
	var widest := 0.0
	for p: Vector2 in profile:
		widest = maxf(widest, p.x)
	var around := wrap if wrap > 0.0 else widest * sweep
	var lines := []
	for i in profile.size():
		var p: Vector2 = profile[i]
		if i > 0:
			gone += p.distance_to(profile[i - 1])
		lines.append([p, gone])
	for i in lines.size() - 1:
		var p: Vector2 = lines[i][0]
		var q: Vector2 = lines[i + 1][0]
		var from := heap.points.size()
		for end in 2:
			var here: Vector2 = [p, q][end]
			var lean := (q - p).normalized()
			if not hard:
				# Media con el tramo de al lado, si no hace esquina.
				var other := i - 1 if end == 0 else i + 1
				if other >= 0 and other < lines.size() - 1:
					var next: Vector2 = ((lines[other + 1][0] as Vector2) - lines[other][0]).normalized()
					if next.dot(lean) > 0.6:
						lean = (lean + next).normalized()
			for s in sides + 1:
				var a := from_angle + sweep * s / sides
				_point(heap, Vector3(sin(a) * here.x, here.y, cos(a) * here.x), Vector3(sin(a) * lean.y, -lean.x, cos(a) * lean.y), Vector2(around * s / sides, -float(lines[i + end][1])))
		for s in sides:
			var a := from + s
			var b := a + sides + 1
			heap.index.append_array([a, b, a + 1, a + 1, b, b + 1])


func lathe_at(where: Vector3, stuff: String, profile: Array, sides := 24) -> void:
	inside(moved(where.x, where.y, where.z), func() -> void: lathe(stuff, profile, sides))


## Tubo por un camino, con el radio de cada punto. La veta va a lo largo.
func tube(stuff: String, path: Array, radii: Array, sides := 10, lumps := 0.0, tile := 0.0) -> void:
	var heap := _heap(stuff)
	var from := heap.points.size()
	var side := Vector3.ZERO
	var gone := rng.randf() * 5.0
	var turns := tile if tile > 0.0 else maxf(1.0, roundf(float(radii[0]) * TAU))
	for i in path.size():
		var before: Vector3 = path[maxi(i - 1, 0)]
		var after: Vector3 = path[mini(i + 1, path.size() - 1)]
		var way := (after - before).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.FORWARD if absf(way.y) > 0.7 else Vector3.UP)
		side = (side - way * side.dot(way)).normalized()
		var up := side.cross(way)
		if i > 0:
			gone += (path[i] as Vector3).distance_to(path[i - 1])
		var r := float(radii[mini(i, radii.size() - 1)])
		for s in sides + 1:
			var a := TAU * s / sides
			var out := side * cos(a) + up * sin(a)
			var bump := 1.0 + lumps * (sin(a * 3.0 + i * 0.7) * 0.5 + sin(a * 5.0 - i * 1.3) * 0.35)
			_point(heap, (path[i] as Vector3) + out * r * bump, out, Vector2(turns * s / sides, -gone))
	for i in path.size() - 1:
		for s in sides:
			var a := from + i * (sides + 1) + s
			var b := a + sides + 1
			heap.index.append_array([a, a + 1, b, a + 1, b + 1, b])


## Dovelas de un arco de medio punto (o algo apuntado), que mira a +Z: `radius`, por dentro.
func arch(stuff: String, center: Vector3, radius: float, thick: float, deep: float, stones := 11, pointed := 0.0) -> void:
	var dot := func(t: float, r: float) -> Vector3:
		var a := PI * (1.0 - t)
		return center + Vector3(cos(a) * r, sin(a) * r * (1.0 + pointed * sin(a)), 0)
	for i in stones:
		var a: Vector3 = dot.call((i + 0.03) / stones, radius)
		var b: Vector3 = dot.call((i + 0.97) / stones, radius)
		var c: Vector3 = dot.call((i + 0.97) / stones, radius + thick)
		var d: Vector3 = dot.call((i + 0.03) / stones, radius + thick)
		var z := Vector3(0, 0, deep * 0.5 + (0.05 if i == stones / 2 else rng.randf_range(0.0, 0.025)))
		var shift := Vector2(rng.randf(), rng.randf()) * 8.0
		var right := (b - a).normalized()
		var down := (a - d).normalized()
		face(stuff, [d + z, c + z, b + z, a + z], right, down, shift)
		face(stuff, [c - z, d - z, a - z, b - z], right, down, shift)
		face(stuff, [a + z, b + z, b - z, a - z], right, Vector3.FORWARD, shift)
		face(stuff, [d - z, c - z, c + z, d + z], right, Vector3.FORWARD, shift)
		face(stuff, [d - z, d + z, a + z, a - z], Vector3.BACK, down, shift)
		face(stuff, [c + z, c - z, b - z, b + z], Vector3.BACK, down, shift)


## Piedra suelta: una caja mellada.
func rubble(stuff: String, center: Vector3, size: float) -> void:
	box(stuff, center, Vector3(size * rng.randf_range(0.8, 1.6), size * rng.randf_range(0.6, 1.0), size * rng.randf_range(0.7, 1.2)),
		Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)), size * 0.14)


## Guarda la malla, con sus versiones de lejos, y lo que choca como dato suyo.
func save(path: String, looks: Dictionary, lods := true) -> void:
	var out := ImporterMesh.new()
	var count := 0
	for stuff: String in _heaps:
		var heap: Heap = _heaps[stuff]
		# Cada triángulo, mirando hacia donde dicen sus normales.
		for i in range(0, heap.index.size(), 3):
			var a := heap.index[i]
			var b := heap.index[i + 1]
			var c := heap.index[i + 2]
			if (heap.points[c] - heap.points[a]).cross(heap.points[b] - heap.points[a]).dot(heap.normals[a] + heap.normals[b] + heap.normals[c]) < 0.0:
				heap.index[i + 1] = c
				heap.index[i + 2] = b
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = heap.points
		arrays[Mesh.ARRAY_NORMAL] = heap.normals
		arrays[Mesh.ARRAY_TEX_UV] = heap.uvs
		arrays[Mesh.ARRAY_COLOR] = heap.colors
		arrays[Mesh.ARRAY_INDEX] = heap.index
		if heap.uv2.size() == heap.points.size():
			arrays[Mesh.ARRAY_TEX_UV2] = heap.uv2
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_tangents()
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, looks[stuff], stuff)
		count += heap.index.size() / 3
	if lods:
		out.generate_lods(30.0, 60.0, [])
	var mesh := out.get_mesh()
	mesh.set_meta("solids", solids)
	mesh.set_meta("glows", glows)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print("%-28s %7d triángulos  %d choques  %s" % [path.get_file(), count, solids.size(), "" if err == OK else error_string(err)])
