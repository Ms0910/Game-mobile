class_name CameraDrag
extends Control
## Gira la cámara arrastrando con clic derecho en cualquier parte. La rueda del ratón acerca y aleja.
## El mundo recoge cada fotograma lo acumulado con take_rotation() y take_zoom().

## Radianes por píxel arrastrado (en píxeles de la ventana base del proyecto).
const SENSITIVITY := 0.006
## Metros por paso de la rueda del ratón.
const ZOOM_STEP := 0.6

## Paneles de la interfaz: la rueda sobre ellos los desplaza, no acerca la cámara.
var blockers: Array[Control] = []

var _rotation := Vector2.ZERO
var _zoom := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Giro acumulado desde la última llamada (x: a la derecha, y: hacia abajo), en radianes.
func take_rotation() -> Vector2:
	var r := _rotation
	_rotation = Vector2.ZERO
	return r


## Cambio de distancia acumulado desde la última llamada, en metros.
func take_zoom() -> float:
	var z := _zoom
	_zoom = 0.0
	return z


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_rotation += event.relative * SENSITIVITY * float(Settings.value("camara"))
	elif event is InputEventMouseButton and event.pressed and not _is_blocked(event.position):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom -= ZOOM_STEP
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom += ZOOM_STEP


func _is_blocked(point: Vector2) -> bool:
	for c in blockers:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(point):
			return true
	return false
