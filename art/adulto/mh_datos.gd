extends RefCounted
## Lee los datos CC0 de MakeHuman (malla base, formas, esqueleto y pesos) y los deja en metros,
## con los huesos de Mixamo que usan los clips del juego.

## Hueso de MakeHuman → hueso de Mixamo (sin «mixamorig_»). Los que no están van con el padre.
const BONE_MAP := {
	"root": "Hips", "spine05": "Spine", "spine04": "Spine", "spine03": "Spine1", "spine02": "Spine2",
	"spine01": "Spine2", "neck01": "Neck", "neck02": "Neck", "neck03": "Neck", "head": "Head",
	"clavicle": "Shoulder", "shoulder01": "Shoulder", "upperarm01": "Arm", "upperarm02": "Arm",
	"lowerarm01": "ForeArm", "lowerarm02": "ForeArm", "wrist": "Hand",
	"finger1-1": "HandThumb1", "finger1-2": "HandThumb2", "finger1-3": "HandThumb3",
	"finger2-1": "HandIndex1", "finger2-2": "HandIndex2", "finger2-3": "HandIndex3",
	"finger3-1": "HandMiddle1", "finger3-2": "HandMiddle2", "finger3-3": "HandMiddle3",
	"finger4-1": "HandRing1", "finger4-2": "HandRing2", "finger4-3": "HandRing3",
	"finger5-1": "HandPinky1", "finger5-2": "HandPinky2", "finger5-3": "HandPinky3",
	"upperleg01": "UpLeg", "upperleg02": "UpLeg", "lowerleg01": "Leg", "lowerleg02": "Leg",
	"foot": "Foot",
	"toe1-1": "Toe11", "toe1-2": "Toe12", "toe2-1": "Toe21", "toe2-2": "Toe22", "toe3-1": "Toe31", "toe3-2": "Toe32",
	"toe4-1": "Toe41", "toe4-2": "Toe42", "toe5-1": "Toe51", "toe5-2": "Toe52",
	"metacarpal1": "HandPalm1", "metacarpal2": "HandPalm2", "metacarpal3": "HandPalm3", "metacarpal4": "HandPalm4",
}
## Articulación de MakeHuman (cabeza de ese hueso) en la que está cada hueso de Mixamo.
const JOINT_OF := {
	"Hips": "root", "Spine": "spine04", "Spine1": "spine03", "Spine2": "spine02", "Neck": "neck01",
	"Head": "head", "Shoulder": "clavicle", "Arm": "upperarm01", "ForeArm": "lowerarm01", "Hand": "wrist",
	"HandThumb1": "finger1-1", "HandThumb2": "finger1-2", "HandThumb3": "finger1-3",
	"HandIndex1": "finger2-1", "HandIndex2": "finger2-2", "HandIndex3": "finger2-3",
	"HandMiddle1": "finger3-1", "HandMiddle2": "finger3-2", "HandMiddle3": "finger3-3",
	"HandRing1": "finger4-1", "HandRing2": "finger4-2", "HandRing3": "finger4-3",
	"HandPinky1": "finger5-1", "HandPinky2": "finger5-2", "HandPinky3": "finger5-3",
	"UpLeg": "upperleg01", "Leg": "lowerleg01", "Foot": "foot", "ToeBase": "toe3-1",
	"Toe11": "toe1-1", "Toe12": "toe1-2", "Toe21": "toe2-1", "Toe22": "toe2-2", "Toe31": "toe3-1", "Toe32": "toe3-2",
	"Toe41": "toe4-1", "Toe42": "toe4-2", "Toe51": "toe5-1", "Toe52": "toe5-2",
	"HandPalm1": "metacarpal1", "HandPalm2": "metacarpal2", "HandPalm3": "metacarpal3", "HandPalm4": "metacarpal4",
}
## Los vértices del cuerpo van primero; detrás, las mallas auxiliares (ojos, ropa…).
const BODY_VERTS := 13380

var dir: String
var base := PackedVector3Array()
var uvs := PackedVector2Array()
## Caras por grupo: cada una, una lista de esquinas (vértice, uv).
var faces := {}
## Pesos por vértice: {hueso de Mixamo: peso}, y con el hueso original de MakeHuman.
var weights: Array[Dictionary] = []
var raw_weights: Array[Dictionary] = []
var joints := {}
var bones := {}


func _init(data_dir: String) -> void:
	dir = data_dir
	var f := FileAccess.open(dir + "3dobjs/base.obj", FileAccess.READ)
	var group := ""
	while not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("v "):
			var p := l.split(" ", false)
			base.append(Vector3(float(p[1]), float(p[2]), float(p[3])))
		elif l.begins_with("vt "):
			var p := l.split(" ", false)
			uvs.append(Vector2(float(p[1]), 1.0 - float(p[2])))
		elif l.begins_with("g "):
			group = l.substr(2).strip_edges()
			if not faces.has(group):
				faces[group] = []
		elif l.begins_with("f "):
			var corners := []
			for c in l.substr(2).split(" ", false):
				corners.append(Vector2i(int(c.get_slice("/", 0)) - 1, int(c.get_slice("/", 1)) - 1))
			faces[group].append(corners)
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "rigs/default.mhskel"))
	joints = rig["joints"]
	bones = rig["bones"]
	for i in base.size():
		weights.append({})
		raw_weights.append({})
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "rigs/default_weights.mhw"))["weights"]
	for bone in table:
		var target := mixamo_bone(bone)
		for pair in table[bone]:
			var i := int(pair[0])
			weights[i][target] = float(weights[i].get(target, 0.0)) + float(pair[1])
			raw_weights[i][bone] = float(pair[1])
	# Los de las mallas auxiliares no suman 1.
	for w in weights:
		var total := 0.0
		for bone in w:
			total += w[bone]
		for bone in w:
			w[bone] /= maxf(total, 1e-6)


func mixamo_bone(bone: String) -> String:
	var b := bone
	while b != "":
		var stem := b.get_slice(".", 0)
		if BONE_MAP.has(stem):
			var side := "Left" if b.ends_with(".L") else ("Right" if b.ends_with(".R") else "")
			return side + String(BONE_MAP[stem])
		var parent = bones[b]["parent"] if bones.has(b) else null
		b = parent if parent != null else ""
	return "Hips"


## Suma formas (.target) a la malla base: {ruta sin extensión: peso}. En metros, con los pies en
## el suelo.
func shape(mix: Dictionary) -> PackedVector3Array:
	var q := base.duplicate()
	var moved := delta(mix)
	for i in q.size():
		q[i] += moved[i] * 10.0
	var low := INF
	for i in BODY_VERTS:
		low = minf(low, q[i].y)
	for i in q.size():
		q[i] = (q[i] - Vector3(0, low, 0)) * 0.1
	return q


## Lo que mueve esa mezcla de formas a cada vértice, en metros.
func delta(mix: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(base.size())
	for path in mix:
		var f := FileAccess.open(path if path.begins_with("res://") else dir + "targets/" + path + ".target", FileAccess.READ)
		if f == null:
			push_error("Falta la forma " + path)
			continue
		var k: float = mix[path] * 0.1
		while not f.eof_reached():
			var l := f.get_line()
			if l == "" or l[0] == "#":
				continue
			var p := l.split(" ", false)
			out[int(p[0])] += Vector3(float(p[1]), float(p[2]), float(p[3])) * k
	return out


func joint(q: PackedVector3Array, bone: String, end := "head") -> Vector3:
	var ids: Array = joints["%s____%s" % [bone, end]]
	var sum := Vector3.ZERO
	for i in ids:
		sum += q[int(i)]
	return sum / ids.size()


## Posición de cada hueso de Mixamo en esa forma.
func bone_points(q: PackedVector3Array) -> Dictionary:
	var out := {}
	for key in JOINT_OF:
		if bones.has(JOINT_OF[key]):
			out[key] = joint(q, JOINT_OF[key])
		else:
			out["Left" + key] = joint(q, JOINT_OF[key] + ".L")
			out["Right" + key] = joint(q, JOINT_OF[key] + ".R")
	return out
