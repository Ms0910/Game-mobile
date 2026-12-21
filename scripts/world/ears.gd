class_name Ears
extends RefCounted
## Orejas de elfo del protagonista. Las humanas son parte de la malla del cuerpo; las de
## elfo son una pieza que tapa la parte de arriba de la oreja humana y la alarga hacia
## arriba y hacia atrás hasta acabar en punta: el borde de delante y el de detrás siguen
## los de la oreja humana. La cara de fuera es cóncava (el borde se curva hacia fuera, como
## el de una oreja, y el hueco queda en sombra) y usa la piel del cuerpo, así que sale del
## mismo color.
##
## Medidas en las coordenadas del OBJ en T-pose (metros, Y arriba, la cara mira a +Z), las
## mismas que la cara y el pelo, para la oreja derecha mirando de frente (x > 0); la otra es
## su reflejo. El borde de la humana va de y = 0,54 a 0,66 y de z = -0,056 (detrás) a 0
## (delante), con la cara de fuera en x ≈ 0,23–0,27; delante de él, la oreja llega a z ≈ 0,04.

## Estilos, en (z, y): inicio y punto de control del borde de delante y del de detrás (la
## curva acaba en la punta); la punta (x, y, z); dónde está la oreja en x al empezar;
## medio grosor en la base; y cuánto se curva el borde hacia fuera.
const STYLES := {
	"puntiagudas": {"front": [Vector2(0.018, 0.622), Vector2(0.000, 0.688)],
		"back": [Vector2(-0.058, 0.578), Vector2(-0.068, 0.650)],
		"tip": Vector3(0.318, 0.728, -0.058), "x": 0.253, "thick": 0.014, "cup": 0.007},
	"elfo": {"front": [Vector2(0.018, 0.622), Vector2(0.002, 0.720)],
		"back": [Vector2(-0.058, 0.578), Vector2(-0.076, 0.672)],
		"tip": Vector3(0.372, 0.800, -0.085), "x": 0.253, "thick": 0.014, "cup": 0.008},
}
const ALONG := 22
const AROUND := 16


## Malla con las dos orejas del estilo dado. skin_uv: punto de piel de la textura del
## cuerpo (todas las caras lo usan, como las narices). El color de los vértices oscurece el
## hueco de la oreja.
static func build(style: String, skin_uv: Vector2) -> ArrayMesh:
	var cfg: Dictionary = STYLES[style]
	var tip: Vector3 = cfg["tip"]
	var verts := PackedVector3Array()
	var outward := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for side in [1.0, -1.0]:
		var mirror := Vector3(side, 1.0, 1.0)
		var base := verts.size()
		for i in ALONG:
			var t := float(i) / ALONG
			var f := _edge(cfg["front"], tip, t)
			var b := _edge(cfg["back"], tip, t)
			var mid := (f + b) * 0.5
			var half := (f - b).length() * 0.5
			var across := Vector3(0.0, (f - b).y, (f - b).x).normalized()
			var xc := lerpf(cfg["x"], tip.x, pow(t, 1.4))
			var center := Vector3(xc, mid.y, mid.x)
			var d: float = cfg["thick"] * pow(1.0 - t, 0.8) + 0.0008
			var cup: float = cfg["cup"] * pow(1.0 - t, 0.7)
			for j in AROUND:
				var u := TAU * float(j) / AROUND
				var cu := cos(u)
				var su := sin(u)
				var p := center + across * half * cu + Vector3.RIGHT * (d * su + cup * (cu * cu - 0.5))
				verts.append(p * mirror)
				outward.append(((p - center) * mirror).normalized())
				# Hueco de la cara de fuera en sombra.
				var hollow := maxf(su, 0.0) * (1.0 - cu * cu) * (1.0 - t)
				var shade := 1.0 - 0.28 * hollow
				colors.append(Color(shade, shade * 0.97, shade * 0.97))
		var tip_index := verts.size()
		verts.append(tip * mirror)
		outward.append(Vector3(0.2 * side, 0.7, -0.3).normalized())
		colors.append(Color.WHITE)
		for i in ALONG - 1:
			for j in AROUND:
				var a := base + i * AROUND + j
				var b := base + i * AROUND + (j + 1) % AROUND
				var c := a + AROUND
				var e := b + AROUND
				_add_triangle(indices, verts, outward, a, c, b)
				_add_triangle(indices, verts, outward, b, c, e)
		var last := base + (ALONG - 1) * AROUND
		for j in AROUND:
			_add_triangle(indices, verts, outward, last + j, tip_index, last + (j + 1) % AROUND)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, indices.size(), 3):
		var a := verts[indices[i]]
		var n := (verts[indices[i + 2]] - a).cross(verts[indices[i + 1]] - a)
		for k in 3:
			normals[indices[i + k]] += n
	var uvs := PackedVector2Array()
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 1e-12 else outward[i]
		uvs.append(skin_uv)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Punto (z, y) de un borde en t (0 abajo, 1 punta): Bézier cuadrática que acaba en la punta.
static func _edge(points: Array, tip: Vector3, t: float) -> Vector2:
	var a: Vector2 = points[0]
	var k: Vector2 = points[1]
	var b := Vector2(tip.z, tip.y)
	return a.lerp(k, t).lerp(k.lerp(b, t), t)


## Añade el triángulo con el lado de delante hacia fuera (en Godot, horario visto de frente).
static func _add_triangle(indices: PackedInt32Array, verts: PackedVector3Array,
		outward: PackedVector3Array, a: int, b: int, c: int) -> void:
	var n := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	if n.dot(outward[a] + outward[b] + outward[c]) > 0.0:
		var swap := b
		b = c
		c = swap
	indices.append_array([a, b, c])
