extends SceneTree
## Hace el relieve del mapa y lo guarda en assets/mapa/: alturas.res (una altura cada Terrain.CELL metros), zonas.res
## (rojo: camino; verde: sitio llano, como el cementerio; azul: zona, de 0 a 1) y ruido.res.
## Ejecutar: godot --headless --path . -s res://art/mapa/crear_mapa.gd
## Si cambias los números, vuelve a ejecutarlo. Las fronteras y los sitios están en GameData.

const OUT := "res://assets/mapa/"

# Por zona: altura media del suelo y de sus lomas (m).
const BASE := [0.0, 6.0, 0.75, 8.0, 19.0]
const HILLS := [5.5, 9.0, 1.5, 7.0, 13.0]
## Lo que tarda en pasar de una zona a otra.
const BLEND := 45.0
## Crestas entre zonas: altura, grosor y medio ancho del paso por donde cruza el camino.
const RIDGE := 27.0
const RIDGE_WIDE := 17.0
const PASS := Vector2(12.0, 34.0)
## Montañas de los lados: dónde empiezan y dónde llegan arriba (distancia al centro), y su altura.
const SIDES := Vector2(182.0, 226.0)
const SIDES_HIGH := 72.0
## Medio ancho del camino, y hasta dónde allana el terreno.
const ROAD := 2.4
const ROAD_FLAT := 10.0

var hills := _noise(3, 0.0095, 4)
var bumps := _noise(5, 0.07, 2)
var warp := _noise(9, 0.012, 3)
var crest := _noise(12, 0.02, 3)
## Altura del camino a cada paso de la rejilla.
var road_high := PackedFloat32Array()


func _noise(number: int, frequency: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = number
	n.frequency = frequency
	n.fractal_octaves = octaves
	return n


func _initialize() -> void:
	var size := Terrain.SIZE
	# Primero el perfil del camino: el del terreno, muy suavizado.
	var raw := PackedFloat32Array()
	for j in size.y:
		var z := Terrain.ORIGIN.y + j * Terrain.CELL
		raw.append(_land(Terrain.road_x(z), z))
	for j in size.y:
		var sum := 0.0
		for k in range(-9, 10):
			sum += raw[clampi(j + k, 0, size.y - 1)]
		road_high.append(sum / 19.0)
	var heights := PackedFloat32Array()
	heights.resize(size.x * size.y)
	var mask := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for j in size.y:
		var z := Terrain.ORIGIN.y + j * Terrain.CELL
		var bend := (Terrain.road_x(z + 1.0) - Terrain.road_x(z - 1.0)) * 0.5
		for i in size.x:
			var x := Terrain.ORIGIN.x + i * Terrain.CELL
			var h := _land(x, z)
			# Distancia de verdad al camino, aunque vaya en diagonal.
			var off := absf(x - Terrain.road_x(z)) / sqrt(1.0 + bend * bend)
			h = lerpf(h, road_high[j], smoothstep(ROAD_FLAT, ROAD, off))
			var flat := 0.0
			for place: Dictionary in GameData.PLACES:
				var at: Vector2 = place["at"]
				var near := smoothstep(float(place["radius"]) * 1.7, float(place["radius"]), Vector2(x, z).distance_to(at))
				if near > 0.0:
					h = lerpf(h, road_high[Terrain.row(at.y)], near)
					flat = maxf(flat, near)
			# El claro, llano del todo y a altura 0.
			var c := GameData.CLEARING
			var out := Vector2(maxf(maxf(c.position.x - x, x - c.end.x), 0.0), maxf(maxf(c.position.y - z, z - c.end.y), 0.0)).length()
			h *= smoothstep(10.0, 48.0, out)
			heights[j * size.x + i] = h
			var zone := _zone(x, z) / (GameData.ZONES.size() - 1)
			# Camino, y la tierra pisada donde espera el rival.
			var yard := Vector2(x - GameData.RIVAL_POS.x, z - GameData.RIVAL_POS.z).length()
			var trodden := maxf(smoothstep(ROAD + 2.6, ROAD - 1.4, off), smoothstep(7.5, 4.0, yard))
			mask.set_pixel(i, j, Color(trodden, flat, zone))
	DirAccess.make_dir_recursive_absolute(OUT)
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, heights.to_byte_array())
	var grain := _noise(21, 0.02, 4).get_seamless_image(256, 256)
	grain.generate_mipmaps()
	var errors := [ResourceSaver.save(image, OUT + "alturas.res", ResourceSaver.FLAG_COMPRESS), ResourceSaver.save(mask, OUT + "zonas.res", ResourceSaver.FLAG_COMPRESS),
		ResourceSaver.save(grain, OUT + "ruido.res", ResourceSaver.FLAG_COMPRESS)]
	# Lo empinado que es el camino: se tiene que poder andar entero.
	var steep := 0.0
	for j in range(1, size.y):
		steep = maxf(steep, absf(road_high[j] - road_high[j - 1]) / Terrain.CELL)
	print("mapa ", errors, " ", size, " cuesta más empinada del camino ", snappedf(steep, 0.01))
	if OS.get_cmdline_user_args().size() > 0:
		_preview(heights, mask, OS.get_cmdline_user_args()[0])
	quit()


## Zona en ese punto (0 a 4, con decimales en la frontera).
func _zone(x: float, z: float) -> float:
	var at := z + warp.get_noise_2d(x, z) * 26.0
	var zone := 0.0
	for i in GameData.ZONES.size() - 1:
		zone += smoothstep(BLEND * 0.5, -BLEND * 0.5, at - float(GameData.ZONES[i]["to"]))
	return zone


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
	var off := absf(x - Terrain.road_x(z))
	for i in GameData.ZONES.size() - 1:
		var from := z + warp.get_noise_2d(x * 1.3 + 400.0, z) * 40.0 - float(GameData.ZONES[i]["to"])
		h += RIDGE * (1.0 + crest.get_noise_2d(x, z) * 0.9) * exp(-pow(from / RIDGE_WIDE, 2.0)) * smoothstep(PASS.x, PASS.y, off)
	# Montañas alrededor.
	var edge := absf(x) + warp.get_noise_2d(x, z + 900.0) * 42.0
	var wall := smoothstep(SIDES.x, SIDES.y, edge)
	wall = maxf(wall, smoothstep(52.0, 88.0, z))
	wall = maxf(wall, smoothstep(-1525.0, -1558.0, z))
	return h + wall * SIDES_HIGH * (0.85 + crest.get_noise_2d(x * 0.7, z * 0.7) * 0.8)


## Plano visto desde arriba, con el norte a la derecha.
func _preview(heights: PackedFloat32Array, mask: Image, path: String) -> void:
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
			c = c * clampf(1.0 + slope.x * 0.7 + slope.y * 0.5, 0.35, 1.8)
			out.set_pixel(size.y - 1 - j, i, Color(c, 1.0))
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_CUBIC)
	out.save_png(path)
