extends SceneTree
## Construye los protagonistas adultos (hombre y mujer), ya vestidos, con el esqueleto de Mixamo.
##   godot --headless --path . -s res://art/adulto/crear_adulto.gd -- datos=<carpeta data de MakeHuman>
## Deja assets/models/adulto/{hombre,mujer}[_grande].scn. Además: «pelo» hace los
## peinados de mechones, «hebras» su textura, «marca» pinta la
## marca del micelio (después hay que importar y construir otra vez) y «solo=mujer» hace solo uno.

const Datos := preload("res://art/adulto/mh_datos.gd")
const Ropa := preload("res://art/adulto/ropa.gd")
const Mechones := preload("res://art/adulto/mechones.gd")
const Marca := preload("res://art/adulto/marca.gd")
const Rasgos := preload("res://art/adulto/rasgos.gd")
const MARK_OUT := "res://assets/textures/piel/marca_%s.png"
const HAIR_OUT := "res://assets/models/adulto/pelo/%s_%s.res"
## Peinados de mechones de cada uno; los demás y las barbas son de Meshy (pelo_meshy.gd).
const HAIRS := {
	"hombre": ["rapado"],
	"mujer": ["flequillo", "coleta", "coletas", "trenza", "mono", "monos"],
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
		M + "universal-female-young-averagemuscle-averageweight": 0.85,
		M + "universal-female-young-maxmuscle-averageweight": 0.15,
		M + "caucasian-female-young": 0.6, M + "african-female-young": 0.2, M + "asian-female-young": 0.2,
		M + "proportions/female-young-averagemuscle-averageweight-idealproportions": 0.9,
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
## Retoques de cada complexión sobre esa mezcla, en las dos constituciones («{lado}»: las dos mitades).
## La cabeza por encima de las cejas no se toca: los peinados están hechos sobre ella.
const TOUCH := {
	"hombre": {
		"torso/torso-vshape-incr": 0.35, "measure/measure-waist-circ-decr": 0.25, "neck/neck-scale-horiz-incr": 0.20,
		"chin/chin-width-incr": 0.30, "chin/chin-prominent-incr": 0.30, "chin/chin-bones-incr": 0.35, "chin/chin-jaw-drop-incr": 0.15,
		"cheek/{lado}-cheek-volume-decr": 0.35, "cheek/{lado}-cheek-bones-incr": 0.35,
		"nose/nose-scale-horiz-decr": 0.15, "nose/nose-hump-incr": 0.12,
		"eyes/{lado}-eye-height2-decr": 0.15, "eyes/{lado}-eye-bag-decr": 0.5,
	},
	"mujer": {
		"measure/measure-waist-circ-decr": 0.35, "measure/measure-hips-circ-incr": 0.25, "hip/hip-scale-horiz-incr": 0.25,
		"buttocks/buttocks-volume-incr": 0.30, "measure/measure-shoulder-dist-decr": 0.35,
		"measure/measure-underbust-circ-decr": 0.30, "breast/female-young-averagemuscle-averageweight-averagecup-maxfirmness": 0.8,
		"breast/female-young-averagemuscle-averageweight-maxcup-averagefirmness": 0.15,
		"breast/nipple-point-decr": 1.0, "breast/nipple-size-decr": 1.0,
		"measure/measure-neck-circ-decr": 0.45, "neck/neck-scale-horiz-decr": 0.25, "measure/measure-neck-height-incr": 0.15,
		"measure/measure-upperarm-circ-decr": 0.35, "measure/measure-wrist-circ-decr": 0.30, "measure/measure-ankle-circ-decr": 0.30,
		"armslegs/{lado}-hand-scale-decr": 0.30, "armslegs/{lado}-foot-scale-decr": 0.35,
		"chin/chin-width-decr": 0.55, "chin/chin-bones-decr": 0.50, "chin/chin-jaw-drop-decr": 0.30, "chin/chin-triangle": 0.30,
		"cheek/{lado}-cheek-bones-incr": 0.30, "cheek/{lado}-cheek-volume-incr": 0.15,
		"nose/nose-scale-horiz-decr": 0.40, "nose/nose-point-width-decr": 0.30, "nose/nose-point-up": 0.25, "nose/nose-hump-decr": 0.30,
		"mouth/mouth-upperlip-volume-incr": 0.45, "mouth/mouth-lowerlip-volume-incr": 0.45, "mouth/mouth-upperlip-height-incr": 0.30,
		"mouth/mouth-lowerlip-height-incr": 0.30,
		"eyes/{lado}-eye-scale-incr": 0.25, "eyes/{lado}-eye-corner2-up": 0.35, "eyes/{lado}-eye-height2-incr": 0.20, "eyes/{lado}-eye-bag-decr": 0.7,
	},
}
## Lo que además cambia en la constitución grande: la mujer sigue siendo ancha de cadera, no de hombros.
const TOUCH_BIG := {
	"hombre": {},
	"mujer": {"measure/measure-waist-circ-decr": 0.25, "measure/measure-shoulder-dist-decr": 0.15, "measure/measure-upperarm-circ-decr": 0.20},
}

## Calcados de un modelo de Meshy (art/meshy/calcar.py): lo que mueven la malla, y la piel y el relieve que
## traen. Van sin la ropa de aventura, en traje de baño (pintado en la piel).
const TRACED := ["hombre", "mujer"]
const TRACE := "res://art/adulto/formas/%s.target"
const SKIN_COLOR := "res://assets/textures/piel/%s_color.png"
const SKIN_RELIEF := "res://assets/textures/piel/%s_relieve.png"
## Color medio de la piel en esa textura (lo escribe calcar.py), para poder teñirla.
const SKIN_TONE := {"hombre": Color(0.690, 0.541, 0.431), "mujer": Color(0.686, 0.541, 0.431)}

## Largo del antebrazo respecto al de sus formas: el del hombre salía más largo que el brazo.
const FOREARM := {"hombre": 0.89}

## Lo que sale hacia delante la tela del bóxer (m): una curva suave, que en el modelo venía plana.
const BOXER_FRONT := {"hombre": 0.020}

## Huesos que mueven cada vértice, como mucho.
const INFLUENCES := 8

var data: RefCounted
## Dónde está cada hueso del último esqueleto en la pose de la malla.
var _bind_points: Array[Vector3] = []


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
	var q: PackedVector3Array = data.shape(mix(key))
	_shorten_forearms(q, FOREARM.get(key.trim_suffix("_grande"), 1.0))
	_round_boxer(q, BOXER_FRONT.get(key.trim_suffix("_grande"), 0.0))
	if not key.ends_with("_grande"):
		return q
	var small: PackedVector3Array = data.shape(mix(key.trim_suffix("_grande")))
	var head: Vector3 = data.joint(q, "head")
	var move: Vector3 = head - data.joint(small, "head")
	for i in q.size():
		var w: Dictionary = data.weights[i]
		var k := smoothstep(0.0, 1.0, float(w.get("Head", 0.0)))
		if w.is_empty() and q[i].y > head.y + 0.02:
			k = 1.0
		q[i] = q[i].lerp(small[i] + move, k)
	return q


## Encoge los antebrazos a lo largo, del codo a la muñeca; la mano va detrás sin cambiar de tamaño.
func _shorten_forearms(q: PackedVector3Array, size: float) -> void:
	if size == 1.0:
		return
	for side in ["L", "R"]:
		var elbow: Vector3 = data.joint(q, "lowerarm01." + side)
		var line: Vector3 = data.joint(q, "wrist." + side) - elbow
		for i in q.size():
			var t := (q[i] - elbow).dot(line) / line.length_squared()
			# Solo ese brazo: lo que cae cerca de su línea.
			if t > 0.0 and t < 2.2 and (q[i] - elbow - line * t).length() < line.length() * 0.7:
				q[i] -= line * minf(t, 1.0) * (1.0 - size)


## Redondea el frente del bóxer: una sola curva lisa, más llena abajo que arriba.
func _round_boxer(q: PackedVector3Array, size: float) -> void:
	if size == 0.0:
		return
	var hip: Vector3 = data.joint(q, "upperleg01.L")
	var middle := hip.y - 0.055
	for i in q.size():
		var p := q[i]
		if absf(p.x) > 0.12 or absf(p.y - middle) > 0.16 or p.z < hip.z:
			continue
		var up := (p.y - middle) / (0.055 if p.y > middle else 0.046)
		var k := exp(-pow(p.x / 0.040, 2.0) - up * up) * smoothstep(hip.z + 0.005, hip.z + 0.06, p.z)
		q[i] += Vector3(0.0, -0.25, 1.0) * size * k


## Todas las formas de ese cuerpo, con sus retoques.
static func mix(key: String, traced := true) -> Dictionary:
	var sex := key.trim_suffix("_grande")
	var out: Dictionary = MODELS[key].duplicate()
	for touch in ([TOUCH[sex]] if sex == key else [TOUCH[sex], TOUCH_BIG[sex]]):
		for path: String in touch:
			for side in (["l", "r"] if path.contains("{lado}") else [""]):
				var full := path.replace("{lado}", side)
				out[full] = out.get(full, 0.0) + touch[path]
	if traced and sex in TRACED:
		out[TRACE % sex] = 1.0
	return out


func _build(key: String, q: PackedVector3Array) -> Node3D:
	var root := Node3D.new()
	root.name = key.capitalize()
	var sex := key.trim_suffix("_grande")
	var ropa := Ropa.new(data, q, sex)
	var base := sex in TRACED
	var parts := ropa.build_base(sex) if base else ropa.build()
	if base:
		parts.erase("Bano")
		Ropa.shade(parts)
	var made := _skeleton(q, ropa.skirt_lines)
	var skeleton: Skeleton3D = made[0]
	var skin: Skin = made[1]
	root.add_child(skeleton)
	skeleton.owner = root
	# Lo que sube la suela.
	skeleton.position.y = 0.0 if base else Ropa.SOLE
	var own := sex == key
	var shapes := Rasgos.deltas(data, q)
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
	if args.has("pelo"):
		var maker := Mechones.new(ropa, parts)
		DirAccess.make_dir_recursive_absolute(HAIR_OUT.get_base_dir())
		for style in HAIRS[sex]:
			# Los que caen sobre los hombros, uno por constitución; los demás valen para las dos.
			if own or Mechones.STYLES[style].has("shoulders"):
				ResourceSaver.save(maker.build(style, skeleton), HAIR_OUT % [key, style], ResourceSaver.FLAG_COMPRESS)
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
	"hombre": {"skin_color": Color("a98270"), "brow_thick": 0.0048, "brow_arch": 0.0030, "brow_height": 0.0150, "lips": 0.40},
	"mujer": {"skin_color": Color("b38d7c"), "brow_thick": 0.0034, "brow_arch": 0.0055, "brow_height": 0.0195, "lips": 0.75},
}


func _material(part: String, key: String, m: Dictionary) -> Material:
	if part == "Pestanas":
		var lash := StandardMaterial3D.new()
		lash.albedo_color = Color("1d1411")
		lash.roughness = 0.8
		lash.cull_mode = BaseMaterial3D.CULL_DISABLED
		return lash
	var mat := ShaderMaterial.new()
	if part == "Ojos":
		mat.shader = load("res://assets/shaders/ojo.gdshader")
		mat.set_shader_parameter("eye_center", m["ojo"])
		return mat
	if part == "Boca":
		mat.shader = load("res://assets/shaders/boca.gdshader")
		mat.set_shader_parameter("mouth_center", m["boca"])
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
		if key in TRACED:
			mat.set_shader_parameter("color_tex", load(SKIN_COLOR % key))
			mat.set_shader_parameter("relief_tex", load(SKIN_RELIEF % key))
			mat.set_shader_parameter("painted_skin", SKIN_TONE[key])
			mat.set_shader_parameter("painted", 1.0)
			# Los trae la textura.
			mat.set_shader_parameter("lips", 0.0)
			mat.set_shader_parameter("tired", 0.0)
		if ResourceLoader.exists(MARK_OUT % key):
			mat.set_shader_parameter("mark_tex", load(MARK_OUT % key))
	if part == "Vendas":
		mat.set_shader_parameter("wrap_a", m["codo"])
		mat.set_shader_parameter("wrap_b", m["muneca"])
	return mat


## De qué hueso de la mano sale cada dedo.
const PALM := {"Thumb": "Hand", "Middle": "HandPalm2", "Ring": "HandPalm3", "Pinky": "HandPalm4"}


## Esqueleto con los huesos y los giros en reposo del de Mixamo y las medidas de este cuerpo, y la
## Skin que lleva la malla de la pose de MakeHuman (brazos bajados) a ese reposo (T-pose).
## Además de los de Mixamo: los cinco dedos de la mano y la palma (HandPalm), los del pie (Toe), los de giro
## (el cuello, el brazo, el antebrazo, el muslo y la espinilla se retuercen poco a poco, no de golpe en la
## articulación; los mueve HeroGestures) y las cadenas de lo que cuelga
## (HeroSprings): el faldón (skirt: sus puntos) y el pelo recogido, que cada peinado coloca.
func _skeleton(q: PackedVector3Array, skirt: Array) -> Array:
	var source := (load(RIG) as PackedScene).instantiate()
	var old: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
	var points: Dictionary = data.bone_points(q)
	var defs := []
	for i in old.get_bone_count():
		var bone_name := old.get_bone_name(i).trim_prefix("mixamorig_")
		if points.has(bone_name):
			var parent := old.get_bone_parent(i)
			var parent_name := old.get_bone_name(parent).trim_prefix("mixamorig_") if parent != -1 else ""
			if bone_name.ends_with("HandIndex1"):
				parent_name = bone_name.replace("Index1", "Palm1")
			defs.append([bone_name, parent_name,
					old.get_bone_rest(i).basis.orthonormalized(), old.get_bone_global_rest(i).basis.orthonormalized()])
			if bone_name.ends_with("Hand"):
				for n in [1, 2, 3, 4]:
					defs.append(["%sPalm%d" % [bone_name, n], bone_name, Basis.IDENTITY, Basis.IDENTITY])
	for side in ["Left", "Right"]:
		for finger in ["Thumb", "Middle", "Ring", "Pinky"]:
			for n in [1, 2, 3]:
				defs.append(["%sHand%s%d" % [side, finger, n], (side + PALM[finger]) if n == 1 else "%sHand%s%d" % [side, finger, n - 1],
						Basis.IDENTITY, Basis.IDENTITY])
	for side in ["Left", "Right"]:
		for part in ["Arm", "ForeArm", "UpLeg", "Leg"]:
			defs.append([side + part + "Twist", side + part])
			points[side + part + "Twist"] = points[side + part]
		points[side + "ForeArmTwist"] = points[side + "ForeArm"].lerp(points[side + "Hand"], 0.5)
		points[side + "LegTwist"] = points[side + "Leg"].lerp(points[side + "Foot"], 0.5)
		for toe in [1, 2, 3, 4, 5]:
			defs.append(["%sToe%d1" % [side, toe], side + "ToeBase"])
			defs.append(["%sToe%d2" % [side, toe], "%sToe%d1" % [side, toe]])
	defs.append(["NeckTwist", "Neck"])
	points["NeckTwist"] = points["Neck"].lerp(points["Head"], 0.5)
	for i in skirt.size():
		for k in 2:
			var bone := "Falda%d_%d" % [i, k + 1]
			defs.append([bone, "Hips" if k == 0 else "Falda%d_%d" % [i, k]])
			points[bone] = skirt[i][k]
	for chain in ["PeloA", "PeloB"]:
		for k in 4:
			defs.append([chain + str(k + 1), "Head" if k == 0 else chain + str(k)])
			points[chain + str(k + 1)] = points["Head"] + Vector3(0, -0.05 * k, -0.12)
	var tips := {"Arm": "ForeArm", "ForeArm": "Hand", "UpLeg": "Leg", "Leg": "Foot"}
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	var skin := Skin.new()
	_bind_points.clear()
	# Orientación de cada hueso en la pose de MakeHuman.
	var posed := {}
	for def in defs:
		var bone_name: String = def[0]
		var parent: String = def[1]
		var side := "Left" if bone_name.begins_with("Left") else ("Right" if bone_name.begins_with("Right") else "")
		var stem := bone_name.trim_prefix(side)
		# Los añadidos, con el giro de su padre.
		var rest: Basis = def[2] if def.size() > 2 else Basis.IDENTITY
		var basis: Basis = def[3] if def.size() > 2 else posed[parent]
		if def.size() == 2:
			pass
		elif stem.begins_with("Hand") and stem != "Hand":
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
		_bind_points.append(points[bone_name])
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


## Reparte el peso del brazo, el antebrazo y el muslo con su hueso de giro, según por dónde va el punto.
static func _with_twist(weights: Dictionary, p: Vector3, where: Dictionary) -> Dictionary:
	var out := weights.duplicate()
	for side: String in ["Left", "Right", ""]:
		for spec in [["Arm", "ForeArm", true], ["ForeArm", "Hand", false], ["UpLeg", "Leg", true], ["Leg", "Foot", false]] if side != "" \
				else [["Neck", "Head", false]]:
			var bone: String = side + spec[0]
			if not weights.has(bone):
				continue
			var a: Vector3 = where[bone]
			var b: Vector3 = where[side + spec[1]]
			var along := (p - a).dot(b - a) / (b - a).length_squared()
			# El brazo y el muslo se destuercen hacia el hombro y la cadera; el antebrazo sigue a la muñeca.
			var share := 1.0 - smoothstep(0.0, 0.75, along) if spec[2] else smoothstep(0.15, 0.95, along)
			out[bone] = weights[bone] * (1.0 - share)
			out[bone + "Twist"] = weights[bone] * share
	return out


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
	var where := {}
	for bind in skeleton.get_bone_count():
		where[skeleton.get_bone_name(bind).trim_prefix("mixamorig_")] = _bind_points[bind]
	for i in p.size():
		rest.append_array([p[i].x, p[i].y, p[i].z, 1.0])
		rest_n.append_array([normals[i].x, normals[i].y, normals[i].z])
		var w: Dictionary = _with_twist(geo["w"][i], p[i], where)
		var order := w.keys()
		order.sort_custom(func(x, y): return w[x] > w[y])
		var total := 0.0
		for k in mini(INFLUENCES, order.size()):
			total += w[order[k]]
		for k in INFLUENCES:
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
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return mesh
