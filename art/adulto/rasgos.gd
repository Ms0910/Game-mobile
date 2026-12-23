extends RefCounted
## Rasgos de la cara de los adultos, hechos con las formas CC0 de MakeHuman: cada uno sale como una
## forma de mezcla (blend shape) de la malla, que AdultModel pone a 0 o a 1. Los estilos que no
## están aquí (ojos «normales», nariz «recta», boca «neutra», orejas «humanas») son la cara tal cual.

const EXPR := "expression/units/caucasian/"
## Nombre de la forma (rasgo_estilo) → {forma de MakeHuman: peso}. «{lado}» son las dos mitades.
const SHAPES := {
	"ojos_almendrados": {"eyes/{lado}-eye-corner2-up": 0.75, "eyes/{lado}-eye-height2-decr": 0.45},
	"ojos_grandes": {"eyes/{lado}-eye-scale-incr": 0.35, "eyes/{lado}-eye-height2-incr": 0.55},
	"ojos_caidos": {"eyes/{lado}-eye-corner2-down": 0.80, "eyes/{lado}-eye-eyefold-down": 0.5},
	"nariz_boton": {"nose/nose-scale-vert-decr": 0.5, "nose/nose-point-width-incr": 0.45, "nose/nose-point-up": 0.3, "nose/nose-curve-concave": 0.3},
	"nariz_respingona": {"nose/nose-point-up": 0.75, "nose/nose-curve-concave": 0.6},
	"nariz_ancha": {"nose/nose-width3-incr": 0.6, "nose/nose-width2-incr": 0.5, "nose/nose-flaring-incr": 0.5},
	"nariz_aguilena": {"nose/nose-hump-incr": 0.80, "nose/nose-point-down": 0.22},
	"boca_sonrisa": {EXPR + "mouth-corner-puller": 0.40},
	"boca_picara": {EXPR + "mouth-corner-puller": 0.60},
	"orejas_puntiagudas": {"ears/{lado}-ear-shape-pointed": 1.0},
	"orejas_elfo": {"ears/{lado}-ear-shape-pointed": 1.0},
	"parpadeo": {EXPR + "eye-left-closure": 1.0, EXPR + "eye-right-closure": 1.0},
	# Músculos de la cara, que HeroFace mezcla para hacer las expresiones.
	"gesto_abrir": {EXPR + "mouth-open": 1.0},
	"gesto_sonreir": {EXPR + "mouth-corner-puller": 1.0},
	"gesto_caer": {EXPR + "mouth-depression": 1.0},
	"gesto_redondear": {EXPR + "mouth-pursing": 1.0},
	"gesto_ensenar": {EXPR + "mouth-upward-retraction": 1.0},
	"gesto_apretar": {EXPR + "mouth-compression": 1.0},
	"gesto_ojos_abiertos": {EXPR + "eye-left-opened-up": 1.0, EXPR + "eye-right-opened-up": 1.0},
	"gesto_ojos_entornados": {EXPR + "eye-left-slit": 1.0, EXPR + "eye-right-slit": 1.0},
	"gesto_cejas_abajo": {EXPR + "eyebrows-left-down": 1.0, EXPR + "eyebrows-right-down": 1.0},
	"gesto_cejas_dentro": {EXPR + "eyebrows-left-inner-up": 1.0, EXPR + "eyebrows-right-inner-up": 1.0},
	"gesto_cejas_arriba": {EXPR + "eyebrows-left-up": 1.0, EXPR + "eyebrows-right-up": 1.0,
		EXPR + "eyebrows-left-extern-up": 0.5, EXPR + "eyebrows-right-extern-up": 0.5},
	"gesto_nariz": {EXPR + "nose-left-elevation": 1.0, EXPR + "nose-right-elevation": 1.0},
}
## Cuánto se estiran las puntas (metros): hacia fuera, arriba y atrás.
const EAR_PULL := {"orejas_puntiagudas": Vector3(0.004, 0.012, -0.006), "orejas_elfo": Vector3(0.016, 0.034, -0.026)}


## Lo que mueve cada forma a cada vértice de MakeHuman: {nombre: desplazamientos en metros}.
static func deltas(data: RefCounted, q: PackedVector3Array) -> Dictionary:
	var out := {}
	for name in SHAPES:
		var mix := {}
		for path: String in SHAPES[name]:
			for side in (["l", "r"] if path.contains("{lado}") else [""]):
				mix[path.replace("{lado}", side)] = SHAPES[name][path]
		var d: PackedVector3Array = data.delta(mix)
		if name == "gesto_abrir":
			_lower_tongue(data, q, d)
		if name == "boca_picara":
			# La sonrisa, solo de un lado.
			for i in d.size():
				d[i] *= smoothstep(-0.006, 0.014, q[i].x)
		if EAR_PULL.has(name):
			var pull: Vector3 = EAR_PULL[name]
			# Tira de lo que la forma de MakeHuman ya afila (la punta), más cuanto más lo mueve.
			var most := 0.0
			for i in data.BODY_VERTS:
				most = maxf(most, d[i].length())
			for i in data.BODY_VERTS:
				d[i] += Vector3(pull.x * signf(q[i].x), pull.y, pull.z) * pow(d[i].length() / most, 1.5)
		out[name] = d
	return out


## La lengua baja con la mandíbula, como los dientes de abajo (la forma de MakeHuman la deja casi quieta):
## se les ajusta una recta, que la mandíbula gira y lo de delante baja más.
static func _lower_tongue(data: RefCounted, q: PackedVector3Array, d: PackedVector3Array) -> void:
	var count := 0.0
	var mean_z := 0.0
	var mean := Vector3.ZERO
	var cross := Vector3.ZERO
	var square := 0.0
	var jaw := {}
	for face in data.faces["helper-lower-teeth"]:
		for c in face:
			jaw[c.x] = true
	for i in jaw:
		count += 1.0
		mean_z += q[i].z
		mean += d[i]
	mean_z /= count
	mean /= count
	for i in jaw:
		cross += (d[i] - mean) * (q[i].z - mean_z)
		square += pow(q[i].z - mean_z, 2.0)
	var tongue := {}
	for face in data.faces["helper-tongue"]:
		for c in face:
			tongue[c.x] = true
	for i in tongue:
		d[i] = mean + cross / square * (q[i].z - mean_z)
