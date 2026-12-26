class_name BowPowers
extends RefCounted
## Los poderes del arquero (GameData.SPELLS, «class»: arquero): qué hace cada uno y cómo se ve. Los llama Spells.launch al soltar la cuerda
## (o al momento, los que no llevan gesto). Las piezas que comparten con los demás están en Spells.

## Lo que mide una flecha de estas, respecto a las normales.
const BIG := 1.5


static func launch(id: String, by: FighterCombat, tip: Vector3) -> void:
	var how: Dictionary = GameData.SPELLS[id]
	var world := by.body.get_parent()
	var me := by.body.global_position
	var tint: Color = how["color"]
	Spells.sound(world, me, id)
	if how["move"] != "":
		BowSound.loose(world, tip, 1.0)
		MagicBolt.star(world, tip, 0.9, 0.22, tint)
		MagicBolt.sparks(world, tip, by.aim - tip, 12, 5.0, 40.0, tint)
	match id:
		"perforante", "helada", "veneno", "ascua":
			world.add_child(Flight.new(by, id, tip, aim_from(by, tip)))
		"abanico":
			var count: int = how["arrows"]
			for i in count:
				var turn := deg_to_rad(lerpf(-0.5, 0.5, i / (count - 1.0)) * float(how["spread"]))
				world.add_child(Flight.new(by, id, tip, aim_from(by, tip).rotated(Vector3.UP, turn)))
		"corzo":
			CombatFx.burst(world, me + Vector3(0, 0.1, 0), SwordPowers.DUST, 14, 2.4)
			world.add_child(Spells.Roots.new(by, how))
		"halcon":
			by.body.hearten(id)
			_open_eyes(by, how)
		"zarzal":
			world.add_child(Seed.new(by, how, tip))
		"lluvia":
			for i in 3:
				world.add_child(Skyward.new(tip + Vector3(0.12 * (i - 1), 0, 0), (by.spot - tip).normalized() * 6.0 + Vector3.UP * 26.0, tint))
			world.add_child(Rain.new(by, how))


static func aim_from(by: FighterCombat, tip: Vector3) -> Vector3:
	var way := by.aim - tip
	return way.normalized() if way.length() > 0.05 else FighterCombat._flat(by._hero.global_basis.z * -1.0)


## Una flecha que brilla, con la punta hacia -Z y el origen en ella.
static func shaft(tint: Color, size := BIG) -> Node3D:
	var root := Node3D.new()
	var model := Bow.arrow()
	model.scale = Vector3.ONE * size
	model.position.z = Bow.ARROW * size
	root.add_child(model)
	var halo := MagicBolt.star_node()
	halo.scale = Vector3.ONE * 0.55 * size / BIG
	(halo.material_override as ShaderMaterial).set_shader_parameter("tint", tint)
	(halo.material_override as ShaderMaterial).set_shader_parameter("strength", 0.8)
	root.add_child(halo)
	return root


static func point(node: Node3D, way: Vector3) -> void:
	if way.length() > 0.001:
		node.global_basis = Basis.looking_at(way, Vector3.UP if absf(way.normalized().y) < 0.99 else Vector3.RIGHT)


## Un destello en los ojos y un anillo que se cierra.
static func _open_eyes(by: FighterCombat, how: Dictionary) -> void:
	var world := by.body.get_parent()
	var face: Vector3 = by.body.face_position() if by.body.has_method("face_position") else by.body.center()
	MagicBolt.star(world, face, 1.3, 0.45, how["color"])
	MagicBolt.sparks(world, face, Vector3.UP, 18, 2.6, 180.0, how["color"])
	Spells._ring(world, by.body.global_position, 1.6, 0.5, how["color"])
	Spells.seal_flash(world, by.body.global_position, 1.5, how["color"], 0.9, 3.0)


# --- Las que vuelan rectas ----------------------------------------------------------------------

## Perforante, veneno y abanico atraviesan o se clavan; escarcha y brasa estallan donde dan.
class Flight extends Node3D:
	var _by: FighterCombat
	var _id := ""
	var _how: Dictionary
	var _way := Vector3.FORWARD
	var _start := Vector3.ZERO
	var _behind := Vector3.INF
	var _left := 0.0
	var _hit: Array[Node3D] = []
	var _tail: CPUParticles3D
	var _model: Node3D

	func _init(by: FighterCombat, id: String, tip: Vector3, way: Vector3) -> void:
		_by = by
		_id = id
		_how = GameData.SPELLS[id]
		_way = way
		_start = tip
		_behind = by.behind(tip)
		_left = _how["range"]

	func _ready() -> void:
		global_position = _start
		var tint: Color = _how["color"]
		_model = BowPowers.shaft(tint, 1.2 if _id == "abanico" else BowPowers.BIG)
		add_child(_model)
		BowPowers.point(_model, _way)
		_tail = Spells.motes(tint, 18 if _id == "abanico" else 46, 0.35, Vector3.ONE * 0.05, 0.15, 0.1)
		add_child(_tail)
		if _id != "abanico":
			var light := OmniLight3D.new()
			light.light_color = tint
			light.light_energy = 1.5
			light.omni_range = 4.5
			_model.add_child(light)

	func _process(delta: float) -> void:
		if _left <= 0.0:
			return
		if not is_instance_valid(_by):
			queue_free()
			return
		var from := global_position
		var step := minf(float(_how["speed"]) * delta, _left)
		var wide := FighterCombat.RADIUS + 0.12
		var pierces := _id == "perforante"
		var hit := LineOfFire.first(self, from, _way, step, &"" if pierces else _by.foes, wide, 0.0, 0.03, _behind)
		_behind = Vector3.INF
		global_position = hit.at
		_left -= hit.far
		if pierces:
			_pierce(from, hit.at)
		elif hit.what == LineOfFire.TARGET and _id in ["abanico", "veneno"]:
			_strike(hit.target)
		if hit.what != LineOfFire.NOTHING or _left <= 0.0:
			_end(hit)

	func _pierce(from: Vector3, to: Vector3) -> void:
		for target: Node3D in get_tree().get_nodes_in_group(_by.foes):
			if not target.is_down() and not _hit.has(target) and target.nearest(from, to)[1] <= FighterCombat.RADIUS + 0.2:
				_hit.append(target)
				_strike(target)
				Spells._ring(get_parent(), target.global_position, 1.0, 0.3, _how["color"])

	func _strike(target: Node3D) -> void:
		if _by.hurt(target, _how["mult"], _how["force"], global_position - _way * 2.0):
			BowSound.hit(get_parent(), target.center(), target.stuff)
			# Si la para con el arma, no le entra.
			if _how.has("poison") and not FighterCombat._shielded(target):
				Ailments.poison(target, _by, _how["poison"])
		MagicBolt.star(get_parent(), target.center(), 0.9, 0.2, _how["color"])

	func _end(hit: LineOfFire.Hit) -> void:
		_left = 0.0
		var world := get_parent()
		match _id:
			"ascua":
				Spells.fire_burst(world, global_position, _by, _how)
			"helada":
				_freeze(world)
			_:
				if _id == "veneno":
					_splash(world)
				if hit.what in [LineOfFire.WALL, LineOfFire.GROUND]:
					BowSound.hit(world, global_position, "suelo")
					MagicBolt.sparks(world, global_position, hit.normal, 10, 3.5, 60.0, _how["color"])
		_model.queue_free()
		_tail.emitting = false
		CombatFx._forget(self, 0.6)

	## La nubecilla de esporas del veneno.
	func _splash(world: Node) -> void:
		var tint: Color = _how["color"]
		Spells.puff(world, global_position, 0.55, 0.4, tint.darkened(0.35), tint.lightened(0.3))
		MagicBolt.sparks(world, global_position, Vector3.UP, 12, 2.6, 90.0, tint)
		var cloud := Spells.motes(tint, 22, 1.0, Vector3.ONE * 0.25, 0.16, 0.5, true)
		world.add_child(cloud)
		cloud.global_position = global_position
		cloud.emitting = true
		CombatFx._forget(cloud, 2.2)

	func _freeze(world: Node) -> void:
		var reach: float = _how["reach"]
		var tint: Color = _how["color"]
		for target in _by.blast(global_position, reach, _how["mult"], _how["force"]):
			Ailments.chill(target, _how["chill"])
		var at := Terrain.on_ground(global_position)
		world.add_child(Spells.Crystals.new(at, reach))
		Spells._ring(world, at, reach / 0.9, 0.45, tint)
		Spells.puff(world, global_position, reach * 0.4, 0.4, tint.darkened(0.2), Color.WHITE)
		MagicBolt.star(world, global_position, reach * 0.7, 0.25, tint)
		MagicBolt.sparks(world, global_position, Vector3.UP, 26, 6.0, 90.0, tint)
		Spells.flash(world, global_position, tint, 3.0, reach * 3.0, 0.5)
		Spells.sound(world, global_position, "escarcha", -3.0)
		_by.thunder.emit(0.04)


# --- Las que caen --------------------------------------------------------------------------------

## La flecha con semilla: cae en el sitio y crece el zarzal (las mismas raíces que el Abrazo del micelio, sin devolver vida).
class Seed extends Node3D:
	const FLY := 0.45
	var _by: FighterCombat
	var _how: Dictionary
	var _from := Vector3.ZERO
	var _to := Vector3.ZERO
	var _time := 0.0
	var _model: Node3D

	func _init(by: FighterCombat, how: Dictionary, tip: Vector3) -> void:
		_by = by
		_how = how
		_from = tip
		_to = Terrain.on_ground(by.spot)

	func _ready() -> void:
		global_position = _from
		_model = BowPowers.shaft(_how["color"])
		add_child(_model)
		_model.add_child(Spells.motes(_how["color"], 30, 0.35, Vector3.ONE * 0.05, 0.14, 0.1))

	func _process(delta: float) -> void:
		_time += delta
		var k := minf(_time / FLY, 1.0)
		var was := global_position
		global_position = _from.lerp(_to, k) + Vector3(0, sin(k * PI) * _from.distance_to(_to) * 0.22, 0)
		BowPowers.point(_model, global_position - was)
		if k < 1.0:
			return
		if is_instance_valid(_by):
			# El sitio de este poder, aunque ya esté preparando otro.
			var spot := _by.spot
			_by.spot = _to
			get_parent().add_child(Spells.Roots.new(_by, _how))
			_by.spot = spot
			BowSound.hit(get_parent(), _to, "suelo")
		queue_free()


## Las que suben al cielo antes de la lluvia: solo se ven.
class Skyward extends Node3D:
	var _speed := Vector3.UP
	var _tint := Color.WHITE
	var _start := Vector3.ZERO
	var _left := 0.7

	func _init(from: Vector3, speed: Vector3, tint: Color) -> void:
		_start = from
		_speed = speed
		_tint = tint

	func _ready() -> void:
		global_position = _start
		add_child(BowPowers.shaft(_tint))
		add_child(Spells.motes(_tint, 24, 0.3, Vector3.ONE * 0.04, 0.12, 0.0))
		BowPowers.point(self, _speed)

	func _process(delta: float) -> void:
		global_position += _speed * delta
		_left -= delta
		if _left <= 0.0:
			queue_free()


## La lluvia: flechas que caen por toda la zona; la mitad van a por alguien.
class Rain extends Node3D:
	const FROM := Vector3(-2.5, 14.0, -2.5)
	const FALL := 0.36
	## Lo que tarda en empezar (s): lo que tardan en subir.
	const WAIT := 0.55
	const STAY := 1.6
	var _by: FighterCombat
	var _how: Dictionary
	var _at := Vector3.ZERO
	var _time := 0.0
	var _sent := 0
	var _seal: Spells.Seal
	## [flecha, hasta, cuándo salió]
	var _falling: Array[Array] = []

	func _init(by: FighterCombat, how: Dictionary) -> void:
		_by = by
		_how = how
		_at = Terrain.on_ground(by.spot)

	func _ready() -> void:
		global_position = _at
		_seal = Spells.Seal.new(_how["color"], _how["reach"], 3.0)
		add_child(_seal)
		_seal.settle(_at)
		_seal.open(0.4)

	func _process(delta: float) -> void:
		if not is_instance_valid(_by):
			queue_free()
			return
		_time += delta
		var count: int = _how["arrows"]
		while _sent < count and _time >= WAIT + float(_how["time"]) * _sent / count:
			_send()
		for i in range(_falling.size() - 1, -1, -1):
			var one := _falling[i]
			var k := (_time - float(one[2])) / FALL
			(one[0] as Node3D).global_position = (one[1] as Vector3) + FROM * maxf(1.0 - k, 0.0)
			if k >= 1.0:
				_falling.remove_at(i)
				_land(one[0], one[1])
		if _sent >= count and _falling.is_empty() and is_processing():
			set_process(false)
			_seal.close(0.6)
			CombatFx._forget(self, STAY + 0.6)

	func _send() -> void:
		_sent += 1
		var turn := _sent * 2.399 + randf() * 0.5
		var to := _at + Vector3(cos(turn), 0, sin(turn)) * float(_how["reach"]) * sqrt(randf_range(0.02, 0.95))
		var inside := _by.around(_at + Vector3(0, 0.6, 0), _how["reach"])
		if _sent % 2 == 0 and not inside.is_empty():
			to = inside.pick_random().global_position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
		to = Terrain.on_ground(to, 0.05)
		var arrow := BowPowers.shaft(_how["color"], 1.35)
		add_child(arrow)
		arrow.global_position = to + FROM
		BowPowers.point(arrow, -FROM)
		_falling.append([arrow, to, _time])

	func _land(arrow: Node3D, at: Vector3) -> void:
		_by.blast(at + Vector3(0, 0.5, 0), _how["blast"], _how["mult"], _how["force"])
		var world := get_parent()
		CombatFx.burst(world, at + Vector3(0, 0.08, 0), SwordPowers.DUST, 6, 2.2, 1.4, 0.03)
		Spells._ring(world, at, float(_how["blast"]) * 0.8, 0.28, _how["color"])
		if _sent % 2 == 0:
			BowSound.hit(world, at, "suelo")
		# Se queda clavada un rato y se hunde.
		var tween := arrow.create_tween()
		tween.tween_interval(STAY * randf_range(0.4, 0.8))
		tween.tween_property(arrow, "position:y", arrow.position.y - 1.4, 0.5).set_ease(Tween.EASE_IN)
		tween.tween_callback(arrow.queue_free)
