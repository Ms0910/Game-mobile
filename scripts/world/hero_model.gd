class_name HeroModel
extends Node3D
## Modelo del protagonista (Meshy AI, optimizado para móvil: ~30k triángulos y
## texturas de 1024 px). Cuál se usa lo dice CURRENT; los demás de MODELS se quedan
## en el proyecto para poder volver a ellos cambiando esa línea.
##
## Animación, con la misma interfaz que SpiritModel (set_level, animate, play_pickup,
## play_deliver, play_celebrate):
## - Si el modelo tiene esqueleto y animaciones (las de ANIMATIONS, o clips dentro del
##   archivo cuyos nombres encajan con ANIM_NAMES), se reproducen esas: reposo,
##   caminar, correr y saltar al celebrar.
## - Lo que no tenga clip se anima por código moviendo el cuerpo entero: rebote al
##   andar, contoneo, reverencia al entregar, aplastamiento al cosechar y salto con
##   giro al celebrar. Los modelos sin esqueleto (los .glb) usan solo esto.
##
## Ejes: dentro del modelo «delante» es +Z; este nodo lo gira media vuelta para que
## mire a -Z, como SpiritModel y el resto del juego.

## Modelos disponibles para el protagonista.
const MODELS := {
	## Personaje en T-pose riggeado en Mixamo (art/personaje_tpose/), con animaciones.
	"mixamo": "res://assets/models/personaje/personaje_mixamo.fbx",
	## Muñeco base (Meshy «Character Turnaround Study»), sin esqueleto.
	"base": "res://assets/models/protagonista_base.glb",
	## Amanita, el Espíritu del Hongo, sin esqueleto.
	"amanita": "res://assets/models/amanita_meshy.glb",
}
## Modelo en uso. Para volver a los anteriores: "base" o "amanita".
const CURRENT := "mixamo"
const MODEL_PATH: String = MODELS[CURRENT]
## Animaciones en archivos aparte (Mixamo, «Without Skin»), por modelo y papel.
## Mixamo llama «mixamo_com» a todos los clips: aquí se renombran por su papel.
const ANIMATIONS := {
	"mixamo": {
		"idle": "res://assets/models/personaje/idle.fbx",
		"walk": "res://assets/models/personaje/walking.fbx",
		"run": "res://assets/models/personaje/run.fbx",
		"celebrate": "res://assets/models/personaje/jump.fbx",
	},
}
## Papeles que se repiten en bucle (el resto se reproduce una vez).
const LOOPING := ["idle", "walk", "run", "carry"]
## Hueso de la cadera: se le quita el avance horizontal de las animaciones, porque
## quien mueve al personaje es el juego (si no, avanzaría y volvería a saltos).
const HIP_BONES := ["mixamorig_Hips", "Hips"]
## Hueso de la cabeza: los adornos de nivel lo siguen al animarse.
const HEAD_BONES := ["mixamorig_Head", "Head"]
## A partir de esta fracción de la velocidad máxima se corre en vez de caminar.
const RUN_FROM := 0.6
## Altura en el juego antes de la escala del jugador.
const HEIGHT := 1.2
## Altura donde empieza la pila de esporas (encima de la cabeza o el sombrero).
const STACK_HEIGHT := HEIGHT * 1.08
## Fracción de la altura a partir de la que se mide la cabeza o el sombrero (por
## encima de los brazos de un modelo en T-pose).
const TOP_PART := 0.72
## Los adornos de progresión se diseñaron para un modelo de 1 m mostrado a 1.2 m.
const DECO_SCALE := HEIGHT

## Nombres de clip aceptados por papel (sin distinguir mayúsculas; basta con que el
## nombre del clip contenga una de estas palabras).
const ANIM_NAMES := {
	"idle": ["idle", "reposo"],
	"walk": ["walk", "caminar"],
	"run": ["run", "correr"],
	"carry": ["carry", "transportar"],
	"pickup": ["pickup", "harvest", "cosechar"],
	"deliver": ["deliver", "entregar"],
	"celebrate": ["celebrate", "celebrar", "cheer", "dance", "jump"],
}

const PURPLE := Color("9b7bff")
const GOLD := Color("f5d76e")

var carrying := false

var _body: Node3D
var _model: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _anim_one_shot := ""
var _deco_level2: Node3D
var _deco_level3: Node3D
var _time := 0.0
var _walk_time := 0.0
var _walk_amount := 0.0
var _squash := 0.0
var _lean := 0.0
var _celebrate := 0.0
var _level := 1
## Vértices y normales de la malla, en el espacio de _body (para colocar adornos).
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _cap_radius := 0.4


## true si el .glb está en el proyecto.
static func is_available() -> bool:
	return ResourceLoader.exists(MODEL_PATH)


## Crea el modelo; devuelve null si el .glb no existe o no se puede cargar.
static func create() -> HeroModel:
	if not is_available():
		return null
	var scene := load(MODEL_PATH) as PackedScene
	if scene == null:
		push_warning("No se pudo cargar %s; se usa el modelo provisional." % MODEL_PATH)
		return null
	var model := HeroModel.new()
	model._build(scene.instantiate() as Node3D)
	return model


func _build(glb: Node3D) -> void:
	add_child(Props.disc(0.4, Color(0, 0, 0, 0.35), 0.015, 0.0, true))
	_body = Node3D.new()
	add_child(_body)
	_model = glb
	_body.add_child(_model)

	# Escala a HEIGHT, pies en y = 0, centrado en x/z y mirando a -Z.
	var aabb := _local_aabb(_model)
	var s := HEIGHT / aabb.size.y if aabb.size.y > 0.001 else 1.0
	var center := aabb.get_center()
	_model.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * s), Vector3.ZERO)
	_model.position = -(_model.transform.basis * Vector3(center.x, aabb.position.y, center.z))

	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null

	_collect_points()
	_cap_radius = _top_radius()
	_build_decorations()

	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_load_animations()
	if _anim and _anim.get_animation_list().is_empty():
		_anim = null
	if _anim:
		_anim.animation_finished.connect(func(_name): _anim_one_shot = "")
	set_level(1)


## Añade al AnimationPlayer del modelo las animaciones de ANIMATIONS[CURRENT], cada
## una con el nombre de su papel, en bucle si toca y sin avance horizontal.
func _load_animations() -> void:
	var files: Dictionary = ANIMATIONS.get(CURRENT, {})
	if files.is_empty() or _skeleton == null:
		return
	if _anim == null:
		_anim = AnimationPlayer.new()
		_model.add_child(_anim)
	var library := AnimationLibrary.new()
	for role in files:
		var scene := load(files[role]) as PackedScene
		if scene == null:
			push_warning("No se pudo cargar la animación %s" % files[role])
			continue
		var source := scene.instantiate()
		var player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player and not player.get_animation_list().is_empty():
			var clip := player.get_animation(player.get_animation_list()[0]).duplicate(true) as Animation
			clip.loop_mode = Animation.LOOP_LINEAR if role in LOOPING else Animation.LOOP_NONE
			_strip_root_motion(clip)
			library.add_animation(role, clip)
		source.free()
	# Los clips apuntan a «Skeleton3D:hueso» desde la raíz del modelo, que es el padre
	# del AnimationPlayer (su root_node por defecto, «..»).
	if _anim.has_animation_library(""):
		_anim.remove_animation_library("")
	_anim.add_animation_library("", library)


## Deja fija la posición horizontal de la cadera (conserva el sube y baja).
func _strip_root_motion(clip: Animation) -> void:
	for t in clip.get_track_count():
		if clip.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var bone := String(clip.track_get_path(t)).get_slice(":", 1)
		if not bone in HIP_BONES or clip.track_get_key_count(t) == 0:
			continue
		var start: Vector3 = clip.track_get_key_value(t, 0)
		for k in clip.track_get_key_count(t):
			var v: Vector3 = clip.track_get_key_value(t, k)
			clip.track_set_key_value(t, k, Vector3(start.x, v.y, start.z))


## Radio en planta de la parte alta del modelo (el sombrero de Amanita o la cabeza),
## donde se colocan los adornos. No vale el ancho total: incluiría los brazos.
func _top_radius() -> float:
	var radius := 0.0
	for p in _points:
		if p.y > HEIGHT * TOP_PART:
			radius = maxf(radius, Vector2(p.x, p.z).length())
	return radius if radius > 0.01 else HEIGHT * 0.3


## Caja que envuelve todas las mallas, en el espacio de `root` (sin estar en el árbol).
func _local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mi in _meshes(root):
		var box := _xform_to(root, mi) * mi.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


func _meshes(root: Node3D) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		result.append(node as MeshInstance3D)
	return result


## Transformación de `node` a `root` (sin estar en el árbol).
func _xform_to(root: Node3D, node: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var n: Node = node
	while n != root and n is Node3D:
		xform = (n as Node3D).transform * xform
		n = n.get_parent()
	return xform


func _collect_points() -> void:
	for mi in _meshes(_model):
		if mi.mesh == null:
			continue
		var xform := _model.transform * _xform_to(_model, mi)
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in verts.size():
				_points.append(xform * verts[i])
				_normals.append((xform.basis * (norms[i] if i < norms.size() else Vector3.UP)).normalized())


# --- Adornos de progresión (sobre el sombrero) -------------------------------------

func _build_decorations() -> void:
	if _points.is_empty():
		return
	# Nivel 2: hojas y una florecilla sobre el sombrero (delante, a la vista).
	_deco_level2 = Node3D.new()
	_body.add_child(_deco_level2)
	for spec in [[-28.0, 0.5, 0.3], [-58.0, 0.38, 1.4], [-6.0, 0.66, 2.3]]:
		var leaf := Props.sphere(0.075, Color("6fae4f"))
		_deco_level2.add_child(_on_cap(leaf, spec[0], spec[1], -0.008, Vector3(1.7, 0.35, 0.8), spec[2]))
	var flower := Node3D.new()
	for i in 5:
		var angle := TAU * i / 5.0
		flower.add_child(_ellipsoid(0.03, Color("ffd1e8"), Vector3(cos(angle) * 0.036, 0, sin(angle) * 0.036), Vector3(1, 0.4, 1)))
	flower.add_child(_ellipsoid(0.021, GOLD, Vector3(0, 0.01, 0), Vector3.ONE, 0.5))
	_deco_level2.add_child(_on_cap(flower, -38.0, 0.5, -0.022, Vector3.ONE, 0.0))

	# Nivel 3: hongos mágicos violetas que brillan.
	_deco_level3 = Node3D.new()
	_body.add_child(_deco_level3)
	for spec in [[20.0, 0.5, 0.4], [55.0, 0.7, 0.3], [-10.0, 0.37, 0.26]]:
		_deco_level3.add_child(_on_cap(Props.mushroom(PURPLE, spec[2]), spec[0], spec[1], -0.02, Vector3.ONE, 0.0))
	var glow := _ellipsoid(0.034, PURPLE, Vector3.ZERO, Vector3.ONE, 1.6)
	_deco_level3.add_child(_on_cap(glow, 35.0, 0.31, -0.11, Vector3.ONE, 0.0))

	_follow_head([_deco_level2, _deco_level3])


## Con esqueleto, cuelga los adornos (colocados en el espacio de _body, en reposo) del
## hueso de la cabeza, para que la sigan cuando se mueve con las animaciones.
func _follow_head(nodes: Array) -> void:
	if _skeleton == null:
		return
	var head := -1
	for bone_name in HEAD_BONES:
		head = _skeleton.find_bone(bone_name)
		if head >= 0:
			break
	if head < 0:
		return
	var attach := BoneAttachment3D.new()
	attach.bone_name = _skeleton.get_bone_name(head)
	_skeleton.add_child(attach)
	# Del espacio de _body al del hueso en reposo.
	var body_from_bone := _model.transform * _xform_to(_model, _skeleton) * _skeleton.get_bone_global_rest(head)
	var holder := Node3D.new()
	holder.transform = body_from_bone.affine_inverse()
	attach.add_child(holder)
	for node in nodes:
		node.reparent(holder, false)


## Punto más alto de la malla (el sombrero) sobre una posición en planta, y su normal.
## azimuth_deg: -90 = delante, 0 = derecha del personaje; radius01: 0 centro, 1 borde.
func _cap_point(azimuth_deg: float, radius01: float) -> Array:
	var theta := deg_to_rad(azimuth_deg)
	var r := radius01 * _cap_radius
	# Delante es -Z en el espacio de _body.
	var target := Vector2(-r * cos(theta), r * sin(theta))
	var search := _cap_radius * 0.08
	var best := -1
	for i in _points.size():
		var p := _points[i]
		if Vector2(p.x, p.z).distance_to(target) < search and (best < 0 or p.y > _points[best].y):
			best = i
	if best < 0:
		return [Vector3(target.x, HEIGHT, target.y), Vector3.UP]
	return [_points[best], _normals[best]]


func _on_cap(node: Node3D, azimuth_deg: float, radius01: float, sink: float, axis_scale: Vector3, spin: float) -> Node3D:
	var point := _cap_point(azimuth_deg, radius01)
	var surface: Vector3 = point[0]
	var up: Vector3 = point[1]
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var side := up.cross(ref).normalized()
	var fwd := side.cross(up).normalized()
	var basis := Basis(side, up, fwd) * Basis(Vector3.UP, spin) * Basis.from_scale(axis_scale * DECO_SCALE)
	node.transform = Transform3D(basis, surface - up * sink * DECO_SCALE)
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
	# Con clips, el esqueleto hace el reposo y la marcha; el cuerpo entero solo añade
	# lo que no tenga clip (reverencia, aplastamiento, salto con giro).
	var clips := _anim != null
	if clips:
		_animate_clips(speed01)
	_time += delta
	_walk_amount = lerpf(_walk_amount, clampf(speed01, 0.0, 1.0), minf(1.0, delta * 10.0))
	_walk_time += delta * 13.0 * _walk_amount
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	_lean = move_toward(_lean, 0.0, delta * 5.0)
	_celebrate = move_toward(_celebrate, 0.0, delta * 1.4)

	var walk := 0.0 if clips else _walk_amount
	var step := sin(_walk_time)
	var breathe := 0.0 if clips else sin(_time * 2.4)

	# Salto de celebración: sube y gira una vuelta.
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

	# El cuerpo gira sobre los pies (y = 0). Delante es -Z: inclinarse hacia delante
	# es girar en -X.
	_body.position.y = absf(step) * 0.06 * walk + jump
	var lean_x := -0.1 * walk - 0.35 * bow + (0.05 if carrying else 0.0) * walk + 0.08 * cheer
	var sway := 0.0 if clips else sin(_time * 1.6) * 0.015 * (1.0 - walk)
	var waddle := step * 0.09 * walk + sway
	_body.rotation = Vector3(lean_x, spin + step * 0.06 * walk, waddle)
	_body.scale = Vector3(1.0 + sq * 0.1 + cheer * 0.04, 1.0 + breathe * 0.015 * (1.0 - walk) - sq * 0.13, 1.0 + sq * 0.1 + cheer * 0.04)


# --- Animaciones con esqueleto (si el modelo las tiene) ----------------------------

func _animate_clips(speed01: float) -> void:
	var moving := speed01 > 0.1
	# Moverse corta un clip de una vez (por ejemplo, el salto de celebrar).
	if _anim_one_shot != "" and not moving:
		return
	_anim_one_shot = ""
	var wanted := "idle"
	if moving:
		if carrying and _find_clip("carry") != "":
			wanted = "carry"
		elif speed01 >= RUN_FROM and _find_clip("run") != "":
			wanted = "run"
		else:
			wanted = "walk"
	var clip := _find_clip(wanted)
	if clip == "":
		clip = _find_clip("walk") if moving else ""
	if clip != "" and _anim.current_animation != clip:
		_anim.play(clip, 0.2)


func _find_clip(key: String) -> String:
	if _anim == null:
		return ""
	for anim_name in _anim.get_animation_list():
		var lower := String(anim_name).to_lower()
		for word in ANIM_NAMES[key]:
			if lower.contains(word):
				return anim_name
	return ""


func _play_clip(key: String) -> bool:
	var clip := _find_clip(key)
	if clip == "":
		return false
	_anim_one_shot = clip
	_anim.play(clip, 0.1)
	return true
