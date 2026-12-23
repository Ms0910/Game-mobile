extends SceneTree
## Vistas ortográficas del cuerpo en la pose de la malla y su OBJ. -- <carpeta> <hombre|mujer> <alto visible> <centro y respecto al ojo>
const CELL := 1024
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	create_timer(50).timeout.connect(quit.bind(3))
	var a := OS.get_cmdline_user_args()
	var scene := (load("res://assets/models/adulto/%s.scn" % a[1]) as PackedScene).instantiate()
	var m: Dictionary = scene.get_meta("medidas")
	print(a[1], " ", m)
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL, CELL)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.WHITE
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var light := DirectionalLight3D.new()
	light.light_energy = 0.55
	vp.add_child(light)
	var obj := FileAccess.open("%s/%s.obj" % [a[0], a[1]], FileAccess.WRITE)
	var base := 1
	for part in ["Cuerpo", "Ojos", "Pestanas", "Tunica"]:
		if not scene.has_node("Skeleton3D/" + part):
			continue
		var src := scene.get_node("Skeleton3D/" + part) as MeshInstance3D
		var arr := src.mesh.surface_get_arrays(0)
		var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var t: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var mi := MeshInstance3D.new()
		var am := ArrayMesh.new()
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = p
		out[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		out[Mesh.ARRAY_INDEX] = t
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		mi.mesh = am
		var mat := StandardMaterial3D.new()
		mat.albedo_color = {"Cuerpo": Color(0.72, 0.72, 0.72), "Ojos": Color(0.9, 0.9, 0.9), "Pestanas": Color(0.3, 0.3, 0.3), "Tunica": Color(0.42, 0.42, 0.42)}[part]
		mat.roughness = 1.0
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		vp.add_child(mi)
		obj.store_line("o " + part)
		for v in p:
			obj.store_line("v %.6f %.6f %.6f" % [v.x, v.y, v.z])
		for i in range(0, t.size(), 3):
			obj.store_line("f %d %d %d" % [t[i] + base, t[i + 2] + base, t[i + 1] + base])
		base += p.size()
	obj.close()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(a[2])
	vp.add_child(cam)
	var at := Vector3(0, m["ojo"].y + float(a[3]), 0)
	var sheet := Image.create(CELL * 2, CELL * 2, false, Image.FORMAT_RGBA8)
	# Frente, su izquierda, espalda, su derecha.
	var views := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
	for c in 4:
		cam.global_position = at + views[c] * 3.0
		cam.look_at(at)
		light.global_transform = cam.global_transform
		light.rotate_object_local(Vector3.RIGHT, -0.5)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((c % 2) * CELL, (c / 2) * CELL))
	sheet.save_png("%s/%s_vistas.png" % [a[0], a[1]])
	quit()
