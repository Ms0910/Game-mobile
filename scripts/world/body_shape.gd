class_name BodyShape
extends RefCounted
## Complexión y constitución del protagonista. Como las orejas (Ears), no son otras mallas:
## cada cuerpo que no es el de la malla tal cual es una forma de mezcla (blend shape) de la
## malla del cuerpo, calculada en el juego al cargarla. Tiene los mismos vértices, la misma
## piel, los mismos pesos de hueso y las mismas animaciones, así que el pelo, la cara, la
## barba, las orejas y la sombra de los pliegues siguen encajando sin tocarlos. La cabeza no
## se mueve: todo queda por debajo de la barbilla.
##
## Hay dos rasgos independientes, así que salen cuatro cuerpos:
## - Complexión (STYLES): masculina (la malla tal cual) o femenina.
## - Constitución (BUILDS): normal o grande (más musculosa).
## Cada combinación es su propia forma (la femenina grande no es la suma de las dos: se
## calcula aplicando la grande encima de la femenina), y se pone una sola a la vez.
##
## El personaje tiene proporciones de muñeco chibi (cabeza grande, cuerpo pequeño), así que
## la diferencia es de silueta y nada más.
## - Femenina: estrecha la cintura, aplana un poco la barriga, ensancha un poco las caderas
##   por fuera (los muslos por dentro no se mueven), deja los hombros más caídos, y afina el
##   cuello, los brazos, las manos, las pantorrillas y los pies alrededor de sus huesos. El
##   resto lo hacen la cara (pestañas y labios, en el shader de la cara), el pelo y la ropa.
## - Grande: trapecio que sube un poco del cuello al hombro, pecho que sale algo por delante,
##   espalda más ancha (dorsales) y algo más abultada, barriga plana, cintura más estrecha (la V
##   con la espalda), cuello más grueso, muslos y pantorrillas más gruesos alrededor de sus
##   huesos, y brazos con forma: más gruesos donde va el músculo (deltoides, parte alta del
##   antebrazo) y más finos en el codo y la muñeca; si engordan por igual se ven gordos. Con la
##   complexión femenina es más suave (STRONG) y la cintura no se toca más. La altura, los
##   hombros más anchos y las piernas más largas no son de la malla: los pone HeroPose en los
##   huesos.
##   El tronco de la malla tiene muy pocos vértices (unos pocos cada 3 cm), así que la forma
##   solo cambia volúmenes anchos: la definición (el borde del pecho, los abdominales, la
##   columna, los omóplatos, bíceps, tríceps y gemelos) la dibuja el shader de la piel con un
##   relieve por píxel (`muscle` en piel.gdshader, que pone HeroModel). Y la forma se suaviza
##   sobre la propia malla (_smooth), que tiene muchos triángulos muy finos que con cualquier
##   cambio brusco se doblan y se ven como grietas.
##
## Medidas en las coordenadas del OBJ en T-pose (metros, Y arriba, la cara mira a +Z), las
## mismas que la cara y el pelo. En ellas la cintura (y ≈ 0,06) mide 0,177 de medio ancho,
## las caderas (y ≈ -0,2) 0,216 y los hombros (y ≈ 0,3) 0,22; la barbilla está en y ≈ 0,40.
## El pecho llega a z ≈ 0,15 (y ≈ 0,18) y la barriga, de muñeco, sale hasta z ≈ 0,20
## (y ≈ -0,05).

## Complexiones, en el orden en que se recorren en el editor. La primera es la malla tal cual.
const STYLES := ["masculino", "femenino"]
## Constituciones, en el mismo orden. La primera es la malla tal cual.
const BUILDS := ["normal", "grande"]

## --- Complexión femenina ---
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

## --- Constitución grande ---
## Por complexión (la femenina, más suave):
## - pec: cuánto sale el pecho por delante; abs: cuánto entra la barriga.
## - lats: cuánto salen de lado los dorsales; back: cuánto sale la espalda por detrás.
## - traps: cuánto sube el trapecio entre el cuello y el hombro.
## - waist: cuánto se estrecha la cintura de lado (fracción).
## - neck: cuánto engorda el cuello (1 = nada).
## - arm, forearm, thigh, calf: cuánto engorda cada tramo donde más (1 = nada; el resto del
##   tramo, menos, o más fino que antes, según su perfil en STRONG_LIMBS); hand, las manos.
const STRONG := {
	"masculino": {"pec": 0.016, "abs": 0.040, "lats": 0.022, "back": 0.016, "traps": 0.012,
		"waist": 0.09, "neck": 1.16, "arm": 1.14, "forearm": 1.14, "hand": 1.03, "thigh": 1.17,
		"calf": 1.18},
	"femenino": {"pec": 0.008, "abs": 0.022, "lats": 0.014, "back": 0.010, "traps": 0.006,
		"waist": 0.0, "neck": 1.08, "arm": 1.07, "forearm": 1.08, "hand": 1.0, "thigh": 1.13,
		"calf": 1.14},
}
## Pecho: centro de cada pectoral (|x|, y), lo que mide la zona de lado y por arriba, y lo que
## mide por debajo. Ancho y suave: el borde de abajo lo marca el relieve del shader.
const PEC := Vector2(0.070, 0.180)
const PEC_SPAN := Vector3(0.085, 0.080, 0.060)
## Barriga: altura, ancho de la zona (en y) y medio ancho (en x).
const ABS_Y := -0.04
const ABS_SPAN := Vector2(0.12, 0.20)
## Dorsales: altura y ancho de la zona (en y), y desde qué |x| salen.
const LATS_Y := 0.16
const LATS_SPAN := 0.075
## Trapecio: |x| del centro y medio ancho, y desde qué altura sube (la parte de arriba del
## hombro).
const TRAPS := Vector3(0.115, 0.050, 0.305)
## Espalda alta: altura y ancho de la zona (en y).
const BACK_Y := 0.22
const BACK_SPAN := 0.09
## Tramos que engordan, con su perfil a lo largo del hueso: [hueso, hasta, rasgo, perfil].
## El perfil dice cuánto del máximo hay en cada punto (0 = el hueso de salida, 1 = el de
## llegada): [t donde es máximo, ancho de la campana, lo que queda lejos de ahí;
## negativo, el hueso se afina].
const STRONG_LIMBS := [
	## Deltoides (cerca del hombro); el codo, más fino.
	["Arm", "ForeArm", "arm", [0.28, 0.36, -0.7]],
	## Lo gordo del antebrazo, cerca del codo; la muñeca, más fina.
	["ForeArm", "Hand", "forearm", [0.32, 0.32, -0.6]],
	## Muslo, más arriba que abajo.
	["UpLeg", "Leg", "thigh", [0.35, 0.50, 0.40]],
	## Gemelo, en la parte alta de la pantorrilla; nada en el tobillo.
	["Leg", "Foot", "calf", [0.28, 0.32, 0.10]],
]
## Hasta qué distancia del hueso engorda (como LIMB_REACH, algo más: el músculo está fuera).
const STRONG_REACH := Vector2(0.08, 0.14)
## Los muslos por dentro engordan menos (para no meterse en el otro al andar), y los brazos
## por la cara que da al tronco con los brazos caídos (la de abajo en la T-pose).
const THIGH_INNER := 0.35
const ARM_INNER := 0.35
## Suavizado de la forma grande sobre la malla (_smooth): veces y cuánto cada vez, y hasta
## cuántas veces se deshacen los triángulos que se dan la vuelta.
const SMOOTH_PASSES := 8
const SMOOTH_AMOUNT := 0.5
const UNFOLD_PASSES := 20
## Un triángulo cuya cara gira más que esto (coseno: 60°) cuenta como dado la vuelta: las
## astillas que giran tanto se ven como grietas aunque no lleguen a darse la vuelta.
const UNFOLD_COS := 0.5


## Nombre de la forma de mezcla de un cuerpo ("" para el de la malla tal cual).
static func shape_name(style: String, build: String = BUILDS[0]) -> String:
	if style == STYLES[0] and build == BUILDS[0]:
		return ""
	return "cuerpo" + ("_" + style if style != STYLES[0] else "") + ("_" + build if build != BUILDS[0] else "")


## Los cuerpos que son una forma de mezcla: [complexión, constitución] de cada uno.
static func shaped_bodies() -> Array:
	var out := []
	for style in STYLES:
		for build in BUILDS:
			if shape_name(style, build) != "":
				out.append([style, build])
	return out


## Posiciones de la malla del cuerpo de cada cuerpo con forma (shaped_bodies), por nombre
## de la forma. verts en la escala de la malla; s pasa de ella al OBJ (q = v / s). bones:
## posición de cada hueso en el OBJ, por nombre sin «mixamorig_» (LeftArm, Neck…). indices:
## los triángulos, para suavizar la constitución grande sobre la malla (_smooth).
static func deform_all(verts: PackedVector3Array, s: float, bones: Dictionary,
		indices: PackedInt32Array) -> Dictionary:
	var graph := _graph(verts, indices, s)
	var rest := _complexion(STYLES[0], verts, s, bones)
	var by_style := {STYLES[0]: rest}
	var out := {}
	for body_def in shaped_bodies():
		var style: String = body_def[0]
		if not by_style.has(style):
			by_style[style] = _complexion(style, verts, s, bones)
		out[shape_name(style, body_def[1])] = _to_mesh(
				_with_build(style, body_def[1], by_style[style], rest, bones, graph), s)
	return out


## Posiciones de la malla del cuerpo con la complexión y la constitución dadas (como
## deform_all, para un cuerpo). graph: el de _graph, para suavizar la constitución grande;
## sin él no se suaviza.
static func deform(style: String, build: String, verts: PackedVector3Array, s: float,
		bones: Dictionary, graph: Array = []) -> PackedVector3Array:
	var rest := _complexion(STYLES[0], verts, s, bones)
	var base := _complexion(style, verts, s, bones) if style != STYLES[0] else rest
	return _to_mesh(_with_build(style, build, base, rest, bones, graph), s)


## Puntos de la malla en el OBJ con la complexión dada.
static func _complexion(style: String, verts: PackedVector3Array, s: float, bones: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(verts.size())
	var feminine := style == "femenino"
	var limbs := _limb_segments(bones) if feminine else []
	for i in verts.size():
		var q := verts[i] / s
		out[i] = _feminine(q, limbs, bones) if feminine else q
	return out


## Los puntos de una complexión (base, en el OBJ) con la constitución dada encima. rest: los
## de la malla tal cual, que dicen dónde está cada punto. Lo que añade la constitución se
## calcula aparte, para suavizarlo sobre la malla (_smooth, con graph).
static func _with_build(style: String, build: String, base: PackedVector3Array,
		rest: PackedVector3Array, bones: Dictionary, graph: Array) -> PackedVector3Array:
	if build != "grande":
		return base
	var params: Dictionary = STRONG.get(style, STRONG[STYLES[0]])
	var strong_limbs := _strong_segments(bones)
	var extra := PackedVector3Array()
	extra.resize(base.size())
	for i in base.size():
		# La cabeza no se toca.
		if rest[i].y < NECK_TOP:
			extra[i] = _strong(rest[i], base[i], strong_limbs, bones, params) - base[i]
	if not graph.is_empty():
		extra = _smooth(extra, base, rest, graph)
	var out := base.duplicate()
	for i in out.size():
		out[i] += extra[i]
	return out


## Del OBJ a la escala de la malla.
static func _to_mesh(points: PackedVector3Array, s: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(points.size())
	for i in points.size():
		out[i] = points[i] * s
	return out


# --- Complexión femenina ------------------------------------------------------------

## Un punto del cuerpo con la complexión femenina (en el OBJ).
static func _feminine(q: Vector3, limbs: Array, bones: Dictionary) -> Vector3:
	var p := _shape_torso(q)
	# Brazos, manos y piernas: más finos alrededor de su hueso. Cada punto va con el
	# tramo más cercano de su lado.
	var near := _nearest(q, limbs)
	if not near.is_empty():
		var seg: Array = near[0]
		var c: Vector3 = near[1]
		var factor: float = seg[2]
		# Solo lo que es de verdad de la extremidad: los brazos, por fuera del hombro;
		# las piernas, por debajo del muslo.
		# Los pies no: van por debajo del tobillo.
		var w := 1.0 - smoothstep(LIMB_REACH.x, LIMB_REACH.y, near[2])
		if seg[3] == "arm":
			w *= smoothstep(0.20, 0.26, absf(q.x))
		else:
			w *= (1.0 - smoothstep(-0.56, -0.48, q.y)) * smoothstep(-0.88, -0.80, q.y)
		p = p.lerp(c + (p - c) * factor, w)
	# Cuello: más fino hasta debajo de la barbilla (la nuez y la nuca, no la cara).
	p = _scale_neck(q, p, bones, NECK)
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
	return p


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


# --- Constitución grande -------------------------------------------------------------

## Un punto del cuerpo con la constitución grande: q es el de la malla tal cual (en el OBJ),
## que dice dónde está, y p el que ya lleva la complexión, que es el que se mueve.
static func _strong(q: Vector3, p: Vector3, limbs: Array, bones: Dictionary, k: Dictionary) -> Vector3:
	var ax := absf(q.x)
	var side := signf(q.x) if q.x != 0.0 else 1.0
	# Lo que es del tronco (los brazos salen por fuera de |x| ≈ 0,2).
	var trunk := 1.0 - smoothstep(0.19, 0.25, ax)
	# Pecho: sale un poco por delante (el borde de abajo lo marca el relieve del shader).
	var dy := q.y - PEC.y
	var gp := _bell((ax - PEC.x) / PEC_SPAN.x) * _bell(dy / (PEC_SPAN.y if dy > 0.0 else PEC_SPAN.z)) \
			* smoothstep(0.03, 0.10, q.z) * trunk
	p.z += float(k["pec"]) * gp
	# Barriga: plana (entra más donde más sale), sin tocar las caderas ni el pecho.
	var ga := _bell((q.y - ABS_Y) / ABS_SPAN.x) * (1.0 - smoothstep(ABS_SPAN.y * 0.25, ABS_SPAN.y, ax)) \
			* smoothstep(0.02, 0.18, q.z)
	p.z -= float(k["abs"]) * ga
	# Cintura: algo más estrecha de lado, para que se vea la V con la espalda (con la
	# complexión femenina, nada: ya la estrecha).
	var gw := _bell((q.y - WAIST_Y) / WAIST_SPAN) * trunk
	p.x *= 1.0 - float(k["waist"]) * gw
	# Dorsales: la espalda se ensancha bajo las axilas (forma de V con la cintura).
	var gl := _bell((q.y - LATS_Y) / LATS_SPAN) * smoothstep(0.09, 0.16, ax) * trunk \
			* (1.0 - smoothstep(0.04, 0.12, q.z))
	p.x += side * float(k["lats"]) * gl
	# Espalda alta: algo más abultada por detrás.
	var gk := _bell((q.y - BACK_Y) / BACK_SPAN) * smoothstep(-0.04, -0.10, q.z) * trunk
	p.z -= float(k["back"]) * gk
	# Trapecio: lo de arriba entre el cuello y el hombro sube (el cuello parece más corto y
	# los hombros más fuertes). Por debajo de la barbilla.
	var gt := _bell((ax - TRAPS.x) / TRAPS.y) * smoothstep(TRAPS.z, TRAPS.z + 0.03, q.y) \
			* (1.0 - smoothstep(0.37, NECK_TOP, q.y))
	p.y += float(k["traps"]) * gt
	# Cuello: más grueso hasta debajo de la barbilla.
	p = _scale_neck(q, p, bones, float(k["neck"]))
	# Brazos, piernas y manos: más gruesos alrededor de su hueso.
	var near := _nearest(q, limbs)
	if not near.is_empty():
		var seg: Array = near[0]
		var c: Vector3 = near[1]
		var t: float = near[3]
		var key: String = seg[2]
		var profile: Array = seg[3]
		var peak: float = k[key]
		var amount := lerpf(profile[2], 1.0, _bell((t - profile[0]) / profile[1]))
		var factor := 1.0 + (peak - 1.0) * amount
		# La mano: más allá de la muñeca, todo igual.
		if key == "forearm" and t > 1.0:
			factor = lerpf(1.0 + (peak - 1.0) * profile[2], k["hand"], smoothstep(1.0, 1.25, t))
		var w := 1.0 - smoothstep(STRONG_REACH.x, STRONG_REACH.y, near[2])
		var out := p - c
		match key:
			"arm", "forearm":
				# Lo de debajo del brazo en la T-pose es lo que da al tronco con los brazos
				# caídos: engorda menos, para no meterse en la espalda ni en la cadera.
				var under := 1.0 - smoothstep(-0.045, 0.005, q.y - c.y)
				factor = 1.0 + (factor - 1.0) * lerpf(1.0, ARM_INNER, under)
				if key == "arm":
					# Desde el hombro (el deltoides se une al tronco), pero la axila no baja.
					w *= smoothstep(0.12, 0.22, ax)
					w *= 1.0 - under * (1.0 - smoothstep(0.20, 0.26, ax))
			"thigh":
				# Desde debajo de la cadera, y por dentro, menos.
				w *= 1.0 - smoothstep(-0.30, -0.20, q.y)
				var outward := (q.x - c.x) * signf(c.x) / maxf(near[2], 1e-6)
				var inner := 1.0 - smoothstep(-0.5, 0.5, outward)
				factor = 1.0 + (factor - 1.0) * lerpf(1.0, THIGH_INNER, inner)
			"calf":
				# Hasta el tobillo; el pie no.
				w *= smoothstep(-0.86, -0.78, q.y)
		p = p.lerp(c + out * factor, w)
	return p


## Tramos que engordan en el OBJ: [desde, hasta, rasgo de STRONG, perfil, hasta dónde sigue
## el eje (1 = el hueso de llegada)].
static func _strong_segments(bones: Dictionary) -> Array:
	var out := []
	for side in ["Left", "Right"]:
		for limb in STRONG_LIMBS:
			var a = bones.get(side + limb[0])
			var b = bones.get(side + limb[1])
			if a != null and b != null:
				out.append([a, b, limb[2], limb[3], 3.0 if limb[1] == "Hand" else 1.0])
	return out


# --- Común --------------------------------------------------------------------------

## Vecinos de cada punto de la malla, juntando los vértices repetidos en las costuras de UV:
## [punto de cada vértice, primer vértice de cada punto, inicio de los vecinos de cada punto
## (uno más que puntos), vecinos, los tres puntos de cada triángulo]. Lo usa _smooth.
static func _graph(verts: PackedVector3Array, indices: PackedInt32Array, s: float) -> Array:
	var point_of := PackedInt32Array()
	point_of.resize(verts.size())
	var first := PackedInt32Array()
	var by_key := {}
	for i in verts.size():
		var key := Ears._key(verts[i], s)
		var point: int = by_key.get(key, -1)
		if point == -1:
			point = first.size()
			by_key[key] = point
			first.append(i)
		point_of[i] = point
	# Cada lado de cada triángulo, en los dos sentidos.
	var count := first.size()
	var degree := PackedInt32Array()
	degree.resize(count + 1)
	for i in indices.size():
		degree[point_of[indices[i]]] += 2
	var start := PackedInt32Array()
	start.resize(count + 1)
	for p in count:
		start[p + 1] = start[p] + degree[p]
	var fill := start.duplicate()
	var neighbors := PackedInt32Array()
	neighbors.resize(start[count])
	for t in range(0, indices.size(), 3):
		for e in 3:
			var a := point_of[indices[t + e]]
			var b := point_of[indices[t + (e + 1) % 3]]
			neighbors[fill[a]] = b
			fill[a] += 1
			neighbors[fill[b]] = a
			fill[b] += 1
	var triangles := PackedInt32Array()
	for t in range(0, indices.size(), 3):
		var a := point_of[indices[t]]
		var b := point_of[indices[t + 1]]
		var c := point_of[indices[t + 2]]
		if a != b and b != c and a != c:
			triangles.append_array([a, b, c])
	return [point_of, first, start, neighbors, triangles]


## Suaviza un desplazamiento por la malla (cada punto se acerca a la media de sus vecinos,
## SMOOTH_PASSES veces). En el tronco hay muy pocos vértices (unos pocos cada 3 cm), y una
## forma con curvas más cortas que eso se ve a manchas de bordes duros; suavizando sobre la
## propia malla, donde hay pocos vértices se suaviza más. Después, como la malla tiene muchos
## triángulos muy finos que se dan la vuelta con poco (y se ven como grietas), los puntos de
## los que se dan la vuelta se mueven juntos (el triángulo entero) hasta que no quede ninguno (o
## UNFOLD_PASSES veces). base: las posiciones a las que se suma (en el OBJ); rest, las de la
## malla tal cual, con las que se compara si un triángulo se ha dado la vuelta. La cabeza (por
## encima de NECK_TOP) no se mueve.
static func _smooth(moves: PackedVector3Array, base: PackedVector3Array, rest_in: PackedVector3Array,
		graph: Array) -> PackedVector3Array:
	var point_of: PackedInt32Array = graph[0]
	var first: PackedInt32Array = graph[1]
	var start: PackedInt32Array = graph[2]
	var neighbors: PackedInt32Array = graph[3]
	var triangles: PackedInt32Array = graph[4]
	var count := first.size()
	var d := PackedVector3Array()
	d.resize(count)
	var rest := PackedVector3Array()
	rest.resize(count)
	var at := PackedVector3Array()
	at.resize(count)
	var free := PackedByteArray()
	free.resize(count)
	for p in count:
		d[p] = moves[first[p]]
		at[p] = base[first[p]]
		rest[p] = rest_in[first[p]]
		free[p] = 1 if rest[p].y < NECK_TOP and start[p + 1] > start[p] else 0
	for pass_index in SMOOTH_PASSES:
		var next := d.duplicate()
		for p in count:
			if free[p] == 0:
				continue
			next[p] = d[p].lerp(_neighbor_mean(d, p, start, neighbors), SMOOTH_AMOUNT)
		d = next
	# Solo los triángulos que se mueven pueden darse la vuelta.
	var moving := PackedInt32Array()
	for t in range(0, triangles.size(), 3):
		var a := triangles[t]
		var b := triangles[t + 1]
		var c := triangles[t + 2]
		if d[a] != Vector3.ZERO or d[b] != Vector3.ZERO or d[c] != Vector3.ZERO:
			moving.append_array([a, b, c])
	for pass_index in UNFOLD_PASSES:
		# Cada triángulo dado la vuelta se mueve entero (sus tres puntos, con la media de lo
		# que se movían): así no puede darse la vuelta. Un punto de varios, la media de todos.
		var sum := PackedVector3Array()
		sum.resize(count)
		var hits := PackedInt32Array()
		hits.resize(count)
		var any := false
		for t in range(0, moving.size(), 3):
			var a := moving[t]
			var b := moving[t + 1]
			var c := moving[t + 2]
			var before := (rest[c] - rest[a]).cross(rest[b] - rest[a])
			var after := (at[c] + d[c] - at[a] - d[a]).cross(at[b] + d[b] - at[a] - d[a])
			if before.length_squared() > 1e-16 and before.dot(after) <= UNFOLD_COS * before.length() * after.length():
				var mean := (d[a] + d[b] + d[c]) / 3.0
				sum[a] += mean
				sum[b] += mean
				sum[c] += mean
				hits[a] += 1
				hits[b] += 1
				hits[c] += 1
				any = true
		if not any:
			break
		for p in count:
			if hits[p] > 0 and free[p] == 1:
				d[p] = sum[p] / float(hits[p])
	var out := PackedVector3Array()
	out.resize(moves.size())
	for i in moves.size():
		out[i] = d[point_of[i]]
	return out


static func _neighbor_mean(d: PackedVector3Array, p: int, start: PackedInt32Array,
		neighbors: PackedInt32Array) -> Vector3:
	var sum := Vector3.ZERO
	for n in range(start[p], start[p + 1]):
		sum += d[neighbors[n]]
	return sum / float(start[p + 1] - start[p])


## El tramo más cercano a q de su lado: [tramo, punto del eje, distancia, t a lo largo del
## eje], o [] si no hay. Cada tramo es [desde, hasta, …, hasta dónde sigue el eje].
static func _nearest(q: Vector3, segments: Array) -> Array:
	var best := []
	var best_d := INF
	for seg in segments:
		var a: Vector3 = seg[0]
		if signf(a.x) != signf(q.x):
			continue
		var ab: Vector3 = seg[1] - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, seg[seg.size() - 1])
		var c := a + ab * t
		var d := q.distance_to(c)
		if d < best_d:
			best_d = d
			best = [seg, c, d, t]
	return best


## Cuello más fino (factor < 1) o más grueso (> 1) alrededor de su hueso, hasta debajo de la
## barbilla (la nuez y la nuca, no la cara).
static func _scale_neck(q: Vector3, p: Vector3, bones: Dictionary, factor: float) -> Vector3:
	var neck = bones.get("Neck")
	if neck == null or bones.get("Head") == null or q.y >= NECK_TOP or q.y <= 0.30:
		return p
	var axis: Vector3 = neck
	var c := Vector3(axis.x, q.y, axis.z)
	var w := smoothstep(0.30, 0.345, q.y) * (1.0 - smoothstep(0.37, NECK_TOP, q.y)) \
			* (1.0 - smoothstep(0.08, 0.12, absf(q.x)))
	return p.lerp(c + (p - c) * factor, w)


## Campana suave: 1 en el centro, ~0 a partir de 2.
static func _bell(t: float) -> float:
	return exp(-t * t)
