class_name Player
extends CharacterBody3D
## El Espíritu del Hongo. Se mueve con el joystick táctil o, en PC, con WASD, las
## flechas o un mando (ver Controls).
##
## Modelo: AmanitaModel (el .glb de Meshy, assets/models/amanita_meshy.glb) si está
## en el proyecto; si no, SpiritModel, la versión provisional hecha con formas simples.

## Escala en el mundo: el protagonista se ve algo más grande que los gólems.
const WORLD_SCALE := 1.45

## Suma de niveles de mejora para pasar a la apariencia «Mejorado» y «Avanzado».
const LEVEL_2_UPGRADES := 6
const LEVEL_3_UPGRADES := 18
## Segundos quieto antes de girarse a mirar a la cámara.
const FACE_CAMERA_AFTER := 0.8

## Dirección de entrada en pantalla (x derecha, y abajo), de longitud 0..1. La pone
## el mundo cada fotograma, desde el joystick táctil o el teclado/mando.
var move_input := Vector2.ZERO
## Giro de la cámara alrededor del eje Y, para que «arriba» en pantalla sea «adelante».
var camera_yaw := 0.0

var carry_stack: CarryStack
var _pivot: Node3D
var _amanita: AmanitaModel
var _spirit: SpiritModel
var _idle_time := 0.0


func _ready() -> void:
	Controls.setup()
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.5
	shape.shape = capsule
	shape.position = Vector3(0, 0.75, 0)
	add_child(shape)

	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * WORLD_SCALE
	_pivot.rotation.y = camera_yaw + PI  # empieza mirando a la cámara (el modelo mira a -z)
	add_child(_pivot)
	_amanita = AmanitaModel.create()
	if _amanita:
		_pivot.add_child(_amanita)
	else:
		_spirit = SpiritModel.new()
		_pivot.add_child(_spirit)

	carry_stack = CarryStack.new()
	var stack_height := AmanitaModel.STACK_HEIGHT if _amanita else SpiritModel.STACK_HEIGHT
	carry_stack.position = Vector3(0, stack_height * WORLD_SCALE, 0)
	add_child(carry_stack)


func _physics_process(delta: float) -> void:
	var input := move_input
	var right := Vector3(cos(camera_yaw), 0, -sin(camera_yaw))
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var direction := right * input.x - forward * input.y
	velocity = direction * Game.player_speed()
	move_and_slide()
	position.y = 0.0

	if direction.length() > 0.05:
		_idle_time = 0.0
		var target_angle := atan2(-direction.x, -direction.z)
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, target_angle, minf(1.0, delta * 14.0))
	else:
		# Quieto un momento: se gira para mirar a la cámara.
		_idle_time += delta
		if _idle_time > FACE_CAMERA_AFTER:
			_pivot.rotation.y = lerp_angle(_pivot.rotation.y, camera_yaw + PI, minf(1.0, delta * 4.0))
	_animate(delta, velocity.length() / maxf(Game.player_speed(), 0.01))
	carry_stack.sync(Game.carried)


func is_moving() -> bool:
	return velocity.length() > 0.1


# --- Reacciones (las llama el mundo) --------------------------------------------

func react_pickup() -> void:
	if _amanita:
		_amanita.play_pickup()
	else:
		_spirit.play_pickup()


func react_deliver() -> void:
	if _amanita:
		_amanita.play_deliver()
	else:
		_spirit.play_deliver()


func react_celebrate() -> void:
	if _amanita:
		_amanita.play_celebrate()
	else:
		_spirit.play_celebrate()


## Modelo en uso: AmanitaModel o SpiritModel.
func model() -> Node3D:
	return _amanita if _amanita else _spirit


func _animate(delta: float, speed01: float) -> void:
	var total_levels := 0
	for id in Game.upgrade_levels:
		total_levels += Game.upgrade_levels[id]
	var level := 3 if total_levels >= LEVEL_3_UPGRADES else (2 if total_levels >= LEVEL_2_UPGRADES else 1)
	if _amanita:
		_amanita.carrying = not Game.carried.is_empty()
		_amanita.set_level(level)
		_amanita.animate(delta, speed01)
	else:
		_spirit.set_level(level)
		_spirit.animate(delta, speed01)
