extends SceneTree
## Hace el relieve del mapa y lo guarda en assets/mapa/: alturas.res (una altura cada Terrain.CELL metros), zonas.res
## (rojo: camino; verde: sitio llano, como el cementerio; azul: zona, de 0 a 1), rio.res (lo que hay hasta la orilla y la altura del
## agua; River) y ruido.res.
## Ejecutar: godot --headless --path . -s res://art/mapa/crear_mapa.gd
## Si cambias los números, vuelve a ejecutarlo. Las fronteras, los sitios y las hogueras están en GameData; el río, en River.

const OUT := "res://assets/mapa/"

# Por zona: altura media del suelo y de sus lomas (m).
const BASE := [0.0, 6.0, 0.75, 8.0, 19.0]
const HILLS := [7.5, 11.0, 1.7, 8.0, 15.0]
## Lo que tarda en pasar de una zona a otra.
const BLEND := 45.0
## Crestas entre zonas: altura, grosor y medio ancho del paso por donde cruza el camino.
const RIDGE := 27.0
const RIDGE_WIDE := 17.0
const PASS := Vector2(12.0, 34.0)
## Montañas de los lados: dónde empiezan y dónde llegan arriba (distancia al centro), y su altura.
const SIDES := Vector2(292.0, 340.0)
const SIDES_HIGH := 80.0
## Hasta dónde llega la vega de un río o una laguna, desde la orilla.
const VALLEY := Vector2(9.0, 52.0)
## Medio ancho de las sendas, y hasta dónde allanan.
const TRAIL := 1.3
const TRAIL_FLAT := 9.0
## Medio ancho del camino, y hasta dónde allana el terreno.
const ROAD := 2.4
const ROAD_FLAT := 10.0

var hills := _noise(3, 0.0078, 4)
var bumps := _noise(5, 0.07, 2)
var warp := _noise(9, 0.012, 3)
var crest := _noise(12, 0.02, 3)
## Altura del camino a cada paso de la rejilla.
var road_high := PackedFloat32Array()
## Por cada punto de la rejilla, lo que hay a la orilla más cercana y a qué altura va el agua.
var shore := PackedFloat32Array()
## Las sendas: de dónde a dónde y a qué altura cada punta.
var trails := []


func _noise(number: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = number
	n.frequency = frequency
	n.fractal_octaves = octaves
	return n


func _initialize() -> void:
	var size := Terrain.SIZE
	_find_shores()
	# Primero el perfil del camino: el del terreno, muy suavizado.
	var raw := PackedFloat32Array()
	for j in size.y:
		var z := Terrain.ORIGIN.y + j * Terrain.CELL
		raw.append(_land(Terrain.road_x(z), z))
	for j in size.y:
		var sum := 0.0
		for k in range(-9, 10):
			sum += raw[clampi(j + k, 0, size.y - 1)]
		road_high.append(_to_bridge(sum / 19.0, Terrain.ORIGIN.y + j * Terrain.CELL))
	for place: Dictionary in GameData.PLACES:
		if place.has("trail"):
			var at: Vector2 = place["at"]
			# En diagonal, que parezca un desvío.
			var z := at.y + 26.0
			var from := Vector2(Terrain.road_x(z), z)
			trails.append([from, at, road_high[Terrain.row(z)], _place_high(place)])
	for fire: Dictionary in GameData.CAMPFIRES:
		var at: Vector2 = fire["at"]
		trails.append([Vector2(Terrain.road_x(at.y), at.y), at, road_high[Terrain.row(at.y)], road_high[Terrain.row(at.y)]])
	var heights := PackedFloat32Array()
	heights.resize(size.x * size.y)
	var mask := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for j in size.y:
		var z := Terrain.ORIGIN.y + j * Terrain.CELL
		var bend := (Terrain.road_x(z + 1.0) - Terrain.road_x(z - 1.0)) * 0.5
		for i in size.x:
			var x := Terrain.ORIGIN.x + i * Terrain.CELL
			var h := _land(x, z)
			var worn := 0.0
			for trail: Array in trails:
				var step := _along(trail, x, z)
				if step.x < TRAIL_FLAT:
					h = lerpf(h, lerpf(trail[2], trail[3], step.y), smoothstep(TRAIL_FLAT, TRAIL + 1.0, step.x))
					worn = maxf(worn, smoothstep(TRAIL + 1.4, TRAIL - 0.9, step.x) * 0.9)
			# Distancia de verdad al camino, aunque vaya en diagonal.
			var off := absf(x - Terrain.road_x(z)) / sqrt(1.0 + bend * bend)
			h = lerpf(h, road_high[j], smoothstep(ROAD_FLAT, ROAD, off))
			var flat := 0.0
			for place: Dictionary in GameData.PLACES:
				var at: Vector2 = place["at"]
				var near := smoothstep(float(place["radius"]) * 1.7, float(place["radius"]), Vector2(x, z).distance_to(at))
				if near > 0.0:
					h = lerpf(h, _place_high(place), near)
					flat = maxf(flat, near)
			# El claro, llano del todo y a altura 0.
			var c := GameData.CLEARING
			var out := Vector2(maxf(maxf(c.position.x - x, x - c.end.x), 0.0), maxf(maxf(c.position.y - z, z - c.end.y), 0.0)).length()
			h *= smoothstep(10.0, 48.0, out)
			for fire: Dictionary in GameData.CAMPFIRES:
				var wide: float = fire["clear"] * 0.55
				worn = maxf(worn, smoothstep(wide + 1.6, wide - 1.2, Vector2(x, z).distance_to(fire["at"])))
			var bed := _carve(x, z, h, shore[(j * size.x + i) * 2], shore[(j * size.x + i) * 2 + 1])
			heights[j * size.x + i] = bed.x
			var zone := _zone(x, z) / (GameData.ZONES.size() - 1)
			# Camino, y la tierra pisada donde espera el rival.
			var yard := Vector2(x - GameData.RIVAL_POS.x, z - GameData.RIVAL_POS.z).length()
			var trodden := maxf(maxf(smoothstep(ROAD + 2.6, ROAD - 1.4, off), smoothstep(7.5, 4.0, yard)), maxf(worn, bed.y))
			mask.set_pixel(i, j, Color(trodden, flat, zone))
	DirAccess.make_dir_recursive_absolute(OUT)
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, heights.to_byte_array())
	var grain := _noise(21, 0.02, 4).get_seamless_image(256, 256)
	grain.generate_mipmaps()
	var water := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGF, shore.to_byte_array())
	var errors := [ResourceSaver.save(image, OUT + "alturas.res", ResourceSaver.FLAG_COMPRESS), ResourceSaver.save(water, OUT + "rio.res", ResourceSaver.FLAG_COMPRESS),
		ResourceSaver.save(mask, OUT + "zonas.res", ResourceSaver.FLAG_COMPRESS),
		ResourceSaver.save(grain, OUT + "ruido.res", ResourceSaver.FLAG_COMPRESS)]
	# Lo empinado que es el camino: se tiene que poder andar entero.
	var steep := 0.0
	for j in range(Terrain.row(GameData.PLACES[1]["at"].y), Terrain.row(0.0)):
		steep = maxf(steep, absf(road_high[j] - road_high[j - 1]) / Terrain.CELL)
	print("mapa ", errors, " ", size, " cuesta más empinada del camino ", snappedf(steep, 0.01))
	if OS.get_cmdline_user_args().size() > 0:
		_preview(heights, mask, shore, OS.get_cmdline_user_args()[0])
	quit()


## Zona en ese punto (0 a 4, con decimales en la frontera).
func _zone(x: float, z: float) -> float:
	var at := z + warp.get_noise_2d(x, z) * 26.0
	var zone := 0.0
	for i in GameData.ZONES.size() - 1:
		zone += smoothstep(BLEND * 0.5, -BLEND * 0.5, at + _bow(x, i) - float(GameData.ZONES[i]["to"]))
	return zone


## La frontera entre dos zonas no va recta: hace eses lejos del camino.
func _bow(x: float, border: int) -> float:
	var off := x - Terrain.road_x(GameData.ZONES[border]["to"])
	return 24.0 * sin(off / 62.0 + border * 2.0) * smoothstep(30.0, 110.0, absf(off))


## Lo que hay de cada punto a la orilla del río o de la laguna, y a qué altura va el agua.
func _find_shores() -> void:
	var size := Terrain.SIZE
	shore.resize(size.x * size.y * 2)
	for k in size.x * size.y:
		shore[k * 2] = 60.0
	for water in River.WATERS.size():
		var line := River.course(water)
		# Cada tramo solo mira lo que tiene cerca.
		for one: Array in line:
			var p: Vector2 = one[0]
			var reach: float = one[2] + 60.0
			for j in range(Terrain.row(p.y - reach), Terrain.row(p.y + reach) + 1):
				var dz := Terrain.ORIGIN.y + j * Terrain.CELL - p.y
				for i in range(maxi(0, ceili((p.x - reach - Terrain.ORIGIN.x) / Terrain.CELL)), mini(size.x - 1, floori((p.x + reach - Terrain.ORIGIN.x) / Terrain.CELL)) + 1):
					var dx := Terrain.ORIGIN.x + i * Terrain.CELL - p.x
					var gap := sqrt(dx * dx + dz * dz) - float(one[2])
					var k := (j * size.x + i) * 2
					if gap < shore[k]:
						shore[k] = gap
						shore[k + 1] = one[1]


## Excava el cauce, sujeta la orilla y levanta los apoyos del puente. Devuelve la altura y cuánta grava lleva.
func _carve(x: float, z: float, h: float, gap: float, level: float) -> Vector2:
	if gap > 8.0:
		return Vector2(h, 0.0)
	if gap < 0.0:
		h = level + 0.05 - River.DEPTH * smoothstep(0.0, River.SHELF, -gap)
	else:
		h = clampf(h, level + 0.10 + maxf(0.0, 0.25 - gap * 0.1) * 0.2, maxf(level + 0.35 + gap * 0.8, h if gap > 6.0 else 0.0))
	# El puente: el camino llega a la altura del tablero, por debajo no asoma y el pilar del medio pisa en el fondo.
	var q := Vector2(x, z) - River.BRIDGE
	var gone := absf(q.dot(River.along()))
	var aside := absf(q.dot(River.along().orthogonal()))
	if aside < River.LANE + 3.0 and gone < River.HALF + 1.0:
		h = minf(h, River.deck_at(minf(gone, River.HALF - 0.3)) - lerpf(0.3, 0.05, smoothstep(River.HALF - 3.0, River.HALF - 0.5, gone)))
		if gone < 6.0:
			h = maxf(h, lerpf(River.BASE + 0.1, h, smoothstep(4.0, 6.0, gone)))
	return Vector2(h, smoothstep(1.4, 0.0, gap))


## El perfil del camino, llevado a la altura del tablero en las dos puntas del puente.
func _to_bridge(high: float, z: float) -> float:
	var gone := absf(z - River.BRIDGE.y) * Vector2(River.LEAN, 1.0).length()
	return lerpf(River.deck_at(River.HALF - 0.3) - 0.05, high, smoothstep(River.HALF + 5.0, River.HALF + 45.0, gone))


## A qué altura se allana un sitio: la del camino si está en él; si no, la del terreno.
func _place_high(place: Dictionary) -> float:
	var at: Vector2 = place["at"]
	return _land(at.x, at.y) if place.has("trail") else road_high[Terrain.row(at.y)]


## Lo que hay de ese punto a la senda, que va haciendo eses, y por qué parte de ella (0 a 1).
func _along(trail: Array, x: float, z: float) -> Vector2:
	var a: Vector2 = trail[0]
	var way: Vector2 = trail[1] - a
	var p := Vector2(x, z) - a
	var long := way.length()
	if long < 1.0:
		return Vector2(INF, 0.0)
	var t := clampf(p.dot(way) / (long * long), 0.0, 1.0)
	var bend := sin(t * PI) * sin(t * long / 13.0 + a.y) * minf(long * 0.06, 6.0)
	return Vector2((p - way * t - way.orthogonal() / long * bend).length(), t)


## El terreno sin camino, claro ni sitios.
func _land(x: float, z: float) -> float:
	var zone := _zone(x, z)
	var a := int(zone)
	var b := mini(a + 1, BASE.size() - 1)
	var f := zone - a
	var n := hills.get_noise_2d(x, z) * 1.6
	var h := lerpf(BASE[a], BASE[b], f) + n * lerpf(HILLS[a], HILLS[b], f)
	h += bumps.get_noise_2d(x, z) * 0.45
	# La ciénaga no es honda: se cruza andando.
	var swamp := clampf(1.0 - absf(zone - 2.0) * 2.0, 0.0, 1.0)
	h = lerpf(h, maxf(h, Terrain.WATER - 0.55), swamp)
	# Y fuera de ella no hay agua.
	h = lerpf(h, maxf(h, Terrain.WATER + 0.4), smoothstep(0.35, 0.6, absf(zone - 2.0)))
	var k := (Terrain.row(z) * Terrain.SIZE.x + clampi(roundi((x - Terrain.ORIGIN.x) / Terrain.CELL), 0, Terrain.SIZE.x - 1)) * 2
	# La vega: casi llana junto al agua, con el terreno de siempre más allá.
	var gap := shore[k]
	if gap < VALLEY.y:
		h = lerpf(shore[k + 1] + 0.45 + maxf(gap, 0.0) * 0.05 + bumps.get_noise_2d(x, z) * 0.3, h, smoothstep(VALLEY.x, VALLEY.y, gap))
	var off := absf(x - Terrain.road_x(z))
	for i in GameData.ZONES.size() - 1:
		var from := z + _bow(x, i) + warp.get_noise_2d(x * 1.3 + 400.0, z) * 40.0 - float(GameData.ZONES[i]["to"])
		h += RIDGE * (1.0 + crest.get_noise_2d(x, z) * 0.9) * exp(-pow(from / RIDGE_WIDE, 2.0)) * smoothstep(PASS.x, PASS.y, off)
	# Montañas alrededor, que se abren y se cierran; donde pasa el río, siempre a la misma distancia.
	var edge := absf(x) + warp.get_noise_2d(x, z + 900.0) * 42.0
	edge += maxf(0.0, warp.get_noise_2d(signf(x) * 700.0, z * 0.45) + 0.15) * 110.0 * smoothstep(70.0, 150.0, absf(z - River.BRIDGE.y))
	var wall := smoothstep(SIDES.x, SIDES.y, edge)
	wall = maxf(wall, smoothstep(52.0, 88.0, z))
	wall = maxf(wall, smoothstep(-2421.0, -2454.0, z))
	# La montaña se abre para dejar pasar el agua.
	wall *= smoothstep(-2.0, 16.0, gap)
	return h + wall * SIDES_HIGH * (0.85 + crest.get_noise_2d(x * 0.7, z * 0.7) * 0.8)


## Plano visto desde arriba, con el norte a la derecha.
func _preview(heights: PackedFloat32Array, mask: Image, water: PackedFloat32Array, path: String) -> void:
	var tones := [Color("6f8f45"), Color("3c5a34"), Color("3d4a38"), Color("4c4652"), Color("2c2526")]
	var size := Terrain.SIZE
	var out := Image.create(size.y, size.x, false, Image.FORMAT_RGB8)
	for j in range(1, size.y - 1):
		for i in range(1, size.x - 1):
			var h := heights[j * size.x + i]
			var m := mask.get_pixel(i, j)
			var zone := m.b * 4.0
			var c: Color = tones[int(zone)].lerp(tones[mini(int(zone) + 1, 4)], zone - int(zone))
			var slope := Vector2(heights[j * size.x + i + 1] - heights[j * size.x + i - 1], heights[(j + 1) * size.x + i] - heights[(j - 1) * size.x + i]) / 4.0
			c = c.lerp(Color("6d675f"), smoothstep(0.7, 1.1, slope.length()))
			if absf(zone - 2.0) < 0.5 and h < Terrain.WATER:
				c = Color("2b4a4a")
			c = c.lerp(Color("b39a6b"), m.r).lerp(Color("a08a90"), m.g * 0.6)
			if water[(j * size.x + i) * 2] < 0.0:
				c = Color("3a7f9c")
			c = c * clampf(1.0 + slope.x * 0.7 + slope.y * 0.5, 0.35, 1.8)
			out.set_pixel(size.y - 1 - j, i, Color(c, 1.0))
	out.save_png(path)
