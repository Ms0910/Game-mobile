class_name AdultModel
extends HeroModel
## Protagonista adulto (HeroModel.CURRENT = "adulto"): mismo manejo que HeroModel, con otros
## modelos. Los construye art/adulto/crear_adulto.gd a partir de MakeHuman (CC0), ya vestidos.
##
## - Un cuerpo por complexión y constitución (BODIES), cada uno con su esqueleto. Cambiar de cuerpo
##   es cambiar de escena y volver a poner lo que llevaba: peinado, barba, cara y colores.
## - Los rasgos de la cara (ojos, nariz, boca, orejas y parpadeo) son formas de mezcla de la malla;
##   las cejas, las pecas, la sombra de la barba, la cicatriz y la marca del micelio las pinta
##   piel_adulta.gdshader.
## - La mirada, las manos y el alcance de los brazos los pone HeroGestures encima de los clips.
## - Correr lo hace HeroRun, en lugar del clip: cada cuerpo a su manera.
## - Saltar lo hace HeroJump, también en guardia o atacando.
## - Nadar lo hace HeroSwim, a crol o a flote.
## - Recoger cosas del suelo lo hace HeroPickup, antes de los gestos.
## - La cara la mueve HeroFace, y el faldón y el pelo recogido, HeroSprings.
## - Los clips de Mixamo se pasan a este esqueleto (_adapt_clip), que tiene todos los dedos.

const BODIES := {
	"masculino": {"normal": "hombre", "grande": "hombre_grande"},
	"femenino": {"normal": "mujer", "grande": "mujer_grande"},
}
const BODY_PATH := "res://assets/models/adulto/%s.scn"
const HAIR_PATH := "res://assets/models/adulto/pelo/%s_%s.res"
const SOLID_SHADER := "res://assets/shaders/pelo_macizo.gdshader"
## Los peinados macizos (Meshy, art/adulto/pelo_meshy.gd) traen su material, con sus texturas.
const SOLID := "Macizo"
## Movimiento de las puntas: un muelle que sigue a la cabeza. Vueltas por segundo, freno (1 = sin
## rebote), cuánto notan los cambios de velocidad, roce con el aire y lo más que se apartan, en metros.
const SWAY_RATE := 1.8
const SWAY_DAMPING := 0.45
const SWAY_GAIN := 0.05
const SWAY_DRAG := 0.002
const SWAY_MAX := 0.022
const ADULT_BEARD_PATH := "res://assets/models/adulto/barba/%s_%s.res"
## Altura de cada complexión respecto a HEIGHT (la constitución grande crece BUILD_HEIGHT).
const BODY_HEIGHT := {"masculino": 1.0, "femenino": 0.95}
## Altura de la cadera en los clips de Mixamo, de pie.
const CLIP_HIPS := 0.00812
## Parte del giro de los dedos de los clips que se conserva.
const CURL := 0.5
## Cuánto se separan los brazos del cuerpo (HeroPose.arm_out), en grados.
const ARMS_OUT := {"masculino": 2.0, "femenino": 4.0}
## Quieto, lo que cae la muñeca hacia la palma (HeroPose.wrist_rest), en grados.
const WRIST_REST := 6.0
## Fracción de la velocidad máxima hasta la que sigue corriendo al frenar, y segundos sin avanzar para darse por parado.
const RUN_OUT := 0.3
const HALT := 0.15
## Hombros: los clips giran la clavícula del rig de Mixamo, que es más corta; en el adulto los hombros
## caían y se iban hacia delante. Se dejan en la postura de la malla, algo más atrás y, los de la mujer,
## más altos (en grados; al hombre le quedarían cuadrados), con esta parte del movimiento de cada clip.
const SHOULDER_UP := {"masculino": 1.0, "femenino": 4.0}
const SHOULDER_BACK := 5.0
const SHOULDER_KEEP := 0.5
## Espalda erguida (HeroPose.posture): el pecho y el cuello atrás; la cabeza lo compensa.
const POSTURE := {"Spine1": -2.0, "Spine2": -4.0, "Neck": -4.0, "Head": 8.0}
## Cejas: [grosor, arco, altura, caída de la punta] sobre las del cuerpo (uniforms de la piel).
const BROWS := {
	"naturales": [1.0, 1.0, 0.0, 0.0085],
	"rectas": [1.05, 0.1, -0.0010, 0.0035],
	"arqueadas": [0.85, 2.1, 0.0005, 0.0125],
	"gruesas": [1.55, 1.0, -0.0005, 0.0080],
	"finas": [0.52, 1.3, 0.0010, 0.0090],
	"elfo": [0.75, 0.3, -0.0015, -0.0060],
	"ninguna": [0.0, 1.0, 0.0, 0.0085],
}
## Sombra de barba en la piel por estilo (debajo de los mechones, para que no se vea el corte).
const STUBBLE := {"ninguna": 0.0, "sombra": 1.0, "bigote": 0.35, "perilla": 0.45, "corta": 0.9,
	"completa": 0.9, "larga": 0.9, "mago": 0.9}
## Cuánto crece la marca del micelio desde la mano, y la cicatriz.
const MARKS := {"ninguna": 0.0, "leve": 0.42, "extendida": 1.0}
const SCARS := {"ninguna": 0.0, "ceja": 1.0}
## Holgura de la túnica sobre el muslo doblado, en metros.
const THIGH_ROOM := 0.008
## Cuero cabelludo pintado bajo el pelo.
const SCALP := 0.9

## Equipo que se ve: la armadura es de cada cuerpo (art/adulto/ropa_meshy.gd); las armas, las mismas para todos.
const ARMOR_PATH := "res://assets/models/equipo/%s_%s.res"
const WEAPON_PATH := "res://assets/models/equipo/%s.glb"
## Otros seres con los mismos huesos (art/adulto/esqueleto_meshy.gd): su cuerpo, que tapa este, y su arco.
const BEING_PATH := "res://assets/models/enemigos/%s.res"
## Cómo lleva el cuerpo un muerto mientras tira con el arco (HeroCombat.bow_body), y cuánto le tiembla el pulso.
const UNDEAD_BOW := {"crouch": Vector2(0.02, 0.05), "sway": 0.055, "roll": 7.0, "width": 0.12, "stance": Vector2(0.06, 0.15)}
const UNDEAD_SHAKY := 7.0
## Cómo se lleva cada arma: en una mano («Left», «Right») o a la espalda (""), y entonces dónde va la
## empuñadura (m: de lado, sobre el hombro y separada de la espalda) y su giro (grados).
const CARRY := {
	"espada": {"hand": "", "at": Vector3(-0.17, 0.14, 0.035), "turn": 210.0},
	"arco": {"hand": "", "at": Vector3(-0.02, -0.17, 0.035), "turn": 28.0},
	"varita": {"hand": "Right"},
}
## Hasta dónde llega la espalda sin armadura (z, en el esqueleto).
const BARE_BACK := {"masculino": -0.10, "femenino": -0.10}
## Lo que se coge con la mano: cuánto se separa de los nudillos hacia la palma y hacia los dedos (m), y
## lo que se inclina hacia delante.
const GRIP := Vector2(0.032, 0.004)
const GRIP_TILT := 0.35
## Dónde se coge cada arma respecto a su origen, con los nudillos hacia +X: la espada, con la derecha junto a la
## guarda; el arco, con la cuerda hacia quien tira. Y lo que se cruza en la palma, si no es GRIP_TILT.
const HANDLE := {
	"espada": Transform3D(Basis.IDENTITY, Vector3(0, -0.07, 0)),
	"arco": Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3.ZERO),
	"varita": Transform3D.IDENTITY,
}
## Lo que tarda el arma en acabar de colocarse en la mano o en la espalda al cambiar de sitio (s).
const WEAPON_TURN := 0.16
const HANDLE_TILT := {"espada": 0.2, "arco": 0.12, "varita": 0.9}
## La espada llena la mano: lo que se separa de los nudillos la palma del mango y lo que baja hacia la muñeca, con una
## mano de SWORD_HAND de largo (m, de la muñeca al nudillo del corazón); con otra, en proporción. Y medio grueso del mango.
const SWORD_GRIP := Vector2(0.0175, -0.022)
const SWORD_HAND := 0.113
const SWORD_HALF := 0.0155

static var _libraries := {}

var _beard_mesh: MeshInstance3D
## Material de la barba puesta, si es maciza.
var _solid_beard: ShaderMaterial
var _gestures: HeroGestures
var _springs: HeroSprings
## Expresión de la cara, y lo que se lleva corriendo (cansa y se abre la boca).
var expression := HeroFace.new()
var _effort := 0.0
var _calm := ""
## Lo que mira, para que lo siga mirando al cambiar de cuerpo.
var _look: Variant = null
## Punta imaginaria del pelo: lo que se aparta de su sitio, su velocidad, y dónde
## estaba la cabeza y a qué velocidad iba.
var _sway := Vector3.ZERO
var _sway_speed := Vector3.ZERO
var _sway_from := Vector3.INF
var _hair_tip := Vector3.ZERO
var _head_speed := Vector3.ZERO
var _eye_material: ShaderMaterial
## El del peinado puesto (null si no lleva).
var _solid_material: ShaderMaterial
var _cloth: ShaderMaterial
## Medidas del cuerpo puesto (ojo, boca, cabeza, alto) y lo que se corre la cabeza respecto a la del
## cuerpo normal, para el que están hechos el pelo y la barba.
var _sizes := {}
var _head_move := Vector3.ZERO
var _face_point := Vector3.ZERO
var _hair_tint := DEFAULT_HAIR_COLOR
## Lo que lleva puesto (hueco → modelo) y sus nodos.
var _gear := {}
var _looks := {}
## Casco, capa, colgante… (null si no lleva nada de eso) y el pelo entero, por si lo tapa un casco.
var _extras: HeroGear
## Qué ser es (BEING_PATH), si no es una persona.
var _being := ""
var _strands: MeshInstance3D
var _full_hair: ArrayMesh
## [peinado, casco, cuerpo] → el peinado sin lo que tapa ese casco.
static var _covered_hair := {}
var _gear_nodes: Array[Node] = []
var _run: HeroRun
var _undead: HeroUndead
## Alguien lo mueve por el mundo (travel), y segundos que lleva queriendo andar sin avanzar.
var _driven := false
var _halted := HALT
var _combat: HeroCombat
var _react: HeroReact
var _pickup: HeroPickup
var _dodge: HeroDodge
var _jump: HeroJump
var _swim: HeroSwim
## El arma a la vista, el hueso que la lleva y, si es el arco, su cuerda.
var _weapon: Node3D
var _weapon_hold: BoneAttachment3D
## Dónde va el arma en el hueso que la lleva, si está en la mano, de dónde viene al cambiar de sitio y desde cuándo (s).
var _weapon_place := Transform3D.IDENTITY
var _weapon_drawn := false
var _weapon_from := Transform3D.IDENTITY
var _weapon_since := INF
var _bow: Bow
var _scale := 1.0


## El cuerpo con el que se va a hacer, para no hacer antes el de por defecto.
func _start_as(look: Dictionary) -> void:
	var style: String = look.get("cuerpo", _body_style)
	var build: String = look.get("constitucion", _body_build)
	if BODIES.has(style) and BODIES[style].has(build):
		_body_style = style
		_body_build = build


func _build(scene: Node3D) -> void:
	scene.free()
	_body = Node3D.new()
	add_child(_body)
	_hair_name = DEFAULT_HAIR
	_face = DEFAULT_FACE.duplicate()
	_use_body(_body_style, _body_build)


# --- Cuerpo ---------------------------------------------------------------------

## Pone la escena de ese cuerpo y le vuelve a poner todo lo que llevaba.
func _use_body(style: String, build: String) -> bool:
	var id: String = BODIES[style][build]
	var scene := _load_core(BODY_PATH % id)
	if scene == null:
		push_warning("Falta el cuerpo «%s»." % id)
		return false
	var clip := ""
	var at := 0.0
	if _anim and _anim.current_animation != "":
		clip = _anim.current_animation
		at = _anim.current_animation_position
	if _model:
		# Fuera ya: si se quedara hasta el final del fotograma, se verían los dos.
		_body.remove_child(_model)
		_let_go(_model)
	_body_style = style
	_body_build = build
	_hair = null
	_beard_mesh = null
	_model = scene.instantiate() as Node3D
	_body.add_child(_model)
	_skeleton = _model.get_node("Skeleton3D") as Skeleton3D
	_sizes = _model.get_meta("medidas")
	_scale = body_height() / (float(_sizes["alto"]) + _skeleton.position.y)
	_model.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * _scale), Vector3.ZERO)
	_setup_materials()
	_setup_head()
	_pose = HeroPose.new()
	_pose.name = "Pose"
	_pose.head_size = 1.0
	_pose.arm_out = ARMS_OUT[_body_style]
	_pose.right_extra = 0.0
	_pose.wrist_rest = WRIST_REST
	_pose.posture = POSTURE
	_skeleton.add_child(_pose)
	_run = HeroRun.new()
	_run.name = "Carrera"
	_run.style = HeroRun.STYLES[_body_style][_body_build]
	_skeleton.add_child(_run)
	_undead = HeroUndead.new()
	_undead.name = "Muerto"
	_skeleton.add_child(_undead)
	_combat = HeroCombat.new()
	_combat.name = "Combate"
	_skeleton.add_child(_combat)
	_combat.modification_processed.connect(_hold_weapon)
	_pickup = HeroPickup.new()
	_pickup.name = "Recoger"
	_pickup.style = HeroPickup.STYLES[_body_style]
	_skeleton.add_child(_pickup)
	_pickup.took.connect(func(): loot_taken.emit())
	_pickup.stashed.connect(func(): loot_stashed.emit())
	_dodge = HeroDodge.new()
	_dodge.name = "Esquiva"
	_skeleton.add_child(_dodge)
	_jump = HeroJump.new()
	_jump.name = "Salto"
	_skeleton.add_child(_jump)
	_swim = HeroSwim.new()
	_swim.name = "Nado"
	_skeleton.add_child(_swim)
	_swim.dipped.connect(func(at: Vector3): dipped.emit(at))
	_gestures = HeroGestures.new()
	_gestures.name = "Gestos"
	_skeleton.add_child(_gestures)
	_gestures.look(_look)
	_run.setup(_skeleton, _gestures)
	for side in ["Left", "Right"]:
		_run.shoulders[side] = _shoulder(side)
	_combat.setup(_gestures)
	_undead.setup(_skeleton, _gestures, _combat)
	_pickup.setup(_gestures, _combat)
	_dodge.setup(_gestures, _combat)
	_jump.setup(_gestures, _combat, _run)
	_swim.setup(_gestures)
	_combat.sword = SwordMoves.STYLES[_body_style]
	_combat.wand = WandMoves.STYLES[_body_style]
	_react = HeroReact.new()
	_react.name = "Golpes"
	_skeleton.add_child(_react)
	_react.setup(_gestures, _combat)
	_springs = HeroSprings.new()
	_springs.name = "Muelles"
	_skeleton.add_child(_springs)
	_springs.setup(_skeleton)
	if _cloth:
		_springs.modification_processed.connect(_clear_thighs)
	_anim = AnimationPlayer.new()
	_model.add_child(_anim)
	_anim.add_animation_library("", _library(id))
	_anim.animation_finished.connect(func(_name): _anim_one_shot = "")
	if clip != "":
		_anim.play(clip)
		_anim.seek(at, true)
	var face := _face
	_face = {}
	set_face(face)
	set_hair(_hair_name)
	set_skin_color(_skin_color)
	set_hair_color(_hair_tint)
	_gear_nodes.clear()
	if _being != "":
		become(_being)
	else:
		_dress()
	return true


## Copias de los materiales de la piel y los ojos (los de la malla los comparten todos).
func _setup_materials() -> void:
	var skin := _part("Cuerpo")
	_skin_material = skin.mesh.surface_get_material(0).duplicate()
	skin.set_surface_override_material(0, _skin_material)
	var eyes := _part("Ojos")
	_eye_material = eyes.mesh.surface_get_material(0).duplicate()
	eyes.set_surface_override_material(0, _eye_material)
	_cloth = null
	if not _skeleton.has_node("Tunica"):
		return
	var tunic := _part("Tunica")
	_cloth = tunic.mesh.surface_get_material(0).duplicate()
	tunic.set_surface_override_material(0, _cloth)
	_cloth.set_shader_parameter("thigh_size", _sizes["muslo"])
	_cloth.set_shader_parameter("thigh_room", THIGH_ROOM)
	_cloth.set_shader_parameter("belt_y", _sizes["cintura"])


## Dice a la ropa dónde han quedado los muslos, para que no la atraviesen (ropa.gdshader). Va después
## de los modificadores, con la postura definitiva de este fotograma.
func _clear_thighs() -> void:
	var from := PackedVector4Array()
	var to := PackedVector4Array()
	var out := PackedVector4Array()
	# Lo que se dobla el muslo se mide desde la vertical; nadando, desde el tronco, que va tumbado.
	var hips := _skeleton.find_bone("mixamorig_Hips")
	var trunk := (_skeleton.get_bone_global_pose(hips).basis * _skeleton.get_bone_global_rest(hips).basis.inverse() * Vector3.UP).normalized()
	trunk = Vector3.UP.slerp(trunk, _swim.weight)
	for side in ["Left", "Right"]:
		var thigh := _skeleton.find_bone("mixamorig_%sUpLeg" % side)
		var pose := _skeleton.get_bone_global_pose(thigh)
		var rest := _skeleton.get_bone_global_rest(thigh)
		var a := pose.origin
		var b := _skeleton.get_bone_global_pose(_skeleton.find_bone("mixamorig_%sLeg" % side)).origin
		var aside := pose.basis * rest.basis.inverse() * (Vector3.RIGHT if side == "Left" else Vector3.LEFT)
		from.append(Vector4(a.x, a.y, a.z, absf(rest.origin.x)))
		to.append(Vector4(b.x, b.y, b.z, smoothstep(0.1, 0.5, (a - b).normalized().angle_to(trunk))))
		out.append(Vector4(aside.x, aside.y, aside.z, 0.0))
	_cloth.set_shader_parameter("thigh_a", from)
	_cloth.set_shader_parameter("thigh_b", to)
	_cloth.set_shader_parameter("thigh_side", out)


func _part(part_name: String) -> MeshInstance3D:
	return _skeleton.get_node(part_name) as MeshInstance3D


func _skinned_mesh() -> MeshInstance3D:
	return _part("Cuerpo")


func _setup_head() -> void:
	var bone := _skeleton.find_bone(HEAD_BONES[0])
	_head = BoneAttachment3D.new()
	_head.name = "Cabeza"
	_head.bone_name = HEAD_BONES[0]
	_skeleton.add_child(_head)
	var rest := _skeleton.get_bone_global_rest(bone)
	# El pelo y la barba están hechos sobre el cuerpo normal de su complexión.
	_head_move = Vector3.ZERO
	if _body_build != "normal":
		var own := _load_core(BODY_PATH % BODIES[_body_style]["normal"]).instantiate()
		_head_move = _sizes["cabeza"] - own.get_meta("medidas")["cabeza"]
		own.free()
	var eye: Vector3 = _sizes["ojo"]
	var mouth: Vector3 = _sizes["boca"]
	_face_point = rest.affine_inverse() * Vector3(0, (eye.y * 2.0 + mouth.y) / 3.0, eye.z)
	# Donde caerían las puntas si el pelo fuera rígido: detrás y debajo de la cabeza.
	_hair_tip = rest.affine_inverse() * Vector3(0.0, eye.y - 0.22, -0.06)
	if _hair_material == null:
		# Guardan el color; cada peinado y cada barba traen su material, con sus texturas.
		_hair_material = ShaderMaterial.new()
		_hair_material.shader = load(SOLID_SHADER)
		_beard_material = _hair_material.duplicate()


func set_body(style: String) -> bool:
	if not BODIES.has(style):
		push_warning("No existe la complexión «%s» (hay: %s)." % [style, ", ".join(BODIES.keys())])
		return false
	return style == _body_style or _use_body(style, _body_build)


func set_build(build: String) -> bool:
	if not BUILD_HEIGHT.has(build):
		push_warning("No existe la constitución «%s» (hay: %s)." % [build, ", ".join(BUILD_HEIGHT.keys())])
		return false
	return build == _body_build or _use_body(_body_style, build)


func body_shape_weight(style: String, build: String = BodyShape.BUILDS[0]) -> float:
	return 1.0 if style == _body_style and build == _body_build else 0.0


## Altura del cuerpo puesto, de los pies a la coronilla.
func body_height() -> float:
	return HEIGHT * float(BODY_HEIGHT[_body_style]) * float(BUILD_HEIGHT[_body_build])


func face_center() -> Vector3:
	return _head.global_transform * _face_point if _head else global_position + Vector3(0, HEIGHT * 0.9, 0)


# --- Pelo y colores ---------------------------------------------------------------

## Quita una pieza (o un cuerpo entero). Le suelta antes los materiales: si se borra sin haberse dibujado nunca, el motor se
## quejaría de que ya no existen.
static func _let_go(piece: Node3D) -> void:
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false) + ([piece] if piece is MeshInstance3D else []):
		mesh.material_override = null
		for i in mesh.get_surface_override_material_count():
			mesh.set_surface_override_material(i, null)
	piece.queue_free()


func set_hair(hair_name: String) -> bool:
	if _hair:
		_let_go(_hair)
		_hair = null
	_solid_material = null
	_hair_name = ""
	_skin_material.set_shader_parameter("scalp", 0.0)
	if hair_name == "":
		return true
	if not HAIRS[CURRENT].has(hair_name):
		push_warning("No existe el peinado «%s»." % hair_name)
		return false
	_hair_name = hair_name
	if hair_name == "calvo":
		return true
	# Si el peinado no es de esta complexión (nada más cambiarla), se espera al que toque.
	# Los que caen sobre los hombros son de cada constitución; los demás, los del cuerpo normal.
	var path := HAIR_PATH % [BODIES[_body_style][_body_build], hair_name]
	var own := ResourceLoader.exists(path)
	if not own:
		path = HAIR_PATH % [BODIES[_body_style]["normal"], hair_name]
	if not ResourceLoader.exists(path):
		return true
	var mesh := load(path) as ArrayMesh
	_hair = Node3D.new()
	_hair.name = "Pelo"
	_skeleton.add_child(_hair)
	var strands := MeshInstance3D.new()
	strands.name = "Pelo_" + hair_name
	strands.mesh = mesh
	for i in mesh.get_surface_count():
		if mesh.surface_get_name(i) == SOLID:
			_solid_material = mesh.surface_get_material(i).duplicate()
			_solid_material.set_shader_parameter("hair_color", _hair_material.get_shader_parameter("hair_color"))
			strands.set_surface_override_material(i, _solid_material)
	_hair.add_child(strands)
	strands.skin = _springs.wear(_skeleton, _part("Cuerpo").skin if own else _head_skin(), mesh.get_meta("cadenas", []))
	strands.skeleton = NodePath("../..")
	_strands = strands
	_full_hair = mesh
	_cover_hair()
	# Con los lados rapados, solo una sombra.
	_skin_material.set_shader_parameter("scalp", mesh.get_meta("cuero", SCALP))
	_skin_material.set_shader_parameter("scalp_z", float(mesh.get_meta("centro_z")) + (0.0 if own else _head_move.z))
	return true


## Quita el pelo que quedaría dentro del casco.
func _cover_hair() -> void:
	if _hair == null or not is_instance_valid(_strands):
		return
	var covered := _extras != null and _extras.brim.is_valid()
	var own := ResourceLoader.exists(HAIR_PATH % [BODIES[_body_style][_body_build], _hair_name])
	var move := Vector3.ZERO if own else _head_move
	if not covered:
		_strands.mesh = _full_hair
		return
	# Recortarlo tarda: se guarda el de cada peinado con cada casco.
	var key := [_full_hair, _looks.get("cabeza", ""), BODIES[_body_style][_body_build]]
	if not _covered_hair.has(key):
		_covered_hair[key] = Forge.cut(_full_hair, func(v: Vector3) -> bool: return _extras.hides(v + move))
	_strands.mesh = _covered_hair[key]


## La piel del cuerpo para lo que está hecho sobre la cabeza del cuerpo normal, que en el grande está
## en otro sitio.
func _head_skin() -> Skin:
	var skin := _part("Cuerpo").skin
	if _head_move != Vector3.ZERO:
		skin = skin.duplicate()
		for i in skin.get_bind_count():
			skin.set_bind_pose(i, skin.get_bind_pose(i) * Transform3D(Basis.IDENTITY, _head_move))
	return skin


func animate(delta: float, speed01: float) -> void:
	# Disparando con el arco o la varita, las piernas no llevan clip (HeroStride): el cuerpo parte del reposo.
	_combat.stride.travel = travel
	_jump.step(delta)
	_combat.leaping = _jump.is_leaping()
	_combat.stride.airborne = _jump.is_airborne()
	_clip_blend = 0.35 if _combat.stride.weight > 0.0 else 0.2
	# Al saltar parado no echa a andar hasta que pisa.
	var gait := 0.0 if _combat.is_striding() or _jump.is_hopping() or _undead.on else _gait(delta, speed01)
	_undead.travel = travel
	_undead.aiming = _combat.is_striding()
	super(delta, gait)
	_run.travel = travel
	_dodge.travel = travel
	_swim.travel = travel
	# Al soltar, aún da los pasos que le quedan mientras frena.
	# Nadando corre igual, aunque no se vea: así al hacer pie ya lleva el paso.
	_run.on = not _undead.on and (_jump.is_leaping() or (not _combat.is_striding() and not _jump.is_hopping() and (gait >= RUN_FROM or (_run.on and speed01 > RUN_OUT))))
	_swing_hair(delta)
	# A crol va mirando hacia delante: ni busca con la vista ni la pasea.
	_gestures.idle = _pose.idle * (1.0 - _swim.weight)
	_gestures.look(_look if _swim.weight * _swim.crawl < 0.5 else null)
	_combat.idle = _pose.idle
	if _bow:
		_bow.draw_string((HANDLE["arco"] as Transform3D).affine_inverse() * _combat.nock, _combat.move() == "tensar" and _combat.time() > 0.14)
	_effort = move_toward(_effort, 1.0 if speed01 >= RUN_FROM else 0.0, delta * (0.25 if speed01 >= RUN_FROM else 0.5))
	expression.rest("esfuerzo" if is_jumping() else ("jadeo" if _effort > 0.6 else _calm))
	expression.update(delta)
	for gesture in expression.now:
		_weigh("gesto_" + gesture, expression.now[gesture])
	_eye_material.set_shader_parameter("gaze", _gestures.eyes)
	if _gestures.jumped:
		# Al llevar la vista lejos se suele parpadear.
		_gestures.jumped = false
		_blink_wait = minf(_blink_wait, 0.05)
	# Corriendo o saltando, los puños; si no, la mano suelta.
	var hand := "suelta"
	if is_jumping() or speed01 >= RUN_FROM:
		hand = _run.hand() if _run.on else "punio"
	if _swim.on:
		hand = "nado"
	for side in ["Left", "Right"]:
		var held := _pickup.hand_pose(side)
		if held == "":
			held = _combat.hand_pose(side)
		_gestures.set_hand(side, held if held != "" else hand)


## La marcha que toca (0 a 1): la de la velocidad que quiere llevar, no la que lleva. Así arranca corriendo y se para sin
## pasar un par de fotogramas por el clip de andar, y al dar media vuelta no se detiene en medio.
func _gait(delta: float, speed01: float) -> float:
	var wish := travel.length() / GameData.PLAYER_SPEED
	_driven = _driven or wish > 0.0
	if not _driven:
		return speed01
	if wish < 0.1:
		_halted = HALT
		return 0.0
	# Quiere andar pero no avanza (una pared): se queda quieto.
	_halted = 0.0 if speed01 > 0.1 else _halted + delta
	return wish if _halted < HALT else 0.0


## Pone una expresión (HeroFace.MOODS) unos segundos.
func show_mood(mood: String, seconds := 1.5) -> void:
	expression.show(mood, seconds)


## Expresión que tiene cuando no pasa nada.
func set_calm_mood(mood: String) -> void:
	_calm = mood


func swim(on: bool, level: float) -> void:
	_swim.on = on
	if on:
		_swim.level = level
	if _extras:
		_extras.wet_cape(level)


func is_swimming() -> bool:
	return _swim != null and _swim.is_on()


## El salto es por código (HeroJump), no el clip.
func play_jump() -> bool:
	if is_jumping():
		return false
	_jump.start()
	return true


func is_jumping() -> bool:
	return _jump != null and _jump.is_on()


func _jump_height() -> float:
	return _jump.lift()


func play_celebrate() -> void:
	super()
	show_mood("risa", 2.2)


func play_deliver() -> void:
	super()
	show_mood("alegre", 1.4)


func look_at_point(point: Variant) -> void:
	_look = point
	_gestures.look(point)


func head_shift() -> Vector3:
	return _skeleton.global_basis * _gestures.lean


func reach_for(point: Vector3) -> bool:
	return _gestures.reach(point)


## Con la derecha, salvo que lleve la varita.
func pick_up(point: Vector3) -> bool:
	if is_picking() or is_lying() or is_jumping():
		return false
	_combat.let_go()
	_pickup.start(point, "Left" if _combat.drawn and HeroCombat.MAIN.get(_combat.kind, "") == "Right" else "Right")
	_hang_hand()
	return true


func cancel_pick_up() -> void:
	_pickup.cancel()


func hurry_pick_up() -> void:
	_pickup.hurry = true


func is_picking() -> bool:
	return _pickup.is_on()


func is_planted() -> bool:
	return _pickup.is_planted()


func pickup_distance() -> float:
	return HeroPickup.STANCE * _skeleton.global_basis.get_scale().z


func pickup_hand() -> Node3D:
	var hold := _skeleton.get_node_or_null("ManoBotin")
	return hold.get_child(0) if hold else null


## Pone el hueco de la mano en la que va a coger. Al empezar y no al coger: al cambiarle el hueso, el enganche no está en
## su sitio hasta el fotograma siguiente.
func _hang_hand() -> void:
	var hold := _skeleton.get_node_or_null("ManoBotin") as BoneAttachment3D
	if hold == null:
		hold = BoneAttachment3D.new()
		hold.name = "ManoBotin"
		_skeleton.add_child(hold)
		hold.add_child(Node3D.new())
	hold.bone_name = "mixamorig_%sHand" % _pickup.side
	(hold.get_child(0) as Node3D).transform = _grip(_pickup.side, GRIP_TILT)


## Las puntas se quedan un poco atrás cuando la cabeza acelera, gira o para.
func _swing_hair(delta: float) -> void:
	if _hair == null or delta <= 0.0 or not is_inside_tree():
		_sway_from = Vector3.INF
		return
	var at := _head.global_transform * _hair_tip
	var moved := at - _sway_from
	_sway_from = at
	if not moved.is_finite() or moved.length() > 0.5:
		# Acaba de aparecer o lo han cambiado de sitio.
		_sway = Vector3.ZERO
		_sway_speed = Vector3.ZERO
		_head_speed = Vector3.ZERO
		return
	var speed := _head_speed.lerp(moved / delta, 1.0 - exp(-delta * 20.0))
	_sway_speed -= (speed - _head_speed) * SWAY_GAIN
	_head_speed = speed
	var rest := -speed * SWAY_DRAG
	var rate := TAU * SWAY_RATE
	# En pasos cortos, que a pocos fotogramas por segundo el muelle no se dispare.
	var steps := ceili(delta / 0.017)
	var step := delta / steps
	for i in steps:
		_sway_speed += ((rest - _sway) * rate * rate - _sway_speed * 2.0 * SWAY_DAMPING * rate) * step
		_sway = (_sway + _sway_speed * step).limit_length(SWAY_MAX)
	for material: ShaderMaterial in [_hair_material, _beard_material, _solid_material, _solid_beard]:
		if material == null:
			continue
		material.set_shader_parameter("sway", _skeleton.global_basis.inverse() * _sway)


## Los colores del juego son vivos; aquí se apagan un poco para que vayan con la ropa y la luz.
func set_hair_color(color: Color) -> void:
	_hair_tint = color
	var tint := _mute(color, 0.30, lerpf(1.0, 0.55, smoothstep(0.05, 0.22, color.get_luminance())))
	_hair_material.set_shader_parameter("hair_color", tint)
	_beard_material.set_shader_parameter("hair_color", tint.darkened(0.08))
	if _solid_material:
		_solid_material.set_shader_parameter("hair_color", tint)
	if _solid_beard:
		_solid_beard.set_shader_parameter("hair_color", tint.darkened(0.08))
	_skin_material.set_shader_parameter("hair_color", tint)
	_skin_material.set_shader_parameter("brow_color", _brow_color(tint))


## Más oscuras que el pelo, sobre todo con el pelo claro, que si no se pierden en la piel.
func _brow_color(tint: Color) -> Color:
	var dark := tint.darkened(lerpf(0.40, 0.62, smoothstep(0.10, 0.45, tint.get_luminance())))
	dark.s = minf(dark.s * 1.15, 1.0)
	# El rubio, tan oscuro, tira a verde: se lleva hacia el castaño.
	if dark.h > 0.075 and dark.h < 0.2:
		dark.h = 0.075
	return dark


func set_skin_color(color: Color) -> void:
	_skin_color = color
	# Las pieles claras bajan más que las oscuras.
	_skin_material.set_shader_parameter("skin_color", _mute(color, 0.14, lerpf(0.90, 0.72, smoothstep(0.2, 0.75, color.get_luminance()))))


static func _mute(color: Color, gray: float, level: float) -> Color:
	var g := color.get_luminance()
	var out := color.lerp(Color(g, g, g), gray) * level
	out.a = 1.0
	return out


# --- Cara -------------------------------------------------------------------------

func set_face(options: Dictionary) -> bool:
	var ok := true
	for key in options:
		var value = options[key]
		var valid := true
		match key:
			"ojos":
				valid = _set_shape("ojos", EYE_STYLES, value)
			"nariz":
				valid = _set_shape("nariz", NOSE_STYLES, value)
			"boca":
				valid = _set_shape("boca", MOUTH_STYLES, value)
			"orejas":
				valid = _set_shape("orejas", EAR_STYLES, value)
			"cejas":
				valid = _set_brows(value)
			"barba":
				valid = _set_beard(value)
			"color_ojos":
				_eye_material.set_shader_parameter("iris_color", _mute(value, 0.1, 0.9))
			"tamano_ojos":
				pass
			"rubor":
				_skin_material.set_shader_parameter("flush", 0.52 * float(value))
			"pecas":
				valid = _set_amount("freckles", FRECKLES, value)
			"marca":
				valid = _set_amount("mark_amount", MARKS, value)
			"color_marca":
				_skin_material.set_shader_parameter("mark_color", value)
			"cicatriz":
				valid = _set_amount("scar", SCARS, value)
			_:
				push_warning("Rasgo de la cara desconocido: «%s»." % key)
				valid = false
		if valid:
			_face[key] = value
		ok = ok and valid
	return ok


## Pone a 1 la forma «rasgo_estilo» y a 0 las demás del rasgo, en todas las piezas de la cara. El
## primer estilo que no tiene forma es la cara tal cual.
func _set_shape(trait_name: String, styles: Array, value) -> bool:
	if not styles.has(value):
		push_warning("No existe «%s» en %s (hay: %s)." % [value, trait_name, ", ".join(styles)])
		return false
	for style in styles:
		_weigh("%s_%s" % [trait_name, style], 1.0 if style == value else 0.0)
	return true


func _weigh(shape: String, amount: float) -> void:
	for mi: MeshInstance3D in [_part("Cuerpo"), _part("Ojos"), _part("Pestanas"), _part("Boca"), _beard_mesh]:
		var index := mi.find_blend_shape_by_name(shape) if mi else -1
		if index != -1:
			mi.set_blend_shape_value(index, amount)


func _set_amount(param: String, amounts: Dictionary, value) -> bool:
	if not amounts.has(value):
		push_warning("No existe «%s» (hay: %s)." % [value, ", ".join(amounts.keys())])
		return false
	_skin_material.set_shader_parameter(param, amounts[value])
	return true


func _set_brows(style: String) -> bool:
	if not BROWS.has(style):
		push_warning("No existen las cejas «%s» (hay: %s)." % [style, ", ".join(BROW_STYLES)])
		return false
	# Las de cada complexión, en el material de su malla.
	var own := _part("Cuerpo").mesh.surface_get_material(0) as ShaderMaterial
	var b: Array = BROWS[style]
	_skin_material.set_shader_parameter("brow_thick", float(own.get_shader_parameter("brow_thick")) * b[0])
	_skin_material.set_shader_parameter("brow_arch", float(own.get_shader_parameter("brow_arch")) * b[1])
	_skin_material.set_shader_parameter("brow_height", float(own.get_shader_parameter("brow_height")) + b[2])
	_skin_material.set_shader_parameter("brow_drop", b[3])
	return true


## La barba va en el esqueleto, con la piel del cuerpo, y sigue a la boca con sus mismas formas.
func _set_beard(style: String) -> bool:
	if not BEARD_STYLES.has(style):
		push_warning("No existe la barba «%s» (hay: %s)." % [style, ", ".join(BEARD_STYLES)])
		return false
	if _beard_mesh:
		_let_go(_beard_mesh)
		_beard_mesh = null
	_solid_beard = null
	var grows := BEARDED_BODIES.has(_body_style)
	_skin_material.set_shader_parameter("stubble", STUBBLE[style] if grows else 0.0)
	# Las largas, que caen por el pecho, son de cada constitución; las demás, las del cuerpo normal.
	var path := ADULT_BEARD_PATH % [BODIES[_body_style][_body_build], style]
	var own := ResourceLoader.exists(path)
	if not own:
		path = ADULT_BEARD_PATH % [BODIES[_body_style]["normal"], style]
	if not grows or not ResourceLoader.exists(path):
		return true
	_beard_mesh = MeshInstance3D.new()
	_beard_mesh.name = "Barba"
	_beard_mesh.mesh = load(path)
	if (_beard_mesh.mesh as ArrayMesh).surface_get_name(0) == SOLID:
		_solid_beard = _beard_mesh.mesh.surface_get_material(0).duplicate()
		_solid_beard.set_shader_parameter("hair_color", _beard_material.get_shader_parameter("hair_color"))
		_beard_mesh.material_override = _solid_beard
	else:
		_beard_mesh.material_override = _beard_material
	_beard_mesh.skin = _part("Cuerpo").skin if own else _head_skin()
	_skeleton.add_child(_beard_mesh)
	_beard_mesh.skeleton = NodePath("..")
	if _face.has("boca"):
		_set_shape("boca", MOUTH_STYLES, _face["boca"])
	return true


func ear_shape_weight(style: String) -> float:
	return face_shape_weight("orejas", style)


## Peso de la forma de ese rasgo y estilo (0 si no está puesta o es la cara tal cual).
func face_shape_weight(trait_name: String, style: String) -> float:
	var body := _part("Cuerpo")
	var index := body.find_blend_shape_by_name("%s_%s" % [trait_name, style])
	return body.get_blend_shape_value(index) if index != -1 else 0.0


func _has_eyes() -> bool:
	return _skeleton != null


func _set_blink(amount: float) -> void:
	_weigh("parpadeo", amount)


func apply_profile(profile: CharacterProfile) -> void:
	var look := profile.appearance
	var style: String = look.get("cuerpo", _body_style)
	var build: String = look.get("constitucion", _body_build)
	var hair: String = look.get("pelo", DEFAULT_HAIR)
	if style != _body_style or build != _body_build:
		_hair_name = hair
		_use_body(style, build)
	elif hair != _hair_name:
		set_hair(hair)
	set_hair_color(profile.color("color_pelo"))
	set_skin_color(profile.color("color_piel"))
	var face := {}
	for key in DEFAULT_FACE:
		if key in CharacterProfile.COLOR_KEYS:
			face[key] = profile.color(key)
		elif look.has(key) and _face.get(key) != look[key]:
			face[key] = look[key]
	set_face(face)


# --- Equipo ---------------------------------------------------------------------

## `looks`: qué objeto lleva en cada hueco (hueco → id de GameData.GEAR), que decide el aspecto (GearLook, HeroGear).
func wear_gear(models: Dictionary, looks := {}) -> void:
	if models == _gear and looks == _looks:
		return
	_gear = models.duplicate()
	_looks = looks.duplicate()
	_dress()


## Se convierte en otro ser: el mismo esqueleto y los mismos movimientos, con otra malla, sin cara ni pelo y siempre con el arma en
## la mano. Con "" vuelve a ser una persona.
func become(being: String) -> void:
	_being = being
	var old := _skeleton.get_node_or_null("Ser") as MeshInstance3D
	if old:
		_skeleton.remove_child(old)
		_let_go(old)
	for part: Node in _skeleton.get_children():
		if part is MeshInstance3D and not part in _gear_nodes:
			(part as MeshInstance3D).visible = being == ""
	if _hair:
		_hair.visible = being == ""
	if being != "":
		var body := MeshInstance3D.new()
		body.name = "Ser"
		body.mesh = load(BEING_PATH % being)
		_skeleton.add_child(body)
		body.skin = body.mesh.get_meta("piel")
		body.skeleton = NodePath("..")
	_undead.on = being != ""
	_react.undead = _undead if being != "" else null
	_combat.bow_body = UNDEAD_BOW if being != "" else {}
	_combat.shaky = UNDEAD_SHAKY if being != "" else 1.0
	_dress()


func lurch() -> float:
	return _undead.lurch() if _undead.on and not _combat.is_striding() else 1.0


## Pone los modelos de _gear al cuerpo que haya: la armadura, con los mismos huesos que la piel; el arma,
## enganchada a la espalda o a la mano.
func _dress() -> void:
	for node in _gear_nodes:
		# Fuera ya: si no, lo nuevo no podría llamarse igual y se verían los dos un fotograma.
		_skeleton.remove_child(node)
		node.queue_free()
	_gear_nodes.clear()
	var rise := 0.0
	var back: float = BARE_BACK[_body_style]
	var cover: Texture2D = null
	var skin: Array[MeshInstance3D] = [_part("Cuerpo")]
	var suit := ARMOR_PATH % [_gear.get("armadura", ""), BODIES[_body_style][_body_build]]
	if _gear.get("armadura", "") != "" and ResourceLoader.exists(suit):
		var mesh := load(suit) as ArrayMesh
		var armor := MeshInstance3D.new()
		armor.name = "Armadura"
		armor.mesh = mesh
		_skeleton.add_child(armor)
		armor.skin = _part("Cuerpo").skin
		armor.skeleton = NodePath("..")
		GearLook.armor(_looks.get("armadura", ""), armor)
		skin.append(armor)
		_gear_nodes.append(armor)
		rise = mesh.get_meta("suela")
		back = mesh.get_meta("espalda")
		cover = mesh.get_meta("tapa")
	_skin_material.set_shader_parameter("cover_tex", cover)
	# Las botas tienen suela: el cuerpo sube lo que miden.
	_model.position.y = rise * _scale
	_extras = null
	if _looks.values().any(func(id: String) -> bool: return id != ""):
		_extras = HeroGear.new()
		_skeleton.add_child(_extras)
		_extras.setup(_skeleton, _sizes, skin, back, _looks)
		_gear_nodes.append(_extras)
		back -= _extras.back_room()
	_cover_hair()
	var weapon: String = _gear.get("arma", "")
	_combat.reset()
	_combat.kind = weapon if CARRY.has(weapon) else ""
	_combat.drawn = false
	_weapon = null
	_weapon_hold = null
	_bow = null
	if not CARRY.has(weapon):
		return
	for side in ["Left", "Right"]:
		_combat.holds[side] = _grip(side, HANDLE_TILT.get(weapon, GRIP_TILT), weapon == "espada")
	_combat.sword_hand = "mango_mujer" if _body_style == "femenino" else "mango"
	# La varita va siempre en la mano.
	_combat.drawn = CARRY[weapon]["hand"] != "" or _being != ""
	if not _combat.drawn:
		_combat.back_place = _on_back(CARRY[weapon], back) * (HANDLE[weapon] as Transform3D).affine_inverse()
	if _looks.get("arma", "") == "rama_nudosa":
		_weapon = GearLook.branch()
	elif _being != "" and ResourceLoader.exists(BEING_PATH % (_being + "_" + weapon)):
		_weapon = Node3D.new()
		var own := MeshInstance3D.new()
		own.mesh = load(BEING_PATH % (_being + "_" + weapon))
		_weapon.add_child(own)
	else:
		_weapon = _load_core(WEAPON_PATH % weapon).instantiate() as Node3D
		GearLook.weapon(_looks.get("arma", ""), _weapon)
	if weapon == "arco":
		_bow = Bow.wrap(_weapon)
		_weapon = _bow
	_weapon_hold = BoneAttachment3D.new()
	_weapon_hold.name = "Arma"
	_skeleton.add_child(_weapon_hold)
	_gear_nodes.append(_weapon_hold)
	_weapon_hold.add_child(_weapon)
	_carry()


## Engancha el arma a la mano o a la espalda, según la lleve sacada o guardada.
func _carry() -> void:
	if _weapon == null:
		return
	var handle: Transform3D = HANDLE[_combat.kind]
	_weapon_drawn = _combat.drawn
	_weapon_since = INF
	if _extras:
		_extras.hold_cape(not _combat.drawn)
	if _combat.drawn:
		var side: String = HeroCombat.MAIN[_combat.kind]
		_weapon_hold.bone_name = "mixamorig_%sHand" % side
		_weapon_place = _combat.holds[side] * handle
	else:
		_weapon_hold.bone_name = "mixamorig_Spine2"
		var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone("mixamorig_Spine2"))
		_weapon_place = rest.affine_inverse() * _combat.back_place * handle
	_weapon.transform = _weapon_place


## Cada fotograma, con los brazos ya puestos. Cuando la mano coge o suelta el arma, cambia de hueso aquí mismo, sin moverse de
## donde está (un fotograma más tarde se vería en la cadera), y acaba de girar hasta su sitio poco a poco.
func _hold_weapon() -> void:
	if _weapon == null:
		return
	if _combat.drawn != _weapon_drawn:
		var at := _weapon_bone() * _weapon.transform
		_carry()
		_weapon_from = _weapon_bone().affine_inverse() * at
		_weapon_since = 0.0
	var place := _weapon_place
	if _combat.kind == "espada" and _weapon_drawn:
		# La mano rueda un poco alrededor del mango y la hoja no va con ella.
		place = _combat.holds["Right"] * Transform3D(Basis(Vector3.UP, _combat.weapon_roll()), Vector3.ZERO) * HANDLE["espada"]
	if _weapon_since < WEAPON_TURN:
		place = _weapon_from.interpolate_with(place, smoothstep(0.0, WEAPON_TURN, _weapon_since))
		_weapon_since += get_process_delta_time()
	_weapon.transform = place


func _weapon_bone() -> Transform3D:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(_weapon_hold.bone_name))


func combat() -> HeroCombat:
	return _combat if _combat and _combat.kind != "" else null


func weapon_node() -> Node3D:
	return _weapon


func flinch(way: Vector3, force := 1.0) -> void:
	_react.hit(_skeleton.global_basis.orthonormalized().inverse() * way, force)
	show_mood("esfuerzo", 0.35)


## Esquiva hacia `way` (en el mundo).
func dodge(way: Vector3, speed: float, brake: float) -> void:
	_dodge.start(way, speed, brake)


func fall() -> void:
	_combat.let_go()
	_pickup.cancel()
	_gestures.look(null)
	_react.down = true


func get_up() -> void:
	_react.down = false


func is_lying() -> bool:
	return _react.down or _react.amount > 0.02


## Dónde va un arma a la espalda, en el espacio del esqueleto en reposo.
func _on_back(how: Dictionary, back: float) -> Transform3D:
	var shoulder: Vector3 = _sizes["hombro"]
	var at: Vector3 = how["at"]
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(how["turn"])), Vector3(at.x, shoulder.y + at.y, back - at.z))


## Lo que se coge con esa mano, en su hueso: X hacia los nudillos, Y a lo largo (sale por el pulgar) y el origen en el
## hueco de los dedos cerrados. `tilt` es lo que se cruza en la palma; `full`, si es el mango de la espada (SWORD_GRIP).
func _grip(side: String, tilt: float, full := false) -> Transform3D:
	var bone := func(key: String) -> Vector3:
		return _skeleton.get_bone_global_rest(_skeleton.find_bone("mixamorig_%sHand%s" % [side, key])).origin
	var knuckles: Vector3 = (bone.call("Index1") + bone.call("Pinky1")) / 2.0
	var along: Vector3 = (bone.call("Index1") - bone.call("Pinky1")).normalized()
	var fingers: Vector3 = (knuckles - bone.call("")).normalized()
	var palm := along.cross(fingers).normalized()
	if palm.dot(bone.call("Thumb3") - knuckles) < 0.0:
		palm = -palm
	var at := GRIP
	if full:
		at = SWORD_GRIP * (bone.call("Middle1") as Vector3).distance_to(bone.call("")) / SWORD_HAND + Vector2(SWORD_HALF, 0)
	var y := (along * cos(tilt) + fingers * sin(tilt)).normalized()
	var x := (fingers - y * fingers.dot(y)).normalized()
	var here := Transform3D(Basis(x, y, x.cross(y)), knuckles + palm * at.x + fingers * at.y)
	return _skeleton.get_bone_global_rest(_skeleton.find_bone("mixamorig_%sHand" % side)).affine_inverse() * here


# --- Animación --------------------------------------------------------------------

## Clips de ANIMATIONS pasados al esqueleto de ese cuerpo (se hacen una vez por cuerpo).
func _library(id: String) -> AnimationLibrary:
	if _libraries.has(id):
		return _libraries[id]
	var library := AnimationLibrary.new()
	var files: Dictionary = ANIMATIONS[CURRENT]
	# Cómo lleva los hombros en reposo (el primer clip): eso es lo que se corrige.
	var slouch := {}
	for role in files:
		var scene := _load_core(files[role])
		if scene == null:
			push_warning("No se pudo cargar la animación %s" % files[role])
			continue
		var source := scene.instantiate()
		var player := source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var old := source.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var clip := player.get_animation(player.get_animation_list()[0]).duplicate(true) as Animation
		clip.loop_mode = Animation.LOOP_LINEAR if role in LOOPING else Animation.LOOP_NONE
		_lift_shoulders(clip, slouch)
		_adapt_clip(clip, old)
		library.add_animation(role, clip)
		source.free()
	_libraries[id] = library
	return library


## Pasa un clip de Mixamo a este esqueleto: la cadera a su altura (sin avance horizontal), y el
## único dedo que trae, a los cuatro.
func _adapt_clip(clip: Animation, old: Skeleton3D) -> void:
	for t in range(clip.get_track_count() - 1, -1, -1):
		var path := String(clip.track_get_path(t))
		var bone := path.get_slice(":", 1)
		var index := _skeleton.find_bone(bone)
		var type := clip.track_get_type(t)
		if index == -1 or not (type == Animation.TYPE_ROTATION_3D or (type == Animation.TYPE_POSITION_3D and bone in HIP_BONES)):
			clip.remove_track(t)
			continue
		clip.track_set_path(t, NodePath("Skeleton3D:" + bone))
		if type == Animation.TYPE_POSITION_3D:
			var hips := _skeleton.get_bone_rest(index).origin.y
			for k in clip.track_get_key_count(t):
				var v: Vector3 = clip.track_get_key_value(t, k)
				clip.track_set_key_value(t, k, Vector3(0, hips * v.y / CLIP_HIPS, 0))
		elif bone.contains("HandIndex"):
			var rest := old.get_bone_rest(old.find_bone(bone)).basis.get_rotation_quaternion().inverse()
			for k in clip.track_get_key_count(t):
				var q: Quaternion = clip.track_get_key_value(t, k)
				clip.track_set_key_value(t, k, Quaternion.IDENTITY.slerp(rest * q, CURL))
			for finger in ["Middle", "Ring", "Pinky"]:
				clip.copy_track(t, clip)
				clip.track_set_path(clip.get_track_count() - 1, NodePath("Skeleton3D:" + bone.replace("Index", finger)))


## Pone los hombros en su sitio (SHOULDER_*) sin cambiar hacia dónde apuntan los brazos. slouch guarda
## el giro de partida de cada clavícula, el del primer clip.
func _lift_shoulders(clip: Animation, slouch: Dictionary) -> void:
	for side in ["Left", "Right"]:
		var shoulder := _rotation_track(clip, "mixamorig_%sShoulder" % side)
		var arm := _rotation_track(clip, "mixamorig_%sArm" % side)
		if shoulder == -1 or arm == -1:
			continue
		if not slouch.has(side):
			slouch[side] = clip.rotation_track_interpolate(shoulder, 0.0)
		var good := _shoulder(side)
		var start: Quaternion = (slouch[side] as Quaternion).inverse()
		var place := func(q: Quaternion) -> Quaternion:
			return good * Quaternion.IDENTITY.slerp(start * q, SHOULDER_KEEP)
		# Primero el brazo, que necesita el giro del hombro tal como venía.
		for k in clip.track_get_key_count(arm):
			var was := clip.rotation_track_interpolate(shoulder, clip.track_get_key_time(arm, k))
			var moved: Quaternion = place.call(was)
			clip.track_set_key_value(arm, k, (moved.inverse() * was * (clip.track_get_key_value(arm, k) as Quaternion)).normalized())
		for k in clip.track_get_key_count(shoulder):
			clip.track_set_key_value(shoulder, k, place.call(clip.track_get_key_value(shoulder, k)))


## Giro de esa clavícula en reposo (SHOULDER_*).
func _shoulder(side: String) -> Quaternion:
	var bone := _skeleton.find_bone("mixamorig_%sShoulder" % side)
	var chest := _skeleton.get_bone_global_rest(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var out := 1.0 if side == "Left" else -1.0
	var lift := Quaternion(Vector3.BACK, deg_to_rad(SHOULDER_UP[_body_style]) * out) * Quaternion(Vector3.UP, deg_to_rad(SHOULDER_BACK) * out)
	return chest.inverse() * lift * chest * _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()


static func _rotation_track(clip: Animation, bone: String) -> int:
	for t in clip.get_track_count():
		if clip.track_get_type(t) == Animation.TYPE_ROTATION_3D and String(clip.track_get_path(t)).get_slice(":", 1) == bone:
			return t
	return -1
