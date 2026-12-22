extends SceneTree
## crear_piel.gd — Genera las dos texturas de detalle de la piel del protagonista, que usa
## assets/shaders/piel.gdshader. Se repiten sin costura y no dependen de las UV del cuerpo:
## el shader las proyecta desde la posición de cada punto en la T-pose.
##
## Uso (unos segundos; después, abrir el editor o pasar --import para que Godot las importe):
##     godot --headless --path . -s res://art/cara/crear_piel.gd
##
## - piel_relieve.png: el relieve fino. rg = pendiente de la altura (0,5 = plano), b = cuánto
##   hay de hueco (surcos y poros: 1 = nada, menos = más hondo).
## - piel_manchas.png: el color. r = pecas (cada una con su altura: cuanto más se baja el
##   corte, más salen), g = sangre (zonas más rojas), b = melanina (zonas más oscuras).
##
## Sale siempre lo mismo (semillas fijas).

const OUT := "res://assets/textures/piel/"
const SIZE := 512
## Placas de la piel y poros por lado de la textura.
const PLATES := 46
const PORES := 24
## Celdas de pecas por lado (como mucho una peca en cada una).
const FRECKLE_CELLS := 15


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_relief().save_png(OUT + "piel_relieve.png")
	_stains().save_png(OUT + "piel_manchas.png")
	print("Texturas de la piel en ", OUT)
	quit()


## Puntos al azar, uno por celda de una rejilla de n×n (en celdas).
func _points(n: int, rng: RandomNumberGenerator, jitter: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for y in n:
		for x in n:
			out.append(Vector2(x + 0.5 + rng.randf_range(-jitter, jitter), y + 0.5 + rng.randf_range(-jitter, jitter)))
	return out


func _relief() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var plates := _points(PLATES, rng, 0.42)
	var pores := _points(PORES, rng, 0.40)
	var pore_size := PackedFloat32Array()
	for i in pores.size():
		pore_size.append(rng.randf_range(0.07, 0.15) if rng.randf() < 0.8 else 0.0)
	var soft := _noise(3, 0.02)
	var height := PackedFloat32Array()
	height.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			# Placas: planas por dentro, con un surco fino donde se tocan dos.
			var p := Vector2(x + 0.5, y + 0.5) / SIZE * PLATES
			var near := _two_nearest(plates, PLATES, p)
			var h := smoothstep(0.0, 0.34, near.y - near.x) * 0.55
			# Poros: hoyos redondos.
			p = Vector2(x + 0.5, y + 0.5) / SIZE * PORES
			var cx := int(p.x)
			var cy := int(p.y)
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var i := posmod(cy + dy, PORES) * PORES + posmod(cx + dx, PORES)
					if pore_size[i] == 0.0:
						continue
					var c := pores[i] + Vector2(cx + dx - posmod(cx + dx, PORES), cy + dy - posmod(cy + dy, PORES))
					var d := p.distance_to(c) / pore_size[i]
					h -= 0.75 * exp(-d * d)
			height[y * SIZE + x] = h + (soft.get_pixel(x, y).r - 0.5) * 0.5
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var gx := height[y * SIZE + posmod(x + 1, SIZE)] - height[y * SIZE + posmod(x - 1, SIZE)]
			var gy := height[posmod(y + 1, SIZE) * SIZE + x] - height[posmod(y - 1, SIZE) * SIZE + x]
			img.set_pixel(x, y, Color(0.5 + gx * 0.6, 0.5 + gy * 0.6, clampf(0.55 + height[y * SIZE + x] * 0.8, 0.0, 1.0)))
	return img


## Distancia a los dos puntos más cercanos (x, el más cercano; y, el segundo), en celdas.
func _two_nearest(points: PackedVector2Array, n: int, p: Vector2) -> Vector2:
	var cx := int(p.x)
	var cy := int(p.y)
	var a := INF
	var b := INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var gx := posmod(cx + dx, n)
			var gy := posmod(cy + dy, n)
			var d := p.distance_to(points[gy * n + gx] + Vector2(cx + dx - gx, cy + dy - gy))
			if d < a:
				b = a
				a = d
			elif d < b:
				b = d
	return Vector2(a, b)


func _stains() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var blood := _noise(11, 0.012)
	var melanin := _noise(12, 0.022)
	var wobble := _noise(13, 0.05)
	var spots := PackedFloat32Array()
	spots.resize(SIZE * SIZE)
	var cell := float(SIZE) / FRECKLE_CELLS
	for center in _points(FRECKLE_CELLS, rng, 0.45):
		# Altura de la peca: las más altas son las primeras que salen. Muchas pequeñas y
		# pocas grandes.
		var top := rng.randf_range(0.25, 1.0)
		var radius := cell * lerpf(0.13, 0.34, pow(rng.randf(), 2.2))
		var squash := rng.randf_range(0.75, 1.0)
		var turn := rng.randf() * PI
		var reach := ceili(radius * 2.0)
		var c := center * cell
		for y in range(int(c.y) - reach, int(c.y) + reach + 1):
			for x in range(int(c.x) - reach, int(c.x) + reach + 1):
				var px := posmod(x, SIZE)
				var py := posmod(y, SIZE)
				var d := (Vector2(x, y) - c).rotated(turn)
				d.y /= squash
				# Borde irregular y suave.
				var r := d.length() / radius + (wobble.get_pixel(px, py).r - 0.5) * 0.7
				var v := top * (1.0 - smoothstep(0.45, 1.15, r))
				var i := py * SIZE + px
				spots[i] = maxf(spots[i], v)
	for y in SIZE:
		for x in SIZE:
			img.set_pixel(x, y, Color(spots[y * SIZE + x], blood.get_pixel(x, y).r, melanin.get_pixel(x, y).r))
	return img


## Ruido suave que se repite sin costura, de 0 a 1.
func _noise(noise_seed: int, frequency: float) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise.get_seamless_image(SIZE, SIZE)
