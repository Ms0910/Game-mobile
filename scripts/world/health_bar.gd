class_name HealthBar
extends Node3D
## Barra de vida que flota sobre alguien y mira siempre a la cámara. Solo se ve si le falta vida.

const SIZE := Vector2(0.92, 0.10)
const FULL := Color("7be07a")
const EMPTY := Color("d9534a")

var _fill: MeshInstance3D
var _color: StandardMaterial3D


func _init() -> void:
	add_child(_piece(SIZE, Color(0.06, 0.04, 0.1, 0.85), 9))
	_fill = _piece(SIZE - Vector2(0.06, 0.045), FULL, 10)
	add_child(_fill)
	_color = _fill.material_override as StandardMaterial3D
	visible = false


static func _piece(size: Vector2, color: Color, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = priority
	var node := Props.mesh_node(quad, m, Vector3.ZERO, false)
	node.layers = Props.LABEL_LAYER
	return node


## `part`: vida que queda, de 0 a 1.
func show_part(part: float) -> void:
	visible = part > 0.0 and part < 1.0
	if not visible:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_basis = camera.global_basis
	_fill.scale.x = part
	_fill.position.x = -(SIZE.x - 0.06) / 2.0 * (1.0 - part)
	_color.albedo_color = EMPTY.lerp(FULL, part)
