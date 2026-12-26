class_name HeroGestures
extends SkeletonModifier3D
## Gestos del protagonista adulto encima de los clips y de HeroPose (va detrás de él, como hijo del
## esqueleto). Valen para los cuatro cuerpos, porque todo se mide en su propio esqueleto:
## - Mirada: ojos, cabeza, cuello y un poco el pecho van hacia un punto (look). Los ojos llegan
##   antes que la cabeza. Sin nada que mirar, pasea la vista cuando está quieto.
## - Manos: cada una pasa poco a poco a una de HANDS, con el pulgar aparte.
## - Alcance: una mano va hasta un punto (reach) y la agarra; el cuerpo se inclina y, si está
##   quieto, dobla las rodillas para llegar.
##
## Los giros son en el espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## Lo más que se mira de lado y arriba o abajo (cabeza y ojos juntos), en grados. Lo que queda más
## allá de LOOK_LOST de lado no se mira.
const LOOK_SIDE := 72.0
const LOOK_UP := 35.0
const LOOK_DOWN := 48.0
const LOOK_LOST := 105.0
## Lo más que giran los ojos en su cuenca, en grados: de lado y en vertical.
const EYE_SIDE := 24.0
const EYE_VERTICAL := 15.0
## Parte del giro que hace la cabeza (el resto, los ojos) y cómo se reparte entre los huesos.
const HEAD_SHARE := 0.75
const HEAD_BONES := {"Spine2": 0.12, "Neck": 0.33, "Head": 0.55}
## Rapidez de la cabeza y de los ojos.
const HEAD_RATE := 5.0
const EYE_RATE := 22.0
## Paseo de la vista sin nada que mirar: hasta dónde (grados) y cada cuánto cambia (segundos).
const WANDER := Vector2(26.0, 7.0)
const WANDER_EVERY := Vector2(1.6, 4.5)
## Saltos pequeños de los ojos aunque se mire algo fijo.
const DART := 1.6
const DART_EVERY := Vector2(0.5, 1.8)

## Posturas de la mano, en grados: lo que dobla cada falange de los dedos (índice, corazón, anular y
## meñique), lo que se separan entre sí, y el pulgar (cuánto se cruza sobre la palma, y sus dos
## últimas falanges). Con «side», los dedos no parten de como están en la malla, donde el índice se va
## hacia el pulgar y cada uno trae su curva: lo que se dobla cada falange cuenta desde la palma recta, y
## side es hacia dónde apunta cada dedo (+, hacia el pulgar). «thumb_side» separa el pulgar de la palma.
## «varita_firme» la agarra a puño cerrado; «varita_fina», con el índice a lo largo y el meñique suelto (WandMoves.STYLES).
## «mango» y «mango_mujer» rodean la empuñadura de la espada: cada falange está doblada hasta que toca el cuero
## (medido con la malla de la mano, el mango de art/meshy/mango.py y AdultModel.SWORD_GRIP; si cambia uno, cambian).
const HANDS := {
	"abierta": {"fingers": [[-4, 2, 2], [-4, 2, 2], [-4, 2, 2], [-4, 2, 2]], "spread": 7.0, "thumb": [-12, -4, -4]},
	"suelta": {"fingers": [[16, 22, 10], [20, 26, 12], [24, 28, 13], [27, 28, 13]], "side": [4, 0, -4, -8], "spread": 0.0, "thumb": [8, 12, 10]},
	"punio": {"fingers": [[72, 92, 52], [76, 94, 54], [78, 94, 54], [80, 92, 52]], "spread": -1.0, "thumb": [30, 42, 52], "palm": 14.0},
	"carrera": {"fingers": [[34, 52, 28], [44, 60, 32], [50, 62, 34], [52, 60, 32]], "spread": 0.0, "thumb": [22, 18, 14], "palm": 12.0},
	"agarre": {"fingers": [[38, 46, 26], [40, 48, 28], [42, 50, 28], [44, 50, 28]], "spread": 3.0, "thumb": [30, 18, 18], "palm": 10.0},
	"varita_firme": {"fingers": [[42, 58, 34], [50, 64, 36], [56, 66, 38], [60, 66, 38]], "spread": 0.0, "thumb": [32, 22, 16], "palm": 12.0},
	"varita_fina": {"fingers": [[14, 26, 14], [40, 56, 30], [40, 48, 26], [30, 36, 18]], "spread": 4.0, "thumb": [28, 10, 6], "palm": 6.0},
	"delicada": {"fingers": [[2, 8, 5], [18, 20, 10], [14, 16, 8], [2, 10, 6]], "side": [5, 0, -4, -10], "spread": 0.0, "thumb": [10, 12, 8]},
	"mango": {"fingers": [[25, 51, 35], [50, 50, 53], [54, 46, 38], [50, 36, 22]], "spread": -1.0, "thumb": [33, 15, 9], "thumb_side": 8.0, "palm": 10.0},
	"mango_mujer": {"fingers": [[19, 44, 33], [34, 64, 28], [48, 42, 40], [38, 38, 22]], "spread": -1.0, "thumb": [27, 4, 14], "thumb_side": 2.0, "palm": 10.0},
	"nado": {"fingers": [[4, 7, 4], [5, 8, 4], [6, 8, 4], [7, 9, 5]], "side": [2, 0, -2, -4], "spread": 0.0, "thumb": [6, 6, 4], "palm": 6.0},
	"cuerda": {"fingers": [[34, 78, 42], [36, 80, 44], [44, 78, 44], [70, 88, 50]], "spread": 0.0, "thumb": [26, 20, 14]},
	"senalar": {"fingers": [[2, 4, 3], [76, 94, 54], [78, 94, 54], [80, 92, 52]], "spread": 0.0, "thumb": [30, 42, 52]},
}
const FINGERS := ["Index", "Middle", "Ring", "Pinky"]
## Quieto, lo que se cierran y abren los dedos sueltos al respirar (al ritmo de HeroPose), en grados.
const FINGER_BREATH := 2.5
## Rapidez con la que cambia la postura de la mano.
const HAND_RATE := 12.0

## Alcance: segundos que se queda la mano en el punto, rapidez al ir y al volver, y lo más lejos que
## se intenta, en largos de brazo desde el hombro y en grados desde delante.
const REACH_HOLD := 0.32
const REACH_GO := 5.5
const REACH_BACK := 2.8
const REACH_FAR := 2.4
const REACH_ANGLE := 115.0
## Para llegar a algo que está en el suelo: cuánto se inclinan la espalda y, quieto, la cadera (grados),
## y cuánto baja y se echa atrás la cadera (en largos de pierna).
const REACH_BEND := 54.0
const REACH_HIPS := 38.0
const REACH_CROUCH := 0.40
const REACH_SIT := 0.10
## Un brazo nunca se estira del todo.
const STRETCH := 0.97

## 1 quieto, 0 en marcha (lo pone AdultModel.animate).
var idle := 1.0
## Hacia dónde miran los ojos en la cabeza, en radianes (de lado, + a la izquierda del personaje, y
## hacia arriba). Lo lee AdultModel para el shader.
var eyes := Vector2.ZERO
## Sube cuando la vista salta lejos: buen momento para parpadear.
var jumped := false
## Cuánto se ha movido la cabeza por inclinarse a coger algo (espacio del esqueleto).
var lean := Vector3.ZERO
## Con false no hay ni paseo ni saltos de la vista (pruebas).
var restless := true

var _bones := {}
var _target: Variant = null
## Giro total que se quiere, el que lleva la cabeza, y los de paseo y salto de los ojos, en grados.
var _want := Vector2.ZERO
var _head := Vector2.ZERO
var _wander := Vector2.ZERO
var _wander_wait := 1.0
var _dart := Vector2.ZERO
var _dart_wait := 1.0
## Por lado: {weight, hold, point, hand, now (giros actuales de los dedos), amount}.
var _sides := {}
## Ejes de los dedos en el espacio de la mano, por hueso: [para doblarlo, para separarlo].
var _axes := {}
## Cómo está cada falange en la malla: lo que se dobla respecto a la anterior y lo que se va de lado.
var _bent := {}
## Avanza con cada mano: medio paso por lado.
var _breath_time := 0.0


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Spine", "Spine1", "Spine2", "Neck", "Head", "Hips"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)
	for side: String in ["Left", "Right"]:
		for key in ["Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]:
			_bones[side + key] = skeleton.find_bone("mixamorig_" + side + key)
		for finger in FINGERS + ["Thumb"]:
			for i in [1, 2, 3]:
				var key := "%sHand%s%d" % [side, finger, i]
				_bones[key] = skeleton.find_bone("mixamorig_" + key)
		for i in [1, 2, 3, 4]:
			_bones["%sHandPalm%d" % [side, i]] = skeleton.find_bone("mixamorig_%sHandPalm%d" % [side, i])
		_measure_toes(skeleton, side)
		_sides[side] = {"weight": 0.0, "hold": 0.0, "point": Vector3.ZERO, "hand": "", "now": {}, "amount": 0.0}
		_measure_hand(skeleton, side)


## Mira a un punto del mundo (null: a nada en concreto).
func look(point: Variant) -> void:
	_target = point


## Lleva una mano a un punto del mundo y la cierra al llegar. Devuelve false si no llega: está lejos
## o detrás.
func reach(point: Vector3) -> bool:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty():
		return false
	var at := skeleton.global_transform.affine_inverse() * point
	var chest := skeleton.get_bone_global_pose(_bones["Spine2"]).origin
	var arm := _length(skeleton, "LeftForeArm") + _length(skeleton, "LeftHand")
	if at.distance_to(chest) > arm * REACH_FAR or absf(rad_to_deg(atan2(at.x, at.z))) > REACH_ANGLE:
		return false
	var side := "Left" if at.x > 0.0 else "Right"
	# Si la otra mano ya está en ello y el punto no queda claramente a este lado, sigue ella.
	var other := "Right" if side == "Left" else "Left"
	if _sides[other]["hold"] > 0.0 and absf(at.x) < arm * 0.35:
		side = other
	var s: Dictionary = _sides[side]
	s["point"] = point if s["weight"] < 0.05 else (s["point"] as Vector3).lerp(point, 0.6)
	s["hold"] = REACH_HOLD
	return true


## Postura de una mano ("Left" o "Right"), de HANDS; "" es la del clip.
func set_hand(side: String, pose: String) -> void:
	_sides[side]["hand"] = pose


## Cuánto alcanza ahora mismo ese brazo su punto (0 a 1).
func reach_weight(side: String) -> float:
	return _sides[side]["weight"]


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty():
		return
	_reach_body(skeleton, delta)
	_gaze(skeleton, delta)
	for side: String in _sides:
		_reach_arm(skeleton, side)
		_hand(skeleton, side, delta)
	_toes_live(skeleton, delta)
	_twists(skeleton)
	_skirt(skeleton)


# --- Mirada -----------------------------------------------------------------------

func _gaze(skeleton: Skeleton3D, delta: float) -> void:
	var head: int = _bones["Head"]
	var rest := skeleton.get_bone_global_rest(head).basis.orthonormalized().inverse()
	# Dirección al punto, en grados, desde como lleva la cabeza el clip (o el cuerpo inclinado).
	var carried := skeleton.get_bone_global_pose(head).basis.orthonormalized() * rest
	var toward := Vector2.ZERO
	var seen := false
	if _target != null:
		var d: Vector3 = skeleton.global_transform.affine_inverse() * (_target as Vector3) - _eye_point(skeleton)
		seen = absf(_angles(d).x) < LOOK_LOST and d.length() > 0.05
		toward = _angles(carried.inverse() * d)
	_wait(delta)
	if not seen:
		toward = _wander * idle
	var want := Vector2(clampf(toward.x, -LOOK_SIDE, LOOK_SIDE), clampf(toward.y, -LOOK_DOWN, LOOK_UP))
	if want.distance_to(_want) > 22.0:
		jumped = true
	_want = want
	_head = _head.lerp(want * HEAD_SHARE, 1.0 - exp(-delta * HEAD_RATE))
	for key in HEAD_BONES:
		var part: float = HEAD_BONES[key]
		var side_axis := Vector3.UP.cross(_direction(Vector2(_head.x * part, 0.0))).normalized()
		HeroPose._apply(skeleton, _bones[key], Quaternion(carried * side_axis, -deg_to_rad(_head.y * part))
				* Quaternion(carried.y, deg_to_rad(_head.x * part)))
	# Los ojos ponen lo que falta desde donde ha quedado la cabeza de verdad.
	var turn := skeleton.get_bone_global_pose(head).basis.orthonormalized() * rest
	var left := _angles(turn.inverse() * carried * _direction(want)) + _dart
	var eye := Vector2(clampf(left.x, -EYE_SIDE, EYE_SIDE), clampf(left.y, -EYE_VERTICAL, EYE_VERTICAL))
	eyes = eyes.lerp(Vector2(deg_to_rad(eye.x), deg_to_rad(eye.y)), 1.0 - exp(-delta * EYE_RATE))


func _wait(delta: float) -> void:
	if not restless:
		_wander = Vector2.ZERO
		_dart = Vector2.ZERO
		return
	_wander_wait -= delta
	if _wander_wait <= 0.0:
		_wander_wait = randf_range(WANDER_EVERY.x, WANDER_EVERY.y)
		# Una de cada tres veces vuelve al frente.
		_wander = Vector2.ZERO if randf() < 0.34 else Vector2(randf_range(-1, 1) * WANDER.x, randf_range(-1, 0.6) * WANDER.y)
	_dart_wait -= delta
	if _dart_wait <= 0.0:
		_dart_wait = randf_range(DART_EVERY.x, DART_EVERY.y)
		_dart = Vector2(randf_range(-1, 1), randf_range(-0.6, 0.6)) * DART


## Punto entre los ojos, sin contar lo que gira la cabeza.
func _eye_point(skeleton: Skeleton3D) -> Vector3:
	var neck := skeleton.get_bone_global_pose(_bones["Neck"]).origin
	var head := skeleton.get_bone_global_pose(_bones["Head"]).origin
	return head + Vector3.UP * neck.distance_to(head) * 0.7


## Ángulos (de lado, arriba) de una dirección, en grados, y al revés.
static func _angles(d: Vector3) -> Vector2:
	return Vector2(rad_to_deg(atan2(d.x, d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


static func _direction(angles: Vector2) -> Vector3:
	var x := deg_to_rad(angles.x)
	var y := deg_to_rad(angles.y)
	return Vector3(sin(x) * cos(y), sin(y), cos(x) * cos(y))


# --- Alcance ----------------------------------------------------------------------

## Lo que ayuda el cuerpo entero: se inclina y, quieto, dobla las rodillas con los pies en su sitio.
func _reach_body(skeleton: Skeleton3D, delta: float) -> void:
	var low := 0.0
	var side_turn := 0.0
	var chest := skeleton.get_bone_global_pose(_bones["Spine2"]).origin
	var hips := skeleton.get_bone_global_pose(_bones["Hips"]).origin
	for side: String in _sides:
		var s: Dictionary = _sides[side]
		s["hold"] = maxf(s["hold"] - delta, 0.0)
		var going: bool = s["hold"] > 0.0
		s["weight"] = move_toward(s["weight"], 1.0 if going else 0.0, delta * (REACH_GO if going else REACH_BACK))
		if s["weight"] <= 0.0:
			continue
		var at := skeleton.global_transform.affine_inverse() * (s["point"] as Vector3)
		var w := smoothstep(0.0, 1.0, s["weight"])
		low = maxf(low, w * clampf((chest.y - at.y) / maxf(chest.y, 0.01), 0.0, 1.0))
		side_turn += w * clampf(atan2(at.x, maxf(at.z, 0.05)), -0.6, 0.6)
	lean = Vector3.ZERO
	if low <= 0.0 and side_turn == 0.0:
		return
	var head := skeleton.get_bone_global_pose(_bones["Head"]).origin
	var leg := _length(skeleton, "LeftLeg") + _length(skeleton, "LeftFoot")
	var drop := leg * REACH_CROUCH * low * idle
	if drop > 0.0:
		var feet := {}
		for side: String in _sides:
			feet[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
		var bone: int = _bones["Hips"]
		skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + Vector3(0, -drop, -leg * REACH_SIT * low * idle))
		HeroPose._apply(skeleton, bone, Quaternion(Vector3.RIGHT, deg_to_rad(REACH_HIPS) * low * idle))
		for side: String in _sides:
			var foot: Transform3D = feet[side]
			_two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", foot.origin, Vector3(0, 0, 1), 1.0)
			_face(skeleton, _bones[side + "Foot"], foot.basis.get_rotation_quaternion())
	for key in ["Spine", "Spine1", "Spine2"]:
		HeroPose._apply(skeleton, _bones[key], Quaternion(Vector3.RIGHT, deg_to_rad(REACH_BEND) * low / 3.0)
				* Quaternion(Vector3.UP, side_turn * 0.4 / 3.0))
	lean = skeleton.get_bone_global_pose(_bones["Head"]).origin - head


func _reach_arm(skeleton: Skeleton3D, side: String) -> void:
	var s: Dictionary = _sides[side]
	if s["weight"] <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, s["weight"])
	var hand := skeleton.get_bone_global_pose(_bones[side + "Hand"]).origin
	var at := skeleton.global_transform.affine_inverse() * (s["point"] as Vector3)
	# La palma, no la muñeca, es la que llega.
	var shoulder := skeleton.get_bone_global_pose(_bones[side + "Arm"]).origin
	at -= (at - shoulder).normalized() * _length(skeleton, side + "HandMiddle1")
	var out := Vector3.RIGHT if side == "Left" else Vector3.LEFT
	_two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", hand.lerp(at, w),
			out * 0.7 + Vector3.DOWN * 0.3 + Vector3.FORWARD, w)


## Cinemática inversa de dos huesos: gira `upper` y `lower` para que `tip` llegue a `goal`. La
## articulación de en medio se queda en su plano o, según `amount`, va hacia `pole`.
func _two_bones(skeleton: Skeleton3D, upper: String, lower: String, tip: String, goal: Vector3, pole: Vector3, amount: float) -> void:
	var a := skeleton.get_bone_global_pose(_bones[upper]).origin
	var b := skeleton.get_bone_global_pose(_bones[lower]).origin
	var c := skeleton.get_bone_global_pose(_bones[tip]).origin
	var la := a.distance_to(b)
	var lb := b.distance_to(c)
	var line := goal - a
	var far := clampf(line.length(), absf(la - lb) + 0.001, maxf((la + lb) * STRETCH, a.distance_to(c)))
	far = minf(far, (la + lb) * 0.9999)
	if line.length() < 1e-5:
		return
	var dir := line.normalized()
	var own := (b - a) - (c - a).normalized() * (b - a).dot((c - a).normalized())
	var bend := own.normalized().lerp(pole.normalized(), amount)
	bend -= dir * bend.dot(dir)
	if bend.length() < 1e-4:
		return
	var along := (la * la - lb * lb + far * far) / (2.0 * far)
	var middle := a + dir * along + bend.normalized() * sqrt(maxf(la * la - along * along, 0.0))
	HeroPose._apply(skeleton, _bones[upper], Quaternion((b - a).normalized(), (middle - a).normalized()))
	b = skeleton.get_bone_global_pose(_bones[lower]).origin
	c = skeleton.get_bone_global_pose(_bones[tip]).origin
	HeroPose._apply(skeleton, _bones[lower], Quaternion((c - b).normalized(), (a + dir * far - b).normalized()))


## Deja el hueso con ese giro en el espacio del esqueleto.
func _face(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var now := skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	HeroPose._apply(skeleton, bone, turn * now.inverse())


## Largo del hueso que acaba en `key`: lo que hay de su padre a él.
func _length(skeleton: Skeleton3D, key: String) -> float:
	return skeleton.get_bone_rest(_bones[key]).origin.length()


# --- Giro repartido -------------------------------------------------------------------

## Cuánto del giro se llevan los huesos de giro.
const TWIST := 0.85


## El antebrazo se retuerce con la mano, y el brazo y el muslo se destuercen hacia el tronco: así la
## piel gira poco a poco y no se estruja en la muñeca, el hombro ni la cadera.
func _twists(skeleton: Skeleton3D) -> void:
	for side: String in _sides:
		for spec in [["ForeArmTwist", "Hand", TWIST], ["ArmTwist", "Arm", -TWIST], ["UpLegTwist", "UpLeg", -TWIST], ["LegTwist", "Foot", TWIST]]:
			var bone := skeleton.find_bone("mixamorig_" + side + spec[0])
			var from: int = _bones[side + spec[1]]
			if bone == -1:
				continue
			var rest := skeleton.get_bone_rest(from).basis.get_rotation_quaternion()
			var pose := skeleton.get_bone_pose_rotation(from)
			# El pie no sigue la línea de la espinilla: su giro se mide en el espacio de ella.
			var moved := pose * rest.inverse() if spec[1] == "Foot" else rest.inverse() * pose
			_twist(skeleton, bone, moved, spec[2])
	var neck := skeleton.find_bone("mixamorig_NeckTwist")
	if neck != -1:
		var head: int = _bones["Head"]
		_twist(skeleton, neck, skeleton.get_bone_pose_rotation(head) * skeleton.get_bone_rest(head).basis.get_rotation_quaternion().inverse(), TWIST)


## La parte del giro alrededor del propio hueso, que va por su eje Y.
static func _twist(skeleton: Skeleton3D, bone: int, moved: Quaternion, share: float) -> void:
	var angle := wrapf(2.0 * atan2(moved.y, moved.w), -PI, PI)
	skeleton.set_bone_pose_rotation(bone, Quaternion(Vector3.UP, angle * share))


# --- Pies -------------------------------------------------------------------------

## Dedos del pie: quieto, se agarran un poco al suelo, uno detrás de otro; en marcha, sueltos. En grados.
const TOE_GRIP := 7.0
const TOE_RATE := 0.23
var _toes := []
var _toe_time := 0.0


func _measure_toes(skeleton: Skeleton3D, side: String) -> void:
	var base := skeleton.find_bone("mixamorig_%sToe11" % side)
	if base == -1:
		return
	# Todos tienen en reposo el giro de la base de los dedos.
	var axis := skeleton.get_bone_global_rest(base).basis.orthonormalized().inverse() * Vector3.RIGHT
	for toe in [1, 2, 3, 4, 5]:
		for part in [1, 2]:
			_toes.append([skeleton.find_bone("mixamorig_%sToe%d%d" % [side, toe, part]), axis, toe * 0.55 + (2.0 if side == "Left" else 0.0), part])


func _toes_live(skeleton: Skeleton3D, delta: float) -> void:
	_toe_time += delta
	for toe: Array in _toes:
		var grip := pow(maxf(sin(_toe_time * TAU * TOE_RATE + toe[2]), 0.0), 2.0) * TOE_GRIP * idle
		# La primera falange sube lo que baja la punta: el dedo se curva sin meterse en el suelo.
		skeleton.set_bone_pose_rotation(toe[0], Quaternion(toe[1], deg_to_rad(-grip * 0.6 if toe[3] == 1 else grip)))


## Holgura del faldón sobre el muslo: lo que sube de más, en proporción y siempre (radianes).
const SKIRT_ROOM := Vector2(1.18, 0.05)


## Cada tira del faldón sube con el muslo que va hacia ella (la tela descansa en él) y, si los dos se
## apartan, cae recta. El rebote lo pone luego HeroSprings.
func _skirt(skeleton: Skeleton3D) -> void:
	var hips := skeleton.get_bone_global_pose(_bones["Hips"]).basis.orthonormalized()
	var turned := hips * skeleton.get_bone_global_rest(_bones["Hips"]).basis.orthonormalized().inverse()
	var thighs := {}
	for side: String in _sides:
		thighs[side] = turned.inverse() * (skeleton.get_bone_global_pose(_bones[side + "Leg"]).origin
				- skeleton.get_bone_global_pose(_bones[side + "UpLeg"]).origin).normalized()
	for i in HeroSprings.SKIRT_CHAINS:
		var bone := skeleton.find_bone("mixamorig_Falda%d_1" % i)
		if bone == -1:
			return
		var turn := i * TAU / HeroSprings.SKIRT_CHAINS
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var lift := 0.0
		for side: String in thighs:
			var d: Vector3 = thighs[side]
			var near := smoothstep(-0.95, -0.1, out.x * (1.0 if side == "Left" else -1.0))
			lift = maxf(lift, atan2(d.dot(out), -d.y) * near)
		lift = minf(lift * SKIRT_ROOM.x, 1.75) + SKIRT_ROOM.y
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
		HeroPose._apply(skeleton, bone, Quaternion(turned * Vector3.DOWN.cross(out), lift))


# --- Manos ------------------------------------------------------------------------

## Ejes para doblar y separar cada dedo. En reposo todos los huesos de la mano tienen el mismo giro,
## así que valen los puntos de su reposo.
func _measure_hand(skeleton: Skeleton3D, side: String) -> void:
	var knuckle := func(finger: String) -> Vector3:
		var bone: int = _bones["%sHand%s1" % [side, finger]]
		var at := skeleton.get_bone_rest(bone).origin
		# Con huesos en la palma, el dedo sale de ellos.
		var from := skeleton.get_bone_parent(bone)
		return at if from == _bones[side + "Hand"] else at + skeleton.get_bone_rest(from).origin
	var forward: Vector3 = (knuckle.call("Middle") as Vector3).normalized()
	var to_index: Vector3 = (knuckle.call("Index") - knuckle.call("Pinky")).normalized()
	var palm := forward.cross(to_index).normalized() * (1.0 if side == "Left" else -1.0)
	for i in 4:
		_axes["%sHandPalm%d" % [side, i + 1]] = [forward.cross(palm).normalized(), palm]
	for finger in FINGERS + ["Thumb"]:
		for i in [1, 2, 3]:
			var key := "%sHand%s%d" % [side, finger, i]
			var next: int = _bones["%sHand%s%d" % [side, finger, mini(i + 1, 3)]]
			var along := skeleton.get_bone_rest(next).origin.normalized()
			if finger == "Thumb":
				# El pulgar se cierra cruzando la palma: primero hacia ella, y las puntas, por delante de
				# los dedos hacia el meñique.
				var over := palm * 0.3 - to_index if i == 1 else forward * 0.35 - to_index - palm * 0.45
				_axes[key] = [along.cross(over).normalized(), palm]
			else:
				_axes[key] = [along.cross(palm).normalized(), palm]
				if i == 3:
					_bent[key] = Vector2.ZERO
					continue
				var across := palm.cross(forward) * (1.0 if side == "Left" else -1.0)
				var now := Vector2(rad_to_deg(asin(along.dot(palm))), rad_to_deg(atan2(along.dot(across), along.dot(forward))))
				_bent[key] = now - (_bent["%sHand%s1" % [side, finger]] if i == 2 else Vector2.ZERO)


func _hand(skeleton: Skeleton3D, side: String, delta: float) -> void:
	var s: Dictionary = _sides[side]
	var wanted: String = s["hand"]
	if s["weight"] > 0.0:
		# Se abre al ir, y se cierra al llegar y mientras vuelve.
		wanted = "abierta" if s["hold"] > 0.0 and s["weight"] < 0.85 else "agarre"
	var k := 1.0 - exp(-delta * HAND_RATE)
	s["amount"] = lerpf(s["amount"], 0.0 if wanted == "" else 1.0, k)
	if s["amount"] < 0.002:
		s["now"] = {}
		return
	if wanted != "":
		var pose: Dictionary = HANDS[wanted]
		var live := 0.0
		if wanted == "suelta":
			_breath_time += delta * 0.5
			live = FINGER_BREATH * idle * sin(_breath_time * TAU * HeroPose.BREATH_RATE)
		for f in FINGERS.size():
			for i in 3:
				# El índice se separa hacia el pulgar y el meñique al otro lado.
				var apart: float = pose["spread"] * [1.0, 0.15, -0.6, -1.3][f] if i == 0 else 0.0
				var key := "%sHand%s%d" % [side, FINGERS[f], i + 1]
				var goal := Vector2(pose["fingers"][f][i] + live, apart)
				if pose.has("side"):
					goal += Vector2(0.0, pose["side"][f] if i == 0 else 0.0) - (_bent[key] as Vector2)
				_aim(s, key, goal, k)
		# La palma se ahueca por el lado del meñique.
		for i in 4:
			if _bones["%sHandPalm%d" % [side, i + 1]] != -1:
				_aim(s, "%sHandPalm%d" % [side, i + 1], Vector2(pose.get("palm", 0.0) * i / 3.0, 0.0), k)
		for i in 3:
			_aim(s, "%sHandThumb%d" % [side, i + 1], Vector2(pose["thumb"][i], pose.get("thumb_side", 0.0) if i == 0 else 0.0), k)
	var flip := 1.0 if side == "Left" else -1.0
	for key: String in s["now"]:
		var angles: Vector2 = s["now"][key]
		var axes: Array = _axes[key]
		var turn := Quaternion(axes[1], deg_to_rad(angles.y) * flip) * Quaternion(axes[0], deg_to_rad(angles.x))
		var bone: int = _bones[key]
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(rest * turn, s["amount"]))


func _aim(s: Dictionary, key: String, angles: Vector2, k: float) -> void:
	var now: Dictionary = s["now"]
	now[key] = (now[key] as Vector2).lerp(angles, k) if now.has(key) else angles
