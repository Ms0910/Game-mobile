class_name Buildings
extends Node3D
## Todo lo construido del mapa: la ciudad (City) y los sitios con historia de los caminos (Landmarks). Aquí se pone cada pieza en su
## sitio, con lo que choca y lo que alumbra. Los modelos los hace art/ciudad/crear_ciudad.gd; los de colecciones libres,
## art/libres/crear.gd.

## Las construcciones cerradas, que tapan lo de detrás.
const HIDES := ["casa_", "posada", "capilla", "campanario", "fragua", "torre", "muralla"]
const DIR := "res://assets/models/ciudad/%s.res"
## Hasta dónde se ve cada pieza según lo que mide en diagonal (m): [desde qué tamaño, hasta dónde].
const SEEN := [[18.0, 1400.0], [9.0, 520.0], [4.0, 230.0], [2.0, 130.0], [0.0, 80.0]]
## Lado de las casillas en las que se busca si algo pisa a algo (m).
const CELL := 16.0
const WARM := Color(1.0, 0.60, 0.26)
## Vueltas por segundo de las aspas del molino.
const SAILS := 0.045

static var _all: Array[Dictionary] = []
## Por casilla, las plantas de lo que hay: [inversa de su sitio, medio ancho, medio fondo].
static var _cells := {}
static var _meshes := {}

var _spinning: Array[Node3D] = []
var _dyed := {}


## Una pieza: qué es, dónde (sobre el suelo), hacia dónde mira (0: al sur, +z) y lo que cambia: «size», «burnt» (0 a 1), «wash» (tono
## del yeso), «sink» (m que se hunde), «lean» (rad), «high» (m por encima del suelo), «afloat» (se mide desde el agua de la ciénaga).
static func piece(id: String, at: Vector2, turn := 0.0, more := {}) -> Dictionary:
	var it := {"id": id, "at": at, "turn": turn}
	it.merge(more)
	return it


static func all() -> Array[Dictionary]:
	if _all.is_empty():
		_all.append_array(City.plan())
		_all.append_array(Landmarks.plan())
		for it in _all:
			it["where"] = _settle(it)
			for one: Array in mesh(it["id"]).get_meta("solids", []):
				_mark(it["where"], one)
	return _all


static func mesh(id: String) -> Mesh:
	# Se guardan: si no, se volverían a leer del disco cada vez.
	if not _meshes.has(id):
		_meshes[id] = load(DIR % id)
	return _meshes[id]


## Se apoya en lo más bajo que pisa: así no queda ninguna esquina en el aire.
static func _settle(it: Dictionary) -> Transform3D:
	var at: Vector2 = it["at"]
	var size: float = it.get("size", 1.0)
	var basis := Basis(Vector3.UP, it["turn"])
	var low := Terrain.height(at.x, at.y)
	if it.get("afloat", false):
		low = Terrain.WATER
	elif not it.has("high"):
		for one: Array in mesh(it["id"]).get_meta("solids", []):
			for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				var p: Vector3 = basis * ((one[0] as Vector3) + Basis(Vector3.UP, one[2]) * Vector3(corner.x * one[1].x, 0, corner.y * one[1].z)) * size
				low = minf(low, Terrain.height(at.x + p.x, at.y + p.z))
	basis = basis * Basis(Vector3.BACK, it.get("lean", 0.0))
	return Transform3D(basis.scaled(Vector3.ONE * size), Vector3(at.x, low - float(it.get("sink", 0.0)) + float(it.get("high", 0.0)), at.y))


static func _mark(where: Transform3D, solid: Array) -> void:
	var there := where * Transform3D(Basis(Vector3.UP, solid[2]), solid[0])
	var half: Vector3 = solid[1] * 0.5
	var reach := Vector2(half.x, half.z).length() * where.basis.get_scale().x
	var one := [there.affine_inverse(), half.x, half.z]
	for j in range(floori((there.origin.z - reach) / CELL), floori((there.origin.z + reach) / CELL) + 1):
		for i in range(floori((there.origin.x - reach) / CELL), floori((there.origin.x + reach) / CELL) + 1):
			_cells.get_or_add(Vector2i(i, j), []).append(one)


## Si ahí, o a menos de `margin` metros, hay algo construido.
static func covers(x: float, z: float, margin := 0.0) -> bool:
	all()
	for one: Array in _cells.get(Vector2i(floori(x / CELL), floori(z / CELL)), []):
		var p: Vector3 = (one[0] as Transform3D) * Vector3(x, 0, z)
		if absf(p.x) < one[1] + margin and absf(p.z) < one[2] + margin:
			return true
	return false


## Todo lo que alumbra, para Lamps: [dónde, cuánta].
static func glows() -> Array:
	var out := []
	for it in all():
		if it.get("dark", false):
			continue
		for one: Array in mesh(it["id"]).get_meta("glows", []):
			out.append([(it["where"] as Transform3D) * (one[0] as Vector3), one[1], one[2] if one.size() > 2 else WARM])
	return out


func _ready() -> void:
	for it in all():
		var shape := mesh(it["id"])
		var node := MeshInstance3D.new()
		node.mesh = shape
		node.transform = it["where"]
		var long := shape.get_aabb().size.length() * float(it.get("size", 1.0))
		for step: Array in SEEN:
			if long >= step[0]:
				node.visibility_range_end = step[1]
				node.visibility_range_end_margin = step[1] * 0.08
				break
		if long < 2.0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for key: String in ["burnt", "wash"]:
			if not it.has(key):
				continue
			if RenderingServer.get_current_rendering_method() == "gl_compatibility":
				_dye(node, key, it[key])
			else:
				node.set_instance_shader_parameter(key, it[key])
		add_child(node)
		if it.get("spins", false):
			_spinning.append(node)
		_fence(shape, it["where"])
		if HIDES.any(func(id: String) -> bool: return (it["id"] as String).begins_with(id)):
			_cover(shape, it["where"], not (it["id"] as String).begins_with("muralla") and not it["id"] in ["torre", "campanario"])


## Lo mismo con OpenGL: materiales aparte, uno por cada tono, que comparten todas las piezas que lo llevan.
func _dye(node: MeshInstance3D, key: String, to: Variant) -> void:
	if key == "burnt":
		to = snappedf(to, 0.25)
	for i in node.mesh.get_surface_count():
		var old := node.get_active_material(i) as ShaderMaterial
		if old == null or not old.shader.resource_path.get_file() in ["obra.gdshader", "tela.gdshader"]:
			continue
		var id := [old, key, to]
		if not _dyed.has(id):
			_dyed[id] = old.duplicate()
			_dyed[id].set_shader_parameter(key, to)
		node.set_surface_override_material(i, _dyed[id])


## Lo macizo tapa lo que tiene detrás: lo que no se ve, no se dibuja. Algo más pequeño que la obra, para no comerse nada de más.
func _cover(shape: Mesh, where: Transform3D, roofed: bool) -> void:
	for one: Array in shape.get_meta("solids", []):
		var size: Vector3 = one[1]
		if minf(size.x, size.z) < 1.4 or size.y < 2.5:
			continue
		# Hasta el alero: por encima, el tejado se va estrechando.
		var top := minf((one[0] as Vector3).y + size.y * 0.34, 7.0 if roofed else 100.0)
		var box := BoxOccluder3D.new()
		box.size = Vector3(size.x * 0.88, top + 0.5, size.z * 0.88)
		var node := OccluderInstance3D.new()
		node.occluder = box
		node.transform = where * Transform3D(Basis(Vector3.UP, one[2]), Vector3(one[0].x, (top - 0.5) * 0.5, one[0].z))
		add_child(node)


## Con lo que se choca. Para también a la cámara y a los disparos.
func _fence(shape: Mesh, where: Transform3D) -> void:
	var solids: Array = shape.get_meta("solids", [])
	if solids.is_empty():
		return
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WALLS | Layers.CAMERA | Layers.SHOTS
	var size := where.basis.get_scale().x
	body.transform = where.orthonormalized()
	for one: Array in solids:
		var box := BoxShape3D.new()
		box.size = (one[1] as Vector3) * size
		var part := CollisionShape3D.new()
		part.shape = box
		part.transform = Transform3D(Basis(Vector3.UP, one[2]), (one[0] as Vector3) * size)
		body.add_child(part)
	add_child(body)


func _process(delta: float) -> void:
	for node in _spinning:
		node.rotate_object_local(Vector3.BACK, delta * TAU * SAILS)
