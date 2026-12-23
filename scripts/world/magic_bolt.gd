class_name MagicBolt
extends Node3D
## El rayo de la varita, el poder básico de cualquier hechicero. Sale del cristal y llega casi al instante a lo primero que
## haya hacia donde se apunta: un blanco (del grupo `foes`), el suelo o su alcance. Lo crea FighterCombat, que es quien quita
## vida (señal struck); aquí se decide a qué da y cómo se ve:
## - El rayo: un relámpago, a quiebros grandes y pequeños, con ramas que se abren hacia delante y otros cauces que se separan
##   y vuelven. Cae a golpes: cada STROKE da un fogonazo con otra forma. Sigue pegado al cristal mientras la mano acaba el gesto.
## - Al salir, un destello y anillos. Al dar, otro, chispas y descargas que recorren el cuerpo un momento.
## - Cargado del todo (`reach`), cambia de tono, es más grueso y estalla: descargas por el suelo hasta donde alcanza.
## - Cada rango (RANKS) tiene su color y su forma: del relámpago sencillo del primero al del último, con el que se abre el cielo.

## Ha dado: a ese blanco, o al suelo (null), en ese punto.
signal struck(target: Node3D, at: Vector3)

## Lo que corre la punta del rayo (m/s): se ve salir, pero no se puede esquivar.
const SPEED := 150.0
## Segundos que dura encendido desde que llega, de un toque a cargado, lo que suma cada rango y lo que tarda en apagarse.
const HOLD := Vector2(0.10, 0.20)
const HOLD_RANK := 0.03
const FADE := 0.20
## Lo que dura cada golpe (s), y lo que queda de luz al final.
const STROKE := 0.07
const DIM := 0.40
## Cada cuánto cambian las descargas del cristal mientras se carga (s).
const FLICKER := 0.045
## Medio ancho de la cinta con su halo (m), de un toque a cargado.
const WIDTH := Vector2(0.12, 0.19)
## Lo que se quiebra a los lados por cada metro de largo, y como mucho (m).
const JAG := 0.085
const JAG_MOST := 0.60
## Lo cerca que tiene que pasar del cuerpo para darle, además del radio de este (m), de un toque a cargado.
const REACH_WIDE := Vector2(0.10, 0.24)
## Desde qué altura caen los relámpagos del cielo (m).
const SKY := 13.0

## Cómo se ve cada rango (GameData.BOLT_RANKS). «color»; «full», cargado del todo; «second», el de los cauces y ramas que lo
## acompañan. «size»: grosor, destellos y chispas. «channels» y «branches»: cuántos cauces y ramas, de un toque (cargado lleva
## la mitad más). «rings»: anillos al salir. «ground»: descargas por el suelo aunque sea un toque. «sky»: relámpagos que caen
## del cielo donde da, de un toque y cargado.
const RANKS: Array[Dictionary] = [
	{"color": Color("4ff0d2"), "full": Color("56b0ff"), "second": Color("4ff0d2"),
		"size": 0.75, "channels": 0, "branches": 2, "rings": 0, "ground": false, "sky": Vector2i(0, 0)},
	{"color": Color("3f9cff"), "full": Color("8c78ff"), "second": Color("4ff0d2"),
		"size": 1.0, "channels": 1, "branches": 4, "rings": 1, "ground": false, "sky": Vector2i(0, 0)},
	{"color": Color("c26bff"), "full": Color("ff62d8"), "second": Color("4f8cff"),
		"size": 1.25, "channels": 2, "branches": 5, "rings": 1, "ground": true, "sky": Vector2i(0, 1)},
	{"color": Color("ff3d63"), "full": Color("ff8a3c"), "second": Color("c26bff"),
		"size": 1.6, "channels": 2, "branches": 7, "rings": 2, "ground": true, "sky": Vector2i(1, 3)},
	{"color": Color("ffd046"), "full": Color("fff2b8"), "second": Color("c26bff"),
		"size": 2.1, "channels": 4, "branches": 9, "rings": 4, "ground": true, "sky": Vector2i(2, 6)},
]

const RAY := preload("res://assets/shaders/rayo.gdshader")
const STAR := preload("res://assets/shaders/destello.gdshader")
const WAVE := preload("res://assets/shaders/onda.gdshader")

var power := 0.0
var reach := 0.0
var rank := 1
var tint := CombatFx.MAGIC

var _look: Dictionary = RANKS[0]
var _wand: Node3D
var _tip := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _length := 0.0
## Hacia dónde salió.
var _way := Vector3.FORWARD
var _target: Node3D
## Dónde ha dado, desde el blanco, para seguirlo si se mueve.
var _wound := Vector3.ZERO
var _ground := false
var _time := 0.0
## Cuándo llegó; menos de 0, aún no.
var _hit_time := -1.0
var _strips := Strips.new()
var _start_light: OmniLight3D
var _end_light: OmniLight3D
var _seed := 0
## El golpe que está dibujado (-1, aún no ha llegado; -2, nada) y dónde tenía las puntas.
var _drawn := -2
var _drawn_from := Vector3.ZERO
var _drawn_to := Vector3.ZERO


## El color de un rango, sin cargar o cargado del todo.
static func color_of(level: int, full: bool) -> Color:
	return look_of(level)["full" if full else "color"]


static func look_of(level: int) -> Dictionary:
	return RANKS[clampi(level, 1, RANKS.size()) - 1]


## Lanza un rayo desde la punta de la varita (`tip`, en ella) hacia `aim`. `charged`, de 0 a 1, lo cargado que va; `blast`,
## hasta dónde estalla (m; 0, no estalla); `level`, su rango (desde 1).
static func cast(world: Node, wand: Node3D, tip: Vector3, aim: Vector3, far: float, foes: StringName, charged := 0.0, blast := 0.0, level := 1) -> MagicBolt:
	var bolt := MagicBolt.new()
	bolt.power = charged
	bolt.reach = blast
	bolt.rank = level
	bolt._look = look_of(level)
	bolt.tint = color_of(level, blast > 0.0)
	bolt._wand = wand
	bolt._tip = tip
	bolt._from = wand.global_transform * tip
	world.add_child(bolt)
	# Apuntando a la misma punta de la varita no hay dirección: sale hacia donde mira.
	var way := aim - bolt._from
	bolt._way = way.normalized() if way.length() > 0.001 else -wand.global_basis.z.normalized()
	bolt._find(bolt._way, far, foes)
	bolt._leave()
	return bolt


## Busca lo primero que hay en el camino.
func _find(way: Vector3, far: float, foes: StringName) -> void:
	_length = far
	if way.y < 0.0:
		var floor_at := maxf((0.03 - _from.y) / way.y, 0.0)
		if floor_at < _length:
			_length = floor_at
			_ground = true
	var end := _from + way * _length
	for target: Node3D in get_tree().get_nodes_in_group(foes):
		if target.is_down():
			continue
		var near: Array = target.nearest(_from, end)
		var off: float = near[1]
		if off > FighterCombat.RADIUS * 0.75 + lerpf(REACH_WIDE.x, REACH_WIDE.y, power):
			continue
		# Da en la superficie del cuerpo, no en su eje.
		var body := FighterCombat.RADIUS * 0.8
		var at := maxf((near[2] - _from).dot(way) - sqrt(maxf(body * body - off * off, 0.0)), 0.0)
		if at < _length:
			_length = at
			_target = target
			_ground = false
	_to = _from + way * _length
	if _target:
		_wound = _to - _target.global_position


func _leave() -> void:
	_seed = randi()
	add_child(_strips)
	_start_light = _light(_from, lerpf(0.8, 1.5, power) * _glare(), lerpf(3.0, 4.5, power))
	star(get_parent(), _from, lerpf(0.55, 0.9, power) * _spread(), 0.20, tint)
	for i: int in _look["rings"]:
		# Los anillos, uno detrás de otro por el camino y cada vez más cerrados.
		wave(get_parent(), _from + _way * (0.10 + 0.50 * i), _way, lerpf(0.34, 0.62, power) * _spread() * (1.0 - 0.17 * i), 0.30 + 0.05 * i, 9.0, tint if i % 2 == 0 else _look["second"])
	sparks(get_parent(), _from, _way, int(lerpf(8, 18, power) * _look["size"]), 3.4, 38.0, tint)
	_shape(-1)


## Cuánto crecen con el rango los destellos y los anillos, y cuánto las luces: menos que el rayo, para no taparlo todo.
func _spread() -> float:
	return sqrt(_look["size"])


func _glare() -> float:
	return pow(_look["size"], 0.6)


func _light(at: Vector3, energy: float, far: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = far
	light.set_meta("energy", energy)
	add_child(light)
	light.global_position = at
	return light


func _process(delta: float) -> void:
	_time += delta
	if _hit_time < 0.0 and _time * SPEED >= _length:
		_arrive()
	var since := _time - _hit_time if _hit_time >= 0.0 else 0.0
	var out := (since - lerpf(HOLD.x, HOLD.y, power) - HOLD_RANK * (rank - 1)) / FADE
	if out >= 1.0:
		queue_free()
		return
	if is_instance_valid(_wand) and _wand.is_inside_tree():
		_from = _wand.global_transform * _tip
	if is_instance_valid(_target):
		_to = _target.global_position + _wound
	var stroke := int(since / STROKE) if _hit_time >= 0.0 else -1
	if stroke != _drawn:
		_shape(stroke)
	var left := 1.0 - clampf(out, 0.0, 1.0)
	# Cada golpe entra de lleno y se va apagando.
	var pulse := lerpf(1.0, DIM, smoothstep(0.25, 1.0, fmod(since, STROKE) / STROKE))
	_strips.set_look(_time * SPEED if _hit_time < 0.0 else 1000.0, left * pulse)
	_strips.set_ends(_from - _drawn_from, _to - _drawn_to, _length)
	for light: OmniLight3D in [_start_light, _end_light]:
		if light:
			light.light_energy = float(light.get_meta("energy")) * left * left * pulse
	_start_light.global_position = _from


func _arrive() -> void:
	_hit_time = _time
	if _target == null and not _ground:
		# Se pierde a lo lejos.
		return
	var world := get_parent()
	var size: float = _look["size"]
	var second: Color = _look["second"]
	_end_light = _light(_to - _way * 0.25, lerpf(1.0, 2.0, power) * _glare(), maxf(3.0, reach * 2.6))
	star(world, _to - _way * 0.12, lerpf(0.75, 1.3, power) * _spread(), 0.26, tint)
	sparks(world, _to - _way * 0.05, Vector3.UP if _ground else (Vector3.UP * 0.6 - _way).normalized(), int(lerpf(12, 26, power) * size), lerpf(3.6, 5.2, power) * _spread(), 62.0, tint)
	var low := Vector3(_to.x, 0.05, _to.z)
	if _ground:
		wave(world, low, Vector3.UP, 0.7 * _spread(), 0.34, 9.0, tint)
	else:
		wave(world, _to - _way * 0.10, _way, lerpf(0.42, 0.7, power) * _spread(), 0.28, 7.0, tint)
	if reach > 0.0:
		wave(world, low + Vector3(0, 0.01, 0), Vector3.UP, reach / 0.9, 0.55, 18.0, tint)
		sparks(world, low + Vector3(0, 0.1, 0), Vector3.UP, int(22 * size), 4.6 * _spread(), 80.0, tint)
		if rank >= 3:
			# Un segundo sello dentro, más lento.
			wave(world, low + Vector3(0, 0.02, 0), Vector3.UP, reach * 0.72, 0.85, 7.0, second)
	if _sky_count() > 0:
		# Al pie de lo que ha dado, que es donde caen.
		var foot := _target.global_position if _target else _to
		star(world, Vector3(foot.x, 0.2, foot.z), 0.8 * _spread(), 0.30, second)
	struck.emit(_target, _to)


func _sky_count() -> int:
	return _look["sky"].y if reach > 0.0 else _look["sky"].x


## Todas las cintas de un golpe. Hasta el siguiente solo se mueven las puntas, con la varita y con el blanco (set_ends).
func _shape(stroke: int) -> void:
	_drawn = stroke
	_drawn_from = _from
	_drawn_to = _to
	_strips.begin(_seed + maxi(stroke, 0))
	var wide: float = lerpf(WIDTH.x, WIDTH.y, power) * _look["size"]
	var far := _from.distance_to(_to)
	var jag := minf(far * JAG, JAG_MOST)
	var lost := _target == null and not _ground
	var more := lerpf(1.0, 1.5, power)
	_strips.ink = tint
	var main := _strips.line(_from, _to, wide, jag, 1.0, lost)
	# Un velo ancho, que da cuerpo al rayo. Solo por los quiebros grandes: es más ancho que los pequeños.
	var veil := PackedVector3Array()
	for i in range(0, main.size(), 4 if main.size() > 16 else 2):
		veil.append(main[i])
	_strips.strip(veil, wide * 2.4, 0.24, lost)
	if far > 0.8:
		var last := main.size() - 1
		var way := (_to - _from) / far
		_strips.ink = _look["second"]
		# Otros cauces, que se separan y vuelven.
		for i in roundi(_look["channels"] * more):
			var a := _strips.dice.randi_range(0, last / 2)
			var b := mini(a + _strips.dice.randi_range(last / 4, last / 2), last)
			_strips.line(main[a], main[b], wide * 0.5, jag * 1.1, 0.75, false, far * a / last)
		for i in roundi(_look["branches"] * more):
			var k := _strips.dice.randi_range(1, last * 4 / 5)
			_strips.ink = tint if i % 2 == 0 else _look["second"]
			_branch(main[k], way, _strips.dice.randf_range(0.5, 1.1) * more * _spread(), wide * 0.55, far * k / last)
	if stroke >= 0 and not lost:
		_discharges(wide / _spread())
	_strips.finish()


## Una rama que se abre hacia `way`, con otra más pequeña que le sale a medio camino.
func _branch(at: Vector3, way: Vector3, far: float, wide: float, start: float) -> void:
	var out := (way + _strips.any() * 0.85).normalized()
	var points := _strips.line(at, at + out * far, wide, far * 0.16, 0.85, true, start)
	var twig := (out + _strips.any() * 0.9).normalized()
	var half := points[points.size() / 2]
	_strips.line(half, half + twig * far * 0.45, wide * 0.6, far * 0.07, 0.6, true, start + far * 0.5)


## Donde ha dado: descargas que recorren el cuerpo o corren por el suelo, y los relámpagos del cielo.
func _discharges(wide: float) -> void:
	var dice := _strips.dice
	var low := Vector3(_to.x, 0.06, _to.z)
	if is_instance_valid(_target):
		var body := _target.global_position
		low = Vector3(body.x, 0.06, body.z)
		for i in int(lerpf(3, 6, power) * _spread()):
			_strips.ink = tint if i % 2 == 0 else _look["second"]
			var turn := dice.randf() * TAU
			var high := dice.randf_range(0.35, 1.7)
			var there := body + Vector3(cos(turn) * 0.27, high, sin(turn) * 0.27)
			var here := _to if i < 3 else body + Vector3(cos(turn + 1.4) * 0.27, high + dice.randf_range(-0.5, 0.5), sin(turn + 1.4) * 0.27)
			_strips.line(here, there, wide * 0.5, 0.10, 0.85, false, _length)
	var far := reach if reach > 0.0 else 0.5 * _spread()
	if reach > 0.0 or _ground or _look["ground"]:
		var count := roundi((7 if reach > 0.0 else 4) * _spread())
		for i in count:
			_strips.ink = tint if i % 2 == 0 else _look["second"]
			var turn := (i + dice.randf()) * TAU / count
			var end := low + Vector3(cos(turn), 0, sin(turn)) * far * dice.randf_range(0.6, 1.0)
			_strips.line(low, end, wide * 0.5, 0.10, 0.9, true, _length)
	for i in _sky_count():
		# El primero cae en el mismo sitio; los demás, alrededor.
		var turn := dice.randf() * TAU
		var spot := low if i == 0 else low + Vector3(cos(turn), 0, sin(turn)) * far * dice.randf_range(0.35, 1.0)
		var above := spot + Vector3(dice.randf_range(-2.5, 2.5), SKY, dice.randf_range(-2.5, 2.5))
		_strips.ink = tint if i % 2 == 0 else _look["second"]
		var points := _strips.line(above, spot, wide * (1.3 if i == 0 else 0.8), 0.9, 1.0, false, _length)
		for n in 2:
			_branch(points[dice.randi_range(points.size() / 4, points.size() * 3 / 4)], Vector3.DOWN, dice.randf_range(1.0, 2.2), wide * 0.45, _length)


# --- Piezas sueltas -------------------------------------------------------------------

## Destello en forma de estrella que se apaga solo.
static func star(parent: Node, at: Vector3, size: float, seconds: float, color: Color) -> void:
	var node := star_node()
	parent.add_child(node)
	node.global_position = at
	node.scale = Vector3.ONE * size * 0.55
	var m := node.material_override as ShaderMaterial
	m.set_shader_parameter("turn", randf() * TAU)
	m.set_shader_parameter("tint", color)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * size, seconds * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(m, "shader_parameter/strength", 0.0, seconds * 0.7).from(1.0)
	tween.tween_callback(node.queue_free)


static func star_node() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var m := ShaderMaterial.new()
	m.shader = STAR
	m.set_shader_parameter("strength", 1.0)
	return Props.mesh_node(quad, m, Vector3.ZERO, false)


## Anillo de ese radio que se abre de cara a `way`.
static func wave(parent: Node, at: Vector3, way: Vector3, radius: float, seconds: float, marks: float, color: Color) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var m := ShaderMaterial.new()
	m.shader = WAVE
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("marks", marks)
	m.set_shader_parameter("time", 0.0)
	var node := Props.mesh_node(quad, m, Vector3.ZERO, false)
	parent.add_child(node)
	node.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3.ONE * radius), at)
	var tween := node.create_tween()
	tween.tween_property(m, "shader_parameter/time", 1.0, seconds)
	tween.tween_callback(node.queue_free)


## Chispas alargadas que saltan hacia `way`.
static func sparks(parent: Node, at: Vector3, way: Vector3, count: int, speed: float, spread: float, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.local_coords = true
	p.explosiveness = 0.95
	p.amount = count
	p.lifetime = 0.42
	p.direction = way
	p.spread = spread
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.damping_min = 2.0
	p.damping_max = 5.0
	p.gravity = Vector3(0, -5.0, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.scale_amount_curve = CombatFx._fade()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.10, 0.012)
	mesh.material = Props.mat(color.lerp(Color.WHITE, 0.55), 2.4)
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	CombatFx._forget(p, 0.9)


## Las cintas de un rayo, en una sola malla con los puntos en el mundo (rayo.gdshader las pone de cara a la cámara).
class Strips extends MeshInstance3D:
	## Metros entre los quiebros más pequeños (en las cintas anchas, según su ancho: si no, se pisan al doblar), y cuántas veces se parte la cinta como poco y como mucho.
	const PART := 0.20
	const PART_WIDE := 1.8
	const SPLITS := Vector2i(2, 6)
	## Lo que se separa cada quiebro, según el anterior: más, más áspero.
	const ROUGH := 0.54

	## Con la misma semilla sale la misma forma.
	var dice := RandomNumberGenerator.new()
	## Color de las cintas que se añadan.
	var ink := CombatFx.MAGIC
	var _points := PackedVector3Array()
	var _ways := PackedVector3Array()
	var _colors := PackedColorArray()
	var _sides := PackedVector2Array()
	var _looks := PackedVector2Array()
	var _order := PackedInt32Array()
	var _material := ShaderMaterial.new()

	func _init() -> void:
		mesh = ArrayMesh.new()
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# El ancho lo pone el shader, y las puntas se mueven con él.
		extra_cull_margin = 2.0
		_material.shader = RAY
		material_override = _material

	func set_look(head: float, fade: float) -> void:
		_material.set_shader_parameter("head", head)
		_material.set_shader_parameter("fade", fade)

	## Lo que se han movido las puntas desde que se dibujó, y lo que mide el rayo (m).
	func set_ends(from: Vector3, to: Vector3, far: float) -> void:
		_material.set_shader_parameter("move_from", from)
		_material.set_shader_parameter("move_to", to)
		_material.set_shader_parameter("far", maxf(far, 0.01))

	## Empieza una forma nueva. Al acabar de añadir cintas, finish.
	func begin(from_seed: int) -> void:
		dice.seed = from_seed
		_points.clear()
		_ways.clear()
		_colors.clear()
		_sides.clear()
		_looks.clear()
		_order.clear()

	func any() -> Vector3:
		return Vector3(dice.randfn(), dice.randfn(), dice.randfn()).limit_length(1.0)

	## Relámpago de `a` a `b`: se parte en dos por un punto que se aparta hasta `jag` (m), y cada mitad otra vez, cada vez menos.
	## Con `lost`, se afina y se apaga al final. `start`: a cuántos metros de la varita empieza. Devuelve sus puntos.
	func line(a: Vector3, b: Vector3, wide: float, jag: float, bright: float, lost := false, start := 0.0) -> PackedVector3Array:
		var points := PackedVector3Array([a, b])
		for split in clampi(ceili(log(maxf(a.distance_to(b) / maxf(PART, wide * PART_WIDE), 1.0)) / log(2.0)), SPLITS.x, SPLITS.y):
			var more := PackedVector3Array()
			for i in points.size() - 1:
				var way := (points[i + 1] - points[i]).normalized()
				var push := any()
				more.append(points[i])
				more.append(points[i].lerp(points[i + 1], dice.randf_range(0.32, 0.68)) + (push - way * push.dot(way)) * jag)
			more.append(b)
			points = more
			jag *= ROUGH
		strip(points, wide, bright, lost, start)
		return points

	## Cinta por esos puntos.
	func strip(points: PackedVector3Array, wide: float, bright: float, lost := false, start := 0.0) -> void:
		var first := _points.size()
		var along := start
		for i in points.size():
			var way := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
			way = way.normalized() if way.length() > 0.0001 else Vector3.UP
			if i > 0:
				along += points[i].distance_to(points[i - 1])
			var left := 1.0 - pow(float(i) / (points.size() - 1), 2.0) if lost else 1.0
			for side in 2:
				_points.append(points[i])
				_ways.append(way)
				_colors.append(ink)
				_sides.append(Vector2(along, side))
				_looks.append(Vector2(wide * lerpf(0.35, 1.0, left), bright * left))
			if i > 0:
				var n := first + i * 2
				_order.append_array([n - 2, n - 1, n, n - 1, n + 1, n])

	func finish() -> void:
		(mesh as ArrayMesh).clear_surfaces()
		if _points.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _ways
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_TEX_UV] = _sides
		arrays[Mesh.ARRAY_TEX_UV2] = _looks
		arrays[Mesh.ARRAY_INDEX] = _order
		(mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
