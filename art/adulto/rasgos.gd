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
	"boca_abierta": {EXPR + "mouth-open": 0.11},
	"boca_sorpresa": {EXPR + "mouth-open": 0.24, EXPR + "eyebrows-left-up": 0.5, EXPR + "eyebrows-right-up": 0.5},
	"boca_picara": {EXPR + "mouth-corner-puller": 0.60},
	"orejas_puntiagudas": {"ears/{lado}-ear-shape-pointed": 1.0},
	"orejas_elfo": {"ears/{lado}-ear-shape-pointed": 1.0},
	"parpadeo": {EXPR + "eye-left-closure": 1.0, EXPR + "eye-right-closure": 1.0},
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
