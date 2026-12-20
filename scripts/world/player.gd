class_name Player
extends CharacterBody3D
## El Espíritu del Hongo. Se mueve con el joystick (o las flechas en el ordenador).
##
## Modelo: si existe MODEL_PATH (exportado desde Blender en .glb), se usa ese;
## si no, se usa SpiritModel, la versión hecha con formas simples.

## Modelo definitivo (ver docs/arte/README.md para las especificaciones).
const MODEL_PATH := "res://assets/models/protagonista.glb"
const MODEL_HEIGHT := 1.05
## Escala en el mundo: el protagonista se ve algo más grande que los gólems.
const WORLD_SCALE := 1.45

## Nombres de animación aceptados en el .glb (se busca sin distinguir mayúsculas).
const ANIM_NAMES := {
	"idle": ["idle", "reposo"],
	"walk": ["walk", "caminar", "run"],
	"carry": ["carry", "transportar"],
	"pickup": ["pickup", "harvest", "cosechar"],
	"deliver": ["deliver", "entregar"],
	"celebrate": ["celebrate", "celebrar"],
}

## Suma de niveles de mejora para pasar a la apariencia «Mejorado» y «Avanzado».
const LEVEL_2_UPGRADES := 6
const LEVEL_3_UPGRADES := 18
## Segundos quieto antes de girarse a mirar a la cámara.
const FACE_CAMERA_AFTER := 0.8

## Dirección de entrada en pantalla (x derecha, y abajo), de longitud 0..1.
var move_input := Vector2.ZERO
## Giro de la cámara alrededor del eje Y, para que «arriba» en pantalla sea «adelante».
var camera_yaw := 0.0

var carry_stack: CarryStack
var _pivot: Node3D
var _spirit: SpiritModel
var _glb_anim: AnimationPlayer
var _glb_one_shot := ""
var _idle_time := 0.0


func _ready() -> void:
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
	if not _load_glb_model():
		_spirit = SpiritModel.new()
		_pivot.add_child(_spirit)

	carry_stack = CarryStack.new()
	carry_stack.position = Vector3(0, SpiritModel.STACK_HEIGHT * WORLD_SCALE, 0)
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
	if _spirit:
		_spirit.play_pickup()
	else:
		_play_glb_one_shot("pickup")


func react_deliver() -> void:
	if _spirit:
		_spirit.play_deliver()
	else:
		_play_glb_one_shot("deliver")


func react_celebrate() -> void:
	if _spirit:
		_spirit.play_celebrate()
	else:
		_play_glb_one_shot("celebrate")


func _animate(delta: float, speed01: float) -> void:
	var total_levels := 0
	for id in Game.upgrade_levels:
		total_levels += Game.upgrade_levels[id]
	var level := 3 if total_levels >= LEVEL_3_UPGRADES else (2 if total_levels >= LEVEL_2_UPGRADES else 1)
	if _spirit:
		_spirit.set_level(level)
		_spirit.animate(delta, speed01)
	elif _glb_anim and _glb_one_shot == "":
		var wanted := "idle"
		if speed01 > 0.1:
			wanted = "carry" if not Game.carried.is_empty() and _find_anim("carry") != "" else "walk"
		var anim := _find_anim(wanted)
		if anim != "" and _glb_anim.current_animation != anim:
			_glb_anim.play(anim, 0.15)


# --- Modelo .glb ----------------------------------------------------------------

func _load_glb_model() -> bool:
	if not ResourceLoader.exists(MODEL_PATH):
		return false
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		push_warning("No se pudo cargar %s; se usa el modelo provisional." % MODEL_PATH)
		return false
	var model := scene.instantiate() as Node3D
	_pivot.add_child(model)
	# Escalamos para que mida MODEL_HEIGHT, sea cual sea la escala en Blender.
	var aabb := _merged_aabb(model)
	if aabb.size.y > 0.001:
		model.scale = Vector3.ONE * (MODEL_HEIGHT / aabb.size.y)
	_glb_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _glb_anim:
		_glb_anim.animation_finished.connect(func(_name): _glb_one_shot = "")
	return true


func _merged_aabb(root: Node) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var box := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


func _find_anim(key: String) -> String:
	if _glb_anim == null:
		return ""
	for anim_name in _glb_anim.get_animation_list():
		if String(anim_name).to_lower() in ANIM_NAMES[key]:
			return anim_name
	return ""


func _play_glb_one_shot(key: String) -> void:
	var anim := _find_anim(key)
	if anim != "":
		_glb_one_shot = anim
		_glb_anim.play(anim, 0.1)
