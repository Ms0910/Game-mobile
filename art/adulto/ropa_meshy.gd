extends SceneTree
## Pasa al juego una prenda que saca art/meshy/vestir.py:
##   godot --headless --path . -s res://art/adulto/ropa_meshy.gd -- <salida de vestir.py> <hombre|mujer> <objeto>
## Antes hay que copiar sus texturas a assets/textures/equipo/<objeto>_<sexo>_*.png e importarlas. Deja
## assets/models/equipo/<objeto>_<sexo>.res y _grande.res: van con la Skin del cuerpo, y llevan en «suela» lo que
## bajan de los pies (m), en «espalda» hasta dónde llega por detrás y en «tapa» la máscara de la piel que no se ve.
const OUT := "res://assets/models/equipo/%s_%s.res"
const TEXTURE := "res://assets/textures/equipo/%s_%s_%s.png"


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var tris := FileAccess.get_file_as_bytes(a[0] + ".tris").to_int32_array()
	var skin := FileAccess.get_file_as_bytes(a[0] + ".pesos").to_float32_array()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEXTURE % [a[2], a[1], "color"])
	mat.normal_enabled = true
	mat.normal_texture = load(TEXTURE % [a[2], a[1], "relieve"])
	var orm: Texture2D = load(TEXTURE % [a[2], a[1], "orm"])
	mat.roughness_texture = orm
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = 0.75
	mat.metallic_texture = orm
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	for build in ["", "_grande"]:
		var raw := FileAccess.get_file_as_bytes(a[0] + build + ".verts").to_float32_array()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var low := 0.0
		var back := 0.0
		for i in raw.size() / 8:
			for k in 8:
				bones.append(int(skin[i * 16 + k]))
				weights.append(skin[i * 16 + 8 + k])
			st.set_normal(Vector3(raw[i * 8 + 3], raw[i * 8 + 4], raw[i * 8 + 5]))
			st.set_uv(Vector2(raw[i * 8 + 6], raw[i * 8 + 7]))
			st.add_vertex(Vector3(raw[i * 8], raw[i * 8 + 1], raw[i * 8 + 2]))
			low = minf(low, raw[i * 8 + 1])
			if absf(raw[i * 8]) < 0.15 and raw[i * 8 + 1] > 1.15 and raw[i * 8 + 1] < 1.45:
				back = minf(back, raw[i * 8 + 2])
		# Godot tiene la cara delantera al revés que Blender.
		for t in range(0, tris.size(), 3):
			st.add_index(tris[t])
			st.add_index(tris[t + 2])
			st.add_index(tris[t + 1])
		st.generate_tangents()
		# Los ocho huesos, aparte: SurfaceTool los deja en cuatro.
		var arrays := st.commit_to_arrays()
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(0, mat)
		mesh.set_meta("suela", -low)
		mesh.set_meta("espalda", back)
		mesh.set_meta("tapa", load(TEXTURE % [a[2], a[1], "tapa"]))
		var path := OUT % [a[2], a[1] + build]
		print(path.get_file(), ": espalda ", back, ", ", tris.size() / 3, " triángulos, ", error_string(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)))
	quit()
