class_name SpiritModel
extends Node3D
## Modelo del protagonista: el Espíritu del Hongo (Amanita).
## Sigue la ficha de arte docs/arte/ficha_protagonista.png con formas simples:
## sombrero rojo con motas blancas, cuerpo crema, ojos grandes, capa de hojas
## con emblema en espiral y mochila con saco enrollado. Mira hacia -z.
## Altura total ≈ 1.05 unidades (la ficha sugiere 0.9–1.1).
##
## Animaciones procedurales: reposo, caminar, cosechar, entregar y celebrar.
## Cuando exista el modelo definitivo (.glb), player.gd lo usará en lugar de este.

const RED := Color("e34b4b")
const CREAM := Color("fcdcbc")
const GREEN := Color("4e7a45")
const GREEN_DARK := Color("3b5f35")
const BROWN := Color("8b5a3c")
const TAN := Color("d9a66b")
const GOLD := Color("f5d76e")
const WHITE := Color("ffffff")
const PURPLE := Color("9b7bff")
const EYE := Color("2a1a14")
const BLUSH := Color("ff9a9a")

const CAP_CENTER := Vector3(0, 0.63, 0)
const CAP_RADIUS := 0.5
const CAP_HEIGHT := 0.47

## Altura donde empieza la pila de esporas (encima del sombrero).
const STACK_HEIGHT := 1.16
## Inclinación del sombrero hacia atrás para que la cámara (desde arriba) vea la cara.
const CAP_TILT := 0.3

var _hips: Node3D
var _body: Node3D
var _head: Node3D
var _cap: Node3D
var _leg_left: Node3D
var _leg_right: Node3D
var _deco_level2: Node3D
var _deco_level3: Node3D
var _time := 0.0
var _walk_time := 0.0
var _walk_amount := 0.0
var _squash := 0.0
var _lean := 0.0
var _celebrate := 0.0
var _level := 1


func _init() -> void:
	_build()
	set_level(1)


# --- Construcción ---------------------------------------------------------------

func _build() -> void:
	add_child(Props.disc(0.36, Color(0, 0, 0, 0.35), 0.015, 0.0, true))

	_leg_left = _leg(-0.1)
	_leg_right = _leg(0.1)

	# «Cadera»: todo lo que va por encima de las piernas se balancea junto.
	_hips = Node3D.new()
	_hips.position = Vector3(0, 0.1, 0)
	add_child(_hips)

	_body = Node3D.new()
	_hips.add_child(_body)
	_body.add_child(_ellipsoid(0.21, CREAM, Vector3(0, 0.17, 0), Vector3(1.0, 1.05, 0.92)))
	_build_cape(_body)
	_build_backpack(_body)
	# Bracitos que asoman por debajo de la capa.
	_body.add_child(_ellipsoid(0.065, CREAM, Vector3(-0.2, 0.08, -0.06), Vector3(0.9, 1.3, 0.9)))
	_body.add_child(_ellipsoid(0.065, CREAM, Vector3(0.2, 0.08, -0.06), Vector3(0.9, 1.3, 0.9)))

	_head = Node3D.new()
	_head.position = Vector3(0, 0.36, 0)
	_hips.add_child(_head)
	_head.add_child(_ellipsoid(0.27, CREAM, Vector3(0, 0.1, 0), Vector3(1.12, 0.92, 1.0)))
	_build_face(_head)

	_cap = Node3D.new()
	_cap.position = CAP_CENTER - _hips.position - _head.position + Vector3(0, 0, 0.07)
	_head.add_child(_cap)
	_build_cap(_cap)


func _leg(x: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, 0.14, 0)
	add_child(pivot)
	pivot.add_child(_ellipsoid(0.075, CREAM, Vector3(0, -0.08, -0.02), Vector3(1.0, 1.1, 1.25)))
	return pivot


func _build_face(head: Node3D) -> void:
	for side in [-1.0, 1.0]:
		# Ojos grandes y ovalados con brillo.
		head.add_child(_ellipsoid(0.058, EYE, Vector3(side * 0.105, 0.09, -0.245), Vector3(0.82, 1.18, 0.5)))
		head.add_child(_ellipsoid(0.019, WHITE, Vector3(side * 0.105 - 0.018, 0.122, -0.274), Vector3.ONE, 0.6))
		head.add_child(_ellipsoid(0.009, WHITE, Vector3(side * 0.105 + 0.016, 0.07, -0.272), Vector3.ONE, 0.6))
		# Mejillas sonrosadas.
		head.add_child(_ellipsoid(0.042, BLUSH, Vector3(side * 0.19, 0.02, -0.2), Vector3(1.1, 0.6, 0.35)))
	# Boquita sonriente: un arco fino.
	var smile := TorusMesh.new()
	smile.inner_radius = 0.022
	smile.outer_radius = 0.03
	smile.rings = 12
	smile.ring_segments = 4
	var mouth := Props.mesh_node(smile, Props.mat(EYE), Vector3(0, 0.02, -0.262), false)
	mouth.rotation = Vector3(deg_to_rad(90), 0, 0)
	mouth.scale = Vector3(1.0, 1.0, 0.55)
	head.add_child(mouth)
	# Tapamos la mitad de arriba del aro para que sea una sonrisa.
	head.add_child(_ellipsoid(0.034, CREAM, Vector3(0, 0.036, -0.25), Vector3(1.1, 0.55, 0.45)))


func _build_cape(body: Node3D) -> void:
	# Capa de hojas: un cono de pocas caras (parecen hojas) y puntas que cuelgan.
	var cape := Props.cylinder(0.13, 0.27, 0.2, GREEN, Vector3(0, 0.24, 0), 7)
	body.add_child(cape)
	for i in 7:
		var angle := TAU * i / 7.0 + 0.2
		var leaf := PrismMesh.new()
		leaf.size = Vector3(0.16, 0.14, 0.03)
		var node := Props.mesh_node(leaf, Props.mat(GREEN if i % 2 == 0 else GREEN_DARK),
			Vector3(sin(angle) * 0.25, 0.1, cos(angle) * 0.25))
		node.rotation = Vector3(deg_to_rad(180) - deg_to_rad(18), angle, 0)
		body.add_child(node)
	# Cuello de la capa.
	var collar := TorusMesh.new()
	collar.inner_radius = 0.1
	collar.outer_radius = 0.16
	collar.rings = 14
	collar.ring_segments = 8
	body.add_child(Props.mesh_node(collar, Props.mat(GREEN_DARK), Vector3(0, 0.33, 0)))
	# Emblema en espiral sobre el pecho, con un botón dorado.
	var emblem := Props.cylinder(0.062, 0.062, 0.02, Color("b9cf6a"), Vector3(0, 0.22, -0.24), 16)
	emblem.rotation = Vector3(deg_to_rad(80), 0, 0)
	body.add_child(emblem)
	var spiral := TorusMesh.new()
	spiral.inner_radius = 0.022
	spiral.outer_radius = 0.034
	spiral.rings = 14
	spiral.ring_segments = 4
	var spiral_node := Props.mesh_node(spiral, Props.mat(GREEN_DARK), Vector3(0, 0.222, -0.252), false)
	spiral_node.rotation = Vector3(deg_to_rad(80), 0, 0)
	body.add_child(spiral_node)
	body.add_child(_ellipsoid(0.028, GOLD, Vector3(0, 0.33, -0.15), Vector3.ONE, 0.3))


func _build_backpack(body: Node3D) -> void:
	var pack := Node3D.new()
	pack.position = Vector3(0, 0.2, 0.24)
	body.add_child(pack)
	pack.add_child(Props.box(Vector3(0.28, 0.26, 0.14), BROWN, Vector3.ZERO))
	pack.add_child(Props.box(Vector3(0.29, 0.1, 0.15), BROWN.darkened(0.2), Vector3(0, 0.09, 0.0)))
	pack.add_child(Props.box(Vector3(0.05, 0.06, 0.02), GOLD, Vector3(0, 0.04, 0.08)))
	# Saco de dormir enrollado encima, con espirales en los extremos.
	var roll := Props.cylinder(0.075, 0.075, 0.36, Color("a8714a"), Vector3(0, 0.19, 0.01), 14)
	roll.rotation = Vector3(0, 0, deg_to_rad(90))
	pack.add_child(roll)
	for side in [-1.0, 1.0]:
		var end := TorusMesh.new()
		end.inner_radius = 0.02
		end.outer_radius = 0.05
		end.rings = 12
		end.ring_segments = 4
		var node := Props.mesh_node(end, Props.mat(TAN), Vector3(side * 0.181, 0.19, 0.01), false)
		node.rotation = Vector3(0, 0, deg_to_rad(90))
		pack.add_child(node)
	# Correas sobre los hombros.
	for side in [-1.0, 1.0]:
		pack.add_child(Props.box(Vector3(0.04, 0.24, 0.03), BROWN.darkened(0.3), Vector3(side * 0.1, 0.05, -0.08)))


func _build_cap(cap: Node3D) -> void:
	# Cúpula roja (media esfera achatada).
	var dome := SphereMesh.new()
	dome.radius = CAP_RADIUS
	dome.height = CAP_RADIUS  # en media esfera, «height» es la altura de la cúpula
	dome.is_hemisphere = true
	dome.radial_segments = 28
	dome.rings = 12
	var dome_node := Props.mesh_node(dome, Props.mat(RED), Vector3.ZERO)
	dome_node.scale = Vector3(1, CAP_HEIGHT / CAP_RADIUS, 1)
	cap.add_child(dome_node)
	# Borde redondeado y láminas por debajo.
	var rim := TorusMesh.new()
	rim.inner_radius = CAP_RADIUS - 0.07
	rim.outer_radius = CAP_RADIUS + 0.005
	rim.rings = 28
	rim.ring_segments = 8
	var rim_node := Props.mesh_node(rim, Props.mat(RED.darkened(0.08)), Vector3(0, 0.005, 0))
	rim_node.scale = Vector3(1, 0.8, 1)
	cap.add_child(rim_node)
	var gills := Props.cylinder(CAP_RADIUS - 0.04, CAP_RADIUS - 0.04, 0.03, TAN, Vector3(0, -0.012, 0), 28)
	cap.add_child(gills)
	# Motas blancas grandes sobre la cúpula: (ángulo alrededor, ángulo desde arriba, tamaño).
	# 270° es el frente (-z).
	var spots := [
		[0.0, 0.0, 0.13], [270.0, 40.0, 0.12], [215.0, 62.0, 0.09], [325.0, 64.0, 0.095],
		[180.0, 36.0, 0.11], [15.0, 46.0, 0.115], [95.0, 42.0, 0.12], [140.0, 70.0, 0.085],
		[55.0, 72.0, 0.08], [250.0, 76.0, 0.07], [300.0, 20.0, 0.075], [165.0, 80.0, 0.07],
	]
	for spec in spots:
		var p := _cap_point(spec[0], spec[1])
		var size: float = spec[2]
		cap.add_child(_on_cap(_ellipsoid(size, Color("fdf3ea"), Vector3.ZERO, Vector3.ONE), p, size * 0.25, Vector3(1, 0.32, 1)))

	# Nivel 2: hojas y una florecilla sobre el sombrero.
	_deco_level2 = Node3D.new()
	cap.add_child(_deco_level2)
	for i in 3:
		var p := _cap_point(200.0 + i * 28.0, 30.0 + i * 6.0)
		var leaf := _on_cap(_ellipsoid(0.08, Color("6fae4f"), Vector3.ZERO, Vector3.ONE), p, -0.01, Vector3(1.7, 0.35, 0.8))
		leaf.rotate_object_local(Vector3.UP, i * 0.9)
		_deco_level2.add_child(leaf)
	var flower_at := _cap_point(235.0, 38.0)
	var flower := Node3D.new()
	_deco_level2.add_child(_on_cap(flower, flower_at, -0.02, Vector3.ONE))
	for i in 5:
		var angle := TAU * i / 5.0
		flower.add_child(_ellipsoid(0.032, Color("ffd1e8"), Vector3(cos(angle) * 0.038, 0, sin(angle) * 0.038), Vector3(1, 0.4, 1)))
	flower.add_child(_ellipsoid(0.022, GOLD, Vector3(0, 0.01, 0), Vector3.ONE, 0.5))

	# Nivel 3: hongos mágicos violetas que brillan.
	_deco_level3 = Node3D.new()
	cap.add_child(_deco_level3)
	for spec in [[320.0, 34.0, 0.42], [345.0, 50.0, 0.32], [20.0, 28.0, 0.28]]:
		var m := Props.mushroom(PURPLE, spec[2])
		_deco_level3.add_child(_on_cap(m, _cap_point(spec[0], spec[1]), -0.02, Vector3.ONE))
	var glow := _ellipsoid(0.035, PURPLE, Vector3.ZERO, Vector3.ONE, 1.6)
	_deco_level3.add_child(_on_cap(glow, _cap_point(330.0, 20.0), -0.12, Vector3.ONE))


## Punto de la cúpula del sombrero y su normal: [posición, normal].
func _cap_point(theta_deg: float, phi_deg: float) -> Array:
	var theta := deg_to_rad(theta_deg)
	var phi := deg_to_rad(phi_deg)
	var surface := Vector3(CAP_RADIUS * sin(phi) * cos(theta), CAP_HEIGHT * cos(phi), CAP_RADIUS * sin(phi) * sin(theta))
	var normal := Vector3(surface.x / (CAP_RADIUS * CAP_RADIUS), surface.y / (CAP_HEIGHT * CAP_HEIGHT), surface.z / (CAP_RADIUS * CAP_RADIUS)).normalized()
	return [surface, normal]


## Coloca un nodo sobre la cúpula, alineado con su superficie.
## sink > 0 lo hunde un poco; axis_scale lo aplasta en el eje de la normal (y local).
func _on_cap(node: Node3D, point: Array, sink: float, axis_scale: Vector3) -> Node3D:
	var surface: Vector3 = point[0]
	var up: Vector3 = point[1]
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var side := up.cross(ref).normalized()
	var fwd := side.cross(up).normalized()
	node.transform = Transform3D(Basis(side, up, fwd) * Basis.from_scale(axis_scale), surface - up * sink)
	return node


func _ellipsoid(radius: float, color: Color, pos: Vector3, axis_scale: Vector3, emission := 0.0) -> MeshInstance3D:
	var node := Props.sphere(radius, color, pos, emission)
	node.scale = axis_scale
	return node


# --- Progresión visual ----------------------------------------------------------

## 1 = Inicial, 2 = Mejorado (hojas y flor), 3 = Avanzado (hongos mágicos).
func set_level(level: int) -> void:
	_level = clampi(level, 1, 3)
	_deco_level2.visible = _level >= 2
	_deco_level3.visible = _level >= 3


# --- Animación ------------------------------------------------------------------

## Pequeño salto al recoger algo (cosechar).
func play_pickup() -> void:
	_squash = maxf(_squash, 0.6)


## Se inclina hacia delante al entregar.
func play_deliver() -> void:
	_lean = 1.0


## Salto con giro al desbloquear algo.
func play_celebrate() -> void:
	_celebrate = 1.0


## Llamar cada fotograma. speed01: 0 parado, 1 a velocidad máxima.
func animate(delta: float, speed01: float) -> void:
	_time += delta
	_walk_amount = lerpf(_walk_amount, clampf(speed01, 0.0, 1.0), minf(1.0, delta * 10.0))
	_walk_time += delta * 13.0 * _walk_amount
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	_lean = move_toward(_lean, 0.0, delta * 5.0)
	_celebrate = move_toward(_celebrate, 0.0, delta * 1.4)

	var step := sin(_walk_time)
	var bounce := absf(step) * 0.07 * _walk_amount
	var breathe := sin(_time * 2.4) * 0.015 * (1.0 - _walk_amount)

	# Salto de celebración: sube y gira una vuelta completa.
	var jump := 0.0
	var spin := 0.0
	if _celebrate > 0.0:
		var t := 1.0 - _celebrate
		jump = sin(clampf(t * 2.0, 0.0, 1.0) * PI) * 0.45
		spin = smoothstep(0.0, 0.5, t) * TAU

	_hips.position.y = 0.1 + bounce + jump
	_hips.rotation.z = step * 0.07 * _walk_amount
	_hips.rotation.x = -0.12 * _walk_amount - 0.35 * sin(_lean * PI)
	_hips.rotation.y = spin
	var sq := _squash * sin(_squash * PI)
	_hips.scale = Vector3(1.0 + sq * 0.12, 1.0 + breathe - sq * 0.15, 1.0 + sq * 0.12)
	# El sombrero se bambolea un poco por detrás del cuerpo.
	_cap.rotation.z = -step * 0.06 * _walk_amount + sin(_time * 1.7) * 0.02
	_cap.rotation.x = CAP_TILT + 0.05 * _walk_amount + sin(_time * 1.3) * 0.015
	_leg_left.rotation.x = step * 0.7 * _walk_amount
	_leg_right.rotation.x = -step * 0.7 * _walk_amount
	_leg_left.position.y = 0.14 + jump
	_leg_right.position.y = 0.14 + jump
