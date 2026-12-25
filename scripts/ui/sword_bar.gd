class_name SwordBar
extends Control
## Barra con forma de espada, que se llena de la guarda a la punta (assets/shaders/espada.gdshader). Sin empuñadura es solo una
## hoja estrecha.

## Lo que ocupa la empuñadura (px).
const HILT := 84.0

## Lo llena que está, de 0 a 1.
var part := 1.0:
	set(value):
		part = clampf(value, 0.0, 1.0)
		_look.set_shader_parameter("part", part)
var color: Color:
	set(value):
		color = value
		_look.set_shader_parameter("fill", color)

var _look := ShaderMaterial.new()


func _init(fill: Color, blade: float, hilt := true) -> void:
	_look.shader = preload("res://assets/shaders/espada.gdshader")
	_look.set_shader_parameter("blade", blade)
	_look.set_shader_parameter("hilt", HILT if hilt else 0.0)
	material = _look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = fill


func _draw() -> void:
	_look.set_shader_parameter("size", size)
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
