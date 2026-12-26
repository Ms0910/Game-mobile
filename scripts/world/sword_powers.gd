class_name SwordPowers
extends RefCounted
## Los poderes del guerrero (GameData.SPELLS, «class»: guerrero): qué hace cada uno y cómo se ve. Los llama Spells.launch cuando la espada
## llega a su sitio. Las piezas que comparten con los demás (anillos, sellos, motas, lo que brota del suelo) están en Spells.

const DUST := Color("a08a68")

static var _stone: ShaderMaterial


static func launch(id: String, by: FighterCombat, tip: Vector3) -> void:
	var how: Dictionary = GameData.SPELLS[id]
	var world := by.body.get_parent()
	var me := by.body.global_position
	var tint: Color = how["color"]
	Spells.sound(world, me, id)
	match id:
		"sismo":
			_slam(world, Terrain.on_ground(me + ahead(by) * float(how["ahead"])), how, by)
		"grito":
			by.voice.say("fuerte")
			by.body.hearten(id)
			_roar(world, me, tip, how)
			for target in by.around(me + Vector3.UP, how["reach"]):
				Ailments.chill(target, how["chill"])
			by.thunder.emit(0.05)
		"roble":
			by.body.shield(by.body.max_health() * float(how["ward"]), how["time"], id)
			Spells._ring(world, me, 1.8, 0.5, tint)
			Spells.seal_flash(world, me, 1.9, tint, 0.9, 8.0)
			CombatFx.burst(world, me + Vector3.UP, tint, 26, 3.0, 2.5, 0.05)
		"embestida":
			by.voice.say("fuerte")
			world.add_child(Rush.new(by, how))
		"torbellino":
			by.voice.say("fuerte")
			by.spin(how["time"])
			world.add_child(Whirl.new(by, how))
		"onda":
			by.voice.say("golpe")
			world.add_child(Crescent.new(by, how, tip))
		"reto":
			by.voice.say("fuerte")
			_roar(world, me, tip, how)
			_summon(by, how)
		"montana":
			by.voice.say("fuerte")
			world.add_child(Upheaval.new(by, how))


## Hacia dónde apunta, en llano; si apunta a sus pies, hacia donde mira.
static func ahead(by: FighterCombat) -> Vector3:
	var to := FighterCombat._flat(by.aim - by.body.global_position)
	var near := by._near()
	if near != null:
		to = FighterCombat._flat(near.global_position - by.body.global_position)
	return to if to != Vector3.ZERO else FighterCombat._flat(by._hero.global_basis.z * -1.0)


## La espada contra el suelo: la roca salta y sacude a los que estén encima.
static func _slam(world: Node, at: Vector3, how: Dictionary, by: FighterCombat) -> void:
	var reach: float = how["reach"]
	by.blast(at + Vector3(0, 0.6, 0), reach, how["mult"], how["force"])
	by.thunder.emit(0.09)
	quake(world, at, reach, how["color"], 0.8, 0.0)


## El suelo que se rompe: piedras que brotan (\`from\`: desde qué parte del radio), polvo y un anillo.
static func quake(world: Node, at: Vector3, reach: float, tint: Color, tall: float, from: float) -> void:
	world.add_child(Spells.Crystals.new(at, reach, stone(), tall, from))
	Spells._ring(world, at, reach / 0.9, 0.42, tint)
	Spells._ring(world, at, reach * 0.75, 0.6, DUST)
	Spells.flash(world, at + Vector3(0, 0.7, 0), tint, 2.4, reach * 2.0, 0.35)
	for i in 6:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 6.0 + randf())
		CombatFx.burst(world, Terrain.on_ground(at + way * reach * randf_range(0.3, 0.8), 0.1), DUST, 10, 3.2, 1.6, 0.05)


## Un rugido: anillos que salen de él y chispas de la punta de la espada, en alto.
static func _roar(world: Node, me: Vector3, tip: Vector3, how: Dictionary) -> void:
	var tint: Color = how["color"]
	var reach: float = how["reach"]
	for i in 3:
		Spells._ring(world, me, reach * (0.5 + 0.28 * i) / 0.9, 0.42 + 0.14 * i, tint)
	Spells.seal_flash(world, me, minf(reach, 4.0), tint, 0.8, 5.0)
	MagicBolt.star(world, tip, 1.5, 0.35, tint)
	MagicBolt.sparks(world, tip, Vector3.UP, 26, 5.5, 60.0, tint)
	Spells.flash(world, tip, tint, 3.0, reach * 1.6, 0.6)


## Arrastra a todos los de alrededor hasta la distancia de la espada, y recupera vida por cada uno.
static func _summon(by: FighterCombat, how: Dictionary) -> void:
	var me := by.body.global_position
	var world := by.body.get_parent()
	var came := 0
	for target in by.around(me + Vector3.UP, how["reach"]):
		by.hurt(target, how["mult"], how["force"], me)
		if target.is_down():
			continue
		came += 1
		var to := me - target.global_position
		to.y = 0.0
		var far := to.length() - float(how["gap"])
		if far > 0.0:
			# Con el freno de los empujones (Rival.PUSH_BRAKE), justo lo que hace falta para llegar.
			target.push(to.normalized() * sqrt(2.0 * Rival.PUSH_BRAKE * far) * target.yielding())
		Ailments.chill(target, how["chill"])
		world.add_child(Spells.Streak.new(target.global_position, me, how["color"]))
	by.thunder.emit(0.05)
	if came > 0 and by.body.has_method("mend"):
		by.body.mend(roundi(by.body.max_health() * float(how["heal"]) * came))


static func stone() -> ShaderMaterial:
	if _stone == null:
		_stone = Forge.material({"base": Color("8d8375"), "second": Color("4b443b"), "pattern": 4, "size": 9.0, "depth": 0.5, "rough": 0.95})
	return _stone


# --- Embestida ------------------------------------------------------------------------------

## Se lanza hacia donde apunta e hiere a cada uno que cruza, una vez.
class Rush extends Node3D:
	var _by: FighterCombat
	var _how: Dictionary
	var _left := 0.0
	var _dust := 0.0
	var _from := Vector3.ZERO
	var _hit: Array[Node3D] = []

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how

	func _ready() -> void:
		var me := _by.body
		var way := FighterCombat._flat(_by.aim - me.global_position)
		if way == Vector3.ZERO:
			way = SwordPowers.ahead(_by)
		_from = me.global_position
		_left = sqrt(2.0 * float(_how["range"]) / Player.PUSH_BRAKE)
		me.charge(way, _how["range"])
		# Atraviesa a los enemigos, pero no las paredes.
		BodyMotion.set_solid(me, false)
		Spells._ring(get_parent(), _from, 1.6, 0.35, _how["color"])

	func _exit_tree() -> void:
		if is_instance_valid(_by):
			BodyMotion.set_solid(_by.body, true)

	func _process(delta: float) -> void:
		if not is_instance_valid(_by) or not _by.body.can_fight():
			queue_free()
			return
		var at := _by.body.global_position
		for target in _by.around(at + Vector3.UP, _how["reach"]):
			if not _hit.has(target):
				_hit.append(target)
				_by.hurt(target, _how["mult"], _how["force"], at)
				_by.thunder.emit(0.05)
				MagicBolt.star(get_parent(), target.center(), 1.2, 0.22, _how["color"])
		_dust -= delta
		if _dust <= 0.0:
			_dust = 0.05
			CombatFx.burst(get_parent(), Terrain.on_ground(at, 0.1), SwordPowers.DUST, 6, 2.0, 1.4, 0.04)
		_left -= delta
		if _left <= 0.0:
			get_parent().add_child(Spells.Streak.new(_from, at, _how["color"]))
			queue_free()


# --- Torbellino -----------------------------------------------------------------------------

## Mientras gira (FighterCombat.spin), hiere cada poco a los de alrededor y levanta el polvo.
class Whirl extends Node3D:
	var _by: FighterCombat
	var _how: Dictionary
	var _tick := 0.12
	var _wind: CPUParticles3D
	var _sound := 0

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how

	func _ready() -> void:
		var reach: float = _how["reach"]
		_wind = Spells.motes(_how["color"], 70, 0.55, Vector3.ONE, 0.12, 1.2)
		_wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_wind.emission_ring_axis = Vector3.UP
		_wind.emission_ring_radius = reach * 0.75
		_wind.emission_ring_inner_radius = reach * 0.45
		_wind.emission_ring_height = 1.2
		_wind.tangential_accel_min = 14.0
		_wind.tangential_accel_max = 20.0
		_wind.position.y = 0.8
		add_child(_wind)

	func _process(delta: float) -> void:
		if not is_instance_valid(_by) or not _by.is_spinning():
			_wind.emitting = false
			set_process(false)
			CombatFx._forget(self, 0.8)
			return
		global_position = _by.body.global_position
		_tick -= delta
		if _tick > 0.0:
			return
		_tick += float(_how["tick"])
		_sound += 1
		SwordSound.swing(get_parent(), global_position + Vector3(0, 1.1, 0), _sound % 3 == 0)
		_by.blast(global_position + Vector3.UP, _how["reach"], _how["mult"], _how["force"])
		Spells._ring(get_parent(), global_position, float(_how["reach"]) / 0.9, 0.3, _how["color"])
		CombatFx.burst(get_parent(), Terrain.on_ground(global_position, 0.1), SwordPowers.DUST, 8, 3.0, 1.0, 0.04)


# --- Media luna -----------------------------------------------------------------------------

## El tajo que sigue solo: una media luna que avanza de pie sobre el suelo y atraviesa a los que encuentra.
class Crescent extends Node3D:
	const POINTS := 15
	var _by: FighterCombat
	var _how: Dictionary
	var _way := Vector3.FORWARD
	var _left := 0.0
	var _start := Vector3.ZERO
	var _behind := Vector3.INF
	var _hit: Array[Node3D] = []
	var _strips := MagicBolt.Strips.new()
	var _light := OmniLight3D.new()
	var _fade := 1.0

	func _init(by: FighterCombat, how: Dictionary, _tip: Vector3) -> void:
		_by = by
		_how = how
		_start = by.body.global_position + Vector3(0, 1.1, 0)
		_way = FighterCombat._flat(by.aim - by.body.global_position)
		if _way == Vector3.ZERO:
			_way = SwordPowers.ahead(by)
		_left = how["range"]
		_behind = by.behind(_start)

	func _ready() -> void:
		global_position = _start + _way * 0.6
		add_child(_strips)
		_light.light_color = _how["color"]
		_light.light_energy = 1.8
		_light.omni_range = 5.0
		add_child(_light)

	func _process(delta: float) -> void:
		if not is_instance_valid(_by):
			queue_free()
			return
		if _left > 0.0:
			_fly(delta)
		else:
			_fade -= delta * 4.0
			if _fade <= 0.0:
				queue_free()
				return
		_draw_blade()

	func _fly(delta: float) -> void:
		var from := global_position
		var step := minf(float(_how["speed"]) * delta, _left)
		# Los enemigos no la paran; los obstáculos, sí. Va a ras de suelo, siguiendo las cuestas.
		var hit := LineOfFire.first(self, from, _way, step, &"", 0.0, 0.0, -2.0, _behind)
		_behind = Vector3.INF
		_left -= step
		if hit.what == LineOfFire.WALL:
			_left = 0.0
			MagicBolt.sparks(get_parent(), hit.at, -_way, 20, 5.0, 60.0, _how["color"])
		var next := from + _way * hit.far
		global_position = Vector3(next.x, lerpf(next.y, Terrain.height(next.x, next.z) + 1.1, minf(delta * 14.0, 1.0)), next.z)
		var side := _way.cross(Vector3.UP) * float(_how["reach"])
		for target: Node3D in get_tree().get_nodes_in_group(_by.foes):
			if target.is_down() or _hit.has(target):
				continue
			var gone := Geometry3D.get_closest_point_to_segment(target.global_position + Vector3.UP, from, global_position)
			var near: Array = target.nearest(gone - side, gone + side)
			if near[1] <= FighterCombat.RADIUS + 0.35:
				_hit.append(target)
				_by.hurt(target, _how["mult"], _how["force"], global_position - _way * 2.0)
				MagicBolt.star(get_parent(), target.center(), 1.1, 0.22, _how["color"])

	func _draw_blade() -> void:
		var side := _way.cross(Vector3.UP) * float(_how["reach"])
		_strips.begin(7)
		for layer: Array in [[1.0, 0.46, _how["color"], 0.0], [0.86, 0.20, Color.WHITE, 0.05], [1.12, 0.22, (_how["color"] as Color).darkened(0.25), -0.4]]:
			var points := PackedVector3Array()
			for i in POINTS:
				var t := lerpf(-1.0, 1.0, i / (POINTS - 1.0))
				# Curva, con las puntas echadas hacia atrás, y algo ladeada.
				points.append(global_position + side * t * float(layer[0]) - _way * (t * t * 1.05 - float(layer[3])) + Vector3(0, t * 0.22, 0))
			_strips.ink = layer[2]
			_strips.strip(points, layer[1], 0.95, false, 1.0)
		_strips.finish()
		_strips.set_look(1000.0, clampf(_fade, 0.0, 1.0))
		_strips.set_ends(Vector3.ZERO, Vector3.ZERO, 1.0)
		_light.light_energy = 1.8 * _fade


# --- Ira de la montaña ------------------------------------------------------------------------

## Tres anillos de piedra, uno detrás de otro y cada vez más lejos. Cada uno hiere solo a los que pilla en su corona.
class Upheaval extends Node3D:
	var _by: FighterCombat
	var _how: Dictionary
	var _at := Vector3.ZERO
	var _time := 0.0
	var _sent := 0

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how
		_at = by.body.global_position

	func _ready() -> void:
		Spells.seal_flash(get_parent(), _at, _how["reach"], _how["color"], 1.8, 6.0)

	func _process(delta: float) -> void:
		_time += delta
		var waves: int = _how["waves"]
		if _sent < waves and _time >= float(_how["time"]) * _sent / waves:
			_sent += 1
			_wave(float(_how["reach"]) * _sent / waves, float(_how["reach"]) * (_sent - 1) / waves)
		elif _sent >= waves:
			queue_free()

	func _wave(reach: float, from: float) -> void:
		if not is_instance_valid(_by):
			return
		for target in _by.around(_at + Vector3(0, 0.6, 0), reach):
			if FighterCombat._flat_length(target.global_position - _at) >= from - FighterCombat.RADIUS:
				_by.hurt(target, _how["mult"], _how["force"], _at)
		_by.thunder.emit(0.10 + 0.03 * _sent)
		if _sent > 1:
			Spells.sound(get_parent(), _at, "sismo", 1.0)
		SwordPowers.quake(get_parent(), _at, reach, _how["color"], 0.9 + 0.35 * _sent, 0.75 if _sent > 1 else 0.0)
