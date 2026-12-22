extends RefCounted
## Adapta los peinados del cuerpo anterior (assets/models/pelo, hechos sobre una cabeza grande y
## redonda, en el OBJ en T-pose) a la cabeza de un adulto: los lleva a su tamaño y los asienta
## sobre el cráneo nuevo, a la misma distancia (escalada) que tenían del viejo.

const OLD_BODY := "res://assets/models/personaje/personaje_mixamo.fbx"
## Alto del OBJ en T-pose del cuerpo anterior (HeroModel.HAIR_SOURCE_HEIGHT).
const OLD_HEIGHT := 1.9034
## Referencias de la cabeza anterior: centro del cráneo, medio ancho sin orejas y altura de las cejas.
const OLD_EAR_X := 0.222
const OLD_BROW_Y := 0.645
## Cuánto abulta el pelo respecto al anterior ya escalado, y cuánto se alarga lo que cuelga.
const VOLUME := 0.80
const HANG := 1.45

var _old: TriangleMesh
var _new: TriangleMesh
var _old_center: Vector3
var _new_center: Vector3
var _scale: Vector3
var _chin := 0.0


## head: puntos y triángulos del cuerpo nuevo; eye: centro del ojo izquierdo.
func _init(p: PackedVector3Array, tris: PackedInt32Array, eye: Vector3) -> void:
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
	var brow := eye.y + 0.020
	_old_center = Vector3(0, OLD_BROW_Y, 0)
	_new_center = Vector3(0, brow, 0)
	var ear_x := 0.0
	var soup := PackedVector3Array()
	for i in tris:
		soup.append(p[i])
	# Ancho del cráneo por encima de las orejas.
	for v in soup:
		if v.y > eye.y + 0.045:
			ear_x = maxf(ear_x, absf(v.x))
	var a := _extents(faces, OLD_BROW_Y, OLD_EAR_X)
	var b := _extents(soup, brow, ear_x)
	_old_center.z = (a.x + a.y) * 0.5
	_new_center.z = (b.x + b.y) * 0.5
	_scale = Vector3(ear_x / OLD_EAR_X, (b.z - brow) / (a.z - OLD_BROW_Y), (b.y - b.x) / (a.y - a.x))
	_chin = eye.y - 0.115
	_old = _solid(faces, OLD_EAR_X, 0.36)
	_new = _solid(soup, ear_x, _chin - 0.08)


## Fondo y frente a la altura y, y lo más alto: (z mínima, z máxima, y máxima).
static func _extents(soup: PackedVector3Array, y: float, ear_x: float) -> Vector3:
	var out := Vector3(INF, -INF, -INF)
	for v in soup:
		out.z = maxf(out.z, v.y)
		if absf(v.y - y) < 0.03 and absf(v.x) < ear_x * 0.5:
			out.x = minf(out.x, v.z)
			out.y = maxf(out.y, v.z)
	return out


## La cabeza sin orejas (aplastadas contra el cráneo) y sin el cuerpo.
static func _solid(soup: PackedVector3Array, ear_x: float, low: float) -> TriangleMesh:
	var kept := PackedVector3Array()
	for t in range(0, soup.size(), 3):
		if minf(soup[t].y, minf(soup[t + 1].y, soup[t + 2].y)) < low:
			continue
		for k in 3:
			var v := soup[t + k]
			kept.append(Vector3(clampf(v.x, -ear_x, ear_x), v.y, v.z))
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(kept)
	return mesh


## Distancia del centro a la superficie en esa dirección (-1 si no hay).
static func _radius(mesh: TriangleMesh, center: Vector3, dir: Vector3) -> float:
	# Desde fuera hacia dentro: la primera es la piel, no el interior de la boca.
	var hit := mesh.intersect_segment(center + dir * 2.0, center)
	return center.distance_to(hit["position"]) if not hit.is_empty() else -1.0


func fit(path: String) -> ArrayMesh:
	var scene := (load(path) as PackedScene).instantiate()
	var out := ArrayMesh.new()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var source := (node as MeshInstance3D).mesh
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in verts.size():
				verts[i] = _map(verts[i])
				norms[i] = (norms[i] / _scale).normalized()
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_TANGENT] = null
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_name(out.get_surface_count() - 1, String(node.name))
			out.surface_set_material(out.get_surface_count() - 1, source.surface_get_material(surface))
	scene.free()
	return out


func _map(v: Vector3) -> Vector3:
	var d := v - _old_center
	var moved := d * _scale
	# A los lados y por detrás el pelo de un adulto baja más respecto a la frente.
	var ahead := clampf(moved.z / maxf(Vector2(moved.x, moved.z).length(), 1e-5), -1.0, 1.0)
	moved.y -= 0.034 * smoothstep(0.085, 0.0, moved.y) * (1.0 - smoothstep(0.25, 0.75, ahead))
	var r := moved.length()
	if r < 1e-5:
		return _new_center
	var dir := moved / r
	var old_r := _radius(_old, _old_center, d.normalized())
	var new_r := _radius(_new, _new_center, dir)
	var fitted := moved
	if old_r > 0.0 and new_r > 0.0:
		var skull := (d.normalized() * old_r * _scale).length()
		fitted = dir * maxf(new_r + (r - skull) * VOLUME, new_r + 0.0015)
	# Por debajo de la barbilla cuelga: sin ajuste al cráneo y algo más largo.
	var low := smoothstep(0.0, -0.05, (_new_center + moved).y - _chin - 0.03)
	var hang := moved
	var from := _chin + 0.03 - _new_center.y
	if hang.y < from:
		hang.y = from + (hang.y - from) * HANG
	return _new_center + fitted.lerp(hang, low)
