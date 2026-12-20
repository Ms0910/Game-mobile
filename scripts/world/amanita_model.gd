class_name AmanitaModel
extends Node3D
## Protagonista definitivo: Amanita (RM_CHR_001, V2), modelado en Blender con
## art/amanita/create_amanita.py y exportado a res://assets/models/protagonista.glb.
##
## El .glb trae malla y esqueleto (Root, Pelvis, Spine, Head, Cap, Arm_L/R,
## Leg_L/R, Foot_L/R) pero no animaciones: aquí se mueven los huesos por código,
## con la misma interfaz que SpiritModel (set_level, animate, play_pickup,
## play_deliver, play_celebrate). Si el .glb llega a traer animaciones con los
## nombres de ANIM_NAMES, se reproducen esas en lugar de las procedurales.
##
## Ejes: un modelo de Blender que mira a -Y llega a Godot mirando a +Z. Dentro del
## .glb «delante» es +Z; este nodo lo gira media vuelta para que mire a -Z, como
## SpiritModel y el resto del juego.

const MODEL_PATH := "res://assets/models/protagonista.glb"
## Altura en el juego antes de la escala del jugador; el modelo mide 1 m en Blender.
## Algo más que la ficha (0.9–1.1, «ajustable según la cámara»): su sombrero es más
## estrecho que el del modelo provisional y así se lee igual de bien desde arriba.
const HEIGHT := 1.2
## Altura donde empieza la pila de esporas (encima del sombrero).
const STACK_HEIGHT := HEIGHT * 1.08
## Inclinación del sombrero hacia atrás y de la cabeza hacia arriba, para que la
## cámara del juego (desde arriba) vea la cara bajo el ala del sombrero.
const CAP_TILT := 0.4
const HEAD_LOOK_UP := 0.12

## Nombres de animación aceptados en el .glb (se busca sin distinguir mayúsculas).
const ANIM_NAMES := {
	"idle": ["idle", "reposo"],
	"walk": ["walk", "caminar", "run"],
	"carry": ["carry", "transportar"],
	"pickup": ["pickup", "harvest", "cosechar"],
	"deliver": ["deliver", "entregar"],
	"celebrate": ["celebrate", "celebrar"],
}

const PURPLE := Color("9b7bff")
const GOLD := Color("f5d76e")

## Forma de la cúpula del sombrero en el .glb (la misma que en create_amanita.py, V2).
const CAP_A := 0.39
const CAP_B := 0.34
const CAP_Z0 := 0.64
const CAP_C := 0.375
const CAP_ROUND := 1.08

var carrying := false

var _body: Node3D
var _model: Node3D
var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _anim_one_shot := ""
var _bones := {}
var _rest_global := {}
var _rest_local := {}
var _deco_level2: Node3D
var _deco_level3: Node3D
var _time := 0.0
var _walk_time := 0.0
var _walk_amount := 0.0
var _squash := 0.0
var _lean := 0.0
var _celebrate := 0.0
var _level := 1


## true si el .glb está en el proyecto.
static func is_available() -> bool:
	return ResourceLoader.exists(MODEL_PATH)


## Crea el modelo; devuelve null si el .glb no existe o no se puede cargar.
static func create() -> AmanitaModel:
	if not is_available():
		return null
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		push_warning("No se pudo cargar %s; se usa el modelo provisional." % MODEL_PATH)
		return null
	var model := AmanitaModel.new()
	model._build(scene.instantiate() as Node3D)
	return model


func _build(glb: Node3D) -> void:
	add_child(Props.disc(0.36, Color(0, 0, 0, 0.35), 0.015, 0.0, true))
	_body = Node3D.new()
	add_child(_body)
	_model = glb
	_model.rotation.y = PI
	_body.add_child(_model)
	var aabb := _local_aabb(_model)
	if aabb.size.y > 0.001:
		_model.scale = Vector3.ONE * (HEIGHT / aabb.size.y)

	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	if _skeleton:
		for i in _skeleton.get_bone_count():
			_bones[_skeleton.get_bone_name(i)] = i
			_rest_global[i] = _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
			_rest_local[i] = _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
		_build_decorations()

	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim and _anim.get_animation_list().is_empty():
		_anim = null
	if _anim:
		_anim.animation_finished.connect(func(_name): _anim_one_shot = "")
	set_level(1)


## Caja que envuelve todas las mallas, en el espacio de `root` (sin estar en el árbol).
func _local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var xform := Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			xform = (n as Node3D).transform * xform
			n = n.get_parent()
		var box := xform * mi.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


# --- Adornos de progresión (pegados al hueso del sombrero) -----------------------

func _build_decorations() -> void:
	if not _bones.has("Cap"):
		return
	var attach := BoneAttachment3D.new()
	attach.bone_name = "Cap"
	_skeleton.add_child(attach)
	# Los hijos de este nodo se colocan en el espacio del esqueleto en reposo.
	var cap_space := Node3D.new()
	cap_space.transform = _skeleton.get_bone_global_rest(_bones["Cap"]).affine_inverse()
	attach.add_child(cap_space)

	# Nivel 2: hojas y una florecilla sobre el sombrero (delante, a la vista).
	_deco_level2 = Node3D.new()
	cap_space.add_child(_deco_level2)
	var leaves := [[-28.0, 30.0, 0.3], [-58.0, 22.0, 1.4], [-6.0, 42.0, 2.3]]
	for spec in leaves:
		var leaf := Props.sphere(0.075, Color("6fae4f"))
		_deco_level2.add_child(_on_cap(leaf, spec[0], spec[1], -0.008, Vector3(1.7, 0.35, 0.8), spec[2]))
	var flower := Node3D.new()
	for i in 5:
		var angle := TAU * i / 5.0
		flower.add_child(_ellipsoid(0.03, Color("ffd1e8"), Vector3(cos(angle) * 0.036, 0, sin(angle) * 0.036), Vector3(1, 0.4, 1)))
	flower.add_child(_ellipsoid(0.021, GOLD, Vector3(0, 0.01, 0), Vector3.ONE, 0.5))
	_deco_level2.add_child(_on_cap(flower, -38.0, 30.0, -0.022, Vector3.ONE, 0.0))

	# Nivel 3: hongos mágicos violetas que brillan.
	_deco_level3 = Node3D.new()
	cap_space.add_child(_deco_level3)
	for spec in [[20.0, 30.0, 0.4], [55.0, 44.0, 0.3], [-10.0, 22.0, 0.26]]:
		_deco_level3.add_child(_on_cap(Props.mushroom(PURPLE, spec[2]), spec[0], spec[1], -0.02, Vector3.ONE, 0.0))
	var glow := _ellipsoid(0.034, PURPLE, Vector3.ZERO, Vector3.ONE, 1.6)
	_deco_level3.add_child(_on_cap(glow, 35.0, 18.0, -0.11, Vector3.ONE, 0.0))


## Punto de la cúpula y su normal en el espacio del .glb. Ángulos como en
## create_amanita.py: azimut desde +X de Blender (-90 = delante), polar desde arriba.
func _cap_point(azimuth_deg: float, polar_deg: float) -> Array:
	var theta := deg_to_rad(azimuth_deg)
	var phi := deg_to_rad(polar_deg)
	var c := cos(phi)
	var rn := sin(phi)
	var h := CAP_Z0 + CAP_C * pow(c, CAP_ROUND)
	# Blender (x, y, z) -> glTF (x, z, -y)
	var p := Vector3(CAP_A * rn * cos(theta), h, -CAP_B * rn * sin(theta))
	var n := Vector3(p.x / (CAP_A * CAP_A), (h - CAP_Z0) / (CAP_C * CAP_C), p.z / (CAP_B * CAP_B)).normalized()
	return [p, n]


func _on_cap(node: Node3D, azimuth_deg: float, polar_deg: float, sink: float, axis_scale: Vector3, spin: float) -> Node3D:
	var point := _cap_point(azimuth_deg, polar_deg)
	var surface: Vector3 = point[0]
	var up: Vector3 = point[1]
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var side := up.cross(ref).normalized()
	var fwd := side.cross(up).normalized()
	var basis := Basis(side, up, fwd) * Basis(Vector3.UP, spin) * Basis.from_scale(axis_scale)
	node.transform = Transform3D(basis, surface - up * sink)
	return node


func _ellipsoid(radius: float, color: Color, pos: Vector3, axis_scale: Vector3, emission := 0.0) -> MeshInstance3D:
	var node := Props.sphere(radius, color, pos, emission)
	node.scale = axis_scale
	return node


# --- Progresión visual ----------------------------------------------------------

## 1 = Inicial, 2 = Mejorado (hojas y flor), 3 = Avanzado (hongos mágicos).
func set_level(level: int) -> void:
	_level = clampi(level, 1, 3)
	if _deco_level2:
		_deco_level2.visible = _level >= 2
	if _deco_level3:
		_deco_level3.visible = _level >= 3


func get_level() -> int:
	return _level


# --- Animación ------------------------------------------------------------------

func play_pickup() -> void:
	if not _play_clip("pickup"):
		_squash = maxf(_squash, 0.6)


func play_deliver() -> void:
	if not _play_clip("deliver"):
		_lean = 1.0


func play_celebrate() -> void:
	if not _play_clip("celebrate"):
		_celebrate = 1.0


## Llamar cada fotograma. speed01: 0 parado, 1 a velocidad máxima.
func animate(delta: float, speed01: float) -> void:
	if _anim:
		_animate_clips(speed01)
		return
	_time += delta
	_walk_amount = lerpf(_walk_amount, clampf(speed01, 0.0, 1.0), minf(1.0, delta * 10.0))
	_walk_time += delta * 13.0 * _walk_amount
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	_lean = move_toward(_lean, 0.0, delta * 5.0)
	_celebrate = move_toward(_celebrate, 0.0, delta * 1.4)

	var walk := _walk_amount
	var step := sin(_walk_time)
	var breathe := sin(_time * 2.4)

	# Salto de celebración: sube, gira una vuelta y levanta los brazos.
	var jump := 0.0
	var spin := 0.0
	var cheer := 0.0
	if _celebrate > 0.0:
		var t := 1.0 - _celebrate
		jump = sin(clampf(t * 2.0, 0.0, 1.0) * PI) * 0.42
		spin = smoothstep(0.0, 0.5, t) * TAU
		cheer = sin(clampf(t * 1.25, 0.0, 1.0) * PI)
	var bow := sin(_lean * PI)
	var sq := _squash * sin(_squash * PI)

	_body.position.y = absf(step) * 0.05 * walk + jump
	_body.rotation.y = spin
	_body.scale = Vector3(1.0 + sq * 0.1, 1.0 + breathe * 0.012 * (1.0 - walk) - sq * 0.13, 1.0 + sq * 0.1)

	if _skeleton == null:
		return
	# Rotaciones en el espacio del .glb (delante = +Z): +X inclina hacia delante.
	var pelvis := Quaternion.from_euler(Vector3(0.1 * walk + 0.34 * bow, 0.0, step * 0.06 * walk))
	_pose("Pelvis", pelvis)
	_pose("Spine", Quaternion.from_euler(Vector3(breathe * 0.015 * (1.0 - walk), 0.0, -step * 0.03 * walk)))
	_pose("Head", Quaternion.from_euler(Vector3(-HEAD_LOOK_UP - 0.05 * walk - 0.08 * cheer + 0.1 * bow, 0.0, 0.0)))
	# El sombrero se bambolea un poco por detrás del cuerpo.
	_pose("Cap", Quaternion.from_euler(Vector3(-CAP_TILT - 0.04 * walk + sin(_time * 1.3) * 0.015, 0.0,
		-step * 0.06 * walk + sin(_time * 1.7) * 0.02)))
	# Piernas: balanceo contra la cadera, para que no se inclinen con ella.
	var swing := step * 0.6 * walk
	var leg_l := pelvis.inverse() * Quaternion(Vector3.RIGHT, swing)
	var leg_r := pelvis.inverse() * Quaternion(Vector3.RIGHT, -swing)
	_pose("Leg_L", leg_l)
	_pose("Leg_R", leg_r)
	# Pies casi planos: deshacen casi todo el giro de la pierna.
	_pose("Foot_L", (pelvis * leg_l).inverse() * Quaternion(Vector3.RIGHT, swing * 0.25))
	_pose("Foot_R", (pelvis * leg_r).inverse() * Quaternion(Vector3.RIGHT, -swing * 0.25))
	# Brazos: contrarios a las piernas; adelante al entregar o cosechar, arriba al celebrar.
	var arm_forward := -1.1 * bow - 0.6 * sq - (0.35 if carrying else 0.0) * walk
	var arm_swing := step * 0.45 * walk
	var raise := 1.05 * cheer + 0.08 * breathe * (1.0 - walk)
	_pose("Arm_L", Quaternion.from_euler(Vector3(arm_forward - arm_swing, 0.0, raise)))
	_pose("Arm_R", Quaternion.from_euler(Vector3(arm_forward + arm_swing, 0.0, -raise)))


## Gira un hueso con una rotación dada en el espacio del modelo, sobre su reposo.
func _pose(bone: String, model_rotation: Quaternion) -> void:
	var idx: int = _bones.get(bone, -1)
	if idx < 0:
		return
	var g: Quaternion = _rest_global[idx]
	var r: Quaternion = _rest_local[idx]
	_skeleton.set_bone_pose_rotation(idx, r * (g.inverse() * model_rotation * g))


# --- Animaciones del .glb (si las trae) -------------------------------------------

func _animate_clips(speed01: float) -> void:
	if _anim_one_shot != "":
		return
	var wanted := "idle"
	if speed01 > 0.1:
		wanted = "carry" if carrying and _find_clip("carry") != "" else "walk"
	var clip := _find_clip(wanted)
	if clip != "" and _anim.current_animation != clip:
		_anim.play(clip, 0.15)


func _find_clip(key: String) -> String:
	if _anim == null:
		return ""
	for anim_name in _anim.get_animation_list():
		if String(anim_name).to_lower() in ANIM_NAMES[key]:
			return anim_name
	return ""


func _play_clip(key: String) -> bool:
	var clip := _find_clip(key)
	if clip == "":
		return false
	_anim_one_shot = clip
	_anim.play(clip, 0.1)
	return true
