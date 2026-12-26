class_name HeroModel
extends Node3D
## Modelo del protagonista (Meshy AI, aligerado: ~30k triángulos y
## texturas de 1024 px). Cuál se usa lo dice CURRENT; los demás de MODELS se quedan
## en el proyecto para poder volver a ellos cambiando esa línea.
##
## Animación, con la misma interfaz que SpiritModel (animate, play_pickup,
## play_deliver, play_celebrate) más play_jump:
## - Si el modelo tiene esqueleto y animaciones (las de ANIMATIONS, o clips dentro del
##   archivo cuyos nombres encajan con ANIM_NAMES), se reproducen esas: reposo,
##   caminar, correr y saltar.
## - Lo que no tenga clip se anima por código moviendo el cuerpo entero: rebote al
##   andar, contoneo, reverencia al entregar, aplastamiento al cosechar, salto y salto
##   con giro al celebrar. Los modelos sin esqueleto (los .glb) usan solo esto.
##
## Ejes: dentro del modelo «delante» es +Z; este nodo lo gira media vuelta para que
## mire a -Z, como SpiritModel y el resto del juego.

## Modelos disponibles para el protagonista.
const MODELS := {
	## Protagonista adulto, hombre y mujer (AdultModel; los construye art/adulto/).
	"adulto": "res://assets/models/adulto/hombre.scn",
	## Personaje en T-pose riggeado en Mixamo (art/personaje_tpose/), con animaciones.
	"mixamo": "res://assets/models/personaje/personaje_mixamo.fbx",
	## Muñeco base (Meshy «Character Turnaround Study»), sin esqueleto.
	"base": "res://assets/models/protagonista_base.glb",
	## Amanita, el Espíritu del Hongo, sin esqueleto.
	"amanita": "res://assets/models/amanita_meshy.glb",
}
## Modelo en uso. Para volver a los anteriores: "mixamo" (el de antes de los adultos), "base" o
## "amanita".
const CURRENT := "adulto"
## Si es el adulto: cambian los rasgos que hay y cómo empieza la cara.
const ADULT := CURRENT == "adulto"
const MODEL_PATH: String = MODELS[CURRENT]
## Animaciones en archivos aparte (Mixamo, «Without Skin»), por modelo y papel.
## Mixamo llama «mixamo_com» a todos los clips: aquí se renombran por su papel.
const ANIMATIONS := {
	# Los mismos clips: AdultModel los pasa a su esqueleto.
	"adulto": {
		"idle": "res://assets/models/personaje/idle.fbx",
		"walk": "res://assets/models/personaje/walking.fbx",
		"run": "res://assets/models/personaje/run.fbx",
		"jump": "res://assets/models/personaje/jump.fbx",
	},
	"mixamo": {
		"idle": "res://assets/models/personaje/idle.fbx",
		"walk": "res://assets/models/personaje/walking.fbx",
		"run": "res://assets/models/personaje/run.fbx",
		"jump": "res://assets/models/personaje/jump.fbx",
	},
}
## Peinados por modelo (los genera art/pelo/crear_pelo.py). Cada .glb está en las mismas
## coordenadas que el OBJ en T-pose que se subió a Mixamo (metros, Y arriba), y se cuelga
## del hueso de la cabeza para que la siga al animarse.
const HAIRS := {
	# Macizos, hechos con Meshy (art/meshy/, art/adulto/pelo_meshy.gd).
	"adulto": {
		"corto": "res://assets/models/adulto/pelo/hombre_corto.res",
		"ondulado": "res://assets/models/adulto/pelo/hombre_ondulado.res",
		"afro": "res://assets/models/adulto/pelo/hombre_afro.res",
		"cresta": "res://assets/models/adulto/pelo/hombre_cresta.res",
		"degradado": "res://assets/models/adulto/pelo/hombre_degradado.res",
		"cascada": "res://assets/models/adulto/pelo/mujer_cascada.res",
		"texturizado": "res://assets/models/adulto/pelo/hombre_texturizado.res",
		"bohemio": "res://assets/models/adulto/pelo/hombre_bohemio.res",
		"guerrero": "res://assets/models/adulto/pelo/hombre_guerrero.res",
		"vikingo": "res://assets/models/adulto/pelo/hombre_vikingo.res",
		"mohicano": "res://assets/models/adulto/pelo/hombre_mohicano.res",
		"lisa": "res://assets/models/adulto/pelo/mujer_lisa.res",
		"paje": "res://assets/models/adulto/pelo/mujer_paje.res",
		"amazona": "res://assets/models/adulto/pelo/mujer_amazona.res",
		"trenza_lateral": "res://assets/models/adulto/pelo/mujer_trenza_lateral.res",
		"corona": "res://assets/models/adulto/pelo/mujer_corona.res",
		"calvo": "",
	},
	"mixamo": {
		"corto": "res://assets/models/pelo/pelo_corto.glb",
		"ondulado": "res://assets/models/pelo/pelo_ondulado.glb",
		"rapado": "res://assets/models/pelo/pelo_rapado.glb",
		"largo": "res://assets/models/pelo/pelo_largo.glb",
		"ondas": "res://assets/models/pelo/pelo_ondas.glb",
		"flequillo": "res://assets/models/pelo/pelo_flequillo.glb",
		"melena": "res://assets/models/pelo/pelo_melena.glb",
		"coleta": "res://assets/models/pelo/pelo_coleta.glb",
		"coletas": "res://assets/models/pelo/pelo_coletas.glb",
		"trenza": "res://assets/models/pelo/pelo_trenza.glb",
		"mono": "res://assets/models/pelo/pelo_mono.glb",
		"monos": "res://assets/models/pelo/pelo_monos.glb",
		"afro": "res://assets/models/pelo/pelo_afro.glb",
		"cresta": "res://assets/models/pelo/pelo_cresta.glb",
		"calvo": "",
	},
}
## Altura del OBJ en T-pose (art/personaje_tpose/), en metros: con ella se pasa el
## peinado a la escala a la que Mixamo dejó la malla.
const HAIR_SOURCE_HEIGHT := 1.9034
## Hueso del que cuelgan el peinado y la cara.
const HEAD_BONES := ["mixamorig_Head", "Head"]
## Peinado y color con los que empieza el protagonista ("" = sin pelo).
const DEFAULT_HAIR := "ondulado"
## Peinado con el que empieza cada complexión (BodyShape.STYLES) y los que puede llevar cada
## una. Todo peinado de HAIRS tiene que estar en alguna lista (si está en las dos, vale para
## las dos).
const BODY_HAIRS := {"masculino": DEFAULT_HAIR, "femenino": "cascada" if ADULT else "ondas"}
## Peinados retirados de los adultos y el que los sustituye en las partidas guardadas.
const RETIRED_HAIRS := {"largo": "lisa", "ondas": "cascada", "melena": "paje", "flequillo": "paje", "coleta": "amazona",
	"coletas": "trenza_lateral", "trenza": "trenza_lateral", "mono": "corona", "monos": "corona", "rapado": "degradado"}
## Los de los adultos.
const MESHY_HAIRS := {
	"masculino": ["corto", "ondulado", "afro", "cresta", "degradado", "texturizado", "bohemio", "guerrero", "vikingo", "mohicano"],
	"femenino": ["cascada", "lisa", "paje", "amazona", "trenza_lateral", "corona"],
}
const HAIRS_BY_BODY := {
	"masculino": (MESHY_HAIRS["masculino"] if ADULT else ["corto", "ondulado", "rapado", "afro", "cresta"]) + ["calvo"],
	"femenino": MESHY_HAIRS["femenino"] if ADULT else ["flequillo", "coleta", "coletas", "trenza", "mono", "monos", "largo", "ondas", "melena"],
}
## Complexiones que pueden llevar barba.
const BEARDED_BODIES := ["masculino"]
const DEFAULT_HAIR_COLOR := Color(0.44, 0.17, 0.09)

## Cara por modelo (la genera art/cara/crear_cara.py): una lámina sobre la cara donde el
## shader FACE_SHADER dibuja ojos, boca y rubor, Las cejas y las
## narices son 3D y se construyen sobre esa lámina (Brows y Noses, en scripts/world/).
const FACES := {
	"mixamo": "res://assets/models/cara/cara.glb",
}
const FACE_SHADER := "res://assets/shaders/cara.gdshader"
## Shader del pelo y de la barba (pelos finos y brillo de pelo) y de la sombra de la barba.
const HAIR_SHADER := "res://assets/shaders/pelo.gdshader"
const STUBBLE_SHADER := "res://assets/shaders/barba_sombra.gdshader"
## Piel (cuerpo, con las orejas, y narices): borde de la sombra cálido, zonas más rosadas,
## orejas translúcidas, brillo suave y pelusilla. Las zonas del cuerpo van en el color de
## vértice (r = rosado, g = brillo, b = fino), calculadas con SKIN_ZONES al cargar.
const SKIN_SHADER := "res://assets/shaders/piel.gdshader"
## Relieve fino (poros y surcos) y manchas de color de la piel (art/cara/crear_piel.gd).
const SKIN_DETAIL := "res://assets/textures/piel/piel_relieve.png"
const SKIN_STAINS := "res://assets/textures/piel/piel_manchas.png"
## Zonas de la piel: [rosado, brillo, fino] y dónde, en el OBJ en T-pose. Cada una es un
## punto o un tramo entre dos huesos (sus dos lados, si es de un lado), con su radio; o la
## caja de las orejas.
const SKIN_ZONES := [
	# Nariz, frente y barbilla (algo más de brillo), mejillas.
	{"at": Vector3(0.0, 0.560, 0.225), "r": 0.040, "z": [0.55, 0.9, 0.3]},
	{"at": Vector3(0.0, 0.700, 0.200), "r": 0.090, "z": [0.0, 0.7, 0.0]},
	{"at": Vector3(0.0, 0.440, 0.185), "r": 0.040, "z": [0.2, 0.4, 0.0]},
	{"at": Vector3(0.115, 0.525, 0.180), "r": 0.050, "z": [0.35, 0.0, 0.0]},
	# Codos, manos y dedos (los dedos, finos), rodillas (por delante) y pies.
	{"bone": "ForeArm", "r": 0.055, "z": [0.6, 0.0, 0.0]},
	{"bone": "Hand", "to": "HandIndex4", "r": 0.050, "z": [0.65, 0.1, 0.0]},
	{"bone": "HandIndex1", "to": "HandIndex4", "r": 0.030, "z": [0.0, 0.0, 0.55]},
	{"bone": "Leg", "r": 0.075, "z": [0.5, 0.0, 0.0], "offset": Vector3(0.0, 0.0, 0.05)},
	{"bone": "Foot", "to": "Toe_End", "r": 0.070, "z": [0.55, 0.0, 0.15]},
]
## Sombra de los pliegues (oclusión ambiental) por vértice, calculada una vez fuera del juego
## con art/cara/crear_sombras_piel.gd: va en el alfa del color de vértice. Las axilas, que en
## la T-pose están abiertas, se añaden aquí (centro, radio y cuánto oscurecen).
const SKIN_AO := {"mixamo": "res://assets/models/personaje/personaje_mixamo_ao.res"}
const ARMPIT := [Vector3(0.135, 0.235, -0.030), 0.070, 0.55]
## Caja de las orejas humanas (|x|, y, z) en el OBJ: rosadas y finas.
const EAR_BOX := [Vector2(0.215, 0.290), Vector2(0.520, 0.680), Vector2(-0.085, 0.060)]
## Relieve de los músculos del cuerpo grande en el shader de la piel, por complexión:
## [cuánto en todo el cuerpo, cuánto en el pecho]. La femenina, más suave y sin pectorales.
const MUSCLE := {"masculino": [1.0, 1.0], "femenino": [0.65, 0.0]}
## Mallas del cuerpo ya con las zonas en el color de vértice (se hacen una vez).
static var _zoned_meshes := {}
## Estilos de cada rasgo (ojos y boca, en el orden en que los numera el shader).
const EYE_STYLES := ["normales", "almendrados", "grandes", "caidos"]
const BROW_STYLES := ["naturales", "rectas", "arqueadas", "gruesas", "finas", "elfo", "ninguna"]
const MOUTH_STYLES := ["neutra", "sonrisa", "picara"] if ADULT \
		else ["sonrisa", "abierta", "neutra", "sorpresa", "picara"]
const NOSE_STYLES := ["recta", "boton", "respingona", "ancha", "aguilena"] if ADULT \
		else ["boton", "respingona", "ancha", "ninguna"]
## Pecas: cuántas hay (`freckles` en el shader de la piel). Con muchas, también en los hombros.
const FRECKLES := {"ninguna": 0.0, "pocas": 0.55, "bastantes": 0.75, "muchas": 1.0}
## Orejas: las humanas son las del cuerpo; las demás, formas de mezcla de su malla (Ears,
## scripts/world/ears.gd).
const EAR_STYLES := ["humanas", "puntiagudas", "elfo"]
## Marca del micelio (raíces encendidas que suben desde la mano) y cicatriz: solo los adultos.
const MARK_STYLES := ["ninguna", "leve", "extendida"] if ADULT else ["ninguna"]
const SCAR_STYLES := ["ninguna", "ceja"] if ADULT else ["ninguna"]
## Barbas (las genera art/pelo/crear_pelo.gd, en las mismas coordenadas que el pelo). Cada
## .glb trae «Barba» (mechones, opaca) y «Sombra» (piel sin afeitar, semitransparente).
const BEARD_STYLES := ["ninguna", "sombra", "bigote", "perilla", "corta", "completa", "larga", "mago"]
const BEARD_PATH := "res://assets/models/barba/barba_%s.glb"
## La barba se mueve con la piel que tiene debajo (copia sus pesos de hueso), porque la
## barbilla y la mandíbula siguen en parte al cuello. Por encima de BEARD_RIGID_TOP va con la
## cabeza, como la lámina de la cara (así no se separa de la boca dibujada); por debajo de
## BEARD_RIGID_BOTTOM, del todo con la piel. Alturas en el OBJ en T-pose.
const BEARD_RIGID_TOP := 0.53
const BEARD_RIGID_BOTTOM := 0.48
## Tono medio de la piel en la textura del cuerpo. Para poner otro color de piel se tiñe
## la textura con color / SKIN_TEXTURE_TONE (así el tono medio sale el pedido).
const SKIN_TEXTURE_TONE := Color(0.99, 0.77, 0.65)
## Cara con la que empieza el protagonista. set_face acepta estas mismas claves.
const DEFAULT_FACE := {
	"ojos": "normales",
	"color_ojos": Color(0.40, 0.22, 0.10),
	"tamano_ojos": 1.0,
	"cejas": "naturales",
	"boca": "neutra" if ADULT else "sonrisa",
	"nariz": "recta" if ADULT else "boton",
	"orejas": "humanas",
	"barba": "ninguna",
	"rubor": 0.5,
	"pecas": "ninguna",
	"marca": "leve" if ADULT else "ninguna",
	"color_marca": Color(0.44, 0.84, 0.75),
	"cicatriz": "ninguna",
}
## Duración de un parpadeo y espera entre parpadeos (mínima, máxima), en segundos.
const BLINK_TIME := 0.14
const BLINK_EVERY := Vector2(2.2, 5.0)
## Papeles que se repiten en bucle (el resto se reproduce una vez).
const LOOPING := ["idle", "walk", "run"]
## Hueso de la cadera: se le quita el avance horizontal de las animaciones, porque
## quien mueve al personaje es el juego (si no, avanzaría y volvería a saltos).
const HIP_BONES := ["mixamorig_Hips", "Hips"]
## Manos: el rig de Mixamo tiene una sola cadena de dedo por mano («Index») y el
## pulgar y media palma están pesados a ella, así que cuando un clip cierra el puño la
## mano entera se dobla como una manopla. De cada clip se conserva solo esta parte
## del giro de los dedos (0 = rectos, 1 = como en el clip) y de la muñeca.
const FINGER_CURL := 0.3
const WRIST_TURN := 0.6
## A partir de esta fracción de la velocidad máxima se corre en vez de caminar.
const RUN_FROM := 0.6
## Altura en el juego antes de la escala del jugador.
const HEIGHT := 1.2
## Altura donde empieza la pila de esporas (encima de la cabeza).
const STACK_HEIGHT := HEIGHT * 1.08
## El cuerpo grande es más alto: cuánto crece el modelo entero por constitución (además, las
## piernas se alargan y la cabeza crece menos, HeroPose.LEGS y HEAD) y la altura que sale de
## todo eso, en proporción a HEIGHT.
const BUILD_SCALE := {"normal": 1.029, "grande": 1.0975}
const BUILD_HEIGHT := {"normal": 1.0, "grande": 1.075}
## Altura del cuerpo más alto: con ella se encuadra el cuerpo entero. El encuadre es el mismo
## para todos, así que al cambiar de constitución se ve quién es más alto.
const MAX_HEIGHT := HEIGHT * 1.075
## Encuadre de la cara (en el mundo, ya con la escala del jugador): ancho y alto de lo que se ve,
## y cuánto por encima de face_center se mira. La cabeza del adulto es la mitad de grande.
const FACE_VIEW := Vector2(0.44, 0.48) if ADULT else Vector2(0.85, 0.95)
const FACE_VIEW_ABOVE := 0.025 if ADULT else 0.07
## Cuánto se ensanchan los hombros del cuerpo grande por complexión (HeroPose.shoulders).
const STRONG_SHOULDERS := {"masculino": 1.0, "femenino": 0.5}

# --- Salto ----------------------------------------------------------------------
# El salto de Mixamo es de pie y lento (2,2 s): se agacha 0,8 s antes de despegar y
# tarda casi 1 s en recuperarse al caer. Para que responda al pulsar se empieza ya
# agachado, la preparación y la recuperación van rápidas y el tramo en el aire más
# despacio; al acabar la recuperación se vuelve a andar o al reposo sin esperar al
# final del clip. Mientras está en el aire el cuerpo entero sube de verdad.

## Segundo del clip de salto en el que se empieza (al fondo de la sentadilla).
const JUMP_START := 0.45
## Tramo del clip (en segundos del clip) en el que los pies no tocan el suelo.
const JUMP_AIR_FROM := 0.8
const JUMP_AIR_TO := 1.27
## Segundo del clip en el que el salto termina (ya recuperado de la caída).
const JUMP_END := 1.6
## Velocidad del clip antes de despegar, en el aire y al caer.
const JUMP_SPEED_PREP := 2.0
const JUMP_SPEED_AIR := 1.1
const JUMP_SPEED_LAND := 1.8
## Altura que sube el cuerpo, antes de la escala del jugador. Con clip se suma a lo
## que ya encoge las piernas el propio clip (unos 0,29 m los pies).
const JUMP_HEIGHT := 0.35
## Duración del salto por código (modelos sin clip de salto), en segundos.
const JUMP_TIME := 0.55

## Nombres de clip aceptados por papel (sin distinguir mayúsculas; basta con que el
## nombre del clip contenga una de estas palabras).
const ANIM_NAMES := {
	"idle": ["idle", "reposo"],
	"walk": ["walk", "caminar"],
	"run": ["run", "correr"],
	"jump": ["jump", "saltar"],
	"pickup": ["pickup", "harvest", "cosechar"],
	"deliver": ["deliver", "entregar"],
	"celebrate": ["celebrate", "celebrar", "cheer", "dance"],
}

## La mano se ha cerrado sobre lo que recoge, y ya se lo ha guardado (pick_up).
signal loot_taken
signal loot_stashed
## Nadando, una mano entra en el agua en ese punto del mundo. Solo el adulto.
signal dipped(at: Vector3)

var _body: Node3D
var _model: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _anim_one_shot := ""
## Segundos que se mezclan el reposo, andar y correr al pasar de uno a otro.
var _clip_blend := 0.2
## Velocidad del personaje en el mundo (la pone quien lo mueve): el adulto la usa para andar mientras apunta.
var travel := Vector3.ZERO
## Retoques encima de los clips: brazos separados, respiración y manos relajadas.
var _pose: HeroPose
var _time := 0.0
var _walk_time := 0.0
var _walk_amount := 0.0
var _squash := 0.0
var _lean := 0.0
var _celebrate := 0.0
## Salto por código: de 1 (despega) a 0 (ha caído).
var _hop := 0.0
## Punto del hueso de la cabeza del que cuelgan el pelo y la cara.
var _head: BoneAttachment3D
## Paso de las coordenadas del OBJ en T-pose (las del pelo y la cara) a la cabeza.
var _head_offset := Transform3D.IDENTITY
var _hair: Node3D
var _hair_name := ""
var _hair_material: ShaderMaterial
var _face_material: ShaderMaterial
## Material de la piel: copia del del cuerpo (para teñirla sin tocar el archivo importado),
## que usan también las narices.
var _skin_material: Material
var _skin_color := SKIN_TEXTURE_TONE
## Complexión (BodyShape.STYLES) y constitución (BodyShape.BUILDS).
var _body_style: String = BodyShape.STYLES[0]
var _body_build: String = BodyShape.BUILDS[0]
var _nose_material: Material
## Narices: malla de cada estilo ya hecho, nodo donde se ven y punto de la textura del cuerpo
## con el color de la piel.
var _nose_meshes := {}
var _nose_node: MeshInstance3D
var _nose_uv := Vector2.ZERO
var _beard: Node3D
var _beard_material: ShaderMaterial
var _stubble_material: ShaderMaterial
## Mallas de barba ya enganchadas a la piel, por estilo (se hacen la primera vez).
var _beard_meshes := {}
## Cejas 3D: constructor, malla de cada estilo ya hecho y nodo donde se ven.
var _brows: Brows
var _brow_meshes := {}
var _brow_node: MeshInstance3D
var _brow_material: ShaderMaterial
var _face := {}
## Lámina de la cara (la encuentra face_center la primera vez).
var _face_sheet: MeshInstance3D
var _blink_wait := 2.0
var _blink_time := -1.0


## true si el archivo del modelo está en el proyecto.
static func is_available() -> bool:
	return ResourceLoader.exists(MODEL_PATH)


## Escenas que siempre hacen falta (cuerpo, cara y animaciones), cargadas una sola vez:
## al pasar de la pantalla de creación al mundo no se vuelven a leer del disco. Los
## peinados y las barbas no se guardan aquí: solo se usa uno a la vez y pesan más.
static var _core_scenes := {}


static func _load_core(path: String) -> PackedScene:
	if not _core_scenes.has(path):
		var scene := load(path) as PackedScene
		if scene == null:
			return null
		_core_scenes[path] = scene
	return _core_scenes[path]


## Crea el modelo; devuelve null si el archivo no existe o no se puede cargar. `look`: el aspecto que se le va a poner luego con
## apply_profile, si ya se sabe.
static func create(look := {}) -> HeroModel:
	if not is_available():
		return null
	var scene := _load_core(MODEL_PATH)
	if scene == null:
		push_warning("No se pudo cargar %s; se usa el modelo provisional." % MODEL_PATH)
		return null
	var model: HeroModel = AdultModel.new() if ADULT else HeroModel.new()
	model._start_as(look)
	model._build(scene.instantiate() as Node3D)
	return model


func _start_as(_look: Dictionary) -> void:
	pass


## Se convierte en otro ser, o vuelve a ser una persona (""). Solo el adulto.
func become(_being_id: String) -> void:
	pass


## Por cuánto se multiplica su velocidad en este momento del paso: los muertos avanzan a tirones (HeroUndead).
func lurch() -> float:
	return 1.0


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
	_setup_head()
	if _skeleton:
		_pose = HeroPose.new()
		_pose.name = "Pose"
		_skeleton.add_child(_pose)

	_anim = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_load_animations()
	if _anim and _anim.get_animation_list().is_empty():
		_anim = null
	if _anim:
		_anim.animation_finished.connect(func(_name): _anim_one_shot = "")


# --- Cabeza: pelo y cara ---------------------------------------------------------

## Peinados disponibles para el modelo en uso.
static func hair_names() -> Array:
	return HAIRS.get(CURRENT, {}).keys()


## Cuelga del hueso de la cabeza el pelo y la cara, con los valores por defecto.
func _setup_head() -> void:
	if _skeleton == null:
		return
	var head := -1
	for bone_name in HEAD_BONES:
		head = _skeleton.find_bone(bone_name)
		if head != -1:
			break
	var body := _skinned_mesh()
	if head == -1 or body == null:
		return
	_head = BoneAttachment3D.new()
	_head.name = "Cabeza"
	_head.bone_name = _skeleton.get_bone_name(head)
	_skeleton.add_child(_head)
	# El pelo y la cara están en metros, como el OBJ; la malla del personaje, a la escala
	# que le dejó Mixamo. Se pasa a la malla y de ahí a la cabeza en reposo.
	var s := body.get_aabb().size.y / HAIR_SOURCE_HEIGHT
	var to_skeleton := _xform_to(_skeleton, body) * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	_head_offset = _skeleton.get_bone_global_rest(head).affine_inverse() * to_skeleton
	if HAIRS.has(CURRENT):
		# El .glb trae el gris (sombra entre mechones); el color lo pone set_hair_color.
		_hair_material = ShaderMaterial.new()
		_hair_material.shader = load(HAIR_SHADER)
		set_hair(DEFAULT_HAIR)
	_setup_face(body)
	set_hair_color(DEFAULT_HAIR_COLOR)


## Carga la lámina de la cara (ojos, boca y rubor por shader), las cejas 3D y las narices.
func _setup_face(body: MeshInstance3D) -> void:
	var path: String = FACES.get(CURRENT, "")
	if path == "" or not ResourceLoader.exists(path) or not ResourceLoader.exists(FACE_SHADER):
		return
	var face := _load_core(path).instantiate() as Node3D
	face.name = "Cara"
	face.transform = _head_offset
	_head.add_child(face)
	_face_material = ShaderMaterial.new()
	_face_material.shader = load(FACE_SHADER)
	# La nariz usa la textura del cuerpo con el mismo shader de piel; el cuerpo, además, lleva
	# las formas de las orejas y las de cada cuerpo.
	var skin := body.get_active_material(0)
	if skin is StandardMaterial3D and ResourceLoader.exists(SKIN_SHADER):
		var texture := (skin as StandardMaterial3D).albedo_texture
		body.mesh = _zoned_body_mesh(body)
		_skin_material = _make_skin_material(texture, true)
		_nose_material = _make_skin_material(texture, false)
		body.set_surface_override_material(0, _skin_material)
		skin = _nose_material
	elif skin is StandardMaterial3D:
		_skin_material = (skin as StandardMaterial3D).duplicate()
		body.set_surface_override_material(0, _skin_material)
		skin = _skin_material
	for node in face.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if String(mi.name).begins_with("Nariz_"):
			# Las del archivo eran una bola; solo se usa su punto de la textura (Noses).
			_nose_uv = (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[0]
			mi.queue_free()
		else:
			mi.material_override = _face_material
			# Está pegada a la piel: si proyectara sombra, oscurecería la cara entera.
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if _brows == null and mi.mesh != null:
				_setup_brows(mi)
	if _brow_node != null:
		_nose_node = MeshInstance3D.new()
		_nose_node.name = "Nariz"
		_nose_node.transform = _brow_node.transform
		_nose_node.material_override = skin
		_brow_node.get_parent().add_child(_nose_node)
	# La barba sigue al color del pelo (set_hair_color), un poco más oscura.
	_beard_material = ShaderMaterial.new()
	_beard_material.shader = load(HAIR_SHADER)
	# Pelo de barba: más rizado (pelos más marcados) y con menos brillo.
	_beard_material.set_shader_parameter("strand_contrast", 0.40)
	_beard_material.set_shader_parameter("shine", 0.16)
	_stubble_material = ShaderMaterial.new()
	_stubble_material.shader = load(STUBBLE_SHADER)
	# Antes que la lámina de la cara, que está por encima y pinta la boca sobre la sombra.
	_stubble_material.render_priority = -1
	set_face(DEFAULT_FACE)


## skinned: si la malla se mueve con los huesos (y trae su T-pose aparte, _zoned_body_mesh).
func _make_skin_material(texture: Texture2D, skinned: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(SKIN_SHADER)
	material.set_shader_parameter("albedo_tex", texture)
	material.set_shader_parameter("detail_tex", load(SKIN_DETAIL))
	material.set_shader_parameter("stain_tex", load(SKIN_STAINS))
	material.set_shader_parameter("skinned", skinned)
	return material


## Copia de la malla del cuerpo con las zonas de la piel en el color de vértice (mismos
## vértices en el mismo orden, así que la piel y los pesos de la barba no cambian).
func _zoned_body_mesh(body: MeshInstance3D) -> Mesh:
	var source := body.mesh
	if _zoned_meshes.has(source):
		return _zoned_meshes[source]
	var arrays := source.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var s := body.get_aabb().size.y / HAIR_SOURCE_HEIGHT
	# Huesos en el OBJ en T-pose, por nombre sin «mixamorig_» ni lado.
	var to_obj := (_xform_to(_skeleton, body) * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)).affine_inverse()
	var bones := {}
	for b in _skeleton.get_bone_count():
		var bone_name := _skeleton.get_bone_name(b).trim_prefix("mixamorig_")
		bones[bone_name] = to_obj * _skeleton.get_bone_global_rest(b).origin
	var parts := []
	for zone in SKIN_ZONES:
		if zone.has("at"):
			for side in ([1.0, -1.0] if zone["at"].x != 0.0 else [1.0]):
				var p: Vector3 = zone["at"] * Vector3(side, 1, 1)
				parts.append([p, p, zone["r"], zone["z"]])
			continue
		for side in ["Left", "Right"]:
			var a = bones.get(side + zone["bone"])
			var b = bones.get(side + zone.get("to", zone["bone"]))
			if a == null or b == null:
				continue
			var off: Vector3 = zone.get("offset", Vector3.ZERO)
			parts.append([a + off, b + off, zone["r"], zone["z"]])
	var ao_image: Image = null
	var ao_path: String = SKIN_AO.get(CURRENT, "")
	if ao_path != "" and ResourceLoader.exists(ao_path):
		ao_image = load(ao_path) as Image
		if ao_image != null and ao_image.get_width() * ao_image.get_height() < verts.size():
			push_warning("La sombra de los pliegues no es de esta malla: no se usa.")
			ao_image = null
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for i in verts.size():
		var q := verts[i] / s
		var z := Vector3.ZERO
		for part in parts:
			var a: Vector3 = part[0]
			var ab: Vector3 = part[1] - a
			var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			var d := q.distance_to(a + ab * t) / float(part[2])
			var w := exp(-d * d)
			var zz: Array = part[3]
			z = z.max(Vector3(zz[0], zz[1], zz[2]) * w)
		# Orejas: rosadas y finas.
		var ear := smoothstep(EAR_BOX[0].x, EAR_BOX[0].x + 0.02, absf(q.x)) 			* smoothstep(EAR_BOX[1].x, EAR_BOX[1].x + 0.02, q.y) * (1.0 - smoothstep(EAR_BOX[1].y - 0.02, EAR_BOX[1].y, q.y)) 			* smoothstep(EAR_BOX[2].x, EAR_BOX[2].x + 0.02, q.z) * (1.0 - smoothstep(EAR_BOX[2].y - 0.02, EAR_BOX[2].y, q.z)) 			* (1.0 - smoothstep(0.30, 0.40, absf(q.x)))
		z = z.max(Vector3(0.8, 0.15, 1.0) * ear)
		var ao := 1.0
		if ao_image != null:
			ao = ao_image.get_pixel(i % ao_image.get_width(), i / ao_image.get_width()).r
		var armpit := Vector3(ARMPIT[0].x * signf(q.x), ARMPIT[0].y, ARMPIT[0].z)
		var da := q.distance_to(armpit) / float(ARMPIT[1])
		ao *= 1.0 - float(ARMPIT[2]) * exp(-da * da)
		colors[i] = Color(z.x, z.y, z.z, ao)
	arrays[Mesh.ARRAY_COLOR] = colors
	# Posición en la T-pose (en el OBJ) y el paso del OBJ a la malla, y normal en la T-pose: con
	# ellas el shader de la piel proyecta los poros y las manchas y calcula el relieve de los
	# músculos del cuerpo grande.
	var rest := PackedFloat32Array()
	rest.resize(verts.size() * 4)
	var rest_normals := PackedFloat32Array()
	rest_normals.resize(verts.size() * 3)
	var source_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var q := verts[i] / s
		rest[i * 4] = q.x
		rest[i * 4 + 1] = q.y
		rest[i * 4 + 2] = q.z
		rest[i * 4 + 3] = s
		for axis in 3:
			rest_normals[i * 3 + axis] = source_normals[i][axis]
	arrays[Mesh.ARRAY_CUSTOM0] = rest
	arrays[Mesh.ARRAY_CUSTOM1] = rest_normals
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var bone_count := (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() if arrays[Mesh.ARRAY_BONES] != null else 0
	if bone_count == verts.size() * 8:
		flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	# Orejas: una forma de mezcla por estilo (Ears), con sus normales.
	var mesh := ArrayMesh.new()
	# Con posiciones (y normales) enteras en cada forma, no diferencias con la malla.
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes := []
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
			else PackedInt32Array(range(verts.size()))
	var shaped_by_name := {}
	for style in Ears.STYLES:
		shaped_by_name[Ears.shape_name(style)] = Ears.deform(style, verts, s)
	# Complexión y constitución: también formas de mezcla (BodyShape), una por cuerpo, que
	# se suman a la de las orejas (no tocan los mismos vértices).
	shaped_by_name.merge(BodyShape.deform_all(verts, s, bones, indices))
	for shape_name in shaped_by_name:
		mesh.add_blend_shape(shape_name)
		var shaped: PackedVector3Array = shaped_by_name[shape_name]
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = shaped
		shape[Mesh.ARRAY_NORMAL] = Ears.deform_normals(verts, shaped, arrays[Mesh.ARRAY_NORMAL], indices, s)
		shape[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
		shapes.append(shape)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, {}, flags)
	mesh.surface_set_material(0, source.surface_get_material(0))
	_zoned_meshes[source] = mesh
	return mesh


## Pone la barba del estilo dado ("ninguna" la quita).
func _set_beard(style: String) -> bool:
	if not BEARD_STYLES.has(style):
		push_warning("No existe la barba «%s» (hay: %s)." % [style, ", ".join(BEARD_STYLES)])
		return false
	if _face.get("barba", "") == style and (_beard != null or style == "ninguna"):
		return true
	if _beard:
		_beard.queue_free()
		_beard = null
	if style == "ninguna" or _head == null:
		return true
	var path := BEARD_PATH % style
	var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene == null:
		push_warning("Falta el modelo de la barba «%s»." % style)
		return false
	var body := _skinned_mesh()
	if not _beard_meshes.has(style):
		var parts := []
		var source := scene.instantiate() as Node3D
		for node in source.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			parts.append([String(mi.name), _skin_beard_mesh(mi.mesh, body)])
		source.free()
		_beard_meshes[style] = parts
	_beard = Node3D.new()
	_beard.name = "Barba"
	var skinned := body != null and (_beard_meshes[style] as Array).all(func(p): return p[1] != null)
	if skinned:
		# Junto al cuerpo y con su misma piel (Skin), para deformarse igual que él.
		body.get_parent().add_child(_beard)
		_beard.transform = Transform3D.IDENTITY
	else:
		_beard.transform = _head_offset
		_head.add_child(_beard)
	for part in _beard_meshes[style]:
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		_beard.add_child(mi)
		if skinned:
			mi.mesh = part[1]
			mi.transform = body.transform
			mi.skin = body.skin
			mi.skeleton = mi.get_path_to(_skeleton)
		else:
			var original := scene.instantiate() as Node3D
			var found := original.find_child(part[0], true, false) as MeshInstance3D
			mi.mesh = found.mesh if found else null
			original.free()
		if String(part[0]).begins_with("Sombra"):
			mi.material_override = _stubble_material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.material_override = _beard_material
	return true


## Copia de una malla de barba (en el OBJ en T-pose) en el espacio de la malla del cuerpo y
## con los pesos de hueso de la piel que tiene debajo (el UV2 de cada vértice dice cuál es:
## índice = x + 256·y, lo pone art/pelo/crear_pelo.gd). null si no se puede.
func _skin_beard_mesh(source: Mesh, body: MeshInstance3D) -> ArrayMesh:
	if source == null or body == null or body.skin == null:
		return null
	var arrays := source.surface_get_arrays(0)
	var refs = arrays[Mesh.ARRAY_TEX_UV2]
	var body_arrays := body.mesh.surface_get_arrays(0)
	var body_bones = body_arrays[Mesh.ARRAY_BONES]
	var body_weights = body_arrays[Mesh.ARRAY_WEIGHTS]
	if not refs is PackedVector2Array or not body_bones is PackedInt32Array:
		return null
	var body_count := (body_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per: int = body_bones.size() / body_count
	var head_bind := -1
	for i in body.skin.get_bind_count():
		if String(body.skin.get_bind_name(i)) == String(_head.bone_name):
			head_bind = i
	if head_bind == -1:
		return null
	var s := body.get_aabb().size.y / HAIR_SOURCE_HEIGHT
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(verts.size() * per)
	weights.resize(verts.size() * per)
	for i in verts.size():
		var ref: Vector2 = refs[i]
		var b := clampi(roundi(ref.x) + 256 * roundi(ref.y), 0, body_count - 1)
		var h := 1.0 - smoothstep(BEARD_RIGID_BOTTOM, BEARD_RIGID_TOP, verts[i].y)
		# Pesos de la piel (por h) más la cabeza (por 1 - h); se quedan los más fuertes.
		var ids := [head_bind]
		var ws := [1.0 - h]
		for k in per:
			var w: float = body_weights[b * per + k] * h
			if w <= 0.0:
				continue
			var bone: int = body_bones[b * per + k]
			var at := ids.find(bone)
			if at == -1:
				ids.append(bone)
				ws.append(w)
			else:
				ws[at] += w
		var order := range(ids.size())
		order.sort_custom(func(x, y): return ws[x] > ws[y])
		var total := 0.0
		for k in mini(per, order.size()):
			total += ws[order[k]]
		for k in per:
			var use := k < order.size() and total > 0.0
			bones[i * per + k] = ids[order[k]] if use else 0
			weights[i * per + k] = ws[order[k]] / total if use else 0.0
		verts[i] = verts[i] * s
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return mesh


## Pone las orejas del estilo dado: las humanas son las del cuerpo tal cual; las demás, sus
## formas de mezcla (Ears).
func _set_ears(style: String) -> bool:
	if style != "humanas" and not Ears.STYLES.has(style):
		push_warning("No existen las orejas «%s» (hay: %s)." % [style, ", ".join(EAR_STYLES)])
		return false
	var body := _skinned_mesh() if _skeleton else null
	if body == null or body.mesh == null:
		return style == "humanas"
	var found := style == "humanas"
	for other in Ears.STYLES:
		var index := body.find_blend_shape_by_name(Ears.shape_name(other))
		if index != -1:
			body.set_blend_shape_value(index, 1.0 if other == style else 0.0)
			found = found or other == style
	return found


## Pone la complexión (BodyShape.STYLES; la primera es el cuerpo tal cual), con la
## constitución que ya tenga. La cara también cambia un poco (pestañas y labios).
func set_body(style: String) -> bool:
	if not BodyShape.STYLES.has(style):
		push_warning("No existe la complexión «%s» (hay: %s)." % [style, ", ".join(BodyShape.STYLES)])
		return false
	if not _apply_body_shape(style, _body_build):
		return false
	_body_style = style
	if _pose:
		_pose.shoulders = STRONG_SHOULDERS[style]
	if _face_material:
		_face_material.set_shader_parameter("feminine", 1.0 if style == "femenino" else 0.0)
	_update_muscle()
	return true


## Complexión puesta.
func get_body() -> String:
	return _body_style


## Pone la constitución (BodyShape.BUILDS; la primera es el cuerpo tal cual, «grande» es más
## musculoso y más alto), con la complexión que ya tenga. El cuerpo grande también cambia de
## proporciones y separa más los brazos (HeroPose.strong).
func set_build(build: String) -> bool:
	if not BodyShape.BUILDS.has(build):
		push_warning("No existe la constitución «%s» (hay: %s)." % [build, ", ".join(BodyShape.BUILDS)])
		return false
	if not _apply_body_shape(_body_style, build):
		return false
	_body_build = build
	if _pose:
		_pose.strong = 1.0 if build == "grande" else 0.0
	scale = Vector3.ONE * float(BUILD_SCALE[build])
	_update_muscle()
	return true


## Constitución puesta.
func get_build() -> String:
	return _body_build


## Relieve de los músculos en la piel (MUSCLE): solo con el cuerpo grande.
func _update_muscle() -> void:
	if not _skin_material is ShaderMaterial:
		return
	var relief: Array = MUSCLE.get(_body_style, MUSCLE[BodyShape.STYLES[0]]) \
			if _body_build == "grande" else [0.0, 0.0]
	_skin_material.set_shader_parameter("muscle", relief[0])
	_skin_material.set_shader_parameter("muscle_chest", relief[1])


## Pone a 1 la forma del cuerpo de esa complexión y constitución y a 0 las demás. false si
## ese cuerpo no está en la malla (sin malla, solo vale el de la malla tal cual).
func _apply_body_shape(style: String, build: String) -> bool:
	var wanted := BodyShape.shape_name(style, build)
	var body := _skinned_mesh() if _skeleton else null
	if body == null or body.mesh == null:
		return wanted == ""
	if wanted != "" and body.find_blend_shape_by_name(wanted) == -1:
		return false
	for body_def in BodyShape.shaped_bodies():
		var shape := BodyShape.shape_name(body_def[0], body_def[1])
		var index := body.find_blend_shape_by_name(shape)
		if index != -1:
			body.set_blend_shape_value(index, 1.0 if shape == wanted else 0.0)
	return true


## Peso de la forma del cuerpo de esa complexión y constitución (0 si no está puesta, o si es
## el de la malla tal cual, que no tiene forma).
func body_shape_weight(style: String, build: String = BodyShape.BUILDS[0]) -> float:
	var body := _skinned_mesh() if _skeleton else null
	var shape := BodyShape.shape_name(style, build)
	if body == null or shape == "":
		return 0.0
	var index := body.find_blend_shape_by_name(shape)
	return body.get_blend_shape_value(index) if index != -1 else 0.0


## Peso de la forma de las orejas del estilo dado en el cuerpo (0 si no está puesta).
func ear_shape_weight(style: String) -> float:
	var body := _skinned_mesh() if _skeleton else null
	if body == null:
		return 0.0
	var index := body.find_blend_shape_by_name(Ears.shape_name(style))
	return body.get_blend_shape_value(index) if index != -1 else 0.0


## Color de la piel (el tono medio que tendrá). Tiñe el cuerpo, la nariz y las orejas, y
## la cara adapta a él los labios, las sombras y el rubor.
func set_skin_color(color: Color) -> void:
	_skin_color = color
	var tint := Color(minf(1.0, color.r / SKIN_TEXTURE_TONE.r), minf(1.0, color.g / SKIN_TEXTURE_TONE.g),
			minf(1.0, color.b / SKIN_TEXTURE_TONE.b))
	for material in [_skin_material, _nose_material]:
		if material is ShaderMaterial:
			(material as ShaderMaterial).set_shader_parameter("skin_tint", tint)
		elif material is StandardMaterial3D:
			(material as StandardMaterial3D).albedo_color = tint
	if _face_material:
		_face_material.set_shader_parameter("skin_tint", tint)


func get_skin_color() -> Color:
	return _skin_color


## Prepara las cejas 3D sobre la lámina de la cara (se construyen al elegir el estilo).
func _setup_brows(sheet: MeshInstance3D) -> void:
	_brows = Brows.new(sheet.mesh)
	_brow_material = Brows.make_material()
	_brow_node = MeshInstance3D.new()
	_brow_node.name = "Cejas"
	_brow_node.transform = sheet.transform
	_brow_node.material_override = _brow_material
	_brow_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.get_parent().add_child(_brow_node)


## Pone las cejas del estilo dado ("ninguna" las quita).
func _set_brows(style: String) -> bool:
	if _brow_node == null:
		return false
	if style == "ninguna":
		_brow_node.visible = false
		return true
	if not Brows.STYLES.has(style):
		push_warning("No existen las cejas «%s» (hay: %s)." % [style, ", ".join(BROW_STYLES)])
		return false
	if not _brow_meshes.has(style):
		_brow_meshes[style] = _brows.build(style)
	_brow_node.mesh = _brow_meshes[style]
	_brow_node.visible = true
	return true


## Pone la nariz del estilo dado ("ninguna" la quita).
func _set_nose(style: String) -> bool:
	if _nose_node == null:
		return false
	if style == "ninguna":
		_nose_node.visible = false
		return true
	if not Noses.STYLES.has(style):
		push_warning("No existe la nariz «%s» (hay: %s)." % [style, ", ".join(NOSE_STYLES)])
		return false
	if not _nose_meshes.has(style):
		_nose_meshes[style] = Noses.build(style, _brows, _nose_uv, _face_zones)
	_nose_node.mesh = _nose_meshes[style]
	_nose_node.visible = true
	return true


## Zonas de la piel ([rosado, brillo, fino]) en un punto de la cara (en el OBJ), con las mismas
## cuentas que el cuerpo (_zoned_body_mesh), para que la nariz no se distinga de la mejilla.
static func _face_zones(q: Vector3) -> Vector3:
	var z := Vector3.ZERO
	for zone in SKIN_ZONES:
		if zone.has("at"):
			var at: Vector3 = zone["at"]
			var d := Vector3(absf(q.x), q.y, q.z).distance_to(at) / float(zone["r"])
			var zz: Array = zone["z"]
			z = z.max(Vector3(zz[0], zz[1], zz[2]) * exp(-d * d))
	return z


## Cambia rasgos de la cara. Acepta cualquiera de las claves de DEFAULT_FACE; las que no
## vengan se quedan como estaban. Devuelve false si algún valor no existe.
func set_face(options: Dictionary) -> bool:
	if _face_material == null:
		return false
	var ok := true
	for key in options:
		var value = options[key]
		match key:
			"ojos":
				ok = _set_style("eye_style", EYE_STYLES, value) and ok
			"cejas":
				if not _set_brows(value):
					ok = false
					continue
			"boca":
				ok = _set_style("mouth_style", MOUTH_STYLES, value) and ok
			"nariz":
				if not _set_nose(value):
					ok = false
					continue
			"orejas":
				if not _set_ears(value):
					ok = false
					continue
			"barba":
				if not _set_beard(value):
					ok = false
					continue
			"color_ojos":
				_face_material.set_shader_parameter("eye_color", value)
			"tamano_ojos":
				_face_material.set_shader_parameter("eye_size", value)
			"rubor":
				_face_material.set_shader_parameter("blush", value)
			"pecas":
				if not FRECKLES.has(value):
					push_warning("No existen las pecas «%s» (hay: %s)." % [value, ", ".join(FRECKLES.keys())])
					ok = false
					continue
				for material in [_skin_material, _nose_material]:
					if material is ShaderMaterial:
						(material as ShaderMaterial).set_shader_parameter("freckles", FRECKLES[value])
			"marca", "color_marca", "cicatriz":
				# Solo los lleva el adulto (AdultModel).
				pass
			_:
				push_warning("Rasgo de la cara desconocido: «%s»." % key)
				ok = false
				continue
		_face[key] = value
	return ok


## Rasgos de la cara en uso (las mismas claves que DEFAULT_FACE).
func get_face() -> Dictionary:
	return _face.duplicate()


func _set_style(param: String, styles: Array, value) -> bool:
	var index := styles.find(value)
	if index == -1:
		push_warning("No existe el estilo «%s» (hay: %s)." % [value, ", ".join(styles)])
		return false
	_face_material.set_shader_parameter(param, index)
	return true


## Parpadeo cada pocos segundos.
func _update_blink(delta: float) -> void:
	if not _has_eyes():
		return
	if _blink_time < 0.0:
		_blink_wait -= delta
		if _blink_wait <= 0.0:
			_blink_time = 0.0
		return
	_blink_time += delta
	var k := _blink_time / BLINK_TIME
	if k >= 1.0:
		_blink_time = -1.0
		_blink_wait = randf_range(BLINK_EVERY.x, BLINK_EVERY.y)
		k = 0.0
	_set_blink(sin(k * PI))


func _has_eyes() -> bool:
	return _face_material != null


## Cierra los ojos: 0 abiertos, 1 cerrados.
func _set_blink(amount: float) -> void:
	_face_material.set_shader_parameter("blink", amount)


func _skinned_mesh() -> MeshInstance3D:
	for node in _skeleton.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin != null:
			return node
	return null


## Cambia el peinado ("" lo quita, igual que "calvo"). Devuelve false si ese peinado no existe.
func set_hair(hair_name: String) -> bool:
	if _head == null or _hair_material == null:
		return false
	if _hair:
		_hair.queue_free()
		_hair = null
	_hair_name = ""
	if hair_name == "":
		return true
	var hairs: Dictionary = HAIRS[CURRENT]
	if not hairs.has(hair_name):
		push_warning("No existe el peinado «%s»." % hair_name)
		return false
	var path: String = hairs[hair_name]
	if path == "":
		# Calvo: sin malla de pelo.
		_hair_name = hair_name
		return true
	var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene == null:
		push_warning("No existe el peinado «%s»." % hair_name)
		return false
	_hair = scene.instantiate() as Node3D
	_hair_name = hair_name
	_hair.transform = _head_offset
	_head.add_child(_hair)
	for node in _hair.find_children("*", "MeshInstance3D", true, false):
		# La goma de la coleta y el moño trae su propio color.
		if not String(node.name).begins_with("Goma"):
			(node as MeshInstance3D).material_override = _hair_material
	return true


## Peinado puesto ("" si no hay).
func get_hair() -> String:
	return _hair_name


## Centro de la cara en el mundo (o la altura de la cabeza si no hay cara).
func face_center() -> Vector3:
	# Se llama cada fotograma con el Espejo abierto: la lámina se busca una sola vez.
	if _face_sheet == null and _face_material != null and _head != null:
		for node in _head.find_children("*", "MeshInstance3D", true, false):
			if (node as MeshInstance3D).material_override == _face_material:
				_face_sheet = node
				break
	if _face_sheet != null:
		return (_face_sheet.global_transform * _face_sheet.get_aabb()).get_center()
	return global_position + global_basis.y * STACK_HEIGHT * 0.85


## Pone el aspecto de un personaje (nombre aparte): peinado, colores y cara. Lo usan el
## jugador del mundo y la vista previa de la pantalla de creación.
## Enseña el equipo puesto: hueco → campo «model» de GameData.GEAR. Solo lo hace el adulto (AdultModel).
func wear_gear(_models: Dictionary, _looks := {}) -> void:
	pass


## Se encoge por un golpe que lo empuja hacia ese lado del mundo; cae de espaldas; se levanta. Solo el adulto.
func flinch(_way: Vector3, _force := 1.0) -> void:
	pass


## Esquiva hacia `way` con un empujón de `speed` m/s que se frena a `brake` m/s². Solo el adulto.
func dodge(_way: Vector3, _speed: float, _brake: float) -> void:
	pass


func fall() -> void:
	pass


func get_up() -> void:
	pass


## Está en el suelo, cayendo o levantándose.
func is_lying() -> bool:
	return false


## Los ataques (null si el modelo no sabe pelear). Solo el adulto.
func combat() -> HeroCombat:
	return null


## El arma que lleva, o null; su origen está en la empuñadura.
func weapon_node() -> Node3D:
	return null


func apply_profile(profile: CharacterProfile) -> void:
	var look := profile.appearance
	var hair: String = look.get("pelo", DEFAULT_HAIR)
	if hair != get_hair():
		set_hair(hair)
	set_body(look.get("cuerpo", BodyShape.STYLES[0]))
	set_build(look.get("constitucion", BodyShape.BUILDS[0]))
	set_hair_color(profile.color("color_pelo"))
	set_skin_color(profile.color("color_piel"))
	var face := {"color_ojos": profile.color("color_ojos")}
	for key in ["cejas", "ojos", "boca", "nariz", "orejas", "barba", "pecas"]:
		face[key] = look.get(key, DEFAULT_FACE[key])
	set_face(face)


## Color del pelo; las cejas y la barba lo siguen, un poco más oscuras.
func set_hair_color(color: Color) -> void:
	if _hair_material:
		_hair_material.set_shader_parameter("hair_color", color)
	if _beard_material:
		_beard_material.set_shader_parameter("hair_color", color.darkened(0.1))
		_stubble_material.set_shader_parameter("hair_color", color.darkened(0.25))
	if _brow_material:
		_brow_material.set_shader_parameter("brow_color", color.darkened(0.15))


## Añade al AnimationPlayer del modelo las animaciones de ANIMATIONS[CURRENT], cada
## una con el nombre de su papel, en bucle si toca y sin avance horizontal.
func _load_animations() -> void:
	var files: Dictionary = ANIMATIONS.get(CURRENT, {})
	if files.is_empty() or _skeleton == null:
		return
	if _anim == null:
		_anim = AnimationPlayer.new()
		_model.add_child(_anim)
	var clips := {}
	for role in files:
		var scene := _load_core(files[role])
		if scene == null:
			push_warning("No se pudo cargar la animación %s" % files[role])
			continue
		var source := scene.instantiate()
		var player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player and not player.get_animation_list().is_empty():
			var clip := player.get_animation(player.get_animation_list()[0]).duplicate(true) as Animation
			clip.loop_mode = Animation.LOOP_LINEAR if role in LOOPING else Animation.LOOP_NONE
			clips[role] = clip
		source.free()
	# La misma bajada de cadera para todos los clips, medida en el de reposo: así se
	# conservan las diferencias entre ellos (agacharse, subir al saltar).
	var reference: Animation = clips.get("idle", clips.values()[0] if not clips.is_empty() else null)
	var hips_drop := _hips_drop(reference)
	var library := AnimationLibrary.new()
	for role in clips:
		_strip_root_motion(clips[role], hips_drop)
		_soften_hands(clips[role])
		library.add_animation(role, clips[role])
	# Los clips apuntan a «Skeleton3D:hueso» desde la raíz del modelo, que es el padre
	# del AnimationPlayer (su root_node por defecto, «..»).
	if _anim.has_animation_library(""):
		_anim.remove_animation_library("")
	_anim.add_animation_library("", library)


## Cuánto hay que bajar la cadera de los clips para que el personaje pise el suelo.
## Los clips de Mixamo («Without Skin») guardan la cadera a su altura sobre el suelo,
## pero en el esqueleto del personaje la cadera en reposo está casi en el origen: sin
## esta corrección el personaje flota media altura por encima de su sombra.
func _hips_drop(reference: Animation) -> float:
	if reference == null:
		return 0.0
	for t in reference.get_track_count():
		if reference.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var bone := String(reference.track_get_path(t)).get_slice(":", 1)
		var index := _skeleton.find_bone(bone)
		if bone in HIP_BONES and index != -1 and reference.track_get_key_count(t) > 0:
			var first: Vector3 = reference.track_get_key_value(t, 0)
			return first.y - _skeleton.get_bone_rest(index).origin.y
	return 0.0


## Deja fija la posición horizontal de la cadera (conserva el sube y baja) y la baja
## `drop` para que los pies pisen el suelo.
func _strip_root_motion(clip: Animation, drop := 0.0) -> void:
	for t in clip.get_track_count():
		if clip.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var bone := String(clip.track_get_path(t)).get_slice(":", 1)
		if not bone in HIP_BONES or clip.track_get_key_count(t) == 0:
			continue
		var start: Vector3 = clip.track_get_key_value(t, 0)
		for k in clip.track_get_key_count(t):
			var v: Vector3 = clip.track_get_key_value(t, k)
			clip.track_set_key_value(t, k, Vector3(start.x, v.y - drop, start.z))


## Acerca los giros de dedos y muñecas a la pose de reposo (FINGER_CURL, WRIST_TURN).
func _soften_hands(clip: Animation) -> void:
	for t in clip.get_track_count():
		if clip.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(clip.track_get_path(t)).get_slice(":", 1)
		var index := _skeleton.find_bone(bone)
		if not bone.contains("Hand") or index == -1:
			continue
		var keep := WRIST_TURN if bone.ends_with("Hand") else FINGER_CURL
		var rest := _skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
		for k in clip.track_get_key_count(t):
			var q: Quaternion = clip.track_get_key_value(t, k)
			clip.track_set_key_value(t, k, rest.slerp(q, keep))


## Caja que envuelve todas las mallas, en el espacio de `root` (sin estar en el árbol).
func _local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var box := _xform_to(root, mi) * mi.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result


## Transformación de `node` a `root` (sin estar en el árbol).
func _xform_to(root: Node3D, node: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var n: Node = node
	while n != root and n is Node3D:
		xform = (n as Node3D).transform * xform
		n = n.get_parent()
	return xform


# --- Animación ------------------------------------------------------------------

func play_pickup() -> void:
	if not _play_clip("pickup"):
		_squash = maxf(_squash, 0.6)


## Mira a un punto del mundo (null: a nada en concreto). Solo sabe el adulto.
func look_at_point(_point: Variant) -> void:
	pass


## Si nada, y a qué altura del mundo está el agua. Solo sabe el adulto.
func swim(_on: bool, _level: float) -> void:
	pass


func is_swimming() -> bool:
	return false


## Expresión de la cara unos segundos, y la que tiene cuando no pasa nada (HeroFace.MOODS). Solo el adulto.
func show_mood(_mood: String, _seconds := 1.5) -> void:
	pass


func set_calm_mood(_mood: String) -> void:
	pass


## Cuánto se aparta la cabeza de su sitio al agacharse, en el mundo.
func head_shift() -> Vector3:
	return Vector3.ZERO


## Lleva una mano a un punto del mundo, si lo alcanza. Solo sabe el adulto.
func reach_for(_point: Vector3) -> bool:
	return false


## Recoge algo del suelo que está delante, en ese punto del mundo: se agacha, lo coge (`loot_taken`) y se lo guarda
## (`loot_stashed`). Devuelve false si no sabe o no puede. Solo sabe el adulto.
func pick_up(_point: Vector3) -> bool:
	return false


## Lo deja a medias, o se levanta más deprisa.
func cancel_pick_up() -> void:
	pass


func hurry_pick_up() -> void:
	pass


func is_picking() -> bool:
	return false


## Recogiendo y todavía agachado: no puede andar.
func is_planted() -> bool:
	return false


## A qué distancia tiene que quedar lo que va a coger (m).
func pickup_distance() -> float:
	return 0.5


## Hueco de la mano que recoge, para colgar de él lo que lleve.
func pickup_hand() -> Node3D:
	return null


func play_deliver() -> void:
	if not _play_clip("deliver"):
		_lean = 1.0


## Al celebrar salta (con el clip de salto si lo hay; si no, salto con giro).
func play_celebrate() -> void:
	if _play_clip("celebrate"):
		return
	if _find_clip("jump") != "":
		play_jump()
	else:
		_celebrate = 1.0


## Salta. Devuelve false si ya estaba en el aire.
func play_jump() -> bool:
	if is_jumping():
		return false
	var clip := _find_clip("jump")
	if clip != "":
		_anim_one_shot = clip
		_anim.play(clip, 0.08)
		_anim.seek(JUMP_START, true)
		_anim.speed_scale = JUMP_SPEED_PREP
	else:
		_hop = 1.0
	return true


## true mientras dura un salto (con su preparación y su caída).
func is_jumping() -> bool:
	return _hop > 0.0 or (_anim_one_shot != "" and _anim_one_shot == _find_clip("jump"))


## Altura a la que va el cuerpo sobre los pies (salto y rebote al andar), antes de
## la escala del jugador.
func body_lift() -> float:
	return _body.position.y * scale.y


## Llamar cada fotograma. speed01: 0 parado, 1 a velocidad máxima.
func animate(delta: float, speed01: float) -> void:
	# Con clips, el esqueleto hace el reposo, la marcha y el salto; el cuerpo entero
	# solo añade lo que no tenga clip (reverencia, aplastamiento, salto con giro) y la
	# subida mientras el clip de salto está en el aire.
	var clips := _anim != null
	if clips:
		_update_jump_clip()
		_animate_clips(speed01)
	if _pose:
		var still := speed01 <= 0.1 and _anim_one_shot == "" and not is_jumping()
		_pose.idle = move_toward(_pose.idle, 1.0 if still else 0.0, delta * 3.0)
	_update_blink(delta)
	_time += delta
	_walk_amount = lerpf(_walk_amount, clampf(speed01, 0.0, 1.0), minf(1.0, delta * 10.0))
	_walk_time += delta * 13.0 * _walk_amount
	_squash = move_toward(_squash, 0.0, delta * 4.0)
	_lean = move_toward(_lean, 0.0, delta * 5.0)
	_celebrate = move_toward(_celebrate, 0.0, delta * 1.4)
	var hop_before := _hop
	_hop = move_toward(_hop, 0.0, delta / JUMP_TIME)
	if hop_before > 0.0 and _hop == 0.0:
		_squash = maxf(_squash, 0.5)  # aterriza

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
	jump += _jump_height()
	var bow := sin(_lean * PI)
	var sq := _squash * sin(_squash * PI)

	# El cuerpo gira sobre los pies (y = 0). Delante es -Z: inclinarse hacia delante
	# es girar en -X.
	_body.position.y = absf(step) * 0.06 * walk + jump
	var lean_x := -0.1 * walk - 0.35 * bow + 0.08 * cheer
	var sway := 0.0 if clips else sin(_time * 1.6) * 0.015 * (1.0 - walk)
	var waddle := step * 0.09 * walk + sway
	_body.rotation = Vector3(lean_x, spin + step * 0.06 * walk, waddle)
	_body.scale = Vector3(1.0 + sq * 0.1 + cheer * 0.04, 1.0 + breathe * 0.015 * (1.0 - walk) - sq * 0.13, 1.0 + sq * 0.1 + cheer * 0.04)


## Altura del salto en este momento: con clip, en su tramo en el aire; sin clip, por
## el salto por código.
func _jump_height() -> float:
	if _hop > 0.0:
		return sin((1.0 - _hop) * PI) * JUMP_HEIGHT
	if _anim and _anim_one_shot != "" and _anim.current_animation == _anim_one_shot \
			and _anim_one_shot == _find_clip("jump"):
		var t := _anim.current_animation_position
		if t > JUMP_AIR_FROM and t < JUMP_AIR_TO:
			return sin((t - JUMP_AIR_FROM) / (JUMP_AIR_TO - JUMP_AIR_FROM) * PI) * JUMP_HEIGHT
	return 0.0


# --- Animaciones con esqueleto (si el modelo las tiene) ----------------------------

## Velocidad del clip de salto según el tramo y fin del salto al recuperarse.
func _update_jump_clip() -> void:
	var jump := _find_clip("jump")
	if jump == "" or _anim_one_shot != jump or _anim.current_animation != jump:
		_anim.speed_scale = 1.0
		return
	var t := _anim.current_animation_position
	if t >= JUMP_END:
		_anim_one_shot = ""
		_anim.speed_scale = 1.0
	elif t < JUMP_AIR_FROM:
		_anim.speed_scale = JUMP_SPEED_PREP
	elif t < JUMP_AIR_TO:
		_anim.speed_scale = JUMP_SPEED_AIR
	else:
		_anim.speed_scale = JUMP_SPEED_LAND


func _animate_clips(speed01: float) -> void:
	var moving := speed01 > 0.1
	if _anim_one_shot != "":
		# El salto se termina aunque se mueva; los demás clips de una vez los corta
		# moverse.
		if not moving or _anim_one_shot == _find_clip("jump"):
			return
	_anim_one_shot = ""
	var wanted := "idle"
	if moving:
		if speed01 >= RUN_FROM and _find_clip("run") != "":
			wanted = "run"
		else:
			wanted = "walk"
	var clip := _find_clip(wanted)
	if clip == "":
		clip = _find_clip("walk") if moving else ""
	if clip != "" and _anim.current_animation != clip:
		_anim.play(clip, _clip_blend)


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
