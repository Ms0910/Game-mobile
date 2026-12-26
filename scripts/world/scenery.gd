class_name Scenery
extends Node3D
## Árboles, arbustos, rocas, tumbas y hierba del mapa. Qué va en cada sitio lo decide Planting; aquí se junta por casillas para
## dibujarlo deprisa. Solo se choca con lo que está cerca del jugador, y la hierba crece a su alrededor.

## A quién siguen la hierba y los choques.
var follow: Node3D

const DIR := "res://assets/models/"
## Modelos: «solid», radio con el que se choca al andar; «trunk», el del tronco que se ve, que para los disparos (si no lo dice, «solid»); «crown», radio de la copa; «size», entre qué tamaños sale; «far», hasta dónde se dibuja
## (si no lo dice, FAR); «shade», radio de la sombra que deja en el suelo.
const KINDS := {
	"pino": {"path": "entorno/abeto", "solid": 0.4, "trunk": 0.25, "crown": 2.9, "size": Vector2(0.75, 1.35)},
	"pino_alto": {"path": "entorno/pino_alto", "solid": 0.5, "trunk": 0.32, "crown": 4.4, "size": Vector2(0.8, 1.2)},
	"hojas": {"path": "entorno/frondoso", "solid": 0.5, "trunk": 0.36, "crown": 3.9, "size": Vector2(0.8, 1.3)},
	"sauce": {"path": "entorno/sauce", "solid": 0.7, "trunk": 0.45, "crown": 5.0, "size": Vector2(0.75, 1.1)},
	"seco": {"path": "arboles/arbol_seco", "solid": 1.0, "trunk": 0.66, "size": Vector2(0.75, 1.1)},
	"seco_alto": {"path": "arboles/arbol_seco_alto", "solid": 0.9, "trunk": 0.74, "size": Vector2(0.75, 1.15)},
	"seco_inclinado": {"path": "arboles/arbol_seco_inclinado", "solid": 0.9, "trunk": 0.75, "size": Vector2(0.75, 1.1)},
	"seco_roto": {"path": "arboles/arbol_seco_roto", "solid": 1.0, "trunk": 1.05, "size": Vector2(0.7, 1.1)},
	"seco_viejo": {"path": "entorno/arbol_viejo", "solid": 1.25, "trunk": 0.95, "size": Vector2(0.75, 1.1)},
	"arbusto": {"path": "entorno/arbusto", "solid": 0.0, "size": Vector2(0.5, 1.3), "far": 120.0, "shade": 1.5},
	"enebro": {"path": "entorno/enebro", "solid": 0.0, "size": Vector2(0.5, 1.3), "far": 120.0, "shade": 1.4},
	"roca": {"path": "entorno/roca", "solid": 0.95, "size": Vector2(0.35, 1.7), "far": 200.0},
	"lapida": {"path": "plantas/lapida", "solid": 0.35, "trunk": 0.2, "size": Vector2(0.9, 1.25)},
	"cruz": {"path": "plantas/cruz", "solid": 0.25, "trunk": 0.1, "size": Vector2(0.9, 1.3)},
	"farol": {"path": "entorno/farola", "solid": 0.25, "trunk": 0.08, "size": Vector2(1.0, 1.0)},
	"velas": {"path": "luces/velas", "solid": 0.0, "size": Vector2(1.0, 1.0), "far": 90.0},
	"setas": {"path": "entorno/setas", "solid": 0.0, "size": Vector2(0.7, 2.0), "far": 120.0},
	"mangle_1": {"path": "ciudad/mangle_1", "solid": 0.9, "trunk": 0.5, "crown": 4.4, "size": Vector2(0.7, 1.2)},
	"mangle_2": {"path": "ciudad/mangle_2", "solid": 1.0, "trunk": 0.5, "crown": 5.6, "size": Vector2(0.7, 1.15)},
	"mangle_3": {"path": "ciudad/mangle_3", "solid": 0.9, "trunk": 0.5, "crown": 4.6, "size": Vector2(0.7, 1.2)},
	"nenufares": {"path": "ciudad/nenufares", "solid": 0.0, "size": Vector2(0.7, 1.25), "far": 95.0},
	"farolillo": {"path": "ciudad/farolillo", "solid": 0.0, "size": Vector2(0.95, 1.4), "far": 190.0},
	"tablon": {"path": "ciudad/tablon", "solid": 0.0, "size": Vector2(0.97, 1.06), "far": 130.0, "shade": 0.8},
	"estoque": {"path": "ciudad/estoque", "solid": 0.0, "size": Vector2(1.0, 1.15), "far": 130.0},
	"escudo_guardia": {"path": "ciudad/escudo_guardia", "solid": 0.0, "size": Vector2(1.0, 1.15), "far": 130.0},
	"martillo_guardia": {"path": "ciudad/martillo_guardia", "solid": 0.0, "size": Vector2(1.0, 1.15), "far": 130.0},
	"brasero": {"path": "luces/brasero", "solid": 0.4, "trunk": 0.25, "size": Vector2(1.0, 1.0)},
}
## Los que tienen copa y dan sombra al suelo de debajo.
const LEAFY := ["pino", "pino_alto", "hojas", "sauce"]
const BUSHES := ["arbusto", "enebro"]
## Las hojas y las barbas de musgo de los mangles.
const HANGING := ["ciudad/hojas_mangle", "ciudad/barba"]
## Dónde cuelga el farolillo de la farola, visto desde su pie: hacia el camino y hacia arriba.
const LANTERN := Vector2(0.85, 2.52)
## Matas sueltas entre la hierba, por manchas: el modelo, y por zona cuántas caben en cada parcela (de media) y su tono.
const LOOSE := {
	"mata_hojas": [[0.8, Color(0.80, 0.85, 0.55)], [0.9, Color(0.55, 0.62, 0.42)], [0.7, Color(0.50, 0.50, 0.34)], [0.0, Color.WHITE], [0.0, Color.WHITE]],
	"mata_espigas": [[1.2, Color(0.85, 0.82, 0.55)], [0.4, Color(0.60, 0.60, 0.42)], [0.8, Color(0.58, 0.50, 0.34)], [0.0, Color.WHITE], [0.0, Color.WHITE]],
	"hierba_alta": [[0.5, Color(0.90, 0.88, 0.62)], [0.8, Color(0.66, 0.66, 0.46)], [2.6, Color(0.66, 0.56, 0.38)], [0.9, Color(0.52, 0.48, 0.50)], [0.0, Color.WHITE]],
}
## Faroles del camino: cada cuántos metros, a qué distancia del centro, y su luz en el mundo de los vivos y en el de los muertos.
const LANTERN_EVERY := 38.0
const LANTERNS_FROM := 172.0
const LANTERN_OFF := 3.7
const WARM := Color(1.0, 0.60, 0.26)
const PAPER := Color(1.0, 0.52, 0.19)
const GHOST := Color(0.32, 0.72, 1.0)
const EMBER := Color(1.0, 0.42, 0.13)
## Los trigales (Landmarks.FIELDS), con la misma hierba, más alta y dorada.
const WHEAT := {"grass": 2.0, "tall": 2.4, "blade": Color(3.1, 1.45, 1.9)}
## De qué color son las flores del claro y del bosque.
const FLOWERS := [Color(1.0, 0.98, 0.92), Color(1.0, 0.78, 0.16), Color(0.62, 0.42, 0.95), Color(0.95, 0.26, 0.20), Color(0.42, 0.62, 1.0)]
## Tamaño desde el que una seta da luz.
const SHINY := 0.95
## Mapa de luz y sombra del suelo: puntos por metro y la luz más fuerte que cabe.
const PAINT_MOST := 2.0
const DARKEST := 118
## Con las rocas más pequeñas que esto no se choca.
const PEBBLE := 0.45
## Lado de las casillas en las que se juntan, y hasta dónde se dibujan.
const CELL := 32.0
const FAR := 260.0
## Hierba: lado de cada parcela. Cuántas matas y hasta dónde llega lo dice la calidad (Settings).
const PATCH := 8.0
## Lo que levanta del suelo el cilindro con el que se choca, y hasta dónde para los disparos como mucho: más arriba ya es copa (m).
const TRUNK := 3.0

## Por casilla, lo que hay plantado: [punto, radio con el que se choca, qué es, Transform3D, tamaño, tono].
var things := {}
## Todo lo que da luz, para Lamps.
var lamps: Array[Dictionary] = []
## Luz de las lámparas (color) y sombra al pie de las cosas (alfa) pintadas en el suelo.
var light_map: ImageTexture
var _bodies := {}
static var _heights := {}
var _patches := {}
var _pending: Array[Vector2i] = []
## Hasta dónde llega la hierba ahora (m).
var _grass_far := 0.0
var _here := Vector2i(99999, 0)
var count := 0
var _samples: Node3D
## Los árboles, que se ven hasta donde diga la calidad.
var _trees: Array[MultiMeshInstance3D] = []
var _trees_far := 0.0
var _warm := 4


func _ready() -> void:
	var groups := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	Planting.new().lay(func(id: String, at: Vector3, turn: float, size: float, tone: Color) -> void: _add(groups, id, at, turn, size, tone))
	for one: Array in City.greens():
		_add(groups, one[0], Terrain.on_ground(Vector3(one[1], 0, one[2])), one[3], one[4], one[5])
	_graveyard(groups, rng)
	_light_up(groups)
	_paint_light()
	for key: Array in groups:
		_batch(key[0], groups[key])
	_warm_up()


func _add(groups: Dictionary, id: String, at: Vector3, turn: float, size: float, tone: Color) -> void:
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	var key := [id, cell]
	if not groups.has(key):
		groups[key] = []
	var basis := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
	if id in ["lapida", "cruz", "estoque", "martillo_guardia"]:
		# Vencidas por los años.
		basis = Basis(Vector3(cos(turn * 3.0), 0, sin(turn * 5.0)).normalized(), 0.16 * sin(turn * 7.0)) * basis
	groups[key].append([Transform3D(basis, at), tone])
	if not things.has(cell):
		things[cell] = []
	things[cell].append([at, 0.0 if id == "roca" and size < PEBBLE else float(KINDS[id]["solid"]) * size, id, Transform3D(basis, at), size, tone])
	count += 1


## El cementerio: filas de tumbas a los lados, dejando paso por el medio.
func _graveyard(groups: Dictionary, rng: RandomNumberGenerator) -> void:
	var place: Dictionary = GameData.PLACES[0]
	var center: Vector2 = place["at"]
	var radius: float = place["radius"]
	for row in range(-6, 7):
		for column in range(-6, 7):
			var at := center + Vector2(column * 3.3 + rng.randf_range(-0.4, 0.4), row * 3.4 + rng.randf_range(-0.4, 0.4))
			if at.distance_to(center) > radius - 1.5 or absi(column) == 0 or Terrain.road_gap(at.x, at.y) < 4.5 or Buildings.covers(at.x, at.y, 0.8) or rng.randf() < 0.18:
				continue
			_add(groups, "cruz" if rng.randf() < 0.3 else "lapida", Terrain.on_ground(Vector3(at.x, 0, at.y)), rng.randf_range(-0.16, 0.16), rng.randf_range(0.95, 1.3), Color(0.68, 0.76, 0.86))
	for i in 9:
		var a := i * TAU / 9.0 + 0.3
		var at := center + Vector2(cos(a), sin(a)) * (radius + 3.0)
		if Terrain.road_gap(at.x, at.y) > 6.0:
			_add(groups, ["seco", "seco_inclinado", "seco_roto", "seco_alto"][i % 4], Terrain.on_ground(Vector3(at.x, 0, at.y)), a * 5.0, rng.randf_range(0.8, 1.0), Planting.PLAN[3]["tone"])


## Faroles junto al camino, velas en las tumbas, la luz de las setas y braseros en la Tierra Quemada.
func _light_up(groups: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for arm in range(1, Terrain.OUT.size()):
		var side := 1.0
		var v := LANTERNS_FROM
		while v < Terrain.END - 40.0:
			var middle := Terrain.road(arm, v)
			var at := Terrain.on_ground(Terrain.road(arm, v, side * LANTERN_OFF))
			if River.at(at.x, at.z).x < 14.0 or Buildings.covers(at.x, at.z, 0.4) or GameData.CAMPFIRES.any(func(fire: Dictionary) -> bool: return Vector2(at.x, at.z).distance_to(fire["at"]) < 6.0) or (arm == 4 and at.distance_to(Vector3(GameData.PLACES[1]["at"].x, at.y, GameData.PLACES[1]["at"].y)) < 30.0):
				# En el río, en el puente ni donde ya hay fuego, ninguno.
				pass
			elif arm == 4:
				_brazier(groups, at)
			else:
				var to_road := Vector3(middle.x - at.x, 0, middle.z - at.z).normalized()
				var turn := atan2(-to_road.z, to_road.x)
				var tone := GHOST if arm == 3 and v > Terrain.BORDER else WARM
				_add(groups, "farol", at, turn, 1.0, tone)
				_shine(at + to_road * LANTERN.x + Vector3(0, LANTERN.y, 0), tone, 8.0, 1.3, 1.5)
			v += LANTERN_EVERY
			side = -side
	for glow: Array in Buildings.glows():
		# Las de la ciudad y los sitios con historia. Las frías no salen de ninguna llama: sin resplandor.
		_shine(glow[0], glow[2], 4.5 + 2.2 * minf(glow[1], 2.0), 0.9 + 0.2 * minf(glow[1], 3.0), 0.75 * float(glow[1]) if glow[2] == Buildings.WARM else 0.0)
	var graves: Array[Vector3] = []
	for cell: Array in things.values():
		for thing: Array in cell:
			match thing[2]:
				"lapida", "cruz":
					# Las que son piedras de un círculo, no.
					if thing[4] < 2.0:
						graves.append(thing[0])
				"brasero":
					_burn(thing[0])
				"farolillo":
					_shine(thing[0] + Vector3(0, 0.24 * thing[4], 0), PAPER, 4.6, 0.75, 1.0)
				"setas":
					if thing[4] >= SHINY:
						_shine(thing[0] + Vector3(0, 0.45 * thing[4], 0), thing[5], 2.6 + 1.6 * thing[4], 0.75, 0.9 * thing[4])
	for grave in graves:
		if rng.randf() < 0.34:
			var at := Terrain.on_ground(grave + Vector3(rng.randf_range(-0.15, 0.15), 0, 0.34))
			_add(groups, "velas", at, rng.randf() * TAU, 1.0, Color.WHITE)
			_shine(at + Vector3(0, 0.3, 0), WARM, 3.4, 0.9, 0.55)
	var last: Dictionary = GameData.PLACES[1]
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		_brazier(groups, Terrain.on_ground(Vector3(last["at"].x + cos(a) * 22.0, 0, last["at"].y + sin(a) * 22.0)))


func _brazier(groups: Dictionary, at: Vector3) -> void:
	_add(groups, "brasero", at, at.x, 1.25, Color.WHITE)
	_burn(at)


func _burn(at: Vector3) -> void:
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
			var reach: float = 3.6 * minf(thing[4], 1.0) if crown else KINDS[thing[2]].get("shade", thing[1] * 2.4 + 0.4)
			_dab(dots, size, thing[0], reach, func(at: int, k: float) -> void:
				# Con tope: donde se juntan muchas copas no se queda negro.
				dots[at + 3] = maxi(int(dots[at + 3] * (1.0 - k * (0.5 if crown else 0.6))), mini(dots[at + 3], DARKEST)))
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
	var out: Array[ShaderMaterial] = []
	Grass.mesh("cerca")
	out.append(Grass.look)
	for id: String in LEAFY + BUSHES:
		out.append(load(DIR + KINDS[id]["path"] + "_hojas.tres"))
	for id: String in LOOSE:
		out.append(load(DIR + "entorno/%s_hojas.tres" % id))
	for id: String in HANGING:
		out.append(load(DIR + id + ".tres"))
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
	node.visibility_range_end = KINDS[id].get("far", FAR)
	if id in LEAFY or id.begins_with("seco") or id.begins_with("mangle"):
		_trees.append(node)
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
	if _trees_far != float(Settings.quality()["trees"]):
		_trees_far = Settings.quality()["trees"]
		for node in _trees:
			node.visibility_range_end = _trees_far
	_update_bodies(Vector2i(floori(at.x / CELL), floori(at.z / CELL)))
	Grass.look.set_shader_parameter("walker", at)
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
			thick.collision_layer = Layers.WALLS | Layers.CAMERA
			body.add_child(thick)
			# Y lo que para los disparos, con su altura de verdad: por encima de una roca o de una lápida pasan.
			var cover := StaticBody3D.new()
			cover.collision_layer = Layers.SHOTS
			body.add_child(cover)
			for thing: Array in things.get(key, []):
				if thing[1] <= 0.0:
					continue
				_post(thick if thing[1] > 0.6 else body, thing[0], thing[1], TRUNK)
				var kind: Dictionary = KINDS[thing[2]]
				_post(cover, thing[0], float(kind.get("trunk", kind["solid"])) * float(thing[4]), minf(_height(thing[2]) * float(thing[4]), TRUNK))
			add_child(body)
			_bodies[key] = body


## Un cilindro de ese radio que sale del suelo `top` metros, y otro más hundido.
static func _post(body: StaticBody3D, at: Vector3, radius: float, top: float) -> void:
	var round := CylinderShape3D.new()
	round.radius = radius
	round.height = top + 1.0
	var shape := CollisionShape3D.new()
	shape.shape = round
	shape.position = at + Vector3(0, (top - 1.0) * 0.5, 0)
	body.add_child(shape)


## Lo alto que es ese modelo (m).
static func _height(id: String) -> float:
	if not _heights.has(id):
		_heights[id] = (load(DIR + KINDS[id]["path"] + ".res") as Mesh).get_aabb().end.y
	return _heights[id]


func _plan_grass(at: Vector3) -> void:
	_grass_far = Settings.quality()["grass"]
	Grass.look.set_shader_parameter("reach", _grass_far)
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
	var corner := Vector2(key) * PATCH
	var middle := corner + Vector2.ONE * PATCH * 0.5
	var node := Node3D.new()
	add_child(node)
	_patches[key] = node
	# Rala o tupida por manchas, y poca a la sombra de lo más espeso.
	var lush := Planting.meadow(middle.x, middle.y)
	var full := []
	for zone in Planting.PLAN.size():
		full.append(lerpf(0.75, 1.35, lush) * lerpf(1.0, 0.6, Planting.wood(middle.x, middle.y, zone)))
	var tufts: int = Settings.quality()["tufts"]
	var spots := []
	var blooms := []
	# Las flores, por corros y de un color en cada uno.
	var flowery := smoothstep(0.55, 0.95, Planting.meadow(middle.x, middle.y, 9)) * 0.22
	var bloom: Color = FLOWERS[absi(hash(key / 3)) % FLOWERS.size()]
	for i in tufts:
		var x := corner.x + rng.randf() * PATCH
		var z := corner.y + rng.randf() * PATCH
		var dice := rng.randf()
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.8, 1.25)
		var paint := Terrain.paint(x, z)
		if paint.r > 0.32 or (paint.g > 0.5 and dice > maxf(0.12, _mourned(x, z) * 0.45)):
			continue
		var zone := Planting.zone_near(x, z, rng.randf())
		var wheat := Landmarks.field(x, z)
		var plan: Dictionary = WHEAT if wheat else Planting.PLAN[zone]
		if dice > plan["grass"] * (1.0 if wheat else full[zone]) or River.at(x, z).x < 0.3 or River.by_bridge(x, z):
			continue
		var h := Terrain.height(x, z)
		if Terrain.slope(x, z).length() > 0.75 or (zone == 2 and h < Terrain.WATER - 0.2) or _bare(x, z):
			continue
		# Junto al camino, más corta.
		var tall := size * float(plan["tall"]) * lerpf(0.7, 1.35, lush) * rng.randf_range(0.75, 1.2) * lerpf(1.0, 0.45, smoothstep(0.02, 0.32, paint.r))
		var where := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(size, tall, size)), Vector3(x, h, z))
		spots.append([where, (plan["blade"] as Color) * rng.randf_range(0.8, 1.15)])
		if zone < 2 and not wheat and rng.randf() < flowery:
			blooms.append([where, bloom])
		elif zone == 3 and rng.randf() < maxf(flowery * 0.7, _mourned(x, z)):
			# Entre los muertos, solo blancas: las que le gustaban a Liria.
			blooms.append([Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(x, h, z)), FLOWERS[0]])
	if not spots.is_empty():
		var near := _patch(node, "cerca", spots)
		near.visibility_range_end = Grass.NEAR
		var far := _patch(node, "lejos", spots)
		far.visibility_range_begin = Grass.NEAR
	if not blooms.is_empty():
		_patch(node, "flores", blooms).visibility_range_end = 42.0
	if Terrain.arm_of(middle.x, middle.y) == 2 and Terrain.share(middle.x, middle.y, 2) > 0.5:
		_sow_reeds(node, corner, rng)
	for id: String in LOOSE:
		_sow_loose(node, key, id)


## Lo florido que está ese punto por ser la tumba de Liria (0 a 0.7).
static func _mourned(x: float, z: float) -> float:
	return 0.7 * smoothstep(27.0, 18.0, Vector2(x, z).distance_to(GameData.PLACES[9]["at"]))


## Espadañas: en la orilla y donde cubre poco, a corros.
func _sow_reeds(node: Node3D, corner: Vector2, rng: RandomNumberGenerator) -> void:
	var spots := []
	for i in 26:
		var x := corner.x + rng.randf() * PATCH
		var z := corner.y + rng.randf() * PATCH
		var h := Terrain.height(x, z)
		if h > Terrain.WATER + 0.12 or h < Terrain.WATER - 0.75 or rng.randf() > smoothstep(0.35, 0.75, Planting.meadow(x, z, 14)) or Terrain.road_gap(x, z) < 3.2 or _bare(x, z):
			continue
		var size := rng.randf_range(0.85, 1.25)
		spots.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, h, z)), Color(0.72, 0.70, 0.42) * rng.randf_range(0.75, 1.1)])
	if not spots.is_empty():
		_patch(node, "espadanas", spots)


func _patch(node: Node3D, kind: String, spots: Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = Grass.mesh(kind)
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i][0])
		var tone: Color = spots[i][1]
		many.set_instance_color(i, Color(tone.r, tone.g, tone.b, 1.0))
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	out.layers = Lamps.PAINTED_LAYER
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(out)
	return out


## Las matas de esa clase que tocan en la parcela, colgadas de su hierba.
func _sow_loose(patch: Node3D, key: Vector2i, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([key, id])
	var spots := []
	var middle := (Vector2(key) + Vector2(0.5, 0.5)) * PATCH
	# Cada clase, en sus propias manchas: en unas hay muchas y en lo demás casi ninguna.
	var patchy := smoothstep(0.45, 0.95, Planting.meadow(middle.x, middle.y, 2 + LOOSE.keys().find(id))) * 2.6 + 0.15
	var tries := 5 if River.at(middle.x, middle.y).x > 14.0 else 22
	for i in tries:
		var x := (key.x + rng.randf()) * PATCH
		var z := (key.y + rng.randf()) * PATCH
		var dice := rng.randf()
		var turn := rng.randf() * TAU
		var size := rng.randf_range(0.7, 1.2)
		var paint := Terrain.paint(x, z)
		var zone := Planting.zone_near(x, z, rng.randf())
		var plan: Array = LOOSE[id][zone]
		var gap := River.at(x, z).x
		# Junto al agua, juncos.
		var reeds := id == "hierba_alta" and gap > -0.9 and gap < 2.6
		if reeds:
			size *= 1.35
		if River.by_bridge(x, z) or (dice > 0.75 if reeds else i >= 5 or dice * 5.0 > plan[0] * patchy or gap < 0.2) or (paint.r > 0.15 and not reeds) or paint.g > 0.5 or Terrain.slope(x, z).length() > 0.7 or _bare(x, z):
			continue
		var h := Terrain.height(x, z)
		if zone == 2 and h < Terrain.WATER - 0.2:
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
	if City.inside(x, z):
		# En la ciudad, solo donde nadie pisa.
		var p := Vector2(x, z) - Terrain.CENTER
		return City.paved(x, z) or p.length() < 45.0 or Planting.meadow(x, z, 5) < 0.45 or Buildings.covers(x, z, 0.5)
	return Buildings.covers(x, z, 0.1)
