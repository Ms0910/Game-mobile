extends SceneTree
## Guarda en assets/models/entorno/ los modelos del mapa que dejan aligerar.py y laminas.py, a su tamaño y con sus versiones de
## lejos. Las texturas tienen que estar ya en assets/textures/entorno/ e importadas.
## Ejecutar: godot --headless --path . -s res://art/meshy/crear_entorno.gd -- <carpeta con las salidas> [cuáles, con comas]

const OUT := "res://assets/models/entorno/"
const TEXTURES := "res://assets/textures/entorno/"
## `high`: alto en metros. `sink`: lo que se hunde. `trunk`: el centro es el del pie, no el de la caja. `turn`: giro. `hard`: el
## trozo macizo. `from` y `cards`: un arbusto se hace con esas láminas de la copa de ese árbol.
##  `leaves`: si lleva láminas; `light`, lo que se aclaran; `sway`, lo que las mueve el viento, y `through`, la luz que las atraviesa.
const LIST := {
	"abeto": {"high": 12.0, "sink": 0.25, "trunk": true, "hard": "abeto_tronco", "leaves": true, "sway": 0.10, "through": 0.35, "light": 2.1},
	"pino_alto": {"high": 13.0, "sink": 0.45, "trunk": true, "hard": "pino_alto_tronco", "leaves": true, "sway": 0.10, "through": 0.35, "light": 1.85},
	"frondoso": {"high": 10.5, "sink": 0.25, "trunk": true, "hard": "frondoso_tronco", "leaves": true, "sway": 0.13, "through": 0.45, "light": 1.75},
	"sauce": {"high": 8.5, "sink": 0.2, "trunk": true, "hard": "sauce_tronco", "leaves": true, "sway": 0.22, "through": 0.2},
	"arbol_viejo": {"high": 8.6, "sink": 0.3, "trunk": true, "hard": "arbol_viejo", "bright": 0.55},
	"roca": {"high": 1.1, "sink": 0.18, "hard": "roca", "bright": 0.8},
	"farola": {"high": 3.3, "sink": 0.12, "trunk": true, "hard": "farola", "turn": PI, "glow": 1, "power": 1.5, "metal": 0.6},
	"setas": {"high": 0.95, "sink": 0.10, "hard": "setas", "glow": 2, "power": 0.45},
	"puente": {"high": 4.6, "sink": 0.0, "hard": "puente", "bright": 0.7},
	"hoguera": {"high": 0.34, "sink": 0.03, "hard": "hoguera", "glow": 3, "power": 0.0},
	"arbusto": {"high": 1.7, "sink": 0.22, "leaves": true, "from": "frondoso", "cards": 26, "sway": 0.05, "through": 0.4, "light": 1.75},
	"enebro": {"high": 1.5, "sink": 0.20, "leaves": true, "from": "abeto", "cards": 24, "sway": 0.04, "through": 0.3, "light": 1.9},
	"mata_hojas": {"high": 0.95, "sink": 0.04, "leaves": true, "sway": 0.12, "through": 0.35, "grass": true},
	"mata_espigas": {"high": 1.25, "sink": 0.04, "leaves": true, "sway": 0.12, "through": 0.35, "grass": true},
	"hierba_alta": {"high": 1.4, "sink": 0.05, "leaves": true, "sway": 0.14, "through": 0.35, "grass": true},
}
## Error (m) desde el que cada lámina se queda en dos triángulos.
const FLAT := 0.10
## Y el error desde el que sale la versión simple de lo macizo. Godot cambia cuando ocupa menos de un píxel.
const FAR_ERROR := 0.05

var from := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	from = args[0]
	DirAccess.make_dir_recursive_absolute(OUT)
	for id: String in LIST:
		if args.size() < 2 or id in args[1].split(","):
			_make(id, LIST[id])
	quit()


func _make(id: String, plan: Dictionary) -> void:
	var hard := []
	var box := AABB()
	var cards := {}
	if plan.has("hard"):
		hard = _read(plan["hard"])
		for p: Vector3 in hard[Mesh.ARRAY_VERTEX]:
			box = AABB(p, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(p)
	if plan.has("leaves"):
		cards = JSON.parse_string(FileAccess.get_file_as_string("%s/%s_hojas.json" % [from, plan.get("from", id)]))
		if plan.has("cards"):
			cards = _bush(cards, plan["cards"])
		for p: Array in cards["v"]:
			var at := Vector3(p[0], p[1], p[2])
			box = AABB(at, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(at)
	var size: float = plan["high"] / box.size.y
	var middle := box.get_center()
	if plan.get("trunk", false):
		middle = _foot(hard[Mesh.ARRAY_VERTEX], box)
	if plan.has("grass"):
		middle = Vector3.ZERO
	middle.y = box.position.y
	var place := Transform3D(Basis(Vector3.UP, plan.get("turn", 0.0)).scaled(Vector3.ONE * size), Vector3(0, -plan["sink"], 0)) * Transform3D(Basis(), -middle)
	var mesh := ArrayMesh.new()
	var said := ""
	if hard:
		var near := _placed(hard, place, plan)
		var far := _placed(_read(plan["hard"] + "_lejos"), place, plan)
		# La de lejos va detrás, en los mismos vértices, y solo la usa su lista de triángulos.
		var first: int = near[Mesh.ARRAY_VERTEX].size()
		var simple := PackedInt32Array()
		for i: int in far[Mesh.ARRAY_INDEX]:
			simple.append(first + i)
		for part in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if near[part] != null:
				near[part] = near[part] + far[part]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, near, [], {FAR_ERROR: simple})
		mesh.surface_set_material(0, _hard_material(id, plan))
		said += "macizo %d triángulos, de lejos %d " % [near[Mesh.ARRAY_INDEX].size() / 3, simple.size() / 3]
	if cards:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for i in cards["v"].size():
			points.append(place * Vector3(cards["v"][i][0], cards["v"][i][1], cards["v"][i][2]))
			normals.append(Vector3(cards["n"][i][0], cards["n"][i][1], cards["n"][i][2]))
			uv.append(Vector2(cards["uv"][i][0], cards["uv"][i][1]))
			uv2.append(Vector2(cards["uv2"][i][0], cards["uv2"][i][1]))
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(cards["i"])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {} if plan.has("grass") else {FLAT: PackedInt32Array(cards["far"])})
		mesh.surface_set_material(mesh.get_surface_count() - 1, _leaf_material(id, plan))
		said += "láminas %d triángulos, de lejos %d " % [cards["i"].size() / 3, cards["far"].size() / 3]
	print(id, " ", error_string(ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)), " ", said, mesh.get_aabb())


## Un arbusto con unas cuantas láminas de la copa: se arriman al centro sin encoger, miran hacia fuera y se oscurecen por abajo.
func _bush(cards: Dictionary, many: int) -> Dictionary:
	# Cada lámina son nueve puntos seguidos. Lo que se arriman al centro, y lo que encogen.
	const CARD := 9
	const PULL := 0.30
	const SHRINK := 0.72
	var middles: Array[Vector3] = []
	var center := Vector3.ZERO
	for card in cards["v"].size() / CARD:
		var middle := Vector3.ZERO
		for k in CARD:
			var p: Array = cards["v"][card * CARD + k]
			middle += Vector3(p[0], p[1], p[2]) / CARD
		middles.append(middle)
		center += middle
	center /= middles.size()
	# Las de la mitad de arriba, bien repartidas: cada vez, la que mira más lejos de las ya cogidas.
	var picked: Array[int] = []
	while picked.size() < many:
		var best := -1
		var most := -1.0
		for card in middles.size():
			var way := (middles[card] - center).normalized()
			if card in picked or way.y < -0.25:
				continue
			var gap := 4.0
			for other in picked:
				gap = minf(gap, way.distance_to((middles[other] - center).normalized()))
			if gap > most:
				most = gap
				best = card
		picked.append(best)
	var out := {"v": [], "n": [], "uv": [], "uv2": [], "i": [], "far": []}
	var top := 0.0
	for card in picked:
		top = maxf(top, (middles[card] - center).y * PULL)
	for card in picked:
		var place := (middles[card] - center) * PULL
		for k in CARD:
			var i: int = card * CARD + k
			var p := place + (Vector3(cards["v"][i][0], cards["v"][i][1], cards["v"][i][2]) - middles[card]) * SHRINK
			var high := clampf(p.y / top * 0.5 + 0.4, 0.0, 1.0)
			var n := (p + Vector3(0, top * 0.6, 0)).normalized()
			out["v"].append([p.x, p.y, p.z])
			out["n"].append([n.x, n.y, n.z])
			out["uv"].append(cards["uv"][i])
			out["uv2"].append([high, lerpf(0.40, 1.0, high)])
	for part: String in ["i", "far"]:
		for i: float in cards[part]:
			var at := picked.find(int(i) / CARD)
			if at >= 0:
				out[part].append(at * CARD + int(i) % CARD)
	return out


## Centro del tronco: lo que hay cerca del pie, subiendo hasta encontrar bastantes puntos.
func _foot(points: PackedVector3Array, box: AABB) -> Vector3:
	var top := 0.18
	while true:
		var middle := Vector3.ZERO
		var used := 0
		for p in points:
			var h := (p.y - box.position.y) / box.size.y
			if h > 0.05 and h < top:
				middle += p
				used += 1
		if used > 30 or top > 1.0:
			return middle / maxi(used, 1)
		top += 0.04
	return Vector3.ZERO


func _placed(arrays: Array, place: Transform3D, plan: Dictionary) -> Array:
	var turn := place.basis.orthonormalized()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		points[i] = place * points[i]
		normals[i] = turn * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	if plan.get("glow", 0) == 1:
		_find_lamp(arrays, points)
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	return tool.commit_to_arrays()


func _read(file: String) -> Array:
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	doc.append_from_file("%s/%s.glb" % [from, file], state)
	var mesh := state.meshes[0].mesh
	return mesh.get_surface_arrays(0)


## El farolillo es lo que cuelga lejos del poste: ahí UV2.x vale 1. De paso, dice dónde queda la luz.
func _find_lamp(arrays: Array, points: PackedVector3Array) -> void:
	var uv2 := PackedVector2Array()
	var low := Vector3.INF
	var high := -Vector3.INF
	for p in points:
		var inside := p.x > 0.6 and p.y > 1.7 and p.y < 2.75
		uv2.append(Vector2(1.0 if inside else 0.0, 0.0))
		if inside:
			low = low.min(p)
			high = high.max(p)
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	print("farolillo: ", low, " ", high, " centro ", (low + high) / 2.0)


func _hard_material(id: String, plan: Dictionary) -> Material:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/entorno.gdshader")
	var base: String = TEXTURES + plan["hard"]
	m.set_shader_parameter("color", load(base + "_color.jpg"))
	m.set_shader_parameter("relief", load(base + "_relieve.jpg"))
	if ResourceLoader.exists(base + "_orm.jpg"):
		m.set_shader_parameter("orm", load(base + "_orm.jpg"))
	m.set_shader_parameter("bright", plan.get("bright", 1.0))
	if plan.get("trunk", false):
		m.set_shader_parameter("melt", Vector2(1.5, 3.5))
	m.set_shader_parameter("glow", plan.get("glow", 0))
	m.set_shader_parameter("power", plan.get("power", 1.0))
	m.set_shader_parameter("metal", plan.get("metal", 0.0))
	return _keep(m, id)


func _leaf_material(id: String, plan: Dictionary) -> Material:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/follaje.gdshader")
	m.set_shader_parameter("leaf", load(TEXTURES + str(plan.get("from", id)) + "_hojas.webp"))
	m.set_shader_parameter("cut", 0.35)
	m.set_shader_parameter("sway", plan["sway"])
	m.set_shader_parameter("through", plan["through"])
	m.set_shader_parameter("bright", plan.get("light", 1.0))
	m.set_shader_parameter("near_only", 34.0 if plan.has("grass") else 0.0)
	if plan.has("grass"):
		m.set_shader_parameter("melt", Vector2.ZERO)
	elif plan.has("cards"):
		m.set_shader_parameter("melt", Vector2(0.8, 2.2))
	return _keep(m, id + "_hojas")


## El material va en su propio archivo, para retocarlo sin rehacer la malla.
func _keep(m: Material, id: String) -> Material:
	var path := OUT + id + ".tres"
	ResourceSaver.save(m, path)
	m.take_over_path(path)
	return m
