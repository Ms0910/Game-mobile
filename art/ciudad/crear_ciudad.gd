extends SceneTree
## Construye los modelos de la ciudad y de los sitios con historia y los deja en assets/models/ciudad/.
## Ejecutar: godot --headless --path . -s res://art/ciudad/crear_ciudad.gd [-- casa_1 torre…]   (sin nombres, todos)
## Dónde va cada uno, en scripts/world/city.gd y scripts/world/landmarks.gd.

const Taller := preload("res://art/ciudad/taller.gd")
const OUT := "res://assets/models/ciudad/"
## Materiales: textura, metros que abarca (ancho y alto), y lo que haya que cambiar en obra.gdshader.
const LOOKS := {
	"sillar": {"tile": Vector2(3.6, 3.6), "deep": 0.045, "moss": 0.40},
	"mamposteria": {"tile": Vector2(2.6, 2.6), "deep": 0.05, "moss": 0.45},
	"yeso": {"tile": Vector2(3.4, 3.4), "deep": 0.018, "moss": 0.12, "dyed": 1.0, "splash": 0.0, "rough": Vector2(0.97, 0.9)},
	"viga": {"tile": Vector2(1.2, 2.4), "deep": 0.0, "moss": 0.10, "rough": Vector2(0.9, 0.72)},
	"tablas": {"tile": Vector2(1.7, 2.6), "deep": 0.016, "moss": 0.12, "rough": Vector2(0.92, 0.74)},
	"tejas": {"tile": Vector2(2.5, 2.1), "deep": 0.055, "moss": 0.30, "splash": 0.0, "dyed": 0.55, "rough": Vector2(0.95, 0.68)},
	"corteza": {"tile": Vector2(3.2, 4.6), "deep": 0.09, "moss": 0.45, "bump": 1.3},
	"losas": {"tile": Vector2(3.4, 3.4), "deep": 0.03, "moss": 0.30},
	"roca": {"tile": Vector2(3.0, 3.0), "deep": 0.0, "moss": 0.45, "bump": 1.2},
	"marmol": {"texture": "roca", "tile": Vector2(2.2, 2.2), "deep": 0.0, "moss": 0.16, "splash": 0.0, "bump": 0.45, "rough": Vector2(0.7, 0.5)},
}

var _looks := {}
## Si hay alguien dentro: sin nadie, ni ventanas ni faroles encendidos.
var lived := true
var t: Taller


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_make_looks()
	var jobs := _jobs()
	var only := OS.get_cmdline_user_args()
	for id: String in jobs:
		if only.is_empty() or id in only:
			t = Taller.new(hash(id))
			lived = true
			(jobs[id] as Callable).call()
			t.save(OUT + id + ".res", _looks, id != "arbol_madre")
	quit()


## Lo que se construye aquí: su nombre y cómo.
func _jobs() -> Dictionary:
	return {
		"casa_1": _house.bind(1, {"wide": 7.4, "deep": 6.6, "floors": 2, "gable": true}),
		"casa_2": _house.bind(2, {"wide": 9.6, "deep": 6.4, "floors": 2, "gable": false, "dormers": 2}),
		"casa_3": _house.bind(3, {"wide": 6.2, "deep": 7.4, "floors": 3, "gable": true}),
		"casa_4": _house.bind(4, {"wide": 8.4, "deep": 6.8, "floors": 1, "gable": false, "dormers": 1}),
		"casa_5": _house.bind(5, {"wide": 8.0, "deep": 7.2, "floors": 3, "gable": false, "dormers": 1, "balcony": true}),
		"casa_6": _house.bind(6, {"wide": 7.8, "deep": 7.0, "floors": 2, "gable": true, "balcony": true, "shop": true}),
		"posada": _house.bind(7, {"wide": 14.0, "deep": 8.6, "floors": 3, "gable": false, "dormers": 3, "balcony": true, "shop": true}),
		"ruina_1": _burnt_house.bind(11, 7.6, 6.6), "ruina_2": _burnt_house.bind(12, 9.4, 6.2),
		"muralla": _rampart.bind(47.0), "muralla_corta": _rampart.bind(13.4), "torre": _tower, "puerta": _gate, "capilla": _chapel, "campanario": _belfry, "fragua": _smithy,
		"puesto": _stall, "pozo": _well, "banco": _bench, "farola_ciudad": _lamp, "alcorque": _tree_ring, "carreta": _cart, "barriles": _barrels,
		"valla": _fence, "molino": _windmill, "aspas": _sails, "estatua": _statue.bind(false), "coloso": _statue.bind(true), "vela": _candles,
		"estandarte_norte": _pennant.bind(Color(0.11, 0.27, 0.20)), "estandarte_oeste": _pennant.bind(Color(0.13, 0.24, 0.34)),
		"estandarte_este": _pennant.bind(Color(0.13, 0.11, 0.17)), "estandarte_sur": _pennant.bind(Color(0.38, 0.09, 0.05)), "guirnalda": _garland, "pajar": _haystack, "espantapajaros": _scarecrow,
		"estela": _stele, "monolito": _monolith, "arco_ruina": _ruined_arch, "columna": _column, "columna_rota": _broken_column,
		"escombro": _rubble, "atalaya": _watchtower, "barricada": _barricade, "pedestal": _pedestal, "altar": _altar, "indicador": _signpost,
		"raiz_arco": _root_arch, "raiz": _root, "tronco_hueco": _hollow_log, "arbol_madre": _mother_tree,
	}


func _make_looks() -> void:
	_make_stuff(LOOKS)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.10, 0.08)
	glass.roughness = 0.12
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.62, 0.27)
	glass.emission_energy_multiplier = 1.15
	glass.vertex_color_use_as_albedo = true
	_keep("cristal", glass)
	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.7, 0.35)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.60, 0.24)
	flame.emission_energy_multiplier = 3.2
	_keep("luz", flame)
	var rune := StandardMaterial3D.new()
	rune.albedo_color = Color(0.02, 0.12, 0.09)
	rune.emission_enabled = true
	rune.emission = Color(0.05, 0.95, 0.62)
	rune.emission_energy_multiplier = 1.25
	_keep("runa", rune)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.085, 0.080, 0.078)
	iron.metallic = 0.75
	iron.roughness = 0.58
	iron.vertex_color_use_as_albedo = true
	_keep("hierro", iron)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.52, 0.36, 0.16)
	bronze.metallic = 0.95
	bronze.roughness = 0.38
	_keep("bronce", bronze)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.03, 0.09, 0.10)
	water.roughness = 0.05
	water.metallic_specular = 0.8
	_keep("agua", water)
	for id: String in ["tela", "paja"]:
		var cloth := ShaderMaterial.new()
		cloth.shader = load("res://assets/shaders/tela.gdshader")
		cloth.set_shader_parameter("grain", load("res://assets/textures/ciudad/ruido.webp"))
		cloth.set_shader_parameter("straw", 1.0 if id == "paja" else 0.0)
		_keep(id, cloth)
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://assets/shaders/follaje.gdshader")
	leaf.set_shader_parameter("leaf", load("res://assets/textures/plantas/hojas.png"))
	leaf.set_shader_parameter("sway", 0.35)
	leaf.set_shader_parameter("through", 0.75)
	leaf.set_shader_parameter("bright", 1.5)
	leaf.set_shader_parameter("melt", Vector2(2.0, 5.0))
	leaf.set_shader_parameter("gold", 1.0)
	_keep("hojas_madre", leaf)


## Los materiales de obra: piedra, madera, teja…
func _make_stuff(all: Dictionary) -> void:
	for id: String in all:
		var look := ShaderMaterial.new()
		look.shader = load("res://assets/shaders/obra.gdshader")
		var texture: String = all[id].get("texture", id)
		look.set_shader_parameter("color", load("res://assets/textures/ciudad/%s_color.webp" % texture))
		look.set_shader_parameter("relief", load("res://assets/textures/ciudad/%s_relieve.webp" % texture))
		look.set_shader_parameter("grain", load("res://assets/textures/ciudad/ruido.webp"))
		for key: String in all[id]:
			if key != "texture":
				look.set_shader_parameter(key, all[id][key])
		_keep(id, look)


func _keep(id: String, look: Material) -> void:
	var path := OUT + id + ".tres"
	ResourceSaver.save(look, path)
	_looks[id] = load(path)


# --- Casas --------------------------------------------------------------------------------

const DARK := Color(0.80, 0.74, 0.70)


## Ventana en un hueco de la pared: marco, cruceta, alféizar y, si toca, contraventanas. `at`: el centro de abajo del hueco.
func _window(x: float, y: float, wide: float, high: float, z: float, shutters := true, deep := 0.16) -> void:
	var lit := t.rng.randf() < 0.55 and lived
	var before := t.paint
	t.paint = Color.WHITE if lit else Color(0.4, 0.4, 0.45)
	t.face("cristal" if lit else "hierro", [Vector3(x - wide * 0.5, y + high, z - deep), Vector3(x + wide * 0.5, y + high, z - deep), Vector3(x + wide * 0.5, y, z - deep), Vector3(x - wide * 0.5, y, z - deep)], Vector3.RIGHT, Vector3.DOWN)
	t.paint = DARK
	for side: float in [-1.0, 1.0]:
		t.box("viga", Vector3(x + side * (wide * 0.5 + 0.03), y + high * 0.5, z + 0.01), Vector3(0.11, high + 0.2, 0.14))
	t.box("viga", Vector3(x, y + high + 0.05, z + 0.02), Vector3(wide + 0.28, 0.13, 0.17))
	t.box("viga", Vector3(x, y - 0.05, z + 0.06), Vector3(wide + 0.34, 0.09, 0.26))
	for i in 2:
		t.box("viga", Vector3(x, y + high * (i + 1) / 3.0, z - deep + 0.02), Vector3(wide, 0.035, 0.04), Vector3.ZERO, 0.006)
	for i in 2:
		t.box("viga", Vector3(x + (i - 0.5) * wide * 0.36, y + high * 0.5, z - deep + 0.02), Vector3(0.035, high, 0.04), Vector3.ZERO, 0.006)
	if shutters:
		var tone: Color = [Color(0.55, 0.75, 0.62), Color(0.60, 0.70, 0.85), Color(0.95, 0.68, 0.52), Color(0.9, 0.85, 0.7)][t.rng.randi() % 4]
		for side: float in [-1.0, 1.0]:
			var open := t.rng.randf_range(0.08, 0.5)
			t.inside(Taller.turned(-side * open, x + side * (wide * 0.5 + 0.09), y, z + 0.07), func() -> void:
				t.paint = tone
				t.box("tablas", Vector3(side * wide * 0.25, high * 0.5, 0), Vector3(wide * 0.5, high, 0.045), Vector3.ZERO, 0.01, 1)
				t.paint = DARK
				for h: float in [0.2, 0.8]:
					t.box("viga", Vector3(side * wide * 0.25, high * h, 0.03), Vector3(wide * 0.46, 0.08, 0.03), Vector3.ZERO, 0.008))
	t.paint = before


func _door(x: float, wide: float, high: float, z: float, deep := 0.20, steps := 2) -> void:
	t.paint = Color(0.82, 0.62, 0.50) if t.rng.randf() < 0.5 else Color(0.62, 0.72, 0.62)
	t.box("tablas", Vector3(x, high * 0.5, z - deep), Vector3(wide, high, 0.09), Vector3.ZERO, 0.01, 1)
	t.paint = DARK
	for side: float in [-1.0, 1.0]:
		t.box("viga", Vector3(x + side * (wide * 0.5 + 0.07), high * 0.5, z), Vector3(0.18, high + 0.1, 0.22))
	t.box("viga", Vector3(x, high + 0.10, z + 0.02), Vector3(wide + 0.5, 0.22, 0.26))
	t.paint = Color.WHITE
	for h: float in [0.2, 0.78]:
		t.box("hierro", Vector3(x - wide * 0.08, high * h, z - deep + 0.06), Vector3(wide * 0.78, 0.06, 0.02), Vector3.ZERO, 0.004)
	var ring := []
	for i in 9:
		ring.append(Vector3(x + wide * 0.32 + cos(i * TAU / 8.0) * 0.06, high * 0.48 + sin(i * TAU / 8.0) * 0.06, z - deep + 0.075))
	t.tube("hierro", ring, [0.011], 6)
	for i in steps:
		t.box("losas", Vector3(x, 0.08 + 0.10 * (1 - i), z + 0.25 + 0.28 * i), Vector3(wide + 0.7 - i * 0.05, 0.16 if i == 1 else 0.36, 0.42), Vector3.ZERO, 0.03, 0)


## Farolillo de pared.
func _sconce(x: float, y: float, z: float) -> void:
	t.tube("hierro", [Vector3(x, y, z), Vector3(x, y + 0.12, z + 0.16), Vector3(x, y + 0.10, z + 0.32), Vector3(x, y, z + 0.34)], [0.014], 6)
	_lantern(Vector3(x, y - 0.18, z + 0.34), 0.75)


func _lantern(at: Vector3, size := 1.0) -> void:
	if lived:
		t.glow(at, size)
	t.inside(Transform3D(Basis.from_scale(Vector3.ONE * size), at), func() -> void:
		t.lathe("luz" if lived else "hierro", [Vector2(0.0, -0.11), Vector2(0.075, -0.10), Vector2(0.085, 0.10), Vector2(0.0, 0.11)], 6, 0.0, true)
		t.lathe("hierro", [Vector2(0.17, 0.13), Vector2(0.06, 0.23), Vector2(0.02, 0.26)], 6, 0.0, true)
		t.lathe("hierro", [Vector2(0.0, -0.17), Vector2(0.12, -0.16), Vector2(0.13, -0.12), Vector2(0.0, -0.12)], 6, 0.0, true)
		for i in 6:
			var a := TAU * i / 6.0
			t.beam("hierro", Vector3(sin(a) * 0.115, -0.13, cos(a) * 0.115), Vector3(sin(a) * 0.135, 0.14, cos(a) * 0.135), 0.018, 0.018, Vector3(sin(a), 0, cos(a)), 0.0))


## Pared de entramado: yeso entre vigas. De -wide/2 a wide/2, de 0 a high, mirando a +Z.
func _timber_wall(wide: float, high: float, windows: Array) -> void:
	var holes: Array = windows.map(func(x: float) -> Rect2: return Rect2(x, 0.95, 0.86, 1.15))
	t.paint = Color.WHITE
	t.wall("yeso", wide, high, holes, 0.16)
	for x: float in windows:
		_window(x, 0.95, 0.86, 1.15, 0.0)
	t.paint = DARK
	var post := func(x: float, thick: float) -> void:
		t.box("viga", Vector3(x, high * 0.5, 0.015), Vector3(thick, high, 0.13))
	for y: float in [0.11, high - 0.11]:
		t.box("viga", Vector3(0, y, 0.03), Vector3(wide + 0.1, 0.22, 0.17))
	for side: float in [-1.0, 1.0]:
		post.call(side * (wide * 0.5 - 0.09), 0.22)
	# Pies derechos a los lados de cada ventana y repartidos por lo demás; entre ellos, tornapuntas.
	var posts := [-wide * 0.5 + 0.09, wide * 0.5 - 0.09]
	for x: float in windows:
		posts.append_array([x - 0.56, x + 0.56])
	posts.sort()
	for i in range(1, posts.size() - 1):
		post.call(posts[i], 0.15)
	for i in posts.size() - 1:
		var a: float = posts[i]
		var b: float = posts[i + 1]
		if b - a < 0.45 or windows.any(func(x: float) -> bool: return x > a and x < b):
			if b - a > 0.45:
				t.beam("viga", Vector3(a, 0.2, 0.0), Vector3((a + b) * 0.5, 0.88, 0.0), 0.12, 0.11)
				t.beam("viga", Vector3(b, 0.2, 0.0), Vector3((a + b) * 0.5, 0.88, 0.0), 0.12, 0.11)
			continue
		t.box("viga", Vector3((a + b) * 0.5, high * 0.52, 0.0), Vector3(b - a, 0.14, 0.11))
		var up := i % 2 == 0
		t.beam("viga", Vector3(a, 0.2 if up else high * 0.5, 0.0), Vector3(b, high * 0.5 if up else 0.2, 0.0), 0.13, 0.10)
		t.beam("viga", Vector3(a, high * 0.55 if not up else high - 0.2, 0.0), Vector3(b, high - 0.2 if not up else high * 0.55, 0.0), 0.13, 0.10)


## Sillares en las esquinas, alternando el lado largo.
func _quoins(wide: float, deep: float, high: float) -> void:
	t.paint = Color(1.05, 1.02, 0.98)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var y := 0.0
			var i := 0
			while y < high - 0.1:
				var h := minf(t.rng.randf_range(0.30, 0.42), high - y)
				var long := 0.62 if i % 2 == 0 else 0.36
				var other := 0.36 if i % 2 == 0 else 0.62
				t.box("sillar", Vector3(sx * (wide * 0.5 - long * 0.5 + 0.05), y + h * 0.5, sz * (deep * 0.5 - other * 0.5 + 0.05)), Vector3(long, h - 0.015, other), Vector3.ZERO, 0.03, 0)
				y += h
				i += 1


func _house(number: int, how: Dictionary) -> void:
	t.rng.seed = number * 77
	var wide: float = how["wide"]
	var deep: float = how["deep"]
	var floors: int = how["floors"]
	var ground := 3.0
	var each := 2.75
	# Planta baja, de piedra.
	var door_x := t.rng.randf_range(-0.12, 0.12) * wide if not how.get("shop", false) else wide * 0.24
	for side in 4:
		var w := wide if side % 2 == 0 else deep
		var d := deep if side % 2 == 0 else wide
		t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO) * Taller.moved(0, 0, d * 0.5), func() -> void:
			var holes := []
			var windows := []
			if side == 0:
				holes.append(Rect2(door_x, 0.0, 1.15, 2.2))
				if how.get("shop", false):
					holes.append(Rect2(-wide * 0.18, 0.85, wide * 0.34, 1.35))
				else:
					for x: float in [-wide * 0.32, wide * 0.32]:
						if absf(x - door_x) > 1.4:
							windows.append(x)
			elif w > 5.0:
				windows = [-w * 0.2, w * 0.24] if side == 2 else [w * 0.12]
			for x: float in windows:
				holes.append(Rect2(x, 1.0, 0.8, 1.1))
			t.paint = Color.WHITE
			t.wall("mamposteria", w, ground, holes, 0.24, "sillar")
			for x: float in windows:
				_window(x, 1.0, 0.8, 1.1, 0.0, side == 0, 0.22)
			if side == 0:
				_door(door_x, 1.15, 2.2, 0.0)
				_sconce(door_x + 0.95, 2.05, 0.02)
				if how.get("shop", false):
					_shop_front(-wide * 0.18, wide * 0.34))
	t.paint = Color(0.92, 0.9, 0.88)
	t.box("mamposteria", Vector3(0, 0.14, 0), Vector3(wide + 0.24, 0.5, deep + 0.24), Vector3.ZERO, 0.06, 0)
	_quoins(wide, deep, ground)
	# Pisos de entramado: cada uno sale algo por encima del de abajo.
	var y := ground
	var w := wide
	var d := deep
	for i in range(1, floors):
		w += 0.5
		d += 0.7
		t.paint = DARK
		var n := int(w / 0.62)
		for k in n + 1:
			for side: float in [-1.0, 1.0]:
				t.box("viga", Vector3(lerpf(-w * 0.5 + 0.12, w * 0.5 - 0.12, k / float(n)), y + 0.02, side * (d * 0.5 - 0.28)), Vector3(0.15, 0.20, 0.74), Vector3.ZERO, 0.02)
		t.box("tablas", Vector3(0, y + 0.14, 0), Vector3(w - 0.04, 0.10, d - 0.04), Vector3.ZERO, 0.01, 0)
		for side in 4:
			var long := w if side % 2 == 0 else d
			var off := d if side % 2 == 0 else w
			var many := maxi(1, int(long / (2.7 if side % 2 == 0 else 3.6)))
			var windows := range(many).map(func(k: int) -> float: return (k + 0.5) / many * long - long * 0.5)
			t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0, y + 0.18, 0)) * Taller.moved(0, 0, off * 0.5), _timber_wall.bind(long, each - 0.18, windows))
		if i == 1 and how.get("balcony", false):
			_balcony(w * 0.62, y + 0.2, d * 0.5)
		y += each
	_roof(w, d, y, how)
	_chimney(Vector3(w * 0.28, 0, -d * 0.18), y + 3.6)
	# Trastos junto a la pared.
	t.paint = Color.WHITE
	if number % 2 == 1:
		_barrel(Vector3(-wide * 0.5 - 0.5, 0, deep * 0.32))
		_barrel(Vector3(-wide * 0.5 - 0.5, 0, deep * 0.32 - 0.72))
	else:
		for i in 14:
			t.tube("viga", [Vector3(wide * 0.5 + 0.2 + 0.24 * (i % 2), 0.13 + 0.21 * (i / 4), -1.2 + 0.24 * (i % 4)), Vector3(wide * 0.5 + 0.95, 0.13 + 0.21 * (i / 4), -1.2 + 0.24 * (i % 4))], [0.10], 7)
	t.solid(Vector3(0, y * 0.5, 0), Vector3(wide + 0.1, y, deep + 0.1))


func _roof(w: float, d: float, y: float, how: Dictionary) -> void:
	var front: bool = how["gable"]
	# `span`: lo que hay de alero a alero; `long`: lo que mide la cumbrera.
	var span := w if front else d
	var long := d if front else w
	var high := span * 0.62
	t.inside(Transform3D(Basis(Vector3.UP, 0.0 if front else PI * 0.5), Vector3(0, y, 0)), func() -> void:
		var out := 0.55
		var over := 0.65
		var drop := out * high / (span * 0.5)
		t.paint = Color.WHITE
		for side: float in [-1.0, 1.0]:
			var a := Vector3(0, high, -side * (long * 0.5 + over))
			var b := Vector3(0, high, side * (long * 0.5 + over))
			var c := Vector3(side * (span * 0.5 + out), -drop, side * (long * 0.5 + over))
			var e := Vector3(side * (span * 0.5 + out), -drop, -side * (long * 0.5 + over))
			t.slope("tejas", b, a, e, c, 0.13, 0.13)
			# Tejas de la cumbrera, una sobre otra.
		var n := int((long + over * 2.0) / 0.42)
		for i in n:
			var z := lerpf(-long * 0.5 - over + 0.2, long * 0.5 + over - 0.2, i / float(n - 1))
			var sag := 0.13 * sin(i / float(n - 1) * PI)
			t.inside(Transform3D(Basis(Vector3.RIGHT, 0.09), Vector3(0, high + 0.10 - sag, z)), func() -> void:
				t.tube("tejas", [Vector3(0, 0, -0.24), Vector3(0, 0, 0.24)], [0.155, 0.175], 8, 0.0, 0.8))
		for side: float in [-1.0, 1.0]:
			t.inside(Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0, 0, side * long * 0.5)), func() -> void:
				# El hastial: yeso, vigas y un ventanuco.
				t.paint = Color.WHITE
				t.face("yeso", [Vector3(-span * 0.5, 0, 0), Vector3(0, high, 0), Vector3(span * 0.5, 0, 0)], Vector3.RIGHT, Vector3.DOWN)
				t.paint = DARK
				t.box("viga", Vector3(0, 0.10, 0.03), Vector3(span, 0.22, 0.16))
				t.box("viga", Vector3(0, high * 0.46, 0.01), Vector3(span * 0.54, 0.16, 0.12))
				t.box("viga", Vector3(0, high * 0.72, 0.01), Vector3(0.16, high * 0.5, 0.11))
				for s: float in [-1.0, 1.0]:
					t.beam("viga", Vector3(s * span * 0.46, 0.05, 0.02), Vector3(s * 0.05, high - 0.1, 0.02), 0.18, 0.13)
					t.beam("viga", Vector3(s * span * 0.27, 0.15, 0.0), Vector3(s * span * 0.14, high * 0.46, 0.0), 0.13, 0.10)
					# La tabla del alero.
					t.beam("viga", Vector3(s * (span * 0.5 + out), -drop + 0.02, over), Vector3(0, high + 0.05, over), 0.24, 0.07)
				_window(0.0, high * 0.10 + 0.15, 0.62, high * 0.24, 0.05, false, 0.02)))
	if how.get("dormers", 0) > 0 and not front:
		var many: int = how["dormers"]
		for i in many:
			var x := ((i + 0.5) / many - 0.5) * w * 0.86
			t.inside(Taller.moved(x, y + high * 0.16, d * 0.5 - d * 0.5 * 0.16 - 0.15), _dormer)


## Buhardilla: mira a +Z y se mete en el tejado por detrás.
func _dormer() -> void:
	t.paint = Color.WHITE
	t.box("yeso", Vector3(0, 0.75, -0.9), Vector3(1.35, 1.5, 1.8), Vector3.ZERO, 0.0, 1)
	_window(0.0, 0.42, 0.72, 0.86, 0.04, false, 0.02)
	t.paint = DARK
	for side: float in [-1.0, 1.0]:
		t.box("viga", Vector3(side * 0.62, 0.75, 0.02), Vector3(0.14, 1.5, 0.12))
		t.beam("viga", Vector3(side * 0.95, 1.30, 0.28), Vector3(0, 2.16, 0.28), 0.16, 0.06)
	t.paint = Color.WHITE
	t.face("yeso", [Vector3(-0.68, 1.5, 0), Vector3(0, 2.1, 0), Vector3(0.68, 1.5, 0)], Vector3.RIGHT, Vector3.DOWN)
	for side: float in [-1.0, 1.0]:
		t.slope("tejas", Vector3(0, 2.1, side * 1.3 - 1.0), Vector3(0, 2.1, -side * 1.3 - 1.0), Vector3(side * 0.98, 1.24, -side * 1.3 - 1.0), Vector3(side * 0.98, 1.24, side * 1.3 - 1.0), 0.09, 0.02)


func _chimney(at: Vector3, top: float) -> void:
	t.paint = Color(0.95, 0.9, 0.86)
	t.box("mamposteria", at + Vector3(0, top * 0.5 + 1.6, 0), Vector3(0.85, top - 2.4, 0.72), Vector3.ZERO, 0.05, 0)
	t.box("sillar", at + Vector3(0, top + 0.42, 0), Vector3(1.05, 0.16, 0.92), Vector3.ZERO, 0.04, 0)
	for side: float in [-1.0, 1.0]:
		t.inside(Taller.moved(at.x + side * 0.2, top + 0.5, at.z), func() -> void:
			t.lathe("tejas", [Vector2(0.15, 0.0), Vector2(0.13, 0.42), Vector2(0.16, 0.46), Vector2(0.10, 0.46)], 10))


func _balcony(wide: float, y: float, z: float) -> void:
	t.paint = DARK
	for side: float in [-1.0, 1.0]:
		t.beam("viga", Vector3(side * wide * 0.42, y - 0.95, z - 0.25), Vector3(side * wide * 0.42, y, z + 0.85), 0.14, 0.14)
		t.box("viga", Vector3(side * wide * 0.5, y + 0.55, z + 0.98), Vector3(0.12, 1.15, 0.12))
		t.box("viga", Vector3(side * wide * 0.5, y + 1.05, z + 0.5), Vector3(0.09, 0.10, 1.0))
	t.box("tablas", Vector3(0, y + 0.02, z + 0.5), Vector3(wide + 0.15, 0.09, 1.08), Vector3.ZERO, 0.01, 0)
	t.box("viga", Vector3(0, y + 1.05, z + 0.98), Vector3(wide + 0.15, 0.11, 0.12))
	var n := int(wide / 0.24)
	for i in range(1, n):
		var x := lerpf(-wide * 0.5, wide * 0.5, i / float(n))
		t.lathe_at(Vector3(x, y + 0.06, z + 0.98), "viga", [Vector2(0.025, 0.0), Vector2(0.045, 0.25), Vector2(0.022, 0.5), Vector2(0.045, 0.75), Vector2(0.025, 0.95)], 6)
	for i in 3:
		_flowers(Vector3((i - 1) * wide * 0.3, y + 1.12, z + 1.12), 0.8)


## Jardinera con matas de colores.
func _flowers(at: Vector3, wide: float) -> void:
	t.paint = Color.WHITE
	t.box("tablas", at + Vector3(0, -0.10, 0), Vector3(wide, 0.18, 0.20), Vector3.ZERO, 0.012, 0)
	for i in int(wide * 16.0):
		var tone: Color = [Color(0.16, 0.30, 0.07), Color(0.20, 0.36, 0.10), Color(0.85, 0.20, 0.16), Color(0.95, 0.75, 0.25), Color(0.80, 0.45, 0.75)][t.rng.randi() % 5]
		t.paint = tone
		var size := t.rng.randf_range(0.035, 0.075)
		t.box("tela", at + Vector3(t.rng.randf_range(-0.47, 0.47) * wide, t.rng.randf_range(0.0, 0.17), t.rng.randf_range(-0.09, 0.13)), Vector3(size, size, size * 0.6),
			Vector3(t.rng.randf() * 3.0, t.rng.randf() * 3.0, 0), size * 0.3)


## Escaparate con mostrador y toldo.
func _shop_front(x: float, wide: float) -> void:
	t.paint = DARK
	t.face("cristal", [Vector3(x - wide * 0.5, 2.2, -0.22), Vector3(x + wide * 0.5, 2.2, -0.22), Vector3(x + wide * 0.5, 0.85, -0.22), Vector3(x - wide * 0.5, 0.85, -0.22)], Vector3.RIGHT, Vector3.DOWN)
	t.box("viga", Vector3(x, 0.84, 0.16), Vector3(wide + 0.3, 0.10, 0.62))
	t.box("viga", Vector3(x, 2.27, 0.02), Vector3(wide + 0.3, 0.16, 0.2))
	for i in 5:
		t.box("viga", Vector3(x + (i / 4.0 - 0.5) * wide, 1.52, -0.14), Vector3(0.07, 1.36, 0.08), Vector3.ZERO, 0.01)
	_awning(Vector3(x, 2.55, 0.05), wide + 0.6, 1.35, Color(0.62, 0.17, 0.13))
	for i in 9:
		t.paint = [Color(0.75, 0.25, 0.12), Color(0.85, 0.62, 0.20), Color(0.35, 0.48, 0.16)][i % 3]
		t.inside(Taller.moved(x + (i / 8.0 - 0.5) * wide * 0.85, 0.93, 0.22 + 0.1 * (i % 2)), func() -> void:
			t.lathe("tela", [Vector2(0.0, 0.0), Vector2(0.07, 0.02), Vector2(0.085, 0.08), Vector2(0.05, 0.14), Vector2(0.0, 0.15)], 8))


## Toldo a rayas que cuelga de la pared hacia +Z, con faldón en picos.
func _awning(at: Vector3, wide: float, deep: float, tone: Color) -> void:
	var strips := int(wide / 0.36)
	for i in strips:
		t.paint = tone if i % 2 == 0 else Color(0.80, 0.72, 0.56)
		var l := at.x + (i / float(strips) - 0.5) * wide
		var r := l + wide / strips
		var last := []
		for k in 6:
			var s := k / 5.0
			var y := at.y - deep * 0.42 * s - 0.10 * sin(s * PI)
			var here := [Vector3(l, y, at.z + deep * s), Vector3(r, y, at.z + deep * s)]
			if k > 0:
				t.face("tela", [last[0], last[1], here[1], here[0]], Vector3.RIGHT, Vector3.BACK)
				t.face("tela", [last[1] - Vector3(0, 0.01, 0), last[0] - Vector3(0, 0.01, 0), here[0] - Vector3(0, 0.01, 0), here[1] - Vector3(0, 0.01, 0)], Vector3.RIGHT, Vector3.BACK)
			last = here
		var tip: Vector3 = (last[0] + last[1]) * 0.5 - Vector3(0, 0.32, -0.02)
		t.face("tela", [last[0], last[1], tip], Vector3.RIGHT, Vector3.DOWN)
		t.face("tela", [last[1], last[0], tip], Vector3.RIGHT, Vector3.DOWN)


func _barrel(at: Vector3) -> void:
	t.inside(Taller.moved(at.x, at.y, at.z), func() -> void:
		t.paint = Color(0.95, 0.85, 0.75)
		t.lathe("tablas", [Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.33, 0.25), Vector2(0.345, 0.44), Vector2(0.33, 0.64), Vector2(0.27, 0.9), Vector2(0.245, 0.9), Vector2(0.24, 0.84), Vector2(0.0, 0.84)], 18)
		t.paint = Color.WHITE
		for y: float in [0.13, 0.30, 0.60, 0.77]:
			var r := 0.345 - 0.30 * pow(absf(y - 0.45), 2.0) * 1.35
			t.lathe("hierro", [Vector2(r, y - 0.025), Vector2(r + 0.012, y - 0.022), Vector2(r + 0.012, y + 0.022), Vector2(r, y + 0.025)], 18, 0.0, true))


## Casa quemada: paredes rotas, vigas carbonizadas y lo que cayó dentro.
func _burnt_house(number: int, wide: float, deep: float) -> void:
	t.rng.seed = number * 31
	for side in 4:
		var w := wide if side % 2 == 0 else deep
		var d := deep if side % 2 == 0 else wide
		t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO) * Taller.moved(0, 0, d * 0.5), func() -> void:
			# Sillarejo mellado: por columnas, cada una a su altura.
			var n := int(w / 0.55)
			var tall := 3.2 if side in [1, 2] else 1.9
			for i in n:
				var x := (i + 0.5) / n * w - w * 0.5
				var h := maxf(0.35, tall + 0.9 * sin(i * 0.9 + number) + t.rng.randf_range(-0.45, 0.45) - (2.2 if absf(x - w * 0.1) < 0.75 and side == 0 else 0.0))
				t.paint = Color(0.9, 0.88, 0.86, 0.62 if h > 2.0 else 0.35)
				t.box("mamposteria", Vector3(x, h * 0.5, 0), Vector3(w / n + 0.03, h, 0.5), Vector3(0, 0, t.rng.randf_range(-0.012, 0.012)), 0.07, 0)
			t.solid(Vector3(0, 1.4, 0), Vector3(w, 2.8, 0.55)))
	t.paint = Color(0.8, 0.8, 0.8, 0.0)
	# Lo que queda del armazón.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var h := t.rng.randf_range(3.2, 5.6)
			t.beam("viga", Vector3(sx * wide * 0.44, 0, sz * deep * 0.44), Vector3(sx * wide * 0.44 + t.rng.randf_range(-0.2, 0.2), h, sz * deep * 0.43), 0.24, 0.24)
	t.beam("viga", Vector3(-wide * 0.44, 3.5, -deep * 0.44), Vector3(wide * 0.44, 3.3, -deep * 0.44), 0.24, 0.24)
	t.beam("viga", Vector3(-wide * 0.44, 3.4, deep * 0.44), Vector3(-wide * 0.44, 3.5, -deep * 0.44), 0.24, 0.24)
	for i in 5:
		var x := lerpf(-wide * 0.42, wide * 0.3, i / 4.0)
		t.beam("viga", Vector3(x, 3.5, -deep * 0.44), Vector3(x + 0.15, 5.6 - 0.35 * i, -deep * 0.08 + 0.25 * i), 0.16, 0.18)
	for i in 9:
		var a := t.rng.randf() * TAU
		var p := Vector3(t.rng.randf_range(-0.34, 0.34) * wide, 0.25 + 0.06 * i, t.rng.randf_range(-0.34, 0.34) * deep)
		var way := Vector3(cos(a), t.rng.randf_range(-0.12, 0.45), sin(a)) * t.rng.randf_range(1.0, 2.1)
		t.beam("viga", p - way * 0.5, p + way, 0.17, 0.20)
	for i in 26:
		t.paint = Color(0.7, 0.68, 0.66, t.rng.randf_range(0.2, 0.7))
		t.rubble("mamposteria" if i % 3 else "tejas", Vector3(t.rng.randf_range(-0.55, 0.55) * wide, 0.12, t.rng.randf_range(-0.55, 0.62) * deep), t.rng.randf_range(0.18, 0.5))
	t.paint = Color(0.85, 0.82, 0.8, 0.35)
	t.box("mamposteria", Vector3(wide * 0.3, 3.2, -deep * 0.40), Vector3(1.0, 6.4, 0.85), Vector3(0.012, 0, 0.02), 0.07, 0)


# --- Murallas ------------------------------------------------------------------------------

const WALL_HIGH := 9.6


func _merlons(from: Vector3, to: Vector3, facing: Vector3) -> void:
	var n := int(from.distance_to(to) / 1.75)
	for i in n:
		var p := from.lerp(to, (i + 0.5) / n)
		t.inside(Transform3D(Basis.looking_at(-facing), p), func() -> void:
			t.box("sillar", Vector3(0, 0.55, 0), Vector3(1.05, 1.1, 0.55), Vector3.ZERO, 0.05, 0)
			t.box("sillar", Vector3(0, 1.16, 0), Vector3(1.18, 0.14, 0.70), Vector3.ZERO, 0.04, 0))


## Tramo de muralla de `wide` metros: +Z mira afuera.
func _rampart(wide: float) -> void:
	var h := WALL_HIGH
	var parts := maxi(1, roundi(wide / 12.0))
	for side in 2:
		t.inside(Transform3D(Basis(Vector3.UP, side * PI), Vector3.ZERO), func() -> void:
			t.paint = Color.WHITE
			# Talud abajo, paño y cornisa.
			var n := parts * 3
			for i in n:
				var l := (i / float(n) - 0.5) * wide
				var r := l + wide / n
				t.face("sillar", [Vector3(l, 2.2, 1.7), Vector3(r, 2.2, 1.7), Vector3(r, -0.5, 2.35), Vector3(l, -0.5, 2.35)], Vector3.RIGHT, Vector3.DOWN)
				t.face("sillar", [Vector3(l, h, 1.62), Vector3(r, h, 1.62), Vector3(r, 2.2, 1.7), Vector3(l, 2.2, 1.7)], Vector3.RIGHT, Vector3.DOWN)
			t.box("sillar", Vector3(0, 2.24, 1.72), Vector3(wide, 0.22, 0.22), Vector3.ZERO, 0.05, 0)
			t.box("sillar", Vector3(0, h - 0.1, 1.74), Vector3(wide, 0.34, 0.5), Vector3.ZERO, 0.06, 0)
			var teeth := int(wide / 1.6)
			for i in teeth:
				t.box("sillar", Vector3((i / float(teeth - 1) - 0.5) * (wide - 1.0), h - 0.46, 1.78), Vector3(0.36, 0.5, 0.42), Vector3.ZERO, 0.05, 0)
			t.box("sillar", Vector3(0, h + 0.45, 1.72), Vector3(wide, 0.9, 0.48), Vector3.ZERO, 0.04, 0)
			if side == 0:
				_merlons(Vector3(-wide * 0.5, h + 0.9, 1.72), Vector3(wide * 0.5, h + 0.9, 1.72), Vector3.BACK)
			for i in parts:
				var x := (i + 0.5) / parts * wide - wide * 0.5
				# Contrafuertes.
				t.box("sillar", Vector3(x, 3.3, 2.0), Vector3(1.5, 7.6, 1.0), Vector3.ZERO, 0.07, 0)
				t.box("sillar", Vector3(x, 7.2, 1.85), Vector3(1.62, 0.5, 0.95), Vector3(0.6, 0, 0), 0.06, 0)
				if side == 0:
					t.paint = Color(0.12, 0.11, 0.1)
					t.box("sillar", Vector3(x + wide / parts * 0.5, 5.4, 1.62), Vector3(0.18, 1.5, 0.14), Vector3.ZERO, 0.0)
					t.paint = Color.WHITE
				else:
					_ivy(Vector3(x + wide / parts * 0.5, 0, 1.75), 3.6, 6.5)
				_banner(Vector3(x, 6.6, 2.55), 1.15, 3.6))
	t.paint = Color(0.9, 0.9, 0.9)
	t.box("losas", Vector3(0, h + 0.0, 0), Vector3(wide, 0.12, 3.2), Vector3.ZERO, 0.0, 0)
	t.solid(Vector3(0, h * 0.5, 0), Vector3(wide, h + 4.0, 4.4))


## Hiedra pegada a una pared que mira a +Z.
func _ivy(at: Vector3, wide: float, high: float) -> void:
	for i in 260:
		var u := t.rng.randfn(0.0, 0.30)
		var v := pow(t.rng.randf(), 1.5)
		if absf(u) > 0.75 - v * 0.5:
			continue
		t.paint = Color(0.15, 0.24, 0.06).lerp(Color(0.34, 0.30, 0.08), t.rng.randf() * t.rng.randf())
		var s := t.rng.randf_range(0.10, 0.20)
		var p := at + Vector3(u * wide + sin(v * 7.0 + at.x) * 0.35, 0.1 + v * high, 0.04 + t.rng.randf() * 0.12)
		var turn := Basis.from_euler(Vector3(t.rng.randf_range(-0.7, 0.2), t.rng.randf_range(-0.6, 0.6), t.rng.randf_range(-0.8, 0.8)))
		t.face("tela", [p + turn * Vector3(-s * 0.7, s * 0.4, 0), p + turn * Vector3(0, s, 0.03), p + turn * Vector3(s * 0.7, s * 0.4, 0), p + turn * Vector3(0, -s, 0.05)], Vector3.RIGHT, Vector3.DOWN)
	t.paint = Color.WHITE


## Estandarte largo: verde con la seta del micelio y remate en dos picos. Cuelga de `at`.
func _banner(at: Vector3, wide: float, long: float, tone := Color(0.11, 0.27, 0.20)) -> void:
	t.tube("viga", [at + Vector3(-wide * 0.62, 0.05, 0.0), at + Vector3(wide * 0.62, 0.05, 0.0)], [0.045], 7)
	const ROWS := 14
	const COLS := 6
	var spot := func(u: float, v: float, out: float) -> Vector3:
		return at + Vector3(u * wide * 0.5, -v * long, 0.05 + 0.07 * sin(v * 6.0 + u * 2.0 + at.x) * v + out)
	for side: float in [1.0, -1.0]:
		for r in ROWS:
			for c in COLS:
				var u := c / float(COLS) * 2.0 - 1.0
				var w := (c + 1) / float(COLS) * 2.0 - 1.0
				var v := r / float(ROWS)
				var y := (r + 1) / float(ROWS)
				var tail := func(k: float) -> float: return y + (0.10 * absf(k) if r == ROWS - 1 else 0.0)
				var edge := absf(u + w) * 0.5 > 0.7
				t.paint = Color(0.62, 0.46, 0.17) if edge else tone
				var q := [spot.call(u, v, 0.0), spot.call(w, v, 0.0), spot.call(w, tail.call(w), 0.0), spot.call(u, tail.call(u), 0.0)]
				if side < 0.0:
					q = [q[1], q[0], q[3], q[2]]
				t.face("tela", q, Vector3.RIGHT, Vector3.DOWN)
	# La seta.
	t.paint = Color(0.88, 0.86, 0.74)
	var cap := []
	for i in 11:
		var a := PI * i / 10.0
		cap.append(spot.call(-cos(a) * 0.55, 0.42 - sin(a) * 0.15 * wide / 1.15, 0.02))
	t.face("tela", cap, Vector3.RIGHT, Vector3.DOWN)
	t.face("tela", [spot.call(-0.14, 0.42, 0.02), spot.call(0.14, 0.42, 0.02), spot.call(0.22, 0.58, 0.02), spot.call(-0.22, 0.58, 0.02)], Vector3.RIGHT, Vector3.DOWN)
	t.paint = Color.WHITE


func _tower() -> void:
	var h := 14.5
	t.paint = Color.WHITE
	t.lathe("sillar", [Vector2(6.0, -0.5), Vector2(5.1, 2.6), Vector2(4.9, 2.9), Vector2(4.75, h)], 32, 32.4)
	t.lathe("sillar", [Vector2(4.95, 2.7), Vector2(5.2, 2.75), Vector2(5.2, 3.0), Vector2(4.9, 3.1)], 32, 32.4, true)
	for i in 20:
		var a := TAU * i / 20.0
		t.inside(Taller.turned(a), func() -> void:
			t.box("sillar", Vector3(0, h - 0.35, 5.0), Vector3(0.45, 0.9, 0.8), Vector3.ZERO, 0.06, 0))
	t.lathe("sillar", [Vector2(4.7, h), Vector2(5.55, h + 0.02), Vector2(5.55, h + 1.3), Vector2(5.0, h + 1.3), Vector2(5.0, h + 0.4), Vector2(0.0, h + 0.4)], 32, 32.4, true)
	for i in 14:
		t.inside(Taller.turned(TAU * i / 14.0), func() -> void:
			t.box("sillar", Vector3(0, h + 1.85, 5.27), Vector3(1.15, 1.15, 0.55), Vector3.ZERO, 0.05, 0)
			t.box("sillar", Vector3(0, h + 2.48, 5.27), Vector3(1.3, 0.14, 0.7), Vector3.ZERO, 0.04, 0))
	# Cuerpo de arriba y tejado de aguja.
	t.lathe("sillar", [Vector2(3.5, h + 0.4), Vector2(3.4, h + 4.2)], 28, 21.6)
	t.lathe("tejas", [Vector2(4.35, h + 3.75), Vector2(3.5, h + 4.9), Vector2(1.9, h + 8.0), Vector2(0.75, h + 11.0), Vector2(0.06, h + 13.6)], 28, 25.0)
	t.lathe("tablas", [Vector2(3.3, h + 4.0), Vector2(4.35, h + 3.72)], 28, 21.6)
	t.lathe_at(Vector3(0, h + 13.5, 0), "bronce", [Vector2(0.0, 0.0), Vector2(0.10, 0.02), Vector2(0.17, 0.2), Vector2(0.06, 0.38), Vector2(0.03, 1.2), Vector2(0.0, 1.5)], 12)
	for i in 4:
		t.inside(Taller.turned(TAU * i / 4.0 + 0.4), func() -> void:
			for y: float in [5.5, 10.2]:
				var z := lerpf(4.9, 4.75, y / h) - 0.02
				t.paint = Color(0.9, 0.88, 0.86)
				t.arch("sillar", Vector3(0, y + 0.9, z - 0.05), 0.42, 0.26, 0.42, 7)
				for s: float in [-1.0, 1.0]:
					t.box("sillar", Vector3(s * 0.55, y + 0.35, z), Vector3(0.26, 1.15, 0.42), Vector3.ZERO, 0.03)
				t.paint = Color.WHITE
				t.box("cristal", Vector3(0, y + 0.52, z - 0.06), Vector3(0.84, 1.45, 0.2), Vector3.ZERO, 0.0)
				t.box("hierro", Vector3(0, y + 0.5, z + 0.08), Vector3(0.05, 1.5, 0.05), Vector3.ZERO, 0.0)
				t.box("hierro", Vector3(0, y + 0.6, z + 0.08), Vector3(0.84, 0.05, 0.05), Vector3.ZERO, 0.0)
			t.box("cristal", Vector3(0, h + 2.4, 3.36), Vector3(0.7, 1.2, 0.2), Vector3.ZERO, 0.0)
			t.arch("sillar", Vector3(0, h + 3.0, 3.38), 0.35, 0.2, 0.4, 7))
	t.solid(Vector3(0, 7, 0), Vector3(9.6, 16, 9.6))
	t.solid(Vector3(0, 7, 0), Vector3(9.6, 16, 9.6), PI * 0.25)


## Puerta de la ciudad: +Z mira afuera. Se pasa por un arco de PASSAGE metros.
const PASSAGE := 7.0


func _gate() -> void:
	var half := PASSAGE * 0.5
	var deep := 9.0
	var h := 13.0
	t.paint = Color.WHITE
	for side: float in [-1.0, 1.0]:
		var x := side * (half + 3.6)
		# Dos torres cuadradas, con el talud abajo.
		t.inside(Taller.moved(x, 0, 0), func() -> void:
			for turn in 4:
				var w := 7.2 if turn % 2 == 0 else deep
				var off := deep * 0.5 if turn % 2 == 0 else 3.6
				t.inside(Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO) * Taller.moved(0, 0, off), func() -> void:
					var holes := [Rect2(0, 6.2, 0.9, 2.0)] if turn % 2 == 0 else []
					t.wall("sillar", w, h + 4.0, holes, 0.4)
					if not holes.is_empty():
						t.box("cristal", Vector3(0, 7.2, -0.36), Vector3(0.9, 2.0, 0.05), Vector3.ZERO, 0.0)
						t.arch("sillar", Vector3(0, 8.2, 0.0), 0.45, 0.32, 0.3, 7)
						t.box("sillar", Vector3(0, 6.1, 0.08), Vector3(1.5, 0.22, 0.4), Vector3.ZERO, 0.04, 0)
					t.box("sillar", Vector3(0, 0.9, 0.10), Vector3(w + 0.5, 2.8, 0.5), Vector3.ZERO, 0.12, 0)
					t.box("sillar", Vector3(0, 9.6, 0.08), Vector3(w + 0.3, 0.3, 0.36), Vector3.ZERO, 0.06, 0)
					var n := int(w / 0.8)
					for i in n:
						t.box("sillar", Vector3((i + 0.5) / n * w - w * 0.5, h + 3.5, 0.2), Vector3(0.36, 0.8, 0.6), Vector3.ZERO, 0.05, 0)
					t.box("sillar", Vector3(0, h + 4.5, 0.28), Vector3(w + 1.1, 1.3, 0.5), Vector3.ZERO, 0.05, 0)
					_merlons(Vector3(-w * 0.5, h + 5.1, 0.28), Vector3(w * 0.5, h + 5.1, 0.28), Vector3.BACK))
			t.box("losas", Vector3(0, h + 4.0, 0), Vector3(7.4, 0.2, deep + 0.2), Vector3.ZERO, 0.0, 0)
			# Tejado a cuatro aguas.
			t.lathe("tejas", [Vector2(5.1, h + 6.0), Vector2(3.2, h + 8.6), Vector2(1.1, h + 13.0), Vector2(0.05, h + 16.0)], 4, 26.0, true, PI * 0.25)
			t.lathe("sillar", [Vector2(4.2, h + 4.0), Vector2(4.2, h + 6.2)], 4, 24.0, true, PI * 0.25)
			t.lathe_at(Vector3(0, h + 15.9, 0), "bronce", [Vector2(0.0, 0.0), Vector2(0.12, 0.02), Vector2(0.2, 0.24), Vector2(0.07, 0.45), Vector2(0.035, 1.5), Vector2(0.0, 1.9)], 12)
			_banner(Vector3(0, 9.2, deep * 0.5 + 0.35), 2.2, 5.6)
			t.inside(Taller.turned(PI), _banner.bind(Vector3(0, 9.2, deep * 0.5 + 0.35), 2.2, 5.6)))
		t.solid(Vector3(x, 8, 0), Vector3(7.3, 18, deep + 0.2))
		# Brasero de pared.
		for face_z: float in [-1.0, 1.0]:
			t.inside(Taller.turned(0.0 if face_z > 0.0 else PI, side * (half + 0.9) , 0.0, face_z * (deep * 0.5 + 0.30)), func() -> void:
				_sconce(0, 3.6, 0.0)
				_lantern(Vector3(0, 3.42, 0.34), 1.6))
	# El cuerpo del medio, sobre el arco.
	for face_z: float in [-1.0, 1.0]:
		t.inside(Transform3D(Basis(Vector3.UP, 0.0 if face_z > 0.0 else PI), Vector3.ZERO), func() -> void:
			var z := deep * 0.5 - 1.0
			t.paint = Color(1.02, 1.0, 0.97)
			t.arch("sillar", Vector3(0, 4.4, z + 0.1), half, 0.85, 0.7, 17, 0.12)
			t.arch("sillar", Vector3(0, 4.4, z + 0.32), half + 0.85, 0.25, 0.55, 19, 0.10)
			t.paint = Color.WHITE
			# El paño de encima, a tiras que siguen el arco.
			var n := 22
			for i in n:
				var l := (i / float(n) - 0.5) * PASSAGE
				var r := l + PASSAGE / n
				var low := func(x: float) -> float:
					var a := acos(clampf(x / (half + 0.6), -1.0, 1.0))
					return 4.4 + sin(a) * (half + 0.6) * (1.0 + 0.12 * sin(a))
				t.face("sillar", [Vector3(l, h, z), Vector3(r, h, z), Vector3(r, low.call(r), z), Vector3(l, low.call(l), z)], Vector3.RIGHT, Vector3.DOWN)
				t.face("sillar", [Vector3(l, low.call(l) - 0.6, z), Vector3(r, low.call(r) - 0.6, z), Vector3(r, low.call(r) - 0.6, -0.1), Vector3(l, low.call(l) - 0.6, -0.1)], Vector3.RIGHT, Vector3.FORWARD)
			t.box("sillar", Vector3(0, h - 2.2, z + 0.12), Vector3(PASSAGE, 0.3, 0.35), Vector3.ZERO, 0.06, 0)
			t.box("sillar", Vector3(0, h + 0.4, z + 0.10), Vector3(PASSAGE, 0.9, 0.5), Vector3.ZERO, 0.05, 0)
			_merlons(Vector3(-half, h + 0.85, z + 0.1), Vector3(half, h + 0.85, z + 0.1), Vector3.BACK)
			# El escudo: la seta, en bronce, dentro de un disco.
			t.inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, h - 3.6, z + 0.12)), func() -> void:
				t.lathe("sillar", [Vector2(1.05, 0.0), Vector2(1.05, 0.22), Vector2(0.86, 0.26), Vector2(0.84, 0.12), Vector2(0.0, 0.12)], 28, 0.0, true))
			var cap := []
			for i in 13:
				var a := PI * i / 12.0
				cap.append(Vector3(-cos(a) * 0.6, h - 3.62 + sin(a) * 0.5, z + 0.30))
			t.face("bronce", cap, Vector3.RIGHT, Vector3.DOWN)
			t.box("bronce", Vector3(0, h - 3.92, z + 0.27), Vector3(0.26, 0.6, 0.08), Vector3.ZERO, 0.02))
	# Rastrillo a medio subir y las dos hojas abiertas.
	for i in 9:
		var x := (i / 8.0 - 0.5) * (PASSAGE - 0.3)
		t.box("hierro", Vector3(x, 6.9, 1.6), Vector3(0.13, 3.8, 0.13), Vector3.ZERO, 0.02)
		t.lathe_at(Vector3(x, 4.7, 1.6), "hierro", [Vector2(0.0, 0.0), Vector2(0.09, 0.32)], 4)
	for y: float in [5.4, 6.4, 7.4]:
		t.box("hierro", Vector3(0, y, 1.6), Vector3(PASSAGE, 0.13, 0.10), Vector3.ZERO, 0.02)
	for side: float in [-1.0, 1.0]:
		t.inside(Taller.turned(side * -1.38, side * (half - 0.12), 0, -1.4), func() -> void:
			t.paint = Color(0.8, 0.7, 0.62)
			t.box("tablas", Vector3(-side * half * 0.5, 2.7, 0), Vector3(half - 0.1, 5.4, 0.2), Vector3.ZERO, 0.03, 1)
			t.paint = Color.WHITE
			for y: float in [0.7, 2.7, 4.7]:
				t.box("hierro", Vector3(-side * half * 0.5, y, 0), Vector3(half - 0.2, 0.22, 0.26), Vector3.ZERO, 0.02))


# --- Edificios grandes ----------------------------------------------------------------------

## Ventana ojival con vidriera: el centro de abajo en `at`, mirando a +Z.
func _lancet(at: Vector3, wide: float, high: float, glow: Color) -> void:
	t.paint = Color(1.05, 1.03, 1.0)
	var r := wide * 0.5
	t.arch("sillar", at + Vector3(0, high - r, 0), r, 0.24, 0.42, 9, 0.35)
	for side: float in [-1.0, 1.0]:
		t.box("sillar", at + Vector3(side * (r + 0.12), (high - r) * 0.5, 0), Vector3(0.24, high - r, 0.42), Vector3.ZERO, 0.03, 0)
	t.box("sillar", at + Vector3(0, -0.12, 0.06), Vector3(wide + 0.7, 0.24, 0.55), Vector3.ZERO, 0.04, 0)
	var pane := [at + Vector3(-r, 0, 0.02), at + Vector3(-r, high - r, 0.02)]
	for i in range(1, 8):
		var a := PI * (1.0 - i / 8.0)
		pane.append(at + Vector3(cos(a) * r, high - r + sin(a) * r * (1.0 + 0.35 * sin(a)), 0.02))
	pane.append_array([at + Vector3(r, high - r, 0.02), at + Vector3(r, 0, 0.02)])
	t.paint = glow
	t.face("cristal", pane, Vector3.RIGHT, Vector3.DOWN)
	t.paint = Color.WHITE
	t.box("hierro", at + Vector3(0, high * 0.52, 0.06), Vector3(0.07, high, 0.07), Vector3.ZERO, 0.0)
	for i in int(high / 0.7):
		t.box("hierro", at + Vector3(0, 0.4 + i * 0.7, 0.06), Vector3(wide, 0.04, 0.05), Vector3.ZERO, 0.0)


## La Capilla del Micelio: nave alta, rosetón, contrafuertes y aguja. +Z es la entrada.
func _chapel() -> void:
	var w := 11.0
	var long := 19.0
	var h := 9.0
	t.paint = Color.WHITE
	for side in 4:
		var across := w if side % 2 == 0 else long
		var off := long * 0.5 if side % 2 == 0 else w * 0.5
		t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO) * Taller.moved(0, 0, off), func() -> void:
			t.paint = Color.WHITE
			t.wall("sillar", across, h, [Rect2(0, 0, 2.6, 3.4)] if side == 0 else [], 0.7)
			t.box("sillar", Vector3(0, 0.35, 0.12), Vector3(across + 0.6, 1.0, 0.5), Vector3.ZERO, 0.08, 0)
			t.box("sillar", Vector3(0, h - 0.15, 0.14), Vector3(across + 0.5, 0.34, 0.5), Vector3.ZERO, 0.07, 0)
			if side % 2 == 1:
				for i in 5:
					var x := (i / 4.0 - 0.5) * (long - 1.0)
					t.paint = Color.WHITE
					t.box("sillar", Vector3(x, 3.2, 0.75), Vector3(0.95, 6.8, 1.6), Vector3.ZERO, 0.08, 0)
					t.box("sillar", Vector3(x, 6.9, 0.60), Vector3(1.05, 0.5, 1.75), Vector3(0.55, 0, 0), 0.06, 0)
					t.inside(Taller.moved(x, 7.6, 0.35), func() -> void:
						t.lathe("sillar", [Vector2(0.42, 0.0), Vector2(0.36, 0.7), Vector2(0.02, 2.1)], 4, 0.0, true, PI * 0.25))
					if i < 4:
						_lancet(Vector3(x + (long - 1.0) / 8.0, 2.3, 0.04), 1.35, 5.0, [Color(0.5, 1.0, 0.8), Color(1.0, 0.8, 0.45), Color(0.55, 0.8, 1.0)][i % 3])
			elif side == 0:
				t.arch("sillar", Vector3(0, 2.1, 0.12), 1.3, 0.5, 0.8, 11, 0.15)
				t.arch("sillar", Vector3(0, 2.1, 0.42), 1.8, 0.35, 0.6, 13, 0.15)
				for s: float in [-1.0, 1.0]:
					t.lathe_at(Vector3(s * 1.62, 0, 0.5), "sillar", [Vector2(0.28, 0.0), Vector2(0.28, 0.25), Vector2(0.18, 0.32), Vector2(0.17, 1.9), Vector2(0.27, 2.05), Vector2(0.27, 2.25)], 12)
					t.inside(Taller.turned(-s * 0.95, s * 1.28, 0, -0.4), func() -> void:
						t.paint = Color(0.62, 0.72, 0.62)
						t.box("tablas", Vector3(-s * 0.62, 1.6, 0), Vector3(1.24, 3.2, 0.1), Vector3.ZERO, 0.02, 1)
						t.paint = Color.WHITE)
				t.box("cristal", Vector3(0, 1.7, -3.2), Vector3(2.6, 3.4, 0.05), Vector3.ZERO, 0.0)
				for i in 3:
					t.box("losas", Vector3(0, 0.10 + 0.14 * (2 - i), 0.7 + 0.42 * i), Vector3(5.0 + i * 0.5, 0.2 + 0.28 * (2 - i), 0.5), Vector3.ZERO, 0.03, 0))
	# Tejado muy empinado y sus dos hastiales, con el rosetón delante.
	var high := 8.6
	for side: float in [-1.0, 1.0]:
		t.paint = Color(0.74, 0.80, 0.90)
		t.slope("tejas", Vector3(0, h + high, side * (long * 0.5 + 0.1)), Vector3(0, h + high, -side * (long * 0.5 + 0.1)), Vector3(side * (w * 0.5 + 0.5), h - 0.7, -side * (long * 0.5 + 0.1)), Vector3(side * (w * 0.5 + 0.5), h - 0.7, side * (long * 0.5 + 0.1)), 0.14, 0.12)
		t.paint = Color.WHITE
		t.inside(Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(0, h, side * long * 0.5)), func() -> void:
			t.face("sillar", [Vector3(-w * 0.5 - 0.3, 0, 0.02), Vector3(0, high + 0.6, 0.02), Vector3(w * 0.5 + 0.3, 0, 0.02)], Vector3.RIGHT, Vector3.DOWN)
			for s: float in [-1.0, 1.0]:
				t.beam("sillar", Vector3(s * (w * 0.5 + 0.5), -0.3, 0.05), Vector3(0, high + 0.9, 0.05), 0.5, 0.7, Vector3.BACK, 0.05))
	t.inside(Taller.moved(0, h + 0.7, long * 0.5 + 0.02), func() -> void:
		var ring := 1.75
		t.arch("sillar", Vector3(0, 0, 0.12), ring, 0.35, 0.6, 15)
		t.inside(Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO), func() -> void: t.arch("sillar", Vector3(0, 0, 0.12), ring, 0.35, 0.6, 15))
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 1) / 12.0
			t.paint = [Color(0.45, 1.0, 0.78), Color(1.0, 0.78, 0.38), Color(0.5, 0.78, 1.0)][i % 3]
			t.face("cristal", [Vector3(0, 0, 0.05), Vector3(sin(a) * ring, cos(a) * ring, 0.05), Vector3(sin(b) * ring, cos(b) * ring, 0.05)], Vector3.RIGHT, Vector3.DOWN)
			t.paint = Color.WHITE
			t.beam("sillar", Vector3(0, 0, 0.1), Vector3(sin(a) * ring, cos(a) * ring, 0.1), 0.10, 0.18)
		for r: float in [0.45, 1.1]:
			var circle := range(25).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 24.0) * r, sin(i * TAU / 24.0) * r, 0.12))
			t.tube("sillar", circle, [0.07], 6))
	# La aguja, sobre el crucero.
	t.inside(Taller.moved(0, h + high - 1.6, -long * 0.18), func() -> void:
		t.paint = Color.WHITE
		t.lathe("sillar", [Vector2(1.55, -1.5), Vector2(1.45, 3.0), Vector2(1.75, 3.1), Vector2(1.75, 3.4)], 8, 0.0, true, PI / 8.0)
		for i in 8:
			t.inside(Taller.turned(TAU * i / 8.0), func() -> void:
				t.box("cristal", Vector3(0, 1.7, 1.33), Vector3(0.5, 1.7, 0.1), Vector3.ZERO, 0.0))
		t.paint = Color(0.74, 0.80, 0.90)
		t.lathe("tejas", [Vector2(1.95, 3.3), Vector2(1.2, 5.2), Vector2(0.5, 9.0), Vector2(0.03, 13.0)], 8, 10.0, true, PI / 8.0)
		t.paint = Color.WHITE
		t.lathe("bronce", [Vector2(0.0, 12.8), Vector2(0.14, 12.9), Vector2(0.2, 13.1), Vector2(0.05, 13.3), Vector2(0.03, 14.4), Vector2(0.55, 14.35), Vector2(0.42, 14.75), Vector2(0.0, 14.95)], 14))
	t.solid(Vector3(0, 6, 0), Vector3(w + 2.4, 14, long + 0.6))


func _belfry() -> void:
	var h := 21.0
	t.paint = Color.WHITE
	for side in 4:
		t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO) * Taller.moved(0, 0, 3.0), func() -> void:
			t.paint = Color.WHITE
			t.wall("sillar", 6.0, h, [Rect2(0, 0, 1.3, 2.3)] if side == 0 else [], 0.5)
			if side == 0:
				_door(0, 1.3, 2.3, 0.0, 0.3)
			for y: float in [5.6, 12.0, 17.4, h]:
				t.box("sillar", Vector3(0, y, 0.10), Vector3(6.6, 0.32, 0.5), Vector3.ZERO, 0.06, 0)
			for s: float in [-1.0, 1.0]:
				t.box("sillar", Vector3(s * 2.75, 8.7, 0.16), Vector3(0.9, 17.4, 0.5), Vector3.ZERO, 0.06, 0)
			_lancet(Vector3(0, 7.2, 0.02), 1.0, 3.2, Color(1.0, 0.8, 0.45))
			# El reloj, con las horas de bronce.
			t.inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 14.8, 0.02)), func() -> void:
				t.lathe("sillar", [Vector2(1.95, 0.0), Vector2(1.95, 0.28), Vector2(1.65, 0.32), Vector2(1.62, 0.12), Vector2(0.0, 0.12)], 32, 0.0, true))
			for i in 12:
				var a := TAU * i / 12.0
				t.box("bronce", Vector3(sin(a) * 1.36, 14.8 + cos(a) * 1.36, 0.17), Vector3(0.10, 0.34 if i % 3 == 0 else 0.2, 0.06), Vector3(0, 0, -a), 0.01)
			t.beam("bronce", Vector3(0, 14.8, 0.22), Vector3(-0.55, 15.35, 0.22), 0.12, 0.04)
			t.beam("bronce", Vector3(0, 14.8, 0.24), Vector3(0.35, 15.98, 0.24), 0.08, 0.04)
			# Arriba, abierto: se ve la campana.
			for s: float in [-1.0, 1.0]:
				t.box("sillar", Vector3(s * 2.45, h + 2.2, -0.45), Vector3(1.1, 4.4, 1.1), Vector3.ZERO, 0.06, 0)
			t.arch("sillar", Vector3(0, h + 2.4, -0.35), 1.9, 0.55, 0.8, 13)
			t.box("sillar", Vector3(0, h + 4.75, -0.3), Vector3(6.3, 0.75, 1.0), Vector3.ZERO, 0.07, 0)
			t.box("sillar", Vector3(0, h + 0.55, 0.0), Vector3(3.8, 0.9, 0.35), Vector3.ZERO, 0.05, 0))
	t.box("tablas", Vector3(0, h + 0.1, 0), Vector3(6.0, 0.2, 6.0), Vector3.ZERO, 0.0, 0)
	t.box("viga", Vector3(0, h + 4.0, 0), Vector3(5.6, 0.4, 0.4))
	t.lathe_at(Vector3(0, h + 1.5, 0), "bronce", [Vector2(1.25, 0.0), Vector2(1.18, 0.12), Vector2(0.92, 0.6), Vector2(0.76, 1.4), Vector2(0.62, 1.8), Vector2(0.2, 2.0), Vector2(0.12, 2.35)], 28)
	t.paint = Color(0.74, 0.80, 0.90)
	t.lathe("tejas", [Vector2(5.0, h + 4.9), Vector2(3.1, h + 7.0), Vector2(1.1, h + 12.0), Vector2(0.05, h + 16.5)], 4, 28.0, true, PI * 0.25)
	t.paint = Color.WHITE
	t.lathe_at(Vector3(0, h + 16.4, 0), "bronce", [Vector2(0.0, 0.0), Vector2(0.14, 0.02), Vector2(0.24, 0.3), Vector2(0.07, 0.55), Vector2(0.04, 2.0), Vector2(0.0, 2.5)], 12)
	t.solid(Vector3(0, 7, 0), Vector3(6.6, 16, 6.6))


## Fragua: casa baja abierta por delante, con el horno encendido, el yunque y las armas.
func _smithy() -> void:
	t.paint = Color.WHITE
	for side in [1, 2, 3]:
		var w := 9.0 if side == 2 else 7.0
		var off := 3.5 if side == 2 else 4.5
		t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO) * Taller.moved(0, 0, off), func() -> void:
			t.wall("mamposteria", w, 3.2)
			t.inside(Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.45)), func() -> void: t.wall("mamposteria", w, 3.2)))
	t.paint = DARK
	for x: float in [-4.3, 0.0, 4.3]:
		t.box("viga", Vector3(x, 1.6, 3.4), Vector3(0.28, 3.2, 0.28))
		for s: float in [-1.0, 1.0]:
			t.beam("viga", Vector3(x, 2.3, 3.4), Vector3(x + s * 0.8, 3.15, 3.4), 0.14, 0.16)
	t.box("viga", Vector3(0, 3.3, 3.4), Vector3(9.4, 0.3, 0.32))
	_roof(9.2, 7.2, 3.35, {"gable": false})
	t.paint = Color(0.85, 0.8, 0.78, 0.6)
	t.box("mamposteria", Vector3(-2.2, 0.55, -2.2), Vector3(2.6, 1.1, 1.7), Vector3.ZERO, 0.06, 0)
	t.box("mamposteria", Vector3(-2.2, 5.0, -2.6), Vector3(1.6, 8.6, 1.1), Vector3.ZERO, 0.06, 0)
	t.glow(Vector3(-2.2, 1.6, -1.6), 3.0)
	t.box("luz", Vector3(-2.2, 1.12, -1.95), Vector3(1.5, 0.10, 0.9), Vector3.ZERO, 0.03)
	for i in 18:
		t.paint = Color(0.5, 0.5, 0.5, 0.0)
		t.rubble("mamposteria", Vector3(-2.2 + t.rng.randf_range(-0.8, 0.8), 1.19, -1.95 + t.rng.randf_range(-0.45, 0.45)), 0.13)
	t.paint = Color.WHITE
	t.lathe_at(Vector3(0.6, 0, 0.4), "viga", [Vector2(0.40, 0.0), Vector2(0.38, 0.62), Vector2(0.0, 0.62)], 14)
	t.box("hierro", Vector3(0.6, 0.72, 0.4), Vector3(0.34, 0.2, 0.26), Vector3.ZERO, 0.03)
	t.box("hierro", Vector3(0.6, 0.92, 0.4), Vector3(0.72, 0.22, 0.28), Vector3.ZERO, 0.03)
	t.tube("hierro", [Vector3(0.9, 0.95, 0.4), Vector3(1.15, 0.98, 0.4), Vector3(1.42, 1.02, 0.4)], [0.12, 0.08, 0.01], 10)
	_barrel(Vector3(3.6, 0, -2.4))
	for i in 5:
		t.beam("hierro", Vector3(2.0 + i * 0.42, 1.0, -2.96), Vector3(2.0 + i * 0.42, 2.3, -2.98), 0.07, 0.02)
		t.box("viga", Vector3(2.0 + i * 0.42, 2.38, -2.97), Vector3(0.22, 0.05, 0.05), Vector3.ZERO, 0.01)
	_sconce(4.3, 2.6, 3.55)
	t.solid(Vector3(0, 2, -3.3), Vector3(9.2, 4, 0.6))
	for s: float in [-1.0, 1.0]:
		t.solid(Vector3(s * 4.35, 2, 0), Vector3(0.6, 4, 7.0))
	t.solid(Vector3(-2.2, 1, -2.2), Vector3(2.6, 2, 1.7))
	t.solid(Vector3(0.6, 0.5, 0.4), Vector3(0.8, 1, 0.8))


# --- Lo pequeño ------------------------------------------------------------------------------

func _stall() -> void:
	t.paint = DARK
	for x: float in [-1.5, 1.5]:
		t.box("viga", Vector3(x, 1.25, -0.7), Vector3(0.12, 2.5, 0.12))
		t.box("viga", Vector3(x, 1.02, 0.7), Vector3(0.12, 2.04, 0.12))
	t.paint = Color(1.0, 0.92, 0.85)
	t.box("tablas", Vector3(0, 0.86, 0.15), Vector3(3.0, 0.08, 1.2), Vector3.ZERO, 0.015, 0)
	t.box("tablas", Vector3(0, 0.45, 0.72), Vector3(3.0, 0.8, 0.06), Vector3.ZERO, 0.012, 1)
	_awning(Vector3(0, 2.62, -0.9), 3.5, 2.0, Color(0.70, 0.42, 0.12))
	for b in 5:
		var x := -1.2 + b * 0.6
		t.paint = Color(1.0, 0.9, 0.75)
		t.box("tablas", Vector3(x, 0.97, 0.2), Vector3(0.52, 0.16, 0.7), Vector3(0.12, 0, 0), 0.01, 0)
		var tone: Color = [Color(0.70, 0.13, 0.08), Color(0.85, 0.50, 0.10), Color(0.30, 0.42, 0.10), Color(0.62, 0.36, 0.16), Color(0.45, 0.14, 0.32)][b]
		for i in 22:
			t.paint = tone * t.rng.randf_range(0.8, 1.2)
			t.inside(Taller.moved(x + t.rng.randf_range(-0.2, 0.2), 1.04 + 0.03 * (i / 8), 0.2 + t.rng.randf_range(-0.28, 0.28)), func() -> void:
				t.lathe("tela", [Vector2(0.0, 0.0), Vector2(0.052, 0.02), Vector2(0.058, 0.05), Vector2(0.03, 0.095), Vector2(0.0, 0.1)], 7))
	_lantern(Vector3(1.4, 1.75, 0.85), 0.9)
	t.solid(Vector3(0, 1, 0), Vector3(3.2, 2, 1.7))


func _well() -> void:
	t.paint = Color.WHITE
	t.lathe("mamposteria", [Vector2(1.25, -0.2), Vector2(1.2, 0.85)], 24)
	t.lathe("sillar", [Vector2(1.32, 0.85), Vector2(1.34, 1.02), Vector2(0.86, 1.02), Vector2(0.84, 0.3)], 24, 0.0, true)
	t.lathe("agua", [Vector2(0.86, 0.42), Vector2(0.0, 0.42)], 24)
	t.paint = DARK
	for s: float in [-1.0, 1.0]:
		t.box("viga", Vector3(s * 1.05, 1.7, 0), Vector3(0.16, 2.2, 0.18))
	t.tube("viga", [Vector3(-1.2, 2.2, 0), Vector3(1.35, 2.2, 0)], [0.11], 10)
	t.tube("viga", [Vector3(0.1, 2.2, 0.0), Vector3(0.1, 1.45, 0.11)], [0.018], 6)
	t.inside(Taller.moved(0.1, 1.1, 0.11), func() -> void:
		t.lathe("tablas", [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.17, 0.32), Vector2(0.15, 0.32), Vector2(0.12, 0.08)], 12))
	t.paint = Color.WHITE
	for s: float in [-1.0, 1.0]:
		t.slope("tejas", Vector3(s * 1.5, 3.4, 0), Vector3(-s * 1.5, 3.4, 0), Vector3(-s * 1.5, 2.55, s * 1.25), Vector3(s * 1.5, 2.55, s * 1.25), 0.08, 0.03)
	t.solid(Vector3(0, 1, 0), Vector3(2.4, 2, 2.4))


func _bench() -> void:
	t.paint = Color.WHITE
	for s: float in [-1.0, 1.0]:
		t.box("sillar", Vector3(s * 0.7, 0.22, 0), Vector3(0.22, 0.44, 0.45), Vector3.ZERO, 0.04, 0)
	t.box("losas", Vector3(0, 0.49, 0), Vector3(1.9, 0.12, 0.52), Vector3.ZERO, 0.03, 0)
	t.solid(Vector3(0, 0.4, 0), Vector3(1.9, 0.8, 0.55))


func _lamp() -> void:
	t.paint = Color.WHITE
	t.lathe("sillar", [Vector2(0.34, 0.0), Vector2(0.34, 0.22), Vector2(0.24, 0.30), Vector2(0.18, 0.62), Vector2(0.10, 0.70)], 8, 0.0, true)
	t.lathe("hierro", [Vector2(0.075, 0.6), Vector2(0.055, 1.6), Vector2(0.09, 1.66), Vector2(0.05, 1.74), Vector2(0.045, 3.6), Vector2(0.09, 3.66), Vector2(0.0, 3.8)], 10)
	for s: float in [-1.0, 1.0]:
		var curl := []
		for i in 12:
			var a := i / 11.0
			curl.append(Vector3(s * (0.04 + 0.62 * sin(a * PI * 0.5)), 3.15 + 0.52 * sin(a * PI * 0.72), 0))
		t.tube("hierro", curl, [0.03, 0.026], 7)
		_lantern(Vector3(s * 0.66, 3.22, 0), 1.35)
	t.solid(Vector3(0, 1.5, 0), Vector3(0.5, 3, 0.5))


## Bancal redondo de piedra en el que crece el Árbol Madre, con banco corrido y runas.
func _tree_ring() -> void:
	t.paint = Color.WHITE
	t.lathe("sillar", [Vector2(9.7, -0.3), Vector2(9.55, 0.45), Vector2(9.65, 0.45), Vector2(9.65, 0.62), Vector2(8.9, 0.62), Vector2(8.85, 1.3), Vector2(9.0, 1.32), Vector2(9.0, 1.52), Vector2(8.35, 1.52), Vector2(8.3, 0.8)], 64, 57.6, true)
	for i in 16:
		t.inside(Taller.turned(TAU * i / 16.0), func() -> void:
			t.box("sillar", Vector3(0, 0.85, 8.95), Vector3(0.75, 1.75, 0.8), Vector3.ZERO, 0.07, 0)
			t.lathe_at(Vector3(0, 1.72, 8.95), "sillar", [Vector2(0.3, 0.0), Vector2(0.34, 0.12), Vector2(0.18, 0.3), Vector2(0.24, 0.5), Vector2(0.0, 0.72)], 10)
			_rune(Vector3(0, 0.95, 9.37), 0.5, i))
	for i in 8:
		t.solid(Vector3.ZERO + Vector3(0, 1.2, 0), Vector3(19.0 * 0.40, 4, 19.0), TAU * i / 16.0)


## Signo del micelio, que brilla: rayas al azar pero siempre las mismas. Mira a +Z.
func _rune(at: Vector3, size: float, number: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 13 + 5
	var spots := [Vector2(0, 1), Vector2(-0.45, 0.45), Vector2(0.45, 0.45), Vector2(0, 0), Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0, -1)]
	t.beam("runa", at + Vector3(0, size * 0.5, 0), at - Vector3(0, size * 0.5, 0), size * 0.09, 0.03, Vector3.BACK, 0.0)
	for i in 3:
		var a: Vector2 = spots[dice.randi() % 7] * size * 0.5
		var b: Vector2 = spots[dice.randi() % 7] * size * 0.5
		if a.distance_to(b) > 0.05:
			t.beam("runa", at + Vector3(a.x, a.y, 0), at + Vector3(b.x, b.y, 0), size * 0.08, 0.03, Vector3.BACK, 0.0)


func _wheel(at: Vector3, radius: float, turn := Vector3.ZERO) -> void:
	t.inside(Transform3D(Basis.from_euler(turn), at), func() -> void:
		var rim := range(25).map(func(i: int) -> Vector3: return Vector3(0, cos(i * TAU / 24.0), sin(i * TAU / 24.0)) * radius)
		t.tube("viga", rim, [0.055], 6)
		t.tube("hierro", rim.map(func(p: Vector3) -> Vector3: return p * 1.07), [0.02], 5)
		for i in 8:
			var a := TAU * i / 8.0
			t.beam("viga", Vector3.ZERO, Vector3(0, cos(a), sin(a)) * radius, 0.055, 0.055, Vector3.RIGHT)
		t.tube("viga", [Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0)], [0.11], 10))


func _cart() -> void:
	t.paint = Color(1.0, 0.9, 0.82)
	t.inside(Transform3D(Basis(Vector3.BACK, 0.0) * Basis(Vector3.RIGHT, 0.07), Vector3(0, 0.62, 0)), func() -> void:
		t.box("tablas", Vector3(0, 0.12, 0), Vector3(1.3, 0.08, 2.5), Vector3.ZERO, 0.01, 2)
		for s: float in [-1.0, 1.0]:
			t.box("tablas", Vector3(s * 0.68, 0.36, 0), Vector3(0.05, 0.42, 2.5), Vector3(0, 0, -s * 0.16), 0.01, 2)
			t.beam("viga", Vector3(s * 0.45, 0.0, 1.0), Vector3(s * 0.38, -0.08, 2.9), 0.09, 0.09)
			_wheel(Vector3(s * 0.88, 0.0, -0.1), 0.6)
		t.box("tablas", Vector3(0, 0.34, -1.25), Vector3(1.35, 0.4, 0.05), Vector3.ZERO, 0.01, 0)
		t.tube("viga", [Vector3(-0.95, 0, -0.1), Vector3(0.95, 0, -0.1)], [0.05], 8)
		for i in 5:
			t.paint = Color(0.75, 0.66, 0.46)
			t.inside(Taller.moved(t.rng.randf_range(-0.35, 0.35), 0.16, -0.9 + i * 0.42), func() -> void:
				t.lathe("tela", [Vector2(0.0, 0.0), Vector2(0.27, 0.03), Vector2(0.31, 0.2), Vector2(0.24, 0.5), Vector2(0.08, 0.60), Vector2(0.13, 0.68), Vector2(0.0, 0.66)], 12)))
	t.solid(Vector3(0, 0.8, 0), Vector3(2.0, 1.6, 2.7))


func _barrels() -> void:
	_barrel(Vector3(0, 0, 0))
	_barrel(Vector3(0.72, 0, 0.12))
	_barrel(Vector3(0.38, 0, -0.6))
	t.inside(Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.95, 0.34, 0.3)), func() -> void:
		t.paint = Color(1.05, 0.95, 0.85)
		t.box("tablas", Vector3.ZERO, Vector3(0.7, 0.68, 0.7), Vector3.ZERO, 0.02, 0)
		t.paint = DARK
		for s: float in [-1.0, 1.0]:
			for k: float in [-1.0, 1.0]:
				t.box("viga", Vector3(s * 0.33, 0, k * 0.33), Vector3(0.1, 0.72, 0.1))
				t.box("viga", Vector3(0, s * 0.31, k * 0.35), Vector3(0.72, 0.09, 0.05))
				t.box("viga", Vector3(k * 0.35, s * 0.31, 0), Vector3(0.05, 0.09, 0.72)))
	t.solid(Vector3(0, 0.6, -0.1), Vector3(2.2, 1.2, 1.4))


func _fence() -> void:
	t.paint = Color(1.0, 0.95, 0.9)
	for x: float in [-1.5, 0.0, 1.5]:
		t.beam("viga", Vector3(x, -0.3, 0), Vector3(x + t.rng.randf_range(-0.05, 0.05), 1.15, t.rng.randf_range(-0.04, 0.04)), 0.13, 0.13)
	for y: float in [0.45, 0.88]:
		t.beam("viga", Vector3(-1.7, y + t.rng.randf_range(-0.05, 0.05), 0.08), Vector3(1.7, y + t.rng.randf_range(-0.05, 0.05), 0.08), 0.06, 0.12)
	t.solid(Vector3(0, 0.6, 0), Vector3(3.2, 1.2, 0.25))


func _windmill() -> void:
	t.paint = Color.WHITE
	t.lathe("mamposteria", [Vector2(3.9, -0.4), Vector2(3.5, 1.6), Vector2(3.2, 4.0)], 24, 24.0)
	t.lathe("yeso", [Vector2(3.2, 4.0), Vector2(2.6, 9.0)], 24, 20.4)
	t.paint = DARK
	t.lathe("viga", [Vector2(3.22, 3.85), Vector2(3.42, 3.9), Vector2(3.42, 4.12), Vector2(3.2, 4.2)], 24, 20.0, true)
	t.paint = Color(0.92, 0.85, 0.8)
	t.lathe("tejas", [Vector2(3.35, 8.7), Vector2(2.6, 9.8), Vector2(1.2, 11.4), Vector2(0.05, 12.4)], 24, 20.0)
	t.inside(Taller.moved(0, 0, 3.55), func() -> void: _door(0, 1.15, 2.1, 0.0, 0.1))
	for a: float in [0.9, 2.3, 4.0, 5.2]:
		t.inside(Taller.turned(a, 0, 5.4, 0) * Taller.moved(0, 0, 3.02), func() -> void: _window(0, 0, 0.7, 1.0, 0.06, true, 0.04))
	t.solid(Vector3(0, 4, 0), Vector3(6.4, 8, 6.4))


## Las cuatro aspas, alrededor de Z.
func _sails() -> void:
	t.paint = DARK
	t.tube("viga", [Vector3(0, 0, -1.2), Vector3(0, 0, 0.4)], [0.2], 10)
	for i in 4:
		t.inside(Transform3D(Basis(Vector3.BACK, i * PI * 0.5 + 0.4), Vector3.ZERO), func() -> void:
			t.paint = DARK
			t.beam("viga", Vector3(0, 0, 0), Vector3(0, 6.6, 0), 0.17, 0.17)
			for k in 9:
				t.box("viga", Vector3(0.62, 1.5 + k * 0.62, 0.05), Vector3(1.35, 0.06, 0.05), Vector3.ZERO, 0.01)
			for x: float in [0.65, 1.28]:
				t.box("viga", Vector3(x, 4.0, 0.05), Vector3(0.05, 5.0, 0.05), Vector3.ZERO, 0.01)
			t.paint = Color(0.86, 0.80, 0.66)
			for k in (5 if i != 2 else 2):
				t.box("tela", Vector3(0.66, 1.9 + k * 1.02, 0.09), Vector3(1.2, 1.0, 0.012), Vector3(t.rng.randf_range(-0.05, 0.05), 0, 0), 0.0))


## Encapuchada de piedra que mira al suelo con una semilla encendida entre las manos: la princesa, y las guardianas del bosque.
func _statue(colossus: bool) -> void:
	var stuff := "roca" if colossus else "marmol"
	t.paint = Color(0.78, 0.82, 0.76) if colossus else Color(1.18, 1.16, 1.10)
	var size := 3.6 if colossus else 1.45
	t.inside(Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), func() -> void:
		# Falda y torso: el radio cambia con la altura y los pliegues se cierran hacia la cintura.
		var body := [[0.0, 0.58, 0.52, 0.0], [0.04, 0.60, 0.54, 0.0], [0.35, 0.47, 0.42, 0.01], [0.75, 0.355, 0.31, 0.02], [1.05, 0.255, 0.21, 0.015], [1.20, 0.225, 0.18, 0.015],
			[1.38, 0.255, 0.205, 0.02], [1.54, 0.275, 0.19, 0.02], [1.66, 0.245, 0.165, 0.025], [1.75, 0.16, 0.14, 0.04], [1.80, 0.12, 0.12, 0.05]]
		_cloth_shape(stuff, body, func(a: float, y: float) -> float:
			var low := smoothstep(1.15, 0.1, y)
			return 1.0 + low * (0.075 * sin(a * 11.0 + sin(a * 3.0) * 1.4 + y * 1.1) + 0.035 * sin(a * 23.0 + y * 2.0)) + (1.0 - low) * 0.018 * sin(a * 14.0 + y * 9.0))
		# Capucha, abierta por delante, y la cara en sombra dentro.
		var hood := [[1.60, 0.27, 0.21, -0.02], [1.70, 0.20, 0.19, 0.0], [1.80, 0.172, 0.185, 0.03], [1.93, 0.180, 0.205, 0.05], [2.06, 0.165, 0.20, 0.06], [2.17, 0.115, 0.155, 0.045], [2.235, 0.045, 0.08, 0.0], [2.245, 0.004, 0.01, -0.02]]
		_cloth_shape(stuff, hood, func(a: float, y: float) -> float:
			var front := smoothstep(0.72, 0.96, sin(a)) * smoothstep(1.72, 1.80, y) * smoothstep(2.17, 2.06, y)
			return 1.0 - 0.52 * front + 0.02 * sin(a * 9.0 + y * 12.0))
		t.inside(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 1.915, 0.115)), func() -> void:
			_blob(stuff, Vector3.ZERO, Vector3(0.088, 0.125, 0.098))
			_blob(stuff, Vector3(0, -0.018, 0.094), Vector3(0.014, 0.036, 0.020))
			for s: float in [-1.0, 1.0]:
				_blob(stuff, Vector3(s * 0.036, 0.012, 0.080), Vector3(0.022, 0.011, 0.014))
				_blob(stuff, Vector3(s * 0.036, 0.040, 0.082), Vector3(0.028, 0.009, 0.014))
			_blob(stuff, Vector3(0, -0.066, 0.082), Vector3(0.023, 0.009, 0.013)))
		# Trenzas que salen de la capucha, mangas anchas y manos en cuenco.
		for s: float in [-1.0, 1.0]:
			var braid := []
			for i in 13:
				braid.append(Vector3(s * (0.10 + 0.045 * sin(i * 0.25)), 1.78 - i * 0.055, 0.17 + 0.05 * sin(i * 0.22) + 0.004 * (i % 2)))
			t.tube(stuff, braid, [0.034, 0.030, 0.026, 0.012], 9, 0.10)
			t.tube(stuff, [Vector3(s * 0.225, 1.62, 0.02), Vector3(s * 0.285, 1.44, 0.03), Vector3(s * 0.285, 1.27, 0.09), Vector3(s * 0.175, 1.27, 0.26), Vector3(s * 0.085, 1.31, 0.37)], [0.062, 0.066, 0.070, 0.078, 0.064], 14, 0.05)
			t.tube(stuff, [Vector3(s * 0.215, 1.25, 0.20), Vector3(s * 0.185, 1.10, 0.25), Vector3(s * 0.165, 0.93, 0.27)], [0.062, 0.05, 0.008], 10, 0.05)
			_blob(stuff, Vector3(s * 0.040, 1.33, 0.43), Vector3(0.036, 0.020, 0.075))
			for f in 4:
				t.tube(stuff, [Vector3(s * (0.018 + f * 0.020), 1.335, 0.52), Vector3(s * (0.016 + f * 0.018), 1.350, 0.565), Vector3(s * (0.014 + f * 0.015), 1.385, 0.585)], [0.011, 0.010, 0.006], 6)
		t.paint = Color.WHITE
		_blob("runa", Vector3(0, 1.385, 0.465), Vector3(0.036, 0.048, 0.036))
		for i in 7:
			var a := TAU * i / 7.0
			t.tube("runa", [Vector3(cos(a) * 0.04, 1.375, 0.475 + sin(a) * 0.04), Vector3(cos(a) * 0.09, 1.345, 0.475 + sin(a) * 0.075), Vector3(cos(a) * 0.115, 1.27, 0.475 + sin(a) * 0.085)], [0.007, 0.005, 0.002], 5))
	if colossus:
		_ivy(Vector3(-0.7, 0.0, 1.95), 2.0, 3.6)
		t.paint = Color(0.9, 0.95, 0.9)
		for i in 9:
			var a := TAU * i / 9.0
			t.rubble("sillar", Vector3(cos(a) * 2.6, 0.2, sin(a) * 2.5), t.rng.randf_range(0.6, 1.2))
		t.solid(Vector3(0, 3, 0), Vector3(3.6, 6, 3.4))


## Superficie de revolución aplastada con pliegues. `rows`: [altura, ancho, fondo, adelanto]; `fold`: cuánto cambia el radio.
func _cloth_shape(stuff: String, rows: Array, fold: Callable) -> void:
	const SIDES := 72
	const FINE := 5
	var curve := func(i: int) -> Array:
		var s := i / float(FINE)
		var k := mini(int(s), rows.size() - 2)
		var f := s - k
		var a: Array = rows[maxi(k - 1, 0)]
		var b: Array = rows[k]
		var c: Array = rows[k + 1]
		var d: Array = rows[mini(k + 2, rows.size() - 1)]
		return range(4).map(func(q: int) -> float: return cubic_interpolate(b[q], c[q], a[q], d[q], f) if q > 0 else lerpf(b[q], c[q], f))
	var n := (rows.size() - 1) * FINE
	var points := []
	for i in n + 1:
		var r: Array = curve.call(i)
		var line := []
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var f: float = fold.call(a, r[0])
			line.append(Vector3(cos(a) * r[1] * f, r[0], sin(a) * r[2] * f + r[3]))
		points.append(line)
	var normal := func(i: int, k: int) -> Vector3:
		var up: Vector3 = points[mini(i + 1, n)][k] - points[maxi(i - 1, 0)][k]
		var along: Vector3 = points[i][(k + 1) % SIDES] - points[i][(k - 1 + SIDES) % SIDES]
		return up.cross(along).normalized()
	for i in n:
		for k in SIDES:
			var l := TAU * k / SIDES * 0.4
			var r := TAU * (k + 1) / SIDES * 0.4
			t.quad(stuff, points[i + 1][k + 1], points[i + 1][k], points[i][k], points[i][k + 1], [Vector2(-r, -points[i + 1][k + 1].y), Vector2(-l, -points[i + 1][k].y), Vector2(-l, -points[i][k].y), Vector2(-r, -points[i][k + 1].y)],
				[normal.call(i + 1, k + 1), normal.call(i + 1, k), normal.call(i, k), normal.call(i, k + 1)])


func _blob(stuff: String, at: Vector3, size: Vector3) -> void:
	t.inside(Transform3D(Basis.from_scale(size), at), func() -> void:
		t.lathe(stuff, range(9).map(func(i: int) -> Vector2: return Vector2(sin(PI * i / 8.0), -cos(PI * i / 8.0))), 16))


## Mástil con un estandarte; mira a +Z.
func _pennant(tone: Color) -> void:
	t.paint = Color.WHITE
	t.lathe("sillar", [Vector2(0.38, -0.1), Vector2(0.38, 0.25), Vector2(0.26, 0.34), Vector2(0.0, 0.34)], 8, 0.0, true)
	t.paint = DARK
	t.tube("viga", [Vector3(0, 0.2, 0), Vector3(0, 6.6, 0)], [0.075, 0.05], 8)
	t.lathe_at(Vector3(0, 6.55, 0), "bronce", [Vector2(0.0, 0.0), Vector2(0.09, 0.03), Vector2(0.11, 0.14), Vector2(0.02, 0.45), Vector2(0.0, 0.5)], 10)
	_banner(Vector3(0, 6.2, 0.08), 1.15, 3.3, tone)
	t.solid(Vector3(0, 1.5, 0), Vector3(0.4, 3, 0.4))


## Cuerda de 13 m con banderines, que cruza la calle por lo alto.
func _garland() -> void:
	var at := func(k: float) -> Vector3: return Vector3((k - 0.5) * 13.0, -1.5 * (1.0 - pow(k * 2.0 - 1.0, 2.0)), 0)
	t.paint = Color(0.4, 0.33, 0.22)
	t.tube("tela", range(25).map(func(i: int) -> Vector3: return at.call(i / 24.0)), [0.014], 5)
	for i in 26:
		t.paint = [Color(0.72, 0.20, 0.12), Color(0.86, 0.64, 0.22), Color(0.16, 0.38, 0.30), Color(0.84, 0.80, 0.68)][i % 4]
		var a: Vector3 = at.call((i + 0.12) / 26.0)
		var b: Vector3 = at.call((i + 0.88) / 26.0)
		var c := (a + b) * 0.5 + Vector3(0, -0.46, 0.05 * sin(i * 2.0))
		t.face("tela", [a, b, c], Vector3.RIGHT, Vector3.DOWN)
		t.face("tela", [b, a, c], Vector3.RIGHT, Vector3.DOWN)


## Un corro de velas en el suelo.
func _candles() -> void:
	t.glow(Vector3(0, 0.35, 0), 1.0)
	for i in 9:
		var a := t.rng.randf() * TAU
		var r := t.rng.randf() * 0.4
		var h := t.rng.randf_range(0.08, 0.3)
		t.paint = Color(0.92, 0.86, 0.70)
		t.inside(Taller.moved(cos(a) * r, 0, sin(a) * r), func() -> void:
			t.lathe("tela", [Vector2(0.04, 0.0), Vector2(0.034, h), Vector2(0.0, h)], 7)
			t.lathe("luz", [Vector2(0.0, h), Vector2(0.014, h + 0.025), Vector2(0.0, h + 0.075)], 5))


func _haystack() -> void:
	t.paint = Color(0.86, 0.68, 0.32)
	t.lathe("paja", [Vector2(1.55, 0.0), Vector2(1.7, 0.6), Vector2(1.5, 1.5), Vector2(0.95, 2.35), Vector2(0.2, 2.95), Vector2(0.0, 3.0)], 20)
	t.tube("viga", [Vector3(0, 2.6, 0), Vector3(0.03, 3.6, 0)], [0.05], 6)
	for i in 130:
		var a := t.rng.randf() * TAU
		var y := t.rng.randf_range(0.0, 2.2)
		var r := lerpf(1.72, 0.9, pow(y / 2.4, 1.6))
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		t.paint = Color(0.92, 0.75, 0.40) * t.rng.randf_range(0.8, 1.1)
		t.beam("paja", p, p + Vector3(cos(a) * 0.12, t.rng.randf_range(-0.3, 0.05), sin(a) * 0.12) + Vector3(t.rng.randf_range(-0.12, 0.12), 0, t.rng.randf_range(-0.12, 0.12)), 0.02, 0.006, Vector3(cos(a), 0, sin(a)), 0.0)
	t.solid(Vector3(0, 1.2, 0), Vector3(2.6, 2.4, 2.6))


func _scarecrow() -> void:
	t.paint = Color.WHITE
	t.beam("viga", Vector3(0, -0.2, 0), Vector3(0.04, 2.0, 0), 0.08, 0.08)
	t.beam("viga", Vector3(-0.75, 1.45, 0), Vector3(0.75, 1.5, 0), 0.06, 0.06)
	t.paint = Color(0.36, 0.22, 0.14)
	t.lathe_at(Vector3(0, 0.85, 0), "tela", [Vector2(0.27, 0.0), Vector2(0.20, 0.35), Vector2(0.23, 0.65), Vector2(0.07, 0.74)], 10)
	for s: float in [-1.0, 1.0]:
		t.tube("tela", [Vector3(s * 0.15, 1.47, 0), Vector3(s * 0.45, 1.44, 0), Vector3(s * 0.68, 1.36, 0)], [0.09, 0.08, 0.11], 8)
	t.paint = Color(0.78, 0.66, 0.44)
	t.lathe_at(Vector3(0.02, 1.56, 0), "tela", [Vector2(0.04, 0.0), Vector2(0.13, 0.06), Vector2(0.155, 0.18), Vector2(0.11, 0.30), Vector2(0.0, 0.34)], 10)
	t.paint = Color(0.45, 0.33, 0.14)
	t.lathe_at(Vector3(0.02, 1.80, 0), "paja", [Vector2(0.34, 0.0), Vector2(0.15, 0.05), Vector2(0.10, 0.26), Vector2(0.0, 0.29)], 12)


# --- Lo que cuenta la historia -----------------------------------------------------------------

## Estela con runas: donde se lee un recuerdo del micelio.
func _stele() -> void:
	t.paint = Color(0.9, 0.93, 0.92)
	t.box("sillar", Vector3(0, 0.10, 0), Vector3(1.35, 0.4, 0.8), Vector3.ZERO, 0.06, 0)
	t.box("roca", Vector3(0, 0.98, 0), Vector3(0.82, 1.5, 0.24), Vector3(0.03, 0, 0.02), 0.05, 0)
	t.inside(Transform3D(Basis(Vector3.RIGHT, 0.03), Vector3(0, 1.72, 0)), func() -> void:
		var cap := []
		for i in 9:
			cap.append(Vector2(-cos(PI * i / 8.0) * 0.41, sin(PI * i / 8.0) * 0.3))
		for s: float in [1.0, -1.0]:
			var pts := cap.map(func(p: Vector2) -> Vector3: return Vector3(p.x * s, p.y, 0.12 * s))
			t.face("roca", pts, Vector3.RIGHT, Vector3.DOWN)
		for i in 8:
			var a: Vector2 = cap[i]
			var b: Vector2 = cap[i + 1]
			t.face("roca", [Vector3(a.x, a.y, -0.12), Vector3(b.x, b.y, -0.12), Vector3(b.x, b.y, 0.12), Vector3(a.x, a.y, 0.12)], Vector3.RIGHT, Vector3.BACK))
	for i in 6:
		_rune(Vector3(-0.2 + 0.2 * (i % 3), 1.42 - 0.34 * (i / 3), 0.155 - 0.012 * (i / 3)), 0.25, i + 3)
	_rune(Vector3(0, 1.78, 0.15), 0.26, 40)
	t.solid(Vector3(0, 1, 0), Vector3(1.2, 2, 0.6))


## Piedra hincada de cinco metros, tosca, con runas por delante.
func _monolith() -> void:
	t.paint = Color(0.80, 0.84, 0.82)
	var rings := []
	for i in 9:
		var s := i / 8.0
		rings.append([s * 5.4 - 0.5, lerpf(0.95, 0.58, s) * (1.0 + 0.10 * sin(i * 2.1)), lerpf(0.55, 0.36, s), 0.12 * sin(i * 1.3), s * 0.16])
	for i in 8:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		var corners := func(r: Array) -> Array:
			return [[-1.0, 0.55], [-0.6, 1.0], [0.55, 1.0], [1.0, 0.45], [0.9, -0.7], [0.3, -1.0], [-0.75, -0.9]].map(func(c: Array) -> Vector3: return Vector3(c[0] * r[1] + r[3], r[0], c[1] * r[2] + r[4]))
		var low: Array = corners.call(a)
		var up: Array = corners.call(b)
		for k in 7:
			var n := (k + 1) % 7
			t.face("roca", [up[k], up[n], low[n], low[k]], ((low[n] as Vector3) - low[k]).normalized(), Vector3.DOWN)
		if i == 7:
			t.face("roca", up, Vector3.RIGHT, Vector3.BACK)
	for i in 5:
		_rune(Vector3(0.05 + 0.05 * i, 4.0 - i * 0.72, 0.37 + 0.030 * i + 0.16 * (1.0 - i * 0.17) ), 0.55, i * 7 + 2)
	t.solid(Vector3(0, 2, 0), Vector3(1.8, 4, 1.1))


func _ruined_arch() -> void:
	t.paint = Color(0.92, 0.95, 0.92)
	for s: float in [-1.0, 1.0]:
		var top := 7.0
		var y := 0.0
		while y < top:
			var h := t.rng.randf_range(0.55, 0.8)
			t.box("sillar", Vector3(s * 4.0 + t.rng.randf_range(-0.05, 0.05), y + h * 0.5, 0), Vector3(1.7, h, 1.7), Vector3(0, t.rng.randf_range(-0.03, 0.03), 0), 0.08, 0)
			y += h
		t.box("sillar", Vector3(s * 4.0, 0.3, 0), Vector3(2.3, 0.9, 2.3), Vector3.ZERO, 0.1, 0)
		t.box("sillar", Vector3(s * 4.0, y + 0.1, 0), Vector3(2.1, 0.4, 2.1), Vector3.ZERO, 0.08, 0)
		t.solid(Vector3(s * 4.0, 3, 0), Vector3(2.0, 6, 2.0))
		_ivy(Vector3(s * 4.0, 0.4, 0.86), 1.5, 6.5)
	# Medio arco en pie y lo demás en el suelo.
	t.paint = Color(0.92, 0.95, 0.92)
	for i in 9:
		if i in [5, 6, 7]:
			continue
		var a := PI * (i + 0.5) / 9.0
		t.box("sillar", Vector3(-cos(a) * 3.7, 7.4 + sin(a) * 3.7, 0), Vector3(1.1, 1.36, 1.5), Vector3(0, 0, PI * 0.5 - a), 0.08, 0)
	for i in 7:
		t.rubble("sillar", Vector3(t.rng.randf_range(0.8, 3.0), 0.3, t.rng.randf_range(-2.6, 2.6)), t.rng.randf_range(0.5, 1.0))


func _column() -> void:
	t.paint = Color(0.92, 0.95, 0.92)
	t.box("sillar", Vector3(0, 0.2, 0), Vector3(1.7, 0.7, 1.7), Vector3.ZERO, 0.08, 0)
	t.lathe("sillar", [Vector2(0.72, 0.5), Vector2(0.74, 0.7), Vector2(0.58, 0.85), Vector2(0.56, 6.4), Vector2(0.62, 6.5), Vector2(0.85, 7.0)], 18)
	t.box("sillar", Vector3(0, 7.2, 0), Vector3(1.8, 0.45, 1.8), Vector3.ZERO, 0.08, 0)
	t.solid(Vector3(0, 3, 0), Vector3(1.3, 6, 1.3))


func _broken_column() -> void:
	t.paint = Color(0.92, 0.95, 0.92)
	t.box("sillar", Vector3(0, 0.2, 0), Vector3(1.7, 0.7, 1.7), Vector3.ZERO, 0.08, 0)
	t.lathe("sillar", [Vector2(0.72, 0.5), Vector2(0.74, 0.7), Vector2(0.58, 0.85), Vector2(0.57, 2.5), Vector2(0.40, 2.85), Vector2(0.0, 2.6)], 18)
	t.inside(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI * 0.5 + 0.04), Vector3(1.4, 0.5, 1.5)), func() -> void:
		t.lathe("sillar", [Vector2(0.0, -1.5), Vector2(0.55, -1.4), Vector2(0.57, 1.3), Vector2(0.35, 1.6), Vector2(0.0, 1.5)], 18))
	for i in 6:
		t.rubble("sillar", Vector3(t.rng.randf_range(-1.5, 2.6), 0.15, t.rng.randf_range(-1.4, 2.4)), t.rng.randf_range(0.2, 0.5))
	t.solid(Vector3(0, 1.4, 0), Vector3(1.3, 2.8, 1.3))


func _rubble() -> void:
	for i in 34:
		var a := t.rng.randf() * TAU
		var r := pow(t.rng.randf(), 0.7) * 2.4
		t.paint = Color(0.9, 0.9, 0.9, t.rng.randf_range(0.35, 1.0))
		t.rubble("sillar" if i % 4 else "mamposteria", Vector3(cos(a) * r, maxf(0.1, 1.0 - r * 0.45) * t.rng.randf(), sin(a) * r), t.rng.randf_range(0.25, 0.85))
	t.solid(Vector3(0, 0.6, 0), Vector3(3.2, 1.2, 3.2))


## Atalaya de los vigías del rey: cuatro patas, plataforma y techo.
func _watchtower() -> void:
	t.paint = Color(0.92, 0.86, 0.8)
	var h := 7.2
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			t.beam("viga", Vector3(sx * 1.9, -0.4, sz * 1.9), Vector3(sx * 1.35, h + 2.6, sz * 1.35), 0.26, 0.26)
	for turn in 4:
		t.inside(Taller.turned(turn * PI * 0.5), func() -> void:
			for y: float in [0.3, 3.4]:
				var a := lerpf(1.9, 1.5, y / h)
				var b := lerpf(1.9, 1.5, (y + 3.0) / h)
				t.beam("viga", Vector3(-a, y, a), Vector3(b, y + 3.0, b), 0.13, 0.12)
				t.beam("viga", Vector3(a, y, a), Vector3(-b, y + 3.0, b), 0.13, 0.12)
				t.beam("viga", Vector3(-b, y + 3.0, b), Vector3(b, y + 3.0, b), 0.16, 0.16)
			for i in 9:
				t.box("tablas", Vector3((i / 8.0 - 0.5) * 3.6, h + 0.62, 1.86), Vector3(0.36, 1.1 + t.rng.randf_range(-0.12, 0.12), 0.06), Vector3(0, 0, t.rng.randf_range(-0.03, 0.03)), 0.01, 1))
	t.box("tablas", Vector3(0, h, 0), Vector3(4.0, 0.12, 4.0), Vector3.ZERO, 0.01, 0)
	t.paint = Color(0.75, 0.70, 0.60)
	t.lathe("tablas", [Vector2(3.1, h + 2.4), Vector2(1.6, h + 3.4), Vector2(0.05, h + 4.8)], 4, 16.0, true, PI * 0.25)
	t.paint = DARK
	for i in 20:
		t.box("viga", Vector3(0, 0.35 + i * 0.36, 2.05 - i * 0.02), Vector3(0.62, 0.05, 0.07), Vector3.ZERO, 0.01)
	for s: float in [-1.0, 1.0]:
		t.beam("viga", Vector3(s * 0.33, 0, 2.08), Vector3(s * 0.33, h + 0.4, 1.68), 0.07, 0.09)
	_banner(Vector3(0, h + 0.2, -2.05), 1.3, 2.9, Color(0.34, 0.07, 0.05))
	_lantern(Vector3(1.0, h + 1.9, 1.0), 1.4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			t.solid(Vector3(sx * 1.85, 1.5, sz * 1.85), Vector3(0.4, 3, 0.4))


## Estacas cruzadas de la guardia del rey, con flechas clavadas.
func _barricade() -> void:
	t.paint = Color(0.85, 0.8, 0.75, 0.75)
	t.tube("viga", [Vector3(-2.0, 0.62, 0), Vector3(2.0, 0.66, 0)], [0.09], 8)
	for i in 8:
		var x := -1.8 + i * 0.51
		var s := 1.0 if i % 2 == 0 else -1.0
		t.tube("viga", [Vector3(x, -0.1, -s * 0.75), Vector3(x + 0.05, 0.68, 0), Vector3(x + 0.08, 1.45, s * 0.72), Vector3(x + 0.09, 1.72, s * 0.97)], [0.075, 0.07, 0.06, 0.004], 7)
	for i in 5:
		var p := Vector3(t.rng.randf_range(-1.6, 1.6), t.rng.randf_range(0.5, 1.1), 0.1)
		var way := Vector3(t.rng.randf_range(-0.3, 0.3), 0.35, 1.0).normalized()
		t.beam("viga", p, p + way * 0.7, 0.014, 0.014, Vector3.UP, 0.0)
		t.paint = Color(0.6, 0.12, 0.08)
		t.box("tela", p + way * 0.62, Vector3(0.07, 0.01, 0.16), Vector3(-0.35, 0, 0), 0.0)
		t.paint = Color(0.85, 0.8, 0.75, 0.75)
	t.solid(Vector3(0, 0.7, 0), Vector3(4.0, 1.4, 1.2))


func _pedestal() -> void:
	t.paint = Color(1.05, 1.03, 1.0)
	for i in 3:
		t.lathe("losas", [Vector2(3.0 - i * 0.5, i * 0.2 - (0.3 if i == 0 else 0.0)), Vector2(3.0 - i * 0.5, i * 0.2 + 0.2), Vector2(2.4 - i * 0.5, i * 0.2 + 0.2)], 8, 0.0, true, PI / 8.0)
	t.lathe("sillar", [Vector2(1.35, 0.6), Vector2(1.35, 0.95), Vector2(1.12, 1.05), Vector2(1.08, 2.3), Vector2(1.3, 2.45), Vector2(1.34, 2.7), Vector2(0.0, 2.7)], 8, 0.0, true, PI / 8.0)
	for i in 8:
		t.inside(Taller.turned(TAU * i / 8.0), func() -> void: _rune(Vector3(0, 1.65, 1.03), 0.6, i + 20))
	# Velas al pie: la ciudad se acuerda.
	for i in 6:
		t.glow(Vector3(cos(TAU * i / 6.0) * 2.2, 0.75, sin(TAU * i / 6.0) * 2.2), 1.0)
	for i in 46:
		var a := t.rng.randf() * TAU
		var r := t.rng.randf_range(1.42, 2.75)
		var y := 0.6 if r < 1.7 else (0.4 if r < 2.2 else 0.2)
		var h := t.rng.randf_range(0.06, 0.24)
		t.paint = Color(0.92, 0.86, 0.70)
		t.inside(Taller.moved(cos(a) * r, y, sin(a) * r), func() -> void:
			t.lathe("tela", [Vector2(0.035, 0.0), Vector2(0.03, h), Vector2(0.0, h)], 7)
			t.lathe("luz", [Vector2(0.0, h), Vector2(0.014, h + 0.025), Vector2(0.0, h + 0.075)], 5))
	t.solid(Vector3(0, 1.4, 0), Vector3(3.4, 2.8, 3.4))


func _altar() -> void:
	t.paint = Color(0.92, 0.95, 0.92)
	for i in 3:
		t.lathe("losas", [Vector2(6.5 - i * 1.2, -0.4 + i * 0.22), Vector2(6.5 - i * 1.2, 0.05 + i * 0.22), Vector2(5.0 - i * 1.2, 0.05 + i * 0.22)], 40, 0.0, true)
	t.lathe("losas", [Vector2(4.1, 0.49), Vector2(0.0, 0.49)], 40)
	t.box("sillar", Vector3(0, 1.0, 0), Vector3(2.6, 1.0, 1.2), Vector3.ZERO, 0.08, 0)
	t.box("sillar", Vector3(0, 1.58, 0), Vector3(3.0, 0.24, 1.6), Vector3.ZERO, 0.06, 0)
	for i in 5:
		_rune(Vector3((i - 2) * 0.5, 1.0, 0.62), 0.5, i + 60)
	t.solid(Vector3(0, 1, 0), Vector3(3.0, 2, 1.6))


func _signpost() -> void:
	t.paint = DARK
	t.beam("viga", Vector3(0, -0.3, 0), Vector3(0.03, 2.9, 0), 0.16, 0.16)
	t.lathe_at(Vector3(0.03, 2.85, 0), "viga", [Vector2(0.14, 0.0), Vector2(0.0, 0.2)], 4)
	_lantern(Vector3(0.42, 2.45, 0), 1.1)
	t.beam("viga", Vector3(0, 2.72, 0), Vector3(0.45, 2.72, 0), 0.05, 0.05)
	for i in 16:
		var a := TAU * i / 16.0
		t.rubble("mamposteria", Vector3(cos(a) * 0.34, 0.08, sin(a) * 0.34), 0.22)
	t.solid(Vector3(0, 1, 0), Vector3(0.4, 2, 0.4))


# --- Raíces y el Árbol Madre --------------------------------------------------------------------

func _twist(points: Array, radius: float, tip: float, sides: int, strands: int, steps := 22) -> void:
	var curve := Curve3D.new()
	for i in points.size():
		var before: Vector3 = points[maxi(i - 1, 0)]
		var after: Vector3 = points[mini(i + 1, points.size() - 1)]
		curve.add_point(points[i], (before - after) / 6.0, (after - before) / 6.0)
	var long := curve.get_baked_length()
	for k in strands:
		var path := []
		var radii := []
		var off := TAU * k / maxf(strands, 1.0)
		for i in steps + 1:
			var s := i / float(steps)
			var p := curve.sample_baked(s * long)
			var way := (curve.sample_baked(minf(s * long + 0.2, long)) - curve.sample_baked(maxf(s * long - 0.2, 0.0))).normalized()
			var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
			var r := lerpf(radius, tip, pow(s, 0.8))
			var a := off + s * 4.5
			path.append(p + (side * cos(a) + way.cross(side) * sin(a)) * r * (0.62 if strands > 1 else 0.0))
			radii.append(r * (0.62 if strands > 1 else 1.0))
		t.tube("corteza", path, radii, sides, 0.16)


## Raíz enorme que salta por encima del camino.
func _root_arch() -> void:
	t.paint = Color(0.88, 0.92, 0.85)
	_twist([Vector3(-9.0, -1.5, 0.8), Vector3(-6.6, 3.2, 0.3), Vector3(-1.5, 6.6, -0.5), Vector3(3.6, 5.4, 0.2), Vector3(7.2, 1.4, 0.6), Vector3(8.6, -1.5, 0.4)], 1.25, 0.75, 14, 3, 26)
	_twist([Vector3(-6.9, 2.4, 0.4), Vector3(-7.6, 1.6, 2.4), Vector3(-8.0, -0.8, 4.2)], 0.55, 0.2, 9, 1, 10)
	_twist([Vector3(6.3, 2.6, 0.4), Vector3(7.6, 1.8, -1.8), Vector3(8.4, -0.8, -3.6)], 0.5, 0.2, 9, 1, 10)
	_twist([Vector3(-2.5, 6.2, -0.3), Vector3(-3.0, 7.8, 0.6), Vector3(-2.2, 9.4, 1.2), Vector3(-0.6, 10.2, 0.8)], 0.42, 0.05, 8, 1, 12)
	# Lo que cuelga, y el micelio que brilla dentro.
	for i in 26:
		var s := t.rng.randf_range(-5.0, 5.0)
		var y := 6.0 - 0.17 * s * s
		var long := t.rng.randf_range(0.6, 2.2)
		t.paint = Color(0.5, 0.6, 0.35)
		t.tube("corteza", [Vector3(s, y, t.rng.randf_range(-0.5, 0.5)), Vector3(s + 0.05, y - long * 0.5, 0), Vector3(s - 0.05, y - long, 0.05)], [0.03, 0.02, 0.004], 5)
		if i % 3 == 0:
			t.lathe_at(Vector3(s - 0.05, y - long - 0.08, 0.05), "runa", [Vector2(0.0, 0.0), Vector2(0.05, 0.05), Vector2(0.0, 0.11)], 6)
	t.solid(Vector3(-7.6, 1.2, 0.4), Vector3(3.2, 3.4, 2.8))
	t.solid(Vector3(7.4, 1.2, 0.4), Vector3(2.6, 3.4, 2.4))


func _root() -> void:
	t.paint = Color(0.88, 0.92, 0.85)
	_twist([Vector3(-4.6, -0.8, 0), Vector3(-2.6, 0.7, 0.5), Vector3(0.2, 1.1, -0.2), Vector3(2.6, 0.5, 0.5), Vector3(4.4, -0.8, 0.1)], 0.62, 0.3, 11, 2, 18)
	_twist([Vector3(-1.0, 0.7, 0.1), Vector3(-0.6, 0.6, 1.6), Vector3(0.4, -0.5, 3.0)], 0.32, 0.12, 8, 1, 10)
	t.solid(Vector3(0, 0.6, 0.2), Vector3(5.8, 1.4, 1.2))


func _hollow_log() -> void:
	t.paint = Color(0.85, 0.88, 0.8)
	t.inside(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 1.5, 0)), func() -> void:
		t.lathe("corteza", [Vector2(1.55, -4.5), Vector2(1.7, -4.2), Vector2(1.62, 0.0), Vector2(1.75, 3.8), Vector2(2.0, 4.5)], 24, 9.6)
		t.lathe("viga", [Vector2(1.8, 4.5), Vector2(1.5, 3.8), Vector2(1.42, 0.0), Vector2(1.48, -4.2), Vector2(1.55, -4.5)], 24, 9.6))
	for i in 14:
		var x := t.rng.randf_range(-4.0, 4.0)
		t.paint = Color(0.45, 0.95, 0.80)
		t.inside(Transform3D(Basis(Vector3.UP, t.rng.randf() * TAU), Vector3(x, 2.95 + 0.12 * absf(x) * 0.2, t.rng.randf_range(-0.6, 0.6))), func() -> void:
			var s := t.rng.randf_range(0.10, 0.28)
			t.lathe("runa", [Vector2(0.0, s * 1.55), Vector2(s * 0.6, s * 1.4), Vector2(s, s * 0.95), Vector2(s * 0.3, s * 1.02)], 10)
			t.lathe("tela", [Vector2(s * 0.18, 0.0), Vector2(s * 0.12, s * 1.1)], 7))
	for s: float in [-1.0, 1.0]:
		t.solid(Vector3(0, 1.5, s * 1.55), Vector3(8.8, 3, 0.4))


## El Árbol Madre: medio vivo y medio quemado (hacia +Z, por donde vino el fuego). El tronco lleva hilos de micelio que brillan.
func _mother_tree() -> void:
	t.paint = Color(1.08, 1.02, 0.94)
	var trunk := []
	var radii := []
	for i in 17:
		var s := i / 16.0
		trunk.append(Vector3(1.1 * sin(s * 3.2), -0.6 + s * 17.0, 0.8 * sin(s * 2.1 + 0.6) - 0.45))
		radii.append(2.35 + 2.9 * pow(1.0 - s, 4.0) - 0.35 * s)
	_bark(trunk, radii, 40)
	var tops := []
	# Raíces que se abren y se meten en la tierra del bancal, y algunas lo rompen y salen a la plaza.
	for i in 15:
		var a := TAU * i / 15.0 + t.rng.randf_range(-0.12, 0.12)
		var way := Vector3(cos(a), 0, sin(a))
		var far := t.rng.randf_range(6.2, 7.9) if i % 5 else t.rng.randf_range(12.0, 15.0)
		var side := way.cross(Vector3.UP) * t.rng.randf_range(-1.2, 1.2)
		var hump := 1.9 if far > 10.0 else 1.1
		_twist([way * 2.2 + Vector3(0, 3.6, 0), way * 4.0 + Vector3(0, 1.7, 0), way * far * 0.66 + side + Vector3(0, hump, 0), way * far + side * 1.5 + Vector3(0, -0.9, 0)], t.rng.randf_range(0.75, 1.1), 0.28, 12, 1, 14)
	# Ramas maestras, y de cada una, otras.
	for i in 11:
		var a := TAU * i / 11.0 + t.rng.randf_range(-0.18, 0.18)
		var up := [0.28, 0.62, 1.05][i % 3] as float
		_branch(Vector3(0.0, [11.5, 13.5, 15.5][i % 3] + t.rng.randf(), -0.2), Vector3(cos(a), up, sin(a)).normalized(), t.rng.randf_range(16.5, 19.5), t.rng.randf_range(1.0, 1.4), 0, tops)
	_branch(Vector3(0, 16.0, 0), Vector3(0.1, 1, -0.1), 17.0, 1.5, 0, tops)
	_branch(Vector3(0, 16.0, 0), Vector3(-0.4, 1, -0.3), 15.0, 1.2, 0, tops)
	_branch(Vector3(0, 16.0, 0), Vector3(0.45, 1, -0.1), 15.0, 1.2, 0, tops)
	# Hilos de micelio por la corteza.
	t.paint = Color.WHITE
	for i in 22:
		var a := TAU * i / 22.0
		var path := []
		for k in 26:
			var s := k / 25.0
			var y := s * t.rng.randf_range(0.97, 1.0) * 14.0
			var spot := y / 17.0
			var center := Vector3(1.1 * sin(spot * 3.2), y - 0.6, 0.8 * sin(spot * 2.1 + 0.6) - 0.45)
			var turn := a + 0.35 * sin(s * 9.0 + i) + 0.16 * sin(s * 23.0 + i * 2.0)
			var r := (2.35 + 2.9 * pow(1.0 - spot, 4.0) - 0.35 * spot) * _bark_bump(turn, spot * 16.0) + 0.015
			path.append(center + Vector3(cos(turn), 0, sin(turn)) * r)
		t.tube("runa", path, [0.045, 0.035, 0.02], 5)
	_crown(tops)
	t.solid(Vector3(0, 6, 0), Vector3(6.5, 14, 6.5))


## Costillas del tronco: cuánto sobresale a ese ángulo.
func _bark_bump(a: float, i: float) -> float:
	return 1.0 + 0.085 * sin(a * 7.0 + i * 0.16) + 0.05 * sin(a * 12.0 - i * 0.22 + 1.0) + 0.03 * sin(a * 3.0 + i * 0.4)


func _bark(path: Array, radii: Array, sides: int) -> void:
	var rows := 52
	var spot := func(s: float, a: float) -> Vector3:
		var at := s * (path.size() - 1)
		var k := mini(int(at), path.size() - 2)
		var center: Vector3 = (path[k] as Vector3).lerp(path[k + 1], at - k)
		return center + Vector3(cos(a), 0, sin(a)) * lerpf(radii[k], radii[k + 1], at - k) * _bark_bump(a, s * 16.0)
	for r in rows:
		for c in sides:
			var a := TAU * c / sides
			var b := TAU * (c + 1) / sides
			var s := r / float(rows)
			var e := (r + 1) / float(rows)
			var pts := [spot.call(e, b), spot.call(e, a), spot.call(s, a), spot.call(s, b)]
			var normals := []
			var tones := []
			for p: Array in [[e, b], [e, a], [s, a], [s, b]]:
				var du: Vector3 = spot.call(p[0], p[1] + 0.04) - spot.call(p[0], p[1] - 0.04)
				var dv: Vector3 = spot.call(minf(p[0] + 0.01, 1.0), p[1]) - spot.call(maxf(p[0] - 0.01, 0.0), p[1])
				normals.append(dv.cross(du).normalized())
			var middle := (a + b) * 0.5
			# Quemado por el lado del sur.
			t.paint = Color(1.08, 1.02, 0.94, 1.0 - 0.95 * smoothstep(0.35, 0.85, sin(middle)) * smoothstep(1.0, 0.35, s))
			t.quad("corteza", pts[0], pts[1], pts[2], pts[3], [Vector2(-b * 3.055, -e * 17.6), Vector2(-a * 3.055, -e * 17.6), Vector2(-a * 3.055, -s * 17.6), Vector2(-b * 3.055, -s * 17.6)], normals)


func _branch(from: Vector3, way: Vector3, long: float, radius: float, depth: int, tops: Array) -> void:
	var path := [from]
	var radii := [radius]
	var p := from
	var steps := 7
	var here := way
	for i in steps:
		here = (here + Vector3(t.rng.randf_range(-0.22, 0.22), t.rng.randf_range(-0.04, 0.20), t.rng.randf_range(-0.22, 0.22))).normalized()
		p += here * long / steps
		path.append(p)
		radii.append(lerpf(radius, radius * 0.34, (i + 1.0) / steps))
	# Hacia el sur, carbonizadas y sin hojas.
	var dead := smoothstep(6.0, 11.0, p.z - absf(p.x) * 1.3)
	t.paint = Color(1.05, 1.0, 0.92, 1.0 - dead)
	t.tube("corteza", path, radii, [14, 9, 6][depth], 0.08)
	if depth < 2:
		for i in ([5, 4][depth] if dead < 0.5 else 3):
			var k := t.rng.randi_range(2, steps)
			var turn := Vector3(t.rng.randf_range(-1, 1), t.rng.randf_range(-0.15, 0.9), t.rng.randf_range(-1, 1)).normalized()
			_branch(path[k], (here * 0.75 + turn * 0.8).normalized(), long * t.rng.randf_range(0.45, 0.62), float(radii[k]) * 0.62, depth + 1, tops)
	if dead < 0.5:
		tops.append([p, depth])
		if depth > 0:
			tops.append([path[steps - 3], depth])


## La copa: láminas de hojas alrededor de cada punta, con las normales de una bola para que se vea como un volumen.
func _crown(tops: Array) -> void:
	var middle := Vector3(0, 22.0, -2.0)
	var heap := t._heap("hojas_madre")
	for top: Array in tops:
		var at: Vector3 = top[0]
		for i in 34:
			var out := Vector3(t.rng.randfn(), t.rng.randfn() * 0.6, t.rng.randfn()) * 1.75
			var p := at + out
			var size := t.rng.randf_range(1.5, 2.6)
			var turn := Basis.from_euler(Vector3(t.rng.randf_range(-1.2, 1.2), t.rng.randf() * TAU, t.rng.randf() * TAU))
			var n := ((p - middle).normalized() * 0.7 + out.normalized() * 0.5 + Vector3(0, 0.35, 0)).normalized()
			# Por dentro llega menos luz.
			var deep := clampf((p - middle).length() / 21.0, 0.0, 1.0)
			var light := lerpf(0.45, 1.1, deep * deep) * lerpf(0.8, 1.08, clampf(out.y * 0.35 + 0.5, 0.0, 1.0))
			var gold := t.rng.randf()
			t.paint = Color(1.0, 0.50, 0.075).lerp(Color(0.95, 0.24, 0.045), gold * gold) * t.rng.randf_range(0.82, 1.12)
			var first := heap.points.size()
			for c: Array in [[-1, 1], [1, 1], [1, -1], [-1, -1]]:
				t._point(heap, p + turn * Vector3(c[0], c[1], 0) * size * 0.5, n, Vector2(c[0] * 0.5 + 0.5, 0.5 - c[1] * 0.5))
				heap.uv2.append(Vector2(clampf(out.length() * 0.25, 0.1, 1.0), light))
			heap.index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
