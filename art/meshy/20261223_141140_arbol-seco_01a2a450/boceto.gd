extends Node3D
var rng := RandomNumberGenerator.new()
var st: SurfaceTool
var base := 0
var envio := false

func _ready() -> void:
	rng.seed = 11
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="): rng.seed = int(a.substr(5))
	envio = "envio" in OS.get_cmdline_user_args()
	var tag := str(rng.seed)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	build()
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	print("tris ", mesh.surface_get_array_index_len(0) / 3, " aabb ", mesh.get_aabb())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	fn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var h := NoiseTexture2D.new()
	h.noise = fn
	h.seamless = true
	h.generate_mipmaps = true
	var n := NoiseTexture2D.new()
	n.noise = fn
	n.seamless = true
	n.as_normal_map = true
	n.bump_strength = 14.0
	var m := ShaderMaterial.new()
	m.shader = load("res://boceto.gdshader")
	m.set_shader_parameter("n_h", h)
	m.set_shader_parameter("n_n", n)
	mi.material_override = m
	add_child(mi)
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	we.environment = e
	add_child(we)
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8f8f94")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8ccd8")
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	await wait(12)
	var c := mesh.get_aabb().get_center()
	var hh := mesh.get_aabb().size.y
	if envio:
		cam.fov = 29
		sun.shadow_enabled = false
		e.ambient_light_energy = 0.75
		for v in [["1frente", 0.0], ["2lado", 90.0], ["3atras", 180.0], ["4lado", 270.0]]:
			var b := deg_to_rad(v[1])
			cam.position = Vector3(sin(b), 0.03, cos(b)) * hh * 2.3 + Vector3(c.x, hh * 0.46, c.z)
			cam.look_at(Vector3(c.x, hh * 0.46, c.z))
			sun.rotation_degrees = Vector3(-35, v[1] + 25.0, 0)
			await wait(4)
			shot("envio_" + v[0])
		get_tree().quit()
		return
	for v in [["frente", 0.0], ["lado", 90.0]]:
		var a := deg_to_rad(v[1])
		cam.position = Vector3(sin(a), 0.06, cos(a)) * hh * 2.15 + Vector3(c.x, hh * 0.5, c.z)
		cam.look_at(Vector3(c.x, hh * 0.49, c.z))
		await wait(4)
		shot("%s_%s" % [tag, v[0]])
	# Ambiente: noche de luna, con una persona de 1,8 m para la escala.
	e.background_color = Color("16142b")
	e.ambient_light_color = Color("8a86c8")
	e.ambient_light_energy = 0.22
	e.fog_enabled = true
	e.fog_light_color = Color("1c1936")
	e.fog_density = 0.02
	sun.light_color = Color("cdd6ff")
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-38, -50, 0)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("16241c")
	gm.roughness = 1.0
	g.material_override = gm
	add_child(g)
	person(Vector3(1.9, 0, 1.2))
	cam.position = Vector3(1.2, 1.5, hh * 2.1)
	cam.look_at(Vector3(0.2, hh * 0.47, 0))
	await wait(6)
	shot(tag + "_noche")
	get_tree().quit()


func wait(k: int) -> void:
	for i in k:
		await RenderingServer.frame_post_draw


func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://%s.png" % n)


func person(p: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6a4a4a")
	var b := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.23
	cm.height = 1.5
	b.mesh = cm
	b.position = p + Vector3(0, 0.75, 0)
	var h := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.27
	h.mesh = s
	h.position = p + Vector3(0, 1.66, 0)
	b.material_override = m
	h.material_override = m
	add_child(b)
	add_child(h)


func rv() -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))


## Camino retorcido: va girando poco a poco y de vez en cuando hace un codo.
func path(p: Vector3, d: Vector3, length: float, steps: int, wander: float, pull: Vector3, kink := 0.12) -> PackedVector3Array:
	var out := PackedVector3Array([p])
	var bend := rv() * wander
	for i in steps:
		bend = bend.lerp(rv() * wander, 0.35)
		if rng.randf() < kink:
			bend += rv() * wander * 2.2
		d = (d + bend + pull / steps).normalized()
		p += d * length / steps
		out.append(p)
	return out


func tube(pts: PackedVector3Array, r0: float, r1: float, seg: int, lobes := 0.10, flare := 0.0, hollow := false, moss := 0.0) -> void:
	var n := pts.size()
	var up := Vector3.FORWARD if absf((pts[1] - pts[0]).normalized().z) < 0.9 else Vector3.RIGHT
	var ph := rng.randf() * TAU
	var dist := 0.0
	for i in n:
		var t := float(i) / (n - 1)
		var dir := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := up.cross(dir).normalized()
		up = dir.cross(x)
		if i > 0:
			dist += pts[i].distance_to(pts[i - 1])
		var r := lerpf(r0, r1, pow(t, 0.8))
		if hollow and t > 0.88:
			r *= sqrt(maxf(0.0004, 1.0 - pow((t - 0.88) / 0.12, 2.0)))
		for s in seg + 1:
			var a := TAU * s / seg
			var tw := a + dist * 0.9
			var k := 1.0 + lobes * (sin(tw * 3 + ph) + 0.6 * sin(tw * 5 - ph * 2.0 + dist) + 0.35 * sin(tw * 9 + ph))
			k += flare * exp(-dist * 2.6) * (1.0 + 0.55 * sin(a * 6 + ph))
			var dark := 0.0
			var out := x * cos(a) + up * sin(a)
			if hollow:
				# Hueco oscuro en la cara que mira a +z.
				var da := wrapf(atan2(out.x, out.z), -PI, PI) / 0.42
				var dh := (dist - 1.55) / 0.40
				var q := da * da + dh * dh
				dark = smoothstep(1.0, 0.45, q)
				k += -0.62 * dark + 0.20 * exp(-pow((sqrt(q) - 1.15) * 3.2, 2.0))
			var v := pts[i] + out * r * k
			st.set_color(Color(dark, clampf(moss * exp(-v.y * 0.8), 0, 1), 0))
			st.set_uv(Vector2(float(s) / seg * maxf(1.0, roundf(r0 * 6.0)), dist))
			st.add_vertex(v)
	for i in n - 1:
		for s in seg:
			var q := base + i * (seg + 1) + s
			for o in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]:
				st.add_index(o)
	base += n * (seg + 1)


func branch(p: Vector3, d: Vector3, r: float, length: float, level: int) -> void:
	var steps: int = [26, 18, 12][level]
	var pull := Vector3(d.x, 0.9 if level == 0 else 0.35, d.z) * 0.9
	var wander: float = [0.20, 0.27, 0.30][level]
	var seg: int = [18, 11, 7][level]
	var pts := path(p, d, length, steps, wander, pull)
	if envio and level == 2:
		if r > 0.012:
			tube(pts.slice(0, 9), r * 1.35, r * 0.4, 9, 0.09)
		else:
			rng.randf()
	else:
		tube(pts, r, r * 0.05 if level < 2 else 0.005, seg, 0.09)
	if level == 2:
		return
	var kids: int = [6, 4][level]
	for k in kids:
		var t := lerpf(0.28, 0.95, (k + rng.randf() * 0.6) / kids)
		var i := clampi(int(t * steps), 1, steps - 1)
		var along := (pts[i + 1] - pts[i]).normalized()
		var side := along.cross(rv()).normalized()
		var rr := lerpf(r, r * 0.05, pow(t, 0.8)) * 0.72
		var dd := (along * 0.55 + side + Vector3.UP * 0.15).normalized()
		branch(pts[i], dd, rr, length * rng.randf_range(0.38, 0.6) * (1.15 - t * 0.5), level + 1)


func build() -> void:
	var trunk := path(Vector3(0, -0.1, 0), Vector3(0.12, 1, 0.0).normalized(), 3.0, 70, 0.055, Vector3(-0.25, 0.8, 0.05), 0.05)
	tube(trunk, 0.44, 0.27, 64, 0.075, 0.75, true, 1.0)
	var top := trunk[-1]
	var state := rng.state
	var cap_dir := (trunk[-1] - trunk[-3]).normalized()
	var cap := PackedVector3Array()
	for i in 9:
		cap.append(top + cap_dir * (0.42 * i / 8.0 - 0.12))
	rng.state = state
	var a0 := rng.randf() * TAU
	for k in 4:
		var a := a0 + TAU * k / 4 + rng.randf_range(-0.35, 0.35)
		var o := Vector3(cos(a), 0, sin(a))
		var d := (o * rng.randf_range(0.7, 1.1) + Vector3.UP * 0.8).normalized()
		branch(top - Vector3(0, 0.22 + 0.10 * k, 0) + o * 0.04, d, rng.randf_range(0.15, 0.21), rng.randf_range(2.5, 3.4), 0)
	# Una rama baja partida.
	var low := path(trunk[46], Vector3(-1, 0.45, 0.2).normalized(), 0.75, 9, 0.12, Vector3.ZERO)
	tube(low, 0.13, 0.03, 12, 0.14)
	# Raíces que salen como garras.
	for k in 8:
		var a := TAU * k / 8 + rng.randf_range(-0.22, 0.22)
		var o := Vector3(cos(a), 0, sin(a))
		var pts := path(o * 0.30 + Vector3(0, 0.34, 0), (o + Vector3(0, -0.12, 0)).normalized(), rng.randf_range(1.0, 1.8), 20, 0.17, Vector3(0, -0.45, 0))
		for i in pts.size():
			var t := float(i) / (pts.size() - 1)
			pts[i].y = lerpf(0.34, -0.07, pow(t, 0.6)) + sin(t * 9.0 + k) * 0.035
		tube(pts, rng.randf_range(0.15, 0.21), 0.02, 14, 0.12, 0.0, false, 1.0)
