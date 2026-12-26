class_name Lamps
extends Node3D
## Faroles, velas, setas que brillan y braseros. Hay cientos, así que casi toda su luz es pintada: el suelo y la hierba la
## llevan en un mapa (Scenery.light_map) y cada una tiene su resplandor. Solo las más cercanas al jugador encienden una luz
## de verdad, para los personajes y los árboles.

## A quién siguen las luces de verdad.
var follow: Node3D
## Todas: {at, color, reach (m), power, halo (m)}.
var all: Array[Dictionary] = []

## Cuántas luces de verdad como mucho (cuántas se usan lo dice Settings), hasta dónde se buscan y cada cuánto.
const REAL := 12
const RANGE := 38.0
const EVERY := 0.25
## Capa del suelo y la hierba: ya llevan la luz pintada y estas no les dan.
const PAINTED_LAYER := 1 << 9

var _lights: Array[OmniLight3D] = []
var _uses: Array[int] = []
var _wait := 0.0
var _warm := 4


func _ready() -> void:
	_build_sprites("halo", all, func(lamp: Dictionary) -> float: return lamp["halo"], func(lamp: Dictionary) -> Vector3: return lamp["at"])
	var fires := all.filter(func(lamp: Dictionary) -> bool: return lamp.has("fire"))
	_build_sprites("fuego", fires, func(lamp: Dictionary) -> float: return lamp["fire"], func(lamp: Dictionary) -> Vector3: return lamp["at"] - Vector3(0, 0.25, 0))
	for i in REAL:
		var light := OmniLight3D.new()
		light.light_energy = 0.0
		light.light_cull_mask = 0xFFFFF & ~PAINTED_LAYER
		light.visible = false
		add_child(light)
		_lights.append(light)
		_uses.append(-1)


func _build_sprites(shader: String, list: Array, size: Callable, place: Callable) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = QuadMesh.new()
	many.instance_count = list.size()
	for i in list.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(size.call(list[i]))), place.call(list[i])))
		many.set_instance_color(i, list[i]["color"])
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/%s.gdshader" % shader)
	Terrain.dress(material)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _process(delta: float) -> void:
	if follow == null:
		return
	if _warm > 0:
		# Al cargar se enciende una junto al jugador, casi a cero, para que la gráfica la tenga preparada.
		_warm -= 1
		_lights[0].position = follow.global_position + Vector3(0, 2, 0)
		_lights[0].light_energy = 0.011
		_lights[0].visible = true
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_choose()
	var time := Time.get_ticks_msec() / 1000.0
	for i in REAL:
		var light := _lights[i]
		var want := 0.0
		if _uses[i] >= 0:
			var lamp := all[_uses[i]]
			var at: Vector3 = lamp["at"]
			if light.position != at:
				# Antes de irse a otra, se apaga.
				if light.light_energy < 0.02:
					light.position = at
					light.light_color = lamp["color"]
					light.omni_range = lamp["reach"] * 1.5
			else:
				want = lamp["power"] * (1.0 + 0.08 * sin(time * 9.0 + at.x * 3.1) + 0.06 * sin(time * 14.3 + at.z * 2.3))
		light.light_energy = move_toward(light.light_energy, want, delta * 4.0)
		light.visible = light.light_energy > 0.01


## Las más cercanas, sin quitarle la suya a la luz que ya la tiene.
func _choose() -> void:
	var here := follow.global_position
	var near: Array[Vector2] = []
	for i in all.size():
		var away := here.distance_squared_to(all[i]["at"])
		if away < RANGE * RANGE:
			near.append(Vector2(away, i))
	near.sort()
	var wanted: Array[int] = []
	for pair in near.slice(0, Settings.quality()["lights"]):
		wanted.append(int(pair.y))
	for i in REAL:
		if _uses[i] in wanted:
			wanted.erase(_uses[i])
		else:
			_uses[i] = -1
	for i in REAL:
		if _uses[i] < 0 and not wanted.is_empty():
			_uses[i] = wanted.pop_front()
