@tool
extends EditorScenePostImport
## Arregla las normales del protagonista al importar personaje_mixamo.fbx.
##
## El OBJ que se subió a Mixamo (art/personaje_tpose/personaje_mixamo.zip) tiene las
## posiciones con Y arriba pero las normales con Z arriba, y Mixamo las conservó: en la cara
## apuntaban hacia abajo, y la cara y el pecho salían oscuros con cualquier luz. Aquí se
## giran 90° para que vuelvan a coincidir con la forma: (x, y, z) -> (x, z, -y). Las
## tangentes, igual.
##
## Se aplica sola al importar (ver import_script/path en personaje_mixamo.fbx.import). Si
## algún día se sube a Mixamo un OBJ con las normales bien, hay que quitarlo de ahí.


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh is ArrayMesh:
			mi.mesh = fixed_mesh(mi.mesh)
	return scene


## Copia de la malla con las normales y tangentes giradas, con LOD y la malla de sombras.
static func fixed_mesh(mesh: ArrayMesh) -> ArrayMesh:
	var importer := ImporterMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in normals.size():
			var n := normals[i]
			normals[i] = Vector3(n.x, n.z, -n.y)
		arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] != null:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i in range(0, tangents.size(), 4):
				var y := tangents[i + 1]
				tangents[i + 1] = tangents[i + 2]
				tangents[i + 2] = -y
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var format := mesh.surface_get_format(s)
		var flags := 0
		if format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		importer.add_surface(mesh.surface_get_primitive_type(s), arrays, [], {},
				mesh.surface_get_material(s), mesh.surface_get_name(s), flags)
	# Sin ARRAY_FLAG_COMPRESS_ATTRIBUTES: con él la malla rehecha no se veía.
	importer.generate_lods(25.0, 60.0, [])
	var result := importer.get_mesh()
	result.resource_name = mesh.resource_name
	# La malla de sombras solo usa posiciones: vale la original.
	result.shadow_mesh = mesh.shadow_mesh
	return result
