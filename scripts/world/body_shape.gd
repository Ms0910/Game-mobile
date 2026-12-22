class_name BodyShape
extends RefCounted
## Complexión del protagonista. Como las orejas (Ears), no es otra malla: el cuerpo femenino
## es una forma de mezcla (blend shape) de la malla del cuerpo, calculada en el juego al
## cargarla. Tiene los mismos vértices, la misma piel, los mismos pesos de hueso y las
## mismas animaciones, así que el pelo, la cara, la barba, las orejas y la sombra de los
## pliegues siguen encajando sin tocarlos. La cabeza no se mueve: todo queda por debajo de
## la barbilla.
##
## El personaje tiene proporciones de muñeco chibi (cabeza grande, cuerpo pequeño), así que
## la diferencia es de silueta y nada más: la forma estrecha la cintura, aplana un poco la
## barriga, ensancha un poco las caderas por fuera (los muslos por dentro no se mueven), deja
## los hombros más caídos, y afina el cuello, los brazos, las manos, las pantorrillas y los
## pies alrededor de sus huesos. El resto lo hacen la cara (pestañas y labios, en el shader de
## la cara), el pelo y la ropa.
##
## Medidas en las coordenadas del OBJ en T-pose (metros, Y arriba, la cara mira a +Z), las
## mismas que la cara y el pelo. En ellas la cintura (y ≈ 0,06) mide 0,177 de medio ancho,
## las caderas (y ≈ -0,2) 0,216 y los hombros (y ≈ 0,3) 0,22; la barbilla está en y ≈ 0,40.

## Complexiones, en el orden en que se recorren en el editor. La primera es la malla tal cual.
const STYLES := ["masculino", "femenino"]
## Nombre de la forma de mezcla de cada complexión (salvo la primera).
const SHAPE_NAMES := {"femenino": "cuerpo_femenino"}

## Cintura: altura, ancho de la zona (en y), cuánto se estrecha de lado y de delante a atrás,
## y la z del eje del tronco (entre la barriga y la espalda).
const WAIST_Y := 0.06
const WAIST_SPAN := 0.11
const WAIST_X := 0.12
const WAIST_Z := 0.06
const TORSO_Z := 0.035
## Caderas: altura, ancho de la zona y cuánto salen por fuera (la curva baja hasta el muslo).
const HIP_Y := -0.21
const HIP_SPAN := 0.14
const HIP_OUT := 0.016
## Barriga: menos abultada por delante (altura, ancho de la zona y cuánto entra).
const BELLY_Y := -0.02
const BELLY_SPAN := 0.11
const BELLY_IN := 0.020
## Hombros: más caídos (|x| y altura de lo alto del hombro, y cuánto baja).
const SHOULDER := Vector2(0.165, 0.335)
const SHOULDER_DROP := 0.010
## Pies: más estrechos de lado, alrededor de su eje (ni más cortos ni más bajos: la planta
## sigue en el suelo).
const FOOT_NARROW := 0.90
## Cuánto se afina cada tramo alrededor de su hueso (1 = nada): [hueso, hasta, factor]. El
## antebrazo sigue más allá de la muñeca, así que la mano se afina sin acortarse (sus huesos
## no se mueven: si se acortara, los dedos se doblarían por otro sitio).
const LIMBS := [
	["Arm", "ForeArm", 0.88],
	["ForeArm", "Hand", 0.91],
	["Leg", "Foot", 0.93],
]
## Hasta qué distancia del hueso llega lo que se afina (más allá es el tronco o la otra
## pierna).
const LIMB_REACH := Vector2(0.075, 0.105)
## Cuello: cuánto se afina, alrededor del hueso del cuello, y hasta qué altura (por encima
## ya no se toca, para no mover la barbilla ni la cara).
const NECK := 0.90
const NECK_TOP := 0.395


## Nombre de la forma de mezcla de una complexión ("" para la que es la malla tal cual).
static func shape_name(style: String) -> String:
	return SHAPE_NAMES.get(style, "")


## Posiciones de la malla del cuerpo con la complexión dada. verts en la escala de la malla;
## s pasa de ella al OBJ (q = v / s). bones: posición de cada hueso en el OBJ, por nombre sin
## «mixamorig_» (LeftArm, Neck…).
static func deform(style: String, verts: PackedVector3Array, s: float, bones: Dictionary) -> PackedVector3Array:
	var out := verts.duplicate()
	if style != "femenino":
		return out
	var limbs := _limb_segments(bones)
	var neck = bones.get("Neck")
	var head = bones.get("Head")
	for i in verts.size():
		var q := verts[i] / s
		var p := _shape_torso(q)
		# Brazos, manos y piernas: más finos alrededor de su hueso. Cada punto va con el
		# tramo más cercano de su lado.
		var best := -1
		var best_d := INF
		var best_c := Vector3.ZERO
		for k in limbs.size():
			var seg: Array = limbs[k]
			var a: Vector3 = seg[0]
			if signf(a.x) != signf(q.x):
				continue
			var ab: Vector3 = seg[1] - a
			var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, seg[4])
			var c := a + ab * t
			var d := q.distance_to(c)
			if d < best_d:
				best_d = d
				best = k
				best_c = c
		if best != -1:
			var seg: Array = limbs[best]
			var factor: float = seg[2]
			# Solo lo que es de verdad de la extremidad: los brazos, por fuera del hombro;
			# las piernas, por debajo del muslo.
			# Los pies no: van por debajo del tobillo.
			var w := 1.0 - smoothstep(LIMB_REACH.x, LIMB_REACH.y, best_d)
			if seg[3] == "arm":
				w *= smoothstep(0.20, 0.26, absf(q.x))
			else:
				w *= (1.0 - smoothstep(-0.56, -0.48, q.y)) * smoothstep(-0.88, -0.80, q.y)
			p = p.lerp(best_c + (p - best_c) * factor, w)
		# Cuello: más fino hasta debajo de la barbilla (la nuez y la nuca, no la cara).
		if neck != null and head != null and q.y < NECK_TOP and q.y > 0.30:
			var axis: Vector3 = neck
			var c := Vector3(axis.x, q.y, axis.z)
			var w := smoothstep(0.30, 0.345, q.y) * (1.0 - smoothstep(0.37, NECK_TOP, q.y)) \
					* (1.0 - smoothstep(0.08, 0.12, absf(q.x)))
			p = p.lerp(c + (p - c) * NECK, w)
		# Pies: más estrechos de lado alrededor de la línea del tobillo a los dedos.
		if q.y < -0.78:
			var side := "Left" if q.x > 0.0 else "Right"
			var foot = bones.get(side + "Foot")
			var toe = bones.get(side + "ToeBase")
			if foot != null and toe != null:
				var ft: Vector3 = foot
				var tt: Vector3 = toe
				var t := clampf((q.z - ft.z) / maxf(tt.z - ft.z, 1e-6), 0.0, 1.0)
				var fx := lerpf(ft.x, tt.x, t)
				var w := smoothstep(-0.78, -0.84, q.y) * (1.0 - smoothstep(0.08, 0.12, absf(q.x - fx)))
				p.x = lerpf(p.x, fx + (p.x - fx) * FOOT_NARROW, w)
		out[i] = p * s
	return out


## Cintura y caderas (en el OBJ).
static func _shape_torso(q: Vector3) -> Vector3:
	var p := q
	var ax := absf(q.x)
	var side := signf(q.x) if q.x != 0.0 else 1.0
	# Cintura: se estrecha hacia el eje del tronco (no los brazos, que salen por fuera).
	var gw := _bell((q.y - WAIST_Y) / WAIST_SPAN) * (1.0 - smoothstep(0.20, 0.26, ax))
	p.x *= 1.0 - WAIST_X * gw
	p.z = TORSO_Z + (p.z - TORSO_Z) * (1.0 - WAIST_Z * gw)
	# Caderas: salen por fuera; los muslos por dentro se quedan donde están.
	var gh := _bell((q.y - HIP_Y) / HIP_SPAN)
	p.x += side * HIP_OUT * gh * smoothstep(0.06, 0.20, ax)
	# Barriga: entra un poco por delante, más en el centro.
	var gb := _bell((q.y - BELLY_Y) / BELLY_SPAN) * smoothstep(0.06, 0.15, q.z) \
			* (1.0 - smoothstep(0.10, 0.19, ax))
	p.z -= BELLY_IN * gb
	# Hombros: lo de arriba baja un poco, así caen más suaves hacia el brazo.
	var gs := _bell((ax - SHOULDER.x) / 0.055) * _bell((q.y - SHOULDER.y) / 0.035)
	p.y -= SHOULDER_DROP * gs
	return p


## Tramos de las extremidades en el OBJ: [desde, hasta, factor, "arm" o "leg", hasta dónde
## sigue el eje (1 = el hueso de llegada)].
static func _limb_segments(bones: Dictionary) -> Array:
	var out := []
	for side in ["Left", "Right"]:
		for limb in LIMBS:
			var a = bones.get(side + limb[0])
			var b = bones.get(side + limb[1])
			if a != null and b != null:
				out.append([a, b, limb[2], "leg" if limb[0] == "Leg" else "arm",
					3.0 if limb[1] == "Hand" else 1.0])
	return out


## Campana suave: 1 en el centro, ~0 a partir de 2.
static func _bell(t: float) -> float:
	return exp(-t * t)
