extends SceneTree
## Construye los protagonistas adultos (hombre y mujer), ya vestidos, con el esqueleto de Mixamo.
##   godot --headless --path . -s res://art/adulto/crear_adulto.gd -- datos=<carpeta data de MakeHuman>
## Deja assets/models/adulto/{hombre,mujer}[_grande].scn. Además: «pelo» hace los
## peinados, «barba» las barbas, «hebras» la textura de los dos, «marca» pinta la
## marca del micelio (después hay que importar y construir otra vez) y «solo=mujer» hace solo uno.

const Datos := preload("res://art/adulto/mh_datos.gd")
const Ropa := preload("res://art/adulto/ropa.gd")
const Mechones := preload("res://art/adulto/mechones.gd")
const Marca := preload("res://art/adulto/marca.gd")
const Rasgos := preload("res://art/adulto/rasgos.gd")
const MARK_OUT := "res://assets/textures/piel/marca_%s.png"
const HAIR_OUT := "res://assets/models/adulto/pelo/%s_%s.res"
const BEARD_OUT := "res://assets/models/adulto/barba/%s_%s.res"
## Peinados de cada uno (los de HeroModel.HAIRS_BY_BODY).
const HAIRS := {
	"hombre": ["corto", "ondulado", "rapado", "afro", "cresta"],
	"mujer": ["largo", "ondas", "flequillo", "melena", "coleta", "coletas", "trenza", "mono", "monos"],
}
const STRANDS_OUT := "res://assets/textures/pelo/hebras.png"
const OUT := "res://assets/models/adulto/%s.scn"
const RIG := "res://assets/models/personaje/personaje_mixamo.fbx"

const M := "macrodetails/"
## Mezcla de formas de cada uno: siempre «young» (25 años en MakeHuman). En el hombre, «idealproportions»
## ensancha sobre todo los hombros: con más de la mitad parece que lleva hombreras.
const MODELS := {
	"hombre": {
		M + "universal-male-young-averagemuscle-averageweight": 0.6,
		M + "universal-male-young-maxmuscle-averageweight": 0.4,
		M + "caucasian-male-young": 0.6, M + "african-male-young": 0.2, M + "asian-male-young": 0.2,
		M + "proportions/male-young-averagemuscle-averageweight-idealproportions": 0.06,
		M + "proportions/male-young-maxmuscle-averageweight-idealproportions": 0.06,
	},
	"mujer": {
		M + "universal-female-young-averagemuscle-averageweight": 0.7,
		M + "universal-female-young-maxmuscle-averageweight": 0.3,
		M + "caucasian-female-young": 0.6, M + "african-female-young": 0.2, M + "asian-female-young": 0.2,
		M + "proportions/female-young-averagemuscle-averageweight-idealproportions": 0.6,
		M + "height/female-young-averagemuscle-averageweight-maxheight": 0.25,
	},
	# Constitución grande: más musculoso y de más peso (la cabeza es la del normal, _points).
	"hombre_grande": {
		M + "universal-male-young-maxmuscle-averageweight": 0.85,
		M + "universal-male-young-maxmuscle-maxweight": 0.15,
		M + "caucasian-male-young": 0.6, M + "african-male-young": 0.2, M + "asian-male-young": 0.2,
		M + "proportions/male-young-averagemuscle-averageweight-idealproportions": 0.10,
		M + "proportions/male-young-maxmuscle-averageweight-idealproportions": 0.12,
	},
	"mujer_grande": {
		M + "universal-female-young-maxmuscle-averageweight": 0.80,
		M + "universal-female-young-maxmuscle-maxweight": 0.20,
		M + "caucasian-female-young": 0.6, M + "african-female-young": 0.2, M + "asian-female-young": 0.2,
		M + "proportions/female-young-averagemuscle-averageweight-idealproportions": 0.6,
		M + "height/female-young-averagemuscle-averageweight-maxheight": 0.25,
	},
}

var data: RefCounted


func _init() -> void:
	var dir := ""
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("datos="):
			dir = a.trim_prefix("datos=")
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	data = Datos.new(dir)
	for key in MODELS:
		if solo != "" and solo != key:
			continue
		var root := _build(key, _points(key))
		if root == null:
			# Falló algo: no se pisa el modelo que hay.
			push_error("No se pudo construir " + key)
			continue
		var scene := PackedScene.new()
		scene.pack(root)
		print(key, ": ", error_string(ResourceSaver.save(scene, OUT % key, ResourceSaver.FLAG_COMPRESS)))
		root.free()
	quit()


## Vértices de ese cuerpo. Los grandes llevan la cabeza del normal, para que les valgan sus peinados
## y barbas; el cuello hace la transición.
func _points(key: String) -> PackedVector3Array:
	var q: PackedVector3Array = data.shape(MODELS[key])
	if not key.ends_with("_grande"):
		return q
	var small: PackedVector3Array = data.shape(MODELS[key.trim_suffix("_grande")])
	var head: Vector3 = data.joint(q, "head")
	var move: Vector3 = head - data.joint(small, "head")
	for i in q.size():
		var w: Dictionary = data.weights[i]
		var k := smoothstep(0.0, 1.0, float(w.get("Head", 0.0)))
		if w.is_empty() and q[i].y > head.y + 0.02:
			k = 1.0
		q[i] = q[i].lerp(small[i] + move, k)
	return q


func _build(key: String, q: PackedVector3Array) -> Node3D:
	var root := Node3D.new()
	root.name = key.capitalize()
	var made := _skeleton(q)
	var skeleton: Skeleton3D = made[0]
	var skin: Skin = made[1]
	root.add_child(skeleton)
	skeleton.owner = root
	# Lo que sube la suela.
	skeleton.position.y = Ropa.SOLE
	var ropa := Ropa.new(data, q)
	var parts := ropa.build()
	var sex := key.trim_suffix("_grande")
	var own := sex == key
	var shapes := Rasgos.deltas(data, q)
	# El fondo de la boca va con los labios que tiene delante.
	parts["Boca"]["src"] = ropa.lip_points(parts["Boca"]["p"])
	for part in parts:
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = _finish(parts[part], skeleton, shapes if part in ["Cuerpo", "Ojos", "Pestanas", "Boca"] else {})
		mi.skin = skin
		mi.mesh.surface_set_material(0, _material(part, sex, ropa.measures()))
		skeleton.add_child(mi)
		mi.owner = root
		mi.skeleton = NodePath("..")
	var args := OS.get_cmdline_user_args()
	if args.has("pelo") or args.has("barba"):
		var maker := Mechones.new(ropa, parts)
		if args.has("pelo"):
			DirAccess.make_dir_recursive_absolute(HAIR_OUT.get_base_dir())
			for style in HAIRS[sex]:
				# Los que caen sobre los hombros, uno por constitución; los demás valen para las dos.
				if own or Mechones.STYLES[style].has("shoulders"):
					ResourceSaver.save(maker.build(style, skeleton), HAIR_OUT % [key, style], ResourceSaver.FLAG_COMPRESS)
		if args.has("barba") and key == "hombre":
			DirAccess.make_dir_recursive_absolute(BEARD_OUT.get_base_dir())
			var mouth := {}
			for name: String in shapes:
				if name.begins_with("boca"):
					mouth[name] = shapes[name]
			for style in Mechones.BEARDS:
				var geo := maker.beard(style)
				print(style, ": ", geo["t"].size() / 3, " triángulos")
				ResourceSaver.save(_finish(geo, skeleton, mouth), BEARD_OUT % [key, style], ResourceSaver.FLAG_COMPRESS)
	if key == "hombre" and args.has("hebras"):
		DirAccess.make_dir_recursive_absolute(STRANDS_OUT.get_base_dir())
		Mechones.atlas().save_png(STRANDS_OUT)
	if own and OS.get_cmdline_user_args().has("marca"):
		var whole := ropa.body_whole()
		Marca.new(whole, ropa.j, ropa.measures()["ojo"]).paint(whole).save_png(MARK_OUT % key)
	print(key, " mide ", snappedf(ropa.measures()["alto"] + Ropa.SOLE, 0.001), " m")
	# Medidas que usan los shaders y el juego (en la pose de la malla).
	root.set_meta("medidas", ropa.measures())
	return root


const DETAIL := "res://assets/textures/piel/piel_relieve.png"
const STAINS := "res://assets/textures/piel/piel_manchas.png"
## Colores y tacto de cada prenda (uniforms de ropa.gdshader).
const CLOTH := {
	"Tunica": {"color": Color("2e323a"), "worn_color": Color("5a5c60"), "folds": 0.022, "wear": 0.4, "dirt": 0.45},
	"Pantalon": {"color": Color("25221f"), "worn_color": Color("45403a"), "folds": 0.016, "threads": 700.0, "wear": 0.25, "dirt": 0.55},
	"Botas": {"color": Color("3d2c21"), "worn_color": Color("6b523d"), "folds": 0.007, "leather": 1.0, "wear": 0.6, "dirt": 0.6},
	"Cinturon": {"color": Color("4a3528"), "worn_color": Color("7a5f48"), "folds": 0.002, "leather": 1.0, "wear": 0.6, "dirt": 0.0},
	"Vendas": {"color": Color("8f8570"), "worn_color": Color("6a5f4c"), "folds": 0.004, "threads": 420.0, "weave": 0.8, "wear": 0.5, "dirt": 0.0, "wraps": 1.0},
}
## Rasgos pintados de cada uno (uniforms de piel_adulta.gdshader).
const FACE := {
	"hombre": {"skin_color": Color("a98270"), "brow_thick": 0.0048, "brow_arch": 0.0030, "brow_height": 0.0170, "lips": 0.40},
	"mujer": {"skin_color": Color("b38d7c"), "brow_thick": 0.0034, "brow_arch": 0.0055, "brow_height": 0.0195, "lips": 0.75},
}


func _material(part: String, key: String, m: Dictionary) -> Material:
	if part == "Pestanas" or part == "Boca":
		var lash := StandardMaterial3D.new()
		lash.albedo_color = Color("1d1411") if part == "Pestanas" else Color("160908")
		lash.roughness = 0.8
		if part == "Boca":
			lash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lash.cull_mode = BaseMaterial3D.CULL_DISABLED
		return lash
	var mat := ShaderMaterial.new()
	if part == "Ojos":
		mat.shader = load("res://assets/shaders/ojo.gdshader")
		mat.set_shader_parameter("eye_center", m["ojo"])
		return mat
	mat.shader = load("res://assets/shaders/%s.gdshader" % ("piel_adulta" if part == "Cuerpo" else "ropa"))
	mat.set_shader_parameter("detail_tex", load(DETAIL))
	mat.set_shader_parameter("stain_tex", load(STAINS))
	var values: Dictionary = FACE[key] if part == "Cuerpo" else CLOTH[part]
	for name in values:
		mat.set_shader_parameter(name, values[name])
	if part == "Cuerpo":
		mat.set_shader_parameter("eye_center", m["ojo"])
		mat.set_shader_parameter("mouth_center", m["boca"])
		if ResourceLoader.exists(MARK_OUT % key):
			mat.set_shader_parameter("mark_tex", load(MARK_OUT % key))
	if part == "Vendas":
		mat.set_shader_parameter("wrap_a", m["codo"])
		mat.set_shader_parameter("wrap_b", m["muneca"])
	return mat


## Esqueleto con los huesos y los giros en reposo del de Mixamo y las medidas de este cuerpo, y la
## Skin que lleva la malla de la pose de MakeHuman (brazos bajados) a ese reposo (T-pose).
func _skeleton(q: PackedVector3Array) -> Array:
	var source := (load(RIG) as PackedScene).instantiate()
	var old: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
	var points: Dictionary = data.bone_points(q)
	var defs := []
	for i in old.get_bone_count():
		var bone_name := old.get_bone_name(i).trim_prefix("mixamorig_")
		if points.has(bone_name):
			var parent := old.get_bone_parent(i)
			defs.append([bone_name, old.get_bone_name(parent).trim_prefix("mixamorig_") if parent != -1 else "",
					old.get_bone_rest(i).basis.orthonormalized(), old.get_bone_global_rest(i).basis.orthonormalized()])
	for side in ["Left", "Right"]:
		for finger in ["Thumb", "Middle", "Ring", "Pinky"]:
			for n in [1, 2, 3]:
				defs.append(["%sHand%s%d" % [side, finger, n], (side + "Hand") if n == 1 else "%sHand%s%d" % [side, finger, n - 1],
						Basis.IDENTITY, Basis.IDENTITY])
	var tips := {"Arm": "ForeArm", "ForeArm": "Hand", "UpLeg": "Leg", "Leg": "Foot"}
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var skin := Skin.new()
	# Orientación de cada hueso en la pose de MakeHuman.
	var posed := {}
	for def in defs:
		var bone_name: String = def[0]
		var parent: String = def[1]
		var side := "Left" if bone_name.begins_with("Left") else ("Right" if bone_name.begins_with("Right") else "")
		var stem := bone_name.trim_prefix(side)
		var rest: Basis = def[2]
		var basis: Basis = def[3]
		if stem.begins_with("Hand") and stem != "Hand":
			# Dedos: en reposo, como los deja MakeHuman (relajados) respecto a la mano.
			rest = Basis.IDENTITY
			basis = posed[side + "Hand"]
		elif stem == "Hand":
			basis = _align(basis, points[bone_name], points[side + "HandMiddle1"])
		elif tips.has(stem):
			basis = _align(basis, points[bone_name], points[side + tips[stem]])
		elif stem == "Foot":
			# Solo el giro hacia fuera: el pie está plano en los dos.
			var d: Vector3 = points[side + "ToeBase"] - points[bone_name]
			var o := basis.y
			basis = Basis(Vector3.UP, atan2(d.x, d.z) - atan2(o.x, o.z)) * basis
		elif stem == "ToeBase":
			basis = (posed[side + "Foot"] as Basis) * rest
		posed[bone_name] = basis
		var bone := skeleton.get_bone_count()
		skeleton.add_bone("mixamorig_" + bone_name)
		var at: Vector3 = points[bone_name]
		if parent != "":
			skeleton.set_bone_parent(bone, skeleton.find_bone("mixamorig_" + parent))
			at = (posed[parent] as Basis).inverse() * (points[bone_name] - points[parent])
		skeleton.set_bone_rest(bone, Transform3D(rest, at))
		skin.add_named_bind("mixamorig_" + bone_name, Transform3D(basis, points[bone_name]).affine_inverse())
	skeleton.reset_bone_poses()
	source.free()
	return [skeleton, skin]


## Gira la base para que su eje Y (a lo largo del hueso) vaya de a a b.
static func _align(basis: Basis, a: Vector3, b: Vector3) -> Basis:
	return Basis(Quaternion(basis.y.normalized(), (b - a).normalized())) * basis


## Malla final de una pieza (Ropa): normales suaves, pesos, y la posición y la normal en reposo en
## CUSTOM0 y CUSTOM1, con las que los shaders proyectan la piel y la tela.
## shapes: las formas de la cara (Rasgos.deltas); se quedan las que mueven algo de esta pieza.
func _finish(geo: Dictionary, skeleton: Skeleton3D, shapes := {}) -> ArrayMesh:
	var p: PackedVector3Array = geo["p"]
	var tris: PackedInt32Array = geo["t"]
	var normals: PackedVector3Array = geo["n"] if geo.has("n") else Ropa.normals(p, tris, geo.get("seams", false))
	var rest := PackedFloat32Array()
	var rest_n := PackedFloat32Array()
	var bone_ids := PackedInt32Array()
	var bone_ws := PackedFloat32Array()
	for i in p.size():
		rest.append_array([p[i].x, p[i].y, p[i].z, 1.0])
		rest_n.append_array([normals[i].x, normals[i].y, normals[i].z])
		var w: Dictionary = geo["w"][i]
		var order := w.keys()
		order.sort_custom(func(x, y): return w[x] > w[y])
		var total := 0.0
		for k in mini(4, order.size()):
			total += w[order[k]]
		for k in 4:
			var use: bool = k < order.size() and total > 0.0
			# El índice es el del bind (mismo orden que los huesos).
			bone_ids.append(skeleton.find_bone("mixamorig_" + order[k]) if use else 0)
			bone_ws.append(w[order[k]] / total if use else (1.0 if k == 0 else 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = normals
	if geo.has("g"):
		arrays[Mesh.ARRAY_TANGENT] = geo["g"]
	arrays[Mesh.ARRAY_TEX_UV] = geo["uv"]
	arrays[Mesh.ARRAY_COLOR] = geo["c"]
	arrays[Mesh.ARRAY_CUSTOM0] = rest
	arrays[Mesh.ARRAY_CUSTOM1] = rest_n
	arrays[Mesh.ARRAY_BONES] = bone_ids
	arrays[Mesh.ARRAY_WEIGHTS] = bone_ws
	arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	# Cada forma lleva posiciones y normales enteras, no diferencias.
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var blends := []
	for name in shapes:
		var shaped := p.duplicate()
		var most := 0.0
		for i in p.size():
			var d: Vector3 = shapes[name][geo["src"][i]]
			shaped[i] += d
			most = maxf(most, d.length())
		if most < 0.0003:
			continue
		mesh.add_blend_shape(name)
		var blend := []
		blend.resize(Mesh.ARRAY_MAX)
		blend[Mesh.ARRAY_VERTEX] = shaped
		blend[Mesh.ARRAY_NORMAL] = normals if geo.has("n") else Ropa.normals(shaped, tris, geo.get("seams", false))
		if geo.has("g"):
			blend[Mesh.ARRAY_TANGENT] = geo["g"]
		blends.append(blend)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, blends, {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return mesh
