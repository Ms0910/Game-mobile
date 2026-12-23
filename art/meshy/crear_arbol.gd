extends SceneTree
## Guarda en assets/models/arboles/ el árbol que deja aligerar.mjs, a su tamaño y con el tronco en el centro.
## Las texturas tienen que estar ya importadas en assets/textures/arboles/<nombre>_color.png y _relieve.png.
## Ejecutar: godot --headless --path . -s res://art/meshy/crear_arbol.gd -- <malla.json> <nombre> <alto en metros>

## Lo que se hunde la base en el suelo, para que las raíces salgan de la tierra.
const SINK := 0.42
## A partir de qué error (en metros) vale cada versión simple: Godot cambia cuando ocupa menos de un píxel.
const LOD_ERROR := [0.03, 0.08]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var pos := _vectors(data["pos"])
	var box := AABB(pos[0], Vector3.ZERO)
	for p in pos:
		box = box.expand(p)
	var size := float(args[2]) / box.size.y
	# Centro del tronco: la media de lo que hay entre el 20 y el 40 % de la altura.
	var center := Vector3.ZERO
	var used := 0
	for p in pos:
		var h := (p.y - box.position.y) / box.size.y
		if h > 0.2 and h < 0.4:
			center += p
			used += 1
	center /= used
	center.y = box.position.y
	for i in pos.size():
		pos[i] = (pos[i] - center) * size - Vector3(0, SINK, 0)

	var uv := PackedVector2Array()
	for i in range(0, data["uv"].size(), 2):
		uv.append(Vector2(data["uv"][i], data["uv"][i + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = _vectors(data["normal"])
	arrays[Mesh.ARRAY_TANGENT] = PackedFloat32Array(data["tangent"])
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = _triangles(data["indices"])
	var lods := {}
	for i in LOD_ERROR.size():
		lods[LOD_ERROR[i]] = _triangles(data["lods"][i]["indices"])

	var textures := "res://assets/textures/arboles/%s_" % args[1]
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = load(textures + "color.png")
	bark.normal_enabled = true
	bark.normal_texture = load(textures + "relieve.png")
	bark.roughness = 0.95
	bark.metallic_specular = 0.25
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	mesh.surface_set_material(0, bark)
	DirAccess.make_dir_recursive_absolute("res://assets/models/arboles")
	var path := "res://assets/models/arboles/%s.res" % args[1]
	var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print(path, " ", error_string(err), " ", mesh.get_aabb())
	quit(0 if err == OK else 1)


func _vectors(flat: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, flat.size(), 3):
		out.append(Vector3(flat[i], flat[i + 1], flat[i + 2]))
	return out


## En glTF las caras giran al revés que en Godot.
func _triangles(flat: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(0, flat.size(), 3):
		out.append_array([int(flat[i]), int(flat[i + 2]), int(flat[i + 1])])
	return out
