extends SceneTree
## Hace el relieve del mapa y lo guarda en assets/mapa/: alturas.res (una altura cada Terrain.CELL metros), zonas.res
## (rojo: camino; verde: sitio llano, como el cementerio), reparto.res (cuánto hay de cada zona, de la 1 a la 4; lo que falta hasta 1 es
## de la ciudad), rio.res (lo que hay hasta la orilla y la altura del agua; River) y ruido.res.
## Ejecutar: godot --headless --path . -s res://art/mapa/crear_mapa.gd
## Si cambias los números, vuelve a ejecutarlo. Los sitios y las hogueras están en GameData; los brazos y sus caminos, en Terrain; el
## río, en River.

const OUT := "res://assets/mapa/"

# Por zona: altura media del suelo y de sus lomas (m).
const BASE := [3.0, 6.0, 0.75, 8.0, 19.0]
const HILLS := [6.5, 11.0, 1.7, 8.0, 15.0]
## Lo que tarda en pasar de una zona a otra: saliendo de la ciudad, y de lado entre dos brazos (ahí hay montañas).
const BLEND := 55.0
const BLEND_ASIDE := 60.0
## La ciudad, llana del todo hasta aquí, y hasta dónde sigue allanando (m desde el centro).
const TOWN := Vector2(142.0, 225.0)
## Crestas entre el claro de la ciudad y cada zona: altura, grosor y medio ancho del paso por donde cruza el camino.
## Por dónde se mete el río bajo la montaña, al oeste (x).
const CAVE := Vector2(-338.0, -356.0)
const RIDGE := 27.0
const RIDGE_WIDE := 17.0
const PASS := Vector2(12.0, 34.0)
## Montañas de los lados de cada brazo: dónde empiezan y dónde llegan arriba, y su altura. Las del fondo, en END.
const SIDES := Vector2(292.0, 350.0)
const SIDES_HIGH := 118.0
## Hasta dónde llega la vega de un río o una laguna, desde la orilla.
const VALLEY := Vector2(9.0, 52.0)
## Las lagunas de la ciénaga: a qué altura del camino y a qué distancia de él está el centro, lo que ocupan a lo largo y a lo ancho, y lo
## hondas que son (m). La última, el lago del Barquero, se come la montaña del fondo.
const POOLS := [[446.0, -56.0, 50.0, 41.0, 1.9], [452.0, 54.0, 54.0, 38.0, 1.7], [560.0, 50.0, 44.0, 38.0, 2.1], [548.0, -52.0, 34.0, 36.0, 1.5], [612.0, 100.0, 62.0, 56.0, 1.8], [664.0, 80.0, 54.0, 48.0, 1.8],
	[652.0, -50.0, 40.0, 36.0, 1.5], [722.0, -58.0, 52.0, 38.0, 1.8], [730.0, 58.0, 46.0, 36.0, 1.6], [796.0, -40.0, 34.0, 28.0, 1.4], [884.0, 0.0, 74.0, 112.0, 2.6]]
## En la ciénaga el camino es un terraplén bajo: desde dónde (v) y a qué altura sobre el agua; y dónde acaba, en el último muelle.
const DIKE := Vector2(385.0, 420.0)
const DIKE_HIGH := 0.36
const DIKE_END := Vector2(882.0, 868.0)
## Medio ancho de las sendas, y hasta dónde allanan.
const TRAIL := 1.3
const TRAIL_FLAT := 9.0
## Medio ancho del camino, y hasta dónde allana el terreno.
const ROAD := 2.6
const ROAD_FLAT := 10.0

var hills := _noise(3, 0.0078, 4)
var bumps := _noise(5, 0.07, 2)
var warp := _noise(9, 0.012, 3)
var crest := _noise(12, 0.02, 3)
var peaks := _noise(17, 0.0062, 5)
## Por cada brazo, la altura del camino cada Terrain.CELL metros desde el centro.
var road_high: Array[PackedFloat32Array] = [PackedFloat32Array()]
## Por cada punto de la rejilla, lo que hay a la orilla más cercana y a qué altura va el agua.
var shore := PackedFloat32Array()
## Las sendas: de dónde a dónde y a qué altura cada punta.
var trails := []
## Las lagunas, en su sitio: [centro, hacia dónde va el camino, medio largo, medio ancho, hondura].
var pools := []
## Lo que sale de cada fila: [alturas, zonas, reparto].
var rows := []


func _noise(number: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = number
	n.frequency = frequency
	n.fractal_octaves = octaves
	return n


func _initialize() -> void:
	var size := Terrain.SIZE
	Terrain.OUT  # Que esté cargado antes de repartir el trabajo.
	_find_shores()
	for one: Array in POOLS:
		var middle := Terrain.road(2, one[0], one[1])
		pools.append([Vector2(middle.x, middle.z), Terrain.road_way(2, one[0]) if one[1] != 0.0 else Terrain.OUT[2], one[2], one[3], one[4]])
	# Primero el perfil de cada camino: el del terreno, muy suavizado.
	var steep := 0.0
	for arm in range(1, 5):
		var raw := PackedFloat32Array()
		for j in int(Terrain.END / Terrain.CELL) + 40:
			var p := Terrain.road(arm, j * Terrain.CELL)
			raw.append(_land(p.x, p.z))
		var high := PackedFloat32Array()
		for j in raw.size():
			var sum := 0.0
			for k in range(-9, 10):
				sum += raw[clampi(j + k, 0, raw.size() - 1)]
			sum /= 19.0
			if arm == 1:
				sum = _to_bridge(sum, Terrain.CENTER.y - j * Terrain.CELL)
			elif arm == 2:
				var top := Terrain.WATER + DIKE_HIGH
				sum = lerpf(sum, top + clampf((sum - top) * 0.2, 0.0, 0.4), smoothstep(DIKE.x, DIKE.y, j * Terrain.CELL))
			high.append(sum)
		road_high.append(high)
		for j in range(1, int(Terrain.END / Terrain.CELL)):
			steep = maxf(steep, absf(high[j] - high[j - 1]) / Terrain.CELL)
	for place: Dictionary in GameData.PLACES:
		if place.has("trail"):
			var at: Vector2 = place["at"]
			var arm := Terrain.arm_of(at.x, at.y)
			# En diagonal, que parezca un desvío.
			var v := Terrain.to_arm(arm, at.x, at.y).y - 26.0
			var from := Terrain.road(arm, v)
			trails.append([Vector2(from.x, from.z), at, _road_high(arm, v), _place_high(place)])
	for fire: Dictionary in GameData.CAMPFIRES.slice(1):
		var at: Vector2 = fire["at"]
		var arm := Terrain.arm_of(at.x, at.y)
		var v := Terrain.to_arm(arm, at.x, at.y).y
		var from := Terrain.road(arm, v)
		trails.append([Vector2(from.x, from.z), at, _road_high(arm, v), _road_high(arm, v)])
	print("orillas y caminos ", Time.get_ticks_msec(), " ms")
	rows.resize(size.y)
	# Una fila cada vez, repartidas entre todos los núcleos.
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_row, size.y))
	print("filas ", Time.get_ticks_msec(), " ms")
	var heights := PackedFloat32Array()
	var paint := PackedByteArray()
	var parts := PackedByteArray()
	for row: Array in rows:
		heights.append_array(row[0])
		paint.append_array(row[1])
		parts.append_array(row[2])
	DirAccess.make_dir_recursive_absolute(OUT)
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, heights.to_byte_array())
	var mask := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, paint)
	var shares := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, parts)
	var grain := _noise(21, 0.02, 4).get_seamless_image(256, 256)
	grain.generate_mipmaps()
	var water := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGF, shore.to_byte_array())
	var errors := [ResourceSaver.save(image, OUT + "alturas.res", ResourceSaver.FLAG_COMPRESS), ResourceSaver.save(water, OUT + "rio.res", ResourceSaver.FLAG_COMPRESS),
		ResourceSaver.save(mask, OUT + "zonas.res", ResourceSaver.FLAG_COMPRESS), ResourceSaver.save(shares, OUT + "reparto.res", ResourceSaver.FLAG_COMPRESS),
		ResourceSaver.save(grain, OUT + "ruido.res", ResourceSaver.FLAG_COMPRESS)]
	# Lo empinado que es el camino: se tiene que poder andar entero.
	print("mapa ", errors, " ", size, " cuesta más empinada del camino ", snappedf(steep, 0.01))
	if OS.get_cmdline_user_args().size() > 0:
		_preview(heights, mask, shares, shore, OS.get_cmdline_user_args()[0])
	quit()


func _row(j: int) -> void:
	var size := Terrain.SIZE
	var heights := PackedFloat32Array()
	var paint := PackedByteArray()
	var parts := PackedByteArray()
	var z := Terrain.ORIGIN.y + j * Terrain.CELL
	for i in size.x:
		var x := Terrain.ORIGIN.x + i * Terrain.CELL
		var h := _land(x, z)
		var worn := 0.0
		for trail: Array in trails:
			var step := _along(trail, x, z)
			if step.x < TRAIL_FLAT:
				h = lerpf(h, lerpf(trail[2], trail[3], step.y), smoothstep(TRAIL_FLAT, TRAIL + 1.0, step.x))
				worn = maxf(worn, smoothstep(TRAIL + 1.4, TRAIL - 0.9, step.x) * 0.9)
		var arm := Terrain.arm_of(x, z)
		var v := Terrain.to_arm(arm, x, z).y
		var off := Terrain.road_gap(x, z)
		# El terraplén de la ciénaga es más estrecho, y no sigue más allá del último muelle.
		var ends := smoothstep(DIKE_END.x, DIKE_END.y, v) if arm == 2 else 1.0
		h = lerpf(h, _road_high(arm, v), smoothstep(ROAD_FLAT if arm != 2 else 7.5, ROAD, off) * ends)
		var flat := 0.0
		for place: Dictionary in GameData.PLACES:
			var at: Vector2 = place["at"]
			var near := smoothstep(float(place["radius"]) * 1.7, float(place["radius"]), Vector2(x, z).distance_to(at))
			if near > 0.0:
				h = lerpf(h, _place_high(place), near)
				flat = maxf(flat, near)
		# La ciudad, llana del todo y a altura 0.
		var out := Vector2(x, z).distance_to(Terrain.CENTER)
		h *= smoothstep(TOWN.x, TOWN.y, out)
		for fire: Dictionary in GameData.CAMPFIRES:
			var wide: float = fire["clear"] * 0.55
			worn = maxf(worn, smoothstep(wide + 1.6, wide - 1.2, Vector2(x, z).distance_to(fire["at"])))
		var k := (j * size.x + i) * 2
		var bed := _carve(x, z, h, shore[k], shore[k + 1])
		heights.append(bed.x)
		# Camino, fuera de las murallas (dentro lo empiedra el shader), y la tierra pisada del patio.
		var road := smoothstep(ROAD + 2.6, ROAD - 1.4, off) * ends * smoothstep(Terrain.GATE - 6.0, Terrain.GATE + 4.0, out)
		var yard := Vector2(maxf(absf(x) - 15.0, 0.0), maxf(absf(z + 5.0) - 17.0, 0.0)).length()
		var trodden := maxf(maxf(road, smoothstep(6.0, 0.0, yard) * 0.85), maxf(worn, bed.y))
		paint.append_array([int(clampf(trodden, 0.0, 1.0) * 255.0), int(flat * 255.0), 0])
		var shares := _shares(x, z)
		for zone in range(1, 5):
			parts.append(int(shares[zone] * 255.0))
	rows[j] = [heights, paint, parts]


func _road_high(arm: int, v: float) -> float:
	var at := clampf(v / Terrain.CELL, 0.0, road_high[arm].size() - 1.001)
	return lerpf(road_high[arm][int(at)], road_high[arm][int(at) + 1], fposmod(at, 1.0))


## Cuánto de cada zona hay en ese punto (cinco números que suman 1).
func _shares(x: float, z: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0, 0, 0, 0, 0])
	var p := Vector2(x, z) - Terrain.CENTER
	var arm := Terrain.arm_of(x, z)
	var along := Terrain.to_arm(arm, x, z)
	var part := smoothstep(BLEND * -0.5, BLEND * 0.5, _past_border(arm, along, x, z))
	# Entre dos brazos se mezclan a medias justo en la diagonal.
	var other := (2 if p.x < 0.0 else 3) if arm in [1, 4] else (1 if p.y < 0.0 else 4)
	var side := 0.5 - 0.5 * clampf((along.y - absf(along.x)) / BLEND_ASIDE, 0.0, 1.0)
	out[0] = 1.0 - part
	out[arm] = part * (1.0 - side)
	out[other] = part * side
	return out


## Lo que ese punto está más allá de la frontera del claro con su zona (m; dentro del claro, negativo). No va recta: hace eses lejos
## del camino.
func _past_border(arm: int, along: Vector2, x: float, z: float) -> float:
	var off := along.x - Terrain.road_u(arm, Terrain.BORDER)
	var bow := 24.0 * sin(off / 62.0 + arm * 2.0) * smoothstep(30.0, 110.0, absf(off))
	return along.y + bow + warp.get_noise_2d(x, z) * 26.0 - Terrain.BORDER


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
	# Al oeste el río se mete bajo la montaña: ahí no hay orilla, y por el final no se pasa al otro lado.
	var cave := smoothstep(CAVE.x, CAVE.y, x) if level < 10.0 else 0.0
	if gap < 0.0:
		h = level + 0.05 - River.DEPTH * smoothstep(0.0, lerpf(River.SHELF, 0.8, cave), -gap)
	elif cave < 0.5:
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
	var arm := Terrain.arm_of(at.x, at.y)
	if arm == 2:
		# En la ciénaga, una isla.
		return Terrain.WATER + 0.55
	return _land(at.x, at.y) if place.has("trail") else _road_high(arm, Terrain.to_arm(arm, at.x, at.y).y)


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


## El terreno sin camino, ciudad ni sitios.
func _land(x: float, z: float) -> float:
	var shares := _shares(x, z)
	var base := 0.0
	var high := 0.0
	for i in shares.size():
		base += float(BASE[i]) * shares[i]
		high += float(HILLS[i]) * shares[i]
	var h := base + hills.get_noise_2d(x, z) * 1.6 * high
	h += bumps.get_noise_2d(x, z) * 0.45
	# La ciénaga no es honda: se cruza andando. Y fuera de ella no hay agua.
	h = lerpf(maxf(h, Terrain.WATER + 0.4), maxf(h, Terrain.WATER - 0.55), smoothstep(0.35, 0.7, shares[2]))
	var k := (Terrain.row(z) * Terrain.SIZE.x + clampi(roundi((x - Terrain.ORIGIN.x) / Terrain.CELL), 0, Terrain.SIZE.x - 1)) * 2
	# La vega: casi llana junto al agua, con el terreno de siempre más allá.
	var gap := shore[k]
	if gap < VALLEY.y:
		h = lerpf(shore[k + 1] + 0.45 + maxf(gap, 0.0) * 0.05 + bumps.get_noise_2d(x, z) * 0.3, h, smoothstep(VALLEY.x, VALLEY.y, gap))
	var arm := Terrain.arm_of(x, z)
	var along := Terrain.to_arm(arm, x, z)
	var off := absf(along.x - Terrain.road_u(arm, along.y))
	var from := _past_border(arm, along, x, z) + warp.get_noise_2d(x * 1.3 + 400.0, z) * 14.0
	h += RIDGE * (1.0 + crest.get_noise_2d(x, z) * 0.9) * exp(-pow(from / RIDGE_WIDE, 2.0)) * smoothstep(PASS.x, PASS.y, off)
	# Montañas a los lados de cada brazo, que se abren y se cierran; donde pasa el río, siempre a la misma distancia.
	var edge := absf(along.x) + warp.get_noise_2d(x, z + 900.0) * 42.0
	var by_river := smoothstep(70.0, 150.0, absf(z - River.BRIDGE.y)) if arm == 1 else 1.0
	edge += peaks.get_noise_2d(x * 0.8 + 900.0, z * 0.8) * 70.0 * by_river
	edge += maxf(0.0, warp.get_noise_2d(signf(along.x) * 700.0 + arm * 90.0, along.y * 0.45) + 0.15) * 110.0 * by_river * smoothstep(300.0, 420.0, along.y)
	var wall := smoothstep(SIDES.x, SIDES.y, edge)
	# Más arriba cuanto más adentro de la sierra.
	var rise := wall + smoothstep(SIDES.y, 620.0, absf(along.x)) * 0.7
	var last := smoothstep(Terrain.END + 8.0, Terrain.END + 44.0, along.y + warp.get_noise_2d(x, z) * 10.0)
	rise = maxf(rise, last)
	# La montaña se abre para dejar pasar el agua, y donde hay una laguna.
	rise *= smoothstep(-2.0, 16.0, gap)
	if arm == 2:
		var pool := _pool(x, z)
		h = lerpf(h, Terrain.WATER - pool.y, pool.x)
		rise *= 1.0 - pool.x
	# Aristas: donde el ruido cambia de signo, la cresta.
	var ridged := 1.0 - absf(peaks.get_noise_2d(x, z)) * 2.2
	return h + rise * SIDES_HIGH * (0.55 + 0.55 * ridged + crest.get_noise_2d(x * 0.8, z * 0.8) * 0.16)


## Lo dentro que está ese punto de una laguna (0 a 1) y lo que cubre ahí. La orilla no es redonda: hace entrantes.
func _pool(x: float, z: float) -> Vector2:
	var best := Vector2.ZERO
	for one: Array in pools:
		var p := Vector2(x, z) - (one[0] as Vector2)
		if absf(p.x) + absf(p.y) > 260.0:
			continue
		var gone := Vector2(p.dot(one[1]) / float(one[2]), p.dot((one[1] as Vector2).orthogonal()) / float(one[3])).length()
		gone += warp.get_noise_2d(x * 1.6 + 70.0, z * 1.6) * 0.34 + bumps.get_noise_2d(x * 0.8, z * 0.8) * 0.06
		var inside := smoothstep(1.08, 0.72, gone)
		if inside > best.x:
			best = Vector2(inside, one[4])
	return best


## Plano visto desde arriba, con el norte arriba.
func _preview(heights: PackedFloat32Array, mask: Image, shares: Image, water: PackedFloat32Array, path: String) -> void:
	var tones := [Color("8fa050"), Color("3c5a34"), Color("3d5a50"), Color("4c4662"), Color("4c2526")]
	var size := Terrain.SIZE
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for j in range(1, size.y - 1):
		for i in range(1, size.x - 1):
			var h := heights[j * size.x + i]
			var m := mask.get_pixel(i, j)
			var s := shares.get_pixel(i, j)
			var c: Color = tones[0] * (1.0 - s.r - s.g - s.b - s.a) + tones[1] * s.r + tones[2] * s.g + tones[3] * s.b + tones[4] * s.a
			var slope := Vector2(heights[j * size.x + i + 1] - heights[j * size.x + i - 1], heights[(j + 1) * size.x + i] - heights[(j - 1) * size.x + i]) / 4.0
			c = c.lerp(Color("6d675f"), smoothstep(0.7, 1.1, slope.length()))
			if s.g > 0.5 and h < Terrain.WATER:
				c = Color("2b4a4a")
			c = c.lerp(Color("c9ae7b"), m.r).lerp(Color("c0a0b0"), m.g * 0.6)
			if water[(j * size.x + i) * 2] < 0.0:
				c = Color("3a9fcc")
			c = c * clampf(1.0 + slope.x * 0.7 + slope.y * 0.5, 0.35, 1.8)
			out.set_pixel(i, j, Color(c, 1.0))
	out.save_png(path)
