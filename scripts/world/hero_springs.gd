class_name HeroSprings
extends SpringBoneSimulator3D
## Lo que cuelga del protagonista adulto y se mueve solo: el faldón de la túnica, las coletas y la
## trenza. Son cadenas de huesos con muelle, peso y choque (los del faldón chocan con los muslos, y
## los del pelo con la espalda y los hombros). Va el último de los modificadores del esqueleto.
##
## El faldón tiene sus cadenas en todos los cuerpos (art/adulto/crear_adulto.gd). Las del pelo
## (PeloA y PeloB) están en la cabeza sin usar, y cada peinado recogido trae sus puntos en la malla
## («cadenas», art/adulto/mechones.gd): se colocan al ponérselo.

const SKIRT_CHAINS := 8
const SKIRT_BONES := 2
const HAIR_CHAINS := ["PeloA", "PeloB"]
const HAIR_BONES := 4
## Rigidez, freno y peso de cada cosa.
const SKIRT := {"stiffness": 7.0, "drag": 0.45, "gravity": 0.4, "radius": 0.012}
const HAIR := {"stiffness": 0.5, "drag": 0.35, "gravity": 1.3, "radius": 0.012}
const PREFIX := "mixamorig_"

var _on: Skeleton3D
var _body: Array[NodePath] = []
var _legs: Array[NodePath] = []
var _skirts := 0


## skeleton: el del cuerpo; get_skeleton no vale hasta estar en el árbol.
func setup(skeleton: Skeleton3D) -> void:
	_on = skeleton
	for side in ["Left", "Right"]:
		var leg := skeleton.get_bone_rest(skeleton.find_bone(PREFIX + side + "Leg")).origin.length()
		_legs.append(_capsule(side + "UpLeg", leg * 0.17, leg * 1.0, Vector3(0, leg * 0.42, 0)))
		var arm := skeleton.get_bone_rest(skeleton.find_bone(PREFIX + side + "ForeArm")).origin.length()
		_body.append(_capsule(side + "Arm", arm * 0.15, arm * 0.7, Vector3(0, arm * 0.2, 0)))
	var neck := skeleton.get_bone_rest(skeleton.find_bone(PREFIX + "Neck")).origin.length()
	# Por detrás, hasta la espalda, la nuca y el cráneo de verdad: si sobresalen, el pelo recogido flota.
	# Y anchos hacia dentro: si son finos, al correr la coleta los cruza y sale por delante.
	var spine := neck * 0.55
	var back := _back("Tunica" if skeleton.has_node("Tunica") else "Cuerpo", "Spine2", neck * -0.1, neck * 0.7)
	_body.append(_capsule("Spine2", spine, neck * 2.0, Vector3(0, neck * 0.05, back + spine)))
	var nape := neck * 0.26
	back = _back("Cuerpo", "Neck", neck * 0.05, neck * 0.4)
	_body.append(_capsule("Neck", nape, neck * 1.1, Vector3(0, neck * 0.15, back + nape)))
	var skull := neck * 0.24
	back = _back("Cuerpo", "Head", neck * 0.05, neck * 0.55)
	_body.append(_capsule("Head", skull, neck * 0.6, Vector3(0, neck * 0.26, back + skull)))
	# El cuerpo en traje de baño no tiene faldón.
	_skirts = SKIRT_CHAINS if skeleton.find_bone(PREFIX + "Falda0_1") != -1 else 0
	setting_count = _skirts
	for i in _skirts:
		_chain(i, "Falda%d_" % i, SKIRT_BONES, SKIRT, _legs)


## Coloca las cadenas del peinado (vacío: ninguna) y devuelve la piel con la que va su malla.
func wear(skeleton: Skeleton3D, skin: Skin, chains: Array) -> Skin:
	setting_count = _skirts + chains.size()
	if chains.is_empty():
		return skin
	skin = skin.duplicate()
	var to_head := Transform3D.IDENTITY
	var binds := {}
	for b in skin.get_bind_count():
		binds[String(skin.get_bind_name(b))] = b
	to_head = skin.get_bind_pose(binds[PREFIX + "Head"])
	for c in chains.size():
		var before := Vector3.ZERO
		for k in HAIR_BONES:
			var bone := PREFIX + "%s%d" % [HAIR_CHAINS[c], k + 1]
			var at := to_head * (chains[c][k] as Vector3)
			var index := skeleton.find_bone(bone)
			skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, at - before))
			skeleton.reset_bone_pose(index)
			skin.set_bind_pose(binds[bone], Transform3D(Basis.IDENTITY, -at) * to_head)
			before = at
		_chain(_skirts + c, HAIR_CHAINS[c], HAIR_BONES, HAIR, _body)
	reset()
	return skin


func _chain(index: int, bone: String, count: int, feel: Dictionary, against: Array[NodePath]) -> void:
	set_root_bone_name(index, PREFIX + bone + "1")
	set_end_bone_name(index, PREFIX + bone + str(count))
	# El último hueso también se dobla: se alarga hasta la punta.
	set_extend_end_bone(index, true)
	set_end_bone_direction(index, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
	set_end_bone_length(index, _on.get_bone_rest(_on.find_bone(PREFIX + bone + str(count))).origin.length())
	set_stiffness(index, feel["stiffness"])
	set_drag(index, feel["drag"])
	set_gravity(index, feel["gravity"])
	set_radius(index, feel["radius"])
	set_enable_all_child_collisions(index, false)
	set_collision_count(index, against.size())
	for i in against.size():
		set_collision_path(index, i, against[i])


## Hasta dónde llega por detrás esa pieza, en el medio y entre esas dos alturas, visto desde el hueso.
func _back(part: String, bone: String, low: float, high: float) -> float:
	var piece := _on.get_node(part) as MeshInstance3D
	var to_bone := Transform3D.IDENTITY
	for b in piece.skin.get_bind_count():
		if piece.skin.get_bind_name(b) == PREFIX + bone:
			to_bone = piece.skin.get_bind_pose(b)
	var back := 0.0
	for v: Vector3 in piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.x) < 0.04:
			var at := to_bone * v
			if at.y > low and at.y < high:
				back = minf(back, at.z)
	return back


func _capsule(bone: String, radius: float, height: float, offset: Vector3) -> NodePath:
	var shape := SpringBoneCollisionCapsule3D.new()
	shape.name = "Choque" + bone
	add_child(shape)
	shape.bone_name = PREFIX + bone
	shape.position_offset = offset
	shape.radius = radius
	shape.height = maxf(height, radius * 2.0)
	return NodePath(String(shape.name))
