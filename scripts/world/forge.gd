class_name Forge
extends RefCounted
## Formas con las que se construyen las piezas de equipo (GearLook): cuerpos de revolución, tubos, hojas y placas.

const SHADER := "res://assets/shaders/equipo.gdshader"
## El de los modelos que traen sus texturas.
const MODEL_SHADER := "res://assets/shaders/equipo_modelo.gdshader"


## [forma, medidas…] → la malla ya hecha. Hacerlas tarda, y al cambiar un objeto se rehacen todas las piezas que se llevan. Son
## compartidas: no hay que cambiarlas.
static var _made := {}


static func _once(key: Array, make: Callable) -> ArrayMesh:
	if not _made.has(key):
		_made[key] = make.call()
	return _made[key]


## Material de equipo: `how`, los valores del shader (assets/shaders/equipo.gdshaderinc) por su nombre. `model`: con texturas.
static func material(how: Dictionary, model := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(MODEL_SHADER if model else SHADER)
	for key: String in how:
		m.set_shader_parameter(key, how[key])
	return m


static func node(mesh: Mesh, look: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = look
	piece.position = at
	piece.rotation = turn
	return piece


## Une una rejilla de puntos (filas de igual largo) con caras lisas. `loop`: la última columna se cose con la primera.
static func grid(rows: Array[PackedVector3Array], loop := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var wide := rows[0].size()
	for row in rows:
		for p in row:
			st.add_vertex(p)
	for r in rows.size() - 1:
		for c in wide if loop else wide - 1:
			var a := r * wide + c
			var b := r * wide + (c + 1) % wide
			for i: int in [a, b, a + wide, b, b + wide, a + wide]:
				st.add_index(i)
	st.generate_normals()
	return st.commit()


## Cuerpo de revolución alrededor de Y: `profile`, los (radio, altura) de abajo arriba.
static func lathe(profile: Array, sides := 28, squash := Vector2.ONE) -> ArrayMesh:
	return _once(["lathe", profile, sides, squash], _lathe.bind(profile, sides, squash))


static func _lathe(profile: Array, sides: int, squash: Vector2) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	for i in range(profile.size() - 1, -1, -1):
		var p: Vector2 = profile[i]
		var row := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			row.append(Vector3(sin(a) * p.x * squash.x, p.y, cos(a) * p.x * squash.y))
		rows.append(row)
	return grid(rows, true)


## Tubo por `path` con el radio de cada punto (o uno para todos).
static func tube(path: PackedVector3Array, radii: PackedFloat32Array, sides := 8, close := false) -> ArrayMesh:
	return _once(["tube", path, radii, sides, close], _tube.bind(path, radii, sides, close))


static func _tube(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, close: bool) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	var last := path.size() - 1
	var side := Vector3.ZERO
	for i in path.size() + (1 if close else 0):
		var k := i % path.size()
		var before := path[posmod(k - 1, path.size())] if close else path[maxi(k - 1, 0)]
		var after := path[(k + 1) % path.size()] if close else path[mini(k + 1, last)]
		var way := (after - before).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT)
		side = (side - way * side.dot(way)).normalized()
		var up := way.cross(side)
		var r := radii[mini(k, radii.size() - 1)]
		var row := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			row.append(path[k] + (side * cos(a) + up * sin(a)) * r)
		rows.append(row)
	return grid(rows, true)


## Curva suave por unos pocos puntos.
static func curve(points: Array, steps := 16) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := points.size() - 1
	for i in steps + 1:
		var t := float(i) / steps * last
		var k := mini(int(t), last - 1)
		var a: Vector3 = points[maxi(k - 1, 0)]
		var b: Vector3 = points[k]
		var c: Vector3 = points[k + 1]
		var d: Vector3 = points[mini(k + 2, last)]
		out.append(b.cubic_interpolate(c, a, d, t - k))
	return out


## Cuerno, pincho o rama: un tubo que se afina hasta la punta.
static func horn(points: Array, radius: float, sides := 8, tip := 0.0008, steps := 14) -> ArrayMesh:
	var radii := PackedFloat32Array()
	for i in steps + 1:
		radii.append(lerpf(radius, tip, pow(float(i) / steps, 1.3)))
	return tube(curve(points, steps), radii, sides)


## Hoja de espada: `outline`, filas de [altura, borde izquierdo, borde derecho] (m), de abajo arriba. `thick` es medio grueso
## en el centro y `flat` la parte plana de en medio (0 a 1): entre ella y el filo, el bisel, con la arista marcada.
static func blade(outline: Array, thick: float, flat := 0.42) -> ArrayMesh:
	return _once(["blade", outline, thick, flat], _blade.bind(outline, thick, flat))


static func _blade(outline: Array, thick: float, flat: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := func(line: Array) -> Array[Vector3]:
		var mid := (float(line[2]) - float(line[1])) * 0.5
		var half := (float(line[1]) + float(line[2])) * 0.5
		var t := thick * clampf(half / 0.02, 0.0, 1.0)
		return [Vector3(mid - half, line[0], 0), Vector3(mid - half * flat, line[0], t), Vector3(mid + half * flat, line[0], t), Vector3(mid + half, line[0], 0)]
	for side: float in [1.0, -1.0]:
		for strip in 3:
			st.set_smooth_group(strip + (3 if side < 0.0 else 0))
			for i in outline.size() - 1:
				var low: Array[Vector3] = row.call(outline[i])
				var high: Array[Vector3] = row.call(outline[i + 1])
				var quad: Array[Vector3] = [high[strip], high[strip + 1], low[strip], high[strip + 1], low[strip + 1], low[strip]]
				if side < 0.0:
					quad = [high[strip + 1], high[strip], low[strip + 1], high[strip], low[strip], low[strip + 1]]
				for v in quad:
					st.add_vertex(Vector3(v.x, v.y, v.z * side))
	st.generate_normals()
	return st.commit()


## Trozo de elipsoide de radios `half`, con el polo hacia +Y: de `from` a `to` de elevación y `span` a cada lado de +Z (rad).
static func plate(half: Vector3, from: float, to: float, span: float, lip := 0.0) -> ArrayMesh:
	return _once(["plate", half, from, to, span, lip], _plate.bind(half, from, to, span, lip))


static func _plate(half: Vector3, from: float, to: float, span: float, lip: float) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	for r in 9:
		var t := r / 8.0
		var up := lerpf(from, to, t)
		var row := PackedVector3Array()
		for c in 17:
			var u := c / 8.0 - 1.0
			# El borde de abajo hace pico.
			var drop := up - (1.0 - absf(u)) * lip * t
			var a := u * span
			row.append(Vector3(sin(a) * cos(drop) * half.x, sin(drop) * half.y, cos(a) * cos(drop) * half.z))
		rows.append(row)
	return grid(rows)


## Cristal tallado: prisma de seis caras con punta, a lo largo de +Y.
static func gem(radius: float, low: float, high: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 6:
		var a := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0)) * radius
		var b := Vector3(sin(TAU * (i + 1) / 6.0), 0, cos(TAU * (i + 1) / 6.0)) * radius
		for v: Vector3 in [Vector3(0, high, 0), b, a, a, b, Vector3(0, -low, 0)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Hoja de planta de `long` de largo, doblada por el nervio, con la raíz en el origen y hacia +Y.
static func leaf(long: float, wide: float) -> ArrayMesh:
	return _once(["leaf", long, wide], _leaf.bind(long, wide))


static func _leaf(long: float, wide: float) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	for r in 7:
		var t := r / 6.0
		var w := wide * sin(PI * pow(t, 0.75)) * 0.5
		var bend := long * 0.22 * t * t
		rows.append(PackedVector3Array([Vector3(w, long * t, bend + w * 0.35), Vector3(0, long * t, bend), Vector3(-w, long * t, bend + w * 0.35)]))
	return grid(rows)


## Lo que se va juntando en fuse.
class Heap:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var rest := PackedFloat32Array()
	var index := PackedInt32Array()


## Junta en una sola malla las piezas de `root` que comparten material, que se dibujan mucho más deprisa. Cada punto recuerda su
## sitio en la pieza suelta (CUSTOM0), para que la veta siga su dirección. No se ven a más de `far` metros.
static func fuse(root: Node3D, far: float) -> void:
	var groups := {}
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh.get_surface_count() == 0 or not piece.material_override is ShaderMaterial or (piece.material_override as ShaderMaterial).shader.resource_path != SHADER:
			continue
		var place := piece.transform
		var up := piece.get_parent() as Node3D
		while up != root:
			place = up.transform * place
			up = up.get_parent() as Node3D
		if not groups.has(piece.material_override):
			groups[piece.material_override] = Heap.new()
		var heap: Heap = groups[piece.material_override]
		var arrays := piece.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index := PackedInt32Array(range(verts.size())) if arrays[Mesh.ARRAY_INDEX] == null else arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
		var from := heap.verts.size()
		for i in index.size():
			index[i] += from
		heap.verts.append_array(place * verts)
		heap.normals.append_array(Transform3D(place.basis.inverse().transposed(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		heap.rest.append_array(verts.to_byte_array().to_float32_array())
		heap.index.append_array(index)
		piece.get_parent().remove_child(piece)
		piece.free()
	for look: ShaderMaterial in groups:
		var heap: Heap = groups[look]
		for i in heap.normals.size():
			heap.normals[i] = heap.normals[i].normalized()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = heap.verts
		arrays[Mesh.ARRAY_NORMAL] = heap.normals
		arrays[Mesh.ARRAY_CUSTOM0] = heap.rest
		arrays[Mesh.ARRAY_INDEX] = heap.index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		look.set_shader_parameter("skinned", true)
		var one := node(mesh, look)
		one.visibility_range_end = far
		root.add_child(one)


## La misma malla sin los triángulos cuyo centro cumple `gone`.
static func cut(mesh: ArrayMesh, gone: Callable) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var hidden := PackedByteArray()
		hidden.resize(verts.size())
		for i in verts.size():
			hidden[i] = 1 if gone.call(verts[i]) else 0
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if hidden[index[i]] + hidden[index[i + 1]] + hidden[index[i + 2]] < 2:
				kept.append(index[i])
				kept.append(index[i + 1])
				kept.append(index[i + 2])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mesh.surface_get_format(s))
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
		out.surface_set_name(out.get_surface_count() - 1, mesh.surface_get_name(s))
	return out
