class_name Player
extends CharacterBody3D
## El Espíritu del Hongo. Se mueve con el joystick táctil o, en PC, con WASD, las
## flechas o un mando (ver Controls).
##
## Modelo: HeroModel (el .glb de Meshy elegido en HeroModel.CURRENT) si está
## en el proyecto; si no, SpiritModel, la versión provisional hecha con formas simples.

## Escala en el mundo: el protagonista se ve algo más grande que los gólems.
const WORLD_SCALE := 1.45

## Suma de niveles de mejora para pasar a la apariencia «Mejorado» y «Avanzado».
const LEVEL_2_UPGRADES := 6
const LEVEL_3_UPGRADES := 18
## Dirección de entrada en pantalla (x derecha, y abajo), de longitud 0..1. La pone
## el mundo cada fotograma, desde el joystick táctil o el teclado/mando.
var move_input := Vector2.ZERO
## Giro de la cámara (tercera persona) alrededor del eje Y: «arriba» en el joystick es
## alejarse de la cámara. Lo actualiza el mundo cada fotograma.
var camera_yaw := 0.0
## Punto hacia el que se gira el personaje cuando está quieto (null = no se gira). Lo usa
## el Espejo para que mire a la cámara.
var face_target: Variant = null

var carry_stack: CarryStack
var _pivot: Node3D
var _hero: HeroModel
var _spirit: SpiritModel
var _stack_height := 0.0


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
	_pivot.rotation.y = camera_yaw  # empieza de espaldas a la cámara (el modelo mira a -z)
	add_child(_pivot)
	_hero = HeroModel.create()
	if _hero:
		_pivot.add_child(_hero)
		_apply_appearance()
		Game.appearance_changed.connect(_apply_appearance)
		_apply_gear()
		Game.equipment_changed.connect(_apply_gear)
	else:
		_spirit = SpiritModel.new()
		_pivot.add_child(_spirit)

	carry_stack = CarryStack.new()
	if _spirit:
		_stack_height = SpiritModel.STACK_HEIGHT * WORLD_SCALE
	carry_stack.position = Vector3(0, _stack_height, 0)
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
		var target_angle := atan2(-direction.x, -direction.z)
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, target_angle, minf(1.0, delta * 14.0))
	elif face_target != null:
		var to: Vector3 = face_target - global_position
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 6.0))
	_animate(delta, velocity.length() / maxf(Game.player_speed(), 0.01))
	# La pila de esporas sube y baja con el cuerpo (al saltar y al agacharse a coger algo).
	if _hero:
		carry_stack.position = Vector3(0, _stack_height + _hero.body_lift() * WORLD_SCALE, 0) + _hero.head_shift()
	carry_stack.sync(Game.carried)


func is_moving() -> bool:
	return velocity.length() > 0.1


# --- Reacciones (las llama el mundo) --------------------------------------------

## Salta (Espacio o botón A). Devuelve false si ya estaba saltando o el modelo no
## sabe saltar.
func jump() -> bool:
	return _hero.play_jump() if _hero else false


func is_jumping() -> bool:
	return _hero != null and _hero.is_jumping()


func react_pickup() -> void:
	if _hero:
		_hero.play_pickup()
	else:
		_spirit.play_pickup()


## Va a coger algo de ese punto del mundo: alarga una mano hacia él.
func react_harvest(from: Vector3) -> void:
	if _hero:
		_hero.reach_for(from)


## Mira a un punto del mundo (null: a nada en concreto).
func look_at_point(point: Variant) -> void:
	if _hero:
		_hero.look_at_point(point)


func react_deliver() -> void:
	if _hero:
		_hero.play_deliver()
	else:
		_spirit.play_deliver()


func react_celebrate() -> void:
	if _hero:
		_hero.play_celebrate()
	else:
		_spirit.play_celebrate()


## Pone el aspecto del personaje (el de la creación, o el que se cambie en el Espejo).
func _apply_appearance() -> void:
	_hero.apply_profile(Game.character)
	_stack_height = _hero.stack_height() * WORLD_SCALE


## Le pone encima lo que lleva equipado (lo que tenga modelo).
func _apply_gear() -> void:
	var models := {}
	for slot in GameData.GEAR_SLOTS:
		models[slot] = Game.equipment.equipped_def(slot).get("model", "")
	_hero.wear_gear(models)


## Centro de la cara en el mundo (para que la cámara del Espejo la encuadre).
func face_position() -> Vector3:
	return _hero.face_center() if _hero else global_position + Vector3(0, 1.2, 0)


## Modelo en uso: HeroModel o SpiritModel.
func model() -> Node3D:
	return _hero if _hero else _spirit


func _animate(delta: float, speed01: float) -> void:
	var total_levels := 0
	for id in Game.upgrade_levels:
		total_levels += Game.upgrade_levels[id]
	var level := 3 if total_levels >= LEVEL_3_UPGRADES else (2 if total_levels >= LEVEL_2_UPGRADES else 1)
	if _hero:
		_hero.carrying = not Game.carried.is_empty()
		_hero.set_level(level)
		_hero.animate(delta, speed01)
	else:
		_spirit.set_level(level)
		_spirit.animate(delta, speed01)
