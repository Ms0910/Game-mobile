class_name Scenery
extends Node3D
## Árboles, rocas, tumbas y hierba del mapa. Los reparte por zonas al empezar, siempre igual, y los junta por casillas
## para dibujarlos deprisa. Solo se choca con lo que está cerca del jugador, y la hierba crece a su alrededor.

## A quién siguen la hierba y los choques.
var follow: Node3D

const DIR := "res://assets/models/"
## Modelos: «solid», radio con el que se choca; «crown», radio de la copa; «size», entre qué tamaños sale.
const KINDS := {
	"pino": {"path": "entorno/abeto", "solid": 0.4, "crown": 2.9, "size": Vector2(0.75, 1.35)},
	"pino_alto": {"path": "entorno/pino_alto", "solid": 0.5, "crown": 4.4, "size": Vector2(0.8, 1.2)},
	"hojas": {"path": "entorno/frondoso", "solid": 0.5, "crown": 3.9, "size": Vector2(0.8, 1.3)},
	"sauce": {"path": "entorno/sauce", "solid": 0.7, "crown": 5.0, "size": Vector2(0.75, 1.1)},
	"seco": {"path": "arboles/arbol_seco", "solid": 1.0, "size": Vector2(0.75, 1.1)},
	"seco_alto": {"path": "arboles/arbol_seco_alto", "solid": 0.9, "size": Vector2(0.75, 1.15)},
	"seco_inclinado": {"path": "arboles/arbol_seco_inclinado", "solid": 0.9, "size": Vector2(0.75, 1.1)},
	"seco_roto": {"path": "arboles/arbol_seco_roto", "solid": 1.0, "size": Vector2(0.7, 1.1)},
	"seco_viejo": {"path": "entorno/arbol_viejo", "solid": 1.25, "size": Vector2(0.75, 1.1)},
	"roca": {"path": "entorno/roca", "solid": 0.95, "size": Vector2(0.35, 1.7)},
	"lapida": {"path": "plantas/lapida", "solid": 0.35, "size": Vector2(0.9, 1.25)},
	"cruz": {"path": "plantas/cruz", "solid": 0.25, "size": Vector2(0.9, 1.3)},
	"farol": {"path": "entorno/farola", "solid": 0.25, "size": Vector2(1.0, 1.0)},
	"velas": {"path": "luces/velas", "solid": 0.0, "size": Vector2(1.0, 1.0)},
	"setas": {"path": "entorno/setas", "solid": 0.0, "size": Vector2(0.7, 2.0)},
	"brasero": {"path": "luces/brasero", "solid": 0.4, "size": Vector2(1.0, 1.0)},
}
## Los que tienen copa y dan sombra al suelo de debajo.
const LEAFY := ["pino", "pino_alto", "hojas", "sauce"]
## Dónde cuelga el farolillo de la farola, visto desde su pie: hacia el camino y hacia arriba.
const LANTERN := Vector2(0.85, 2.52)
## Por zona: cuántas casillas de SPACING tienen algo, qué puede ser (y cuánto de cada cosa), y el tono de las plantas.
const PLANTING := [
	{"fill": 0.13, "kinds": {"pino": 2.0, "pino_alto": 1.0, "hojas": 4.0, "roca": 0.7}, "tone": Color(0.92, 0.88, 0.62), "grass": 1.0, "tall": 0.9, "blade": Color(0.86, 0.90, 0.50)},
	{"fill": 0.40, "kinds": {"pino": 4.0, "pino_alto": 2.0, "hojas": 2.0, "roca": 0.5}, "tone": Color(0.76, 0.72, 0.62), "grass": 0.6, "tall": 1.1, "blade": Color(0.60, 0.60, 0.40)},
	{"fill": 0.17, "kinds": {"hojas": 0.8, "pino": 0.6, "sauce": 1.4, "seco_inclinado": 0.5, "seco_roto": 0.3, "roca": 0.5}, "tone": Color(0.62, 0.50, 0.40), "grass": 0.7, "tall": 1.9, "blade": Color(0.56, 0.48, 0.30)},
	{"fill": 0.15, "kinds": {"seco": 1.6, "seco_alto": 1.6, "seco_viejo": 1.5, "seco_inclinado": 1.3, "seco_roto": 1.2, "roca": 0.5, "lapida": 0.7, "cruz": 0.4}, "tone": Color(0.85, 0.85, 0.95), "grass": 0.32, "tall": 1.0, "blade": Color(0.40, 0.36, 0.40)},
	{"fill": 0.08, "kinds": {"seco_alto": 1.5, "seco_inclinado": 1.0, "seco_roto": 2.0, "roca": 2.5}, "tone": Color(0.32, 0.29, 0.30), "grass": 0.05, "tall": 0.8, "blade": Color(0.16, 0.13, 0.13)},
]
## Matas sueltas entre la hierba: el modelo, y por zona cuántas caben en cada parcela (de media) y su tono.
const LOOSE := {
	"mata_hojas": [[0.8, Color(0.80, 0.85, 0.55)], [0.9, Color(0.55, 0.62, 0.42)], [0.7, Color(0.50, 0.50, 0.34)], [0.0, Color.WHITE], [0.0, Color.WHITE]],
	"mata_espigas": [[1.2, Color(0.85, 0.82, 0.55)], [0.4, Color(0.60, 0.60, 0.42)], [0.8, Color(0.58, 0.50, 0.34)], [0.0, Color.WHITE], [0.0, Color.WHITE]],
	"hierba_alta": [[0.5, Color(0.90, 0.88, 0.62)], [0.8, Color(0.66, 0.66, 0.46)], [2.6, Color(0.66, 0.56, 0.38)], [0.9, Color(0.52, 0.48, 0.50)], [0.0, Color.WHITE]],
}
## Faroles del camino: cada cuántos metros, a qué distancia del centro, y su luz en el mundo de los vivos y en el de los muertos.
const LANTERN_EVERY := 38.0
const LANTERN_OFF := 3.7
const WARM := Color(1.0, 0.60, 0.26)
const GHOST := Color(0.32, 0.72, 1.0)
const EMBER := Color(1.0, 0.42, 0.13)
## Setas que brillan al pie de los árboles, por zona: en qué parte de ellos y de qué colores.
const MUSHROOMS := [
	[0.0, []],
	[0.10, [Color(0.25, 0.85, 0.75), Color(0.45, 0.65, 1.0)]],
	[0.55, [Color(0.25, 0.90, 0.70), Color(0.30, 0.75, 1.0)]],
	[0.30, [Color(0.62, 0.38, 1.0), Color(0.36, 0.60, 1.0)]],
	[0.0, []],
]
## Mapa de luz y sombra del suelo: puntos por metro y la luz más fuerte que cabe.
const PAINT_MOST := 2.0
const SPACING := 6.0
## Lado de las casillas en las que se juntan, y hasta dónde se dibujan.
const CELL := 32.0
const FAR := 260.0
## Hierba: lado de cada parcela y matas en cada una. Hasta dónde llega lo dice la calidad (Settings).
const PATCH := 8.0
const TUFTS := 90
## Capa de choque de lo que no deja ver a la cámara.
const CAMERA_LAYER := 2

## Por casilla, lo que hay plantado: [punto, radio con el que se choca, qué es, Transform3D].
var things := {}
## Todo lo que da luz, para Lamps.
var lamps: Array[Dictionary] = []
## Luz de las lámparas (color) y sombra al pie de las cosas (alfa) pintadas en el suelo.
var light_map: ImageTexture
var _bodies := {}
var _patches := {}
var _pending: Array[Vector2i] = []
## Hasta dónde llega la hierba ahora (m).
var _grass_far := 0.0
var _here := Vector2i(99999, 0)
var _grass: Mesh
var count := 0
var _samples: Node3D
var _warm := 4


func _ready() -> void:
	_grass = load(DIR + "plantas/hierba.res")
	var groups := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var area := GameData.BOUNDS
	for j in int(area.size.y / SPACING):
		for i in int(area.size.x / SPACING):
			var x := area.position.x + (i + rng.randf_range(0.1, 0.9)) * SPACING
			var z := area.position.y + (j + rng.randf_range(0.1, 0.9)) * SPACING
			# Se tiran siempre los mismos dados, salga algo o no: así tocar una zona no cambia las demás.
			var dice := [rng.randf(), rng.randf(), rng.randf(), rng.randf(), rng.randf()]
			_plant(groups, x, z, dice)
	_graveyard(groups, rng)
	_banks(groups)
	_light_up(groups)
	_paint_light()
	for key: Array in groups:
		_batch(key[0], groups[key])
	_warm_up()


func _plant(groups: Dictionary, x: float, z: float, dice: Array) -> void:
	if GameData.CLEARING.grow(2.5).has_point(Vector2(x, z)):
		return
	for fire: Dictionary in GameData.CAMPFIRES:
		if Vector2(x, z).distance_to(fire["at"]) < fire["clear"]:
			return
	var paint := Terrain.paint(x, z)
	var zone := clampi(roundi(paint.b * 4.0 + (dice[4] - 0.5) * 0.5), 0, 4)
	var plan: Dictionary = PLANTING[zone]
	if dice[0] > plan["fill"] or paint.g > 0.3 or Terrain.slope(x, z).length() > 0.85:
		return
	var id := _pick(plan["kinds"], dice[1])
	var kind: Dictionary = KINDS[id]
	var size := lerpf(kind["size"].x, kind["size"].y, dice[2])
	# El camino queda libre, contando el grosor.
	if absf(x - Terrain.road_x(z)) < 5.0 + float(kind.get("crown", kind["solid"])) * size:
		return
	var h := Terrain.height(x, z)
	if zone == 2 and h < Terrain.WATER - 0.25 or Stream.at(x, z).x < 1.2 + float(kind["solid"]) * size:
		return
	var tone: Color = plan["tone"]
	if id == "roca":
		tone = Color(1.0, 1.0, 1.0).lerp(Color(0.80, 0.70, 0.68), zone / 4.0)
	elif id == "sauce":
		tone = Color(0.50, 0.44, 0.36)
	tone *= lerpf(0.82, 1.12, dice[4])
	# El alfa es el color que conserva: el musgo se pierde camino de la Tierra Quemada.
	tone.a = 1.0 - clampf((zone - 1) / 3.0, 0.0, 1.0) if id == "roca" else 1.0
	_add(groups, id, Vector3(x, h, z), dice[3] * TAU, size, tone)


func _pick(kinds: Dictionary, dice: float) -> String:
	var total := 0.0
	for id: String in kinds:
		total += kinds[id]
	var left := dice * total
	for id: String in kinds:
		left -= kinds[id]
		if left <= 0.0:
			return id
	return kinds.keys()[0]


func _add(groups: Dictionary, id: String, at: Vector3, turn: float, size: float, tone: Color) -> void:
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	var key := [id, cell]
	if not groups.has(key):
		groups[key] = []
	var basis := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
	if id in ["lapida", "cruz"]:
		# Vencidas por los años.
		basis = Basis(Vector3(cos(turn * 3.0), 0, sin(turn * 5.0)).normalized(), 0.16 * sin(turn * 7.0)) * basis
	groups[key].append([Transform3D(basis, at), tone])
	if not things.has(cell):
		things[cell] = []
	things[cell].append([at, float(KINDS[id]["solid"]) * size, id, Transform3D(basis, at)])
	count += 1


## El cementerio: filas de tumbas a los lados, dejando paso por el medio.
func _graveyard(groups: Dictionary, rng: RandomNumberGenerator) -> void:
	var place: Dictionary = GameData.PLACES[0]
	var center: Vector2 = place["at"]
	var radius: float = place["radius"]
	for row in range(-6, 7):
		for column in range(-6, 7):
			var at := center + Vector2(column * 3.3 + rng.randf_range(-0.4, 0.4), row * 3.4 + rng.randf_range(-0.4, 0.4))
			if at.distance_to(center) > radius - 1.5 or absi(column) == 0 or absf(at.x - Terrain.road_x(at.y)) < 4.5 or rng.randf() < 0.18:
				continue
			_add(groups, "cruz" if rng.randf() < 0.3 else "lapida", Terrain.on_ground(Vector3(at.x, 0, at.y)), rng.randf_range(-0.16, 0.16), rng.randf_range(0.95, 1.3), Color(0.68, 0.76, 0.86))
	for i in 9:
		var a := i * TAU / 9.0 + 0.3
		var at := center + Vector2(cos(a), sin(a)) * (radius + 3.0)
		if absf(at.x - Terrain.road_x(at.y)) > 6.0:
			_add(groups, ["seco", "seco_inclinado", "seco_roto", "seco_alto"][i % 4], Terrain.on_ground(Vector3(at.x, 0, at.y)), a * 5.0, rng.randf_range(0.8, 1.0), PLANTING[3]["tone"])


## Piedras a la orilla del arroyo, más grandes donde nace.
func _banks(groups: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in Stream.COURSE.size() - 1:
		var a: Array = Stream.COURSE[i]
		var b: Array = Stream.COURSE[i + 1]
		var way: Vector2 = (b[0] - a[0]).normalized()
		for side: float in [-1.0, 1.0]:
			for t: float in [0.1, 0.45, 0.8]:
				var size := rng.randf_range(0.22, 0.5) * (1.7 if i == 0 else 1.0)
				var at: Vector2 = a[0].lerp(b[0], t + rng.randf_range(-0.1, 0.1)) + way.orthogonal() * side * (lerpf(a[2], b[2], t) + rng.randf_range(-0.1, 0.9))
				if absf(at.x - Terrain.road_x(at.y)) > 6.5:
					_add(groups, "roca", Terrain.on_ground(Vector3(at.x, 0, at.y), -0.12 * size), rng.randf() * TAU, size, Color(0.8, 0.8, 0.8) * rng.randf_range(0.85, 1.1))


## Faroles junto al camino, velas en las tumbas, setas al pie de los árboles y braseros en la Tierra Quemada.
func _light_up(groups: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var z: float = GameData.ZONES[0]["to"] + 30.0
	var side := 1.0
	while z > GameData.PLACES[1]["at"].y + 30.0:
		var x := Terrain.road_x(z)
		# De lado al camino, vaya por donde vaya.
		var way := Vector2(Terrain.road_x(z - 1.0) - x, -1.0).normalized()
		var at := Terrain.on_ground(Vector3(x - way.y * side * LANTERN_OFF, 0, z + way.x * side * LANTERN_OFF))
		var zone := roundi(Terrain.zone_at(at))
		if zone == 4:
			_brazier(groups, at)
		else:
			var to_road := Vector3(x - at.x, 0, z - at.z).normalized()
			var turn := atan2(-to_road.z, to_road.x)
			var tone := GHOST if zone == 3 else WARM
			_add(groups, "farol", at, turn, 1.0, tone)
			_shine(at + to_road * LANTERN.x + Vector3(0, LANTERN.y, 0), tone, 8.0, 1.3, 1.5)
		z -= LANTERN_EVERY
		side = -side
	var graves: Array[Vector3] = []
	var trees: Array = []
	for cell: Array in things.values():
		for thing: Array in cell:
			if thing[2] in ["lapida", "cruz"]:
				graves.append(thing[0])
			elif thing[2] != "roca" and thing[2] != "farol" and thing[2] != "brasero":
				trees.append(thing)
	for grave in graves:
		if rng.randf() < 0.34:
			var at := Terrain.on_ground(grave + Vector3(rng.randf_range(-0.15, 0.15), 0, 0.34))
			_add(groups, "velas", at, rng.randf() * TAU, 1.0, Color.WHITE)
			_shine(at + Vector3(0, 0.3, 0), WARM, 3.4, 0.9, 0.55)
	for tree: Array in trees:
		var dice := [rng.randf(), rng.randf(), rng.randf(), rng.randf()]
		var zone := roundi(Terrain.zone_at(tree[0]))
		if dice[0] > MUSHROOMS[zone][0]:
			continue
		var tones: Array = MUSHROOMS[zone][1]
		var tone: Color = tones[int(dice[1] * tones.size()) % tones.size()]
		var size := lerpf(0.7, 2.0, dice[2] * dice[2])
		var out: Vector3 = Vector3(cos(dice[3] * TAU), 0, sin(dice[3] * TAU)) * (tree[1] + 0.35 + 0.25 * size)
		var at := Terrain.on_ground(tree[0] as Vector3 + out)
		if zone == 2 and at.y < Terrain.WATER:
			continue
		_add(groups, "setas", at, dice[3] * 9.0, size, tone)
		_shine(at + Vector3(0, 0.45 * size, 0), tone, 2.6 + 1.6 * size, 0.75, 0.9 * size)
	var last: Dictionary = GameData.PLACES[1]
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		_brazier(groups, Terrain.on_ground(Vector3(last["at"].x + cos(a) * 22.0, 0, last["at"].y + sin(a) * 22.0)))


func _brazier(groups: Dictionary, at: Vector3) -> void:
	_add(groups, "brasero", at, at.x, 1.25, Color.WHITE)
	_shine(at + Vector3(0, 1.45, 0), EMBER, 9.0, 1.6, 2.4)
	lamps.back()["fire"] = 1.5


func _shine(at: Vector3, color: Color, reach: float, power: float, halo: float) -> void:
	lamps.append({"at": at, "color": color, "reach": reach, "power": power, "halo": halo})


## Un punto por metro: la luz de cada lámpara y, al pie de árboles, rocas y tumbas, algo de sombra que los asienta.
func _paint_light() -> void:
	var size := Vector2i((Terrain.SIZE - Vector2i.ONE) * Terrain.CELL)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 1))
	var dots := image.get_data()
	for cell: Array in things.values():
		for thing: Array in cell:
			var crown: bool = thing[2] in LEAFY
			var reach: float = 3.6 if crown else thing[1] * 2.4 + 0.4
			_dab(dots, size, thing[0], reach, func(at: int, k: float) -> void:
				dots[at + 3] = int(dots[at + 3] * (1.0 - k * (0.5 if crown else 0.6))))
	for lamp in lamps:
		var tone: Color = lamp["color"] * float(lamp["power"]) * 255.0 / PAINT_MOST
		_dab(dots, size, lamp["at"], lamp["reach"], func(at: int, k: float) -> void:
			dots[at] = mini(255, dots[at] + int(tone.r * k))
			dots[at + 1] = mini(255, dots[at + 1] + int(tone.g * k))
			dots[at + 2] = mini(255, dots[at + 2] + int(tone.b * k)))
	image.set_data(size.x, size.y, false, Image.FORMAT_RGBA8, dots)
	light_map = ImageTexture.create_from_image(image)
	for look: ShaderMaterial in leaves():
		look.set_shader_parameter("painted", light_map)


## Los materiales de todo lo que tiene hojas, para darles el mapa y la sombra de las nubes.
static func leaves() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = [load(DIR + "plantas/hierba.tres")]
	for id: String in LEAFY:
		out.append(load(DIR + KINDS[id]["path"] + "_hojas.tres"))
	for id: String in LOOSE:
		out.append(load(DIR + "entorno/%s_hojas.tres" % id))
	return out


## Una copia diminuta de cada cosa delante del jugador durante los primeros fotogramas: así la gráfica la prepara al cargar y
## no la primera vez que se ve, que daría un tirón.
func _warm_up() -> void:
	_samples = Node3D.new()
	add_child(_samples)
	var paths := KINDS.values().map(func(kind: Dictionary) -> String: return kind["path"]) + LOOSE.keys().map(func(id: String) -> String: return "entorno/" + id)
	for path: String in paths:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = load(DIR + path + ".res")
		many.instance_count = 1
		many.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		many.set_instance_color(0, Color.WHITE)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		_samples.add_child(node)


## Recorre los puntos a menos de `reach` metros de `at`, con lo cerca que están (de 0 a 1).
func _dab(dots: PackedByteArray, size: Vector2i, at: Vector3, reach: float, put: Callable) -> void:
	var x := at.x - Terrain.ORIGIN.x - 0.5
	var y := at.z - Terrain.ORIGIN.y - 0.5
	for j in range(maxi(0, ceili(y - reach)), mini(size.y, floori(y + reach) + 1)):
		for i in range(maxi(0, ceili(x - reach)), mini(size.x, floori(x + reach) + 1)):
			var k := 1.0 - ((i - x) * (i - x) + (j - y) * (j - y)) / (reach * reach)
			if k > 0.0:
				put.call((j * size.x + i) * 4, k * k)


func _batch(id: String, list: Array) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = load(DIR + KINDS[id]["path"] + ".res")
	many.instance_count = list.size()
	for i in list.size():
		many.set_instance_transform(i, list[i][0])
		many.set_instance_color(i, list[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.visibility_range_end = FAR if KINDS[id]["size"].y < 1.5 else FAR * 0.6
	add_child(node)


# --- Alrededor del jugador --------------------------------------------------------------

func _process(_delta: float) -> void:
	if follow == null:
		return
	var at := follow.global_position
	if _samples:
		_samples.position = at + Vector3(0, 1.0, 0)
		_warm -= 1
		if _warm <= 0:
			_samples.queue_free()
			_samples = null
	_update_bodies(Vector2i(floori(at.x / CELL), floori(at.z / CELL)))
	var here := Vector2i(floori(at.x / PATCH), floori(at.z / PATCH))
	if here != _here or _grass_far != float(Settings.quality()["grass"]):
		# Al aparecer en otro sitio, toda la hierba de golpe; andando, unas pocas parcelas por fotograma.
		var jumped := Vector2(here - _here).length() > 3.0
		_here = here
		_plan_grass(at)
		if jumped:
			while not _pending.is_empty():
				_sow(_pending.pop_front())
	for i in 2:
		if not _pending.is_empty():
			_sow(_pending.pop_front())


func _update_bodies(cell: Vector2i) -> void:
	for old: Vector2i in _bodies.keys():
		if absi(old.x - cell.x) > 1 or absi(old.y - cell.y) > 1:
			_bodies[old].queue_free()
			_bodies.erase(old)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var key := cell + Vector2i(dx, dy)
			if _bodies.has(key):
				continue
			var body := StaticBody3D.new()
			# Lo grueso, en un cuerpo aparte que además frena a la cámara.
			var thick := StaticBody3D.new()
			thick.collision_layer = 1 | CAMERA_LAYER
			body.add_child(thick)
			for thing: Array in things.get(key, []):
				if thing[1] <= 0.0:
					continue
				var shape := CollisionShape3D.new()
				var trunk := CylinderShape3D.new()
				trunk.radius = thing[1]
				trunk.height = 4.0
				shape.shape = trunk
				shape.position = thing[0] + Vector3(0, 1.0, 0)
				(thick if thing[1] > 0.6 else body).add_child(shape)
			add_child(body)
			_bodies[key] = body


func _plan_grass(at: Vector3) -> void:
	_grass_far = Settings.quality()["grass"]
	var reach := ceili(_grass_far / PATCH)
	var wanted := {}
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var key := _here + Vector2i(dx, dy)
			var middle := (Vector2(key) + Vector2(0.5, 0.5)) * PATCH
			if middle.distance_to(Vector2(at.x, at.z)) < _grass_far + PATCH * 0.7:
				wanted[key] = true
	for key: Vector2i in _patches.keys():
		if not wanted.has(key):
			_patches[key].queue_free()
			_patches.erase(key)
	_pending.clear()
	for key: Vector2i in wanted:
		if not _patches.has(key):
			_pending.append(key)
	_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - _here).length_squared() < (b - _here).length_squared())


func _sow(key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _grass
	many.instance_count = TUFTS
	var used := 0
	for i in TUFTS:
		var x := (key.x + rng.randf()) * PATCH
		var z := (key.y + rng.randf()) * PATCH
		var dice := rng.randf()
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.65, 1.25)
		var paint := Terrain.paint(x, z)
		var plan: Dictionary = PLANTING[clampi(roundi(paint.b * 4.0 + dice * 0.5 - 0.25), 0, 4)]
		if dice > plan["grass"] or paint.r > 0.25 or (paint.g > 0.5 and dice > 0.12) or Stream.at(x, z).x < 0.3:
			continue
		var h := Terrain.height(x, z)
		if Terrain.slope(x, z).length() > 0.75 or (h < Terrain.WATER - 0.2 and paint.b > 0.3 and paint.b < 0.7) or _bare(x, z):
			continue
		var basis := Basis(Vector3.UP, turn).scaled(Vector3(size, size * float(plan["tall"]) * rng.randf_range(0.8, 1.2), size))
		many.set_instance_transform(used, Transform3D(basis, Vector3(x, h, z)))
		many.set_instance_color(used, (plan["blade"] as Color) * rng.randf_range(0.75, 1.15))
		used += 1
	many.visible_instance_count = used
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.layers = Lamps.PAINTED_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_patches[key] = node
	for id: String in LOOSE:
		_sow_loose(node, key, id)


## Las matas de esa clase que tocan en la parcela, colgadas de su hierba.
func _sow_loose(patch: Node3D, key: Vector2i, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key, id])
	var spots := []
	for i in 5:
		var x := (key.x + rng.randf()) * PATCH
		var z := (key.y + rng.randf()) * PATCH
		var dice := rng.randf()
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.7, 1.2)
		var paint := Terrain.paint(x, z)
		var plan: Array = LOOSE[id][clampi(roundi(paint.b * 4.0), 0, 4)]
		if dice * 5.0 > plan[0] or paint.r > 0.15 or paint.g > 0.5 or Stream.at(x, z).x < 0.2 or Terrain.slope(x, z).length() > 0.7 or _bare(x, z):
			continue
		var h := Terrain.height(x, z)
		if h < Terrain.WATER - 0.2 and paint.b > 0.3 and paint.b < 0.7:
			continue
		spots.append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, h, z)), (plan[1] as Color) * rng.randf_range(0.8, 1.15)])
	if spots.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = load(DIR + "entorno/%s.res" % id)
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i][0])
		many.set_instance_color(i, spots[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.layers = Lamps.PAINTED_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.add_child(node)


## Donde no crece hierba: el Espejo, el muñeco, la tierra pisada del rival y el campamento.
func _bare(x: float, z: float) -> bool:
	for spot: Array in [[GameData.MIRROR_POS, GameData.MIRROR_RADIUS + 0.3], [GameData.DUMMY_POS, 0.9], [GameData.RIVAL_POS, 3.5],
			[Vector3(GameData.CAMPFIRES[0]["at"].x, 0, GameData.CAMPFIRES[0]["at"].y), 8.0]]:
		if Vector2(x - spot[0].x, z - spot[0].z).length() < spot[1]:
			return true
	return false
