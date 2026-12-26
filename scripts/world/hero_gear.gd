class_name HeroGear
extends Node3D
## Lo que se lleva encima además de la armadura y el arma: casco, colgante, capa o alas, hombreras, anillo y lo que cuelga del
## cinto. AdultModel crea uno cada vez que cambia el equipo y lo cuelga del esqueleto. Las piezas se hacen con Forge, en metros y
## con el cuerpo en reposo (mirando a +Z), y se colocan por las medidas de cada cuerpo.

const BONE := "mixamorig_"
## Medio ancho, alto y fondo del cráneo por dentro del casco, y su centro (z; la altura es la del ojo).
const SKULL := Vector3(0.090, 0.124, 0.113)
const SKULL_Z := 0.054
## La corona va por fuera del pelo.
const CROWN := 0.112

## Sitio del casco en el hueso de la cabeza, y su borde de abajo: elevación (rad) según el giro desde la frente. Lo que queda
## por encima no deja ver el pelo. Vacío: no lo tapa.
var brim := Callable()

var _skeleton: Skeleton3D
var _sizes: Dictionary
var _front := {}
## Lo que sobresale por detrás a cada altura, en tramos de 5 cm (z).
var _rear := {}
## Piezas que siguen a un hueso o a dos a medias: [nodo, hueso, otro, cuánto del otro, sitio en reposo].
var _pieces: Array = []
var _cape: HeroCape
var _wings: Array[Node3D] = []
var _dangle: Node3D
var _swing := Vector2.ZERO
var _swing_speed := Vector2.ZERO
var _was := Vector3.INF
var _speed := Vector3.ZERO
var _time := 0.0

## Malla → lo que sobresale (_measure).
static var _measured := {}


## `sizes`: las medidas del cuerpo; `skin`, las mallas que lo cubren; `back`, hasta dónde llega por detrás; `female`, si es mujer.
func setup(skeleton: Skeleton3D, sizes: Dictionary, skin: Array[MeshInstance3D], back: float, ids: Dictionary) -> void:
	name = "Adornos"
	_skeleton = skeleton
	_sizes = sizes
	_front = _surface(skin)
	_rear = _behind(skin)
	match ids.get("cabeza", ""):
		"gorro_hongo": _mushroom()
		"yelmo_corteza": _bark_helm()
		"yelmo_ceniza": _ash_helm()
		"corona_rey": _crown()
	match ids.get("collar", ""):
		"colgante_bellota": _acorn()
		"amuleto_lunar": _moon()
		"collar_colmillos": _fangs()
	match ids.get("espalda", ""):
		"capa_hojas": _cloak(back, {"base": Color("6f9438"), "second": Color("d9b048"), "inside": Color("55682f"), "count": Vector2(6.0, 10.0), "slim": 1.05, "sheen": 0.1}, 0.50)
		"capa_cuervo":
			_cloak(back, {"base": Color("0d0f17"), "second": Color("2b3350"), "inside": Color("15131a"), "count": Vector2(8.0, 10.0), "slim": 0.85, "sheen": 0.25, "rough": 0.55}, 0.36)
			_ruff()
		"alas_polilla": _moth(back)
	match ids.get("armadura", ""):
		"tunica_musgo": _shoulders("musgo")
		"coraza_quitina": _shoulders("quitina")
		"coraza_ceniza": _shoulders("ceniza")
	match ids.get("anillo", ""):
		"anillo_raiz": _ring(false)
		"anillo_ambar": _ring(true)
	match ids.get("abalorio", ""):
		"saquito_esporas": _pouch()
		"farolillo_luciernaga": _lantern()
	skeleton.skeleton_updated.connect(_on_pose)


## A qué altura está el agua (-INF, en seco): la capa flota en ella.
func wet_cape(level: float) -> void:
	if _cape:
		_cape.water = level


## La capa va detrás del arma: `on`, si hay una a la espalda.
func hold_cape(on: bool) -> void:
	if _cape:
		_cape.held = on


## Lo que separa de la espalda el arma guardada, para que no se hunda en la capa.
func back_room() -> float:
	return 0.028 if _cape else 0.0


## true si ese punto del pelo (en reposo) queda debajo del casco.
func hides(at: Vector3) -> bool:
	var p := (at - _skull()) / SKULL
	return p.y > float(brim.call(atan2(p.x, p.z))) + 0.05


# --- Movimiento ---------------------------------------------------------------------

func _on_pose() -> void:
	if not is_inside_tree():
		return
	for piece: Array in _pieces:
		var turn := _moved(piece[1])
		if piece[2] != "":
			var other := _moved(piece[2])
			var pivot: Vector3 = piece[5]
			var q := turn.basis.get_rotation_quaternion().slerp(other.basis.get_rotation_quaternion(), piece[3])
			var at := (turn * pivot).lerp(other * pivot, piece[3])
			turn = Transform3D(Basis(q), at - Basis(q) * pivot)
		(piece[0] as Node3D).transform = turn * (piece[4] as Transform3D)


func _process(delta: float) -> void:
	_time += delta
	if delta <= 0.0 or not (_dangle or _wings):
		return
	var here := _skeleton.global_position
	var speed := (here - _was) / delta if _was != Vector3.INF and here.distance_to(_was) < 1.0 else Vector3.ZERO
	_was = here
	var push := _skeleton.global_basis.orthonormalized().inverse() * (speed - _speed) / delta
	_speed = speed
	if _dangle:
		# Péndulo: el acelerón lo echa atrás, y en marcha va dando botes.
		var jog := minf(speed.length() / 5.0, 1.0)
		var step := minf(delta, 0.03)
		var force := Vector2(clampf(-push.z, -30.0, 30.0), clampf(push.x, -30.0, 30.0)) * 0.6 + Vector2(sin(_time * 19.0), sin(_time * 9.5)) * 14.0 * jog
		_swing_speed += (force - _swing * 95.0 - _swing_speed * 4.5) * step
		_swing = (_swing + _swing_speed * step).clampf(-0.7, 0.7)
		_dangle.rotation = Vector3(_swing.x, 0, _swing.y)
	for wing in _wings:
		var side: float = wing.get_meta("lado")
		var hind: bool = wing.get_meta("trasera")
		var run := minf(speed.length() / 5.0, 1.0)
		var beat := sin(_time * lerpf(1.7, 9.0, run) - (0.5 if hind else 0.0)) * lerpf(0.13, 0.22, run)
		wing.rotation = Vector3(0, side * (0.62 + beat + 0.18 * run), 0)


func _moved(bone: String) -> Transform3D:
	var i := _skeleton.find_bone(BONE + bone)
	return _skeleton.get_bone_global_pose(i) * _skeleton.get_bone_global_rest(i).affine_inverse()


## Cuelga la pieza de un hueso, con su sitio en reposo. Con `other`, va a medias entre los dos, girando por `pivot`.
func _hang(piece: Node3D, bone: String, at: Transform3D, other := "", much := 0.5, pivot := Vector3.ZERO) -> Node3D:
	add_child(piece)
	piece.transform = at
	_pieces.append([piece, bone, other, much, at, pivot])
	return piece


# --- Medidas ------------------------------------------------------------------------

func _skull() -> Vector3:
	return Vector3(0, (_sizes["ojo"] as Vector3).y, SKULL_Z)


## Lo que sobresale el cuerpo vestido por delante, en cuadros de 2 cm.
static func _surface(skin: Array[MeshInstance3D]) -> Dictionary:
	var out := {}
	for part in skin:
		var one: Dictionary = _measure(part.mesh)[0]
		for key: Vector2i in one:
			out[key] = maxf(out.get(key, -1.0), one[key])
	return out


static func _behind(skin: Array[MeshInstance3D]) -> Dictionary:
	var out := {}
	for part in skin:
		var one: Dictionary = _measure(part.mesh)[1]
		for key: int in one:
			out[key] = minf(out.get(key, 1.0), one[key])
	return out


## Lo que sobresale una malla por delante y por detrás. Recorrer todos sus puntos tarda y daría un tirón en cada cambio de
## equipo, así que se mide una vez y se guarda: son los cuerpos y sus armaduras, que no cambian.
static func _measure(mesh: Mesh) -> Array:
	if not _measured.has(mesh):
		var front := {}
		var rear := {}
		for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var wide := absf(v.x)
			if v.y > 0.8 and wide < 0.3:
				var key := Vector2i(roundi(v.x * 50.0), roundi(v.y * 50.0))
				front[key] = maxf(front.get(key, -1.0), v.z)
			if wide < 0.17 and v.y > 0.7:
				var tall := roundi(v.y * 20.0)
				rear[tall] = minf(rear.get(tall, 1.0), v.z)
		_measured[mesh] = [front, rear]
	return _measured[mesh]


func _front_at(x: float, y: float) -> float:
	var best := -1.0
	for dx in range(-1, 2):
		best = maxf(best, _front.get(Vector2i(roundi(x * 50.0) + dx, roundi(y * 50.0)), -1.0))
	return best if best > -1.0 else 0.08


# --- Cabeza ---------------------------------------------------------------------------

## Cáscara con la forma del cráneo, desde la coronilla hasta `edge` (elevación según el giro), y su reborde.
func _shell(edge: Callable, extra: float, look: Material, lip: Material, thick := 0.006) -> Node3D:
	var root := Node3D.new()
	var half := SKULL + Vector3.ONE * extra
	var place := func(a: float, up: float) -> Vector3:
		var around := cos(up) if up > 0.0 else 1.0 - 0.10 * up * up
		return Vector3(sin(a) * around * half.x, (sin(up) if up > 0.0 else up) * half.y, cos(a) * around * half.z)
	var rows: Array[PackedVector3Array] = []
	for r in 19:
		var row := PackedVector3Array()
		for c in 56:
			var a := TAU * c / 56.0
			row.append(place.call(a, lerpf(PI / 2.0 - 0.001, edge.call(wrapf(a, -PI, PI)), r / 18.0)))
		rows.append(row)
	root.add_child(Forge.node(Forge.grid(rows, true), look))
	root.add_child(Forge.node(Forge.tube(rows[-1], PackedFloat32Array([thick]), 7, true), lip))
	brim = edge
	return root


func _mushroom() -> void:
	var root := Node3D.new()
	var cap := Forge.material({"base": Color("a8321f"), "second": Color("f3e6c8"), "pattern": 6, "size": 24.0, "rough": 0.42, "depth": 0.5})
	var gills := Forge.material({"base": Color("e9d9b6"), "second": Color("b79a6c"), "pattern": 7, "size": 40.0, "rough": 0.95})
	root.add_child(Forge.node(Forge.lathe([Vector2(0.158, -0.022), Vector2(0.176, -0.016), Vector2(0.180, 0.002), Vector2(0.168, 0.030), Vector2(0.140, 0.062), Vector2(0.098, 0.090), Vector2(0.050, 0.106),
		Vector2(0.0005, 0.112)], 40, Vector2(0.96, 1.04)), cap))
	# Las láminas de debajo.
	var rows: Array[PackedVector3Array] = []
	for r in 5:
		var row := PackedVector3Array()
		for c in 96:
			var a := TAU * c / 96.0
			var t := r / 4.0
			row.append(Vector3(sin(a) * 0.96, 0, cos(a) * 1.04) * lerpf(0.080, 0.170, t) + Vector3(0, 0.012 - 0.030 * t + (0.006 if c % 2 == 0 else -0.004) * sin(PI * t), 0))
		rows.append(row)
	root.add_child(Forge.node(Forge.grid(rows, true), gills))
	var level := func(_a: float) -> float: return 0.42
	brim = level
	_hang(root, "Head", Transform3D(Basis(Vector3.RIGHT, -0.10), _skull() + Vector3(0, 0.062, -0.004)))


func _bark_helm() -> void:
	var bark := Forge.material({"base": Color("6e543a"), "second": Color("46331f"), "pattern": 4, "size": 26.0, "depth": 1.0, "rough": 0.95})
	var wood := Forge.material({"base": Color("a9835a"), "second": Color("4a3320"), "pattern": 4, "size": 60.0, "depth": 0.8, "rough": 0.85})
	var edge := func(a: float) -> float:
		var s := absf(a)
		# Frente alta con pico en medio; carrilleras hasta la mandíbula, y la nuca tapada.
		return lerpf(lerpf(0.30 - 0.16 * exp(-pow(s / 0.16, 2.0)), -0.86, smoothstep(0.62, 0.86, s)), -0.62, smoothstep(1.3, 2.0, s))
	var root := _shell(edge, 0.009, bark, wood, 0.0062)
	var half := SKULL + Vector3.ONE * 0.012
	# Una cresta de corteza y las ramas, como astas.
	root.add_child(Forge.node(Forge.tube(Forge.curve([Vector3(0, 0.04, half.z), Vector3(0, half.y * 0.82, half.z * 0.62), Vector3(0, half.y * 1.04, 0), Vector3(0, half.y * 0.7, -half.z * 0.75), Vector3(0, 0, -half.z * 1.02)], 24),
		PackedFloat32Array([0.009]), 8), wood))
	var green := Forge.material({"base": Color("83a83e"), "second": Color("55752a"), "pattern": 7, "size": 40.0, "rough": 0.8})
	for side: float in [1.0, -1.0]:
		var from := Vector3(side * 0.078, 0.072, 0.015)
		var main := [from, from + Vector3(side * 0.045, 0.045, -0.005), from + Vector3(side * 0.085, 0.115, -0.03), from + Vector3(side * 0.080, 0.185, -0.055)]
		root.add_child(Forge.node(Forge.horn(main, 0.0125, 8, 0.002), wood))
		root.add_child(Forge.node(Forge.horn([main[1], main[1] + Vector3(side * 0.045, 0.022, 0.012), main[1] + Vector3(side * 0.070, 0.066, 0.018)], 0.0085, 7, 0.0015), wood))
		root.add_child(Forge.node(Forge.horn([main[2], main[2] + Vector3(side * -0.012, 0.035, 0.022), main[2] + Vector3(side * -0.006, 0.075, 0.034)], 0.0075, 7, 0.0015), wood))
		for spec: Array in [[main[1] + Vector3(side * 0.070, 0.066, 0.018), 0.9], [main[3], 0.2], [main[2] + Vector3(side * -0.006, 0.075, 0.034), -0.5]]:
			root.add_child(Forge.node(Forge.leaf(0.050, 0.028), green, spec[0], Vector3(0.5, side * 0.6, -side * float(spec[1]))))
	_hang(root, "Head", Transform3D(Basis.IDENTITY, _skull()))


func _ash_helm() -> void:
	var iron := Forge.material({"base": Color("332c2a"), "second": Color("17110f"), "pattern": 1, "size": 17.0, "spread": 0.6, "metal": 0.25, "rough": 0.6, "depth": 0.6, "glow": GearLook.EMBER, "glow_power": 1.8, "rim": 0.12})
	var trim := Forge.material({"base": Color("5a504b"), "second": Color("251d1a"), "pattern": 7, "size": 45.0, "metal": 0.8, "rough": 0.4})
	var edge := func(a: float) -> float:
		var s := absf(a)
		var brow := lerpf(-0.30, 0.20, smoothstep(0.05, 0.12, s))
		return lerpf(lerpf(brow, -0.98, smoothstep(0.46, 0.64, s)), -0.70, smoothstep(1.3, 2.0, s))
	var root := _shell(edge, 0.010, iron, trim, 0.0055)
	var half := SKULL + Vector3.ONE * 0.012
	for i in 7:
		var up := lerpf(0.55, 2.7, i / 6.0)
		var way := Vector3(0, sin(up), cos(up))
		var foot := way * half * 0.99
		root.add_child(Forge.node(Forge.horn([foot, foot + way * 0.022 + Vector3(0, 0, -0.012), foot + way * (0.052 - absf(i - 2.5) * 0.006) + Vector3(0, 0, -0.045)], 0.013, 6), trim))
	for side: float in [1.0, -1.0]:
		var from := Vector3(side * 0.088, 0.045, 0.02)
		root.add_child(Forge.node(Forge.horn([from, from + Vector3(side * 0.055, 0.015, 0.0), from + Vector3(side * 0.095, 0.070, -0.02), from + Vector3(side * 0.085, 0.160, -0.065)], 0.021, 9, 0.001, 18), trim))
	_hang(root, "Head", Transform3D(Basis.IDENTITY, _skull()))


func _crown() -> void:
	var root := Node3D.new()
	var iron := Forge.material({"base": Color("5a3d2c"), "second": Color("d59a3c"), "pattern": 7, "size": 40.0, "metal": 0.9, "rough": 0.32, "glow": GearLook.EMBER, "rim": 0.35})
	var fire := Forge.material({"base": Color("ff8a3a"), "second": Color("b02a0a"), "pattern": 5, "size": 60.0, "rough": 0.1, "glow": GearLook.EMBER, "glow_power": 2.8})
	root.add_child(Forge.node(Forge.lathe([Vector2(CROWN - 0.004, -0.014), Vector2(CROWN + 0.005, -0.012), Vector2(CROWN + 0.002, 0.0), Vector2(CROWN + 0.005, 0.012), Vector2(CROWN - 0.004, 0.014)], 44, Vector2(0.95, 1.12)), iron))
	for i in 11:
		var a := TAU * i / 11.0
		var way := Vector3(sin(a) * 0.95, 0, cos(a) * 1.12)
		var tall := 0.105 if i == 0 else (0.075 if i % 2 == 0 else 0.052)
		var foot := way * CROWN + Vector3(0, 0.008, 0)
		root.add_child(Forge.node(Forge.horn([foot, foot + way * 0.012 + Vector3(0, tall * 0.5, 0), foot + way * 0.004 + Vector3(0, tall, 0)], 0.0125, 5), iron))
		if i % 2 == 0:
			root.add_child(Forge.node(Forge.gem(0.0075, 0.012, 0.012), fire, way * (CROWN + 0.007) + Vector3(0, 0.002, 0)))
	root.add_child(GearLook.motes(Color("ff8a3a"), 10, Vector3(0.10, 0.02, 0.11), Vector3(0, 0.05, 0), 0.4))
	_hang(root, "Head", Transform3D(Basis(Vector3.RIGHT, -0.13), _skull() + Vector3(0, 0.068, -0.008)))


# --- Cuello -------------------------------------------------------------------------------

## Cordón del cuello al pecho, por encima de la ropa; devuelve el punto más bajo. `drop`, lo que cuelga desde el hombro.
func _cord(drop: float, radius: float, look: Material) -> Vector3:
	var neck: Vector3 = _sizes["cuello"]
	var low := (_sizes["hombro"] as Vector3).y - drop
	var root := Node3D.new()
	var path := PackedVector3Array()
	for i in 41:
		var u := i / 20.0 - 1.0
		var s := absf(u)
		if s > 0.62:
			# Por detrás y a los lados del cuello.
			var a := lerpf(1.35, PI, (s - 0.62) / 0.38) * signf(u)
			path.append(Vector3(sin(a) * 0.074, neck.y - 0.004 - 0.012 * cos(a), neck.z + cos(a) * 0.072 - 0.006))
		else:
			var t := s / 0.62
			var x := sin(t * PI * 0.5) * 0.074 * signf(u)
			var y := lerpf(low, neck.y - 0.006, pow(t, 1.7))
			path.append(Vector3(x, y, _front_at(x, y) + radius + 0.004))
	# Alisado: la ropa tiene escalones y el cordón va tenso.
	for pass_left in 3:
		for i in range(1, path.size() - 1):
			var z := (path[i - 1].z + path[i].z * 2.0 + path[i + 1].z) / 4.0
			path[i].z = maxf(z, path[i].z) if i % 2 == 0 else z + 0.001
	root.add_child(Forge.node(Forge.tube(path, PackedFloat32Array([radius]), 6), look))
	_hang(root, "Spine2", Transform3D.IDENTITY)
	return path[20]


func _acorn() -> void:
	var at := _cord(0.085, 0.0026, Forge.material({"base": Color("4a3421"), "rough": 0.9}))
	var root := Node3D.new()
	root.add_child(Forge.node(Forge.lathe([Vector2(0.0003, -0.034), Vector2(0.003, -0.030), Vector2(0.011, -0.020), Vector2(0.0135, -0.008), Vector2(0.0125, 0.002)], 16),
		Forge.material({"base": Color("b27a35"), "second": Color("7a4a1c"), "pattern": 7, "size": 90.0, "rough": 0.35})))
	root.add_child(Forge.node(Forge.lathe([Vector2(0.0135, -0.004), Vector2(0.0165, 0.0), Vector2(0.0145, 0.008), Vector2(0.007, 0.013), Vector2(0.002, 0.014), Vector2(0.002, 0.020)], 16),
		Forge.material({"base": Color("6b4a2a"), "second": Color("3a2616"), "pattern": 6, "size": 260.0, "rough": 0.95})))
	_hang(root, "Spine2", Transform3D(Basis(Vector3.RIGHT, 0.12), at + Vector3(0, -0.016, 0.010)))


func _moon() -> void:
	var silver := Forge.material({"base": Color("cfd8e6"), "second": Color("8791a8"), "pattern": 7, "size": 60.0, "metal": 0.9, "rough": 0.25})
	var at := _cord(0.095, 0.0022, silver)
	var root := Node3D.new()
	# Media luna: un tubo en arco, grueso en medio.
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 21:
		var a := lerpf(-2.35, 2.35, i / 20.0)
		path.append(Vector3(sin(a) * 0.024, -cos(a) * 0.024, 0))
		radii.append(0.0012 + 0.0062 * cos(a / 2.35 * PI / 2.0))
	root.add_child(Forge.node(Forge.tube(path, radii, 9), silver))
	root.add_child(Forge.node(Forge.gem(0.0095, 0.010, 0.010), Forge.material({"base": Color("eaf4ff"), "second": Color("8fb4ff"), "pattern": 5, "size": 70.0, "rough": 0.05, "glow": Color("bcd6ff"),
		"glow_power": 2.4}), Vector3(0, -0.002, 0.002), Vector3(PI / 2.0, 0, 0)))
	_hang(root, "Spine2", Transform3D(Basis(Vector3.RIGHT, 0.12), at + Vector3(0, -0.022, 0.009)))


func _fangs() -> void:
	var at := _cord(0.070, 0.0032, Forge.material({"base": Color("2d2019"), "rough": 0.95}))
	var bone := Forge.material({"base": Color("e8dcc0"), "second": Color("a48d63"), "pattern": 7, "size": 55.0, "rough": 0.45})
	for i in 7:
		var u := (i - 3) / 3.0
		var x := u * 0.052
		var y := at.y + 0.034 * u * u
		var long := lerpf(0.050, 0.028, absf(u))
		var root := Forge.node(Forge.horn([Vector3.ZERO, Vector3(-u * 0.003, -long * 0.55, 0.005), Vector3(-u * 0.008, -long, -0.001)], 0.0072, 8), bone)
		_hang(root, "Spine2", Transform3D(Basis.IDENTITY, Vector3(x, y, maxf(_front_at(x, y), _front_at(x, y - 0.03)) + 0.009)))


# --- Espalda ------------------------------------------------------------------------------

func _cloak(back: float, look: Dictionary, low: float) -> void:
	_cape = HeroCape.new()
	add_child(_cape)
	_cape.setup(_skeleton, _sizes["hombro"], _sizes["cuello"], back, low, look, _rear)


## Plumas alrededor del cuello, sobre la capa de cuervo.
func _ruff() -> void:
	var black := Forge.material({"base": Color("10121c"), "second": Color("39456e"), "pattern": 3, "size": 20.0, "rough": 0.4})
	var neck: Vector3 = _sizes["cuello"]
	for ring in 2:
		for i in 15:
			var u := (i + 0.5 * ring) / 14.0 * 2.0 - 1.0
			var a := PI + u * 2.0
			var way := Vector3(sin(a), 0, cos(a))
			var at := neck + Vector3(way.x * 0.105, -0.050 + 0.018 * ring, way.z * 0.080 - 0.012)
			var out := (way + Vector3(0, -0.15 + 0.55 * ring, 0)).normalized()
			var feather := Forge.node(Forge.leaf(0.105, 0.040), black)
			var side := Vector3.UP.cross(out).normalized()
			_hang(feather, "Spine2", Transform3D(Basis(side, out, side.cross(out)), at))


func _moth(back: float) -> void:
	var shader: Shader = load("res://assets/shaders/ala_polilla.gdshader")
	var shoulder: Vector3 = _sizes["hombro"]
	for side: float in [1.0, -1.0]:
		for hind: bool in [true, false]:
			var look := ShaderMaterial.new()
			look.shader = shader
			look.set_shader_parameter("hind", hind)
			var long := 0.56 if hind else 0.78
			# Algo combada, con la raíz en el origen.
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for r in 9:
				for c in 9:
					var u := c / 8.0
					var v := r / 8.0
					var y := -v * long if hind else (1.0 - v) * long
					st.set_uv(Vector2(u, v))
					st.add_vertex(Vector3(u * long * side, y, -0.10 * u * u + 0.03 * absf(y)))
			for r in 8:
				for c in 8:
					var a := r * 9 + c
					for i: int in [a, a + 1, a + 9, a + 1, a + 10, a + 9]:
						st.add_index(i)
			st.generate_normals()
			var wing := Node3D.new()
			wing.set_meta("lado", side)
			wing.set_meta("trasera", hind)
			wing.add_child(Forge.node(st.commit(), look))
			var mount := Node3D.new()
			mount.add_child(wing)
			_wings.append(wing)
			_hang(mount, "Spine2", Transform3D(Basis(Vector3.BACK, side * (0.10 if hind else 0.06)), Vector3(side * 0.018, shoulder.y - (0.115 if hind else 0.10), back - (0.012 if hind else 0.020))))
	var fur := Forge.material({"base": Color("e8d9b8"), "second": Color("8c6d4c"), "pattern": 7, "size": 50.0, "rough": 1.0})
	_hang(Forge.node(Forge.lathe([Vector2(0.001, -0.075), Vector2(0.016, -0.05), Vector2(0.022, 0.0), Vector2(0.015, 0.045), Vector2(0.001, 0.065)], 12), fur), "Spine2",
		Transform3D(Basis.IDENTITY, Vector3(0, shoulder.y - 0.105, back - 0.008)))


# --- Hombros, mano y cinto -----------------------------------------------------------------

func _shoulders(kind: String) -> void:
	var joint: Vector3 = _sizes["hombro"]
	for side: float in [1.0, -1.0]:
		var root := Node3D.new()
		match kind:
			"quitina":
				var shell := Forge.material({"base": Color("0f3d3a"), "second": Color("4b2f86"), "pattern": 3, "size": 14.0, "metal": 0.45, "rough": 0.2, "glow": Color("38c9a8"), "rim": 0.25})
				for i in 3:
					var grow := 1.0 - 0.10 * i
					root.add_child(Forge.node(Forge.plate(Vector3(0.098, 0.090, 0.122) * grow, 1.15 - 0.42 * i, 0.38 - 0.42 * i, 1.75, 0.22), shell, Vector3(0, -0.012 * i, 0), Vector3(0, PI / 2.0, 0)))
				root.add_child(Forge.node(Forge.horn([Vector3(0.05, 0.068, 0), Vector3(0.085, 0.098, -0.012), Vector3(0.098, 0.145, -0.045)], 0.015, 8), shell))
			"ceniza":
				var iron := Forge.material({"base": Color("2f2927"), "second": Color("15100e"), "pattern": 1, "size": 18.0, "spread": 0.6, "metal": 0.25, "rough": 0.6, "depth": 0.6, "glow": GearLook.EMBER,
					"glow_power": 1.9, "rim": 0.15})
				var trim := Forge.material({"base": Color("5c524c"), "second": Color("271f1b"), "pattern": 7, "size": 45.0, "metal": 0.8, "rough": 0.4})
				for i in 3:
					root.add_child(Forge.node(Forge.plate(Vector3(0.112, 0.098, 0.130) * (1.0 - 0.09 * i), 1.3 - 0.45 * i, 0.34 - 0.45 * i, 1.7, 0.10), iron if i % 2 == 0 else trim, Vector3(0, -0.014 * i, 0), Vector3(0, PI / 2.0, 0)))
				for i in 3:
					var z := (i - 1) * 0.055
					var tall := 0.115 if i == 1 else 0.080
					root.add_child(Forge.node(Forge.horn([Vector3(0.045, 0.078, z), Vector3(0.080, 0.078 + tall * 0.5, z * 1.15), Vector3(0.088, 0.078 + tall, z * 1.3)], 0.016, 6), trim))
			"musgo":
				var green := Forge.material({"base": Color("40571f"), "second": Color("6b7a30"), "pattern": 7, "size": 26.0, "rough": 0.95})
				for i in 9:
					var a := lerpf(-1.5, 1.5, (i % 5) / 4.0) + (0.33 if i >= 5 else 0.0)
					var low := i < 5
					var out := Vector3(cos(a), -0.75 if low else -0.25, sin(a)).normalized()
					var leaf := Forge.node(Forge.leaf(0.125 if low else 0.105, 0.070), green)
					var across := Vector3.UP.cross(out).normalized()
					leaf.basis = Basis(across, out, across.cross(out))
					leaf.position = Vector3(0.015, 0.070 if low else 0.080, 0) + Vector3(cos(a), 0, sin(a)) * (0.035 if low else 0.008)
					root.add_child(leaf)
		if side < 0.0:
			root.rotation.y = PI
			root.scale.z = -1.0
			root.scale.x = 1.0
		var holder := Node3D.new()
		holder.add_child(root)
		var tilt := Basis(Vector3.BACK, -side * 0.10)
		_hang(holder, side_name(side) + "Shoulder", Transform3D(tilt, Vector3(joint.x * side * 0.98, joint.y + 0.004, joint.z)), side_name(side) + "Arm", 0.38, Vector3(joint.x * side, joint.y, joint.z))


static func side_name(side: float) -> String:
	return "Left" if side > 0.0 else "Right"


## En el anular izquierdo.
func _ring(amber: bool) -> void:
	var bone := "LeftHandRing1"
	var from := _skeleton.get_bone_global_rest(_skeleton.find_bone(BONE + bone)).origin
	var to := _skeleton.get_bone_global_rest(_skeleton.find_bone(BONE + "LeftHandRing2")).origin
	var way := (to - from).normalized()
	var root := Node3D.new()
	var look := Forge.material({"base": Color("d8a640"), "metal": 0.9, "rough": 0.25} if amber else {"base": Color("6b4a2c"), "second": Color("33210f"), "pattern": 4, "size": 200.0, "rough": 0.9})
	var path := PackedVector3Array()
	for i in 20:
		path.append(Vector3(sin(TAU * i / 20.0), 0.12 * sin(TAU * i / 10.0) * (0.0 if amber else 1.0), cos(TAU * i / 20.0)) * 0.0112)
	root.add_child(Forge.node(Forge.tube(path, PackedFloat32Array([0.0024]), 6, true), look))
	var up := (Vector3.UP - way * way.y).normalized()
	if amber:
		root.add_child(Forge.node(Forge.gem(0.0062, 0.005, 0.006), Forge.material({"base": Color("ffb43a"), "second": Color("c05a10"), "pattern": 5, "size": 140.0, "rough": 0.05, "glow": Color("ffa52e"), "glow_power": 1.8}),
			Vector3(0, 0, 0.0135), Vector3(PI / 2.0, 0, 0)))
	_hang(root, bone, Transform3D(Basis(way.cross(up), way, up), from.lerp(to, 0.62)))


## Del cinto, en la cadera derecha: cuelga y se balancea.
func _belt(thing: Node3D) -> void:
	var low: float = (_sizes["cintura"] as float) - 0.115
	var wide := 0.0
	for key: Vector2i in _front:
		if absi(key.y - roundi(low * 50.0)) <= 1:
			wide = maxf(wide, key.x / 50.0)
	var mount := Node3D.new()
	mount.add_child(thing)
	_dangle = thing
	_hang(mount, "Hips", Transform3D(Basis(Vector3.UP, -0.6), Vector3(-wide * 0.86, low, 0.085)))


func _pouch() -> void:
	var root := Node3D.new()
	var cloth := Forge.material({"base": Color("9a7a4a"), "second": Color("5f4626"), "pattern": 7, "size": 60.0, "rough": 0.95})
	root.add_child(Forge.node(Forge.lathe([Vector2(0.0005, -0.112), Vector2(0.024, -0.106), Vector2(0.037, -0.086), Vector2(0.036, -0.062), Vector2(0.022, -0.040), Vector2(0.012, -0.030), Vector2(0.019, -0.016),
		Vector2(0.021, -0.010)], 18, Vector2(1.0, 0.8)), cloth))
	root.add_child(Forge.node(Forge.lathe([Vector2(0.013, -0.036), Vector2(0.0165, -0.031), Vector2(0.013, -0.026)], 14), Forge.material({"base": Color("3b2818"), "rough": 0.9})))
	root.add_child(Forge.node(Forge.tube(PackedVector3Array([Vector3(0, -0.028, 0), Vector3(0, 0.012, 0)]), PackedFloat32Array([0.003]), 6), Forge.material({"base": Color("3b2818"), "rough": 0.9})))
	var herb := Forge.material({"base": Color("7f9a48"), "second": Color("4d6327"), "pattern": 7, "size": 50.0})
	for i in 5:
		root.add_child(Forge.node(Forge.leaf(0.045, 0.016), herb, Vector3(0, -0.022, 0), Vector3(0.35, i * TAU / 5.0, 0)))
	_belt(root)


func _lantern() -> void:
	var root := Node3D.new()
	var brass := Forge.material({"base": Color("a8843f"), "second": Color("5c4520"), "pattern": 7, "size": 60.0, "metal": 0.85, "rough": 0.38})
	var light := Forge.material({"base": Color("e9ffb0"), "second": Color("b6f060"), "pattern": 5, "size": 60.0, "rough": 0.1, "glow": Color("d2ff70"), "glow_power": 2.6})
	root.add_child(Forge.node(Forge.tube(PackedVector3Array([Vector3(0, -0.030, 0), Vector3(0, 0.012, 0)]), PackedFloat32Array([0.0024]), 6), brass))
	root.add_child(Forge.node(Forge.lathe([Vector2(0.032, -0.052), Vector2(0.034, -0.048), Vector2(0.012, -0.032), Vector2(0.004, -0.028)], 6), brass))
	root.add_child(Forge.node(Forge.lathe([Vector2(0.004, -0.128), Vector2(0.030, -0.122), Vector2(0.030, -0.114)], 6), brass))
	root.add_child(Forge.node(Forge.lathe([Vector2(0.014, -0.112), Vector2(0.021, -0.095), Vector2(0.021, -0.070), Vector2(0.014, -0.052)], 12), light))
	for i in 6:
		var way := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0)) * 0.028
		root.add_child(Forge.node(Forge.tube(PackedVector3Array([way + Vector3(0, -0.116, 0), way + Vector3(0, -0.049, 0)]), PackedFloat32Array([0.0019]), 5), brass))
	var glow := OmniLight3D.new()
	glow.light_color = Color("d8ff8a")
	glow.light_energy = 0.28
	glow.omni_range = 1.6
	glow.position = Vector3(0, -0.085, 0)
	root.add_child(glow)
	_belt(root)
