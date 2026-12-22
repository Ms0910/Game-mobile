class_name Ears
extends RefCounted
## Orejas del protagonista. No son piezas aparte: son formas de mezcla (blend shapes) de la
## malla del cuerpo que estiran la parte de arriba de la oreja humana hacia arriba, hacia
## atrás y un poco hacia fuera hasta acabar en punta. Así no hay costura, la oreja sigue
## siendo de la misma piel (mismo color, sombra de los pliegues y translucidez) y cambiar de
## estilo es solo cambiar el peso de la forma.
##
## Medidas en las coordenadas del OBJ en T-pose (metros, Y arriba, la cara mira a +Z), las
## mismas que la cara y el pelo, para la oreja derecha mirando de frente (x > 0); la otra es
## su reflejo. La oreja humana va de y = 0,54 a 0,66 y de z = -0,056 (detrás) a 0,01
## (delante); se une a la cabeza en x ≈ 0,217 y su borde de fuera llega a x ≈ 0,267.

## Estilos: cuánto se alarga la punta (metros) y hacia dónde (x fuera, y arriba, z atrás si
## es negativo); desde qué altura empieza a estirarse; cuánto se estrecha arriba para hacer
## la punta (0 = nada, 1 = todo en un punto) y en qué z queda la punta.
const STYLES := {
	## Un poco más largas que las humanas, con la punta suave.
	"puntiagudas": {"length": 0.038, "dir": Vector3(0.30, 1.0, -0.55), "from": 0.590,
		"pinch": 0.55, "tip_z": -0.040},
	## De elfo: largas, afiladas y hacia atrás, asomando por encima del pelo.
	"elfo": {"length": 0.150, "dir": Vector3(0.85, 1.0, -0.60), "from": 0.570,
		"pinch": 0.90, "tip_z": -0.045},
}
## Zona que se deforma: donde la oreja se une a la cabeza (por dentro de esto no se mueve)
## y la altura de arriba de la oreja (por encima solo hay cabeza).
const ROOT_X := Vector2(0.219, 0.236)
const TOP_Y := 0.660
const BOX_Y := Vector2(0.53, 0.675)
const BOX_Z := Vector2(-0.09, 0.06)


## Nombre de la forma de mezcla de un estilo.
static func shape_name(style: String) -> String:
	return "orejas_" + style


## Posiciones de la malla del cuerpo con las orejas del estilo dado. verts en la escala de
## la malla; s pasa de ella al OBJ (q = v / s).
static func deform(style: String, verts: PackedVector3Array, s: float) -> PackedVector3Array:
	var cfg: Dictionary = STYLES[style]
	var dir: Vector3 = (cfg["dir"] as Vector3).normalized()
	var length: float = cfg["length"]
	var from: float = cfg["from"]
	var out := verts.duplicate()
	for i in verts.size():
		var q := verts[i] / s
		var side := signf(q.x)
		var ax := absf(q.x)
		if ax < ROOT_X.x or q.y < BOX_Y.x or q.y > BOX_Y.y or q.z < BOX_Z.x or q.z > BOX_Z.y:
			continue
		# Fuera de la unión con la cabeza y por debajo de lo alto de la oreja.
		var free := smoothstep(ROOT_X.x, ROOT_X.y, ax) * (1.0 - smoothstep(TOP_Y + 0.002, BOX_Y.y, q.y))
		if free <= 0.0:
			continue
		# 0 donde empieza a estirarse, 1 arriba del todo.
		var t := clampf((q.y - from) / (TOP_Y - from), 0.0, 1.0)
		var lift := t * t * (3.0 - 2.0 * t)
		var p := Vector3(ax, q.y, q.z)
		# Se estrecha hacia la punta (de delante a atrás y de dentro a fuera), más cuanto
		# más arriba, y luego se alarga.
		var pinch: float = cfg["pinch"] * pow(lift, 1.6) * free
		p.z = lerpf(p.z, cfg["tip_z"], pinch)
		p.x = lerpf(p.x, 0.246, pinch * 0.6)
		p += dir * length * pow(lift, 1.8) * free
		p.x *= side
		out[i] = p * s
	return out


## Normales de la forma: las de la malla más lo que cambian las de los triángulos al
## deformarla (así donde no se mueve queda igual que antes, costuras de UV incluidas).
static func deform_normals(base: PackedVector3Array, shaped: PackedVector3Array,
		normals: PackedVector3Array, indices: PackedInt32Array, s: float) -> PackedVector3Array:
	var moved := {}
	for i in base.size():
		if not base[i].is_equal_approx(shaped[i]):
			moved[_key(base[i], s)] = true
	if moved.is_empty():
		return normals.duplicate()
	# Suma de las normales de los triángulos alrededor de cada punto (juntando los vértices
	# repetidos en las costuras), antes y después.
	var before := {}
	var after := {}
	for i in range(0, indices.size(), 3):
		var ia := indices[i]
		var ib := indices[i + 1]
		var ic := indices[i + 2]
		var keys := [_key(base[ia], s), _key(base[ib], s), _key(base[ic], s)]
		if not (moved.has(keys[0]) or moved.has(keys[1]) or moved.has(keys[2])):
			continue
		var n0 := (base[ic] - base[ia]).cross(base[ib] - base[ia])
		var n1 := (shaped[ic] - shaped[ia]).cross(shaped[ib] - shaped[ia])
		for k in keys:
			before[k] = before.get(k, Vector3.ZERO) + n0
			after[k] = after.get(k, Vector3.ZERO) + n1
	var out := normals.duplicate()
	for i in base.size():
		var k := _key(base[i], s)
		if not after.has(k):
			continue
		var b: Vector3 = before[k]
		var a: Vector3 = after[k]
		if b.length() < 1e-12 or a.length() < 1e-12:
			continue
		# Gira la normal lo mismo que ha girado la de los triángulos de alrededor.
		var rot := Quaternion(b.normalized(), a.normalized())
		out[i] = (rot * normals[i]).normalized()
	return out


## Punto redondeado a 0,1 mm en el OBJ, para juntar los vértices repetidos.
static func _key(v: Vector3, s: float) -> Vector3i:
	var q := v / s * 1e4
	return Vector3i(roundi(q.x), roundi(q.y), roundi(q.z))
