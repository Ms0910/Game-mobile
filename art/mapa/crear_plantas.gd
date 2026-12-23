extends SceneTree
## Hace por código lo que adorna el mapa y lo guarda en assets/models/plantas/: pino, árbol con hojas, mata de hierba,
## roca, lápida y cruz; y en assets/models/luces/, farol, velas, setas que brillan y brasero;
## y en assets/models/fauna/, mariposa, ave (de lejos) y pájaro. Los árboles secos los hace art/meshy/variantes.gd.
## Ejecutar: godot --headless --path . -s res://art/mapa/crear_plantas.gd
##
## En las hojas, UV2.x es lo que las mueve el viento y UV2.y la luz que les llega (menos por dentro de la copa).

const OUT := "res://assets/models/plantas/"
const LIGHTS := "res://assets/models/luces/"
const FAUNA := "res://assets/models/fauna/"
const LEAVES := "res://assets/textures/plantas/%s.png"

var rng := RandomNumberGenerator.new()
var st: SurfaceTool
var count := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var bark: Material = load("res://assets/models/arboles/corteza.tres")
	_leaf_material("pino", 0.35, 0.10, 0.25)
	_leaf_material("hojas", 0.35, 0.16, 0.45)
	_leaf_material("hierba", 0.35, 0.13, 0.4)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = load("res://assets/textures/plantas/roca_color.jpg")
	stone.normal_enabled = true
	stone.normal_texture = load("res://assets/textures/plantas/roca_relieve.jpg")
	stone.uv1_triplanar = true
	stone.uv1_world_triplanar = false
	stone.uv1_scale = Vector3.ONE * 0.45
	stone.roughness = 0.95
	stone.metallic_specular = 0.2
	stone.vertex_color_use_as_albedo = true
	ResourceSaver.save(stone, OUT + "piedra.tres")
	stone = load(OUT + "piedra.tres")

	rng.seed = 4
	_save("pino", [[_pine_trunk, bark], [_pine_leaves, load(OUT + "pino.tres")]])
	rng.seed = 9
	_save("arbol_hojas", [[_tree_trunk, bark], [_tree_leaves, load(OUT + "hojas.tres")]])
	_save("hierba", [[_tuft, load(OUT + "hierba.tres")]])
	_save("roca", [[_rock, stone]])
	_save("lapida", [[_grave, stone]])
	_save("cruz", [[_cross, stone]])

	DirAccess.make_dir_recursive_absolute(LIGHTS)
	var bright := ShaderMaterial.new()
	bright.shader = load("res://assets/shaders/brillo.gdshader")
	ResourceSaver.save(bright, LIGHTS + "brillo.tres")
	bright = load(LIGHTS + "brillo.tres")
	_save("farol", [[_lantern, bright]], LIGHTS)
	_save("velas", [[_candles, bright]], LIGHTS)
	rng.seed = 3
	_save("setas", [[_mushrooms, bright]], LIGHTS)
	_save("brasero", [[_brazier, bright]], LIGHTS)

	DirAccess.make_dir_recursive_absolute(FAUNA)
	_save("mariposa", [[_butterfly, null]], FAUNA)
	_save("ave", [[_far_bird, null]], FAUNA)
	var feathers := ShaderMaterial.new()
	feathers.shader = load("res://assets/shaders/pajaro.gdshader")
	_save("pajaro", [[_bird, feathers]], FAUNA)
	quit()


func _leaf_material(id: String, cut: float, sway: float, through: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/follaje.gdshader")
	m.set_shader_parameter("leaf", load(LEAVES % id))
	m.set_shader_parameter("cut", cut)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("through", through)
	m.set_shader_parameter("near_only", 34.0 if id == "hierba" else 0.0)
	if id == "hierba":
		m.set_shader_parameter("melt", Vector2.ZERO)
	ResourceSaver.save(m, OUT + id + ".tres")


func _save(id: String, parts: Array, folder := OUT) -> void:
	var mesh := ArrayMesh.new()
	for part: Array in parts:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		count = 0
		var made: Variant = part[0].call()
		if made != false:
			st.generate_normals()
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[1])
	var tris := 0
	for i in mesh.get_surface_count():
		tris += mesh.surface_get_array_index_len(i) / 3
	print(id, " ", error_string(ResourceSaver.save(mesh, folder + id + ".res", ResourceSaver.FLAG_COMPRESS)), " triángulos ", tris, " mide ", mesh.get_aabb().size)


func _tube(points: PackedVector3Array, r0: float, r1: float, seg: int, tone: Color, flare := 0.0) -> void:
	var up := Vector3.FORWARD if absf((points[1] - points[0]).normalized().z) < 0.9 else Vector3.RIGHT
	var gone := 0.0
	for i in points.size():
		var t := float(i) / (points.size() - 1)
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var x := up.cross(way).normalized()
		up = way.cross(x)
		if i > 0:
			gone += points[i].distance_to(points[i - 1])
		for s in seg + 1:
			var a := TAU * s / seg
			var r := lerpf(r0, r1, t) * (1.0 + flare * exp(-gone * 3.0) * (1.0 + 0.5 * sin(a * 5.0)) + 0.06 * sin(a * 3.0 + gone))
			st.set_color(tone)
			st.set_uv(Vector2(float(s) / seg, gone / 1.4))
			st.add_vertex(points[i] + (x * cos(a) + up * sin(a)) * r)
	for i in points.size() - 1:
		for s in seg:
			var q := count + i * (seg + 1) + s
			for o in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]:
				st.add_index(o)
	count += points.size() * (seg + 1)


## Lámina de `at` hacia `way` (largo) y `side` (medio ancho), doblada hacia abajo por la punta.
func _card(at: Vector3, way: Vector3, side: Vector3, bend: float, normal: Callable, sway: Vector2, lit: Vector2) -> void:
	for i in 3:
		var t := i * 0.5
		var mid := at + way * t + Vector3.DOWN * bend * t * t
		for s in [-1.0, 1.0]:
			var p: Vector3 = mid + side * s
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(0.5 + 0.5 * s, 1.0 - t))
			st.set_uv2(Vector2(lerpf(sway.x, sway.y, t), lerpf(lit.x, lit.y, t)))
			st.set_normal(normal.call(p))
			st.add_vertex(p)
	for i in 2:
		var q := count + i * 2
		for o in [q, q + 1, q + 2, q + 1, q + 3, q + 2]:
			st.add_index(o)
	count += 6


# --- Pino ---------------------------------------------------------------------------------

const PINE := 10.0


func _pine_trunk() -> void:
	_tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.03, 0.6, 0), Vector3(-0.05, 3.5, 0.05), Vector3(0.05, 7.0, 0), Vector3(0, PINE, 0)]), 0.27, 0.03, 8, Color(1.0, 0.80, 0.62), 0.8)


func _pine_leaves() -> bool:
	var normal := func(p: Vector3) -> Vector3: return (Vector3(p.x, 0, p.z).normalized() + Vector3.UP * 0.55).normalized()
	var rows := 17
	for k in rows:
		var t := pow(float(k) / (rows - 1), 0.92)
		var h := lerpf(1.5, PINE - 0.7, t)
		var length := lerpf(3.0, 0.65, t) * rng.randf_range(0.9, 1.1)
		var around := 7 if t < 0.75 else 5
		var turn := rng.randf() * TAU
		for i in around:
			var a := turn + TAU * i / around + rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a))
			var long := length * rng.randf_range(0.8, 1.1)
			var way := (out + Vector3.UP * lerpf(-0.28, 0.45, t)) * long
			# Ladeadas, para que de perfil también se vea rama.
			var side := out.cross(Vector3.UP).rotated(out, rng.randf_range(-0.75, 0.75)) * long * 0.42
			_card(Vector3(0, h, 0), way, side, long * 0.22, normal, Vector2(0.0, 0.5 + t * 0.6), Vector2(0.45, 1.1))
	# La punta.
	for i in 3:
		var side := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6)) * 0.42
		_card(Vector3(0, PINE - 1.0, 0), Vector3.UP * 1.5, side, 0.0, normal, Vector2(0.6, 1.0), Vector2(0.8, 1.1))
	return false


# --- Árbol con hojas ------------------------------------------------------------------------

## Bolas de hojas: centro y radio.
const CROWN := [[Vector3(0.2, 6.6, 0.1), 2.3], [Vector3(-1.7, 5.3, 0.8), 1.7], [Vector3(1.8, 5.2, -0.6), 1.75], [Vector3(0.3, 5.0, 1.9), 1.55], [Vector3(-0.5, 5.4, -1.8), 1.6]]


func _tree_trunk() -> void:
	var tone := Color(1.0, 0.86, 0.70)
	_tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.04, 0.8, 0.03), Vector3(-0.12, 2.0, 0.08), Vector3(0.10, 3.4, 0.0), Vector3(0.2, 6.4, 0.1)]), 0.34, 0.07, 9, tone, 0.9)
	for ball: Array in CROWN.slice(1):
		var from := Vector3(0.0, rng.randf_range(2.3, 3.3), 0.04)
		var to: Vector3 = ball[0]
		_tube(PackedVector3Array([from, from.lerp(to, 0.45) + Vector3(0, -0.25, 0), to]), 0.16, 0.04, 6, tone)


func _tree_leaves() -> bool:
	for ball: Array in CROWN:
		var center: Vector3 = ball[0]
		var radius: float = ball[1]
		var normal := func(p: Vector3) -> Vector3: return ((p - center).normalized() + Vector3.UP * 0.35).normalized()
		var n := int(radius * 15.0)
		for i in n:
			# Repartidas por la bola, casi todas fuera.
			var y := 1.0 - 2.0 * (i + 0.5) / n
			var a := i * 2.39996
			var out := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var size := rng.randf_range(0.95, 1.3)
			var along := out.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
			along = (along + out * rng.randf_range(-0.45, 0.45)).normalized()
			var side := along.cross(out).normalized()
			var at := center + out * radius * rng.randf_range(0.62, 0.95) - along * size
			var lit := lerpf(0.55, 1.1, clampf(out.y * 0.5 + 0.5, 0, 1))
			_card(at, along * size * 2.0, side * size, 0.15, normal, Vector2(0.7, 1.1), Vector2(lit, lit))
	return false


func _tuft() -> bool:
	var normal := func(_p: Vector3) -> Vector3: return Vector3.UP
	for i in 3:
		var a := i * PI / 3.0 + 0.2
		_card(Vector3(0, -0.04, 0), Vector3(0, 0.6, 0), Vector3(cos(a), 0, sin(a)) * 0.42, 0.0, normal, Vector2(0.0, 1.0), Vector2(0.55, 1.15))
	return false


# --- Piedra -------------------------------------------------------------------------------

func _rock() -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 18
	ball.rings = 10
	var arrays := ball.get_mesh_arrays()
	var lumps := FastNoiseLite.new()
	lumps.seed = 6
	lumps.noise_type = FastNoiseLite.TYPE_CELLULAR
	lumps.frequency = 0.42
	lumps.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		var r := 1.25 + 0.42 * lumps.get_noise_3dv(p * 1.0) + 0.18 * lumps.get_noise_3dv(p * 2.6)
		st.set_color(Color.WHITE * lerpf(0.55, 1.0, clampf(p.y + 0.5, 0, 1)))
		st.set_uv(Vector2(p.x, p.z))
		st.add_vertex(Vector3(p.x * 1.25, p.y * 0.85, p.z) * r)
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		st.add_index(i)


## Contorno de la lápida, con la punta redonda, y una muesca de rota.
func _grave() -> void:
	var line := PackedVector2Array([Vector2(-0.36, -0.3), Vector2(-0.36, 0.72)])
	for i in 9:
		var a := PI - PI * i / 8.0
		line.append(Vector2(cos(a) * 0.36, 0.72 + sin(a) * 0.34))
	line.append(Vector2(0.36, -0.3))
	_slab(line, 0.09)


func _cross() -> void:
	_slab(PackedVector2Array([Vector2(-0.09, -0.3), Vector2(-0.09, 0.78), Vector2(-0.36, 0.78), Vector2(-0.36, 0.96), Vector2(-0.09, 0.96), Vector2(-0.09, 1.28),
		Vector2(0.09, 1.28), Vector2(0.09, 0.96), Vector2(0.36, 0.96), Vector2(0.36, 0.78), Vector2(0.09, 0.78), Vector2(0.09, -0.3)]), 0.08)


func _slab(line: PackedVector2Array, thick: float) -> void:
	var tone := Color(0.8, 0.8, 0.82)
	var faces := Geometry2D.triangulate_polygon(line)
	for side: float in [1.0, -1.0]:
		for p in line:
			st.set_smooth_group(-1)
			st.set_color(tone)
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, p.y, thick * side))
		for i in range(0, faces.size(), 3):
			var a := count + faces[i]
			var b := count + faces[i + 1]
			var c := count + faces[i + 2]
			# Cara hacia fuera, venga como venga el contorno.
			var turn := (line[faces[i + 1]] - line[faces[i]]).cross(line[faces[i + 2]] - line[faces[i]]) * side
			for o: int in ([a, c, b] if turn > 0.0 else [a, b, c]):
				st.add_index(o)
		count += line.size()
	for i in line.size():
		var p := line[i]
		var q := line[(i + 1) % line.size()]
		for v: Vector3 in [Vector3(p.x, p.y, thick), Vector3(q.x, q.y, thick), Vector3(q.x, q.y, -thick), Vector3(p.x, p.y, -thick)]:
			st.set_smooth_group(-1)
			st.set_color(tone)
			st.set_uv(Vector2(v.z, v.y))
			st.add_vertex(v)
		# El contorno va en el sentido de las agujas del reloj: así, los cantos miran hacia fuera.
		for o in [0, 2, 1, 0, 3, 2]:
			st.add_index(count + o)
		count += 4


# --- Luces ----------------------------------------------------------------------------------
# UV2.x: lo que brilla; UV2.y: lo que le tiembla la luz.

const IRON := Color(0.055, 0.05, 0.05)
const WOOD := Color(0.115, 0.095, 0.075)


## Pieza torneada: `line` va de abajo arriba, con el radio en x y la altura en y.
func _lathe(line: PackedVector2Array, at: Vector3, seg: int, tone: Color, shine := Vector2.ZERO) -> void:
	st.set_uv2(shine)
	for p in line:
		for s in seg + 1:
			var a := TAU * s / seg
			st.set_color(tone)
			st.set_uv(Vector2(float(s) / seg, p.y))
			st.add_vertex(at + Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	for i in line.size() - 1:
		for s in seg:
			var q := count + i * (seg + 1) + s
			for o in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]:
				st.add_index(o)
	count += line.size() * (seg + 1)


func _bar(from: Vector3, to: Vector3, r0: float, r1: float, tone: Color) -> void:
	st.set_uv2(Vector2.ZERO)
	_tube(PackedVector3Array([from, from.lerp(to, 0.5), to]), r0, r1, 6, tone)


## El brazo apunta a +x; la luz queda en (0.62, 2.05, 0).
func _lantern() -> void:
	_bar(Vector3(0, -0.4, 0), Vector3(0.03, 2.62, 0), 0.085, 0.06, WOOD)
	_bar(Vector3(-0.12, 2.42, 0), Vector3(0.72, 2.50, 0), 0.045, 0.035, WOOD)
	_bar(Vector3(0.02, 1.95, 0), Vector3(0.42, 2.46, 0), 0.03, 0.03, WOOD)
	_bar(Vector3(0.62, 2.48, 0), Vector3(0.62, 2.28, 0), 0.012, 0.012, IRON)
	var at := Vector3(0.62, 0, 0)
	_lathe([Vector2(0.17, 2.18), Vector2(0.06, 2.28), Vector2(0.0, 2.31)], at, 6, IRON)
	_lathe([Vector2(0.085, 1.92), Vector2(0.125, 2.02), Vector2(0.115, 2.18)], at, 6, Color(1.0, 0.56, 0.20), Vector2(1.9, 1.0))
	_lathe([Vector2(0.0, 1.86), Vector2(0.11, 1.87), Vector2(0.12, 1.93), Vector2(0.08, 1.93)], at, 6, IRON)
	for i in 6:
		var a := i * TAU / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		_bar(at + out * 0.10 + Vector3(0, 1.92, 0), at + out * 0.135 + Vector3(0, 2.19, 0), 0.011, 0.011, IRON)


## La luz queda en (0, 0.3, 0).
func _candles() -> void:
	for c: Array in [[Vector3(0, 0, 0), 0.24, 0.045], [Vector3(0.11, 0, 0.05), 0.15, 0.04], [Vector3(-0.09, 0, 0.07), 0.10, 0.05], [Vector3(0.03, 0, -0.10), 0.18, 0.035]]:
		var h: float = c[1]
		var r: float = c[2]
		_lathe([Vector2(r * 1.5, -0.03), Vector2(r * 1.05, 0.02), Vector2(r, h), Vector2(0.0, h - 0.01)], c[0], 7, Color(0.72, 0.64, 0.50), Vector2(0.35, 1.0))
		_lathe([Vector2(0.0, h), Vector2(0.018, h + 0.03), Vector2(0.0, h + 0.10)], c[0], 5, Color(1.0, 0.66, 0.26), Vector2(6.0, 1.0))


## Corro de setas. El color se lo da cada copia.
func _mushrooms() -> void:
	for i in 6:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * (0.13 * i)
		var h: float = [0.62, 0.42, 0.30, 0.50, 0.22, 0.34][i]
		var r := h * rng.randf_range(0.40, 0.52)
		var lean := Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)) * h
		st.set_uv2(Vector2(0.22, 0.0))
		_tube(PackedVector3Array([at + Vector3(0, -0.1, 0), at + lean * 0.4 + Vector3(0, h * 0.5, 0), at + lean + Vector3(0, h, 0)]), h * 0.085, h * 0.06, 7, Color(0.85, 0.9, 0.9), 0.5)
		# Por debajo, las láminas, que son las que más brillan; por arriba, más oscura hacia el centro.
		_lathe([Vector2(h * 0.05, h * 0.90), Vector2(r * 0.95, h * 0.84)], at + lean, 11, Color(0.9, 1.0, 1.0), Vector2(1.7, 0.0))
		_lathe([Vector2(r * 0.95, h * 0.84), Vector2(r, h * 0.88)], at + lean, 11, Color(0.9, 1.0, 1.0), Vector2(1.3, 0.0))
		_lathe([Vector2(r, h * 0.88), Vector2(r * 0.86, h * 1.02), Vector2(r * 0.52, h * 1.16), Vector2(0.0, h * 1.22)], at + lean, 11, Color(0.45, 0.5, 0.55), Vector2(0.55, 0.0))


## El fuego sale de (0, 0.95, 0).
func _brazier() -> void:
	for i in 3:
		var a := i * TAU / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		_bar(out * 0.34 + Vector3(0, -0.2, 0), out * 0.17 + Vector3(0, 0.74, 0), 0.035, 0.03, IRON)
	_lathe([Vector2(0.0, 0.62), Vector2(0.20, 0.66), Vector2(0.34, 0.84), Vector2(0.37, 0.95), Vector2(0.32, 0.95), Vector2(0.28, 0.84)], Vector3.ZERO, 11, IRON)
	_lathe([Vector2(0.30, 0.86), Vector2(0.16, 0.95), Vector2(0.0, 0.98)], Vector3.ZERO, 9, Color(1.0, 0.28, 0.05), Vector2(2.2, 1.0))


# --- Fauna ------------------------------------------------------------------------------------
# Miran a -z. En las alas, UV2.x es lo que se aleja del cuerpo cada punto (con signo): las bate el shader.

## Triángulos sueltos: [punto, tono, UV2] de tres en tres.
func _loose(list: Array) -> void:
	for v: Array in list:
		st.set_smooth_group(-1)
		st.set_color(v[1])
		st.set_uv(Vector2(v[0].x, v[0].z))
		st.set_uv2(v[2])
		st.add_vertex(v[0])


## Ala a cada lado con este contorno (x: hacia fuera, y: hacia atrás), oscura por el borde.
func _wings(line: Array, high: float, inner: Color, edge: Color) -> void:
	for side: float in [1.0, -1.0]:
		for i in range(1, line.size() - 1):
			var tri := []
			for p: Vector2 in [line[0], line[i], line[i + 1]]:
				tri.append([Vector3(0, high, p.y), inner if p == line[0] else edge, Vector2(maxf(p.x, 0.001) * side, 0)])
			_loose(tri)


func _butterfly() -> void:
	var dark := Color(0.25, 0.2, 0.18)
	_wings([Vector2(0, 0), Vector2(0.03, -0.045), Vector2(0.085, -0.06), Vector2(0.095, -0.02), Vector2(0.05, 0.005)], 0.0, Color.WHITE, Color(0.75, 0.7, 0.66))
	_wings([Vector2(0, 0.005), Vector2(0.05, 0.008), Vector2(0.065, 0.045), Vector2(0.03, 0.065)], 0.0, Color.WHITE, Color(0.6, 0.55, 0.52))
	_loose([[Vector3(-0.005, 0, -0.04), dark, Vector2.ZERO], [Vector3(0.005, 0, -0.04), dark, Vector2.ZERO], [Vector3(0, 0, 0.04), dark, Vector2.ZERO]])


func _far_bird() -> void:
	var w := Color.WHITE
	_wings([Vector2(0, -0.05), Vector2(0.22, -0.10), Vector2(0.48, 0.02), Vector2(0.20, 0.06), Vector2(0, 0.09)], 0.0, w, w)
	_loose([[Vector3(-0.035, 0, 0), w, Vector2.ZERO], [Vector3(0, 0, -0.22), w, Vector2.ZERO], [Vector3(0.035, 0, 0), w, Vector2.ZERO],
		[Vector3(-0.03, 0, 0), w, Vector2.ZERO], [Vector3(0.03, 0, 0), w, Vector2.ZERO], [Vector3(0.05, 0, 0.24), w, Vector2.ZERO],
		[Vector3(-0.03, 0, 0), w, Vector2.ZERO], [Vector3(0.05, 0, 0.24), w, Vector2.ZERO], [Vector3(-0.05, 0, 0.24), w, Vector2.ZERO]])


## Cuerpo a lo largo de z con los pies en y = 0; mide unos 35 cm.
func _bird() -> void:
	st.set_uv2(Vector2.ZERO)
	# Cortes del cuerpo: z, altura, ancho y alto; los dos primeros son la cabeza.
	var cuts := [[-0.165, 0.225, 0.012, 0.012, 1.0], [-0.135, 0.235, 0.040, 0.040, 1.0], [-0.095, 0.225, 0.042, 0.045, 0.7], [-0.045, 0.165, 0.062, 0.068, 0.1],
		[0.03, 0.135, 0.068, 0.070, 0.0], [0.11, 0.125, 0.035, 0.036, 0.0], [0.16, 0.12, 0.012, 0.010, 0.0]]
	var seg := 8
	for c: Array in cuts:
		for s in seg + 1:
			var a := TAU * s / seg
			# El vientre, algo más claro.
			st.set_color(Color.WHITE * lerpf(1.35, 0.9, sin(a) * 0.5 + 0.5))
			st.set_uv(Vector2(float(s) / seg, c[0]))
			st.set_uv2(Vector2(0, c[4]))
			st.add_vertex(Vector3(cos(a) * c[2], c[1] + sin(a) * c[3], c[0]))
	for i in cuts.size() - 1:
		for s in seg:
			var q := count + i * (seg + 1) + s
			for o in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]:
				st.add_index(o)
	count += cuts.size() * (seg + 1)
	var first := count
	var beak := Color(0.45, 0.36, 0.2)
	var tri := []
	for v: Array in [[Vector3(-0.014, 0.23, -0.16)], [Vector3(0.014, 0.23, -0.16)], [Vector3(0, 0.215, -0.225)], [Vector3(0, 0.243, -0.16)], [Vector3(-0.014, 0.225, -0.16)], [Vector3(0, 0.215, -0.225)],
		[Vector3(0.014, 0.225, -0.16)], [Vector3(0, 0.243, -0.16)], [Vector3(0, 0.215, -0.225)]]:
		tri.append([v[0], beak, Vector2(0, 1)])
	var tail := Color(0.8, 0.8, 0.8)
	for v: Vector3 in [Vector3(-0.022, 0.13, 0.12), Vector3(0.022, 0.13, 0.12), Vector3(0.045, 0.115, 0.29), Vector3(-0.022, 0.13, 0.12), Vector3(0.045, 0.115, 0.29), Vector3(-0.045, 0.115, 0.29)]:
		tri.append([v, tail, Vector2.ZERO])
	for x: float in [-0.022, 0.022]:
		for v: Vector3 in [Vector3(x - 0.004, 0.09, 0.02), Vector3(x + 0.004, 0.09, 0.02), Vector3(x, 0.0, 0.0)]:
			tri.append([v, beak, Vector2.ZERO])
	_loose(tri)
	_wings([Vector2(0, -0.05), Vector2(0.17, -0.085), Vector2(0.36, 0.01), Vector2(0.22, 0.075), Vector2(0, 0.08)], 0.165, Color.WHITE, Color(0.72, 0.72, 0.72))
	# Las piezas sueltas también necesitan índices.
	for i in range(first, first + tri.size() + 18):
		st.add_index(i)
