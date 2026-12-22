class_name Brows
extends RefCounted
## Cejas en 3D del protagonista. Cada estilo es una tira curva que sigue la piel de la
## frente: gruesa y redondeada junto a la nariz, en punta hacia la cola, y abultada en el
## centro para que tenga volumen y le dé la luz como a la nariz. El shader BROW_SHADER le
## dibuja los pelos y deja el contorno con pelos sueltos en vez de un borde recto.
##
## Se construyen en el juego sobre la lámina de la cara (assets/models/cara/cara.glb), que
## es una copia de la piel separada SHEET_LIFT: así quedan pegadas a la piel sin tener que
## volver a generar nada en Blender. Para añadir un estilo basta con una entrada en STYLES.

const BROW_SHADER := "res://assets/shaders/ceja.gdshader"
## Centro de la cara en las coordenadas del OBJ (FACE_CENTER de art/cara/crear_cara.py):
## las medidas de STYLES son en metros desde aquí, como las del shader de la cara.
const FACE_CENTER := Vector2(0.0, 0.58)
## Distancia de la lámina a la piel (FACE_LIFT de crear_cara.py).
const SHEET_LIFT := 0.0015

## Ceja de la derecha mirando de frente (la otra es su reflejo): inicio junto a la nariz,
## punto de control de la curva y cola; medio grosor máximo, cuánto sale de la piel en el
## centro y grosor que le queda a la cola (fracción del máximo, antes de la punta).
const STYLES := {
	"naturales": {"inner": Vector2(0.043, 0.063), "control": Vector2(0.070, 0.084),
		"outer": Vector2(0.104, 0.066), "half": 0.0055, "height": 0.0040, "tail": 0.30},
	"rectas": {"inner": Vector2(0.043, 0.066), "control": Vector2(0.075, 0.075),
		"outer": Vector2(0.105, 0.067), "half": 0.0052, "height": 0.0040, "tail": 0.40},
	"arqueadas": {"inner": Vector2(0.045, 0.061), "control": Vector2(0.072, 0.094),
		"outer": Vector2(0.103, 0.062), "half": 0.0046, "height": 0.0036, "tail": 0.25},
	"gruesas": {"inner": Vector2(0.042, 0.062), "control": Vector2(0.070, 0.083),
		"outer": Vector2(0.105, 0.067), "half": 0.0078, "height": 0.0055, "tail": 0.40},
	"finas": {"inner": Vector2(0.046, 0.065), "control": Vector2(0.072, 0.085),
		"outer": Vector2(0.102, 0.068), "half": 0.0030, "height": 0.0024, "tail": 0.30},
	## De elfo: largas y finas, con un arco suave que sube hacia la sien y la cola larga y
	## en punta.
	"elfo": {"inner": Vector2(0.045, 0.068), "control": Vector2(0.088, 0.090),
		"outer": Vector2(0.130, 0.080), "half": 0.0040, "height": 0.0032, "tail": 0.22},
}
## Las medidas de STYLES son para un ojo sin agrandar en el punto x; aquí se llevan al ojo que
## dibuja el shader de la cara: centro del ojo en STYLES, centro en la cara (eye_spacing y
## eye_height) y cuánto se agranda la ceja con él (algo menos que EYE_SCALE).
const PLACE := [Vector2(0.072, 0.028), Vector2(0.077, 0.030), 1.20]
## Divisiones a lo largo y a lo ancho de cada ceja.
const ALONG := 32
const ACROSS := 8
## Tamaño de las celdas con las que se buscan los triángulos de la lámina, en metros.
const CELL := 0.01

var _verts: PackedVector3Array
var _normals: PackedVector3Array
var _tris: PackedInt32Array
## Celda (x, y) -> índices del primer vértice de los triángulos que la tocan.
var _grid := {}


## sheet: la malla de la lámina de la cara.
func _init(sheet: Mesh) -> void:
	var arrays := sheet.surface_get_arrays(0)
	_verts = arrays[Mesh.ARRAY_VERTEX]
	_normals = arrays[Mesh.ARRAY_NORMAL]
	var indices = arrays[Mesh.ARRAY_INDEX]
	if indices == null or (indices as PackedInt32Array).is_empty():
		_tris = PackedInt32Array(range(_verts.size()))
	else:
		_tris = indices
	for i in range(0, _tris.size(), 3):
		var a := _verts[_tris[i]]
		var b := _verts[_tris[i + 1]]
		var c := _verts[_tris[i + 2]]
		var lo := Vector2i(floori(minf(a.x, minf(b.x, c.x)) / CELL), floori(minf(a.y, minf(b.y, c.y)) / CELL))
		var hi := Vector2i(floori(maxf(a.x, maxf(b.x, c.x)) / CELL), floori(maxf(a.y, maxf(b.y, c.y)) / CELL))
		for cx in range(lo.x, hi.x + 1):
			for cy in range(lo.y, hi.y + 1):
				var key := Vector2i(cx, cy)
				if not _grid.has(key):
					_grid[key] = []
				(_grid[key] as Array).append(i)


## Material de las cejas (el color lo pone set_color).
static func make_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(BROW_SHADER)
	return material


## Malla con las dos cejas del estilo dado, en las coordenadas de la lámina.
func build(style: String) -> ArrayMesh:
	var cfg: Dictionary = STYLES[style]
	var half: float = cfg["half"] * PLACE[2]
	var verts := PackedVector3Array()
	var outward := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uvs2 := PackedVector2Array()
	var indices := PackedInt32Array()
	var row := ACROSS + 1
	for side in [1.0, -1.0]:
		var base := verts.size()
		var length := 0.0
		var prev := _curve(cfg, 0.0)
		for i in ALONG + 1:
			# Más divisiones en las puntas, donde cambia más la forma.
			var t := 0.5 - 0.5 * cos(PI * float(i) / ALONG)
			var c := _curve(cfg, t)
			length += c.distance_to(prev)
			prev = c
			var tangent := _curve(cfg, minf(t + 0.01, 1.0)) - _curve(cfg, maxf(t - 0.01, 0.0))
			var up := Vector2(-tangent.y, tangent.x).normalized()
			var h := half * _thickness(t, cfg["tail"])
			for j in row:
				var s := lerpf(-1.0, 1.0, float(j) / ACROSS)
				var p := c + up * s * h
				p.x *= side
				var hit := skin_at(p)
				var normal: Vector3 = hit[1]
				# Pegada a la piel en el borde y abultada en el centro.
				var bulge: float = cfg["height"] * 0.70 * pow(h / half, 0.7) * sqrt(maxf(0.0, 1.0 - s * s))
				verts.append((hit[0] as Vector3) + normal * (0.0003 + bulge))
				outward.append(normal)
				uvs.append(Vector2(t, (s + 1.0) * 0.5))
				uvs2.append(Vector2(length, s * h))
		for i in ALONG:
			for j in ACROSS:
				var a := base + i * row + j
				var b := a + row
				for tri in [[a, b, a + 1], [a + 1, b, b + 1]]:
					_add_triangle(indices, verts, outward, tri[0], tri[1], tri[2])
	# Normales suaves: suma de las de los triángulos de alrededor.
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, indices.size(), 3):
		var a := verts[indices[i]]
		var n := (verts[indices[i + 2]] - a).cross(verts[indices[i + 1]] - a)
		for k in 3:
			normals[indices[i + k]] += n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 1e-12 else outward[i]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Añade el triángulo con el lado de delante hacia fuera de la piel (en Godot, en sentido
## horario visto de frente).
static func _add_triangle(indices: PackedInt32Array, verts: PackedVector3Array,
		outward: PackedVector3Array, a: int, b: int, c: int) -> void:
	var n := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if n.dot(outward[a] + outward[b] + outward[c]) > 0.0:
		var swap := b
		b = c
		c = swap
	indices.append_array([a, b, c])


## Punto de la curva de la ceja en t (0 inicio, 1 cola): Bézier cuadrática.
static func _curve(cfg: Dictionary, t: float) -> Vector2:
	var a: Vector2 = cfg["inner"]
	var k: Vector2 = cfg["control"]
	var b: Vector2 = cfg["outer"]
	var eye: Vector2 = PLACE[0]
	return PLACE[1] + (a.lerp(k, t).lerp(k.lerp(b, t), t) - eye) * float(PLACE[2])


## Grosor en t (fracción del máximo): inicio redondeado, cola fina que acaba en punta.
static func _thickness(t: float, tail: float) -> float:
	var head := sqrt(sin(clampf(t / 0.10, 0.0, 1.0) * PI * 0.5))
	var body := lerpf(1.0, tail, smoothstep(0.25, 0.92, t))
	var tip := 1.0 - pow(t, 10.0)
	return head * body * maxf(tip, 0.0)


## Punto de la piel delante de la cara en p (metros desde el centro de la cara) y su
## normal, sacados de la lámina.
func skin_at(p: Vector2) -> Array:
	var x := p.x + FACE_CENTER.x
	var y := p.y + FACE_CENTER.y
	var key := Vector2i(floori(x / CELL), floori(y / CELL))
	var best_z := -INF
	var best := [Vector3(x, y, 0.0), Vector3.BACK]
	for i in _grid.get(key, []):
		var a := _verts[_tris[i]]
		var b := _verts[_tris[i + 1]]
		var c := _verts[_tris[i + 2]]
		var w := _barycentric(Vector2(x, y), Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y))
		if w.x < -1e-4 or w.y < -1e-4 or w.z < -1e-4:
			continue
		var pos := a * w.x + b * w.y + c * w.z
		if pos.z <= best_z:
			continue
		best_z = pos.z
		var n := (_normals[_tris[i]] * w.x + _normals[_tris[i + 1]] * w.y + _normals[_tris[i + 2]] * w.z).normalized()
		best = [pos - n * SHEET_LIFT, n]
	return best


static func _barycentric(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var v0 := b - a
	var v1 := c - a
	var v2 := p - a
	var den := v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-12:
		return Vector3(-1, -1, -1)
	var v := (v2.x * v1.y - v1.x * v2.y) / den
	var w := (v0.x * v2.y - v2.x * v0.y) / den
	return Vector3(1.0 - v - w, v, w)
