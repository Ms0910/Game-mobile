extends "res://art/ciudad/crear_ciudad.gd"
## Construye lo de la Ciénaga de la Niebla: el pueblo ahogado, los palafitos de los que se quedaron, el Gran Mangle, los huesos de la que
## sostenía el suelo, el Barquero de piedra y las ofrendas. Usa los materiales y las piezas de crear_ciudad.gd.
## Ejecutar: godot --headless --path . -s res://art/ciudad/crear_cienaga.gd [-- barca palafito_1…]   (sin nombres, todos)
##
## Todo se hace con el agua en y = 0 («afloat» en Buildings): lo que hay por debajo se hunde.

const WET := {
	"hueso": {"tile": Vector2(1.8, 3.6), "deep": 0.02, "moss": 0.12, "bump": 1.2, "rough": Vector2(0.9, 0.6)},
	"carrizo": {"tile": Vector2(2.4, 2.6), "deep": 0.05, "moss": 0.30, "splash": 0.0},
}
## La madera de los que viven en el agua: gris y verdosa.
const GREY := Color(0.86, 0.88, 0.80)
const DEAD := Color(0.70, 0.69, 0.60)
const LEAF := [Color(0.42, 0.50, 0.30), Color(0.34, 0.44, 0.27), Color(0.52, 0.52, 0.28)]
const RAGS := [Color(0.62, 0.20, 0.16), Color(0.78, 0.68, 0.46), Color(0.20, 0.40, 0.44), Color(0.72, 0.70, 0.62), Color(0.55, 0.36, 0.14)]


func _jobs() -> Dictionary:
	return {
		"palafito_1": _stilt_house.bind(1, 5.2, 4.4, 2.5, true), "palafito_2": _stilt_house.bind(2, 3.8, 3.8, 3.4, false), "palafito_3": _stilt_house.bind(3, 6.6, 4.2, 2.3, true),
		"ahogada_1": _drowned.bind(1, {"wide": 7.4, "deep": 6.6, "floors": 2, "gable": true}, 2.7, 0.10), "ahogada_2": _drowned.bind(2, {"wide": 9.6, "deep": 6.4, "floors": 2, "gable": false, "dormers": 2}, 3.6, -0.07),
		"ahogada_3": _drowned.bind(3, {"wide": 6.2, "deep": 7.4, "floors": 3, "gable": true}, 4.4, -0.13), "ahogada_4": _drowned.bind(4, {"wide": 8.4, "deep": 6.8, "floors": 1, "gable": false, "dormers": 1}, 2.2, 0.05),
		"campana_ahogada": _drowned_bell, "barca": _boat.bind(false), "barca_farol": _boat.bind(true), "balsa": _raft, "muelle": _jetty, "pretil": _railing.bind(false), "pretil_farol": _railing.bind(true),
		"redes": _nets, "secadero": _drying_rack, "cintas": _ribbons, "farol_agua": _water_lamp, "farolillo_colgante": _hung_lantern,
		"mangle_gigante": _great_mangrove, "costillas": _ribs.bind(false), "costillas_rotas": _ribs.bind(true), "craneo": _skull, "vertebras": _loose_bones, "barquero": _ferryman,
		"mangle_1": _mangrove.bind(9.0, 4.6, 9), "mangle_2": _mangrove.bind(12.5, 6.0, 11), "mangle_3": _mangrove.bind(7.0, 5.2, 8),
		"farolillo": _floating_lantern, "nenufares": _lily_pads, "tablon": _plank,
	}


func _make_looks() -> void:
	super()
	_make_stuff(WET)
	for id: String in ["hojas_mangle", "barba"]:
		var leaf := ShaderMaterial.new()
		leaf.shader = load("res://assets/shaders/follaje.gdshader")
		leaf.set_shader_parameter("leaf", load("res://assets/textures/plantas/%s.png" % ("hojas" if id == "hojas_mangle" else "barba")))
		leaf.set_shader_parameter("sway", 0.10 if id == "hojas_mangle" else 0.16)
		leaf.set_shader_parameter("through", 0.45)
		leaf.set_shader_parameter("bright", 1.0 if id == "hojas_mangle" else 1.25)
		leaf.set_shader_parameter("melt", Vector2(1.5, 4.0))
		_keep(id, leaf)
	var pad := StandardMaterial3D.new()
	pad.vertex_color_use_as_albedo = true
	pad.vertex_color_is_srgb = true
	pad.roughness = 0.42
	pad.cull_mode = BaseMaterial3D.CULL_DISABLED
	_keep("nenufar", pad)
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.albedo_color = Color(1.0, 0.74, 0.42)
	paper.emission_enabled = true
	paper.emission = Color(1.0, 0.50, 0.17)
	paper.emission_energy_multiplier = 1.7
	_keep("papel", paper)


static func _curve(points: Array, steps: int) -> Array:
	var curve := Curve3D.new()
	for i in points.size():
		var before: Vector3 = points[maxi(i - 1, 0)]
		var after: Vector3 = points[mini(i + 1, points.size() - 1)]
		curve.add_point(points[i], (before - after) / 6.0, (after - before) / 6.0)
	var long := curve.get_baked_length()
	return range(steps + 1).map(func(i: int) -> Vector3: return curve.sample_baked(long * i / steps, true))


func _jitter(much: float) -> float:
	return t.rng.randf_range(-much, much)


# --- El pueblo ------------------------------------------------------------------------------

## Pilote torcido, con un aro de verdín donde llega el agua.
func _pile(x: float, z: float, top: float, thick := 0.13) -> void:
	t.paint = GREY * t.rng.randf_range(0.75, 1.0)
	t.paint.a = 1.0
	t.tube("viga", [Vector3(x + _jitter(0.22), -3.6, z + _jitter(0.22)), Vector3(x + _jitter(0.05), -0.6, z), Vector3(x, top, z)], [thick * 1.25, thick * 1.1, thick], 8, 0.10)
	t.paint = Color(0.20, 0.25, 0.13)
	t.lathe_at(Vector3(x, -0.12, z), "tela", [Vector2(thick * 1.12, -0.3), Vector2(thick * 1.5, 0.0), Vector2(thick * 1.15, 0.24)], 8)


## Tablas sueltas, cada una a su aire, de un lado a otro.
func _deck(center: Vector3, wide: float, deep: float) -> void:
	var n := int(deep / 0.27)
	for i in n:
		if t.rng.randf() < 0.05:
			continue
		var tone := t.rng.randf_range(0.72, 1.08)
		t.paint = Color(GREY.r * tone, GREY.g * tone, GREY.b * tone)
		t.box("tablas", center + Vector3(_jitter(0.07), _jitter(0.012), (i + 0.5) / n * deep - deep * 0.5), Vector3(wide + _jitter(0.14), 0.055, 0.245), Vector3(_jitter(0.012), _jitter(0.02), _jitter(0.012)), 0.012, 0)


## Barbas de musgo que cuelgan de ahí.
func _moss(at: Vector3, wide: float, long: float) -> void:
	var heap := t._heap("barba")
	var turn := t.rng.randf() * PI
	for k in 2:
		var side := Vector3(cos(turn + k * PI * 0.5), 0, sin(turn + k * PI * 0.5)) * wide * 0.5
		var n := (Vector3(side.z, 0.4, -side.x)).normalized()
		var tone := t.rng.randf_range(0.7, 1.05)
		t.paint = Color(0.86 * tone, 0.92 * tone, 0.76 * tone)
		var first := heap.points.size()
		for c: Array in [[-1.0, 0.0], [1.0, 0.0], [1.0, 1.0], [-1.0, 1.0]]:
			t._point(heap, at + side * float(c[0]) + Vector3(0, -long * float(c[1]), 0), n, Vector2(float(c[0]) * 0.5 + 0.5, c[1]))
			heap.uv2.append(Vector2(c[1], 0.95))
		heap.index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])


## Tela que cuelga: una tira con dos caras, algo torcida.
func _rag(at: Vector3, wide: float, long: float, tone: Color, turn: float) -> void:
	t.paint = tone
	var side := Vector3(cos(turn), 0, sin(turn)) * wide * 0.5
	var out := Vector3(-sin(turn), 0, cos(turn))
	var last := at
	for i in 5:
		var s := (i + 1) / 5.0
		var next := at + Vector3(0, -long * s, 0) + out * 0.10 * long * sin(s * 4.0 + turn * 3.0) * s
		var thin := lerpf(1.0, 0.7, s)
		t.quad("tela", last - side, last + side, next + side * thin, next - side * thin, [Vector2(0, i), Vector2(0.4, i), Vector2(0.4, i + 1), Vector2(0, i + 1)])
		last = next


func _stilt_house(number: int, wide: float, deep: float, high: float, porch_side: bool) -> void:
	t.rng.seed = number * 77
	const FLOOR := 1.35
	var front := 1.9
	for sx: float in [-1.0, 0.0, 1.0]:
		for z: float in [-deep * 0.5, 0.0, deep * 0.5, deep * 0.5 + front]:
			_pile(sx * (wide * 0.5 + (0.0 if sx == 0.0 or z > deep * 0.5 else 0.05)), z, FLOOR - 0.05 if z < deep * 0.6 else FLOOR + (1.0 if sx != 0.0 else -0.05))
	t.paint = DEAD
	for sx: float in [-1.0, 1.0]:
		t.beam("viga", Vector3(sx * wide * 0.5, -0.9, -deep * 0.5), Vector3(sx * wide * 0.5, FLOOR - 0.2, 0.0), 0.10, 0.10, Vector3.RIGHT)
		t.beam("viga", Vector3(sx * wide * 0.5, FLOOR - 0.2, 0.0), Vector3(sx * wide * 0.5, -0.9, deep * 0.5), 0.10, 0.10, Vector3.RIGHT)
		t.beam("viga", Vector3(sx * wide * 0.5, FLOOR - 0.15, -deep * 0.5 - 0.3), Vector3(sx * wide * 0.5, FLOOR - 0.15, deep * 0.5 + front + 0.2), 0.18, 0.18, Vector3.RIGHT)
	_deck(Vector3(0, FLOOR, front * 0.5), wide + 0.5, deep + front + 0.3)
	# Paredes de tablas, cada una algo vencida.
	for side in 4:
		var w := wide - 0.3 if side % 2 == 0 else deep - 0.2
		var off := deep * 0.5 - 0.1 if side % 2 == 0 else wide * 0.5 - 0.15
		t.inside(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0, FLOOR, 0)) * Taller.moved(0, 0, off), func() -> void:
			var holes := []
			if side == 0:
				holes = [Rect2(-w * 0.22, 0.0, 0.95, 1.95), Rect2(w * 0.24, 0.85, 0.75, 0.8)]
			elif side != 2:
				holes = [Rect2(0.0, 0.9, 0.7, 0.75)]
			t.paint = Color(GREY.r * 0.92, GREY.g * 0.92, GREY.b * 0.88)
			t.wall("tablas", w, high, holes, 0.10)
			for one: Rect2 in holes:
				if one.position.y > 0.1:
					_window(one.position.x, one.position.y, one.size.x, one.size.y, 0.0, side == 0, 0.09)
				else:
					_door(one.position.x, one.size.x, one.size.y, 0.0, 0.09, 0)
			t.paint = DEAD
			for s: float in [-1.0, 1.0]:
				t.box("viga", Vector3(s * w * 0.5, high * 0.5, 0.0), Vector3(0.17, high, 0.17))
			# Remiendos clavados de cualquier manera.
			for i in 3:
				t.paint = GREY * t.rng.randf_range(0.6, 0.95)
				t.paint.a = 1.0
				t.box("tablas", Vector3(_jitter(w * 0.36), t.rng.randf_range(0.3, high - 0.3), 0.03), Vector3(t.rng.randf_range(0.6, 1.4), 0.2, 0.035), Vector3(0, 0, _jitter(0.25)), 0.01, 0))
	# Techo de carrizo, empinado y con mucho alero.
	var top := FLOOR + high
	var peak := deep * 0.72
	var over := 0.75
	for s: float in [-1.0, 1.0]:
		var a := Vector3(-s * (wide * 0.5 + over), top + peak, 0)
		var b := Vector3(s * (wide * 0.5 + over), top + peak, 0)
		var c := Vector3(s * (wide * 0.5 + over), top - 0.42, s * (deep * 0.5 + over))
		var d := Vector3(-s * (wide * 0.5 + over), top - 0.42, s * (deep * 0.5 + over))
		t.paint = Color(1.0, 0.98, 0.92)
		t.slope("carrizo", a, b, c, d, 0.26, 0.20, "carrizo")
		t.inside(Taller.turned(s * PI * 0.5) * Taller.moved(0, top, wide * 0.5 - 0.15), func() -> void:
			t.paint = Color(GREY.r * 0.85, GREY.g * 0.85, GREY.b * 0.82)
			t.face("tablas", [Vector3(-deep * 0.5, 0, 0), Vector3(0, peak - 0.1, 0), Vector3(deep * 0.5, 0, 0)], Vector3.RIGHT, Vector3.DOWN))
	t.paint = Color(0.9, 0.85, 0.75)
	t.tube("carrizo", range(9).map(func(i: int) -> Vector3: return Vector3((i / 8.0 - 0.5) * (wide + over * 2.0), top + peak + 0.18 - 0.2 * sin(i / 8.0 * PI), 0)), [0.24], 8, 0.08, 1.5)
	t.paint = DEAD
	for i in 5:
		var x := (i / 4.0 - 0.5) * (wide + 0.8)
		for s: float in [-1.0, 1.0]:
			t.beam("viga", Vector3(x - s * 0.12, top + peak + 0.62, -s * 0.28), Vector3(x + s * 0.1, top + peak - 0.55, s * 0.72), 0.07, 0.07, Vector3.RIGHT)
	# El porche: barandilla, escalera al agua, un farol y lo que cuelga.
	var z := deep * 0.5 + front
	for sx: float in [-1.0, 1.0]:
		t.paint = GREY
		t.beam("viga", Vector3(sx * wide * 0.5, FLOOR + 0.85, deep * 0.5), Vector3(sx * wide * 0.5, FLOOR + 0.9, z), 0.07, 0.09)
		t.beam("viga", Vector3(sx * wide * 0.5, FLOOR + 0.9, z), Vector3(sx * 0.7, FLOOR + 0.86, z), 0.07, 0.09)
	for i in 8:
		t.box("viga", Vector3(0, FLOOR - 0.25 - i * 0.32, z + 0.22 + i * 0.07), Vector3(0.75, 0.05, 0.10), Vector3.ZERO, 0.01)
	for s: float in [-1.0, 1.0]:
		t.beam("viga", Vector3(s * 0.42, FLOOR + 0.3, z + 0.12), Vector3(s * 0.42, -1.4, z + 0.8), 0.08, 0.08)
	t.paint = DEAD
	t.beam("viga", Vector3(wide * 0.5, FLOOR + 0.9, z), Vector3(wide * 0.5 + 0.06, FLOOR + 2.35, z), 0.09, 0.09)
	t.beam("viga", Vector3(wide * 0.5 + 0.04, FLOOR + 2.25, z - 0.1), Vector3(wide * 0.5 + 0.04, FLOOR + 2.3, z + 0.6), 0.07, 0.07, Vector3.UP)
	_lantern(Vector3(wide * 0.5 + 0.04, FLOOR + 1.93, z + 0.52), 1.3)
	_barrel(Vector3(-wide * 0.5 + 0.45, FLOOR + 0.03, deep * 0.5 + 0.55))
	for i in 5:
		_rag(Vector3(lerpf(-wide * 0.45, wide * 0.35, i / 4.0), top - 0.35, deep * 0.5 + over - 0.1), 0.16, t.rng.randf_range(0.5, 0.95), RAGS[t.rng.randi() % RAGS.size()], _jitter(0.5))
	for i in 7:
		_moss(Vector3(_jitter(wide * 0.6), top - 0.25, [-1.0, 1.0][i % 2] * (deep * 0.5 + over - 0.05)), 0.9, t.rng.randf_range(0.7, 1.7))
	if porch_side:
		t.inside(Taller.moved(wide * 0.5 + 1.3, 0, -0.3), func() -> void:
			for zz: float in [-1.6, 1.6]:
				_pile(0.9, zz, FLOOR + 0.9)
			_deck(Vector3(0, FLOOR - 0.02, 0), 2.3, 3.6)
			_net(Vector3(0.9, FLOOR + 1.75, -1.6), Vector3(0.9, FLOOR + 1.75, 1.6), 1.5)
			t.paint = DEAD
			t.beam("viga", Vector3(0.9, FLOOR + 0.8, -1.6), Vector3(0.9, FLOOR + 1.8, -1.6), 0.09, 0.09)
			t.beam("viga", Vector3(0.9, FLOOR + 0.8, 1.6), Vector3(0.9, FLOOR + 1.8, 1.6), 0.09, 0.09)
			t.beam("viga", Vector3(0.9, FLOOR + 1.78, -1.8), Vector3(0.9, FLOOR + 1.78, 1.8), 0.08, 0.08, Vector3.UP)
			_basket(Vector3(-0.3, FLOOR + 0.03, 0.8)))
	t.solid(Vector3(0, 2.0, front * 0.5), Vector3(wide + 0.4, 6.0, deep + front))
	if porch_side:
		t.solid(Vector3(wide * 0.5 + 1.3, 0.5, -0.3), Vector3(2.4, 4.0, 3.8))


## Red colgada entre dos puntos.
func _net(a: Vector3, b: Vector3, drop: float) -> void:
	t.paint = Color(0.45, 0.42, 0.33)
	var at := func(s: float, d: float) -> Vector3:
		return a.lerp(b, s) + Vector3(0.10 * sin(s * 9.0 + d * 3.0), -d * drop * (1.0 + 0.18 * sin(s * PI)), 0.10 * sin(d * 5.0 + s * 4.0))
	for i in 15:
		t.tube("tela", range(7).map(func(k: int) -> Vector3: return at.call(i / 14.0, k / 6.0)), [0.009], 3)
	for k in 9:
		t.tube("tela", range(11).map(func(i: int) -> Vector3: return at.call(i / 10.0, k / 8.0)), [0.009], 3)
	t.paint = Color(0.62, 0.42, 0.25)
	for i in 6:
		_blob("viga", at.call((i + 0.5) / 6.0, 1.0), Vector3(0.05, 0.07, 0.05))


func _basket(at: Vector3) -> void:
	t.paint = Color(0.75, 0.62, 0.40)
	t.inside(Taller.moved(at.x, at.y, at.z), func() -> void:
		t.lathe("paja", [Vector2(0.24, 0.0), Vector2(0.34, 0.2), Vector2(0.36, 0.42), Vector2(0.39, 0.45), Vector2(0.33, 0.45), Vector2(0.30, 0.2), Vector2(0.0, 0.12)], 14)
		for i in 7:
			_fish(Vector3(_jitter(0.14), 0.36 + _jitter(0.05), _jitter(0.14)), Vector3(cos(i * 2.0), 0.35, sin(i * 2.0)), 0.3))


func _fish(at: Vector3, way: Vector3, long: float) -> void:
	way = way.normalized()
	t.paint = Color(0.50, 0.54, 0.52) * t.rng.randf_range(0.7, 1.05)
	t.paint.a = 1.0
	t.tube("tela", [at - way * long * 0.5, at - way * long * 0.25, at + way * long * 0.1, at + way * long * 0.36, at + way * long * 0.5], [0.008, long * 0.10, long * 0.12, long * 0.035, long * 0.10], 6)


## Casa de las de la ciudad, abandonada y hundida `down` metros.
func _drowned(number: int, how: Dictionary, down: float, lean: float) -> void:
	lived = false
	t.inside(Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, lean * 0.5), Vector3(0, -down, 0)), func() -> void:
		_house(number, how))
	var w: float = how["wide"]
	var d: float = how["deep"]
	var eaves := 0.0
	for box: Array in t.solids:
		eaves = maxf(eaves, (box[0] as Vector3).y + (box[1] as Vector3).y * 0.5)
	for i in 16:
		var side := t.rng.randf() < 0.5
		var s := 1.0 if t.rng.randf() < 0.5 else -1.0
		_moss(Vector3(_jitter(w * 0.5) if side else s * (w * 0.5 + 0.35), minf(eaves, 5.0) * t.rng.randf_range(0.75, 1.0), s * (d * 0.5 + 0.35) if side else _jitter(d * 0.5)), t.rng.randf_range(0.8, 1.4), t.rng.randf_range(0.9, 2.4))
	# Lo que dejó el agua contra la pared.
	for i in 12:
		t.paint = GREY * t.rng.randf_range(0.5, 0.9)
		t.paint.a = 1.0
		var a := t.rng.randf() * TAU
		var p := Vector3(cos(a) * (w * 0.5 + 0.7), _jitter(0.08), sin(a) * (d * 0.5 + 0.7))
		t.box("tablas", p, Vector3(t.rng.randf_range(0.8, 2.0), 0.06, 0.24), Vector3(_jitter(0.15), t.rng.randf() * TAU, _jitter(0.15)), 0.012, 0)


## El campanario del pueblo: el agua llega al reloj y la campana sigue ahí.
func _drowned_bell() -> void:
	lived = false
	t.inside(Transform3D(Basis(Vector3.BACK, -0.115) * Basis(Vector3.RIGHT, 0.05), Vector3(0, -9.5, 0)), _belfry)
	lived = true
	for i in 14:
		var a := TAU * i / 14.0
		_moss(Vector3(1.0 + cos(a) * 3.1, [11.0, 7.8, 2.4][i % 3], sin(a) * 3.1), 1.4, t.rng.randf_range(1.5, 3.6))
	# El nido de faroles que alguien sigue encendiendo arriba.
	_lantern(Vector3(1.4, 12.6, 1.6), 2.2)


## Casco de tablas: de proa (+Z) a popa.
func _hull(long: float, wide: float, deep: float) -> void:
	const N := 14
	const S := 6
	var spot := func(i: int, k: int, thick: float) -> Vector3:
		var s := i / float(N)
		var body := pow(sin(PI * lerpf(0.10, 0.985, s)), 0.62)
		var a := k / float(S) * PI
		var rise := 0.34 * pow(absf(s * 2.0 - 1.0), 2.6)
		var x := -cos(a) * (wide * 0.5 * body - thick)
		var y := -pow(sin(a), 0.55) * (deep - thick) * lerpf(0.55, 1.0, body)
		return Vector3(x, y + deep * 0.62 + rise, (s - 0.5) * long)
	for i in N:
		for k in S:
			var tone := 0.72 + 0.30 * absf(sin(k * 2.7))
			t.paint = Color(GREY.r * tone, GREY.g * tone, GREY.b * tone)
			for inner in 2:
				var h := 0.05 * inner
				var p: Array = [spot.call(i, k, h), spot.call(i + 1, k, h), spot.call(i + 1, k + 1, h), spot.call(i, k + 1, h)]
				var z0 := i / float(N) * long
				var z1 := (i + 1) / float(N) * long
				var uv := [Vector2(k * 0.24, z0), Vector2(k * 0.24, z1), Vector2(k * 0.24 + 0.24, z1), Vector2(k * 0.24 + 0.24, z0)]
				var n: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[3] as Vector3) - p[0]).normalized()
				# Por fuera mira hacia fuera; por dentro, al revés.
				var out: Vector3 = ((p[0] as Vector3) + p[2]) * 0.5 - Vector3(0, deep, ((p[0] as Vector3).z + (p[2] as Vector3).z) * 0.5)
				if n.dot(out) * (1.0 - 2.0 * inner) < 0.0:
					n = -n
				t.quad("tablas", p[0], p[1], p[2], p[3], uv, [n, n, n, n])
	t.paint = DEAD
	for k: int in [0, S]:
		t.tube("viga", range(N + 1).map(func(i: int) -> Vector3: return spot.call(i, k, 0.02)), [0.045], 6)
	t.tube("viga", [spot.call(N, 0, 0.0) + Vector3(0, 0.22, 0.04), spot.call(N, S / 2, 0.0)], [0.06], 6)
	for i: int in [4, 8, 11]:
		var a: Vector3 = spot.call(i, 0, 0.05)
		var b: Vector3 = spot.call(i, S, 0.05)
		t.box("tablas", (a + b) * 0.5 - Vector3(0, 0.12, 0), Vector3(a.distance_to(b), 0.045, 0.27), Vector3.ZERO, 0.01, 0)
	t.tube("viga", [Vector3(-0.32, 0.32, -long * 0.38), Vector3(-0.1, 0.36, 0.2), Vector3(0.12, 0.34, long * 0.30)], [0.028], 6)
	t.box("tablas", Vector3(0.18, 0.34, long * 0.36), Vector3(0.16, 0.03, 0.6), Vector3(0, 0.18, 0), 0.01, 2)


func _boat(lamp: bool) -> void:
	_hull(4.4, 1.5, 0.62)
	if lamp:
		t.paint = DEAD
		t.tube("viga", [Vector3(0, 0.1, 1.9), Vector3(0.02, 1.5, 1.95), Vector3(0, 2.0, 2.15), Vector3(0, 2.05, 2.5)], [0.04, 0.035, 0.03], 6)
		_lantern(Vector3(0, 1.72, 2.48), 1.25)
		_basket(Vector3(0.1, 0.12, -0.9))
	t.paint = Color(0.50, 0.44, 0.32)
	t.tube("tela", _curve([Vector3(0, 0.55, 2.15), Vector3(0.3, 0.05, 2.7), Vector3(0.8, -0.4, 3.4)], 8), [0.022], 5)
	t.solid(Vector3(0, 0.2, 0), Vector3(1.4, 1.2, 4.3))


## Una balsa con una cama hecha: alguien no quiso dejarla.
func _raft() -> void:
	for i in 9:
		t.paint = Color(0.8, 0.82, 0.74) * t.rng.randf_range(0.75, 1.0)
		t.paint.a = 1.0
		var x := (i - 4) * 0.34
		t.inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + _jitter(0.02)), Vector3(x, 0.03 + _jitter(0.03), _jitter(0.15))), func() -> void:
			t.lathe("viga", [Vector2(0.0, -1.7), Vector2(0.16, -1.69), Vector2(0.185, -1.6), Vector2(0.175, 0.0), Vector2(0.185, 1.6), Vector2(0.16, 1.69), Vector2(0.0, 1.7)], 10))
	t.paint = Color(0.50, 0.44, 0.32)
	for z: float in [-1.2, 1.2]:
		t.tube("tela", range(19).map(func(i: int) -> Vector3: return Vector3((i / 18.0 - 0.5) * 3.1, 0.20 + 0.03 * absf(sin(i * PI / 2.0)), z)), [0.03], 5)
	t.paint = DARK
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			t.box("viga", Vector3(sx * 0.52, 0.55, z), Vector3(0.10, 0.85 if z > 0.0 else 1.25, 0.10))
		t.box("viga", Vector3(sx * 0.52, 0.48, 0), Vector3(0.08, 0.16, 2.0))
	t.box("tablas", Vector3(0, 0.92, -1.0), Vector3(1.0, 0.45, 0.05), Vector3.ZERO, 0.02, 0)
	t.paint = Color(0.80, 0.76, 0.66)
	t.box("tela", Vector3(0, 0.62, 0), Vector3(1.0, 0.20, 1.95), Vector3.ZERO, 0.07)
	t.paint = Color(0.32, 0.42, 0.52)
	t.box("tela", Vector3(0, 0.70, 0.28), Vector3(1.12, 0.16, 1.45), Vector3(0.01, 0, 0.01), 0.06)
	t.paint = Color(0.88, 0.85, 0.76)
	t.box("tela", Vector3(0, 0.78, -0.70), Vector3(0.72, 0.16, 0.38), Vector3(-0.15, 0.06, 0), 0.07)
	t.paint = Color(0.62, 0.20, 0.16)
	t.lathe_at(Vector3(0.22, 0.79, 0.2), "tela", [Vector2(0.0, 0.0), Vector2(0.09, 0.02), Vector2(0.07, 0.16), Vector2(0.0, 0.2)], 8)
	t.solid(Vector3(0, 0.4, 0), Vector3(3.0, 1.2, 3.4))


## Pasarela de 8 m que sale hacia +Z, con un farol en la punta.
func _jetty() -> void:
	for i in 5:
		for s: float in [-1.0, 1.0]:
			_pile(s * 0.95, i * 2.0 - 4.0, 0.75 + (0.55 if i % 2 == 0 else 0.0) + _jitter(0.15), 0.11)
	t.paint = DEAD
	for s: float in [-1.0, 1.0]:
		t.beam("viga", Vector3(s * 0.8, 0.52, -4.2), Vector3(s * 0.8, 0.52, 4.2), 0.13, 0.13, Vector3.UP)
	_deck(Vector3(0, 0.62, 0), 2.0, 8.4)
	t.beam("viga", Vector3(0.95, 0.7, 4.0), Vector3(1.0, 2.9, 4.0), 0.10, 0.10)
	t.beam("viga", Vector3(1.0, 2.8, 3.9), Vector3(1.0, 2.85, 4.7), 0.07, 0.07, Vector3.UP)
	_lantern(Vector3(1.0, 2.45, 4.6), 1.4)
	t.paint = Color(0.50, 0.44, 0.32)
	t.tube("tela", _curve([Vector3(-0.95, 1.1, 4.0), Vector3(-0.98, 0.72, 2.0), Vector3(-0.95, 1.1, 0.0), Vector3(-0.98, 0.70, -2.0), Vector3(-0.95, 1.1, -4.0)], 24), [0.025], 5)
	t.solid(Vector3(0, 0, 0), Vector3(2.1, 1.9, 8.4))


## Dos postes con su maroma, para el borde del último muelle. Va a lo largo de Z.
func _railing(lamp: bool) -> void:
	_pile(0, -2.0, 1.45, 0.12)
	_pile(0, 2.0, 1.45, 0.12)
	for h: float in [1.3, 0.85]:
		t.paint = Color(0.50, 0.44, 0.32)
		t.tube("tela", _curve([Vector3(0, h, -2.0), Vector3(0.03, h - 0.28, 0), Vector3(0, h, 2.0)], 12), [0.03], 6)
	if lamp:
		t.paint = DEAD
		t.tube("viga", [Vector3(0, 1.2, -2.0), Vector3(0.04, 2.7, -2.0), Vector3(-0.1, 3.0, -2.0), Vector3(-0.55, 3.05, -2.0)], [0.07, 0.055, 0.05, 0.035], 7)
		_lantern(Vector3(-0.52, 2.68, -2.0), 1.35)
	_rag(Vector3(0.02, 1.25, 2.02), 0.14, 0.7, RAGS[t.rng.randi() % RAGS.size()], 0.3)
	for z: float in [-2.0, 2.0]:
		t.solid(Vector3(0, 0.8, z), Vector3(0.3, 2.0, 0.3))


## Redes puestas a secar.
func _nets() -> void:
	for x: float in [-2.4, 0.0, 2.4]:
		_pile(x, 0, 2.7, 0.08)
	t.paint = DEAD
	t.beam("viga", Vector3(-2.7, 2.6, 0), Vector3(2.7, 2.66, 0), 0.08, 0.08)
	_net(Vector3(-2.4, 2.6, 0.05), Vector3(0.0, 2.6, 0.05), 1.7)
	_net(Vector3(0.0, 2.6, 0.05), Vector3(2.4, 2.6, 0.05), 1.3)
	t.solid(Vector3(0, 1.2, 0), Vector3(5.0, 2.8, 0.3))


## Pescado colgado en un secadero.
func _drying_rack() -> void:
	for x: float in [-1.4, 1.4]:
		t.paint = DEAD
		for s: float in [-1.0, 1.0]:
			t.beam("viga", Vector3(x, -1.0, s * 0.75), Vector3(x, 2.05, -s * 0.10), 0.08, 0.08, Vector3.RIGHT)
	for y: float in [1.85, 1.15]:
		var z := (2.05 - y) * 0.3
		t.paint = DEAD
		t.beam("viga", Vector3(-1.6, y, z), Vector3(1.6, y, z), 0.05, 0.05)
		for i in 11:
			_fish(Vector3(-1.3 + i * 0.26, y - 0.24, z), Vector3(_jitter(0.1), 1, _jitter(0.1)), t.rng.randf_range(0.32, 0.46))
	_basket(Vector3(0.6, 0.0, 0.9))
	t.solid(Vector3(0, 0.8, 0), Vector3(3.0, 2.0, 1.2))


## Varas con una cinta por cada familia que se fue, y frascos que suenan con el viento.
func _ribbons() -> void:
	for i in 4:
		var foot := Vector3(_jitter(0.8), -0.4, _jitter(0.5))
		var top := foot + Vector3(_jitter(0.7), t.rng.randf_range(3.2, 4.9), _jitter(0.5))
		t.paint = GREY * t.rng.randf_range(0.7, 1.0)
		t.paint.a = 1.0
		t.tube("viga", _curve([foot, foot.lerp(top, 0.5) + Vector3(_jitter(0.18), 0, _jitter(0.18)), top], 8), [0.06, 0.05, 0.04, 0.03, 0.02], 6, 0.12)
		for k in 7:
			var p := foot.lerp(top, 0.42 + k * 0.085)
			_rag(p, 0.09, t.rng.randf_range(0.7, 1.7), RAGS[t.rng.randi() % RAGS.size()], t.rng.randf() * TAU)
		t.paint = Color(0.35, 0.30, 0.22)
		var hang := foot.lerp(top, 0.9) + Vector3(0.12, 0, 0)
		t.tube("tela", [hang, hang - Vector3(0, 0.45, 0)], [0.006], 3)
		t.lathe_at(hang - Vector3(0, 0.68, 0), "hueso" if i % 2 else "runa", [Vector2(0.0, 0.0), Vector2(0.05, 0.02), Vector2(0.055, 0.14), Vector2(0.02, 0.2), Vector2(0.0, 0.24)], 8)
	for i in 10:
		t.paint = Color.WHITE
		t.rubble("roca", Vector3(_jitter(0.9), 0.05, _jitter(0.7)), t.rng.randf_range(0.14, 0.32))
	t.solid(Vector3(0, 1, 0), Vector3(1.2, 2.4, 0.9))


## Farol clavado en el fondo, torcido.
func _water_lamp() -> void:
	t.paint = DEAD
	t.tube("viga", _curve([Vector3(0.3, -3.0, 0), Vector3(0.08, 0.5, 0), Vector3(-0.08, 2.5, 0), Vector3(0.12, 3.35, 0), Vector3(0.75, 3.4, 0)], 14), [0.11, 0.10, 0.09, 0.08, 0.075, 0.07, 0.065, 0.06, 0.055, 0.05, 0.045], 7, 0.12)
	t.paint = Color.WHITE
	t.tube("hierro", [Vector3(0.7, 3.38, 0), Vector3(0.71, 3.1, 0)], [0.012], 5)
	_lantern(Vector3(0.71, 2.78, 0), 1.6)
	_moss(Vector3(0.3, 3.38, 0), 0.6, 1.3)
	t.solid(Vector3(0, 1, 0), Vector3(0.35, 3, 0.35))


func _paper_lantern(at: Vector3, size: float) -> void:
	t.inside(Transform3D(Basis.from_scale(Vector3.ONE * size), at), func() -> void:
		t.paint = [Color(1.0, 1.0, 1.0), Color(1.0, 0.86, 0.72), Color(1.0, 0.94, 0.8)][t.rng.randi() % 3]
		t.lathe("papel", [Vector2(0.10, 0.0), Vector2(0.17, 0.10), Vector2(0.18, 0.24), Vector2(0.11, 0.36)], 8, 0.0, false)
		t.paint = DARK
		for y: float in [0.0, 0.36]:
			t.lathe("viga", [Vector2(0.0, y - 0.015), Vector2(0.12, y - 0.015), Vector2(0.12, y + 0.015), Vector2(0.0, y + 0.015)], 8, 0.0, true)
		for i in 4:
			var a := TAU * i / 4.0
			t.tube("viga", [Vector3(cos(a) * 0.105, 0.0, sin(a) * 0.105), Vector3(cos(a) * 0.178, 0.10, sin(a) * 0.178), Vector3(cos(a) * 0.188, 0.24, sin(a) * 0.188), Vector3(cos(a) * 0.115, 0.36, sin(a) * 0.115)], [0.008], 4))


## Farolillo de papel colgado de una cuerda, con el nombre de alguien.
func _hung_lantern() -> void:
	_paper_lantern(Vector3.ZERO, 1.25)
	t.glow(Vector3(0, 0.2, 0), 1.0)
	t.paint = Color(0.35, 0.30, 0.22)
	t.tube("tela", [Vector3(0, 0.44, 0), Vector3(0.02, 1.6, 0), Vector3(0, 3.2, 0)], [0.008], 3)
	_rag(Vector3(0, -0.02, 0), 0.10, 0.45, RAGS[t.rng.randi() % RAGS.size()], 0.4)


## El que flota: una tablita con su luz.
func _floating_lantern() -> void:
	t.paint = GREY
	t.lathe("tablas", [Vector2(0.0, -0.03), Vector2(0.24, -0.03), Vector2(0.27, 0.03), Vector2(0.0, 0.035)], 10, 0.0, true)
	_paper_lantern(Vector3(0, 0.04, 0), 1.0)


func _lily_pads() -> void:
	for i in 11:
		var a := t.rng.randf() * TAU
		var r := sqrt(t.rng.randf()) * 1.6
		var size := t.rng.randf_range(0.16, 0.40)
		var center := Vector3(cos(a) * r, t.rng.randf_range(0.006, 0.03), sin(a) * r)
		var turn := t.rng.randf() * TAU
		var tone: Color = [Color(0.30, 0.42, 0.16), Color(0.22, 0.36, 0.15), Color(0.45, 0.42, 0.16), Color(0.36, 0.24, 0.16)][t.rng.randi() % 4]
		var last := Vector3.ZERO
		for k in 13:
			var b := turn + 0.22 + (TAU - 0.44) * k / 12.0
			var rim := center + Vector3(cos(b), 0, sin(b)) * size + Vector3(0, 0.02 * sin(b * 3.0), 0)
			if k > 0:
				t.paint = tone * (0.85 + 0.25 * (k % 2))
				t.paint.a = 1.0
				t.face("nenufar", [center, last, rim], Vector3.RIGHT, Vector3.BACK)
			last = rim
		if i % 5 == 0:
			var flower := center + Vector3(0, 0.05, 0)
			for ring in 3:
				for k in 7:
					var b := TAU * (k + ring * 0.5) / 7.0
					var out := Vector3(cos(b), 0, sin(b))
					var side := Vector3(-sin(b), 0, cos(b)) * 0.032
					var lift := 0.03 + ring * 0.045
					t.paint = [Color(0.86, 0.60, 0.70), Color(0.93, 0.78, 0.82), Color(0.97, 0.92, 0.88)][ring]
					var tip := flower + out * (0.16 - ring * 0.04) + Vector3(0, lift * 1.5, 0)
					var mid := flower + out * (0.09 - ring * 0.02) + Vector3(0, lift * 0.6, 0)
					t.face("nenufar", [flower, mid - side, tip, mid + side], Vector3.RIGHT, Vector3.BACK)
			t.paint = Color(0.98, 0.75, 0.20)
			_blob("nenufar", flower + Vector3(0, 0.05, 0), Vector3(0.028, 0.03, 0.028))


## Tablón del camino, atravesado.
func _plank() -> void:
	t.paint = GREY
	t.box("tablas", Vector3(0, 0.02, 0), Vector3(3.9, 0.10, 0.30), Vector3.ZERO, 0.02, 0)


# --- Mangles --------------------------------------------------------------------------------

## Rama que se abre hacia los lados; de cada una salen otras.
func _limb(from: Vector3, way: Vector3, long: float, radius: float, depth: int, tops: Array) -> void:
	var path := [from]
	var radii := [radius]
	var p := from
	var here := way
	for i in 6:
		here = (here + Vector3(_jitter(0.30), t.rng.randf_range(-0.16, 0.16), _jitter(0.30))).normalized()
		p += here * long / 6.0
		path.append(p)
		radii.append(lerpf(radius, radius * 0.30, (i + 1.0) / 6.0))
	t.paint = Color(0.80, 0.84, 0.76)
	t.tube("corteza", path, radii, [10, 7, 5][mini(depth, 2)], 0.10)
	tops.append([p, depth, path[3]])
	if depth < 2:
		for i in [4, 3][depth]:
			var k := t.rng.randi_range(2, 6)
			var turn := Vector3(_jitter(1.0), t.rng.randf_range(-0.10, 0.45), _jitter(1.0)).normalized()
			_limb(path[k], (here * 0.6 + turn).normalized(), long * t.rng.randf_range(0.42, 0.62), float(radii[k]) * 0.65, depth + 1, tops)


## Copa en pisos: láminas de hojas casi tumbadas, y barbas de musgo que cuelgan.
func _canopy(tops: Array, leaves: int, span: float, size: float, moss: float) -> void:
	var middle := Vector3.ZERO
	for top: Array in tops:
		middle += top[0] / float(tops.size())
	middle.y -= span
	var heap := t._heap("hojas_mangle")
	for top: Array in tops:
		if top[1] == 0:
			continue
		var tone: Color = LEAF[t.rng.randi() % LEAF.size()]
		for i in leaves:
			var out := Vector3(t.rng.randfn(), t.rng.randfn() * 0.35, t.rng.randfn()) * span * 0.55
			var p: Vector3 = top[0] + out
			var turn := Basis.from_euler(Vector3(-PI * 0.5 + _jitter(0.7), t.rng.randf() * TAU, _jitter(0.5)))
			var n := ((p - middle).normalized() + Vector3(0, 0.5, 0) + out.normalized() * 0.4).normalized()
			var light := lerpf(0.5, 1.1, clampf(out.y / span + 0.5, 0.0, 1.0))
			var s := size * t.rng.randf_range(0.75, 1.25)
			t.paint = tone * t.rng.randf_range(0.8, 1.15)
			t.paint.a = 1.0
			var first := heap.points.size()
			for c: Array in [[-1, 1], [1, 1], [1, -1], [-1, -1]]:
				t._point(heap, p + turn * Vector3(c[0], c[1], 0) * s * 0.5, n, Vector2(c[0] * 0.5 + 0.5, 0.5 - c[1] * 0.5))
				heap.uv2.append(Vector2(0.6, light))
			heap.index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
		if t.rng.randf() < 0.85:
			_moss((top[0] as Vector3).lerp(top[2], t.rng.randf_range(0.1, 0.8)), moss * t.rng.randf_range(0.28, 0.5), moss * t.rng.randf_range(0.6, 1.3))


## Mangle: el tronco no toca el agua, lo levantan sus raíces en arco.
func _mangrove(high: float, spread: float, roots: int) -> void:
	var crotch := high * 0.27
	var lean := Vector3(_jitter(0.9), 0, _jitter(0.9))
	for i in roots:
		var a := TAU * i / roots + _jitter(0.25)
		var way := Vector3(cos(a), 0, sin(a))
		var far := spread * t.rng.randf_range(0.36, 0.68)
		var from := Vector3(0, crotch * t.rng.randf_range(0.75, 1.25), 0)
		t.paint = Color(0.74, 0.78, 0.70)
		t.tube("corteza", _curve([from, way * far * 0.45 + Vector3(0, crotch * 0.92, 0), way * far * 0.85 + Vector3(0, crotch * 0.35, 0), way * far + Vector3(0, -2.2, 0)], 9), [0.16, 0.15, 0.13, 0.12, 0.11, 0.10, 0.09, 0.08], 7, 0.12)
		if i % 2 == 0:
			var mid := way * far * 0.6 + Vector3(0, crotch * 0.72, 0)
			var side := way.cross(Vector3.UP) * _jitter(1.4)
			t.tube("corteza", _curve([mid, mid + side * 0.6 + way * 0.3 + Vector3(0, -crotch * 0.3, 0), mid + side + way * 0.35 + Vector3(0, -crotch * 0.72 - 2.0, 0)], 6), [0.09, 0.08, 0.06], 6, 0.1)
	var crown := Vector3(0, high * 0.60, 0) + lean
	t.paint = Color(0.80, 0.84, 0.76)
	t.tube("corteza", _curve([Vector3(0, crotch * 0.8, 0), lean * 0.2 + Vector3(_jitter(0.3), high * 0.42, _jitter(0.3)), crown], 9), [0.34, 0.36, 0.33, 0.30, 0.28, 0.26, 0.25, 0.24], 11, 0.14)
	var tops := []
	for i in 6:
		var a := TAU * i / 6.0 + _jitter(0.3)
		_limb(crown + Vector3(0, -high * 0.12 * (i % 3), 0), Vector3(cos(a), t.rng.randf_range(0.15, 0.75), sin(a)).normalized(), spread * t.rng.randf_range(0.62, 0.9), 0.17, 0, tops)
	_canopy(tops, 7, 1.5, 1.5, 2.6)
	t.solid(Vector3(0, 1, 0), Vector3(1.4, 4, 1.4))


## El Gran Mangle. El camino (a lo largo de Z) pasa por debajo, entre sus raíces.
func _great_mangrove() -> void:
	var knot := 12.5
	for i in 22:
		var a := TAU * (i + 0.5) / 22.0 + _jitter(0.06)
		var far := t.rng.randf_range(12.5, 18.0)
		# Hueco para el camino, por delante y por detrás.
		if absf(cos(a)) * far < 6.6:
			continue
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP) * _jitter(1.6)
		t.paint = Color(0.80, 0.85, 0.76)
		_twist([way * 1.0 + Vector3(0, knot + 1.5, 0), way * far * 0.34 + Vector3(0, knot - 1.6, 0), way * far * 0.70 + side + Vector3(0, 6.4, 0), way * far * 0.94 + side + Vector3(0, 1.4, 0), way * far * 1.04 + side + Vector3(0, -3.0, 0)],
			t.rng.randf_range(0.75, 1.15), t.rng.randf_range(0.42, 0.6), 11, 2 if i % 3 == 0 else 1, 22)
		if i % 2 == 0:
			var mid := way * far * 0.66 + side + Vector3(0, 6.6, 0)
			var off := way.cross(Vector3.UP) * (2.6 if i % 4 == 0 else -2.6)
			_twist([mid, mid + off * 0.6 + way * 0.8 + Vector3(0, -2.0, 0), mid + off + way * 1.6 + Vector3(0, -9.5, 0)], 0.45, 0.24, 9, 1, 12)
		var foot := way * far * 0.95 + side
		t.solid(Vector3(foot.x, 1.0, foot.z), Vector3(1.7, 6.0, 1.7), -a)
	t.paint = Color(0.82, 0.86, 0.78)
	_bark([Vector3(0, knot - 1.8, 0), Vector3(0.3, knot + 2.0, 0.1), Vector3(0.8, knot + 8.0, -0.4), Vector3(0.4, knot + 14.0, -0.6)], [1.9, 2.6, 2.0, 1.6], 30)
	var tops := []
	for i in 11:
		var a := TAU * i / 11.0 + _jitter(0.2)
		_limb(Vector3(0.5, knot + [7.5, 10.5, 13.5][i % 3], -0.4), Vector3(cos(a), [0.22, 0.38, 0.70][i % 3], sin(a)).normalized(), t.rng.randf_range(13.0, 17.0), t.rng.randf_range(0.65, 0.95), 0, tops)
	_canopy(tops, 26, 3.4, 2.9, 7.5)
	# Micelio que aún brilla, y los farolillos de quien pasa.
	t.paint = Color.WHITE
	for i in 14:
		var a := TAU * i / 14.0
		if absf(cos(a)) < 0.45:
			continue
		var way := Vector3(cos(a), 0, sin(a))
		t.tube("runa", _curve([way * 2.75 + Vector3(0.3, knot + 5.0, 0), way * 2.95 + Vector3(0.3, knot + 1.8, 0), way * 4.9 + Vector3(0, knot - 0.9, 0)], 14), [0.045, 0.035, 0.02], 5)
	for i in 12:
		var at := Vector3(_jitter(6.0), t.rng.randf_range(5.4, 8.6), _jitter(8.0))
		_paper_lantern(at, 1.5)
		t.glow(at + Vector3(0, 0.3, 0), 1.4)
		t.paint = Color(0.35, 0.30, 0.22)
		t.tube("tela", [at + Vector3(0, 0.5, 0), Vector3(at.x * 0.55, knot + 0.5, at.z * 0.55)], [0.012], 3)
	for i in 26:
		var a := t.rng.randf() * TAU
		var r := t.rng.randf_range(2.0, 8.0)
		_moss(Vector3(cos(a) * r, knot + 0.4 - r * 0.32, sin(a) * r), t.rng.randf_range(1.0, 1.9), t.rng.randf_range(2.2, 4.2))


# --- La que sostenía el suelo ---------------------------------------------------------------------

## Vértebra: cuerpo, espina y dos alas. El espinazo va por Z.
func _vertebra(size: float) -> void:
	t.inside(Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), func() -> void:
		t.paint = Color(1.0, 0.98, 0.92)
		t.inside(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), func() -> void:
			t.lathe("hueso", [Vector2(0.0, -0.95), Vector2(0.62, -0.92), Vector2(0.78, -0.72), Vector2(0.56, -0.1), Vector2(0.58, 0.2), Vector2(0.80, 0.74), Vector2(0.62, 0.93), Vector2(0.0, 0.90)], 18))
		t.tube("hueso", [Vector3(0, 0.3, 0.1), Vector3(0, 1.1, -0.15), Vector3(0, 1.9, -0.65), Vector3(0, 2.15, -0.95)], [0.36, 0.24, 0.17, 0.10], 9, 0.10)
		for s: float in [-1.0, 1.0]:
			t.tube("hueso", [Vector3(s * 0.3, 0.1, 0), Vector3(s * 0.95, 0.28, -0.1), Vector3(s * 1.35, 0.15, -0.25)], [0.30, 0.22, 0.13], 9, 0.10))


## Un trozo de costillar por el que pasa el camino: dos vértebras arriba y las costillas hasta el barro.
func _ribs(broken: bool) -> void:
	const HIGH := 9.0
	for k in 2:
		var z := k * 2.7 - 1.35
		t.inside(Taller.moved(0, HIGH, z), _vertebra.bind(1.05))
		for s: float in [-1.0, 1.0]:
			var off := _jitter(0.25)
			var path := _curve([Vector3(s * 0.7, HIGH - 0.1, z), Vector3(s * 3.6, HIGH - 0.4, z + 0.2 + off), Vector3(s * 6.3, HIGH - 3.0, z + 0.5 + off), Vector3(s * 6.7, HIGH - 6.2, z + 0.4 + off), Vector3(s * 5.5, -0.4, z + off), Vector3(s * 4.9, -2.4, z + off)], 22)
			var radii := range(23).map(func(i: int) -> float: return lerpf(0.42, 0.20, i / 22.0) * (1.0 + 0.25 * exp(-pow((i - 9.0) / 5.0, 2.0))))
			t.paint = Color(1.18, 1.14, 1.02)
			if broken and (k == 0) == (s > 0.0):
				var cut := 9 + k * 3
				t.tube("hueso", path.slice(0, cut), radii.slice(0, cut - 1) + [0.12], 10, 0.10)
				# Lo que falta, caído al lado.
				t.inside(Transform3D(Basis(Vector3.UP, 0.5 * s) * Basis(Vector3.BACK, s * 1.35), Vector3(s * 10.5, 0.0, z + 1.5)), func() -> void:
					t.tube("hueso", path.slice(cut).map(func(p: Vector3) -> Vector3: return p - path[cut + 5]), radii.slice(cut), 10, 0.10))
				continue
			t.tube("hueso", path, radii, 11, 0.10)
			for i in 3:
				_moss((path[4 + i * 3] as Vector3) + Vector3(0, -0.2, 0), t.rng.randf_range(0.8, 1.3), t.rng.randf_range(1.0, 2.8))
			t.solid(Vector3(s * 5.6, 1.0, z + off), Vector3(1.0, 5.0, 0.8))


## Calavera de anguila gigante, con la boca abierta hacia +Z y medio hundida.
func _skull() -> void:
	t.inside(Transform3D(Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, PI * 0.5 - 0.20), Vector3(0, 2.2, -4.2)), func() -> void:
		# Ahora +Y es hacia el morro y -Z hacia arriba.
		t.paint = Color(1.02, 1.0, 0.94)
		var rows := [[0.0, 0.35, 0.30, 0.0], [0.35, 1.25, 1.0, -0.05], [1.3, 1.95, 1.45, -0.12], [2.6, 2.05, 1.50, -0.10], [3.8, 1.62, 1.18, 0.0], [5.2, 1.18, 0.86, 0.12], [6.8, 0.98, 0.70, 0.22], [8.2, 0.78, 0.52, 0.30], [8.9, 0.40, 0.26, 0.36], [9.05, 0.05, 0.05, 0.38]]
		_cloth_shape("hueso", rows, func(a: float, y: float) -> float:
			# a = -PI/2 es lo alto. Cuencas, a los lados y hacia delante; ollares, en la punta.
			var out := 1.0
			for s: float in [-1.0, 1.0]:
				var eye := absf(angle_difference(a, -PI * 0.5 + s * 0.98))
				out -= 0.52 * exp(-pow(eye / 0.36, 4.0) - pow((y - 3.55) / 0.72, 4.0))
				var nose := absf(angle_difference(a, -PI * 0.5 + s * 0.55))
				out -= 0.42 * exp(-pow(nose / 0.26, 4.0) - pow((y - 7.7) / 0.36, 4.0))
				var temple := absf(angle_difference(a, -PI * 0.5 + s * 1.15))
				out -= 0.26 * exp(-pow(temple / 0.42, 4.0) - pow((y - 1.75) / 0.62, 4.0))
			out += 0.12 * exp(-pow(angle_difference(a, -PI * 0.5) / 0.22, 2.0)) * smoothstep(3.4, 1.0, y)
			return out + 0.012 * sin(a * 21.0 + y * 3.0))
		# Dientes de arriba, y negro en las cuencas.
		for s: float in [-1.0, 1.0]:
			for i in 13:
				var y := 3.4 + i * 0.42
				var w := lerpf(1.45, 0.52, i / 12.0)
				var long := (0.95 if i % 4 == 1 else 0.55) * lerpf(1.0, 0.8, i / 12.0)
				t.paint = Color(1.1, 1.06, 0.95)
				t.tube("hueso", [Vector3(s * w, y, 0.55), Vector3(s * w * 1.04, y + 0.03, 0.55 + long * 0.6), Vector3(s * w * 0.95, y - 0.12, 0.55 + long)], [0.14, 0.09, 0.008], 6)
			t.paint = Color(0.10, 0.09, 0.07)
			_blob("hueso", Vector3(s * 1.0, 3.55, -0.42), Vector3(0.55, 0.62, 0.45)))
	# La mandíbula, caída en el agua.
	for s: float in [-1.0, 1.0]:
		t.paint = Color(0.98, 0.94, 0.86)
		var jaw := _curve([Vector3(s * 1.7, 1.3, -2.9), Vector3(s * 1.95, 0.15, -1.6), Vector3(s * 1.5, -0.10, 1.4), Vector3(s * 0.85, 0.10, 4.0), Vector3(0.0, 0.30, 5.1)], 20)
		t.tube("hueso", jaw, range(21).map(func(i: int) -> float: return lerpf(0.48, 0.24, i / 20.0)), 10, 0.10)
		for i in 10:
			var p: Vector3 = jaw[8 + i]
			var long := 0.85 if i % 3 == 1 else 0.5
			t.paint = Color(1.1, 1.06, 0.95)
			t.tube("hueso", [p + Vector3(0, 0.15, 0), p + Vector3(-s * 0.03, 0.2 + long * 0.6, 0), p + Vector3(-s * 0.12, 0.2 + long, -0.1)], [0.13, 0.08, 0.008], 6)
	# Setas que nacen en una cuenca.
	for i in 9:
		var s := t.rng.randf_range(0.14, 0.34)
		t.inside(Transform3D(Basis(Vector3.BACK, -0.7 + _jitter(0.4)), Vector3(1.35 + _jitter(0.35), 3.35 + _jitter(0.3), -0.7 + _jitter(0.5))), func() -> void:
			t.paint = Color(0.45, 0.95, 0.80)
			t.lathe("runa", [Vector2(0.0, s * 1.55), Vector2(s * 0.6, s * 1.4), Vector2(s, s * 0.95), Vector2(s * 0.3, s * 1.02)], 10)
			t.lathe("tela", [Vector2(s * 0.18, 0.0), Vector2(s * 0.12, s * 1.1)], 7))
	for i in 8:
		_moss(Vector3([-1.0, 1.0][i % 2] * t.rng.randf_range(1.0, 1.9), 2.6, t.rng.randf_range(-3.6, 1.5)), 1.1, t.rng.randf_range(1.0, 2.2))
	t.solid(Vector3(0, 1.4, 0), Vector3(3.8, 5.0, 9.4))


## Vértebras caídas, medio enterradas.
func _loose_bones() -> void:
	for i in 5:
		t.inside(Transform3D(Basis.from_euler(Vector3(_jitter(0.5), i * 0.35 + _jitter(0.4), _jitter(0.9))), Vector3(i * 2.1 - 4.2 + _jitter(0.3), 0.15 + _jitter(0.2), 0.8 * sin(i * 1.1))), _vertebra.bind(t.rng.randf_range(0.75, 1.0)))
	t.solid(Vector3(0, 0.6, 0.2), Vector3(9.6, 2.4, 2.0))


# --- El Barquero --------------------------------------------------------------------------------

## Estatua de 27 m metida en el lago hasta las rodillas: encapuchado, con la pértiga en una mano y la otra tendida. Mira a +Z.
func _ferryman() -> void:
	const SIZE := 12.0
	t.grow = SIZE
	t.paint = Color(0.86, 0.92, 0.86)
	t.inside(Transform3D(Basis.from_scale(Vector3.ONE * SIZE) * Basis(Vector3.RIGHT, 0.05), Vector3(0, -4.6, 0)), func() -> void:
		var body := [[-0.1, 0.62, 0.56, 0.0], [0.04, 0.58, 0.52, 0.0], [0.35, 0.47, 0.42, 0.0], [0.75, 0.375, 0.32, -0.01], [1.05, 0.30, 0.245, -0.015], [1.25, 0.285, 0.225, -0.01], [1.45, 0.315, 0.225, 0.0], [1.62, 0.325, 0.215, 0.01], [1.74, 0.25, 0.185, 0.04], [1.80, 0.15, 0.14, 0.06]]
		_cloth_shape("roca", body, func(a: float, y: float) -> float:
			var low := smoothstep(1.5, 0.1, y)
			return 1.0 + low * (0.085 * sin(a * 9.0 + sin(a * 3.0) * 1.6 + y * 1.4) + 0.035 * sin(a * 21.0 + y * 3.0)) + (1.0 - low) * 0.025 * sin(a * 12.0 + y * 11.0))
		# Capucha honda, sin cara.
		var hood := [[1.62, 0.29, 0.22, 0.02], [1.76, 0.235, 0.215, 0.05], [1.90, 0.205, 0.225, 0.075], [2.03, 0.185, 0.215, 0.085], [2.15, 0.135, 0.165, 0.06], [2.23, 0.055, 0.09, 0.005], [2.26, 0.004, 0.01, -0.05]]
		_cloth_shape("roca", hood, func(a: float, y: float) -> float:
			var front := smoothstep(0.66, 0.95, sin(a)) * smoothstep(1.70, 1.80, y) * smoothstep(2.17, 2.05, y)
			return 1.0 - 0.62 * front + 0.022 * sin(a * 9.0 + y * 12.0))
		t.paint = Color(0.07, 0.08, 0.08)
		_blob("roca", Vector3(0, 1.93, 0.10), Vector3(0.115, 0.15, 0.095))
		t.paint = Color.WHITE
		for s: float in [-1.0, 1.0]:
			_blob("runa", Vector3(s * 0.038, 1.955, 0.192), Vector3(0.012, 0.0075, 0.007))
		t.paint = Color(0.86, 0.92, 0.86)
		# El brazo de la pértiga.
		t.tube("roca", _curve([Vector3(-0.27, 1.62, 0.02), Vector3(-0.42, 1.44, 0.10), Vector3(-0.50, 1.36, 0.26), Vector3(-0.52, 1.46, 0.36)], 10), [0.095, 0.10, 0.10, 0.10, 0.095, 0.09, 0.085, 0.08, 0.06, 0.05, 0.045], 14, 0.05)
		t.tube("roca", _curve([Vector3(-0.44, 1.40, 0.14), Vector3(-0.47, 1.16, 0.20), Vector3(-0.46, 0.92, 0.22)], 8), [0.10, 0.095, 0.08, 0.06, 0.045, 0.03, 0.02, 0.01], 12, 0.10)
		_blob("roca", Vector3(-0.53, 1.48, 0.38), Vector3(0.050, 0.055, 0.050))
		for f in 4:
			t.tube("roca", _curve([Vector3(-0.565, 1.445 + f * 0.024, 0.37), Vector3(-0.575, 1.45 + f * 0.024, 0.43), Vector3(-0.525, 1.45 + f * 0.024, 0.445), Vector3(-0.495, 1.445 + f * 0.024, 0.415)], 6), [0.014, 0.013, 0.010], 6)
		# El otro, tendido hacia quien llega, con la palma arriba.
		t.tube("roca", _curve([Vector3(0.27, 1.60, 0.03), Vector3(0.37, 1.38, 0.12), Vector3(0.35, 1.24, 0.34), Vector3(0.28, 1.25, 0.58)], 12), [0.095, 0.10, 0.10, 0.10, 0.10, 0.095, 0.09, 0.085, 0.08, 0.075, 0.06, 0.05], 14, 0.05)
		t.tube("roca", _curve([Vector3(0.35, 1.26, 0.28), Vector3(0.35, 1.06, 0.33), Vector3(0.34, 0.80, 0.33)], 8), [0.10, 0.095, 0.08, 0.06, 0.045, 0.03, 0.02, 0.01], 12, 0.10)
		_blob("roca", Vector3(0.265, 1.255, 0.64), Vector3(0.056, 0.022, 0.075))
		for f in 4:
			t.tube("roca", [Vector3(0.225 + f * 0.027, 1.262, 0.70), Vector3(0.222 + f * 0.028, 1.272, 0.755), Vector3(0.222 + f * 0.028, 1.295, 0.795)], [0.013, 0.012, 0.007], 6)
		t.tube("roca", [Vector3(0.215, 1.255, 0.61), Vector3(0.178, 1.275, 0.66), Vector3(0.17, 1.30, 0.70)], [0.016, 0.014, 0.008], 6)
		# La pértiga, con su farol.
		t.paint = Color(0.62, 0.62, 0.54)
		t.tube("viga", _curve([Vector3(-0.52, -0.2, 0.42), Vector3(-0.53, 1.2, 0.40), Vector3(-0.525, 2.35, 0.385), Vector3(-0.50, 2.62, 0.42), Vector3(-0.47, 2.66, 0.56), Vector3(-0.46, 2.58, 0.66)], 26), [0.030], 9, 0.10))
	t.grow = 1.0
	var tip: Vector3 = Transform3D(Basis.from_scale(Vector3.ONE * SIZE) * Basis(Vector3.RIGHT, 0.05), Vector3(0, -4.6, 0)) * Vector3(-0.46, 2.58, 0.66)
	t.paint = Color.WHITE
	t.tube("hierro", [tip, tip - Vector3(0, 1.9, 0)], [0.07], 6)
	_lantern(tip - Vector3(0, 3.6, 0), 7.0)
	for i in 34:
		var a := t.rng.randf() * TAU
		_moss(Vector3(cos(a) * 3.7, t.rng.randf_range(11.0, 15.0), sin(a) * 2.8), t.rng.randf_range(1.4, 2.6), t.rng.randf_range(3.0, 7.0))
	for i in 5:
		_moss(Vector3(3.4 + _jitter(0.5), 10.2, 3.0 + i * 0.9), 1.6, t.rng.randf_range(2.5, 4.5))
	for i in 16:
		var a := TAU * i / 16.0 + _jitter(0.2)
		t.paint = Color(0.86, 0.92, 0.86)
		t.rubble("sillar", Vector3(cos(a) * t.rng.randf_range(6.5, 9.5), -0.5, sin(a) * t.rng.randf_range(6.0, 9.0)), t.rng.randf_range(1.0, 2.6))
	t.solid(Vector3(0, 4, 0), Vector3(11.0, 14.0, 10.0))
