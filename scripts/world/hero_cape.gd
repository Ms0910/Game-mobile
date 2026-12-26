class_name HeroCape
extends MeshInstance3D
## Capa del protagonista: una tela de COLS × ROWS puntos cogida a los hombros que cuelga, vuela y se aparta de la espalda y
## de las piernas. Aquí se mueven los puntos; la forma lisa, los pliegues y el dibujo son de assets/shaders/capa.gdshader.
## Todo en el mundo: el nodo no hereda el sitio de nadie.

const COLS := 8
const ROWS := 10
const SHADER := "res://assets/shaders/capa.gdshader"
## Un paso por fotograma, salvo que dure más que esto (s): así no va a tirones con ninguna frecuencia de pantalla.
const STEP := 1.0 / 45.0
## Peso (m/s²), la velocidad que conserva al cabo de un segundo y repasos de la tela por paso.
const FALL := 9.0
const AIR := 0.025
## Dentro del agua: lo que pesa, y la velocidad que conserva.
const WET := Vector2(-0.6, 0.004)
const PASSES := 3
## Lo que se abre abajo respecto a los hombros.
const FLARE := 1.55
const BODY := "mixamorig_"

var _skeleton: Skeleton3D
var _look: ShaderMaterial
## Sitio de cada punto con el cuerpo en reposo, en el esqueleto.
var _rest := PackedVector3Array()
var _now := PackedVector3Array()
var _old := PackedVector3Array()
var _across := PackedFloat32Array()
var _down := 0.0
## Lo que duró el paso anterior.
var _last := 1.0 / 60.0
var _time := 0.0
## Hasta dónde llega el cuerpo por detrás (z en reposo), en cada fila.
var _walls := PackedFloat32Array()
var _bones := {}
var _scale := 1.0
## Lleva un arma a la espalda, que sujeta la capa.
var held := false
## Altura del agua en el mundo (-INF, en seco): lo que quede por debajo flota y se frena.
var water := -INF


## `shoulder`, el hombro izquierdo en reposo; `neck`, la nuca; `back`, hasta dónde llega la espalda; `low`, a qué altura acaba; `rear`,
## lo que sobresale el cuerpo por detrás en cada tramo de 5 cm.
func setup(skeleton: Skeleton3D, shoulder: Vector3, neck: Vector3, back: float, low: float, look: Dictionary, rear: Dictionary) -> void:
	_skeleton = skeleton
	name = "Capa"
	top_level = true
	mesh = _grid()
	_look = ShaderMaterial.new()
	_look.shader = load(SHADER)
	for key: String in look:
		_look.set_shader_parameter(key, look[key])
	material_override = _look
	custom_aabb = AABB(Vector3.ONE * -2.5, Vector3.ONE * 5.0)
	var wide := shoulder.x * 0.92
	var top := neck.y - 0.035
	for r in ROWS:
		for c in COLS:
			var u := c / float(COLS - 1) * 2.0 - 1.0
			var t := r / float(ROWS - 1)
			var spread := lerpf(1.0, FLARE, smoothstep(0.1, 1.0, t))
			# Arriba rodea el cuello por detrás, de hombro a hombro.
			var line := Vector3(u * wide, lerpf(top, shoulder.y + 0.045, pow(absf(u), 1.6)), lerpf(back * 0.72, shoulder.z - 0.045, pow(absf(u), 2.4)))
			var hang := Vector3(u * wide * spread, lerpf(line.y, low, t), back - 0.03 + 0.05 * u * u * (1.0 - t))
			_rest.append(line if r == 0 else line.lerp(hang, smoothstep(0.0, 0.28, t)) * Vector3(0, 0, 1) + Vector3(hang.x, hang.y, 0))
	for r in ROWS:
		var y := _rest[r * COLS + COLS / 2].y
		var wall := 0.0
		for k in range(-1, 2):
			wall = minf(wall, rear.get(roundi(y * 20.0) + k, 0.0))
		# Por debajo de la cadera cae recta.
		_walls.append(minf(wall, _walls[r - 1] * 0.8 if r > 0 else back))
	for bone in ["Hips", "Spine2", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot", "LeftShoulder", "RightShoulder"]:
		_bones[bone] = skeleton.find_bone(BODY + bone)
	skeleton.skeleton_updated.connect(_on_pose)


func _exit_tree() -> void:
	_now.clear()


static func _grid() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 43:
		for c in 31:
			st.set_uv(Vector2(c / 30.0, r / 42.0))
			st.add_vertex(Vector3(c / 30.0, r / 42.0, 0))
	for r in 42:
		for c in 30:
			var a := r * 31 + c
			for i: int in [a, a + 1, a + 31, a + 1, a + 32, a + 31]:
				st.add_index(i)
	return st.commit()


## Lo que un hueso ha movido su parte del cuerpo desde el reposo, ya en el mundo.
func _moved(bone: String) -> Transform3D:
	var i: int = _bones[bone]
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(i) * _skeleton.get_bone_global_rest(i).affine_inverse()


func _on_pose() -> void:
	if not is_inside_tree() or not _skeleton.is_inside_tree():
		return
	var delta := get_process_delta_time()
	_time += delta
	var chest := _moved("Spine2")
	var hips := _moved("Hips")
	if _now.is_empty() or (_now[COLS / 2] - chest * _rest[COLS / 2]).length() > 1.2:
		_reset(chest)
	if delta > 0.0:
		var steps := clampi(ceili(delta / STEP), 1, 3)
		for i in steps:
			_step(chest, hips, minf(delta / steps, STEP))
	global_transform = Transform3D(Basis.IDENTITY, hips.origin + hips.basis.y * 0.9)
	var local := PackedVector3Array()
	local.resize(_now.size())
	for i in _now.size():
		local[i] = _now[i] - global_position
	# La fila de los hombros, sin el retraso de los pasos.
	for c in COLS:
		local[c] = _pin(chest, c) - global_position
	_look.set_shader_parameter("points", local)


func _reset(chest: Transform3D) -> void:
	_scale = chest.basis.get_scale().y
	_now.clear()
	for p in _rest:
		_now.append(chest * p)
	_old = _now.duplicate()
	_across.clear()
	for r in ROWS:
		_across.append(_rest[r * COLS].distance_to(_rest[r * COLS + 1]) * _scale)
	_down = (_rest[COLS * 2 + 3].distance_to(_rest[COLS + 3])) * _scale


## Dónde va cogido ese punto de arriba: el centro, con el pecho; los lados, con su hombro.
func _pin(chest: Transform3D, c: int) -> Vector3:
	var u := c / float(COLS - 1) * 2.0 - 1.0
	var at := chest * _rest[c]
	return at.lerp(_moved("LeftShoulder" if u > 0.0 else "RightShoulder") * _rest[c], smoothstep(0.2, 1.0, absf(u)) * 0.8)


func _step(chest: Transform3D, hips: Transform3D, long: float) -> void:
	var keep := long / _last * pow(AIR, long)
	var slow := long / _last * pow(WET.y, long)
	_last = long
	var gust := Vector3(sin(_time * 1.1), 0, cos(_time * 0.7)) * 0.25 + Vector3(sin(_time * 3.1), 0.0, sin(_time * 2.3 + 1.0)) * 0.2
	for i in range(COLS, _now.size()):
		var p := _now[i]
		var under := smoothstep(0.0, 0.08, water - p.y)
		_now[i] = p + (p - _old[i]) * lerpf(keep, slow, under) + (Vector3.DOWN * lerpf(FALL, WET.x, under) + gust * (1.0 - under * 0.6)) * _scale * long * long
		_old[i] = p
	for c in COLS:
		_now[c] = _pin(chest, c)
		_old[c] = _now[c]
	for pass_left in PASSES:
		for r in range(1, ROWS):
			for c in COLS:
				var i := r * COLS + c
				_tie(i - COLS, i, _down, r == 1)
				if c > 0:
					_tie(i - 1, i, _across[r], false)
				if r > 1:
					# Rigidez: no se dobla en pico.
					_tie(i - COLS * 2, i, _down * 1.86, r == 2, true)
	_avoid(chest, hips)


## Deja los dos puntos a `far` uno de otro. `fixed`: el primero no se mueve; `push`: solo si están más cerca.
func _tie(a: int, b: int, far: float, fixed: bool, push := false) -> void:
	var way := _now[b] - _now[a]
	var long := way.length()
	if long < 0.0001 or (push and long >= far):
		return
	way *= (long - far) / long
	if fixed:
		_now[b] -= way
	else:
		_now[a] += way * 0.5
		_now[b] -= way * 0.5


## Fuera del cuerpo, y por encima del suelo.
func _avoid(chest: Transform3D, hips: Transform3D) -> void:
	var to_chest := chest.affine_inverse()
	var to_hips := hips.affine_inverse()
	var behind := -hips.basis.z.normalized()
	var ground := _skeleton.global_position.y + 0.02
	var legs: Array[PackedVector3Array] = []
	for side: String in ["Left", "Right"]:
		var hip := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones[side + "UpLeg"]).origin
		var knee := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones[side + "Leg"]).origin
		var foot := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones[side + "Foot"]).origin
		legs.append(PackedVector3Array([hip, knee]))
		legs.append(PackedVector3Array([knee, foot]))
	for i in range(COLS, _now.size()):
		var t := (i / COLS) / float(ROWS - 1)
		var p := _now[i]
		# Detrás del plano de la espalda, y sin despegarse de más arriba (o en todo lo que sujeta el arma).
		var frame := chest if t < 0.45 else hips
		var at := (to_chest if t < 0.45 else to_hips) * p
		var wall := _walls[i / COLS] - 0.022
		if absf(at.x) > 0.14:
			wall += (absf(at.x) - 0.14) * 0.7
		var loose := 0.02 + (t * t * 0.28 if held else t * 1.1)
		var z := clampf(at.z, wall - loose, wall) if t < (0.62 if held else 0.35) else minf(at.z, wall)
		if z != at.z:
			at.z = z
			p = frame * at
		for k in 4:
			var near := Geometry3D.get_closest_point_to_segment(p, legs[k][0], legs[k][1])
			var room := (0.105 if k % 2 == 0 else 0.085) * _scale
			var gap := p - near
			var side := gap - behind * gap.dot(behind)
			if gap.dot(behind) < 0.0 or gap.length() < room:
				var across := side.length()
				if across < room:
					p = near + side + behind * sqrt(room * room - across * across)
		p.y = maxf(p.y, ground)
		if p != _now[i]:
			# Roza: lo que choca se frena.
			_old[i] = _old[i].lerp(p, 0.35)
			_now[i] = p
