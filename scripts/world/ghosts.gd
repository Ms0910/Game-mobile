class_name Ghosts
extends Node3D
## Las ánimas del Bosque de los Muertos: la guardia, de pie junto a sus espadas; la Compaña, que va en dos filas con sus faroles hacia la
## tumba; y Liria, que se deja ver de lejos. No hacen nada a nadie: si alguien se acerca, se desvanecen (anima.gdshader). Los modelos los
## hace art/libres/crear_animas.gd.

## A quién evitan.
var follow: Node3D

## La Compaña: de dónde a dónde va por el camino (m), a qué paso (m/s), cuántas parejas y cuánto se separan.
const WALK := Vector2(560.0, 856.0)
const PACE := 0.85
const PAIRS := 22
const APART := 1.9
## Dónde se ve a Liria: [por dónde del camino, a qué lado, giro].
const LIRIA := [[402.0, 13.0, 0.5], [571.0, -15.0, -0.4], [700.0, -9.5, 0.3], [820.0, 9.5, -0.3], [884.6, 1.6, 0.0]]
const FAR := 260.0

var _walkers: Array[MultiMesh] = []
var _material: ShaderMaterial
var _time := 0.0
var _nodes: Array[MultiMeshInstance3D] = []


func _ready() -> void:
	_material = (load("res://assets/models/ciudad/anima.tres") as ShaderMaterial).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var guard := [[], []]
	for i in 46:
		var v := rng.randf_range(Landmarks.RANKS.x + 2.0, Landmarks.RANKS.y - 2.0)
		var off := rng.randf_range(Landmarks.RANKS_OFF.x + 1.0, Landmarks.RANKS_OFF.y - 4.0) * (1.0 if i % 2 else -1.0)
		var at := Terrain.on_ground(Terrain.road(3, v, off))
		if not Buildings.covers(at.x, at.z, 0.6):
			guard[i % 4 / 2].append(_stand(at, 3, v, rng.randf_range(-0.15, 0.15)))
	_show("anima_guardia", guard[0])
	_show("anima_guardia_2", guard[1])
	_show("anima_liria", LIRIA.map(func(one: Array) -> Transform3D: return _stand(Terrain.on_ground(Terrain.road(3, one[0], one[1])), 3, one[0], one[2])))
	for i in 4:
		var many := _show("anima_paso_%d" % (i + 1), range(PAIRS * 2 / 4).map(func(_k: int) -> Transform3D: return Transform3D.IDENTITY))
		_walkers.append(many)
	_step()


## De pie, de cara a quien llega de la ciudad.
static func _stand(at: Vector3, arm: int, v: float, turn: float) -> Transform3D:
	var way := -Terrain.road_way(arm, v)
	return Transform3D(Basis(Vector3.UP, atan2(way.x, way.y) + turn), at)


func _show(id: String, list: Array) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	# Sin esto, en modo compatible (OpenGL) el color de la malla se pierde y se ven enteras como la llama.
	many.use_colors = true
	many.mesh = load(Buildings.DIR % id)
	many.instance_count = list.size()
	for i in list.size():
		many.set_instance_transform(i, list[i])
		many.set_instance_color(i, Color.WHITE)
		many.set_instance_custom_data(i, Color(fposmod(i * 0.618 + id.length() * 0.13, 1.0), fposmod(i * 0.317, 1.0), 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id.begins_with("anima_paso"):
		# Se mueven sin parar: que no haya que volver a medirlas.
		var from := Terrain.road(3, WALK.x)
		var to := Terrain.road(3, WALK.y)
		node.custom_aabb = AABB(from, Vector3.ZERO).expand(to).grow(60.0)
	add_child(node)
	_nodes.append(node)
	return many


func _process(delta: float) -> void:
	_time += delta
	if follow == null:
		return
	var here := follow.global_position
	visible = Terrain.share(here.x, here.z, 3) > 0.02
	if visible:
		_material.set_shader_parameter("walker", here)
		_step()


## Cada pareja, detrás de la anterior y sin salirse del camino. Van repartidas entre las cuatro mallas.
func _step() -> void:
	var long := WALK.y - WALK.x
	for i in PAIRS * 2:
		var pair := i / 2
		# Por grupos de tres parejas, con hueco entre grupo y grupo.
		var v := WALK.x + fposmod(pair / 3 * (long * 3.0 / PAIRS) + pair % 3 * 2.7 + 0.5 * (i % 2) + _time * PACE, long)
		var side := (-1.0 if i % 2 else 1.0) * (APART + 0.25 * sin(pair * 2.3 + _time * 0.21))
		var way := Terrain.road_way(3, v)
		var at := Terrain.on_ground(Terrain.road(3, v, side))
		# Nacen y se pierden en la niebla, sin aparecer de golpe.
		var size := 1.04 * smoothstep(0.0, 6.0, v - WALK.x) * smoothstep(0.0, 6.0, WALK.y - v) + 0.001
		_walkers[(pair + 2 * (i % 2)) % 4].set_instance_transform(i / 4, Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)).scaled(Vector3.ONE * size), at))
