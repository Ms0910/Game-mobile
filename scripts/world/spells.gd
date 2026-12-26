class_name Spells
extends Node3D
## Los poderes (GameData.SPELLS): qué hace cada uno y cómo se ve. Aquí están los del hechicero y las piezas que usan todos; los del
## guerrero, en SwordPowers, y los del arquero, en BowPowers. El gesto y cuándo sale los lleva FighterCombat, que llama
## a launch; la energía y las esperas, Player. Para herir usan blast, hurt y bleed de FighterCombat.
## Uno nuevo: sus números en GameData.SPELLS, un caso en el launch de su clase y, si dura, una clase como las de abajo. Lo que se vea por primera vez
## hay que dibujarlo también en show_all, para que no dé un tirón.

const SEAL := preload("res://assets/shaders/sello.gdshader")
const ORB := preload("res://assets/shaders/orbe.gdshader")
const WARD := preload("res://assets/shaders/egida.gdshader")
const SWIRL := preload("res://assets/shaders/vortice.gdshader")
const SOUNDS := "res://assets/sounds/hechizos/%s.ogg"
## Lo que se afina apuntando a quien va a recibir la cadena (m).
const CHAIN_WIDE := 0.9
## Lo que sube la vida que devuelven las raíces, en verde.
const LEAF := Color("9be36a")

static var _bark: ShaderMaterial
static var _frost: StandardMaterial3D


## Sale de la punta del arma (`tip`).
static func launch(id: String, by: FighterCombat, tip: Vector3) -> void:
	var how: Dictionary = GameData.SPELLS[id]
	match how["class"]:
		"guerrero": SwordPowers.launch(id, by, tip)
		"arquero": BowPowers.launch(id, by, tip)
		_: _launch_magic(id, how, by, tip)


static func _launch_magic(id: String, how: Dictionary, by: FighterCombat, tip: Vector3) -> void:
	var world := by.body.get_parent()
	var tint: Color = how["color"]
	MagicBolt.star(world, tip, 1.0, 0.24, tint)
	MagicBolt.sparks(world, tip, Vector3.UP, 10, 3.0, 70.0, tint)
	match id:
		"brasa":
			sound(world, tip, "brasa")
			world.add_child(Orb.new(by, how, tip))
		"escarcha":
			_frost_nova(by, how)
		"egida":
			sound(world, by.body.global_position, "egida")
			by.body.shield(by.body.max_health() * float(how["ward"]), how["time"], id)
			_ring(world, by.body.global_position, 1.8, 0.5, tint)
			seal_flash(world, by.body.global_position, 1.9, tint, 0.9, 6.0)
		"cadena":
			world.add_child(Chain.new(by, how, tip))
		"raices":
			world.add_child(Roots.new(by, how))
		"vortice":
			world.add_child(Vortex.new(by, how))
		"estrellas":
			world.add_child(StarFall.new(by, how))


static func sound(world: Node, at: Vector3, kind: String, volume := 0.0) -> void:
	if ResourceLoader.exists(SOUNDS % kind):
		Sound.play(world, at, Sound.stream(SOUNDS % kind), volume, 0.05)


# --- Los que hacen lo suyo de una vez ----------------------------------------------------

## El hielo brota en anillos, de dentro afuera, y se hunde al rato.
static func _frost_nova(by: FighterCombat, how: Dictionary) -> void:
	var world := by.body.get_parent()
	var at := by.body.global_position
	var reach: float = how["reach"]
	var tint: Color = how["color"]
	sound(world, at, "escarcha")
	for target in by.blast(at, reach, how["mult"], how["force"]):
		Ailments.chill(target, how["chill"])
	by.thunder.emit(0.05)
	seal_flash(world, at, reach, tint, 1.6, 6.0)
	_ring(world, at, reach / 0.9, 0.5, tint)
	_ring(world, at, reach * 0.7, 0.75, Color.WHITE)
	flash(world, at + Vector3(0, 1.0, 0), tint, 3.0, reach * 1.8, 0.7)
	world.add_child(Crystals.new(at, reach))
	var mist := motes(tint, 50, 1.2, Vector3(reach * 0.65, 0.15, reach * 0.65), 0.5, 0.35, true)
	world.add_child(mist)
	mist.global_position = Terrain.on_ground(at, 0.35)
	mist.emitting = true
	CombatFx._forget(mist, 2.6)


## Rompen la égida, o lo que proteja: estalla.
static func shatter(by: FighterCombat, id := "egida") -> void:
	var how: Dictionary = GameData.SPELLS[id]
	var world := by.body.get_parent()
	var at := by.body.global_position + Vector3(0, 1.0, 0)
	var tint: Color = how["color"]
	sound(world, at, id + "_rota")
	by.blast(at, how["reach"], how["mult"], how["force"])
	by.thunder.emit(0.06)
	MagicBolt.star(world, at, 2.2, 0.35, tint)
	_ring(world, at, float(how["reach"]) / 0.9, 0.45, tint)
	flash(world, at, tint, 3.0, 8.0, 0.4)
	# Los trozos de la esfera.
	CombatFx.burst(world, at, tint, 40, 7.0, 2.0, 0.07)
	MagicBolt.sparks(world, at, Vector3.UP, 30, 7.0, 180.0, tint)


## Paso de luz: el fogonazo de donde estaba, el rastro y la salida.
static func blink(by: FighterCombat, from: Vector3, to: Vector3) -> void:
	var how: Dictionary = GameData.SPELLS["paso"]
	var world := by.body.get_parent()
	var tint: Color = how["color"]
	var up := Vector3(0, 1.0, 0)
	sound(world, to, "paso")
	by.blast(from + up, how["reach"], how["mult"], how["force"])
	MagicBolt.star(world, from + up, 1.7, 0.32, tint)
	_ring(world, from, float(how["reach"]) / 0.9, 0.45, tint)
	flash(world, from + up, tint, 2.4, 6.0, 0.35)
	MagicBolt.star(world, to + up, 1.3, 0.26, tint)
	_ring(world, to, 1.3, 0.4, tint)
	MagicBolt.sparks(world, to + up, Vector3.UP, 18, 3.5, 180.0, tint)
	if from.distance_to(to) > 0.5:
		world.add_child(Streak.new(from, to, tint))


# --- Orbe de brasa -----------------------------------------------------------------------

class Orb extends Node3D:
	const SIZE := 0.24
	var _by: FighterCombat
	var _how: Dictionary
	var _way := Vector3.FORWARD
	var _left := 0.0
	var _start := Vector3.ZERO
	## Solo en el primer tramo (LineOfFire.first).
	var _behind := Vector3.INF
	var _tail: CPUParticles3D

	func _init(by: FighterCombat, how: Dictionary, tip: Vector3) -> void:
		_by = by
		_how = how
		_start = tip
		_behind = by.behind(tip)
		var way := by.aim - tip
		_way = way.normalized() if way.length() > 0.01 else Vector3.FORWARD
		_left = how["range"]

	func _ready() -> void:
		global_position = _start
		add_child(Spells.ball(SIZE, _how["color"].darkened(0.1), Color("fff0b0")))
		var halo := MagicBolt.star_node()
		halo.scale = Vector3.ONE * 0.75
		(halo.material_override as ShaderMaterial).set_shader_parameter("tint", _how["color"])
		(halo.material_override as ShaderMaterial).set_shader_parameter("strength", 0.7)
		add_child(halo)
		_tail = Spells.motes(_how["color"], 46, 0.45, Vector3.ONE * 0.10, 0.26, 0.6)
		add_child(_tail)
		var light := OmniLight3D.new()
		light.light_color = _how["color"]
		light.light_energy = 1.8
		light.omni_range = 5.0
		add_child(light)

	func _process(delta: float) -> void:
		if _left <= 0.0:
			return
		var from := global_position
		var step := minf(float(_how["speed"]) * delta, _left)
		var hit := LineOfFire.first(self, from, _way, step, _by.foes if is_instance_valid(_by) else &"", FighterCombat.RADIUS + SIZE, 0.0, SIZE * 0.6, _behind)
		_behind = Vector3.INF
		global_position = hit.at
		_left -= hit.far
		if hit.what != LineOfFire.NOTHING or _left <= 0.0:
			_burst()

	func _burst() -> void:
		_left = 0.0
		Spells.fire_burst(get_parent(), global_position, _by, _how)
		# El orbe se apaga ya; la cola termina de deshacerse.
		for piece in get_children():
			if piece != _tail:
				piece.queue_free()
		_tail.emitting = false
		CombatFx._forget(self, 0.6)


## Estalla en llamas: hiere a los de alrededor y los deja ardiendo.
static func fire_burst(world: Node, at: Vector3, by: FighterCombat, how: Dictionary) -> void:
	var reach: float = how["reach"]
	var tint: Color = how["color"]
	if is_instance_valid(by):
		for target in by.blast(at, reach, how["mult"], how["force"]):
			Ailments.burn(target, by, how["burn"])
		by.thunder.emit(0.06)
	sound(world, at, "brasa_estalla")
	puff(world, at, reach * 0.62, 0.50, tint.darkened(0.15), Color("fff0b0"))
	puff(world, at + Vector3(0.3, 0.35, -0.2), reach * 0.42, 0.62, Color("e0481c"), Color("ffc060"))
	MagicBolt.star(world, at, reach * 0.9, 0.24, tint)
	MagicBolt.sparks(world, at, Vector3.UP, 34, 7.5, 85.0, tint)
	_ring(world, at, reach / 0.9, 0.45, tint)
	flash(world, at + Vector3(0, 0.4, 0), tint, 4.0, reach * 3.0, 0.55)
	var ash := motes(tint, 34, 1.1, Vector3.ONE * reach * 0.35, 0.10, 2.4, true)
	world.add_child(ash)
	ash.global_position = at
	ash.emitting = true
	CombatFx._forget(ash, 2.4)


# --- Lo que brota del suelo: los cristales de la escarcha y las rocas del guerrero -----------

class Crystals extends Node3D:
	const STAY := 2.6
	var _at := Vector3.ZERO
	var _reach := 5.0
	## De qué son, cuánto de grandes, y desde qué parte del radio hay (0, por todo el círculo; cerca de 1, solo un anillo).
	var _stuff: Material
	var _tall := 1.0
	var _from := 0.0

	func _init(at: Vector3, reach: float, stuff: Material = Spells.frost(), tall := 1.0, from := 0.0) -> void:
		_at = at
		_reach = reach
		_stuff = stuff
		_tall = tall
		_from = from

	func _ready() -> void:
		global_position = _at
		for ring in 4:
			var far := _reach * (0.30 + 0.22 * ring)
			if far < _reach * _from:
				continue
			var count := 6 + ring * 4
			for i in count:
				var turn := TAU * (i + randf() * 0.7) / count + ring
				var way := Vector3(cos(turn), 0, sin(turn))
				var spot := Terrain.on_ground(_at + way * far * randf_range(0.9, 1.06), -0.08)
				# Los del borde, más altos y echados hacia fuera.
				_grow(spot, way, randf_range(0.55, 0.95) * (0.75 + 0.22 * ring) * _tall, 0.05 + ring * 0.055 + randf() * 0.03)
		CombatFx._forget(self, STAY + 1.0)

	func _grow(spot: Vector3, way: Vector3, tall: float, wait: float) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = tall * 0.17
		mesh.height = tall
		mesh.radial_segments = 5
		mesh.rings = 1
		var node := Props.mesh_node(mesh, _stuff, Vector3.ZERO, false)
		add_child(node)
		node.basis = Basis(way.cross(Vector3.UP).normalized(), -randf_range(0.25, 0.65)) * Basis(Vector3.UP, randf() * TAU)
		var stand := spot + node.basis.y * tall * 0.42
		var under := spot - node.basis.y * tall * 0.55
		node.global_position = under
		var tween := node.create_tween()
		tween.tween_interval(wait)
		tween.tween_property(node, "global_position", stand, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(STAY - wait - randf() * 0.5)
		tween.tween_property(node, "global_position", under, 0.6).set_ease(Tween.EASE_IN)


# --- Lo que protege: la esfera de la égida, o la corteza ----------------------------------------------------------------

class Ward extends Node3D:
	var _look := ShaderMaterial.new()
	var _open := 0.0
	var _fade := 0.0
	var _up := false
	var _hit := 9.0
	var _light := OmniLight3D.new()

	func _init() -> void:
		name = "Egida"
		var ball := SphereMesh.new()
		ball.radius = 1.12
		ball.height = 2.24
		ball.radial_segments = 40
		ball.rings = 20
		_look.shader = WARD
		add_child(Props.mesh_node(ball, _look, Vector3(0, 0.98, 0), false))
		_light.light_energy = 0.7
		_light.omni_range = 4.0
		_light.position.y = 1.6
		add_child(_light)
		visible = false

	func raise(tint: Color) -> void:
		_look.set_shader_parameter("tint", tint)
		_light.light_color = tint
		_up = true
		_open = 0.0
		visible = true

	func lower() -> void:
		_up = false

	## Le han dado en `at`.
	func ripple(at: Vector3) -> void:
		_hit = 0.0
		_look.set_shader_parameter("hit_way", at - global_position - Vector3(0, 0.98, 0))

	func _process(delta: float) -> void:
		_fade = move_toward(_fade, 1.0 if _up else 0.0, delta * 6.0)
		if _fade <= 0.0:
			visible = false
			return
		_open = minf(_open + delta * 2.6, 1.0)
		_hit += delta
		var who := get_parent()
		# En los últimos segundos parpadea.
		var last: float = who.ward_time
		var dim := 0.65 + 0.35 * cos(last * 14.0) if last < 1.5 and _up else 1.0
		_look.set_shader_parameter("open", _open)
		_look.set_shader_parameter("fade", _fade * dim)
		_look.set_shader_parameter("hit_time", _hit)
		_look.set_shader_parameter("left", clampf(who.ward / maxf(who.ward_full, 1.0), 0.0, 1.0))


# --- Cadena de centellas -------------------------------------------------------------------

class Chain extends Node3D:
	## Lo que tarda en saltar al siguiente, y lo que se queda encendido cada tramo (s).
	const HOP := 0.09
	const GLOW := 0.36
	const FLICKER := 0.05
	var _by: FighterCombat
	var _how: Dictionary
	var _tip := Vector3.ZERO
	var _hit: Array[Node3D] = []
	## [desde, hasta, cuándo salió]
	var _links: Array[Array] = []
	var _end := Vector3.ZERO
	var _mult := 1.0
	var _jumps := 0
	var _wait := 0.0
	var _time := 0.0
	var _drawn := -1.0
	var _strips := MagicBolt.Strips.new()

	func _init(by: FighterCombat, how: Dictionary, tip: Vector3) -> void:
		_by = by
		_how = how
		_tip = tip
		_mult = how["mult"]
		_jumps = how["jumps"]

	func _ready() -> void:
		add_child(_strips)
		Spells.sound(get_parent(), _tip, "cadena")
		_end = _tip
		# El primero que haya en el camino, con la mano ancha.
		var way := (_by.aim - _tip).normalized()
		var hit := LineOfFire.first(self, _tip, way, _how["range"], _by.foes, FighterCombat.RADIUS + CHAIN_WIDE, 0.0, 0.03, _by.behind(_tip))
		if hit.target:
			_leap(hit.target)
		else:
			# No hay nadie: se pierde hacia donde apuntaba, o da en lo que haya.
			_link(_tip, _tip + way * minf(hit.far, 9.0))
			_jumps = 0

	func _next() -> Node3D:
		var best: Node3D = null
		var closest := INF
		for target in _by.around(_end, _how["reach"]):
			var gap: float = target.center().distance_to(_end)
			if not _hit.has(target) and gap < closest:
				closest = gap
				best = target
		return best

	func _leap(target: Node3D) -> void:
		var to: Vector3 = target.center()
		_link(_end, to)
		_hit.append(target)
		var from := _end
		_end = to
		_jumps -= 1
		_wait = HOP
		_by.hurt(target, _mult, _how["force"], from)
		_mult *= float(_how["fade"])
		var tint: Color = _how["color"]
		MagicBolt.star(get_parent(), to, 1.0, 0.24, tint)
		MagicBolt.sparks(get_parent(), to, Vector3.UP, 14, 4.5, 90.0, tint)

	func _link(from: Vector3, to: Vector3) -> void:
		_links.append([from, to, _time])
		_drawn = -1.0
		Spells.flash(get_parent(), to, _how["color"], 2.0, 5.0, 0.3)

	func _process(delta: float) -> void:
		_time += delta
		_wait -= delta
		if _jumps > 0 and _wait <= 0.0 and is_instance_valid(_by):
			var next := _next()
			if next:
				_leap(next)
			else:
				_jumps = 0
		var last: float = _links[-1][2]
		var left := 1.0 - (_time - last) / GLOW
		if left <= 0.0 and _jumps <= 0:
			queue_free()
			return
		if _drawn < 0.0 or _time - _drawn >= FLICKER:
			_drawn = _time
			_draw_links()
		_strips.set_look(1000.0, clampf(left * 1.6, 0.0, 1.0))
		_strips.set_ends(Vector3.ZERO, Vector3.ZERO, 1.0)

	func _draw_links() -> void:
		_strips.begin(randi())
		for link in _links:
			var left := clampf(1.0 - (_time - float(link[2])) / (GLOW * 1.5), 0.15, 1.0)
			var far: float = (link[0] as Vector3).distance_to(link[1])
			_strips.ink = _how["color"]
			var points := _strips.line(link[0], link[1], 0.15 * left, minf(far * 0.09, 0.5), left, false, 1.0)
			_strips.ink = Color("8c78ff")
			_strips.line(link[0], link[1], 0.08 * left, minf(far * 0.13, 0.7), 0.7 * left, false, 1.0)
			for i in 3:
				var from := points[_strips.dice.randi_range(1, points.size() - 2)]
				_strips.line(from, from + _strips.any() * 0.9, 0.06, 0.12, 0.7 * left, true, 1.0)
		_strips.finish()


# --- Abrazo del micelio ----------------------------------------------------------------------

class Roots extends Node3D:
	var _by: FighterCombat
	var _how: Dictionary
	var _at := Vector3.ZERO
	var _left := 0.0
	var _tick := 0.05
	var _caught: Array[Node3D] = []
	var _seal: Seal
	var _spores: CPUParticles3D
	var _growth: Array[Node3D] = []

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how
		_at = by.spot
		_left = how["time"]

	func _ready() -> void:
		var reach: float = _how["reach"]
		var tint: Color = _how["color"]
		_at = Terrain.on_ground(_at)
		global_position = _at
		Spells.sound(get_parent(), _at, "raices")
		_seal = Seal.new(tint, reach, 5.0)
		add_child(_seal)
		_seal.settle(_at)
		_seal.open(0.35)
		Spells._ring(get_parent(), _at, reach / 0.9, 0.5, tint)
		var light := OmniLight3D.new()
		light.light_color = tint
		light.light_energy = 1.1
		light.omni_range = reach * 1.8
		light.position.y = 1.2
		add_child(light)
		_spores = Spells.motes(tint, 40, 1.8, Vector3(reach * 0.6, 0.1, reach * 0.6), 0.09, 0.5)
		_spores.position.y = 0.2
		add_child(_spores)
		for i in 22:
			var turn := i * 2.399
			var far := reach * sqrt((i + 0.6) / 22.0) * 0.94
			_sprout(_at + Vector3(cos(turn), 0, sin(turn)) * far, turn, randf_range(0.85, 1.45), i % 4 == 0)

	## Una raíz retorcida, o una seta que brilla.
	func _sprout(spot: Vector3, turn: float, tall: float, cap: bool) -> void:
		var node := Node3D.new()
		add_child(node)
		node.global_position = Terrain.on_ground(spot, -0.06)
		if cap:
			var stem := 0.26 * tall
			node.add_child(Props.cylinder(0.025, 0.04, stem, Color("e8f2d0"), Vector3(0, stem * 0.5, 0), 8, 0.25))
			node.add_child(Props.sphere(0.12 * tall, _how["color"], Vector3(0, stem, 0), 0.45, true))
		else:
			var points := []
			var lean := Vector3(cos(turn), 0, sin(turn))
			var side := Vector3(-sin(turn), 0, cos(turn))
			for k in 6:
				var up := k / 5.0
				points.append((-lean * sin(up * 2.6) * 0.45 + side * sin(up * 6.0 + turn) * 0.13 + Vector3(0, sin(up * 1.9) * 0.95, 0)) * tall)
			node.add_child(Forge.node(Forge.horn(points, 0.085 * tall, 7), Spells.bark()))
		node.scale = Vector3(0.5, 0.02, 0.5)
		var tween := node.create_tween()
		tween.tween_interval(randf() * 0.18)
		tween.tween_property(node, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_growth.append(node)

	func _process(delta: float) -> void:
		if _left <= 0.0:
			return
		_left -= delta
		_tick -= delta
		if _tick <= 0.0 and is_instance_valid(_by):
			_tick += float(_how["tick"])
			_squeeze()
		if _left <= 0.0:
			_wither()

	func _squeeze() -> void:
		var drunk := 0.0
		for target in _by.around(_at + Vector3(0, 0.3, 0), _how["reach"]):
			drunk += _by.bleed(target, _how["mult"], _how["color"]) * float(_how["leech"])
			if not target.is_down() and not _caught.has(target):
				_caught.append(target)
				Ailments.root(target, _how["root"])
		if drunk > 0.0 and _by.body.has_method("mend"):
			_by.body.mend(roundi(drunk))

	func _wither() -> void:
		_seal.close(0.5)
		_spores.emitting = false
		for node in _growth:
			var tween := node.create_tween()
			tween.tween_interval(randf() * 0.25)
			tween.tween_property(node, "scale", Vector3(0.6, 0.02, 0.6), 0.45).set_ease(Tween.EASE_IN)
		CombatFx._forget(self, 2.0)


# --- Vórtice umbrío ----------------------------------------------------------------------------

class Vortex extends Node3D:
	const HIGH := 1.5
	var _by: FighterCombat
	var _how: Dictionary
	var _at := Vector3.ZERO
	var _left := 0.0
	var _age := 0.0
	var _tick := 0.3
	var _swirl: Seal
	var _heart: MeshInstance3D
	var _dust: CPUParticles3D
	var _light := OmniLight3D.new()

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how
		_at = by.spot
		_left = how["time"]

	func _ready() -> void:
		var reach: float = _how["reach"]
		var tint: Color = _how["color"]
		_at = Terrain.on_ground(_at)
		global_position = _at
		Spells.sound(get_parent(), _at, "vortice")
		_swirl = Seal.new(tint, reach, 0.0, SWIRL)
		add_child(_swirl)
		_swirl.settle(_at)
		_swirl.open(0.4)
		_heart = Spells.ball(0.55, tint, Color.WHITE)
		(_heart.material_override as ShaderMaterial).set_shader_parameter("hollow", 1.0)
		_heart.position.y = HIGH
		_heart.scale = Vector3.ONE * 0.05
		add_child(_heart)
		# Lo que se traga: motas que caen en espiral hacia el centro.
		_dust = Spells.motes(tint, 90, 0.9, Vector3.ONE, 0.12, 0.0)
		_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_dust.emission_ring_axis = Vector3.UP
		_dust.emission_ring_radius = reach * 0.9
		_dust.emission_ring_inner_radius = reach * 0.5
		_dust.emission_ring_height = 1.6
		_dust.gravity = Vector3.ZERO
		_dust.radial_accel_min = -16.0
		_dust.radial_accel_max = -11.0
		_dust.tangential_accel_min = 7.0
		_dust.tangential_accel_max = 10.0
		_dust.position.y = HIGH * 0.8
		add_child(_dust)
		_light.light_color = tint
		_light.light_energy = 1.6
		_light.omni_range = reach * 1.6
		_light.position.y = HIGH
		add_child(_light)

	func _process(delta: float) -> void:
		if _left <= 0.0 or not is_instance_valid(_by):
			return
		_left -= delta
		_age += delta
		_tick -= delta
		var grown := smoothstep(0.0, 0.4, _age)
		# Al final se encoge, para avisar de que se cierra.
		var held := smoothstep(0.0, 0.22, _left)
		_heart.scale = Vector3.ONE * maxf(grown * held * (1.0 + 0.07 * sin(_age * 21.0)), 0.02)
		var inside := _by.around(_at + Vector3(0, 0.6, 0), _how["reach"])
		for target in inside:
			var way := _at - target.global_position
			way.y = 0.0
			var gap := way.length()
			if gap > 0.7:
				target.push(way / gap * float(_how["pull"]) * minf(gap / 1.6, 1.0) * grown * target.yielding())
		if _tick <= 0.0:
			_tick += float(_how["tick"])
			for target in inside:
				_by.bleed(target, _how["mult"], _how["color"])
		if _left <= 0.0:
			_collapse()

	func _collapse() -> void:
		var reach: float = _how["reach"]
		var tint: Color = _how["color"]
		var at := _at + Vector3(0, 1.0, 0)
		var world := get_parent()
		Spells.sound(world, at, "vortice_cierra")
		_by.blast(at, reach * 0.7, _how["last"], _how["force"])
		_by.thunder.emit(0.1)
		Spells.puff(world, at, 1.9, 0.45, tint.darkened(0.35), tint.lightened(0.6))
		MagicBolt.star(world, at, 3.2, 0.32, tint)
		MagicBolt.sparks(world, at, Vector3.UP, 44, 9.0, 180.0, tint)
		Spells._ring(world, _at, reach / 0.9, 0.5, tint)
		Spells.flash(world, at, tint, 4.0, reach * 2.0, 0.5)
		_heart.visible = false
		_light.visible = false
		_dust.emitting = false
		_swirl.close(0.35)
		CombatFx._forget(self, 1.2)


# --- Lluvia de estrellas -------------------------------------------------------------------------

class StarFall extends Node3D:
	## De dónde vienen, lo que tardan en caer (s) y lo que ocupa cada una (m).
	const FROM := Vector3(-3.5, 15.0, -4.5)
	const FALL := 0.42
	const SIZE := 0.24
	const TINTS: Array[Color] = [Color("ffb4f0"), Color("9fd8ff"), Color("ffe9a0")]
	var _by: FighterCombat
	var _how: Dictionary
	var _at := Vector3.ZERO
	var _time := 0.0
	var _sent := 0
	var _seal: Seal
	## [bola, desde, hasta, cuándo salió, color]
	var _falling: Array[Array] = []
	var _strips := MagicBolt.Strips.new()

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how
		_at = by.spot

	func _ready() -> void:
		_at = Terrain.on_ground(_at)
		global_position = _at
		Spells.sound(get_parent(), _at, "estrellas")
		_seal = Seal.new(_how["color"], _how["reach"], 9.0)
		add_child(_seal)
		_seal.settle(_at)
		_seal.open(0.4)
		add_child(_strips)

	func _process(delta: float) -> void:
		if not is_instance_valid(_by):
			queue_free()
			return
		_time += delta
		var count: int = _how["count"]
		while _sent < count and _time >= 0.25 + float(_how["time"]) * _sent / count:
			_send()
		_strips.begin(_sent)
		for i in range(_falling.size() - 1, -1, -1):
			var one := _falling[i]
			var k := (_time - float(one[3])) / FALL
			if k >= 1.0:
				_falling.remove_at(i)
				(one[0] as Node3D).queue_free()
				_land(one[2], one[4])
				continue
			var now := (one[1] as Vector3).lerp(one[2], k * k)
			(one[0] as Node3D).global_position = now
			_strips.ink = one[4]
			# La cola, ancha en la estrella y en punta arriba.
			var tail: Vector3 = now + ((one[1] as Vector3) - (one[2] as Vector3)).normalized() * minf(5.0 * k + 1.0, now.distance_to(one[1]) + 0.1)
			_strips.strip(PackedVector3Array([now, now.lerp(tail, 0.4), tail]), 0.34, 0.9, true, 1.0)
		_strips.finish()
		_strips.set_look(1000.0, 1.0)
		if _sent >= count and _falling.is_empty() and is_processing():
			set_process(false)
			_seal.close(0.6)
			CombatFx._forget(self, 1.0)

	## Una de cada dos va a por alguien que esté dentro.
	func _send() -> void:
		_sent += 1
		var turn := _sent * 2.399 + randf() * 0.4
		var to := _at + Vector3(cos(turn), 0, sin(turn)) * float(_how["reach"]) * sqrt(randf_range(0.04, 0.85))
		var inside := _by.around(_at + Vector3(0, 0.6, 0), _how["reach"])
		if _sent % 2 == 0 and not inside.is_empty():
			to = inside.pick_random().global_position
		to = Terrain.on_ground(to, 0.15)
		var tint := TINTS[_sent % TINTS.size()]
		var star := Spells.ball(SIZE, tint, Color.WHITE)
		var halo := MagicBolt.star_node()
		halo.scale = Vector3.ONE * 0.9
		(halo.material_override as ShaderMaterial).set_shader_parameter("tint", tint)
		star.add_child(halo)
		add_child(star)
		star.global_position = to + FROM
		_falling.append([star, to + FROM, to, _time, tint])

	func _land(at: Vector3, tint: Color) -> void:
		var reach: float = _how["blast"]
		_by.blast(at + Vector3(0, 0.4, 0), reach, _how["mult"], _how["force"])
		_by.thunder.emit(0.035)
		var world := get_parent()
		Spells.sound(world, at, "estrella_%s" % ["a", "b"].pick_random(), -3.0)
		Spells.puff(world, at, reach * 0.45, 0.34, tint.darkened(0.1), Color.WHITE)
		MagicBolt.star(world, at + Vector3(0, 0.4, 0), reach * 0.85, 0.28, tint)
		MagicBolt.sparks(world, at, Vector3.UP, 20, 6.5, 70.0, tint)
		Spells._ring(world, at, reach / 0.9, 0.42, tint)
		Spells.flash(world, at + Vector3(0, 0.6, 0), tint, 2.2, reach * 2.4, 0.32)


# --- Piezas ------------------------------------------------------------------------------------------

## Un sello pegado al suelo, que sigue sus cuestas. Con otro shader, lo que haga falta pintar en el suelo.
class Seal extends MeshInstance3D:
	const RINGS := 9
	const SIDES := 40
	const ABOVE := 0.07
	var _reach := 1.0
	var _look := ShaderMaterial.new()
	var _set_at := Vector3.INF

	func _init(tint: Color, reach: float, points := 7.0, shader: Shader = SEAL) -> void:
		_reach = reach
		_look.shader = shader
		_look.set_shader_parameter("tint", tint)
		if shader == SEAL:
			_look.set_shader_parameter("points", points)
		material_override = _look
		mesh = ArrayMesh.new()
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true

	func dye(tint: Color) -> void:
		_look.set_shader_parameter("tint", tint)

	func show_part(part: float) -> void:
		_look.set_shader_parameter("fade", part)

	func resize(reach: float) -> void:
		if reach != _reach:
			_reach = reach
			_set_at = Vector3.INF

	func settle(at: Vector3) -> void:
		if at.distance_to(_set_at) < 0.02:
			return
		_set_at = at
		global_transform = Transform3D(Basis.IDENTITY, at)
		var points := PackedVector3Array([Vector3(0, Terrain.height(at.x, at.z) - at.y + ABOVE, 0)])
		var sides := PackedVector2Array([Vector2.ZERO])
		var order := PackedInt32Array()
		for ring in RINGS:
			var far := (ring + 1.0) / RINGS
			for i in SIDES:
				var way := Vector2.from_angle(TAU * i / SIDES) * far
				var spot := way * _reach
				points.append(Vector3(spot.x, Terrain.height(at.x + spot.x, at.z + spot.y) - at.y + ABOVE, spot.y))
				sides.append(way)
				var a := 1 + ring * SIDES + i
				var b := 1 + ring * SIDES + (i + 1) % SIDES
				if ring == 0:
					order.append_array([0, a, b])
				else:
					order.append_array([a - SIDES, a, b, a - SIDES, b, b - SIDES])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_TEX_UV] = sides
		arrays[Mesh.ARRAY_INDEX] = order
		(mesh as ArrayMesh).clear_surfaces()
		(mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	func open(seconds: float) -> void:
		_look.set_shader_parameter("open", 0.05)
		create_tween().tween_property(_look, "shader_parameter/open", 1.0, seconds).from(0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	func close(seconds: float) -> void:
		_look.set_shader_parameter("fade", 1.0)
		create_tween().tween_property(_look, "shader_parameter/fade", 0.0, seconds).from(1.0)


## El rastro del Paso de luz.
class Streak extends Node3D:
	const LIFE := 0.4
	var _strips := MagicBolt.Strips.new()
	var _time := 0.0

	func _init(from: Vector3, to: Vector3, tint: Color) -> void:
		add_child(_strips)
		_strips.begin(randi())
		_strips.ink = tint
		for i in 7:
			var high := Vector3(randf_range(-0.2, 0.2), 0.25 + 0.27 * i, randf_range(-0.2, 0.2))
			var points := PackedVector3Array()
			for k in 9:
				points.append((from + high).lerp(to + high, k / 8.0) + Vector3(0, sin(k * 0.9 + i) * 0.06, 0))
			_strips.strip(points, 0.20 if i % 2 == 0 else 0.10, 0.75, false, 1.0)
		_strips.finish()
		_strips.set_ends(Vector3.ZERO, Vector3.ZERO, 1.0)

	func _process(delta: float) -> void:
		_time += delta
		_strips.set_look(1000.0, clampf(1.0 - _time / LIFE, 0.0, 1.0))
		if _time >= LIFE:
			queue_free()


## Lo que se le ve a quien lleva encima un poder que lo mejora: motas que suben y algo de luz de su color, mientras dure (Player.boons).
class Aura extends Node3D:
	var _id := ""
	var _dust: CPUParticles3D
	var _light := OmniLight3D.new()

	func _init(id: String) -> void:
		_id = id
		name = "Aura_" + id
		var tint: Color = GameData.SPELLS[id]["color"]
		_dust = Spells.motes(tint, 26, 0.9, Vector3(0.34, 0.5, 0.34), 0.10, 2.0)
		_dust.position.y = 0.7
		add_child(_dust)
		_light.light_color = tint
		_light.light_energy = 0.8
		_light.omni_range = 3.5
		_light.position.y = 1.2
		add_child(_light)

	func _process(_delta: float) -> void:
		if get_parent().boons.has(_id):
			return
		_dust.emitting = false
		_light.visible = false
		name = "AuraIda"
		set_process(false)
		CombatFx._forget(self, 1.2)


static func aura(who: Node3D, id: String) -> void:
	if who.get_node_or_null("Aura_" + id) == null:
		who.add_child(Aura.new(id))


## Un sello que aparece y se va.
static func seal_flash(world: Node, at: Vector3, reach: float, tint: Color, seconds: float, points: float) -> void:
	var seal := Seal.new(tint, reach, points)
	world.add_child(seal)
	seal.settle(Terrain.on_ground(at))
	seal.open(0.25)
	var tween := seal.create_tween()
	tween.tween_interval(seconds * 0.5)
	tween.tween_callback(seal.close.bind(seconds * 0.5))
	tween.tween_interval(seconds * 0.5 + 0.05)
	tween.tween_callback(seal.queue_free)


## Un anillo que se abre por el suelo.
static func _ring(world: Node, at: Vector3, radius: float, seconds: float, tint: Color) -> void:
	MagicBolt.wave(world, Terrain.on_ground(at, 0.12), Terrain.normal(at.x, at.z), radius, seconds, 14.0, tint)


static func flash(world: Node, at: Vector3, tint: Color, energy: float, far: float, seconds: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = far
	world.add_child(light)
	light.global_position = at
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, seconds).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


static func ball(size: float, tint: Color, hot: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 32
	mesh.rings = 16
	var look := ShaderMaterial.new()
	look.shader = ORB
	look.set_shader_parameter("tint", tint)
	look.set_shader_parameter("hot", hot)
	look.set_shader_parameter("dice", randf())
	return Props.mesh_node(mesh, look, Vector3.ZERO, false)


## Una llamarada: una bola que crece mientras se deshace.
static func puff(world: Node, at: Vector3, size: float, seconds: float, tint: Color, hot: Color) -> void:
	var node := ball(size, tint, hot)
	world.add_child(node)
	node.global_position = at
	node.scale = Vector3.ONE * 0.25
	var look := node.material_override as ShaderMaterial
	look.set_shader_parameter("boil", 0.34)
	look.set_shader_parameter("burnt", 0.0)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.parallel().tween_property(look, "shader_parameter/burnt", 1.0, seconds).from(0.0).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


## Motas de luz de ese tamaño (m), en una caja de lado 2 × `area`. `rise`: lo que las sube (m/s²). `once`: todas de golpe; se encienden
## con emitting, ya en su sitio.
static func motes(tint: Color, count: int, life: float, area: Vector3, size: float, rise: float, once := false) -> CPUParticles3D:
	var dust := GearLook.motes(tint, count, area, Vector3.ZERO, rise)
	dust.lifetime = life
	dust.local_coords = false
	(dust.mesh as QuadMesh).size = Vector2.ONE * size
	dust.initial_velocity_max = 0.5
	if once:
		dust.emitting = false
		dust.one_shot = true
		dust.explosiveness = 0.9
		dust.initial_velocity_max = 1.6
		dust.spread = 180.0
	return dust


static func bark() -> ShaderMaterial:
	if _bark == null:
		_bark = Forge.material({"base": Color("6f5a3c"), "second": Color("34401f"), "pattern": 4, "size": 26.0, "depth": 0.5, "rough": 0.9,
			"glow": Color("7fe04a"), "glow_power": 0.35})
	return _bark


static func frost() -> StandardMaterial3D:
	if _frost == null:
		_frost = StandardMaterial3D.new()
		_frost.albedo_color = Color("5aa9d8")
		_frost.roughness = 0.08
		_frost.metallic_specular = 0.7
		_frost.emission_enabled = true
		_frost.emission = Color("1c6cb0")
		_frost.emission_energy_multiplier = 0.35
	return _frost


## Todo lo de arriba, una vez, para que la primera de verdad no dé un tirón (WarmUp).
static func show_all(by: Node3D, at: Vector3) -> void:
	for shader: Shader in [SEAL, SWIRL]:
		var seal := Seal.new(Color.WHITE, 1.0, 7.0, shader)
		by.add_child(seal)
		seal.settle(Terrain.on_ground(at))
		seal.global_position = at
		CombatFx._forget(seal, 0.2)
	puff(by, at, 0.4, 0.2, Color.WHITE, Color.WHITE)
	var ward := MeshInstance3D.new()
	ward.mesh = SphereMesh.new()
	ward.material_override = ShaderMaterial.new()
	(ward.material_override as ShaderMaterial).shader = WARD
	by.add_child(ward)
	ward.global_position = at
	CombatFx._forget(ward, 0.2)
	for look: Material in [frost(), bark(), Ailments.ice(), SwordPowers.stone()]:
		var piece := Props.mesh_node(SphereMesh.new(), look, Vector3.ZERO, false)
		by.add_child(piece)
		piece.global_position = at
		CombatFx._forget(piece, 0.2)
	var dust := motes(Color.WHITE, 8, 0.2, Vector3.ONE * 0.2, 0.1, 0.0)
	by.add_child(dust)
	dust.global_position = at
	CombatFx._forget(dust, 0.2)
	var shaft := BowPowers.shaft(Color.WHITE)
	by.add_child(shaft)
	shaft.global_position = at
	CombatFx._forget(shaft, 0.2)
