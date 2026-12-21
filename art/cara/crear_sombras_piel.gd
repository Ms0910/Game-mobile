extends SceneTree
## crear_sombras_piel.gd — Calcula la sombra de los pliegues del cuerpo (oclusión ambiental)
## y la guarda para el shader de piel.
##
## Uso, desde la raíz del repositorio:
##
##     godot --headless --path . -s res://art/cara/crear_sombras_piel.gd
##
## Desde cada vértice del cuerpo (en la T-pose de la malla) se lanzan rayos hacia fuera, en
## todas direcciones. Cuantos más chocan con el propio cuerpo cerca, y más cerca, más metido
## en un pliegue está el vértice: bajo la barbilla, entre los dedos, entre las piernas, el
## ombligo, los dedos de los pies, detrás de las orejas. Sale una imagen en escala de grises
## con un píxel por vértice, en el orden de la malla (1 = al aire, 0 = muy metido), que
## HeroModel lee al cargar y pone en el alfa del color de vértice (assets/shaders/piel.gdshader
## la usa para oscurecer). Así, al jugar no cuesta nada.
##
## Las axilas no salen (en la T-pose los brazos están en cruz): HeroModel las añade como zona.
## Si cambia la malla del personaje (otro modelo u otra importación), hay que volver a
## calcularla; si no coincide el número de vértices, el juego no la usa.

const OUT_PATH := "res://assets/models/personaje/personaje_mixamo_ao.res"
## Rayos por vértice, hasta qué distancia cuentan (metros del OBJ) y separación del origen.
const RAYS := 48
const MAX_DIST := 0.22
const BIAS := 0.003
const WIDTH := 256


func _initialize() -> void:
	var hero := HeroModel.create()
	root.add_child(hero)
	await process_frame
	var body: MeshInstance3D = hero.call("_skinned_mesh")
	var s: float = body.get_aabb().size.y / HeroModel.HAIR_SOURCE_HEIGHT
	var arrays := body.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# El cuerpo como forma de colisión (en metros del OBJ), para lanzar los rayos.
	var faces := PackedVector3Array()
	faces.resize(index.size())
	for i in index.size():
		faces[i] = verts[index[i]] / s
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var static_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = shape
	static_body.add_child(col)
	root.add_child(static_body)
	hero.queue_free()
	await physics_frame
	await physics_frame
	var space := static_body.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	# Direcciones repartidas por la esfera (espiral de Fibonacci).
	var dirs := PackedVector3Array()
	for k in RAYS * 2:
		var y := 1.0 - (k + 0.5) / RAYS
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var a := k * PI * (3.0 - sqrt(5.0))
		dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var t0 := Time.get_ticks_msec()
	var height := ceili(float(verts.size()) / WIDTH)
	var image := Image.create(WIDTH, height, false, Image.FORMAT_L8)
	image.fill(Color.WHITE)
	for i in verts.size():
		var p := verts[i] / s
		var n := normals[i].normalized()
		var hidden := 0.0
		var total := 0.0
		for d in dirs:
			var c := d.dot(n)
			if c <= 0.05:
				continue
			# Peso del coseno: lo que tiene delante tapa más que lo que tiene de lado.
			query.from = p + n * BIAS
			query.to = query.from + d * MAX_DIST
			var hit := space.intersect_ray(query)
			total += c
			if not hit.is_empty():
				var dist: float = (hit["position"] - query.from).length() / MAX_DIST
				hidden += c * (1.0 - dist)
		var ao := 1.0 - hidden / maxf(total, 1e-6)
		image.set_pixel(i % WIDTH, i / WIDTH, Color(ao, ao, ao))
		if i % 4000 == 0:
			print("  %d / %d vértices" % [i, verts.size()])
	# Un poco de suavizado entre vecinos de la malla, para que no salga a manchas.
	var ao_v := PackedFloat32Array()
	ao_v.resize(verts.size())
	for i in verts.size():
		ao_v[i] = image.get_pixel(i % WIDTH, i / WIDTH).r
	for _pass in 2:
		var sum := PackedFloat32Array()
		var cnt := PackedFloat32Array()
		sum.resize(verts.size())
		cnt.resize(verts.size())
		for i in range(0, index.size(), 3):
			for k in 3:
				var a := index[i + k]
				for m in 3:
					sum[a] += ao_v[index[i + m]]
					cnt[a] += 1.0
		for i in verts.size():
			ao_v[i] = sum[i] / maxf(cnt[i], 1.0)
	for i in verts.size():
		image.set_pixel(i % WIDTH, i / WIDTH, Color(ao_v[i], ao_v[i], ao_v[i]))
	var err := ResourceSaver.save(image, OUT_PATH)
	print("sombras de %d vértices en %.1f s -> %s (%s)" % [verts.size(),
		(Time.get_ticks_msec() - t0) / 1000.0, OUT_PATH, error_string(err)])
	quit()
