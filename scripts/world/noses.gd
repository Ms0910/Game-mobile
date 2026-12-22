class_name Noses
extends RefCounted
## Narices del protagonista. Como las cejas (Brows), se construyen en el juego sobre la piel de
## la cara: cada una es un trozo de piel levantado con la forma de la nariz (puente, punta,
## aletas y los orificios por debajo) que en el borde vuelve a quedar a ras. Así no se ve dónde
## empieza, ni parece una bola pegada, y los poros y las pecas siguen de la mejilla a la nariz
## (el shader de la piel los proyecta desde la posición).
##
## Para añadir un estilo basta con una entrada en STYLES y su nombre en HeroModel.NOSE_STYLES.

## Medidas en metros desde el centro de la cara (Brows.FACE_CENTER), x para un lado:
## - tip: altura de la punta, y cuánto sale. tip_r: radio de la punta (ancho y alto).
## - wing: dónde está el centro de cada aleta (x, y), cuánto sale y su radio.
## - bridge: cuánto sale el puente arriba, su medio ancho y hasta qué altura llega.
## - hole: tamaño de los orificios (0 = no se ven).
const STYLES := {
	"boton": {"tip": Vector2(-0.018, 0.0205), "tip_r": Vector2(0.0175, 0.0160),
		"wing": Vector2(0.0155, -0.0245), "wing_out": 0.0105, "wing_r": 0.0085,
		"bridge": Vector3(0.0065, 0.0095, 0.040), "hole": 0.0042},
	## Más estrecha, con la punta hacia arriba y los orificios algo más a la vista.
	"respingona": {"tip": Vector2(-0.013, 0.0235), "tip_r": Vector2(0.0145, 0.0140),
		"wing": Vector2(0.0130, -0.0215), "wing_out": 0.0100, "wing_r": 0.0080,
		"bridge": Vector3(0.0050, 0.0080, 0.038), "hole": 0.0046},
	"ancha": {"tip": Vector2(-0.019, 0.0205), "tip_r": Vector2(0.0215, 0.0165),
		"wing": Vector2(0.0215, -0.0245), "wing_out": 0.0125, "wing_r": 0.0105,
		"bridge": Vector3(0.0060, 0.0125, 0.036), "hole": 0.0050},
}
## Trozo de cara que ocupa: medio ancho, y desde y hasta qué altura; y sus divisiones.
const HALF_WIDTH := 0.044
const BOTTOM := -0.052
const TOP := 0.052
const COLUMNS := 44
const ROWS := 52
## Lo que se separa de la piel en el borde, para que no parpadeen una con otra.
const LIFT := 0.0004
## Y lo que se separa de más hacia dentro: la piel de debajo tiene más detalle que la rejilla y
## asomaría en bultitos.
const LIFT_IN := 0.0011


## Malla de la nariz del estilo dado, en las coordenadas de la lámina de la cara. skin: las
## cejas, que saben dónde está la piel. uv: punto de la textura del cuerpo con su color.
## zones: las zonas de la piel en un punto (HeroModel._face_zones).
static func build(style: String, skin: Brows, uv: Vector2, zones: Callable) -> ArrayMesh:
	var cfg: Dictionary = STYLES[style]
	var verts := PackedVector3Array()
	# Sin lo que se separa de la piel, para que ese escalón no cuente en las normales.
	var shape := PackedVector3Array()
	var outward := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var row := COLUMNS + 1
	var base := _skin_grid(skin)
	for j in ROWS + 1:
		for i in row:
			var p := Vector2(lerpf(-HALF_WIDTH, HALF_WIDTH, float(i) / COLUMNS), lerpf(BOTTOM, TOP, float(j) / ROWS))
			var normal: Vector3 = base[1][j * row + i]
			var at: Vector3 = base[0][j * row + i] + Vector3.BACK * _height(cfg, p)
			shape.append(at)
			verts.append(at + normal * (LIFT + LIFT_IN * _edge(p)))
			outward.append(normal)
			uvs.append(uv)
			var zone: Vector3 = zones.call(at)
			# Los orificios y el pliegue de las aletas, a oscuras (alfa: sombra de los pliegues).
			colors.append(Color(zone.x, zone.y, zone.z, _shade(cfg, p)))
	for j in ROWS:
		for i in COLUMNS:
			var a := j * row + i
			for tri in [[a, a + 1, a + row], [a + 1, a + row + 1, a + row]]:
				Brows._add_triangle(indices, verts, outward, tri[0], tri[1], tri[2])
	# Normales suaves; en el borde, las de la piel, para que no se vea dónde empieza.
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, indices.size(), 3):
		var a := shape[indices[i]]
		var n := (shape[indices[i + 2]] - a).cross(shape[indices[i + 1]] - a)
		for k in 3:
			normals[indices[i + k]] += n
	for i in normals.size():
		var u := float(i % row) / COLUMNS
		var v := float(i / row) / ROWS
		var inside := smoothstep(0.0, 0.14, minf(minf(u, 1.0 - u), minf(v, 1.0 - v)))
		normals[i] = outward[i].lerp(normals[i].normalized(), inside).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## La piel en cada punto de la rejilla: [posiciones, normales]. La lámina tiene alguna rendija
## donde no hay piel: ahí se pone la media de los puntos de alrededor.
static func _skin_grid(skin: Brows) -> Array:
	var row := COLUMNS + 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var missing := []
	for j in ROWS + 1:
		for i in row:
			var hit := skin.skin_at(Vector2(lerpf(-HALF_WIDTH, HALF_WIDTH, float(i) / COLUMNS), lerpf(BOTTOM, TOP, float(j) / ROWS)))
			if (hit[0] as Vector3).z <= 0.0:
				missing.append(points.size())
			points.append(hit[0])
			normals.append(hit[1])
	for index in missing:
		var z := 0.0
		var normal := Vector3.ZERO
		var count := 0
		for step in [-1, 1, -row, row, -row - 1, -row + 1, row - 1, row + 1]:
			var other: int = index + step
			if other >= 0 and other < points.size() and points[other].z > 0.0 and absi(other % row - index % row) <= 1:
				z += points[other].z
				normal += normals[other]
				count += 1
		if count > 0:
			points[index].z = z / count
			normals[index] = normal.normalized()
	return [points, normals]


## Cuánto sale la nariz en el punto p.
static func _height(cfg: Dictionary, p: Vector2) -> float:
	var ax := absf(p.x)
	var tip: Vector2 = cfg["tip"]
	var tip_r: Vector2 = cfg["tip_r"]
	# Punta: redonda, con la parte de abajo más corta que la de arriba.
	var dy := p.y - tip.x
	var h := tip.y * _dome(Vector2(ax / tip_r.x, dy / (tip_r.y * (1.25 if dy > 0.0 else 0.95))))
	# Puente: de la punta a entre las cejas, cada vez más bajo.
	var bridge: Vector3 = cfg["bridge"]
	var t := clampf((p.y - tip.x) / (bridge.z - tip.x), 0.0, 1.0)
	var ridge := lerpf(tip.y * 0.74, bridge.x, smoothstep(0.0, 0.75, t)) * (1.0 - smoothstep(0.55, 1.0, t))
	var side := ax / lerpf(tip_r.x * 0.95, bridge.y, smoothstep(0.0, 0.5, t))
	h = _smooth_max(h, ridge * exp(-side * side * 1.3) * smoothstep(-0.35, 0.05, (p.y - tip.x) / tip_r.y), 0.004)
	# Aletas.
	var wing: Vector2 = cfg["wing"]
	var wing_r: float = cfg["wing_r"]
	h = _smooth_max(h, float(cfg["wing_out"]) * _dome((Vector2(ax, p.y) - wing) / Vector2(wing_r, wing_r * 1.1)), 0.0025)
	# Orificios: hundidos en la parte de abajo.
	h -= 0.006 * _hole(cfg, p) * smoothstep(0.0, 0.006, h)
	return maxf(h, 0.0) * _edge(p)


## Sombra de los pliegues: 1 al aire, menos en los orificios y alrededor de las aletas.
static func _shade(cfg: Dictionary, p: Vector2) -> float:
	var wing: Vector2 = cfg["wing"]
	var d := (Vector2(absf(p.x), p.y) - wing).length() / float(cfg["wing_r"])
	var fold := exp(-pow((d - 1.25) / 0.30, 2.0)) * smoothstep(wing.x * 0.8, wing.x * 1.3, absf(p.x))
	return clampf(1.0 - 0.30 * fold - 0.85 * _hole(cfg, p), 0.0, 1.0)


static func _hole(cfg: Dictionary, p: Vector2) -> float:
	var size: float = cfg["hole"]
	if size <= 0.0:
		return 0.0
	var wing: Vector2 = cfg["wing"]
	var d := (Vector2(absf(p.x), p.y) - Vector2(wing.x * 0.56, wing.y - 0.0065)) / Vector2(size, size * 0.62)
	return exp(-d.length_squared())


## Cúpula suave: 1 en el centro, 0 a partir de ~1,6 radios.
static func _dome(d: Vector2) -> float:
	var r := d.length_squared()
	return exp(-r * 0.9 - r * r * 0.25)


static func _smooth_max(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


## 1 dentro y 0 en el borde del trozo.
static func _edge(p: Vector2) -> float:
	return (1.0 - smoothstep(HALF_WIDTH * 0.72, HALF_WIDTH * 0.97, absf(p.x))) \
			* smoothstep(BOTTOM, BOTTOM * 0.82, p.y) * (1.0 - smoothstep(TOP * 0.75, TOP * 0.97, p.y))
