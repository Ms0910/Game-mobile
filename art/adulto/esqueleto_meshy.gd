extends SceneTree
## Pasa al juego el esqueleto arquero de Meshy. En dos veces:
##   godot --headless --path . -s res://art/adulto/esqueleto_meshy.gd -- huesos <huesos.txt>
##   godot --headless --path . -s res://art/adulto/esqueleto_meshy.gd -- <salida de art/meshy/esqueleto.py>
## La primera saca los huesos del cuerpo «hombre» en reposo (y, de cada mano, por dónde coge el arco), que es lo que pide
## esqueleto.py. Antes de la segunda hay que copiar sus texturas a assets/textures/enemigos/esqueleto_*.png e importarlas. Deja
## assets/models/enemigos/esqueleto.res (con su Skin en «piel») y esqueleto_arco.res (con los nudos de la cuerda en «cuerda»).
const BODY := "res://assets/models/adulto/hombre.scn"
const OUT := "res://assets/models/enemigos/%s.res"
const TEXTURE := "res://assets/textures/enemigos/esqueleto_%s.png"


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "huesos":
		_bones(a[1])
	else:
		_import(a[0])
	quit()


static func _row(v: Vector3) -> String:
	return " %.7f %.7f %.7f" % [v.x, v.y, v.z]


func _bones(path: String) -> void:
	var model := AdultModel.new()
	model._build(Node3D.new())
	var skeleton := model.get("_skeleton") as Skeleton3D
	var f := FileAccess.open(path, FileAccess.WRITE)
	for i in skeleton.get_bone_count():
		var rest := skeleton.get_bone_global_rest(i)
		var line := skeleton.get_bone_name(i) + _row(rest.origin) + _row(rest.basis.x) + _row(rest.basis.y) + _row(rest.basis.z)
		for side: String in ["Left", "Right"]:
			if skeleton.get_bone_name(i) == "mixamorig_%sHand" % side:
				var hold: Transform3D = rest * model._grip(side, AdultModel.HANDLE_TILT["arco"])
				line += _row(hold.origin) + _row(hold.basis.x) + _row(hold.basis.y) + _row(hold.basis.z)
		f.store_line(line)
	model.free()


func _import(from: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEXTURE % "color")
	mat.normal_enabled = true
	mat.normal_texture = load(TEXTURE % "relieve")
	var orm: Texture2D = load(TEXTURE % "orm")
	mat.roughness_texture = orm
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = 0.75
	mat.metallic_texture = orm
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = load(TEXTURE % "luz")
	mat.emission_energy_multiplier = 2.5
	var weights := FileAccess.get_file_as_bytes(from + ".pesos").to_float32_array()
	var mesh := _mesh(from + "_cuerpo", mat, weights)
	# De la postura del modelo al reposo de cada hueso.
	var body := (load(BODY) as PackedScene).instantiate()
	var skeleton := body.get_node("Skeleton3D") as Skeleton3D
	var skin := Skin.new()
	for line in FileAccess.get_file_as_string(from + ".pasos").strip_edges().split("\n"):
		var part := line.strip_edges().split(" ")
		var v: Array[float] = []
		for i in range(1, part.size()):
			v.append(float(part[i]))
		var step := Transform3D(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8]), Vector3(v[9], v[10], v[11]))
		skin.add_named_bind(part[0], skeleton.get_bone_global_rest(skeleton.find_bone(part[0])).affine_inverse() * step)
	body.free()
	mesh.set_meta("piel", skin)
	_save(mesh, "esqueleto")
	var bow := _mesh(from + "_arco", mat, PackedFloat32Array())
	var knots := FileAccess.get_file_as_string(from + ".cuerda").split_floats(" ")
	bow.set_meta("cuerda", PackedVector3Array([Vector3(knots[0], knots[1], knots[2]), Vector3(knots[3], knots[4], knots[5])]))
	_save(bow, "esqueleto_arco")


func _mesh(from: String, mat: Material, skin: PackedFloat32Array) -> ArrayMesh:
	var raw := FileAccess.get_file_as_bytes(from + ".verts").to_float32_array()
	var tris := FileAccess.get_file_as_bytes(from + ".tris").to_int32_array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in raw.size() / 8:
		st.set_normal(Vector3(raw[i * 8 + 3], raw[i * 8 + 4], raw[i * 8 + 5]))
		st.set_uv(Vector2(raw[i * 8 + 6], raw[i * 8 + 7]))
		st.add_vertex(Vector3(raw[i * 8], raw[i * 8 + 1], raw[i * 8 + 2]))
	# Godot tiene la cara delantera al revés que Blender.
	for t in range(0, tris.size(), 3):
		st.add_index(tris[t])
		st.add_index(tris[t + 2])
		st.add_index(tris[t + 1])
	st.generate_tangents()
	# Los ocho huesos, aparte: SurfaceTool los deja en cuatro.
	var arrays := st.commit_to_arrays()
	var flags := 0
	if not skin.is_empty():
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for i in raw.size() / 8:
			for k in 8:
				bones.append(int(skin[i * 16 + k]))
				weights.append(skin[i * 16 + 8 + k])
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	mesh.surface_set_material(0, mat)
	return mesh


func _save(mesh: ArrayMesh, id: String) -> void:
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	print(id, ": ", mesh.get_aabb(), ", ", error_string(ResourceSaver.save(mesh, OUT % id, ResourceSaver.FLAG_COMPRESS)))
