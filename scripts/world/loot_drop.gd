class_name LootDrop
extends Node3D
## Botín en el suelo: un saquito que salta del que acaba de morir, con un haz de luz del color de lo más raro que lleva. Lo
## recoge el jugador (Player.collect): se lo queda en la mano y se lo guarda en el cinto. Qué suelta cada enemigo, en
## GameData.LOOT.
##
## Para que un enemigo nuevo suelte botín basta con llamar a LootDrop.spawn cuando muera, con su nombre en GameData.LOOT.

const GROUP := &"botin"
## Segundos que espera en el suelo antes de desaparecer, y los que tarda en borrarse.
const LIFE := 120.0
const FADE := 1.0
## Salto al salir del cuerpo: segundos, altura (m), y a qué distancia del cuerpo cae.
const POP_TIME := 0.55
const POP_HEIGHT := 1.0
const POP_FROM := 0.7
const POP_OUT := 1.1
## Cuánto se desvía de la línea entre los dos (radianes).
const POP_SIDE := Vector2(0.65, 0.95)
## Altura del cuello del saquito, que es por donde se coge, y de su haz de luz (m).
const NECK := 0.17
const BEAM := 1.5
## Perfil del saquito, de abajo arriba: [radio, altura].
const POUCH := [[0.0, 0.0], [0.062, 0.004], [0.092, 0.032], [0.098, 0.066], [0.082, 0.108], [0.050, 0.142], [0.030, 0.160],
	[0.029, 0.172], [0.042, 0.190], [0.056, 0.206], [0.050, 0.208], [0.022, 0.178]]
const SIDES := 18

## Objetos que lleva (GameData.GEAR).
var items: Array[String] = []
## Y de qué nivel son: el del que lo ha soltado.
var level := 1

var _pouch: Node3D
var _light: Node3D
var _glow: StandardMaterial3D
var _color := Color.WHITE
var _time := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _held := false

static var _mesh: ArrayMesh


## Suelta el botín de `table` (GameData.LOOT) del que ha caído en `at`, hacia `toward`. Devuelve null si no ha tocado nada.
## `who`: la clase de quien lo ha tirado (roll).
static func spawn(parent: Node, at: Vector3, toward: Vector3, table: String, from_level := 1, who := "") -> LootDrop:
	return drop(parent, at, toward, roll(table, who), from_level)


## Deja en el suelo esos objetos.
static func drop(parent: Node, at: Vector3, toward: Vector3, found: Array[String], from_level := 1) -> LootDrop:
	if found.is_empty():
		return null
	var way := Vector3(toward.x - at.x, 0, toward.z - at.z)
	way = way.normalized() if way.length() > 0.05 else Vector3.BACK
	var pouch := LootDrop.new()
	pouch.items = found
	pouch.level = from_level
	pouch._from = at + Vector3(0, POP_FROM, 0)
	# A un lado: si cayera entre los dos, el jugador lo taparía.
	var aside := randf_range(POP_SIDE.x, POP_SIDE.y) * (1.0 if randf() < 0.5 else -1.0)
	pouch._to = Terrain.on_ground(Terrain.walk(at, at + way.rotated(Vector3.UP, aside) * POP_OUT))
	pouch.position = pouch._from
	parent.add_child(pouch)
	return pouch


## Lo que toca esta vez: ids de GameData.GEAR. Las armas, de la clase `who` ("" = tal como están en la tabla); si varias se quedan en la
## misma, cuenta la que más papeletas tenga.
static func roll(table: String, who := "") -> Array[String]:
	var result: Array[String] = []
	var data: Dictionary = GameData.LOOT.get(table, {})
	if data.is_empty() or randf() >= float(data["chance"]):
		return result
	var weights := {}
	for id: String in data["items"]:
		var own := GameData.suited(who, id) if who != "" else id
		weights[own] = maxf(float(data["items"][id]), float(weights.get(own, 0.0)))
	var total := 0.0
	for id: String in weights:
		total += float(weights[id])
	for i in randi_range(data["count"].x, data["count"].y):
		var at := randf() * total
		for id: String in weights:
			at -= float(weights[id])
			if at < 0.0:
				result.append(id)
				break
	return result


func _ready() -> void:
	add_to_group(GROUP)
	var rarities := GameData.RARITIES.keys()
	var best := 0
	for id in items:
		best = maxi(best, rarities.find(GameData.GEAR[id]["rarity"]))
	_color = GameData.RARITIES[rarities[best]]["color"]
	_pouch = Node3D.new()
	add_child(_pouch)
	_pouch.add_child(Props.mesh_node(_pouch_mesh(), Props.mat(Color("3d2819"))))
	var tie := TorusMesh.new()
	tie.inner_radius = 0.026
	tie.outer_radius = 0.038
	tie.rings = 16
	tie.ring_segments = 6
	_pouch.add_child(Props.mesh_node(tie, Props.mat(_color, 0.6), Vector3(0, 0.166, 0)))
	_build_light()


## Nombre de lo que lleva.
func title() -> String:
	var names := items.map(func(id: String) -> String: return GameData.GEAR[id]["name"])
	return ", ".join(names)


func color() -> Color:
	return _color


## Por dónde se coge.
func neck() -> Vector3:
	return global_position + Vector3(0, NECK, 0)


## Ya está en el suelo y nadie lo tiene.
func is_ready() -> bool:
	return not _held and _time >= POP_TIME and _time < LIFE


## Pasa a colgar de la mano.
func hold(hand: Node3D) -> void:
	_held = true
	_light.visible = false
	CombatFx.burst(get_parent(), neck(), _color, 8, 1.2, 1.5, 0.018)
	reparent(hand)
	position = Vector3.ZERO
	_pouch.position.y = -NECK


## Desaparece en el cinto.
func stash() -> void:
	if is_queued_for_deletion():
		return
	var tween := create_tween()
	tween.tween_property(_pouch, "scale", Vector3.ONE * 0.05, 0.16).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_time += delta
	if _held:
		# Cuelga: siempre derecho y de su tamaño, gire como gire la mano.
		global_basis = Basis.IDENTITY
		return
	var k := minf(_time / POP_TIME, 1.0)
	position = _from.lerp(_to, k) + Vector3(0, sin(k * PI) * POP_HEIGHT * (1.0 - k * 0.4), 0)
	_pouch.rotation = Vector3((1.0 - k) * 5.0, _pouch.rotation.y, 0)
	# Al caer se aplasta un poco y se recupera.
	var squash := exp(-(_time - POP_TIME) * 9.0) * cos((_time - POP_TIME) * 24.0) * 0.3 if k >= 1.0 else 0.0
	_pouch.scale = Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5)
	var shown := smoothstep(POP_TIME, POP_TIME + 0.4, _time) * (1.0 - smoothstep(LIFE, LIFE + FADE, _time))
	_glow.albedo_color = Color(_color, shown * (0.55 + 0.12 * sin(_time * 2.6)))
	if _time > LIFE:
		_pouch.scale *= maxf(1.0 - (_time - LIFE) / FADE, 0.01)
		if _time > LIFE + FADE:
			queue_free()


## Haz de luz: dos láminas cruzadas y un resplandor en el suelo, que se suman a lo que hay detrás.
func _build_light() -> void:
	_light = Node3D.new()
	add_child(_light)
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow.vertex_color_use_as_albedo = true
	_glow.disable_fog = true
	_glow.albedo_color = Color(_color, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clear := Color(1, 1, 1, 0)
	for turn: float in [0.0, PI / 2.0]:
		var side := Vector3(cos(turn), 0, sin(turn)) * 0.075
		for s: float in [-1.0, 1.0]:
			# Más fuerte en el centro y abajo; se apaga hacia los bordes y hacia arriba.
			for v: Array in [[Vector3.ZERO, Color.WHITE], [side * s, clear], [Vector3(0, BEAM, 0), clear]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	for i in 24:
		var a := i * TAU / 24.0
		var b := (i + 1) * TAU / 24.0
		for v: Array in [[Vector3.ZERO, Color(1, 1, 1, 0.8)], [Vector3(cos(a), 0, sin(a)) * 0.34, clear], [Vector3(cos(b), 0, sin(b)) * 0.34, clear]]:
			st.set_color(v[1])
			st.add_vertex((v[0] as Vector3) + Vector3(0, 0.03, 0))
	_light.add_child(Props.mesh_node(st.commit(), _glow, Vector3.ZERO, false))


## El saquito: el perfil POUCH dando la vuelta, con la boca fruncida.
static func _pouch_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var at := func(ring: int, i: int) -> Vector3:
		var turn := i * TAU / SIDES
		var folds := 1.0 + 0.16 * cos(turn * 6.0) * smoothstep(0.09, 0.20, POUCH[ring][1])
		return Vector3(cos(turn) * POUCH[ring][0] * folds, POUCH[ring][1], sin(turn) * POUCH[ring][0] * folds)
	for ring in POUCH.size() - 1:
		for i in SIDES:
			var a: Vector3 = at.call(ring, i)
			var b: Vector3 = at.call(ring, i + 1)
			var c: Vector3 = at.call(ring + 1, i + 1)
			var d: Vector3 = at.call(ring + 1, i)
			for v: Vector3 in [a, b, c, a, c, d]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	_mesh = st.commit()
	return _mesh
