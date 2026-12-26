class_name TrainingDummy
extends StaticBody3D
## Muñeco de práctica: recibe tajos, flechas y hechizos, se sacude, enseña el daño y se queda con las flechas
## clavadas. Sin vida, cae hacia atrás y al rato se vuelve a poner en pie. No da nada: es para practicar.

const HEALTH := 150.0
## Segundos en el suelo, y sin golpes hasta que recupera la vida.
const DOWN_TIME := 2.6
const HEAL_AFTER := 6.0
## Muelle con el que se tambalea.
const STIFF := 95.0
const DAMP := 6.5
## Lo que lo inclina un empujón que dura (por segundo, por cada m/s), y lo que tarda en irse (m/s²).
const LEAN := 3.0
const PUSH_BRAKE := 28.0
const MAX_ARROWS := 12

var health := HEALTH
## De qué es, para cómo suena al darle (SwordSound).
var stuff := "paja"
var _pivot: Node3D
var _tilt := Vector2.ZERO
var _speed := Vector2.ZERO
var _push := Vector2.ZERO
var _down := 0.0
var _rest := 0.0
var _bar: HealthBar
## Segundos que le quedan clavado por un golpe.
var _frozen := 0.0
var _giving := 0.0
var _arrows: Array[Node3D] = []


func _ready() -> void:
	add_to_group(FighterCombat.FOES)
	BodyMotion.add_capsule(self, 0.3, 1.9)
	BodyMotion.set_solid(self, true)
	add_child(Props.disc(0.62, Color("5a4a36"), 0.012))
	_pivot = Node3D.new()
	add_child(_pivot)
	_build()
	_bar = HealthBar.new()
	_bar.position.y = 2.3
	add_child(_bar)


## Poste, cuerpo de saco atado con cuerdas y brazos de palo, con una diana en el pecho.
func _build() -> void:
	var wood := Color("6e5033")
	var sack := Color("d9bd84")
	var rope := Color("7d6240")
	_pivot.add_child(Props.cylinder(0.055, 0.07, 1.1, wood, Vector3(0, 0.55, 0), 10))
	for side in [-1.0, 1.0]:
		var brace := Props.box(Vector3(0.06, 0.06, 0.55), wood, Vector3(0, 0.12, side * 0.2))
		brace.rotation.x = side * 0.5
		_pivot.add_child(brace)
	_pivot.add_child(Props.box(Vector3(0.7, 0.07, 0.07), wood, Vector3(0, 0.035, 0)))
	var belly := Props.cylinder(0.26, 0.20, 0.72, sack, Vector3(0, 1.12, 0), 14)
	_pivot.add_child(belly)
	_pivot.add_child(Props.sphere(0.262, sack, Vector3(0, 1.46, 0)))
	_pivot.get_child(-1).scale = Vector3(1, 0.42, 1)
	_pivot.add_child(Props.sphere(0.202, sack, Vector3(0, 0.77, 0)))
	_pivot.get_child(-1).scale = Vector3(1, 0.5, 1)
	for y in [0.86, 1.36]:
		_pivot.add_child(Props.cylinder(0.262 if y > 1.0 else 0.222, 0.262 if y > 1.0 else 0.222, 0.035, rope, Vector3(0, y, 0), 14))
	var arms := Props.cylinder(0.04, 0.045, 1.25, wood, Vector3(0, 1.40, 0), 8)
	arms.rotation.z = PI / 2.0
	_pivot.add_child(arms)
	for side in [-1.0, 1.0]:
		var straw := Props.cylinder(0.085, 0.04, 0.2, Color("d9bd6a"), Vector3(side * 0.62, 1.40, 0), 8)
		straw.rotation.z = side * -PI / 2.0
		_pivot.add_child(straw)
	_pivot.add_child(Props.cylinder(0.06, 0.06, 0.12, rope, Vector3(0, 1.60, 0), 10))
	_pivot.add_child(Props.sphere(0.17, sack, Vector3(0, 1.76, 0)))
	_pivot.add_child(Props.cylinder(0.02, 0.19, 0.16, Color("8a6f3d"), Vector3(0, 1.93, 0), 12))
	_pivot.add_child(Props.cylinder(0.27, 0.29, 0.03, Color("8a6f3d"), Vector3(0, 1.85, 0), 14))
	# Diana, delante (+Z), y la cara.
	for ring in [[0.17, Color("e8dcc2")], [0.115, Color("b8433a")], [0.055, Color("e8dcc2")]]:
		var spot := Props.cylinder(ring[0], ring[0], 0.02, ring[1], Vector3(0, 1.17, 0.235 + 0.02 * (0.17 - ring[0]) / 0.06), 20)
		spot.rotation.x = PI / 2.0
		_pivot.add_child(spot)
	for x in [-0.06, 0.06]:
		_pivot.add_child(Props.sphere(0.02, Color("2a1d18"), Vector3(x, 1.79, 0.155)))


func is_down() -> bool:
	return _down > 0.0


## Punto del cuerpo al que se apunta.
func center() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


## Punto del eje del cuerpo más cercano al segmento a-b, y lo lejos que queda: [punto, distancia].
func nearest(a: Vector3, b: Vector3) -> Array:
	return FighterCombat.body_nearest(self, a, b)


## Recibe un golpe desde esa dirección. Devuelve false si está en el suelo.
func take_hit(amount: int, crit: bool, way: Vector3, at: Vector3, force := 1.0) -> bool:
	if is_down():
		return false
	health = maxf(health - amount, 0.0)
	_rest = HEAL_AFTER
	var push := Vector2(way.x, way.z).normalized() * force * (1.5 if crit else 1.0)
	_speed += push * 2.6
	CombatFx.number(get_parent(), at + Vector3(randf_range(-0.2, 0.2), 0.35, 0), amount, crit)
	CombatFx.burst(get_parent(), at, Color("e2c574"), 14 if crit else 8, 2.2)
	if health <= 0.0:
		_down = DOWN_TIME
		_speed = push.normalized() * 5.0
	return true


## Pierde vida poco a poco (Ailments, y los hechizos que duran).
func suffer(amount: int, color: Color) -> bool:
	if is_down():
		return false
	health = maxf(health - amount, 0.0)
	_rest = HEAL_AFTER
	CombatFx.number(get_parent(), center() + Vector3(randf_range(-0.3, 0.3), 0.5, 0), amount, false, color)
	if health <= 0.0:
		_down = DOWN_TIME
		_speed = Vector2.RIGHT.rotated(randf() * TAU) * 5.0
	return true


## Está clavado en el suelo: el vórtice solo lo inclina. Como en BodyMotion, pedirlo en cada fotograma lo mantiene, no lo suma.
func push(speed: Vector3) -> void:
	_push = Vector2(speed.x, speed.z)


func yielding() -> float:
	return 1.0


## Se queda clavado por un golpe.
func freeze(time: float, _shove := Vector3.ZERO) -> void:
	_frozen = maxf(_frozen, time + FighterCombat.GIVE)
	_giving = FighterCombat.GIVE


## La flecha se queda clavada y se mueve con él.
func stick(arrow: Node3D) -> void:
	arrow.reparent(_pivot)
	_arrows.append(arrow)
	if _arrows.size() > MAX_ARROWS:
		_arrows.pop_front().queue_free()


func _process(delta: float) -> void:
	_frozen -= delta
	_giving -= delta
	if _frozen > 0.0 and _giving <= 0.0:
		return
	delta = minf(delta, 0.05)
	_speed += _push * LEAN * delta
	_push = _push.move_toward(Vector2.ZERO, PUSH_BRAKE * delta)
	BodyMotion.set_solid(self, not is_down())
	if is_down():
		_down -= delta
		# Cae hacia donde lo empujaron y se queda casi tumbado.
		var way := _tilt.normalized() if _tilt.length() > 0.02 else _speed.normalized()
		_speed += way * 9.0 * delta
		_tilt += _speed * delta
		if _tilt.length() > 1.42:
			_tilt = way * 1.42
			_speed *= -0.22
		if _down <= 0.0:
			health = HEALTH
			_speed = Vector2.ZERO
			for arrow in _arrows:
				arrow.queue_free()
			_arrows.clear()
	else:
		_speed = _speed.limit_length(12.0)
		var next := Spring.step(_tilt, _speed, Vector2.ZERO, STIFF, DAMP, delta)
		_tilt = next[0]
		_speed = next[1]
		if _rest > 0.0:
			_rest -= delta
			if _rest <= 0.0:
				health = HEALTH
	var axis := Vector3(_tilt.y, 0, -_tilt.x)
	_pivot.basis = Basis(axis.normalized(), axis.length()) if axis.length() > 0.0001 else Basis.IDENTITY
	_bar.show_part(0.0 if is_down() else health / HEALTH)
