extends SceneTree
## Las ánimas del Bosque de los Muertos: los mismos cuerpos del juego, con lo que llevan puesto, parados en una postura y convertidos en
## una sola malla ligera (Ghosts las pinta por decenas). Los que van en la Compaña llevan un quinqué en la mano.
## Ejecutar (después de crear.gd): godot --headless --path . -s res://art/libres/crear_animas.gd -- <carpeta de preparar.py>

const OUT := "res://assets/models/ciudad/%s.res"
## Con menos triángulos que estos se quedarían en los huesos.
const LEAST := 9000
const LIGHT := Color(1, 1, 1, 0)
## Quién es, qué lleva, a qué anda (0, quieto) y en qué momento se para (s); con quinqué, o sin él.
const SOULS := {
	"anima_guardia": {"sex": "masculino", "wears": {"armadura": "armadura_iniciado", "arma": "espadon_vigia"}, "pace": 0.0, "at": 0.8},
	"anima_guardia_2": {"sex": "femenino", "wears": {"armadura": "armadura_iniciado", "arma": "espadon_vigia"}, "pace": 0.0, "at": 2.6},
	"anima_paso_1": {"sex": "femenino", "wears": {"armadura": "tunica_musgo"}, "pace": 0.3, "at": 1.00, "lamp": true},
	"anima_paso_2": {"sex": "masculino", "wears": {"armadura": "tunica_musgo"}, "pace": 0.3, "at": 1.27, "lamp": true},
	"anima_paso_3": {"sex": "femenino", "wears": {"armadura": "tunica_musgo"}, "pace": 0.3, "at": 1.52, "lamp": true},
	"anima_paso_4": {"sex": "masculino", "wears": {"armadura": "tunica_musgo"}, "pace": 0.3, "at": 1.80, "lamp": true},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	for id: String in SOULS:
		await _make(id, SOULS[id])
	# La princesa, tal como la recuerda la piedra: su estatua, a tamaño de persona.
	var stone := load(OUT % "liria_piedra") as Mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add(tool, stone, Transform3D.IDENTITY, Color.WHITE)
	_save("anima_liria", tool)
	quit()


func _make(id: String, who: Dictionary) -> void:
	var hero := HeroModel.create({"sexo": who["sex"], "cuerpo": who["sex"]})
	root.add_child(hero)
	var look := CharacterProfile.from_dict({"appearance": {"cuerpo": who["sex"]}})
	hero.apply_profile(look)
	hero.set_body(who["sex"])
	var models := {}
	for slot: String in GameData.GEAR_SLOTS:
		models[slot] = Equipment.definition(who["wears"].get(slot, "")).get("model", "")
	hero.wear_gear(models, who["wears"])
	await process_frame
	if who["pace"] > 0.0:
		hero.travel = Vector3(0, 0, -GameData.PLAYER_SPEED * who["pace"])
	for i in int(float(who["at"]) * 60.0) + 30:
		hero.animate(1.0 / 60.0, who["pace"])
	await process_frame
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skeleton := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var dressed := hero.find_child("Armadura", true, false) != null
	# El modelo mira a -Z y las piezas del mapa, a +Z. A su tamaño en el juego.
	var turn := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * Player.WORLD_SCALE), Vector3.ZERO)
	for part: MeshInstance3D in hero.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.mesh == null or part.name in ["Boca", "Capa"] or part.get_parent().name == "Capa":
			continue
		var shape: Mesh = part.mesh
		var place := turn * part.global_transform
		if part.skin != null:
			shape = _posed(part, skeleton)
			place = turn * skeleton.global_transform
		# Debajo de la ropa, el cuerpo no: se vería doble. Solo la cabeza y las manos.
		_add(tool, shape, place, Color.WHITE, 1.44 if dressed and part.name == "Cuerpo" else -1.0)
	if who.get("lamp", false):
		var hand := skeleton.find_bone("LeftHand")
		for i in skeleton.get_bone_count():
			if hand < 0 and "LeftHand" in skeleton.get_bone_name(i):
				hand = i
		var at := turn * (skeleton.global_transform * skeleton.get_bone_global_pose(hand)).origin + Vector3(0, -0.47, 0.03)
		var lamp := load(OUT % "quinque") as Mesh
		_add(tool, lamp, Transform3D(Basis.IDENTITY, at), Color.WHITE, -1.0, 0)
		_add(tool, lamp, Transform3D(Basis.IDENTITY, at), LIGHT, -1.0, 1)
	_save(id, tool)
	hero.queue_free()


## La malla con la postura que tiene ahora el esqueleto, en el espacio del esqueleto.
func _posed(part: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var moves: Array[Transform3D] = []
	for i in part.skin.get_bind_count():
		var bone := part.skin.get_bind_bone(i)
		if bone < 0 or part.skin.get_bind_name(i) != &"":
			bone = skeleton.find_bone(part.skin.get_bind_name(i))
		moves.append(skeleton.get_bone_global_pose(bone) * part.skin.get_bind_pose(i))
	var out := ArrayMesh.new()
	for s in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / points.size()
		for i in points.size():
			var at := Vector3.ZERO
			var way := Vector3.ZERO
			for k in each:
				var w := weights[i * each + k]
				if w > 0.0:
					var move := moves[bones[i * each + k]]
					at += move * points[i] * w
					way += move.basis * normals[i] * w
			points[i] = at
			normals[i] = way.normalized()
		var fresh := []
		fresh.resize(Mesh.ARRAY_MAX)
		fresh[Mesh.ARRAY_VERTEX] = points
		fresh[Mesh.ARRAY_NORMAL] = normals
		fresh[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fresh)
	return out


## Mete los triángulos de una malla, con ese color. `from`: por debajo de esa altura, solo las manos.
func _add(tool: SurfaceTool, mesh: Mesh, place: Transform3D, tone: Color, from := -1.0, only := -1) -> void:
	for s in mesh.get_surface_count():
		if only >= 0 and s != only:
			continue
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for i in range(0, order.size(), 3):
			var corners := [place * points[order[i]], place * points[order[i + 1]], place * points[order[i + 2]]]
			var p := points[order[i]]
			if from > 0.0 and p.y < from and (absf(p.x) < 0.19 or p.y > 1.02):
				continue
			for k in 3:
				tool.set_color(tone)
				tool.set_normal((place.basis * normals[order[i + k]]).normalized())
				tool.add_vertex(corners[k])


func _save(id: String, tool: SurfaceTool) -> void:
	tool.index()
	var rough := ImporterMesh.new()
	rough.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
	rough.generate_lods(40.0, 180.0, [])
	var arrays := rough.get_surface_arrays(0)
	var from: int = arrays[Mesh.ARRAY_INDEX].size() / 3
	var lods := {}
	for i in rough.get_surface_lod_count(0):
		var order := rough.get_surface_lod_indices(0, i)
		if order.size() / 3 > LEAST:
			arrays[Mesh.ARRAY_INDEX] = order
		else:
			lods[rough.get_surface_lod_size(0, i)] = order
	# Solo los puntos que se usan.
	var used := {}
	for order: PackedInt32Array in [arrays[Mesh.ARRAY_INDEX]] + lods.values():
		for i in order:
			used.get_or_add(i, used.size())
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for kind in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		var all: Variant = arrays[kind].duplicate()
		all.resize(used.size())
		for i: int in used:
			all[used[i]] = arrays[kind][i]
		out[kind] = all
	var again := func(order: PackedInt32Array) -> PackedInt32Array: return PackedInt32Array(Array(order).map(func(i: int) -> int: return used[i]))
	out[Mesh.ARRAY_INDEX] = again.call(arrays[Mesh.ARRAY_INDEX])
	for far: float in lods.keys():
		lods[far] = again.call(lods[far])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], lods)
	mesh.surface_set_material(0, load("res://assets/models/ciudad/anima.tres"))
	print("%-16s %s  de %d a %d triángulos  %s" % [id, error_string(ResourceSaver.save(mesh, OUT % id, ResourceSaver.FLAG_COMPRESS)), from, out[Mesh.ARRAY_INDEX].size() / 3, mesh.get_aabb()])
