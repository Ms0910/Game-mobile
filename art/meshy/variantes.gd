extends SceneTree
## Árboles secos por código, con la corteza del de Meshy (corteza.mjs). No gastan créditos.
## Deja assets/models/arboles/<variante>.res y el material que comparten, corteza.tres.
## Ejecutar: godot --headless --path . -s res://art/meshy/variantes.gd
##
## Para sacar otro árbol: copia una entrada de TREES y cambia la semilla o las medidas (en metros).

const OUT := "res://assets/models/arboles/"
const TEXTURES := "res://assets/textures/arboles/corteza_%s.png"
## Ancho de corteza que cabe en una repetición de la textura.
const BARK := 1.7
## Color que multiplica a la corteza: musgo abajo, y madera de dentro en lo partido.
const MOSS := Color(0.88, 0.94, 0.80)
const INSIDE := Color(1.0, 0.82, 0.66)

## alto y radio: el tronco. lean: hacia dónde se inclina al salir y al subir. twist: cuánto se retuerce.
## ramas: cuántas grandes, su largo, y desde qué parte del tronco (0 a 1) salen. wind: hacia dónde las lleva el viento.
## up: cuánto suben. roots: raíces. broken: el tronco acaba astillado.
const TREES := {
	"arbol_seco_alto": {"seed": 5, "alto": 10.5, "radio": 0.72, "fin": 0.05, "lean": Vector3(0.05, 1, 0.03), "pull": Vector3(0, 1.6, 0), "twist": 0.10,
		"ramas": 9, "largo": 4.6, "desde": 0.40, "wind": Vector3.ZERO, "up": 0.9, "roots": 8},
	"arbol_seco_inclinado": {"seed": 21, "alto": 7.8, "radio": 0.80, "fin": 0.06, "lean": Vector3(0.30, 1, 0.05), "pull": Vector3(1.1, 0.7, 0.0), "twist": 0.09,
		"ramas": 8, "largo": 4.8, "desde": 0.45, "wind": Vector3(1.0, 0.1, 0.1), "up": 0.6, "roots": 9},
	"arbol_seco_roto": {"seed": 8, "alto": 5.6, "radio": 0.95, "fin": 0.56, "lean": Vector3(-0.10, 1, 0.05), "pull": Vector3(0, 2.2, 0), "twist": 0.05,
		"ramas": 5, "largo": 4.4, "desde": 0.45, "wind": Vector3.ZERO, "up": 0.9, "roots": 9, "broken": true},
}

var rng := RandomNumberGenerator.new()
var st: SurfaceTool
var base := 0


func _initialize() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = load(TEXTURES % "color")
	bark.normal_enabled = true
	bark.normal_texture = load(TEXTURES % "relieve")
	bark.normal_scale = 1.6
	bark.roughness = 0.95
	bark.metallic_specular = 0.25
	bark.vertex_color_use_as_albedo = true
	# Lo que queda pegado a la cámara se deshace, para no tapar la vista.
	bark.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	bark.distance_fade_min_distance = 2.0
	bark.distance_fade_max_distance = 4.5
	ResourceSaver.save(bark, OUT + "corteza.tres")
	bark = load(OUT + "corteza.tres")
	var failed := false
	for id: String in TREES:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		base = 0
		rng.seed = TREES[id]["seed"]
		_grow(TREES[id])
		st.generate_normals()
		st.generate_tangents()
		# Las versiones simples para verlo de lejos las calcula Godot.
		var source := ImporterMesh.new()
		source.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, bark)
		source.generate_lods(60.0, 25.0, [])
		var lods := []
		for i in source.get_surface_lod_count(0):
			lods.append("%d (%.3f m)" % [source.get_surface_lod_indices(0, i).size() / 3, source.get_surface_lod_size(0, i)])
		var mesh := source.get_mesh()
		var err := ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)
		failed = failed or err != OK
		print(id, " ", error_string(err), " triángulos ", mesh.surface_get_array_index_len(0) / 3, " de lejos ", lods, " mide ", mesh.get_aabb().size)
	quit(1 if failed else 0)


func _grow(t: Dictionary) -> void:
	var tall: float = t["alto"]
	var thick: float = t["radio"]
	var broken: bool = t.get("broken", false)
	var trunk := _path(Vector3(0, -0.15, 0), (t["lean"] as Vector3).normalized(), tall, 34, t["twist"], t["pull"], 0.06)
	_tube(trunk, thick, t["fin"], 30, 0.10, 0.8, broken, 1.0)
	var from: float = t["desde"]
	var turn := rng.randf() * TAU
	var count: int = t["ramas"]
	for k in count:
		var at := lerpf(from, 0.90 if broken else 0.985, float(k) / maxi(count - 1, 1))
		var i := int(at * (trunk.size() - 1))
		# Ángulo áureo: reparte las ramas alrededor sin que se tapen.
		turn += 2.4 + rng.randf_range(-0.3, 0.3)
		var side := Vector3(cos(turn), 0, sin(turn)) + (t["wind"] as Vector3) * 0.6
		var dir := (side.normalized() + Vector3.UP * float(t["up"]) * rng.randf_range(0.6, 1.2)).normalized()
		var here := lerpf(thick, t["fin"], at)
		# Las de abajo, más largas.
		var length: float = t["largo"] * rng.randf_range(0.75, 1.1) * lerpf(1.1, 0.75, float(k) / count)
		_branch(trunk[i], dir, clampf(here * rng.randf_range(0.5, 0.66), 0.09, 0.34), length, 0, t["wind"], t["up"])
	# Un muñón a media altura.
	var stub := int(from * 0.8 * (trunk.size() - 1))
	_tube(_path(trunk[stub], Vector3(cos(turn + 1.0), 0.5, sin(turn + 1.0)).normalized(), thick * 1.9, 6, 0.1, Vector3.ZERO), thick * 0.30, thick * 0.12, 9, 0.12)
	var roots: int = t["roots"]
	for k in roots:
		var a := TAU * k / roots + rng.randf_range(-0.25, 0.25)
		var o := Vector3(cos(a), 0, sin(a))
		var pts := _path(o * thick * 0.7, o, thick * rng.randf_range(2.3, 4.0), 12, 0.17, Vector3.ZERO)
		for i in pts.size():
			var f := float(i) / (pts.size() - 1)
			pts[i].y = lerpf(thick * 0.72, -0.12, pow(f, 0.6)) + sin(f * 8.0 + k) * 0.04
		_tube(pts, thick * rng.randf_range(0.34, 0.46), 0.03, 9, 0.12, 0.0, false, 1.0)


func _rv() -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))


## Camino retorcido: gira poco a poco y de vez en cuando hace un codo.
func _path(p: Vector3, d: Vector3, length: float, steps: int, wander: float, pull: Vector3, kink := 0.12) -> PackedVector3Array:
	var out := PackedVector3Array([p])
	var bend := _rv() * wander
	for i in steps:
		bend = bend.lerp(_rv() * wander, 0.35)
		if rng.randf() < kink:
			bend += _rv() * wander * 2.2
		d = (d + bend + pull / steps).normalized()
		p += d * length / steps
		out.append(p)
	return out


func _branch(p: Vector3, d: Vector3, r: float, length: float, level: int, wind: Vector3, up: float) -> void:
	var steps: int = [16, 11, 6][level]
	var wander: float = [0.27, 0.32, 0.36][level]
	var seg: int = [10, 7, 3][level]
	var pull := Vector3(d.x, up * (0.9 if level == 0 else 0.4), d.z) * 0.9 + wind
	var pts := _path(p, d, length, steps, wander, pull)
	_tube(pts, r, r * 0.10 if level < 2 else 0.007, seg, 0.09, 0.30 if level < 2 else 0.0)
	if level == 2:
		return
	var kids: int = [4, 4][level]
	for k in kids:
		var t := lerpf(0.26, 0.93, (k + rng.randf() * 0.6) / kids)
		var i := clampi(int(t * steps), 1, steps - 1)
		var along := (pts[i + 1] - pts[i]).normalized()
		var side := along.cross(_rv()).normalized()
		var dir := (along * 0.55 + side + Vector3.UP * 0.15 + wind * 0.3).normalized()
		_branch(pts[i], dir, maxf(lerpf(r, r * 0.10, t) * 0.74, 0.024), length * rng.randf_range(0.38, 0.6) * (1.15 - t * 0.5), level + 1, wind, up)


## Tubo a lo largo de pts. flare: lo que se ensancha al arrancar. broken: acaba en astillas y se ve el hueco de dentro.
func _tube(pts: PackedVector3Array, r0: float, r1: float, seg: int, lobes: float, flare := 0.0, broken := false, moss := 0.0) -> void:
	var n := pts.size()
	var up := Vector3.FORWARD if absf((pts[1] - pts[0]).normalized().z) < 0.9 else Vector3.RIGHT
	var ph := rng.randf() * TAU
	var around := TAU * r0
	var repeats := maxf(1.0, roundf(around / BARK))
	# La corteza no se estira: lo que mide una repetición a lo ancho lo mide a lo largo.
	var tile := maxf(around / repeats, 0.4)
	var dist := 0.0
	var rim := PackedVector3Array()
	var dir := Vector3.UP
	# Nudos del tronco: bultos (y algún hundido) repartidos.
	var knots := []
	if moss > 0.0 and seg > 20:
		for i in 9:
			knots.append([rng.randf() * TAU, rng.randf_range(1.0, 6.0), rng.randf_range(-0.16, 0.30), rng.randf_range(0.25, 0.5)])
	for i in n:
		var t := float(i) / (n - 1)
		dir = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := up.cross(dir).normalized()
		up = dir.cross(x)
		if i > 0:
			dist += pts[i].distance_to(pts[i - 1])
		var r := lerpf(r0, r1, t)
		# Las ramas nacen cerradas dentro del tronco y se ensanchan al salir.
		if flare > 0.0 and moss == 0.0:
			r *= lerpf(0.35, 1.0, smoothstep(0.0, r0 * 1.2, dist))
		for s in seg + 1:
			var a := TAU * s / seg
			var tw := a + dist * 0.7
			var k := 1.0 + lobes * (sin(tw * 3 + ph) + 0.6 * sin(tw * 5 - ph * 2.0 + dist) + 0.35 * sin(tw * 9 + ph))
			k += flare * exp(-dist * (1.1 if moss > 0.0 else 1.0) / r0) * (1.0 + (0.5 * sin(a * 6 + ph) if moss > 0.0 else 0.0))
			for knot: Array in knots:
				k += knot[2] * exp(-(pow(angle_difference(a, knot[0]) * 1.6, 2.0) + pow((dist - knot[1]) / knot[3], 2.0)))
			var v := pts[i] + (x * cos(a) + up * sin(a)) * r * k
			if broken:
				# Astillas: picos de distinta altura en el último tramo, más altos por un lado.
				var spike := 0.9 + 0.85 * sin(a + ph) + 0.35 * sin(a * 3.0 + 1.0) + 0.32 * sin(a * 7.0 + ph)
				v += dir * spike * smoothstep(0.80, 1.0, t) * r0 * 0.9
				if i == n - 1:
					rim.append(v)
			st.set_color(Color.WHITE.lerp(MOSS, clampf(moss * exp(-v.y * 0.55), 0, 1)))
			st.set_uv(Vector2(float(s) / seg * repeats, dist / tile))
			st.add_vertex(v)
	_faces(n, seg)
	if broken:
		# Por dentro: del borde astillado hacia un fondo oscuro.
		for ring in 3:
			for s in seg + 1:
				var deep := pts[n - 1] - dir * r0 * 0.6 * ring
				st.set_color(INSIDE if ring == 0 else INSIDE * 0.2)
				st.set_uv(Vector2(float(s) / seg * repeats, ring * 0.4))
				st.add_vertex(rim[s] if ring == 0 else deep + (rim[s] - pts[n - 1]).slide(dir) * (0.72 if ring == 1 else 0.02))
		_faces(3, seg)


func _faces(rings: int, seg: int) -> void:
	for i in rings - 1:
		for s in seg:
			var q := base + i * (seg + 1) + s
			for o in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]:
				st.add_index(o)
	base += rings * (seg + 1)
