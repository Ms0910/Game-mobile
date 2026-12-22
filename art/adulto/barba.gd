extends RefCounted
## Adapta las barbas del cuerpo anterior (assets/models/barba, hechas sobre su mandíbula) a la cara
## del adulto. Cada punto se mira desde el centro de la mandíbula: se conserva su dirección (con las
## alturas de la nariz, la boca y la barbilla puestas en las nuevas) y lo que se separa de la piel.

const OLD_BODY := "res://assets/models/personaje/personaje_mixamo.fbx"
const OLD_HEIGHT := 1.9034
## En el OBJ del cuerpo anterior: centro (el de art/pelo/crear_pelo.gd) y alturas de los ojos, la
## base de la nariz, la boca y la barbilla.
const OLD_CENTER := Vector3(0.0, 0.56, -0.02)
const OLD_MARKS := [0.700, 0.545, 0.492, 0.415]
## Cuánto abulta respecto a la anterior.
const VOLUME := 0.40
const HANG := 0.46
## Lo más que se separa de la piel de la barbilla para arriba, en metros.
const FRONT_MAX := 0.006
## Lo que sobresale el labio de arriba respecto al hueco de la boca, en metros.
const LIP := 0.008
## Cuánto se corre hacia atrás lo de los lados, en radianes.
const BACK := 0.42

var _old: TriangleMesh
var _new: TriangleMesh
var _center: Vector3
var _front_z := 0.0
var _marks: Array
var _old_angles := []
var _new_angles := []
var _p := PackedVector3Array()
var _w := []
var _src := PackedInt32Array()


## body: la pieza del cuerpo entero (Ropa.body_whole); m: Ropa.measures().
func _init(body: Dictionary, m: Dictionary) -> void:
	var scene := (load(OLD_BODY) as PackedScene).instantiate()
	var old_mesh: Mesh
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin != null:
			old_mesh = (node as MeshInstance3D).mesh
	var s := old_mesh.get_aabb().size.y / OLD_HEIGHT
	var faces := old_mesh.get_faces()
	scene.free()
	for i in faces.size():
		faces[i] /= s
	_old = _head_only(faces, OLD_MARKS[3] - 0.055)
	var mouth: Vector3 = m["boca"]
	var eye: Vector3 = m["ojo"]
	var soup := PackedVector3Array()
	for i in body["t"]:
		soup.append(body["p"][i])
	_new = _head_only(soup, mouth.y - 0.075)
	_center = Vector3(0, mouth.y + 0.008, eye.z - 0.060)
	# El labio de arriba sobresale 10,6 mm de la comisura; la nariz, bastante más.
	_front_z = mouth.z + 0.0105
	_marks = [eye.y - 0.004, mouth.y + 0.019, mouth.y, mouth.y - 0.045]
	for y in OLD_MARKS:
		_old_angles.append(_front(_old, OLD_CENTER, y))
	for y in _marks:
		_new_angles.append(_front(_new, _center, y))
	# Piel de la que se copian los pesos: solo la cabeza y el cuello.
	for i in body["p"].size():
		var v: Vector3 = body["p"][i]
		if v.y > mouth.y - 0.13 and v.z > eye.z - 0.13 and v.y < eye.y + 0.03:
			_p.append(v)
			_w.append(body["w"][i])
			_src.append(body["src"][i])


## La cabeza sin el tronco (si no, los rayos de la barbilla darían en los hombros). Cien veces más
## grande: con triángulos muy pequeños intersect_segment falla.
static func _head_only(soup: PackedVector3Array, low: float) -> TriangleMesh:
	var kept := PackedVector3Array()
	for t in range(0, soup.size(), 3):
		if minf(soup[t].y, minf(soup[t + 1].y, soup[t + 2].y)) >= low:
			for k in 3:
				kept.append(soup[t + k] * 100.0)
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(kept)
	return mesh


## Ángulo (hacia arriba) con que se ve desde el centro el punto de delante de la cara a esa altura.
static func _front(mesh: TriangleMesh, center: Vector3, y: float) -> float:
	var hit := mesh.intersect_segment(Vector3(0, y, center.z + 1.0) * 100.0, Vector3(0, y, center.z) * 100.0)
	var z: float = (hit["position"] as Vector3).z / 100.0 if not hit.is_empty() else center.z + 0.1
	return atan2(y - center.y, z - center.z)


static func _radius(mesh: TriangleMesh, center: Vector3, dir: Vector3) -> float:
	var hit := mesh.intersect_segment((center + dir * 1.0) * 100.0, center * 100.0)
	return center.distance_to((hit["position"] as Vector3) / 100.0) if not hit.is_empty() else -1.0


## Pieza (como las de Ropa) con la barba de ese archivo; vacía si no tiene mechones.
func fit(path: String) -> Dictionary:
	var p := PackedVector3Array()
	var w := []
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var t := PackedInt32Array()
	var src := PackedInt32Array()
	var n := PackedVector3Array()
	var scene := (load(path) as PackedScene).instantiate()
	for node in scene.find_children("Barba*", "MeshInstance3D", true, false):
		var arrays := (node as MeshInstance3D).mesh.surface_get_arrays(0)
		var first := p.size()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			var at := _map(verts[i])
			p.append(at)
			var near := _nearest(at)
			w.append(_w[near])
			src.append(_src[near])
			n.append((_map(verts[i] + norms[i] * 0.004) - at).normalized())
			uv.append(arrays[Mesh.ARRAY_TEX_UV][i] if arrays[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO)
			c.append(arrays[Mesh.ARRAY_COLOR][i] if arrays[Mesh.ARRAY_COLOR] != null else Color.WHITE)
		for i in arrays[Mesh.ARRAY_INDEX]:
			t.append(first + i)
	scene.free()
	return {"p": p, "w": w, "uv": uv, "c": c, "t": t, "src": src, "n": n}


func _map(v: Vector3) -> Vector3:
	var d := v - OLD_CENTER
	var r := d.length()
	var dir := d / maxf(r, 1e-6)
	var up := asin(clampf(dir.y, -1.0, 1.0))
	var around := atan2(dir.x, dir.z)
	# Delante mandan las alturas de la cara; hacia los lados, el ángulo tal cual.
	var ahead := smoothstep(1.3, 0.5, absf(around))
	var tilt := lerpf(up, _remap(up), ahead)
	# La mandíbula del adulto es más larga hacia atrás: las patillas llegan hasta la oreja.
	around += signf(around) * BACK * smoothstep(0.6, 1.4, absf(around))
	var to := Vector3(sin(around) * cos(tilt), sin(tilt), cos(around) * cos(tilt))
	var a := _radius(_old, OLD_CENTER, dir)
	var b := _radius(_new, _center, to)
	if to.z > 0.05:
		# Sin contar la nariz, que está delante de la boca.
		var limit := (_front_z - _center.z) / to.z
		b = minf(b, limit)
		if tilt > -0.5:
			# El rayo puede colarse entre los labios: ahí, a ras de la boca.
			b = limit - LIP if b < 0.0 else b
			a = r if a < 0.0 else a
	if a < 0.0 or b < 0.0:
		# Por debajo de la mandíbula no hay piel: cuelga, a la misma escala.
		return _center + to * r * HANG
	var out := maxf((r - a) * VOLUME, 0.0008)
	# Alrededor de la boca, ningún mechón de punta.
	if tilt > -0.5:
		out = minf(out, FRONT_MAX)
	return _center + to * (b + out)


func _remap(up: float) -> float:
	var a := [PI * 0.5] + _old_angles + [-PI * 0.5]
	var b := [PI * 0.5] + _new_angles + [-PI * 0.5]
	for k in a.size() - 1:
		if up >= a[k + 1]:
			return lerpf(b[k + 1], b[k], (up - a[k + 1]) / maxf(a[k] - a[k + 1], 1e-5))
	return up


func _nearest(p: Vector3) -> int:
	var best := INF
	var at := 0
	for i in _p.size():
		var d := p.distance_squared_to(_p[i])
		if d < best:
			best = d
			at = i
	return at
