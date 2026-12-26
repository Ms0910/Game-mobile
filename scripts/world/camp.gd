class_name Camp
extends Node3D
## El campamento del claro, alrededor de su hoguera: tiendas, el carro del mercader, troncos para sentarse, cajas y sacos. Se
## construye con Forge, sin modelos. El origen es la hoguera.

## Hasta dónde se ve (m).
const SEEN := 220.0
const CANVAS := Color("b9a47e")
const CANVAS_OLD := Color("7d8a63")
const WOOD := Color("6d4b30")
const WOOD_DARK := Color("33221a")

var _body: StaticBody3D
## Lo que para los disparos: las tiendas y el carro. Lo demás es bajo y le pasan por encima.
var _cover: StaticBody3D
var _wood: ShaderMaterial
var _iron: ShaderMaterial
var _rope: ShaderMaterial


func _ready() -> void:
	_wood = Forge.material({"base": WOOD, "second": WOOD_DARK, "pattern": 4, "size": 11.0, "rough": 0.9, "depth": 0.5})
	_iron = Forge.material({"base": Color("5a5853"), "second": Color("2d2620"), "pattern": 7, "size": 14.0, "metal": 0.8, "rough": 0.55})
	_rope = Forge.material({"base": Color("a08a62"), "second": Color("6b5839"), "pattern": 7, "size": 60.0, "rough": 1.0})
	_body = StaticBody3D.new()
	_body.collision_layer = Layers.WALLS | Layers.CAMERA
	add_child(_body)
	_cover = StaticBody3D.new()
	_cover.collision_layer = Layers.SHOTS
	add_child(_cover)
	_tent(Vector3(4.6, 0, 1.9), -PI * 0.62, CANVAS)
	_tent(Vector3(5.2, 0, -3.6), -PI * 0.40, CANVAS_OLD)
	_cart(Vector3(0.7, 0, -6.4))
	_seat(Vector3(1.0, 0, 2.3), 0.35)
	_seat(Vector3(2.5, 0, 0.1), PI * 0.5 + 0.1)
	for one: Array in [[Vector3(3.4, 0, -6.2), 0.3, 0.62], [Vector3(4.15, 0, -6.45), -0.2, 0.55], [Vector3(3.65, 0.62, -6.3), 0.8, 0.46], [Vector3(-2.2, 0, -6.7), 0.5, 0.6]]:
		_crate(one[0], one[1], one[2])
	for one: Array in [[Vector3(-1.75, 0, -5.9), 0.36], [Vector3(-2.15, 0, -5.45), 0.31], [Vector3(6.2, 0, 0.4), 0.34]]:
		_sack(one[0], one[1])
	for one: Vector3 in [Vector3(3.0, 0, -5.2), Vector3(3.55, 0, 3.7)]:
		_barrel(one)
	_banner(Vector3(-3.0, 0, -4.3))
	Forge.fuse(self, SEEN)


## Algo con lo que se choca. `on`: en qué cuerpo (si no, _body).
func _solid(shape: Shape3D, at: Vector3, turn := 0.0, on := _body) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	node.rotation.y = turn
	on.add_child(node)


func _block(size: Vector3, at: Vector3, turn := 0.0, covers := false) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_solid(box, at, turn)
	if covers:
		_solid(box, at, turn, _cover)


static func _put(parent: Node3D, mesh: Mesh, look: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> void:
	parent.add_child(Forge.node(mesh, look, at, turn))


static func _beam(from: Vector3, to: Vector3, thick: float, sides := 7) -> ArrayMesh:
	return Forge.tube(PackedVector3Array([from, from.lerp(to, 0.5), to]), PackedFloat32Array([thick, thick * 0.94, thick * 0.86]), sides)


static func _box(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


## Tienda de lona a dos aguas, abierta por delante (+Z), con la tela vencida entre los palos.
func _tent(at: Vector3, turn: float, color: Color) -> void:
	var tent := Node3D.new()
	tent.position = at
	tent.rotation.y = turn
	add_child(tent)
	var long := 1.75
	var wide := 1.45
	var high := 2.05
	var cloth := Forge.material({"base": color, "second": color.darkened(0.35), "pattern": 7, "size": 1.6, "rough": 1.0, "depth": 0.25})
	var inside := Forge.material({"base": color.darkened(0.55), "second": color.darkened(0.75), "pattern": 7, "size": 1.6, "rough": 1.0})
	# Techo: de un lado al otro (columnas) y de atrás a delante (filas).
	for layer in 2:
		var rows: Array[PackedVector3Array] = []
		for r in 9:
			var z := lerpf(-long, long, r / 8.0)
			var sag := 1.0 - pow(absf(z) / long, 2.0)
			var row := PackedVector3Array()
			for c in 17:
				var u := c / 8.0 - 1.0
				var up := 1.0 - absf(u)
				# Cada agua cae algo hacia dentro, y la cumbrera, en el centro.
				var hang := sin(up * PI) * (0.10 + 0.10 * sag)
				row.append(Vector3(signf(u) * (absf(u) * wide - hang), up * (high - 0.10 * sag) - layer * 0.03, z * (1.0 - 0.03 * layer)))
			rows.append(row)
		_put(tent, Forge.grid(rows), cloth if layer == 0 else inside)
	# Fondo, y las dos hojas de la entrada recogidas a los lados.
	var back := SurfaceTool.new()
	back.begin(Mesh.PRIMITIVE_TRIANGLES)
	back.set_smooth_group(-1)
	for p: Vector3 in [Vector3(-wide, 0, -long + 0.03), Vector3(wide, 0, -long + 0.03), Vector3(0, high, -long + 0.03)]:
		back.add_vertex(p)
	back.generate_normals()
	_put(tent, back.commit(), cloth)
	for side: float in [-1.0, 1.0]:
		var rows: Array[PackedVector3Array] = []
		for r in 9:
			var t := r / 8.0
			var row := PackedVector3Array()
			for c in 7:
				var u := c / 6.0
				var x := (1.0 - t) * wide * lerpf(1.0, 0.62 + 0.38 * t, u)
				row.append(Vector3(side * x, t * high, long - 0.02 + 0.07 * sin(u * 9.0) * (1.0 - t)))
			rows.append(row)
		_put(tent, Forge.grid(rows), cloth)
		for z: float in [-long - 0.05, long + 0.05]:
			_put(tent, _beam(Vector3(side * (wide + 0.02), 0, z), Vector3(-side * 0.16, high + 0.24, z), 0.042), _wood)
			var peg := Vector3(side * 0.5, 0, z + signf(z) * 1.15)
			_put(tent, Forge.tube(PackedVector3Array([Vector3(0, high, z), peg]), PackedFloat32Array([0.012]), 5), _rope)
			_put(tent, _beam(peg + Vector3(0, -0.05, 0), peg + Vector3(0, 0.18, signf(z) * 0.05), 0.024, 5), _wood)
	_put(tent, _beam(Vector3(0, high - 0.02, -long - 0.15), Vector3(0, high - 0.02, long + 0.15), 0.035), _wood)
	# El petate.
	var bed := Forge.material({"base": Color("7a3f34"), "second": Color("4a2420"), "pattern": 7, "size": 6.0, "rough": 1.0})
	_put(tent, Forge.plate(Vector3(0.42, 0.13, 1.05), -0.1, 1.5, PI), bed, Vector3(-0.45, 0.02, -0.35))
	_put(tent, Forge.lathe([Vector2(0.0, -0.36), Vector2(0.12, -0.34), Vector2(0.13, 0.0), Vector2(0.12, 0.34), Vector2(0.0, 0.36)], 12), cloth, Vector3(-0.45, 0.17, -1.15), Vector3(0, 0, PI * 0.5))
	_block(Vector3(wide * 1.7, 2.2, long * 2.0), at + Vector3(0, 1.1, 0), turn, true)


## El carro del mercader, con toldo a rayas, mostrador y género. Mira a +Z.
func _cart(at: Vector3) -> void:
	var cart := Node3D.new()
	cart.position = at
	add_child(cart)
	var planks := Forge.material({"base": Color("80582f"), "second": Color("3d2817"), "pattern": 4, "size": 7.0, "rough": 0.85, "depth": 0.4})
	for i in 5:
		_put(cart, _box(Vector3(2.7, 0.06, 0.25)), planks, Vector3(0, 0.86, -0.52 + i * 0.26))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			_put(cart, _box(Vector3(2.7, 0.17, 0.05)), planks, Vector3(0, 0.99 + i * 0.19, side * 0.64 if side < 0.0 else 0.64))
			if side > 0.0:
				break
		_put(cart, _box(Vector3(0.05, 0.36, 1.3)), planks, Vector3(side * 1.34, 1.06, 0))
		_wheel(cart, Vector3(side * 1.48, 0.56, -0.05))
	_put(cart, _beam(Vector3(-1.55, 0.56, -0.05), Vector3(1.55, 0.56, -0.05), 0.05), _wood)
	# Varas de tiro, apoyadas en el suelo.
	for z: float in [-0.45, 0.35]:
		_put(cart, _beam(Vector3(1.3, 0.84, z), Vector3(2.9, 0.06, z), 0.045), _wood)
	# Toldo: tiras de dos colores sobre cuatro palos, vencido por delante.
	var red := Forge.material({"base": Color("9c3b2e"), "second": Color("6b251f"), "pattern": 7, "size": 2.2, "rough": 1.0})
	var cream := Forge.material({"base": Color("d8c69c"), "second": Color("a08d66"), "pattern": 7, "size": 2.2, "rough": 1.0})
	for i in 10:
		var rows: Array[PackedVector3Array] = []
		for r in 9:
			var t := r / 8.0
			var row := PackedVector3Array()
			for c in 3:
				var x := -1.5 + (i + c * 0.5) * 0.3
				var y := lerpf(2.55, 2.12, t) - 0.10 * sin(t * PI) - 0.05 * sin((x + 1.5) / 3.0 * PI)
				row.append(Vector3(x, y, lerpf(-0.85, 1.05, t)))
			rows.append(row)
		# El faldón, en pico.
		var hem := PackedVector3Array()
		for c in 3:
			var top := rows[8][c]
			hem.append(top + Vector3(0, -0.26 if c == 1 else -0.15, 0.04))
		rows.append(hem)
		_put(cart, Forge.grid(rows), red if i % 2 == 0 else cream)
	for x: float in [-1.38, 1.38]:
		_put(cart, _beam(Vector3(x, 0.8, -0.62), Vector3(x, 2.52, -0.82), 0.035), _wood)
		_put(cart, _beam(Vector3(x, 0.8, 0.62), Vector3(x, 2.14, 1.0), 0.035), _wood)
	# Género: frascos, un farolillo, telas enrolladas y una espada apoyada.
	var glass := [Color("7be0a0"), Color("e07a5a"), Color("7aa8f0"), Color("d79bff")]
	for i in 6:
		var tone: Color = glass[i % 4]
		var jar := Forge.material({"base": tone.darkened(0.3), "second": tone, "pattern": 5, "size": 20.0, "rough": 0.15, "glow": tone, "glow_power": 0.5})
		var spot := Vector3(-1.1 + i * 0.2, 0.90, 0.30 + 0.14 * (i % 2))
		_put(cart, Forge.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.005), Vector2(0.065, 0.07), Vector2(0.028, 0.13), Vector2(0.03, 0.18), Vector2(0.0, 0.18)], 14), jar, spot)
		_put(cart, Forge.lathe([Vector2(0.022, 0.17), Vector2(0.022, 0.215), Vector2(0.0, 0.215)], 8), _wood, spot)
	var tones := [Color("3f5f7a"), Color("7a6a35"), Color("6a3f63")]
	for i in 3:
		var roll := Forge.material({"base": tones[i], "second": (tones[i] as Color).darkened(0.4), "pattern": 7, "size": 8.0, "rough": 1.0})
		_put(cart, Forge.lathe([Vector2(0.0, -0.4), Vector2(0.09, -0.4), Vector2(0.095, 0.0), Vector2(0.09, 0.4), Vector2(0.0, 0.4)], 12), roll, Vector3(0.7, 0.98 + (0.15 if i == 2 else 0.0), -0.28 + (i * 0.19 if i < 2 else 0.1)), Vector3(0, 0.1 * i, PI * 0.5))
	var blade := Forge.material({"base": Color("9aa0a8"), "second": Color("4c4a48"), "pattern": 7, "size": 20.0, "metal": 0.9, "rough": 0.35})
	_put(cart, Forge.blade([[0.0, 0.03, 0.03], [0.75, 0.024, 0.024], [0.9, 0.001, 0.001]], 0.008), blade, Vector3(1.05, 0.98, 0.52), Vector3(-0.35, 0, 0))
	_put(cart, _box(Vector3(0.2, 0.03, 0.04)), _iron, Vector3(1.05, 0.98, 0.52), Vector3(-0.35, 0, 0))
	var lamp := Forge.material({"base": Color("ffcf7a"), "glow": Color("ffb04a"), "glow_power": 2.5, "rough": 0.4, "pattern": 5, "second": Color("ff9a3a"), "size": 6.0})
	_put(cart, Forge.lathe([Vector2(0.0, -0.09), Vector2(0.06, -0.07), Vector2(0.075, 0.0), Vector2(0.06, 0.07), Vector2(0.0, 0.09)], 12), lamp, Vector3(-1.2, 1.86, 0.95))
	_put(cart, Forge.tube(PackedVector3Array([Vector3(-1.2, 1.94, 0.95), Vector3(-1.2, 2.14, 0.95)]), PackedFloat32Array([0.01]), 5), _rope)
	_block(Vector3(3.2, 2.4, 1.5), at + Vector3(0, 1.2, -0.05), 0.0, true)


func _wheel(parent: Node3D, at: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.47
	ring.outer_radius = 0.56
	ring.rings = 28
	ring.ring_segments = 8
	_put(parent, ring, _wood, at, Vector3(0, 0, PI * 0.5))
	for i in 5:
		var way := Vector3(0, cos(PI * i / 5.0), sin(PI * i / 5.0)) * 0.5
		_put(parent, _beam(at - way, at + way, 0.026, 6), _wood)
	_put(parent, Forge.lathe([Vector2(0.0, -0.10), Vector2(0.09, -0.09), Vector2(0.10, 0.0), Vector2(0.09, 0.09), Vector2(0.0, 0.10)], 12), _iron, at, Vector3(0, 0, PI * 0.5))


## Tronco tumbado para sentarse.
func _seat(at: Vector3, turn: float) -> void:
	var seat := Node3D.new()
	seat.position = at
	seat.rotation.y = turn
	add_child(seat)
	_put(seat, Forge.lathe([Vector2(0.20, -0.8), Vector2(0.23, -0.3), Vector2(0.215, 0.4), Vector2(0.225, 0.8)], 14), _wood, Vector3(0, 0.17, 0), Vector3(0, 0, PI * 0.5))
	var cut := Forge.material({"base": Color("c49a64"), "second": Color("8a6238"), "pattern": 7, "size": 9.0, "rough": 0.9})
	for side: float in [-1.0, 1.0]:
		_put(seat, Forge.lathe([Vector2(0.22, 0.0), Vector2(0.0, 0.006)], 14), cut, Vector3(side * 0.8, 0.17, 0), Vector3(0, 0, -side * PI * 0.5))
	_block(Vector3(1.6, 0.5, 0.45), at + Vector3(0, 0.25, 0), turn)


func _crate(at: Vector3, turn: float, size: float) -> void:
	var crate := Node3D.new()
	crate.position = at + Vector3(0, size * 0.5, 0)
	crate.rotation.y = turn
	add_child(crate)
	var light := Forge.material({"base": Color("94703f"), "second": Color("4d351c"), "pattern": 4, "size": 9.0, "rough": 0.9, "depth": 0.4})
	_put(crate, _box(Vector3.ONE * size * 0.93), light)
	for side: float in [-1.0, 1.0]:
		for up: float in [-1.0, 1.0]:
			var off := size * 0.455
			_put(crate, _box(Vector3(size, 0.09 * size + 0.02, 0.09 * size)), _wood, Vector3(0, up * off, side * off))
			_put(crate, _box(Vector3(0.09 * size, 0.09 * size + 0.02, size)), _wood, Vector3(side * off, up * off, 0))
			_put(crate, _box(Vector3(0.1 * size, size * 0.96, 0.1 * size)), _wood, Vector3(side * off, 0, up * off))
	if at.y < 0.1:
		_block(Vector3(size, 1.6, size), at + Vector3(0, 0.8, 0), turn)


func _sack(at: Vector3, size: float) -> void:
	var cloth := Forge.material({"base": Color("a58d63"), "second": Color("6e5b3c"), "pattern": 7, "size": 14.0, "rough": 1.0, "depth": 0.5})
	var profile := [Vector2(0.0, 0.0), Vector2(0.75, 0.03), Vector2(0.98, 0.45), Vector2(0.86, 1.05), Vector2(0.42, 1.45), Vector2(0.22, 1.55), Vector2(0.40, 1.78), Vector2(0.0, 1.66)]
	_put(self, Forge.lathe(profile.map(func(p: Vector2) -> Vector2: return p * size), 18, Vector2(1.0, 0.88)), cloth, at, Vector3(0.05, at.x, 0.04))
	_solid(_drum(size * 0.9), at + Vector3(0, 0.6, 0))


func _barrel(at: Vector3) -> void:
	_put(self, Forge.lathe([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.33, 0.25), Vector2(0.345, 0.42), Vector2(0.33, 0.6), Vector2(0.27, 0.84), Vector2(0.25, 0.84), Vector2(0.24, 0.79), Vector2(0.0, 0.79)], 20), _wood, at)
	for y: float in [0.14, 0.7]:
		var r := 0.315
		_put(self, Forge.lathe([Vector2(r, y - 0.03), Vector2(r + 0.012, y), Vector2(r, y + 0.03)], 20), _iron, at)
	_solid(_drum(0.34), at + Vector3(0, 0.6, 0))


func _drum(radius: float) -> CylinderShape3D:
	var drum := CylinderShape3D.new()
	drum.radius = radius
	drum.height = 1.4
	return drum


## Estandarte con la marca del micelio: una seta clara sobre verde.
func _banner(at: Vector3) -> void:
	_put(self, _beam(at + Vector3(0, -0.1, 0), at + Vector3(0, 3.5, 0), 0.05), _wood)
	_put(self, _beam(at + Vector3(-0.12, 3.25, 0.05), at + Vector3(0.95, 3.25, 0.05), 0.03), _wood)
	var green := Forge.material({"base": Color("2f5a48"), "second": Color("1b3a30"), "pattern": 7, "size": 2.0, "rough": 1.0})
	var pale := Forge.material({"base": Color("d9f0d8"), "rough": 1.0, "glow": Color("8dffb0"), "glow_power": 0.3, "pattern": 5, "second": Color("b9e6c4"), "size": 5.0})
	var hang := func(x: float, y: float, out: float) -> Vector3:
		return at + Vector3(x, y, 0.08 + 0.05 * sin(y * 4.0 + x * 5.0) + out)
	var rows: Array[PackedVector3Array] = []
	for r in 13:
		var row := PackedVector3Array()
		for c in 9:
			var u := c / 8.0
			var tail := 0.28 * absf(u * 2.0 - 1.0) if r == 12 else 0.0
			row.append(hang.call(0.08 + u * 0.82, 3.22 - r * 0.125 - tail, 0.0))
		rows.append(row)
	_put(self, Forge.grid(rows), green)
	for out: float in [0.012, -0.012]:
		var cap: Array[PackedVector3Array] = []
		for r in 6:
			var t := r / 5.0
			var row := PackedVector3Array()
			for c in 9:
				var u := c / 4.0 - 1.0
				row.append(hang.call(0.49 + u * 0.27 * sqrt(1.0 - pow(1.0 - t, 2.0) * 0.98), 2.92 - t * 0.26, out))
			cap.append(row)
		_put(self, Forge.grid(cap), pale)
		var stem: Array[PackedVector3Array] = []
		for r in 5:
			var row := PackedVector3Array()
			for c in 4:
				row.append(hang.call(0.49 + (c / 1.5 - 1.0) * (0.055 + 0.03 * r / 4.0), 2.66 - r * 0.075, out))
			stem.append(row)
		_put(self, Forge.grid(stem), pale)
