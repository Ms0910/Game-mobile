extends SceneTree
## Lámina de referencia para Meshy del cuerpo base (art/adulto/), en gris y con el traje de baño, y su OBJ:
##   godot --path . -s art/meshy/vistas_cuerpo.gd -- datos=<makehuman/data>/ <carpeta> <hombre|mujer> <cuerpo|busto>
## Vistas ortográficas: frente, su izquierda y espalda, en fila (16:9); el busto, también su derecha, en 2x2.
const Crear := preload("res://art/adulto/crear_adulto.gd")
const Datos := preload("res://art/adulto/mh_datos.gd")
const Ropa := preload("res://art/adulto/ropa.gd")
## Alto que se ve (metros), centro (respecto al ojo) y tamaño de cada vista en píxeles.
const FRAMES := {"cuerpo": [1.96, -0.735, Vector2i(910, 1536)], "busto": [0.44, -0.045, Vector2i(1024, 1024)]}
const TINT := {"Cuerpo": Color(0.72, 0.72, 0.72), "Ojos": Color(0.92, 0.92, 0.92), "Pestanas": Color(0.3, 0.3, 0.3), "Bano": Color(0.10, 0.32, 0.36)}


func _init() -> void:
	_run.call_deferred()


## La malla de MakeHuman con sus vértices en orden, para calcar.py: «v x y z cabeza dedos mano», «t u v» y
## «f vértice/uv …» del cuerpo, y las medidas.
func _dump(data: RefCounted, q: PackedVector3Array, path: String, sizes: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	for i in q.size():
		var head := 0.0
		var tips := 0.0
		var hand := 0.0
		for bone: String in data.weights[i]:
			if bone.contains("Hand"):
				hand += data.weights[i][bone]
			if bone == "Head":
				head += data.weights[i][bone]
			if bone.contains("HandThumb") or bone.contains("HandIndex") or bone.contains("HandMiddle") \
					or bone.contains("HandRing") or bone.contains("HandPinky") or bone.contains("Toe"):
				tips += data.weights[i][bone]
		f.store_line("v %.6f %.6f %.6f %.3f %.3f %.3f" % [q[i].x, q[i].y, q[i].z, head, tips, hand])
	for uv in data.uvs:
		f.store_line("t %.6f %.6f" % [uv.x, 1.0 - uv.y])
	for face in data.faces["body"]:
		var line := "f"
		for c: Vector2i in face:
			line += " %d/%d" % [c.x, c.y]
		f.store_line(line)
	var eye: Vector3 = sizes["ojo"]
	var mouth: Vector3 = sizes["boca"]
	f.store_line("o %.6f %.6f %.6f" % [eye.x, eye.y, eye.z])
	f.store_line("b %.6f %.6f %.6f" % [mouth.x, mouth.y, mouth.z])


func _run() -> void:
	create_timer(50).timeout.connect(quit.bind(3))
	var a := OS.get_cmdline_user_args()
	var data := Datos.new(a[0].trim_prefix("datos="))
	var q: PackedVector3Array = data.shape(Crear.mix(a[2], false))
	var ropa := Ropa.new(data, q, a[2])
	var parts := ropa.build_base(a[2])
	if a[3] == "malla":
		_dump(data, q, "%s/%s_malla.txt" % [a[1], a[2]], ropa.measures())
		quit()
		return
	var frame: Array = FRAMES[a[3]]
	var cell: Vector2i = frame[2]
	var vp := SubViewport.new()
	vp.size = cell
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
	var obj := FileAccess.open("%s/%s_base.obj" % [a[1], a[2]], FileAccess.WRITE)
	var base := 1
	for part in TINT:
		var geo: Dictionary = parts[part]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = geo["p"]
		arrays[Mesh.ARRAY_NORMAL] = Ropa.normals(geo["p"], geo["t"], geo.get("seams", false))
		arrays[Mesh.ARRAY_INDEX] = geo["t"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = TINT[part]
		mat.roughness = 1.0
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		vp.add_child(mi)
		obj.store_line("o " + part)
		for v: Vector3 in geo["p"]:
			obj.store_line("v %.6f %.6f %.6f" % [v.x, v.y, v.z])
		var t: PackedInt32Array = geo["t"]
		for i in range(0, t.size(), 3):
			obj.store_line("f %d %d %d" % [t[i] + base, t[i + 2] + base, t[i + 1] + base])
		base += geo["p"].size()
	obj.close()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = frame[0]
	vp.add_child(cam)
	var eye: Vector3 = ropa.measures()["ojo"]
	print(a[2], " ojo ", eye)
	var at := Vector3(0, eye.y + float(frame[1]), 0.03)
	var row: bool = a[3] == "cuerpo"
	var sheet := Image.create(cell.x * (3 if row else 2), cell.y * (1 if row else 2), false, Image.FORMAT_RGBA8)
	var views := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
	for c in (3 if row else 4):
		cam.global_position = at + views[c] * 3.0
		cam.look_at(at)
		light.global_transform = cam.global_transform
		light.rotate_object_local(Vector3.RIGHT, -0.5)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, 0) if row else Vector2i((c % 2) * cell.x, (c / 2) * cell.y))
	sheet.save_png("%s/%s_%s.png" % [a[1], a[2], a[3]])
	quit()
