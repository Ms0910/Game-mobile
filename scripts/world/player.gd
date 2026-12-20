class_name Player
extends CharacterBody3D
## El espíritu del hongo. Se mueve con el joystick (o las flechas en el ordenador).

## Dirección de entrada en pantalla (x derecha, y abajo), de longitud 0..1.
var move_input := Vector2.ZERO
## Giro de la cámara alrededor del eje Y, para que «arriba» en pantalla sea «adelante».
var camera_yaw := 0.0

var carry_stack: CarryStack
var _body: Node3D
var _walk_time := 0.0


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.2
	shape.shape = capsule
	shape.position = Vector3(0, 0.6, 0)
	add_child(shape)

	_body = Node3D.new()
	add_child(_body)
	# Sombra suave en el suelo.
	_body.add_child(Props.disc(0.42, Color(0, 0, 0, 0.35), 0.02, 0.0, true))
	# Cuerpo (pie del hongo) y sombrero.
	_body.add_child(Props.cylinder(0.24, 0.3, 0.75, Color("efe6d2"), Vector3(0, 0.42, 0), 12))
	_body.add_child(Props.sphere(0.52, Color("b04fd8"), Vector3(0, 0.78, 0), 0.3, true))
	_body.add_child(Props.sphere(0.08, Color("f3d9ff"), Vector3(0.22, 1.08, 0.12), 1.3))
	_body.add_child(Props.sphere(0.06, Color("f3d9ff"), Vector3(-0.2, 1.1, -0.1), 1.3))
	_body.add_child(Props.sphere(0.07, Color("f3d9ff"), Vector3(-0.05, 1.18, 0.25), 1.3))
	# Ojos mirando hacia delante (-z).
	_body.add_child(Props.sphere(0.045, Color("1a1230"), Vector3(-0.1, 0.55, -0.27)))
	_body.add_child(Props.sphere(0.045, Color("1a1230"), Vector3(0.1, 0.55, -0.27)))
	# Bracitos.
	_body.add_child(Props.sphere(0.08, Color("efe6d2"), Vector3(-0.32, 0.4, -0.05)))
	_body.add_child(Props.sphere(0.08, Color("efe6d2"), Vector3(0.32, 0.4, -0.05)))

	carry_stack = CarryStack.new()
	carry_stack.position = Vector3(0, 1.35, 0)
	add_child(carry_stack)


func _physics_process(delta: float) -> void:
	var input := move_input
	var keys := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if keys.length() > input.length():
		input = keys
	var right := Vector3(cos(camera_yaw), 0, -sin(camera_yaw))
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var direction := right * input.x - forward * input.y
	velocity = direction * Game.player_speed()
	move_and_slide()
	position.y = 0.0

	if direction.length() > 0.05:
		var target_angle := atan2(-direction.x, -direction.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_angle, minf(1.0, delta * 14.0))
		_walk_time += delta * 12.0
		_body.position.y = absf(sin(_walk_time)) * 0.08
		_body.rotation.z = sin(_walk_time) * 0.06
	else:
		_walk_time = 0.0
		_body.position.y = lerpf(_body.position.y, 0.0, minf(1.0, delta * 10.0))
		_body.rotation.z = lerpf(_body.rotation.z, 0.0, minf(1.0, delta * 10.0))
	carry_stack.sync(Game.carried)


func is_moving() -> bool:
	return velocity.length() > 0.1
