extends RefCounted
## Ropa base del protagonista adulto, sacada de las mallas auxiliares de MakeHuman (un traje de
## cuerpo entero y una falda): túnica sin mangas con faldón y cinturón, pantalón, botas y vendas
## en los antebrazos. Cada prenda se despega del cuerpo, se tensa (no se mete en los huecos, como
## la tela de verdad) y se corta con el borde doblado. La piel tapada se quita de la malla.
##
## Una pieza (geo) es {p: puntos, w: pesos por punto, uv, c: color de vértice, t: triángulos}.

## Grosor de la suela: lo que sube el cuerpo.
const SOLE := 0.018
## Cuánto se separa del cuerpo cada prenda, en metros.
const TUNIC_OUT := 0.010
const PANTS_OUT := 0.007
const WRAP_OUT := 0.005
const SKIRT_OUT := 0.016
const BELT_OUT := 0.010
const BELT_HALF := 0.024
const HEM := 0.007
## Escote: cuánto cae hacia delante y a qué altura va respecto a la base del cuello.
const NECK_SLOPE := 0.30
const NECK_UP := -0.012
## Corte de cada complexión: altura del cinturón (de la cadera a la base de las costillas), del faldón
## (de la cadera a la rodilla) y de la bota (del tobillo a la rodilla); lo que se tensa la túnica; hombro que
## tapa; pico del escote, en metros; vuelo del faldón (parte de su radio) y fondo de sus pliegues, en metros.
const CUTS := {
	"hombre": {"belt": 0.80, "skirt": 0.50, "boot": 0.64, "taut": 12, "strap": 0.36, "dip": 0.02, "flare": 0.05, "pleat": 0.0, "boot_out": 0.013},
	"mujer": {"belt": 1.22, "skirt": 0.50, "boot": 0.74, "taut": 5, "strap": 0.30, "dip": 0.065, "flare": 0.20, "pleat": 0.007, "boot_out": 0.009},
}
const PLEATS := 9

var data: RefCounted
var cut: Dictionary
var q: PackedVector3Array
var j: Dictionary
var waist_y := 0.0
var skirt_y := 0.0
var boot_y := 0.0
var _ears := {}
## Grosor del muslo izquierdo: cinco alturas, de la cadera a la rodilla, por THIGH_TURNS direcciones
## alrededor (0 = fuera, un cuarto = delante). ropa.gdshader saca de ahí la tela.
const THIGH_TURNS := 12
var thigh := PackedFloat32Array()
## Cadenas del faldón: por cada una, sus puntos de arriba, de en medio y de abajo.
var skirt_lines := []


func _init(source: RefCounted, points: PackedVector3Array, sex := "hombre") -> void:
	data = source
	cut = CUTS[sex]
	q = points
	j = data.bone_points(q)
	waist_y = lerpf(j["LeftUpLeg"].y, j["Spine1"].y, cut["belt"])
	skirt_y = lerpf(j["LeftUpLeg"].y, j["LeftLeg"].y, cut["skirt"])
	boot_y = lerpf(j["LeftFoot"].y, j["LeftLeg"].y, cut["boot"])


func build() -> Dictionary:
	var tights := _geo(data.faces["helper-tights"])
	var tunic := _relaxed(tights, TUNIC_OUT, cut["taut"])
	# La sisa, pegada al hombro (si no, la hombrera sale volando al bajar el brazo).
	var close := normals(tights["p"], tights["t"])
	for i in tunic["p"].size():
		var near := smoothstep(0.08, 0.34, _arm_weight(tights["w"][i]))
		tunic["p"][i] = tunic["p"][i].lerp(tights["p"][i] + close[i] * 0.004, near)
	var pants := _relaxed(tights, PANTS_OUT, 6)
	var boots := _relaxed(tights, cut["boot_out"], 6)
	var parts := {}
	parts["Cuerpo"] = _body()
	parts["Ojos"] = _geo(data.faces["helper-l-eye"] + data.faces["helper-r-eye"])
	# Solo las de arriba.
	parts["Boca"] = _mouth_inside()
	parts["Pestanas"] = _geo(data.faces["helper-l-eyelashes-2"] + data.faces["helper-r-eyelashes-2"])
	var torso := _clip(_clip(_clip(tunic, _sleeve), _neck), func(p, _w): return p.y - (waist_y - 0.012))
	var skirt := _skirt(tunic)
	_hang(skirt)
	parts["Tunica"] = _join(_hem(torso), _hem(skirt))
	# Acaba debajo del cinturón: más arriba, al subir la rodilla, lo atravesaría.
	parts["Pantalon"] = _clip(_clip(pants, func(p, _w): return waist_y - BELT_HALF - 0.03 - p.y), func(p, _w): return p.y - (boot_y - 0.04))
	parts["Botas"] = _hem(_soles(_clip(boots, func(p, _w): return boot_y - p.y)))
	parts["Vendas"] = _wraps(tights)
	parts["Cinturon"] = _belt(tunic, skirt)
	_measure_thigh(parts["Pantalon"])
	shade(parts)
	return parts


## Cuerpo base, sin la ropa de aventura: el cuerpo entero y el traje de baño (dos piezas la mujer, bóxer
## el hombre).
func build_base(sex: String) -> Dictionary:
	var parts := {}
	parts["Cuerpo"] = body_whole()
	_zones(parts["Cuerpo"])
	parts["Ojos"] = _geo(data.faces["helper-l-eye"] + data.faces["helper-r-eye"])
	parts["Boca"] = _mouth_inside()
	parts["Pestanas"] = _geo(data.faces["helper-l-eyelashes-2"] + data.faces["helper-r-eyelashes-2"])
	var tight := _split(_split(_relaxed(_geo(data.faces["helper-tights"]), 0.0025, 3)))
	_find_swim_marks()
	if sex == "mujer":
		_pad(tight)
	var low := _clip(tight, _swim_bottom if sex == "mujer" else _boxer)
	parts["Bano"] = _hem(low, 0.003)
	if sex == "mujer":
		parts["Bano"] = _join(parts["Bano"], _hem(_clip(tight, _swim_top), 0.003))
	return parts


## Lo más saliente del pecho izquierdo y lo más bajo del tronco, de donde salen los cortes del traje de baño.
var _bust := Vector3.ZERO
var _crotch := 0.0


## Copa acolchada: la tela se separa del pecho para taparlo del todo y quedar lisa.
func _pad(geo: Dictionary) -> void:
	var p: PackedVector3Array = geo["p"]
	var n := normals(p, geo["t"])
	for i in p.size():
		if p[i].z > 0.02:
			var far := Vector3(absf(p[i].x), p[i].y, p[i].z).distance_to(_bust)
			p[i] += n[i] * 0.006 * (1.0 - smoothstep(0.03, 0.075, far))
	geo["p"] = p


func _find_swim_marks() -> void:
	_crotch = INF
	for i in 13380:
		var v := q[i]
		if v.x > 0.04 and v.x < 0.14 and v.y > j["Spine2"].y and v.y < j["LeftArm"].y - 0.03 and v.z > _bust.z:
			_bust = v
		if absf(v.x) < 0.012 and v.y > j["LeftLeg"].y + 0.1:
			_crotch = minf(_crotch, v.y)


func _swim_bottom(p: Vector3, w: Dictionary) -> float:
	var ax := absf(p.x)
	var top: float = j["LeftUpLeg"].y + 0.050 - 0.012 * exp(-pow(ax / 0.06, 2.0)) * float(p.z > 0.0)
	# Ingle por delante; por detrás cubre más.
	var from := lerpf(0.090, 0.040, smoothstep(-0.06, 0.05, p.z))
	var leg := minf(_crotch - 0.03 + maxf(ax - from, 0.0) * 1.15, top - 0.040)
	return minf(minf(top - p.y, (p.y - leg) * 0.7), 0.3 - _arm_weight(w))


func _boxer(p: Vector3, w: Dictionary) -> float:
	var top: float = j["LeftUpLeg"].y + 0.075
	var leg: float = lerpf(j["LeftUpLeg"].y, j["LeftLeg"].y, 0.42)
	return minf(minf(top - p.y, p.y - leg), 0.3 - _arm_weight(w))


func _swim_top(p: Vector3, w: Dictionary) -> float:
	var ax := absf(p.x)
	var band := 0.013 - absf(p.y - (_bust.y - 0.070))
	var cup := Vector2((ax - _bust.x * 1.02) / 0.078, (p.y - _bust.y + 0.004) / 0.074)
	var cups := (1.0 - cup.length()) * 0.07 if p.z > 0.02 else -1.0
	# Tirantes: de lo alto de la copa al hombro y, por detrás, hasta la banda.
	var up := smoothstep(_bust.y + 0.03, j["LeftArm"].y + 0.03, p.y)
	var strap := 0.008 - absf(ax - lerpf(_bust.x * 1.05, 0.098, up)) if p.y > _bust.y - 0.07 else -1.0
	if p.z > 0.02 and p.y < _bust.y + 0.03:
		strap = -1.0
	return minf(maxf(maxf(band, cups), strap), (0.55 - _arm_weight(w)) * 0.1)


## El cuerpo entero (para asentar el pelo).
func body_whole() -> Dictionary:
	return _geo(data.faces["body"], true)


## Medidas que necesitan los shaders, en metros (con los pies en 0, sin la suela).
func measures() -> Dictionary:
	var eye := Vector3.ZERO
	var ids := {}
	for face in data.faces["helper-l-eye"]:
		for c in face:
			ids[c.x] = true
	for i in ids:
		eye += q[i]
	eye /= ids.size()
	return {"muslo": thigh, "cintura": waist_y - BELT_HALF, "ojo": eye, "boca": _mouth(eye), "cabeza": j["Head"], "cuello": j["Neck"],
			"codo": j["LeftForeArm"], "muneca": j["LeftHand"], "hombro": j["LeftArm"], "alto": _top()}


## Donde se juntan los labios.
func _mouth(eye: Vector3) -> Vector3:
	var low: Vector3 = data.joint(q, "oris01")
	return Vector3(0, lerpf(eye.y, low.y, 0.81), low.z)


func _top() -> float:
	var y := 0.0
	for i in 13380:
		y = maxf(y, q[i].y)
	return y


# --- Campos: positivo dentro de la prenda, 0 en el corte ---------------------------

static func _arm_weight(w: Dictionary) -> float:
	var sum := 0.0
	for bone: String in w:
		if bone.contains("Arm") or bone.contains("Hand"):
			sum += w[bone]
	return sum


func _sleeve(_p: Vector3, w: Dictionary) -> float:
	return (cut["strap"] - _arm_weight(w)) * 0.1


## Escote redondo: un plano que baja hacia delante.
func _neck(p: Vector3, _w: Dictionary) -> float:
	# Poca caída: con más, por detrás sube recto hasta la nuca y parece una joroba.
	var n := Vector3(0.0, 1.0, NECK_SLOPE).normalized()
	var ahead := smoothstep(0.01, 0.06, p.z - j["Neck"].z)
	return n.dot(j["Neck"] + Vector3(0, NECK_UP, 0.045) - p) - cut["dip"] * ahead * maxf(1.0 - absf(p.x) / 0.085, 0.0)


# --- Piezas ------------------------------------------------------------------------

## El cuerpo sin la piel que tapa la ropa (se deja un margen por debajo de cada borde).
func _body() -> Dictionary:
	var hidden := {}
	for i in 13380:
		var p := q[i]
		var w: Dictionary = data.weights[i]
		var torso := _sleeve(p, w) > 0.014 and _neck(p, w) > 0.022
		var forearm := _along(p, w)
		hidden[i] = torso and p.y < j["Neck"].y or (forearm > 0.24 and forearm < 0.90)
		if _arm_weight(w) < 0.3 and p.y < waist_y:
			hidden[i] = true
	var kept: Array = data.faces["body"].filter(func(face): return not face.all(func(c): return hidden[c.x]))
	var geo := _geo(kept, true)
	_zones(geo)
	return geo


## Zonas de la piel en el color de vértice: r = rosado, g = brillo, b = oreja, que no
## se tiñe con el pelo.
func _zones(geo: Dictionary) -> void:
	var m := measures()
	var eye: Vector3 = m["ojo"]
	var mouth: Vector3 = m["boca"]
	var tip := Vector3(0, 0, -1)
	for v in geo["p"]:
		if absf(v.x) < 0.01 and v.y < eye.y and v.y > mouth.y and v.z > tip.z:
			tip = v
	for i in geo["p"].size():
		var v: Vector3 = geo["p"][i]
		var a := Vector3(absf(v.x), v.y, v.z)
		var pink := 0.75 * exp(-pow(v.distance_to(tip) / 0.020, 2.0))
		pink = maxf(pink, 0.40 * exp(-pow(a.distance_to(Vector3(0.045, eye.y - 0.036, eye.z - 0.015)) / 0.024, 2.0)))
		var oil := 0.85 * exp(-pow(v.distance_to(tip) / 0.022, 2.0))
		oil = maxf(oil, 0.6 * exp(-pow(v.distance_to(Vector3(0, eye.y + 0.050, eye.z)) / 0.040, 2.0)))
		oil = maxf(oil, 0.55 * exp(-pow(v.distance_to(mouth) / 0.020, 2.0)))
		var ear := _ear(geo["src"][i])
		var w: Dictionary = geo["w"][i]
		var fingers := 0.0
		for bone: String in w:
			if bone.contains("Hand") and not bone.ends_with("Hand") and not bone.contains("Palm"):
				fingers += w[bone]
		pink = maxf(pink, fingers * 0.45)
		geo["c"][i] = Color(pink, oil, ear, 1.0)


## Cuánto es oreja ese vértice: lo que sobresale de los lados de la cabeza alrededor de su punto más
## ancho.
func _ear(vertex: int) -> float:
	if _ears.is_empty():
		_ears[-1] = 0.0
		var m := measures()
		var tip := Vector3.ZERO
		for i in 13380:
			if q[i].y > m["boca"].y and q[i].y < m["ojo"].y + 0.03 and q[i].x > tip.x and q[i].z < m["ojo"].z - 0.05:
				tip = q[i]
		for i in 13380:
			var v := Vector3(absf(q[i].x), q[i].y, q[i].z)
			if v.y < tip.y - 0.055 or v.y > tip.y + 0.028 or absf(v.z - tip.z) > 0.030 or v.x < 0.03:
				continue
			# Ancho de la cabeza por delante y por detrás de la oreja, a esa altura.
			var side := 0.0
			for k in 13380:
				var far := absf(q[k].z - tip.z)
				if absf(q[k].y - v.y) < 0.010 and far > 0.030 and far < 0.042:
					side = maxf(side, absf(q[k].x))
			_ears[i] = smoothstep(side + 0.004, side + 0.007, v.x)
	return _ears.get(vertex, 0.0)


## Sombra de los pliegues (oclusión): cuánto cielo ve cada punto entre todas las piezas, en el
## alfa del color de vértice.
static func shade(parts: Dictionary) -> void:
	var soup := PackedVector3Array()
	for part in parts:
		if part != "Pestanas" and part != "Cinturon":
			for i in parts[part]["t"]:
				soup.append(parts[part]["p"][i] * 100.0)
	var all := TriangleMesh.new()
	all.create_from_faces(soup)
	const RAYS := 28
	for part in parts:
		var geo: Dictionary = parts[part]
		var n := normals(geo["p"], geo["t"], geo.get("seams", false))
		for i in geo["p"].size():
			var open := 0.0
			var total := 0.0
			var from: Vector3 = geo["p"][i] + n[i] * 0.003
			for k in RAYS:
				var y := 1.0 - (k + 0.5) / RAYS * 2.0
				var turn := k * 2.399963
				var d := Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y))
				var face := d.dot(n[i])
				if face < 0.08:
					continue
				total += face
				if all.intersect_segment(from * 100.0, (from + d * 0.22) * 100.0).is_empty():
					open += face
			geo["c"][i].a = open / maxf(total, 1e-5)


## Por dónde va del codo (0) a la muñeca (1); -1 si no es del antebrazo.
func _along(p: Vector3, w: Dictionary) -> float:
	for side in ["Left", "Right"]:
		var near: float = float(w.get(side + "ForeArm", 0.0)) + float(w.get(side + "Hand", 0.0))
		if near > 0.08:
			var a: Vector3 = j[side + "ForeArm"]
			var b: Vector3 = j[side + "Hand"]
			return (p - a).dot(b - a) / (b - a).length_squared()
	return -1.0


func _wraps(tights: Dictionary) -> Dictionary:
	var geo := _relaxed(tights, WRAP_OUT, 1)
	geo = _filter(geo, func(i): return _along(geo["p"][i], geo["w"][i]) > -0.5)
	geo = _clip(geo, func(p, w): return (_along(p, w) - 0.17) * 0.25)
	return _hem(_clip(geo, func(p, w): return (0.96 - _along(p, w)) * 0.25), 0.003)


## Dientes y lengua (color de vértice r = lengua).
func _mouth_inside() -> Dictionary:
	var geo := _geo(data.faces["helper-upper-teeth"] + data.faces["helper-lower-teeth"] + data.faces["helper-tongue"])
	var tongue := {}
	for face in data.faces["helper-tongue"]:
		for c in face:
			tongue[c.x] = true
	for i in geo["src"].size():
		geo["w"][i] = {"Head": 1.0}
		geo["c"][i] = Color(1.0 if tongue.has(geo["src"][i]) else 0.0, 0, 0, 1)
	return geo


## La bota: el pie se alisa (sin dedos) y lo de abajo se baja hasta la suela, plana.
func _soles(geo: Dictionary) -> Dictionary:
	var ankle: float = j["LeftFoot"].y
	for turn in 8:
		var soft := _smooth(geo["p"], geo["t"], 1)
		for i in soft.size():
			if geo["p"][i].y < ankle:
				geo["p"][i] = soft[i]
	for i in geo["p"].size():
		var v: Vector3 = geo["p"][i]
		if v.y < 0.05:
			v.y = lerpf(-SOLE, v.y, smoothstep(0.012, 0.05, v.y))
			# La puntera y el talón, algo más llenos.
			var mid := Vector3(signf(v.x) * absf(j["LeftToeBase"].x), v.y, lerpf(j["LeftFoot"].z, j["LeftToeBase"].z, 0.6))
			v += (v - mid) * Vector3(0.07, 0, 0.07)
		geo["p"][i] = v
		geo["c"][i] = Color(1.0 - smoothstep(-0.012, -0.006, v.y), 0, 0, 1)
	return geo


## Faldón: de la cintura a medio muslo, siempre por fuera de la cadera y de los muslos.
func _skirt(tunic: Dictionary) -> Dictionary:
	var geo := _geo(data.faces["helper-skirt"])
	var p: PackedVector3Array = geo["p"]
	var axis := Vector2(j["Hips"].x, 0.0)
	# De la cintura (que puede ir más alta que la de MakeHuman) al borde.
	var high := 0.0
	for v in p:
		high = maxf(high, v.y)
	for i in p.size():
		if p[i].y > skirt_y:
			p[i].y = remap(p[i].y, skirt_y, high, skirt_y, maxf(high, waist_y + 0.016))
	var reach := {}
	for i in tunic["p"].size():
		var v: Vector3 = tunic["p"][i]
		if v.y > waist_y + 0.06 or _arm_weight(tunic["w"][i]) > 0.02:
			continue
		var flat := Vector2(v.x, v.z) - axis
		var key := Vector2i(int(v.y / STEP), posmod(int(round(flat.angle() / TAU * BINS)), BINS))
		reach[key] = maxf(reach.get(key, 0.0), flat.length())
	for turn in 2:
		if turn == 1:
			p = _smooth(p, geo["t"], 5)
		for i in p.size():
			p[i] = _outside(p[i], axis, reach, SKIRT_OUT - TUNIC_OUT if turn == 0 else 0.004)
	p = _smooth(p, geo["t"], 1)
	var tall := waist_y - skirt_y
	for i in p.size():
		var flat := Vector2(p[i].x, p[i].z) - axis
		# Arriba, ceñido; hacia abajo, con vuelo y pliegues.
		var snug := _need(p[i], axis, reach) + 0.004
		var down := clampf((waist_y - p[i].y) / tall, 0.0, 1.3)
		var far := lerpf(minf(snug, flat.length()), flat.length(), smoothstep(0.0, 0.35, down))
		far *= 1.0 + cut["flare"] * smoothstep(0.1, 1.2, down)
		far += cut["pleat"] * cos(flat.angle() * PLEATS + 0.4) * smoothstep(0.15, 1.0, down)
		flat = flat.normalized() * far + axis
		p[i] = Vector3(flat.x, p[i].y, flat.y)
	geo["p"] = p
	geo = _clip(geo, func(v, _w): return v.y - skirt_y)
	return _clip(geo, func(v, _w): return waist_y + 0.012 - v.y)


func _measure_thigh(pants: Dictionary) -> void:
	thigh.resize(5 * THIGH_TURNS)
	var a: Vector3 = j["LeftUpLeg"]
	var b: Vector3 = j["LeftLeg"]
	var axis := (b - a).normalized()
	var front := axis.cross(Vector3.RIGHT).normalized()
	var side := front.cross(axis)
	for i in pants["t"].size():
		# También el medio de cada arista, que la malla tiene los triángulos grandes.
		var one: int = pants["t"][i]
		var two: int = pants["t"][i - 2 if i % 3 == 2 else i + 1]
		for v: Vector3 in [pants["p"][one], (pants["p"][one] + pants["p"][two]) * 0.5]:
			var s := (v - a).dot(axis) / a.distance_to(b)
			# Solo lo que se mueve con el muslo: la barriga no.
			if s > 1.1 or pants["w"][one].get("LeftUpLeg", 0.0) + pants["w"][one].get("LeftLeg", 0.0) < 0.6:
				continue
			var r := v - a - axis * (v - a).dot(axis)
			var turn := posmod(roundi(atan2(r.dot(front), r.dot(side)) / TAU * THIGH_TURNS), THIGH_TURNS)
			var k := clampi(roundi(s * 4.0), 0, 4) * THIGH_TURNS + turn
			thigh[k] = maxf(thigh[k], r.length())
	for k in range(4 * THIGH_TURNS - 1, -1, -1):
		if thigh[k] == 0.0:
			thigh[k] = thigh[k + THIGH_TURNS]


## Pasa el faldón a sus cadenas (HeroSprings): arriba va con la cintura y, cuanto más abajo, más con
## las dos cadenas que tiene al lado. Algo le queda de los muslos, para que nunca los atraviese.
const HANG_CHAINS := 8
const HANG := 0.50


func _hang(geo: Dictionary) -> void:
	var tall := waist_y - skirt_y
	var center := Vector2(j["Hips"].x, 0.0)
	for i in geo["p"].size():
		center.y += geo["p"][i].z / geo["p"].size()
	for c in HANG_CHAINS:
		var dir := Vector2.from_angle(c * TAU / HANG_CHAINS)
		var line := PackedVector3Array()
		for y in [waist_y - tall * 0.08, waist_y - tall * 0.52, skirt_y]:
			var far := 0.0
			var total := 0.0
			for v: Vector3 in geo["p"]:
				var flat := Vector2(v.x, v.z) - center
				var w := exp(-pow((v.y - y) / 0.02, 2.0) - pow(flat.angle_to(dir) / 0.25, 2.0))
				far += flat.length() * w
				total += w
			dir = dir.normalized() * far / maxf(total, 1e-9)
			line.append(Vector3(center.x + dir.x, y, center.y + dir.y))
		skirt_lines.append(line)
	for i in geo["p"].size():
		var v: Vector3 = geo["p"][i]
		var down := (waist_y - v.y) / tall
		var part := smoothstep(0.08, 0.45, down) * HANG
		if part <= 0.0:
			continue
		var turn := fposmod((Vector2(v.x, v.z) - center).angle() / TAU * HANG_CHAINS, HANG_CHAINS)
		var w := {}
		for bone in geo["w"][i]:
			w[bone] = geo["w"][i][bone] * (1.0 - part)
		var low := smoothstep(0.42, 0.75, down)
		for side in 2:
			var c := (int(turn) + side) % HANG_CHAINS
			var near := absf(1.0 - side - fposmod(turn, 1.0))
			w["Falda%d_1" % c] = part * near * (1.0 - low)
			w["Falda%d_2" % c] = part * near * low
		geo["w"][i] = w


const BINS := 48
const STEP := 0.02


## Saca el punto del faldón hasta lo más ancho del cuerpo que tiene alrededor y encima (la tela
## cae desde ahí).
static func _outside(v: Vector3, axis: Vector2, reach: Dictionary, gap: float) -> Vector3:
	var flat := Vector2(v.x, v.z) - axis
	flat = flat.normalized() * maxf(flat.length(), _need(v, axis, reach) + gap) + axis
	return Vector3(flat.x, v.y, flat.y)


static func _need(v: Vector3, axis: Vector2, reach: Dictionary) -> float:
	var a := int(round((Vector2(v.x, v.z) - axis).angle() / TAU * BINS))
	var need := 0.0
	for up in range(-1, 9):
		for around in range(-1, 2):
			need = maxf(need, reach.get(Vector2i(int(v.y / STEP) + up, posmod(a + around, BINS)), 0.0))
	return need


## Cinturón: una banda ceñida a la túnica y al faldón, con la hebilla delante. Arriba y abajo
## tiene distinto radio, como la cintura.
func _belt(tunic: Dictionary, skirt: Dictionary) -> Dictionary:
	const N := 72
	var trunk := _filter(tunic, func(i): return _arm_weight(tunic["w"][i]) < 0.02)
	var soup := PackedVector3Array()
	for geo in [trunk, skirt]:
		for i in geo["t"]:
			soup.append(geo["p"][i])
	var solid := TriangleMesh.new()
	solid.create_from_faces(soup)
	var rows := []
	for y in [waist_y + BELT_HALF, waist_y - BELT_HALF]:
		var radius := PackedFloat32Array()
		for k in N:
			var dir := Vector3(cos(float(k) / N * TAU), 0, sin(float(k) / N * TAU))
			var far := 0.0
			for d in [-0.014, -0.007, 0.0, 0.007, 0.014]:
				var center := Vector3(0, y + d, 0)
				var hit := solid.intersect_segment(center + dir * 0.4, center)
				if not hit.is_empty():
					far = maxf(far, center.distance_to(hit["position"]))
			radius.append(far)
		for turn in 3:
			var next := radius.duplicate()
			for k in N:
				next[k] = maxf(radius[k], radius[k] * 0.5 + (radius[posmod(k - 1, N)] + radius[(k + 1) % N]) * 0.25)
			radius = next
		rows.append(radius)
	var weights := []
	for k in N:
		var at := Vector3(cos(float(k) / N * TAU) * rows[0][k], waist_y, sin(float(k) / N * TAU) * rows[0][k])
		var best := INF
		var w := {}
		for i in trunk["p"].size():
			var d := at.distance_squared_to(trunk["p"][i])
			if d < best:
				best = d
				w = trunk["w"][i]
		weights.append(w)
	var geo := _empty()
	# Perfil de la banda: por dentro arriba, por fuera arriba, por fuera abajo, por dentro abajo.
	var profile := [Vector2(-0.004, BELT_HALF), Vector2(BELT_OUT, BELT_HALF), Vector2(BELT_OUT, BELT_HALF),
			Vector2(BELT_OUT, -BELT_HALF), Vector2(BELT_OUT, -BELT_HALF), Vector2(-0.004, -BELT_HALF)]
	for k in N:
		var dir := Vector2.from_angle(float(k) / N * TAU)
		for m in profile:
			var flat: Vector2 = dir * ((rows[0][k] if m.y > 0.0 else rows[1][k]) + m.x)
			_add(geo, Vector3(flat.x, waist_y + m.y, flat.y), weights[k], Color(0, 0, 0, 1))
	for k in N:
		for m in [0, 2, 4]:
			var a: int = k * 6 + m
			var b: int = ((k + 1) % N) * 6 + m
			geo["t"].append_array([a, a + 1, b, a + 1, b + 1, b])
	# Hebilla: un marco de metal (color de vértice g = metal).
	var front: float = maxf(rows[0][N / 4], rows[1][N / 4]) + BELT_OUT
	for bar in [[Vector3(0, 0.026, 0), Vector3(0.036, 0.006, 0.005)], [Vector3(0, -0.026, 0), Vector3(0.036, 0.006, 0.005)],
			[Vector3(-0.030, 0, 0), Vector3(0.006, 0.026, 0.005)], [Vector3(0.030, 0, 0), Vector3(0.006, 0.026, 0.005)],
			[Vector3(0.006, 0, 0.002), Vector3(0.028, 0.003, 0.004)]]:
		_box(geo, Vector3(0, waist_y, front + 0.002) + bar[0], bar[1], weights[N / 4])
	return geo


func _box(geo: Dictionary, c: Vector3, half: Vector3, w: Dictionary) -> void:
	for axis in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := n.cross(u)
			var first: int = geo["p"].size()
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_add(geo, c + (n + u * k.x + v * k.y) * half, w, Color(0, 1, 0, 1))
			geo["t"].append_array([first, first + 2, first + 1, first, first + 3, first + 2])


## Parte cada triángulo en cuatro, con los puntos nuevos sobre la curva que marcan las normales.
static func _split(geo: Dictionary) -> Dictionary:
	var out := {"p": geo["p"].duplicate(), "w": geo["w"].duplicate(), "uv": geo["uv"].duplicate(), "c": geo["c"].duplicate(), "t": PackedInt32Array()}
	var n := normals(geo["p"], geo["t"])
	var mids := {}
	for t in range(0, geo["t"].size(), 3):
		var m := []
		for k in 3:
			var a: int = geo["t"][t + k]
			var b: int = geo["t"][t + (k + 1) % 3]
			var key := Vector2i(mini(a, b), maxi(a, b))
			if not mids.has(key):
				var ab: Vector3 = geo["p"][b] - geo["p"][a]
				var bow := (n[a] * -ab.dot(n[a]) + n[b] * ab.dot(n[b])) * -0.125
				var w := {}
				for i in [a, b]:
					for bone in geo["w"][i]:
						w[bone] = w.get(bone, 0.0) + geo["w"][i][bone] * 0.5
				mids[key] = _add(out, (geo["p"][a] + geo["p"][b]) * 0.5 + bow, w, geo["c"][a].lerp(geo["c"][b], 0.5), geo["uv"][a].lerp(geo["uv"][b], 0.5))
			m.append(mids[key])
		var i: int = geo["t"][t]
		var j_: int = geo["t"][t + 1]
		var k_: int = geo["t"][t + 2]
		out["t"].append_array([i, m[0], m[2], m[0], j_, m[1], m[2], m[1], k_, m[0], m[1], m[2]])
	return out


# --- Herramientas de malla -----------------------------------------------------------

static func _empty() -> Dictionary:
	return {"p": PackedVector3Array(), "w": [], "uv": PackedVector2Array(), "c": PackedColorArray(), "t": PackedInt32Array()}


static func _add(geo: Dictionary, p: Vector3, w: Dictionary, c := Color(0, 0, 0, 1), uv := Vector2.ZERO) -> int:
	geo["p"].append(p)
	geo["w"].append(w)
	geo["c"].append(c)
	geo["uv"].append(uv)
	return geo["p"].size() - 1


## Pieza con las caras dadas de la malla de MakeHuman, un punto por vértice; con `seams` (el
## cuerpo, que lleva textura), uno más por cada costura de las UV.
func _geo(faces: Array, seams := false) -> Dictionary:
	var geo := _empty()
	geo["seams"] = seams
	# De qué vértice de MakeHuman sale cada punto (para las formas de la cara).
	var src := PackedInt32Array()
	var index := {}
	for face in faces:
		var ids := []
		for c: Vector2i in face:
			var key := c if seams else Vector2i(c.x, 0)
			if not index.has(key):
				index[key] = _add(geo, q[c.x], data.weights[c.x], Color(0, 0, 0, 1), data.uvs[c.y])
				src.append(c.x)
			ids.append(index[key])
		for t in range(1, ids.size() - 1):
			geo["t"].append_array([ids[0], ids[t + 1], ids[t]])
	geo["src"] = src
	return geo


## Normales suaves; con `weld`, también a los dos lados de una costura (puntos en el mismo sitio).
static func normals(p: PackedVector3Array, tris: PackedInt32Array, weld := false) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(p.size())
	for t in range(0, tris.size(), 3):
		var c := (p[tris[t + 2]] - p[tris[t]]).cross(p[tris[t + 1]] - p[tris[t]])
		for k in 3:
			n[tris[t + k]] += c
	if weld:
		var sum := {}
		for i in n.size():
			sum[p[i]] = (sum.get(p[i], Vector3.ZERO) as Vector3) + n[i]
		for i in n.size():
			n[i] = sum[p[i]]
	for i in n.size():
		n[i] = n[i].normalized()
	return n


static func _neighbours(count: int, tris: PackedInt32Array) -> Array:
	var out := []
	for i in count:
		out.append({})
	for t in range(0, tris.size(), 3):
		for k in 3:
			out[tris[t + k]][tris[t + (k + 1) % 3]] = true
			out[tris[t + (k + 1) % 3]][tris[t + k]] = true
	return out


static func _smooth(p: PackedVector3Array, tris: PackedInt32Array, turns: int) -> PackedVector3Array:
	var near := _neighbours(p.size(), tris)
	for turn in turns:
		var next := p.duplicate()
		for i in p.size():
			if near[i].is_empty():
				continue
			var sum := Vector3.ZERO
			for k in near[i]:
				sum += p[k]
			next[i] = p[i].lerp(sum / near[i].size(), 0.5)
		p = next
	return p


## Copia separada `out` del cuerpo y tensada: se alisa sin acercarse nunca a menos de `out`, así
## que tapa los huecos en vez de meterse en ellos.
static func _relaxed(geo: Dictionary, out: float, turns: int) -> Dictionary:
	var p0: PackedVector3Array = geo["p"]
	var n := normals(p0, geo["t"])
	var p := p0.duplicate()
	for i in p.size():
		p[i] += n[i] * out
	for turn in turns:
		p = _smooth(p, geo["t"], 1)
		for i in p.size():
			var gap := (p[i] - p0[i]).dot(n[i])
			if gap < out:
				p[i] += n[i] * (out - gap)
	var copy := geo.duplicate()
	copy["p"] = p
	copy["c"] = geo["c"].duplicate()
	return copy


static func _filter(geo: Dictionary, keep: Callable) -> Dictionary:
	var out := _empty()
	var index := {}
	for t in range(0, geo["t"].size(), 3):
		var ids := [geo["t"][t], geo["t"][t + 1], geo["t"][t + 2]]
		if not ids.all(keep):
			continue
		for i in ids:
			if not index.has(i):
				index[i] = _add(out, geo["p"][i], geo["w"][i], geo["c"][i], geo["uv"][i])
			out["t"].append(index[i])
	return out


## Corta la pieza por donde el campo (punto, pesos) vale 0 y se queda con lo positivo.
static func _clip(geo: Dictionary, field: Callable) -> Dictionary:
	var f := PackedFloat32Array()
	for i in geo["p"].size():
		f.append(field.call(geo["p"][i], geo["w"][i]))
	var out := _empty()
	var index := {}
	var cuts := {}
	for t in range(0, geo["t"].size(), 3):
		var poly := []
		for k in 3:
			var a: int = geo["t"][t + k]
			var b: int = geo["t"][t + (k + 1) % 3]
			if f[a] >= 0.0:
				if not index.has(a):
					index[a] = _add(out, geo["p"][a], geo["w"][a], geo["c"][a], geo["uv"][a])
				poly.append(index[a])
			if (f[a] >= 0.0) != (f[b] >= 0.0):
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not cuts.has(key):
					var u := f[key.x] / (f[key.x] - f[key.y])
					var w := {}
					for bone in geo["w"][key.x]:
						w[bone] = geo["w"][key.x][bone] * (1.0 - u)
					for bone in geo["w"][key.y]:
						w[bone] = float(w.get(bone, 0.0)) + geo["w"][key.y][bone] * u
					cuts[key] = _add(out, geo["p"][key.x].lerp(geo["p"][key.y], u), w,
							geo["c"][key.x].lerp(geo["c"][key.y], u), geo["uv"][key.x].lerp(geo["uv"][key.y], u))
				poly.append(cuts[key])
		for k in range(1, poly.size() - 1):
			out["t"].append_array([poly[0], poly[k], poly[k + 1]])
	return out


## Dobla hacia dentro los bordes de la pieza, para que la tela tenga grosor (color b = borde).
static func _hem(geo: Dictionary, depth := HEM) -> Dictionary:
	var n := normals(geo["p"], geo["t"])
	var count := {}
	for t in range(0, geo["t"].size(), 3):
		for k in 3:
			var a: int = geo["t"][t + k]
			var b: int = geo["t"][t + (k + 1) % 3]
			var key := Vector2i(mini(a, b), maxi(a, b))
			count[key] = [a, b] if not count.has(key) else []
	var rim := {}
	for key in count:
		if count[key].is_empty():
			continue
		var ids := []
		for i in count[key]:
			if not rim.has(i):
				var outer := _add(geo, geo["p"][i], geo["w"][i], Color(geo["c"][i].r, 0, 1, 1))
				var inner := _add(geo, geo["p"][i] - n[i] * depth, geo["w"][i], Color(geo["c"][i].r, 0, 1, 1))
				rim[i] = [outer, inner]
			ids.append(rim[i])
		geo["t"].append_array([ids[1][0], ids[0][0], ids[0][1], ids[1][0], ids[0][1], ids[1][1]])
	return geo


static func _join(a: Dictionary, b: Dictionary) -> Dictionary:
	var first: int = a["p"].size()
	a["p"].append_array(b["p"])
	a["w"].append_array(b["w"])
	a["uv"].append_array(b["uv"])
	a["c"].append_array(b["c"])
	for i in b["t"]:
		a["t"].append(first + i)
	return a
