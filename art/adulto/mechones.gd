extends RefCounted
## Peinados y barbas de mechones planos («hair cards») para los adultos: tiras con una textura de
## hebras (atlas) que nacen de la piel y crecen paso a paso, con su dirección y su peso, apoyándose en
## la cabeza, los hombros y la ropa.
##
## Cada vértice lleva en el color: r luz (oscuro por dentro y en la raíz), g tono del mechón,
## b fase de la brisa y a cuánto se mueve. La tangente va a lo largo del mechón, de raíz a punta.
## El pelo va con el esqueleto: arriba sigue a la cabeza y, de los hombros para abajo, al pecho; si no,
## al inclinarse para correr se metería en la espalda.

const Ropa := preload("res://art/adulto/ropa.gd")
const ATLAS_SIZE := 1024
## Columnas del atlas: tupidas, sueltas, de pocos pelos y de rizos.
const COLUMNS := 8
const DENSE := [0, 1, 2]
const CURLS := [3]
const MEDIUM := [4, 5]
const LOOSE := [6, 7]
const CELL := 0.03
const STEP := 0.008
## Raya de las melenas, a un lado.
const PART := 0.016

## Capas de cada peinado, de dentro a fuera (en ese orden se dibujan). count: candidatos a raíz en la
## esfera entera (nace algo más de la mitad); up: lo que se separa de la piel; width: ancho; segs:
## tramos; tex: columnas; light: luz.
const LONG := [
	{"count": 150, "up": 0.003, "width": 0.036, "segs": 6, "tex": DENSE, "light": 0.74},
	{"count": 180, "up": 0.006, "width": 0.030, "segs": 8, "tex": DENSE, "light": 0.90, "part": 24},
	{"count": 140, "up": 0.009, "width": 0.024, "segs": 8, "tex": MEDIUM, "light": 1.0, "part": 24},
	{"count": 60, "up": 0.012, "width": 0.018, "segs": 8, "tex": LOOSE, "light": 1.0},
]
const BOB := [
	{"count": 170, "up": 0.004, "width": 0.034, "segs": 5, "tex": DENSE, "light": 0.74},
	{"count": 210, "up": 0.009, "width": 0.028, "segs": 6, "tex": DENSE, "light": 0.90, "part": 24},
	{"count": 150, "up": 0.013, "width": 0.022, "segs": 6, "tex": MEDIUM, "light": 1.0, "part": 24},
	{"count": 60, "up": 0.016, "width": 0.016, "segs": 6, "tex": LOOSE, "light": 1.0},
]
const COMBED := [
	{"count": 170, "up": 0.002, "width": 0.030, "segs": 5, "tex": DENSE, "light": 0.74},
	{"count": 200, "up": 0.004, "width": 0.024, "segs": 5, "tex": DENSE, "light": 0.92, "part": 22},
	{"count": 130, "up": 0.006, "width": 0.018, "segs": 5, "tex": MEDIUM, "light": 1.0, "part": 22},
]
const SHORT := [
	{"count": 260, "up": 0.002, "width": 0.026, "segs": 3, "tex": DENSE, "light": 0.70},
	{"count": 330, "up": 0.005, "width": 0.022, "segs": 4, "tex": DENSE, "light": 0.90},
	{"count": 220, "up": 0.008, "width": 0.018, "segs": 5, "tex": MEDIUM, "light": 1.0},
	{"count": 90, "up": 0.011, "width": 0.014, "segs": 5, "tex": LOOSE, "light": 1.0},
]
const CROP := [
	{"count": 380, "up": 0.002, "width": 0.020, "segs": 2, "tex": DENSE, "light": 0.72},
	{"count": 460, "up": 0.004, "width": 0.017, "segs": 3, "tex": DENSE, "light": 0.90},
	{"count": 340, "up": 0.007, "width": 0.014, "segs": 3, "tex": MEDIUM, "light": 1.0},
]
const BUZZ := [
	{"count": 1000, "up": 0.0012, "width": 0.018, "segs": 1, "tex": DENSE, "light": 0.80},
	{"count": 1200, "up": 0.0020, "width": 0.015, "segs": 1, "tex": MEDIUM, "light": 0.95},
]
## kind: cómo crece. drop: hasta dónde baja, respecto a los hombros (con bob, respecto a los ojos); wave y turns, la onda; ties: hacia
## dónde se recoge (desde el centro de la cabeza); shoulders: cae sobre los hombros, así que cada
## constitución necesita el suyo.
const STYLES := {
	"largo": {"kind": "long", "layers": LONG, "drop": -0.085, "wave": 0.0065, "turns": 9.0, "shoulders": true},
	"ondas": {"kind": "long", "layers": LONG, "drop": -0.045, "wave": 0.0125, "turns": 7.0, "shoulders": true},
	"flequillo": {"kind": "long", "layers": LONG, "drop": -0.075, "wave": 0.002, "turns": 5.0, "fringe": true, "shoulders": true},
	"melena": {"kind": "long", "layers": BOB, "drop": -0.138, "wave": 0.003, "turns": 6.0, "bob": true},
	"coleta": {"kind": "comb", "layers": COMBED, "ties": [Vector3(0, 0.45, -1)], "end": "tail", "length": 0.34, "shoulders": true},
	"coletas": {"kind": "comb", "layers": COMBED, "ties": [Vector3(0.85, -0.25, -0.75), Vector3(-0.85, -0.25, -0.75)],
			"end": "tail", "length": 0.27, "shoulders": true},
	"trenza": {"kind": "comb", "layers": COMBED, "ties": [Vector3(0, -0.30, -1)], "end": "braid", "length": 0.34, "shoulders": true},
	"mono": {"kind": "comb", "layers": COMBED, "ties": [Vector3(0, 0.80, -1)], "end": "bun", "ball": 0.036},
	"monos": {"kind": "comb", "layers": COMBED, "ties": [Vector3(0.75, 0.95, -0.30), Vector3(-0.75, 0.95, -0.30)], "end": "bun", "ball": 0.030},
	"ondulado": {"kind": "wavy", "layers": SHORT},
	"corto": {"kind": "crop", "layers": CROP},
	"rapado": {"kind": "buzz", "layers": BUZZ},
	"cresta": {"kind": "buzz", "layers": BUZZ, "crest": true},
	"afro": {"kind": "afro", "layers": []},
}
## Barbas: largo del pelo en el bigote, la barbilla y las mejillas (0, no hay), en metros; cards:
## mechones; width y segs, los de cada uno.
const BEARDS := {
	"bigote": {"lip": 0.017, "chin": 0.0, "cheek": 0.0, "cards": 240, "width": 0.009, "segs": 2},
	"perilla": {"lip": 0.014, "chin": 0.026, "cheek": 0.0, "cards": 330, "width": 0.011, "segs": 2},
	"corta": {"lip": 0.010, "chin": 0.013, "cheek": 0.012, "cards": 1700, "width": 0.012, "segs": 1},
	"completa": {"lip": 0.014, "chin": 0.032, "cheek": 0.022, "cards": 900, "width": 0.014, "segs": 2},
	"larga": {"lip": 0.017, "chin": 0.115, "cheek": 0.034, "cards": 800, "width": 0.016, "segs": 3},
	"mago": {"lip": 0.042, "chin": 0.24, "cheek": 0.050, "cards": 760, "width": 0.018, "segs": 4},
}

var _eye: Vector3
var _mouth: Vector3
var _shoulder: Vector3
var _center: Vector3
var _ear_z := 0.0
var _skull: TriangleMesh
var _face: TriangleMesh
var _body: Dictionary
var _normals: PackedVector3Array
var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _cells := {}
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()


## ropa: el cuerpo ya construido (Ropa); parts: sus piezas, de las que se usa la túnica.
func _init(ropa: RefCounted, parts: Dictionary) -> void:
	var m: Dictionary = ropa.measures()
	_eye = m["ojo"]
	_mouth = m["boca"]
	_shoulder = m["hombro"]
	_body = ropa.body_whole()
	var p: PackedVector3Array = _body["p"]
	var tris: PackedInt32Array = _body["t"]
	_normals = Ropa.normals(p, tris, true)
	var ears := {}
	for i in p.size():
		if ropa._ear(_body["src"][i]) > 0.15:
			ears[i] = true
			_ear_z += p[i].z
		elif p[i].y > _shoulder.y - 0.35 and not _in_mouth(p[i]):
			_add(p[i], _normals[i])
	_ear_z /= ears.size()
	var cloth_p: PackedVector3Array = parts["Tunica"]["p"]
	var cloth_n := Ropa.normals(cloth_p, parts["Tunica"]["t"], true)
	for i in cloth_p.size():
		if cloth_p[i].y > _shoulder.y - 0.35:
			_add(cloth_p[i], cloth_n[i])
	# Cien veces más grande: con triángulos muy pequeños intersect_segment falla.
	var soup := PackedVector3Array()
	var whole := PackedVector3Array()
	var back := INF
	var front := -INF
	for t in range(0, tris.size(), 3):
		var ids := [tris[t], tris[t + 1], tris[t + 2]]
		if ids.any(func(i): return p[i].y < _eye.y - 0.20):
			continue
		var skull := not ids.any(func(i): return ears.has(i) or p[i].y < _eye.y - 0.12)
		for i in ids:
			var v := p[i]
			whole.append(v * 100.0)
			if not skull:
				continue
			soup.append(v * 100.0)
			if absf(v.y - _eye.y - 0.03) < 0.02:
				back = minf(back, v.z)
				front = maxf(front, v.z)
	_skull = TriangleMesh.new()
	_skull.create_from_faces(soup)
	_face = TriangleMesh.new()
	_face.create_from_faces(whole)
	_center = Vector3(0, _eye.y + 0.02, (back + front) * 0.5)
	_noise.frequency = 14.0
	_noise.seed = 5


func _in_mouth(v: Vector3) -> bool:
	return absf(v.y - _mouth.y) < 0.014 and absf(v.x) < 0.028 and v.z < _mouth.z - 0.002


func _add(p: Vector3, n: Vector3) -> void:
	var cell := Vector3i((p / CELL).floor())
	if not _cells.has(cell):
		_cells[cell] = []
	_cells[cell].append(_p.size())
	_p.append(p)
	_n.append(n)


## Altura sobre la superficie más cercana y su normal: [altura, normal]; lejos de todo, [INF, 0].
func _above(p: Vector3) -> Array:
	var c := Vector3i((p / CELL).floor())
	var total := 0.0
	var h := 0.0
	var n := Vector3.ZERO
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				for i in _cells.get(c + Vector3i(x, y, z), []):
					var d := p - _p[i]
					var w := d.length_squared() + 0.00002
					w = 1.0 / (w * w)
					total += w
					h += d.dot(_n[i]) * w
					n += _n[i] * w
	return [h / total, n.normalized()] if total > 0.0 else [INF, Vector3.ZERO]


## Nacimiento del pelo, el mismo que pinta piel_adulta.gdshader.
func _line(v: Vector3) -> float:
	var ahead := (v.z - _center.z) / maxf(Vector2(v.x, v.z - _center.z).length(), 0.0001)
	return _eye.y + lerpf(-0.055, 0.066, smoothstep(0.30, 0.88, ahead))


## Punto del cráneo en esa dirección desde su centro (INF si no hay).
func _scalp(dir: Vector3) -> Vector3:
	var hit := _skull.intersect_segment((_center + dir.normalized()) * 100.0, _center * 100.0)
	if hit.is_empty():
		# Justo por el medio, el rayo se cuela entre dos triángulos.
		hit = _skull.intersect_segment((_center + dir.normalized() + Vector3(0.003, 0.002, 0.0)) * 100.0, _center * 100.0)
	return hit["position"] / 100.0 if not hit.is_empty() else Vector3.INF


## Raíces repartidas por el cuero cabelludo (espiral de Fibonacci, algo desordenada).
func _roots(count: int, margin := 0.003) -> PackedVector3Array:
	var out := PackedVector3Array()
	var spin := _rng.randf() * TAU
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var a := i * 2.399963 + spin + _rng.randf_range(-0.12, 0.12)
		var root := _scalp(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
		if root != Vector3.INF and root.y > _line(root) + margin:
			out.append(root)
	return out


## Una fila apretada a los dos lados de la raya: si no, se ve la piel.
func _part_roots(count: int, x: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in count:
		var z := lerpf(_eye.z + 0.02, _center.z - 0.055, (i + _rng.randf()) / count)
		var at := Vector3(x + (0.0025 if i % 2 == 0 else -0.0025), _center.y, z)
		var hit := _skull.intersect_segment((at + Vector3.UP * 0.3) * 100.0, at * 100.0)
		if not hit.is_empty() and hit["position"].y / 100.0 > _line(hit["position"] / 100.0) - 0.002:
			out.append(hit["position"] / 100.0)
	return out


static func _empty() -> Dictionary:
	return {"p": PackedVector3Array(), "n": PackedVector3Array(), "g": PackedFloat32Array(),
			"uv": PackedVector2Array(), "c": PackedColorArray(), "t": PackedInt32Array()}


# --- Peinados ---------------------------------------------------------------------

## Malla de ese peinado para el esqueleto de ese cuerpo: la superficie «Mechones» y, si lleva, «Goma».
func build(style: String, skeleton: Skeleton3D) -> ArrayMesh:
	_rng.seed = hash(style)
	var look: Dictionary = STYLES[style]
	var geo := _empty()
	var bands := _empty()
	var ties := []
	for dir: Vector3 in look.get("ties", []):
		var at := _scalp(dir)
		ties.append([at, _above(at)[1]])
	for layer: Dictionary in look["layers"]:
		var cards := []
		var roots := _roots(layer["count"])
		var parted: bool = look["kind"] == "long" or ties.size() == 2
		if layer.has("part") and parted:
			roots.append_array(_part_roots(layer["part"], PART if look["kind"] == "long" else 0.0))
		for root in roots:
			var path: PackedVector3Array
			match look["kind"]:
				"long":
					path = _long(root, layer, look)
				"comb":
					var tie: Array = ties[0]
					if ties.size() == 2 and root.x < 0.0:
						tie = ties[1]
					path = _comb(root, layer, tie[0] + tie[1] * 0.004)
				"wavy":
					path = _wavy(root, layer)
				"crop":
					path = _crop(root, layer)
				"buzz":
					path = _buzz(root)
			if path.size() > 2:
				cards.append([root.y, path])
		# Lo de abajo primero: lo de arriba cae encima.
		cards.sort_custom(func(a, b): return a[0] < b[0])
		var o := {"edge": true}
		match look["kind"]:
			"long":
				o["free"] = 0.40
			"wavy":
				o["free"] = 0.16
			"comb":
				o["narrow"] = 0.4
				o["to"] = 0.75
			"buzz":
				o["flat"] = 1.0
			"crop":
				o["flat"] = 0.6
		for card in cards:
			_card(geo, card[1], layer, o)
	if look["kind"] == "afro":
		_afro(geo)
	if look.has("crest"):
		_crest(geo)
	for tie: Array in ties:
		match look["end"]:
			"tail":
				_tail(geo, tie[0], tie[1], look["length"], ties.size() == 2)
				_band(bands, tie[0] + tie[1] * 0.012, tie[1], 0.0125)
			"braid":
				_braid(geo, bands, tie[0], tie[1], look["length"])
			"bun":
				_bun(geo, tie[0], tie[1], look["ball"])
				_band(bands, tie[0] + tie[1] * 0.004, tie[1], float(look["ball"]) * 0.62)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _hair_arrays(geo, skeleton))
	mesh.surface_set_name(0, "Mechones")
	if not bands["p"].is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _hair_arrays(bands, skeleton))
		mesh.surface_set_name(1, "Goma")
		var leather := StandardMaterial3D.new()
		leather.albedo_color = Color("3a2a20")
		leather.roughness = 0.75
		mesh.surface_set_material(1, leather)
	mesh.set_meta("centro_z", _center.z)
	print(style, ": ", geo["t"].size() / 3, " triángulos")
	return mesh


func _hair_arrays(geo: Dictionary, skeleton: Skeleton3D) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = geo["p"]
	arrays[Mesh.ARRAY_NORMAL] = geo["n"]
	arrays[Mesh.ARRAY_TANGENT] = geo["g"]
	arrays[Mesh.ARRAY_TEX_UV] = geo["uv"]
	arrays[Mesh.ARRAY_COLOR] = geo["c"]
	arrays[Mesh.ARRAY_INDEX] = geo["t"]
	var head := skeleton.find_bone("mixamorig_Head")
	var neck := skeleton.find_bone("mixamorig_Neck")
	var chest := skeleton.find_bone("mixamorig_Spine2")
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for v: Vector3 in geo["p"]:
		# Lo que cae por delante cuelga más de la cabeza, que el pecho se aparta al inclinarse.
		var down := smoothstep(_eye.y - 0.09, _shoulder.y - 0.01, v.y) * lerpf(1.0, 0.45, smoothstep(_shoulder.z, _shoulder.z + 0.05, v.z))
		var low := maxf(down * 2.0 - 1.0, 0.0)
		var high := maxf(1.0 - down * 2.0, 0.0)
		bones.append_array(PackedInt32Array([head, neck, chest, 0]))
		weights.append_array(PackedFloat32Array([high, 1.0 - high - low, low, 0.0]))
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	return arrays


## Suelto, con raya algo a un lado: se abre a los lados, enmarca la cara y cae por los hombros (o se
## corta en la mandíbula, «bob»). Con «fringe», lo de delante cae sobre la frente.
func _long(root: Vector3, layer: Dictionary, look: Dictionary) -> PackedVector3Array:
	var n: Vector3 = _above(root)[1]
	if look.get("fringe", false) and root.z > _eye.z - 0.045 - absf(root.x) * 0.3 and absf(root.x) < 0.056:
		var fall := Vector3(root.x * 5.0 + _rng.randf_range(-0.12, 0.12), -0.2, 1.0)
		return _grow(root, n, fall, {"up": layer["up"] * 0.8, "end": _eye.y + 0.020 + absf(root.x) * -0.12 + _rng.randf_range(-0.004, 0.006),
				"length": 0.12, "weight": 0.16, "wave": 0.001, "turns": 6.0, "phase": _rng.randf() * TAU, "stick": 0.4})
	var side := signf(root.x - PART)
	# Las de la frente van hacia el lado y hacia atrás antes de caer, para no tapar los ojos.
	var ahead := smoothstep(_eye.z - 0.075, _eye.z - 0.015, root.z)
	var on_top := maxf(smoothstep(0.35, 0.9, n.y), ahead)
	var v := (Vector3.DOWN + Vector3.FORWARD * 0.25).lerp(Vector3(side, 0.0, -0.55), on_top)
	v += Vector3(side * 0.6, 0.0, -0.35) * ahead
	v += Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)) * 0.10
	var clump := _noise.get_noise_3dv(root)
	var o := {"up": layer["up"], "length": 0.60, "weight": 0.13, "wave": look["wave"], "turns": look["turns"],
			"phase": clump * 7.0 + _rng.randf_range(-0.5, 0.5), "face": true, "stick": 0.5,
			"lift": 0.004 * smoothstep(0.5, 1.0, n.y)}
	if look.get("bob", false):
		o["end"] = _eye.y + float(look["drop"]) + 0.020 * smoothstep(_center.z + 0.02, _center.z - 0.06, root.z) + clump * 0.012 + _rng.randf_range(-0.008, 0.008)
		# Las puntas, hacia dentro.
		o["tuck"] = o["end"] + 0.045
		return _grow(root, n, v, o)
	o["end"] = _shoulder.y + float(look["drop"]) + clump * 0.05 + _rng.randf_range(-0.03, 0.03) \
			+ 0.05 * smoothstep(_center.z, _center.z + 0.06, root.z)
	# Al llegar a los hombros se recoge: casi todo por la espalda; lo de delante, sobre el pecho.
	var before := root.z > _center.z + 0.020 + clump * 0.04
	o["aim"] = Vector3(side * _rng.randf_range(0.060, 0.115), 0.0, _shoulder.z + 0.075) if before \
			else Vector3(clampf(root.x * 1.6, -0.115, 0.115) + _rng.randf_range(-0.012, 0.012), 0.0, _shoulder.z - 0.105)
	return _grow(root, n, v, o)


## Corte medio peinado hacia atrás, con onda; los lados y la nuca, cortos.
func _wavy(root: Vector3, layer: Dictionary) -> PackedVector3Array:
	var n: Vector3 = _above(root)[1]
	var high := smoothstep(_eye.y + 0.030, _eye.y + 0.085, root.y)
	var front := smoothstep(_center.z, _eye.z - 0.01, root.z) * high
	var clump := _noise.get_noise_3dv(root)
	var v := (Vector3.DOWN + Vector3.FORWARD * 0.7).lerp(Vector3(-0.45, 0.0, -1.0), high)
	v += n * lerpf(0.05, 0.16, high) + n * front * 0.40
	v += Vector3(clump * 0.6 + _rng.randf_range(-0.15, 0.15), 0.0, _rng.randf_range(-0.15, 0.15)) * high
	return _grow(root, n, v, {"up": lerpf(minf(layer["up"], 0.005), layer["up"], high),
			"length": lerpf(0.024, 0.074, high) * _rng.randf_range(0.8, 1.1), "weight": lerpf(0.06, 0.10, high),
			"wave": 0.0045 * high, "turns": 16.0, "phase": clump * 8.0 + _rng.randf_range(-0.6, 0.6),
			"lift": 0.006 * front})


## Corto y despeinado hacia delante; los lados, muy cortos.
func _crop(root: Vector3, layer: Dictionary) -> PackedVector3Array:
	var n: Vector3 = _above(root)[1]
	var high := smoothstep(_eye.y + 0.035, _eye.y + 0.090, root.y)
	var clump := _noise.get_noise_3dv(root * 1.6)
	var v := (Vector3.DOWN + Vector3.FORWARD * 0.35).lerp(Vector3(0.35 + clump * 2.0, 0.0, 0.8), high)
	v += n * lerpf(0.10, 0.55, high) + Vector3(_rng.randf_range(-0.2, 0.2), 0.0, _rng.randf_range(-0.2, 0.2))
	return _grow(root, n, v, {"up": lerpf(0.002, layer["up"], high), "length": lerpf(0.011, 0.032, high) * _rng.randf_range(0.75, 1.15),
			"weight": lerpf(0.05, 0.03, high), "stick": 0.12})


## Rapado: pelusa de un centímetro, siguiendo el remolino de la coronilla.
func _buzz(root: Vector3) -> PackedVector3Array:
	var n: Vector3 = _above(root)[1]
	var crown := _center + Vector3(0.01, 0.10, -0.045)
	var v := (root - crown).slide(n).normalized() + Vector3.DOWN * 0.3 + n * 0.12
	return _grow(root, n, v, {"up": 0.002, "length": 0.012 * _rng.randf_range(0.8, 1.2), "weight": 0.05})


## Peinado hacia la goma, pegado al cráneo.
func _comb(root: Vector3, layer: Dictionary, tie: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([root - _above(root)[1] * 0.001])
	var p := root
	var v := Vector3.ZERO
	var gone := 0.0
	while gone < 0.42 and p.distance_to(tie) > 0.007:
		var near := _above(p)
		if near[1] == Vector3.ZERO:
			push_error("Mechón perdido en %s, de %s a %s" % [p, root, tie])
			break
		var up: Vector3 = near[1]
		var want := (tie - p).normalized()
		v = (v * 0.8 + want.slide(up).normalized() * 0.5 + want * 0.15).normalized()
		p += v * STEP * 0.8
		gone += STEP * 0.8
		near = _above(p)
		p += (near[1] as Vector3) * (lerpf(0.0008, layer["up"], smoothstep(0.0, 0.03, gone)) - float(near[0]))
		out.append(p)
	return _soften(out, 3)


## Lo que cuelga de la goma.
func _tail(geo: Dictionary, tie: Vector3, out_dir: Vector3, length: float, pair: bool) -> void:
	var side := signf(tie.x)
	var across := out_dir.cross(Vector3.UP).normalized()
	var up := across.cross(out_dir)
	for layer: Dictionary in [
			{"count": 16, "up": 0.004, "width": 0.026, "segs": 7, "tex": DENSE, "light": 0.72, "ring": 0.003},
			{"count": 22, "up": 0.006, "width": 0.022, "segs": 8, "tex": DENSE, "light": 0.90, "ring": 0.007},
			{"count": 18, "up": 0.010, "width": 0.018, "segs": 8, "tex": MEDIUM, "light": 1.0, "ring": 0.009}]:
		for i in layer["count"]:
			var a: float = (i + _rng.randf() * 0.5) * TAU / layer["count"]
			var ring := across * cos(a) + up * sin(a)
			var root: Vector3 = tie + out_dir * 0.004 + ring * layer["ring"]
			var v := out_dir + ring * 0.38 + Vector3.UP * 0.10
			if pair:
				v = out_dir * 0.45 + ring * 0.45 + Vector3.DOWN * 0.6
			var aim := Vector3(cos(a) * 0.035, 0.0, _shoulder.z - 0.115 + sin(a) * 0.012)
			if pair:
				# Las dos coletas, por delante de los hombros.
				aim = Vector3(side * 0.088 + cos(a) * 0.020, 0.0, _shoulder.z + 0.080 + sin(a) * 0.012)
			var path := _grow(root, out_dir, v, {"up": layer["up"], "end": -INF, "length": length * _rng.randf_range(0.78, 1.05),
					"weight": 0.32 if pair else 0.20, "wave": 0.004, "turns": 6.0, "phase": sin(a) * 0.8, "aim": aim, "stick": 0.0, "soft": 6})
			_card(geo, path, layer, {"free": length * 0.8, "upright": ring})


## Trenza de tres cabos, con su goma y su mechón al final.
func _braid(geo: Dictionary, bands: Dictionary, tie: Vector3, out_dir: Vector3, length: float) -> void:
	var line := _grow(tie, out_dir, out_dir * 0.6 + Vector3.DOWN, {"up": 0.013, "length": length, "weight": 0.22,
			"aim": Vector3(0.0, 0.0, _shoulder.z - 0.105), "stick": 0.0, "soft": 14})
	var count := 60
	var last := line.size() - 1
	for strand in 3:
		var path := PackedVector3Array()
		var sizes := PackedFloat32Array()
		for i in count + 1:
			var s := float(i) / count
			var at := s * last
			var k := mini(int(at), last - 1)
			var along := (line[mini(k + 2, last)] - line[maxi(k - 1, 0)]).normalized()
			var wide := along.cross(Vector3.FORWARD).normalized()
			var deep := wide.cross(along)
			var thick := lerpf(1.0, 0.62, s) * smoothstep(-0.12, 0.10, s)
			var a := s * length / 0.052 * TAU + strand * TAU / 3.0
			path.append(line[k].lerp(line[k + 1], at - k) + (wide * sin(a) * 0.0115 + deep * sin(a * 2.0) * 0.0055) * thick)
			sizes.append(0.0098 * thick)
		_tube(geo, path, sizes, strand)
	var end := line[last]
	var tip := (line[last] - line[last - 3]).normalized()
	_band(bands, end, tip, 0.0085)
	var layer := {"width": 0.014, "segs": 3, "tex": DENSE, "light": 0.95, "up": 0.004}
	for i in 10:
		var a := i * TAU / 10.0
		var path := _grow(end + Vector3(cos(a), 0.0, sin(a)) * 0.004, Vector3.BACK, tip + Vector3(cos(a), 0.0, sin(a)) * 0.35,
				{"up": 0.004, "length": 0.045 * _rng.randf_range(0.8, 1.2), "weight": 0.12, "stick": 0.0})
		_card(geo, path, layer, {"free": 0.05})


## Cabo redondo de la trenza, con las hebras a lo largo.
func _tube(geo: Dictionary, path: PackedVector3Array, sizes: PackedFloat32Array, strand: int) -> void:
	var sides := 5
	var first: int = geo["p"].size()
	var last := path.size() - 1
	for i in path.size():
		var along := (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		var a := along.cross(Vector3.FORWARD).normalized()
		var b := a.cross(along)
		for k in sides + 1:
			var turn := k * TAU / sides
			var n := a * cos(turn) + b * sin(turn)
			geo["p"].append(path[i] + n * sizes[i])
			geo["n"].append(n)
			geo["g"].append_array(PackedFloat32Array([along.x, along.y, along.z, 1.0]))
			geo["uv"].append(Vector2((DENSE[strand % DENSE.size()] + 0.25 + 0.5 * k / sides) / COLUMNS, 0.12 + 0.33 * i / last))
			# Más oscura por dentro, donde los cabos se tocan.
			geo["c"].append(Color(lerpf(0.72, 1.0, clampf(n.dot(Vector3.FORWARD) * 0.5 + 0.5, 0.0, 1.0)), 0.3 + 0.2 * strand, 0.5,
					smoothstep(0.0, 1.0, float(i) / last) * 0.9))
	for i in last:
		for k in sides:
			var q := first + i * (sides + 1) + k
			geo["t"].append_array(PackedInt32Array([q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1]))


## Moño: mechones enrollados en una bola algo aplastada.
func _bun(geo: Dictionary, tie: Vector3, out_dir: Vector3, size: float) -> void:
	var ball := tie + out_dir * size * 0.72
	var across := out_dir.cross(Vector3.UP).normalized()
	for layer: Dictionary in [
			{"count": 14, "width": size * 0.85, "segs": 7, "tex": DENSE, "light": 0.66, "ring": 0.90},
			{"count": 24, "width": size * 0.62, "segs": 7, "tex": DENSE, "light": 0.92, "ring": 1.0},
			{"count": 14, "width": size * 0.42, "segs": 7, "tex": MEDIUM, "light": 1.0, "ring": 1.06}]:
		for i in layer["count"]:
			# Vueltas alrededor de la goma, a distinta altura y algo torcidas.
			var tall := lerpf(-0.75, 0.97, (i + _rng.randf()) / layer["count"])
			var axis := out_dir.rotated(across, _rng.randf_range(-0.35, 0.35)).rotated(out_dir, _rng.randf() * TAU).normalized()
			var from := axis.cross(across).normalized().rotated(axis, _rng.randf() * TAU)
			var path := PackedVector3Array()
			for k in 25:
				var turn := from.rotated(axis, k / 24.0 * PI * 1.25)
				var flat := turn * sqrt(1.0 - tall * tall) + axis * lerpf(tall, tall + 0.18, k / 24.0)
				var q := flat.normalized() * size * float(layer["ring"])
				path.append(ball + q - out_dir * q.dot(out_dir) * 0.22)
			_card(geo, path, layer, {"ball": ball, "to": 0.85})


## Goma: un aro.
func _band(geo: Dictionary, at: Vector3, axis: Vector3, radius: float) -> void:
	var a := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.8 else Vector3.UP).normalized()
	var b := axis.cross(a)
	var first: int = geo["p"].size()
	for i in 13:
		var out := a * cos(i * TAU / 12.0) + b * sin(i * TAU / 12.0)
		var along := axis.cross(out)
		for k in 6:
			var n := out * cos(k * TAU / 5.0) + axis * sin(k * TAU / 5.0)
			geo["p"].append(at + out * radius + n * 0.0032)
			geo["n"].append(n)
			geo["g"].append_array(PackedFloat32Array([along.x, along.y, along.z, 1.0]))
			geo["uv"].append(Vector2(i / 12.0, k / 5.0))
			geo["c"].append(Color(1, 1, 1, 0))
	for i in 12:
		for k in 5:
			var q := first + i * 6 + k
			geo["t"].append_array(PackedInt32Array([q, q + 6, q + 1, q + 1, q + 6, q + 7]))


## Afro: capas de rizos sobre una cabeza cada vez mayor y, por fuera, rizos sueltos que salen.
func _afro(geo: Dictionary) -> void:
	for layer: Dictionary in [
			{"count": 260, "width": 0.046, "segs": 1, "tex": DENSE, "light": 0.45, "high": 0.012, "out": 0.0},
			{"count": 460, "width": 0.040, "segs": 1, "tex": CURLS, "light": 0.62, "high": 0.024, "out": 0.10},
			{"count": 1000, "width": 0.034, "segs": 1, "tex": CURLS, "light": 0.86, "high": 0.036, "out": 0.25},
			{"count": 1200, "width": 0.028, "segs": 1, "tex": CURLS, "light": 1.0, "high": 0.043, "out": 0.60}]:
		for root in _roots(layer["count"], 0.006):
			var n := (root - _center).normalized()
			# En el nacimiento, más bajo: el borde se redondea.
			var tall := lerpf(0.25, 1.0, smoothstep(0.0, 0.055, root.y - _line(root)))
			var dir := n.cross(Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))).normalized()
			var start := root + n * float(layer["high"]) * tall * _rng.randf_range(0.85, 1.1)
			var path := PackedVector3Array()
			var far := start.distance_to(_center)
			for k in 7:
				var s := k / 6.0 - 0.5
				var q := start + dir * s * lerpf(0.040, 0.026, float(layer["light"]))
				var on := (q - _center).normalized() * far
				path.append(_center + on + n * (s + 0.5) * float(layer["out"]) * 0.026 * tall)
			_card(geo, path, layer, {"ball": _center, "even": true, "flat": 0.8})


## Cresta: de la frente a la nuca, de pie y algo hacia atrás.
func _crest(geo: Dictionary) -> void:
	for layer: Dictionary in [
			{"count": 70, "width": 0.030, "segs": 3, "tex": DENSE, "light": 0.70, "x": 0.008},
			{"count": 90, "width": 0.026, "segs": 4, "tex": DENSE, "light": 0.90, "x": 0.015},
			{"count": 80, "width": 0.020, "segs": 4, "tex": MEDIUM, "light": 1.0, "x": 0.018}]:
		for i in layer["count"]:
			# Del borde de la frente a la nuca, en ángulo.
			var s: float = (i + _rng.randf()) / layer["count"]
			var a := lerpf(0.62, 3.35, s)
			var root := _scalp(Vector3(0.0, sin(a), cos(a)) + Vector3.RIGHT * _rng.randf_range(-1, 1) * float(layer["x"]) * 9.0)
			if root == Vector3.INF or root.y < _line(root):
				continue
			var n := (root - _center).normalized()
			var tall := 0.075 * lerpf(0.55, 1.0, smoothstep(0.0, 0.25, s)) * lerpf(1.0, 0.45, smoothstep(0.55, 1.0, s))
			var v := (n + Vector3(-root.x * 9.0, 0.10, -0.28) + Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12))).normalized()
			var path := PackedVector3Array()
			var p := root - n * 0.001
			for k in 9:
				path.append(p)
				p += v * tall * _rng.randf_range(0.9, 1.1) / 8.0
				v = (v + Vector3.FORWARD * 0.05).normalized()
			_card(geo, path, layer, {"free": 0.20, "upright": Vector3.RIGHT * signf(root.x + 0.0001)})


# --- Barbas -----------------------------------------------------------------------

## Pieza (como las de Ropa) con esa barba. Cada mechón va con el punto de la piel del que nace: sus
## huesos y lo que se mueve con las formas de la boca.
func beard(style: String) -> Dictionary:
	_rng.seed = hash(style)
	var look: Dictionary = BEARDS[style]
	var geo := _empty()
	geo["src"] = PackedInt32Array()
	geo["w"] = []
	var cards := []
	for spot in _beard_spots(look):
		var root: Vector3 = spot[0]
		var n: Vector3 = spot[1]
		var length: float = spot[2]
		var ax := absf(root.x)
		var v := Vector3(0.0, -1.0, 0.25)
		if spot[3]:
			# El bigote, hacia los lados.
			v = Vector3(signf(root.x + 0.0001) * lerpf(0.12, 1.0, smoothstep(0.0, 0.012, ax)), -0.50 - smoothstep(0.022, 0.034, ax), 0.0)
		var big := length > 0.036
		v = v.normalized() + n * (0.05 if big else 0.22) + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), 0.0) * 0.16
		var clump := _noise.get_noise_3dv(root * 2.0)
		var path := _grow(root, n, v, {"up": lerpf(0.0015, 0.0070 if look["chin"] > 0.02 and not spot[3] else 0.0035, _rng.randf()), "length": length,
				"weight": 0.26 if big else 0.10, "wave": 0.004 if big else 0.0, "turns": 11.0, "phase": clump * 6.0,
				"stick": (0.6 if spot[3] else 0.12) if big else 0.25, "taper": 2.6 if big and not spot[3] else 0.0, "soft": 8 if big else 3})
		cards.append([length + root.z * 0.5, path, root, ax])
	# Lo de detrás y lo corto primero.
	cards.sort_custom(func(a, b): return a[0] < b[0])
	for card in cards:
		var path: PackedVector3Array = card[1]
		var before: int = geo["p"].size()
		var layer := {"width": float(look["width"]) * _rng.randf_range(0.8, 1.2), "segs": look["segs"],
				"tex": DENSE if _rng.randf() < 0.55 else MEDIUM, "light": _rng.randf_range(0.80, 1.0)}
		_card(geo, path, layer, {"free": 0.30 if look["chin"] > 0.05 else 10.0, "flat": 0.85 if look["chin"] < 0.02 else 0.4})
		var skin := _nearest(card[2])
		for i in geo["p"].size() - before:
			geo["src"].append(_body["src"][skin])
			geo["w"].append(_body["w"][skin])
	return geo


## Raíces de la barba, al azar por la piel: [punto, normal, largo, si es del bigote].
func _beard_spots(look: Dictionary) -> Array:
	var p: PackedVector3Array = _body["p"]
	var tris: PackedInt32Array = _body["t"]
	var sum := PackedFloat32Array()
	var ids := PackedInt32Array()
	var total := 0.0
	for t in range(0, tris.size(), 3):
		var mid := (p[tris[t]] + p[tris[t + 1]] + p[tris[t + 2]]) / 3.0
		if _beard_length(mid, look, 0.006)[0] <= 0.0:
			continue
		total += (p[tris[t + 1]] - p[tris[t]]).cross(p[tris[t + 2]] - p[tris[t]]).length()
		sum.append(total)
		ids.append(t)
	var out := []
	var tries := 0
	while out.size() < look["cards"] and tries < 20000:
		tries += 1
		var t := ids[mini(sum.bsearch(_rng.randf() * total), ids.size() - 1)]
		var a := _rng.randf()
		var b := _rng.randf()
		if a + b > 1.0:
			a = 1.0 - a
			b = 1.0 - b
		var at := p[tris[t]] + (p[tris[t + 1]] - p[tris[t]]) * a + (p[tris[t + 2]] - p[tris[t]]) * b
		var n := (_normals[tris[t]] * (1.0 - a - b) + _normals[tris[t + 1]] * a + _normals[tris[t + 2]] * b).normalized()
		var zone := _beard_length(at, look, 0.0)
		if zone[0] <= 0.0:
			continue
		# Que sea piel de fuera, no de dentro de la boca.
		var hit := _face.intersect_segment((at + n * 0.02) * 100.0, (at - n * 0.002) * 100.0)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(at * 100.0) > 0.2:
			continue
		out.append([at, n, zone[0] * _rng.randf_range(0.75, 1.1), zone[1]])
	return out


## Largo de la barba en ese punto de la cara (0 si no hay) y si es bigote. more agranda las zonas.
func _beard_length(v: Vector3, look: Dictionary, more: float) -> Array:
	var ax := absf(v.x)
	var y := v.y - _mouth.y
	if v.z < _ear_z + 0.012 - more:
		return [0.0, false]
	# Bigote: sobre el labio, bajando por la comisura.
	var tache := Vector2(maxf(ax - 0.014, 0.0) / (0.021 + more), (y - 0.0145 + smoothstep(0.016, 0.034, ax) * 0.010) / (0.0055 + more))
	if look["lip"] > 0.0 and v.z > _mouth.z - 0.02 and tache.length() < 1.0:
		return [look["lip"], true]
	# Debajo del labio y por encima del cuello.
	var ahead := smoothstep(_ear_z + 0.01, _mouth.z - 0.005, v.z)
	if y < lerpf(-0.028, -0.066, ahead) - more or (ax < 0.030 - more and y > -0.0145 + more):
		return [0.0, false]
	var goatee := smoothstep(0.034, 0.024, ax)
	if look["cheek"] <= 0.0:
		return [look["chin"], false] if look["chin"] > 0.0 and ax < 0.027 + more and v.z > _mouth.z - 0.045 \
				else ([look["lip"], false] if look["chin"] > 0.0 and ax > 0.024 - more and ax < 0.033 + more and y < 0.008 and y > -0.02 else [0.0, false])
	# Mejilla: de la comisura a la patilla, con el borde algo irregular.
	if y > maxf(ax - 0.030, 0.0) * 1.05 + 0.002 + _noise.get_noise_3dv(v * 6.0) * 0.004 + more:
		return [0.0, false]
	var near := smoothstep(0.062, 0.020, ax) * smoothstep(0.0, -0.030, y)
	return [lerpf(look["cheek"], look["chin"], maxf(near * near, goatee)), false]


func _nearest(at: Vector3) -> int:
	var p: PackedVector3Array = _body["p"]
	var best := INF
	var out := 0
	for i in p.size():
		var d := at.distance_squared_to(p[i])
		if d < best:
			best = d
			out = i
	return out


# --- Mechones ---------------------------------------------------------------------

## Hace crecer un mechón. o: up separación; length largo máximo; end altura donde acaba; weight cuánto
## tira el peso en cada paso; wave, turns (vueltas por metro) y phase, la onda; face si esquiva la cara;
## lift bulto en la raíz; stick cuánto se pega a la cabeza; aim por dónde pasa a la altura de los
## hombros; tuck altura desde la que se mete hacia dentro; taper cuánto se junta en el medio; soft
## cuánto se suavizan los quiebros.
func _grow(root: Vector3, n: Vector3, v: Vector3, o: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array([root - n * 0.001])
	var p := root
	var length: float = o["length"]
	var step := minf(STEP, length / 5.0)
	var pace := step / STEP
	var end: float = o.get("end", -INF)
	var face: bool = o.get("face", false)
	var aim: Vector3 = o.get("aim", Vector3.INF)
	var stick: float = o.get("stick", 0.3)
	var rise := minf(0.05, length * 0.6)
	var gone := 0.0
	var wide := Vector3.ZERO
	v = v.normalized()
	while gone < length and p.y > end:
		var weight: float = o["weight"]
		if face:
			# Encima de la frente aún no cae.
			weight *= lerpf(1.0, 0.2, smoothstep(0.075, 0.045, absf(p.x)) * smoothstep(_eye.z - 0.07, _eye.z - 0.03, p.z))
		v = (v + Vector3.DOWN * weight * pace).normalized()
		if face:
			# Fuera de la cara: por delante de las orejas, hacia atrás y hacia los lados.
			var inside := smoothstep(_eye.z - 0.055, _eye.z - 0.025, p.z) * smoothstep(_eye.y + 0.06, _eye.y + 0.02, p.y) \
					* smoothstep(_eye.y - 0.19, _eye.y - 0.12, p.y)
			v = (v + Vector3(signf(p.x) * 0.20, 0.0, -0.8) * inside).normalized()
		if aim != Vector3.INF:
			var pull := smoothstep(_eye.y - 0.05, _eye.y - 0.20, p.y) * smoothstep(_shoulder.y - 0.10, _shoulder.y - 0.02, p.y)
			var to := aim - p
			v = (v + Vector3(to.x, 0.0, to.z) * 3.5 * pull).normalized()
		if o.has("tuck"):
			v = (v - Vector3(p.x, 0.0, p.z - _center.z).normalized() * 0.09 * smoothstep(o["tuck"], end, p.y)).normalized()
		if o.has("taper"):
			v = (v + Vector3(-p.x * float(o["taper"]), 0.0, 0.0) * pace).normalized()
		p += v * step
		gone += step
		var near := _above(p)
		var up: Vector3 = near[1]
		var gap: float = lerpf(0.0008, o["up"], smoothstep(0.0, rise, gone)) \
				+ float(o.get("lift", 0.0)) * smoothstep(0.0, 0.03, gone) * smoothstep(0.16, 0.05, gone)
		if near[0] < gap:
			p += up * (gap - near[0])
			# Resbala: pierde lo que iba contra la superficie.
			v = (v - up * minf(v.dot(up), 0.0)).normalized()
		elif stick > 0.0 and near[0] < INF and (not face or p.y > _eye.y + 0.02):
			# Pegado a la cabeza: el corto, siempre; el largo, hasta que cae.
			p -= up * minf((near[0] - gap) * stick * pace, 0.005 if face else 0.003)
			v = (v - up * maxf(v.dot(up), 0.0) * (0.7 if face else stick) * pace).normalized()
		if up != Vector3.ZERO:
			wide = v.cross(up).normalized()
		var swing: float = sin(gone * TAU * float(o.get("turns", 0.0)) + float(o.get("phase", 0.0))) * float(o.get("wave", 0.0)) \
				* smoothstep(0.01, 0.09 if face else 0.04, gone)
		out.append(p + wide * swing)
	return _soften(out, o.get("soft", 12 if face else 3))


## Sin quiebros de un paso a otro.
static func _soften(path: PackedVector3Array, turns: int) -> PackedVector3Array:
	for turn in turns:
		var soft := path.duplicate()
		for i in range(1, path.size() - 1):
			soft[i] = (path[i - 1] + path[i] * 2.0 + path[i + 1]) * 0.25
		path = soft
	return path


## Dónde cortar el mechón en ese número de tramos: más juntos en las curvas que en lo recto.
static func _cuts(path: PackedVector3Array, segs: int) -> PackedFloat32Array:
	var sum := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		var bend := 0.0
		if i < path.size() - 1:
			bend = (path[i] - path[i - 1]).angle_to(path[i + 1] - path[i])
		sum.append(sum[i - 1] + path[i].distance_to(path[i - 1]) + bend * 0.22 * minf(1.0, path.size() * STEP / 0.3) + 0.00001)
	var cuts := PackedFloat32Array()
	var at := 0
	for k in segs + 1:
		var want := sum[-1] * k / segs
		while at < path.size() - 2 and sum[at + 1] < want:
			at += 1
		cuts.append(at + clampf((want - sum[at]) / (sum[at + 1] - sum[at]), 0.0, 1.0))
	return cuts


## Tira plana a lo largo del mechón, apoyada en la superficie que tiene debajo. o: free, a qué distancia
## de la raíz se mueve del todo; edge, si nace en el borde del pelo; narrow, ancho al final; to, hasta
## dónde usa la textura; ball, centro al que da la espalda (moños, afro); even, luz igual de punta a
## punta; upright, hacia dónde mira (cresta, coletas); flat, cuánto se
## iguala con los de al lado (los muy cortos, si no, parecen escamas).
func _card(geo: Dictionary, path: PackedVector3Array, layer: Dictionary, o: Dictionary) -> void:
	var segs: int = layer["segs"]
	var column: int = (layer["tex"] as Array)[_rng.randi() % layer["tex"].size()]
	# En el nacimiento, mechones finos y sueltos: el borde no se ve cortado.
	var width: float = layer["width"]
	if o.get("edge", false) and path[0].y < _line(path[0]) + 0.014:
		width *= 0.65
		column = (MEDIUM + LOOSE)[_rng.randi() % 4]
	var u0 := (column + 0.02) / COLUMNS
	var u1 := (column + 0.98) / COLUMNS
	if _rng.randf() < 0.5:
		var u := u0
		u0 = u1
		u1 = u
	var flat_look: float = o.get("flat", 0.0)
	var tone := lerpf(_rng.randf(), 0.5, flat_look)
	var phase := fposmod(_noise.get_noise_3dv(path[0]) + _rng.randf() * 0.2, 1.0)
	var twist := deg_to_rad(_rng.randf_range(-16.0, 16.0))
	var first: int = geo["p"].size()
	var wide := Vector3.ZERO
	var reach := 0.0
	for i in range(1, path.size()):
		reach += path[i].distance_to(path[i - 1])
	var ball: Vector3 = o.get("ball", Vector3.INF)
	var narrow: float = o.get("narrow", 0.72)
	var cuts := _cuts(path, segs)
	for k in segs + 1:
		var at := cuts[k]
		var s := at / (path.size() - 1)
		var i := mini(int(at), path.size() - 2)
		var p := path[i].lerp(path[i + 1], at - i)
		var along := (path[mini(i + 2, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var n: Vector3
		if ball != Vector3.INF:
			n = (p - ball).normalized()
		elif o.has("upright"):
			n = o["upright"]
		else:
			# Lo que cuelga lejos del cuerpo mira hacia fuera desde el eje de la cabeza.
			var near := _above(p)
			n = Vector3(p.x, 0.0, p.z - _center.z).normalized()
			if near[1] != Vector3.ZERO:
				n = (near[1] as Vector3).lerp(n, maxf(smoothstep(0.010, 0.035, near[0]), 0.6 * smoothstep(_eye.y - 0.06, _eye.y - 0.14, p.y)))
		n = (n - along * n.dot(along)).normalized()
		var w := along.cross(n).normalized()
		if wide != Vector3.ZERO:
			w = (w + wide * 0.6).normalized()
		wide = w
		var flat := w.rotated(along, twist * s)
		var half := width * 0.5 * lerpf(1.0, narrow, s)
		if not o.get("even", false):
			half *= lerpf(0.3, 1.0, smoothstep(0.0, minf(0.14, 0.25 / segs + 0.10), s))
		var hang := smoothstep(minf(0.02, reach * 0.2), o["free"], s * reach) if o.has("free") else 0.0
		var light: float = layer["light"]
		if not o.get("even", false):
			light *= lerpf(lerpf(0.72, 0.95, flat_look), 1.0, smoothstep(0.0, minf(0.045, reach * 0.8), s * reach))
		for side: float in [-1.0, 1.0]:
			var q := p + flat * half * side
			# Que las orillas no se metan en la piel.
			if k > 0 and ball == Vector3.INF:
				var edge := _above(q)
				if edge[0] < 0.001:
					q += (edge[1] as Vector3) * (0.001 - float(edge[0]))
			geo["p"].append(q)
			geo["n"].append((n + w * side * 0.45 * (1.0 - flat_look)).normalized())
			geo["g"].append_array(PackedFloat32Array([along.x, along.y, along.z, 1.0]))
			geo["uv"].append(Vector2(u0 if side < 0.0 else u1, s * float(o.get("to", 1.0))))
			geo["c"].append(Color(light, tone, phase, hang))
	for k in segs:
		var a := first + k * 2
		geo["t"].append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))


# --- Textura ----------------------------------------------------------------------

## Textura de hebras: gris (luz de cada hebra) y transparencia; la raíz arriba y las puntas abajo.
static func atlas() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var size := ATLAS_SIZE
	var wide := size / COLUMNS
	var light := PackedFloat32Array()
	light.resize(size * size)
	light.fill(0.62)
	var alpha := PackedFloat32Array()
	alpha.resize(size * size)
	for column in COLUMNS:
		var curly := column in CURLS
		var strands: int = 92 if column in DENSE else (50 if column in MEDIUM else (46 if curly else 13))
		var tips := []
		for k in 4:
			tips.append(rng.randf_range(0.18, 0.82))
		tips.sort()
		for i in strands:
			# Más en el medio que en las orillas, que quedan deshilachadas.
			var q := 2.0 * (i + rng.randf()) / strands - 1.0
			var from := 0.5 + 0.46 * signf(q) * pow(absf(q), 1.25)
			# Las hebras se juntan en puntas, cada una en la suya.
			var tip: float = tips[clampi(int(from * 4.0), 0, 3)] + rng.randf_range(-0.07, 0.07)
			var shut := rng.randf_range(0.25, 0.8)
			var last := rng.randf_range(0.55, 1.0) if rng.randf() < 0.6 else rng.randf_range(0.85, 1.0)
			last *= lerpf(1.0, rng.randf_range(0.35, 1.0), smoothstep(0.55, 0.95, absf(q)))
			var start := rng.randf_range(0.0, 0.05) + 0.05 * absf(q) * rng.randf()
			var bright := lerpf(0.28, 1.0, pow(rng.randf(), 0.8))
			var thick := rng.randf_range(1.1, 2.3)
			var bend := rng.randf_range(-0.035, 0.035)
			var turn := rng.randf_range(0.6, 1.6)
			var phase := rng.randf() * TAU
			if curly:
				# Muelles: vueltas cerradas, que empiezan y acaban en cualquier sitio.
				from = rng.randf_range(0.14, 0.86)
				tip = from + rng.randf_range(-0.10, 0.10)
				start = rng.randf_range(0.0, 0.45)
				last = start + rng.randf_range(0.35, 0.55)
				bend = rng.randf_range(0.07, 0.16)
				turn = rng.randf_range(2.6, 4.2)
				thick = rng.randf_range(2.6, 5.0)
			for y in range(int(start * size), int(last * size)):
				var s := float(y) / size
				var x := lerpf(from, tip, shut * smoothstep(0.1, 1.0, s)) \
						+ bend * sin(s * TAU * turn + phase) * (1.0 if curly else smoothstep(0.0, 0.3, s))
				var c := clampf(x, 0.03, 0.97) * wide
				var half := thick * 0.5 * smoothstep(last, last - 0.30, s) + 0.25
				var fade := smoothstep(last, last - 0.05, s) * smoothstep(start - 0.001, start + 0.02, s)
				for px in range(maxi(int(c - half - 1.0), 0), mini(int(c + half + 1.0), wide - 1) + 1):
					var off := absf(px + 0.5 - c)
					var a := clampf(half + 0.5 - off, 0.0, 1.0) * fade
					if a <= 0.0:
						continue
					var at := y * size + column * wide + px
					# Más oscura por las orillas: se distingue de la de debajo.
					var shade := bright * lerpf(1.0, 0.60, minf(off / (half + 0.5), 1.0))
					if curly:
						# Cada vuelta tiene su lado claro.
						shade *= 0.75 + 0.35 * cos(s * TAU * turn + phase)
					light[at] = lerpf(light[at], shade, a)
					alpha[at] = alpha[at] + a * (1.0 - alpha[at])
	var bytes := PackedByteArray()
	bytes.resize(size * size * 2)
	for i in size * size:
		bytes[i * 2] = int(clampf(light[i], 0.0, 1.0) * 255.0)
		bytes[i * 2 + 1] = int(alpha[i] * 255.0)
	return Image.create_from_data(size, size, false, Image.FORMAT_LA8, bytes)
