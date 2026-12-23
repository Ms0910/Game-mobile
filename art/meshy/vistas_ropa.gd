extends SceneTree
## Lámina de referencia para pedir ropa a Meshy: el cuerpo del juego, ya construido, como maniquí verde (así
## se separa luego de la ropa por su color), y los OBJ de sus dos constituciones para ajustarla:
##   godot --path . -s art/meshy/vistas_ropa.gd -- <carpeta> <hombre|mujer>
## Deja <sexo>_ropa.png (frente, su izquierda y espalda, en fila) y <sexo>.obj y <sexo>_grande.obj (la malla
## «Cuerpo», con los vértices en el mismo orden) y <sexo>.pesos (8 huesos y 8 pesos por vértice, y sus UV) y .huesos.
const BODY := "res://assets/models/adulto/%s.scn"
const SPAN := 1.96
const CELL := Vector2i(910, 1536)
const GREEN := Color(0.10, 0.78, 0.18)
const SUIT := Color(0.05, 0.42, 0.12)
const CODE := "shader_type spatial; render_mode cull_disabled; uniform sampler2D cloth; uniform vec3 body : source_color; uniform vec3 suit : source_color; void fragment() { ALBEDO = mix(body, suit, texture(cloth, UV).a); ROUGHNESS = 1.0; SPECULAR = 0.1; }"


func _init() -> void:
	_run.call_deferred()


func _weights(path: String, arrays: Array, skin: Skin) -> void:
	var f := FileAccess.open(path + ".pesos", FileAccess.WRITE)
	var out := PackedFloat32Array()
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for i in bones.size() / each:
		for k in 8:
			out.append(bones[i * each + k] if k < each else 0)
		for k in 8:
			out.append(weights[i * each + k] if k < each else 0.0)
		var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
		out.append_array([uv.x, uv.y])
	f.store_buffer(out.to_byte_array())
	f = FileAccess.open(path + ".huesos", FileAccess.WRITE)
	for i in skin.get_bind_count():
		f.store_line(skin.get_bind_name(i))


func _run() -> void:
	create_timer(50).timeout.connect(quit.bind(3))
	var a := OS.get_cmdline_user_args()
	var vp := SubViewport.new()
	vp.size = CELL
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
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = CODE
	mat.set_shader_parameter("body", GREEN)
	mat.set_shader_parameter("suit", SUIT)
	mat.set_shader_parameter("cloth", load("res://assets/textures/piel/%s_color.png" % a[1]))
	var box := AABB()
	for key in [a[1], a[1] + "_grande"]:
		var body := (load(BODY % key) as PackedScene).instantiate()
		var f := FileAccess.open("%s/%s.obj" % [a[0], key], FileAccess.WRITE)
		for part in ["Cuerpo", "Ojos"]:
			var source := body.find_child(part, true, false) as MeshInstance3D
			var arrays := source.mesh.surface_get_arrays(0)
			if key == a[1]:
				var kept := []
				kept.resize(Mesh.ARRAY_MAX)
				for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
					kept[i] = arrays[i]
				var mesh := ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept)
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = mat
				vp.add_child(mi)
				box = box.merge(mesh.get_aabb())
			if part == "Cuerpo":
				for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
					f.store_line("v %.6f %.6f %.6f" % [v.x, v.y, v.z])
				var t: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				for i in range(0, t.size(), 3):
					f.store_line("f %d %d %d" % [t[i] + 1, t[i + 2] + 1, t[i + 1] + 1])
				if key == a[1]:
					_weights(a[0] + "/" + key, arrays, source.skin)
		body.free()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SPAN
	vp.add_child(cam)
	var at := Vector3(0, box.end.y * 0.5, 0.03)
	var sheet := Image.create(CELL.x * 3, CELL.y, false, Image.FORMAT_RGBA8)
	var views := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1)]
	for c in 3:
		cam.global_position = at + views[c] * 3.0
		cam.look_at(at)
		light.global_transform = cam.global_transform
		light.rotate_object_local(Vector3.RIGHT, -0.5)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, 0))
	sheet.save_png("%s/%s_ropa.png" % [a[0], a[1]])
	print(a[1], " ", box)
	quit()
