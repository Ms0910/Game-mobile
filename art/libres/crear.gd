extends SceneTree
## Pasa al juego los modelos libres que baja preparar.py: junta piezas, las pone a su tamaño, hace sus versiones de lejos y apunta con
## qué se choca y qué alumbra, como las de art/ciudad/. Las texturas tienen que estar ya importadas.
## Ejecutar: godot --headless --path . -s res://art/libres/crear.gd -- <carpeta de preparar.py> [cuáles, con comas]

const OUT := "res://assets/models/ciudad/"
const TEXTURES := "res://assets/textures/libres/"
const FORT := "modular_fort_01/modular_fort_01_"
## Un muro del fuerte viene a lo largo de Z; aquí, a lo ancho y con la cara buena hacia delante (+Z).
const ACROSS := -PI * 0.5
const COLD := Color(0.42, 0.62, 1.0)

## Cada pieza se hace con partes: [archivo/malla («*»: todas), dónde, giro (grados), tamaño]. Cada parte se apoya en su punto más bajo,
## centrada. `high`: alto de la pieza (m), si hay que cambiarlo. `solid`: con qué parte de su caja se choca (0: con nada), o lista de
## [centro, medidas, giro]. `glows`: [dónde, cuánta luz, de qué color si no es cálida], en metros de la pieza. `sink`: lo que se hunde. `skip`: cuántas versiones de cerca se saltan (lo que va a cientos).
var PIECES := {
	"liria_piedra": {"parts": [["gothic_statue/*"]], "solid": 0.6, "glows": [[Vector3(0.0, 0.95, 1.05), 2.6, COLD], [Vector3(-0.75, 1.3, 0.75), 2.0, COLD]]},
	"transi": {"parts": [["DeChalon"]], "high": 2.3, "solid": 0.8},
	"doliente": {"parts": [["Penelope"]], "high": 1.9, "solid": 0.85},
	"guardiana": {"parts": [["Athena"]], "high": 2.2, "solid": 0.8},
	"pilastra": {"parts": [["Column03"]], "high": 1.5, "solid": 0.8},
	"busto_1": {"parts": [["Plato"]], "high": 0.85, "solid": 0.0},
	"busto_2": {"parts": [["EpicMetro"]], "high": 0.85, "solid": 0.0},
	"puerta_difuntos": {"parts": [
		[FORT + "wall_walkway_corner_02", Vector3(-4.9, -0.6, 0), Vector3.ZERO, 0.92], [FORT + "wall_walkway_corner_02", Vector3(4.9, -0.6, 0), Vector3(0, 90, 0), 0.92],
		["DeChalon", Vector3(-4.9, 5.85, 0), Vector3(0, 14, 0), "4.6"], ["DeChalon", Vector3(4.9, 5.85, 0), Vector3(0, -14, 0), "4.6"],
		["large_iron_gate/large_iron_gate_left_door", Vector3(-3.55, 0.05, -2.75), Vector3(0, 82, 0), 1.95],
		["large_iron_gate/large_iron_gate_right_door", Vector3(3.35, -0.12, -2.7), Vector3(0, -74, 4), 1.95]],
		"solid": [[Vector3(-4.9, 2.6, 0), Vector3(2.4, 6.0, 2.4), 0.0], [Vector3(4.9, 2.6, 0), Vector3(2.4, 6.0, 2.4), 0.0]], "glows": [[Vector3(-3.3, 1.2, 1.2), 1.6], [Vector3(3.3, 1.2, 1.2), 1.6]]},
	"torre_muerta": {"parts": [[FORT + "tower_round"]], "solid": 0.86},
	"tumba": {"parts": [[FORT + "wall_thin_gate_01", Vector3.ZERO, Vector3(0, -90, 0), 1.5], [FORT + "wall_thin_straight_03", Vector3(0, 0, -4.5), Vector3(0, -90, 0), 1.4],
		["large_castle_door/large_castle_door_frame", Vector3(0, 0.1, 0.9), Vector3.ZERO, 2.6], ["large_castle_door/large_castle_door_left", Vector3(1.24, 0.1, 0.9), Vector3.ZERO, 2.6],
		["large_castle_door/large_castle_door_right", Vector3(-1.65, 0.1, 1.95), Vector3(0, -58, 0), 2.6]], "solid": 0.98},
	"muro_1": {"parts": [[FORT + "wall_thin_straight_01", Vector3.ZERO, Vector3(0, -90, 0)]], "solid": 0.96},
	"muro_2": {"parts": [[FORT + "wall_thin_straight_02", Vector3.ZERO, Vector3(0, -90, 0)]], "solid": 0.96},
	"muro_corto_1": {"parts": [[FORT + "wall_thin_straight_03", Vector3.ZERO, Vector3(0, -90, 0)]], "solid": 0.96},
	"muro_corto_2": {"parts": [[FORT + "wall_thin_straight_04", Vector3.ZERO, Vector3(0, -90, 0)]], "solid": 0.96},
	"muro_puerta": {"parts": [[FORT + "wall_thin_gate_01", Vector3.ZERO, Vector3(0, -90, 0)]], "solid": "gate"},
	"arcada": {"parts": [[FORT + "wall_walkway_straight_01", Vector3.ZERO, Vector3(0, -90, 0)]], "solid": 0.9},
	"pilar": {"parts": [[FORT + "wall_walkway_corner_02"]], "solid": 0.96},
	"farallon_1": {"parts": [["rock_face_01/*"]], "solid": 0.6},
	"farallon_2": {"parts": [["rock_face_02/*"]], "solid": 0.6},
	"penasco": {"parts": [["namaqualand_cliff_01/*"]], "solid": 0.6},
	"tronco_caido": {"parts": [["dead_tree_trunk_02/*"]], "solid": 0.7},
	"tocon_1": {"parts": [["tree_stump_01/*"]], "solid": 0.0, "sink": 0.12},
	"tocon_2": {"parts": [["tree_stump_02/*"]], "solid": 0.0, "sink": 0.12},
	"candelabro": {"parts": [["brass_candleholders/brass_candleholder_03"]], "high": 1.75, "solid": 0.0, "glows": [[Vector3(0, 1.75, 0), 1.6]]},
	"candelabro_bajo": {"parts": [["brass_candleholders/brass_candleholder_02"]], "high": 0.62, "solid": 0.0, "glows": [[Vector3(0, 0.66, 0), 0.8]]},
	"quinque": {"parts": [["Lantern_01/*"]], "high": 0.42, "solid": 0.0, "glows": [[Vector3(0, 0.16, 0), 1.0]]},
	"estoque": {"skip": 1, "parts": [["antique_estoc/*", Vector3(0, -0.34, 0), Vector3(180, 0, 0)]], "solid": 0.0},
	"escudo_guardia": {"skip": 1, "parts": [["kite_shield/*", Vector3(0, -0.12, 0), Vector3(-17, 0, 6)]], "solid": 0.0},
	"martillo_guardia": {"parts": [["ornate_war_hammer/*", Vector3(0, -0.10, 0), Vector3(176, 0, 5), 1.35]], "solid": 0.0},
	"pala": {"parts": [["rusted_spade_01/*", Vector3(0, -0.16, 0), Vector3(-6, 0, 9), 1.15]], "solid": 0.0},
	"arcon": {"parts": [["treasure_chest/*"]], "solid": 0.9},
	"reloj_parado": {"parts": [["vintage_grandfather_clock_01/*"]], "solid": 0.85},
	"rueca": {"parts": [["spinning_wheel_01/*"]], "solid": 0.0},
	"banco_misa": {"parts": [["painted_wooden_bench/*"]], "solid": 0.0},
	"busto_3": {"parts": [["marble_bust_01/*"]], "high": 0.85, "solid": 0.0},
}

var _from := ""
var _scenes := {}
var _looks := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_from = args[0]
	for id: String in PIECES:
		if args.size() < 2 or id in args[1].split(","):
			_make(id, PIECES[id])
	quit()


func _make(id: String, plan: Dictionary) -> void:
	# Por material: un solo trozo cada uno.
	var tools := {}
	var box := AABB()
	for part: Array in plan["parts"]:
		var bits := _read(part[0])
		var turn: Vector3 = part[2] if part.size() > 2 else Vector3.ZERO
		var basis := Basis.from_euler(turn * PI / 180.0)
		var raw := _box(bits, Transform3D(basis, Vector3.ZERO))
		var size := 1.0
		if part.size() > 3:
			# Entre comillas, el alto en metros.
			size = float(part[3]) / raw.size.y if part[3] is String else float(part[3])
		var foot := Vector3(raw.get_center().x, raw.position.y, raw.get_center().z)
		var place := Transform3D(basis.scaled(Vector3.ONE * size), -foot * size + (part[1] if part.size() > 1 else Vector3.ZERO))
		for bit: Array in bits:
			var tool: SurfaceTool = tools.get_or_add(bit[2], SurfaceTool.new())
			tool.append_from(bit[0], bit[3], place * (bit[1] as Transform3D))
		var now := _box(bits, place)
		box = now if box.size == Vector3.ZERO else box.merge(now)
	var scale: float = plan["high"] / box.size.y if plan.has("high") else 1.0
	var rough := ImporterMesh.new()
	for look: Material in tools:
		var arrays: Array = (tools[look] as SurfaceTool).commit_to_arrays()
		if scale != 1.0 or plan.has("sink"):
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				points[i] = points[i] * scale - Vector3(0, plan.get("sink", 0.0), 0)
			arrays[Mesh.ARRAY_VERTEX] = points
		for spare in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			arrays[spare] = null
		rough.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, look)
	rough.generate_lods(25.0, 60.0, [])
	rough = _lighter(rough, plan.get("skip", 0))
	var mesh := rough.get_mesh()
	box = mesh.get_aabb()
	var solids := []
	if plan["solid"] is Array:
		solids = plan["solid"]
	elif plan["solid"] is String:
		solids = _jambs(mesh)
	elif plan["solid"] > 0.0:
		solids = [[box.get_center(), Vector3(box.size.x * plan["solid"], box.size.y, box.size.z * plan["solid"]), 0.0]]
	mesh.set_meta("solids", solids)
	mesh.set_meta("glows", plan.get("glows", []))
	var said := []
	for i in rough.get_surface_count():
		said.append("%d%s" % [rough.get_surface_arrays(i)[Mesh.ARRAY_INDEX].size() / 3, range(rough.get_surface_lod_count(i)).map(func(k: int) -> int: return rough.get_surface_lod_indices(i, k).size() / 3)])
	print("%-18s %s  %s  %s" % [id, error_string(ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)), box.size.snappedf(0.01), " ".join(said)])


## La misma pieza, empezando por una de sus versiones de más lejos.
func _lighter(rough: ImporterMesh, skip: int) -> ImporterMesh:
	if skip == 0:
		return rough
	var out := ImporterMesh.new()
	for i in rough.get_surface_count():
		var arrays := rough.get_surface_arrays(i)
		var first := mini(skip, rough.get_surface_lod_count(i)) - 1
		var lods := {}
		for k in rough.get_surface_lod_count(i):
			if k == first:
				arrays[Mesh.ARRAY_INDEX] = rough.get_surface_lod_indices(i, k)
			elif k > first:
				lods[rough.get_surface_lod_size(i, k)] = rough.get_surface_lod_indices(i, k)
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, rough.get_surface_material(i))
	return out


## Los dos lados de un muro con un paso en medio: el hueco es lo que queda libre a la altura del pecho.
func _jambs(mesh: Mesh) -> Array:
	var box := mesh.get_aabb()
	var faces := mesh.get_faces()
	var open := []
	for i in 80:
		var x := box.position.x + box.size.x * (i + 0.5) / 80.0
		var hit := false
		for k in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(Vector3(x, 1.4, box.position.z - 1.0), Vector3(x, 1.4, box.end.z + 1.0), faces[k], faces[k + 1], faces[k + 2]) != null:
				hit = true
				break
		if not hit:
			open.append(x)
	var from: float = open.min()
	var to: float = open.max()
	print("  paso de %.2f a %.2f" % [from, to])
	var out := []
	for side: Array in [[box.position.x, from], [to, box.end.x]]:
		out.append([Vector3((side[0] + side[1]) * 0.5, box.size.y * 0.5, box.get_center().z), Vector3(side[1] - side[0], box.size.y, box.size.z * 0.96), 0.0])
	return out


func _box(bits: Array, by: Transform3D) -> AABB:
	var out := AABB()
	for bit: Array in bits:
		for p: Vector3 in (bit[0] as Mesh).surface_get_arrays(bit[3])[Mesh.ARRAY_VERTEX]:
			var at := by * (bit[1] as Transform3D) * p
			out = AABB(at, Vector3.ZERO) if out == AABB() else out.expand(at)
	return out


## Los trozos de un archivo: [malla, dónde está, material, cuál de sus superficies].
func _read(what: String) -> Array:
	var file := what.get_slice("/", 0)
	var only := what.get_slice("/", 1) if "/" in what else "*"
	var scanned := FileAccess.file_exists("%s/ThreeDScans/Assets/ThreeDScans/%s/%s.fbx" % [_from, file, file])
	if not _scenes.has(file):
		var doc: GLTFDocument = FBXDocument.new() if scanned else GLTFDocument.new()
		var state: GLTFState = FBXState.new() if scanned else GLTFState.new()
		doc.append_from_file("%s/ThreeDScans/Assets/ThreeDScans/%s/%s.fbx" % [_from, file, file] if scanned else "%s/ph/%s/%s.gltf" % [_from, file, file], state)
		_scenes[file] = doc.generate_scene(state)
		root.add_child(_scenes[file])
	var out := []
	for node: MeshInstance3D in (_scenes[file] as Node).find_children("*", "MeshInstance3D", true, false):
		if only != "*" and node.name != only:
			continue
		for i in node.mesh.get_surface_count():
			out.append([node.mesh, _place(node), _scan_look(file.to_lower()) if scanned else _look(node.mesh.surface_get_material(i)), i])
	assert(not out.is_empty(), what)
	return out


static func _place(node: Node3D) -> Transform3D:
	var at := node.transform
	var up := node.get_parent()
	while up is Node3D:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at


## El mismo material del modelo, con las texturas importadas del juego.
func _look(old: StandardMaterial3D) -> Material:
	var id := old.resource_name
	if _looks.has(id):
		return _looks[id]
	var look := StandardMaterial3D.new()
	look.cull_mode = old.cull_mode
	look.albedo_color = old.albedo_color
	look.albedo_texture = _texture(id + "_color")
	look.metallic = old.metallic
	look.roughness = old.roughness
	var orm := _texture(id + "_orm")
	if orm:
		look.roughness_texture = orm
		look.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		if old.metallic > 0.0:
			look.metallic_texture = orm
			look.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		if not "marble_bust" in id and not "shield" in id:
			# En esos dos ese canal no trae los rincones.
			look.ao_enabled = true
			look.ao_texture = orm
			look.ao_light_affect = 0.3
	var relief := _texture(id + "_relieve")
	if relief:
		look.normal_enabled = true
		look.normal_texture = relief
	look.metallic_specular = 0.35
	if "shield" in id or "estoc" in id or "war_hammer" in id:
		# De noche un metal del todo solo refleja negro: que les dé algo la luna.
		look.metallic = 0.1 if "shield" in id else 0.45
	if "gothic_statue" in id:
		# Mármol claro: tiene que verse de lejos a la luz de la luna.
		look.albedo_color = Color(1.7, 1.75, 1.9)
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if "flame" in id:
		# La llama, encendida; lo negro de alrededor no se ve.
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(2.6, 1.9, 1.1)
	elif "glass" in id:
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(1.0, 0.72, 0.36, 0.75) if "Lantern" in id else Color(0.6, 0.65, 0.7, 0.16)
		look.albedo_texture = null
		look.roughness = 0.08
		look.roughness_texture = null
		if "Lantern" in id:
			look.emission_enabled = true
			look.emission = Color(1.0, 0.58, 0.24)
			look.emission_energy_multiplier = 1.6
	elif "candles" in id:
		look.backlight_enabled = true
		look.backlight = Color(0.5, 0.35, 0.2)
	return _keep(id, look)


func _scan_look(id: String) -> Material:
	if _looks.has(id):
		return _looks[id]
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/escultura.gdshader")
	look.set_shader_parameter("stone", load("res://assets/textures/ciudad/roca_color.webp"))
	look.set_shader_parameter("grain", load("res://assets/textures/ciudad/ruido.webp"))
	look.set_shader_parameter("relief", _texture(id + "_relieve"))
	look.set_shader_parameter("orm", _texture(id + "_orm"))
	return _keep(id, look)


func _texture(id: String) -> Texture2D:
	var path := TEXTURES + id + ".webp"
	return load(path) if ResourceLoader.exists(path) else null


func _keep(id: String, look: Material) -> Material:
	var path := OUT + "libre_%s.tres" % id
	ResourceSaver.save(look, path)
	_looks[id] = load(path)
	return _looks[id]
