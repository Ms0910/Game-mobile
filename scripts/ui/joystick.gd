class_name TouchJoystick
extends Control
## Joystick flotante: toca en la mitad izquierda de la pantalla y arrastra para moverte
## (la mitad derecha gira la cámara, ver CameraDrag). Solo con el dedo: en PC no se
## emulan toques con el ratón, así que el clic izquierdo no lo activa.

const RADIUS := 110.0
const DEADZONE := 0.12

## Vector de salida (x derecha, y abajo), longitud 0..1.
var output := Vector2.ZERO
## Controles que tapan el joystick (paneles de la interfaz): un toque sobre ellos no lo activa.
var blockers: Array[Control] = []

var _touch_index := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
var _alpha := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and event.position.x < get_viewport_rect().size.x * 0.5 \
				and not _is_blocked(event.position):
			_touch_index = event.index
			_origin = event.position
			_knob = event.position
			output = Vector2.ZERO
		elif not event.pressed and event.index == _touch_index:
			_release()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var offset: Vector2 = event.position - _origin
		if offset.length() > RADIUS:
			# El joystick sigue al dedo si se aleja mucho.
			_origin = event.position - offset.normalized() * RADIUS
			offset = event.position - _origin
		_knob = event.position
		var v := offset / RADIUS
		output = v if v.length() > DEADZONE else Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release()


func _release() -> void:
	_touch_index = -1
	output = Vector2.ZERO


func _is_blocked(point: Vector2) -> bool:
	for c in blockers:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(point):
			return true
	return false


func _process(delta: float) -> void:
	var target_alpha := 1.0 if _touch_index != -1 else 0.0
	_alpha = move_toward(_alpha, target_alpha, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.0:
		return
	draw_circle(_origin, RADIUS, Color(0.05, 0.03, 0.12, 0.35 * _alpha))
	draw_arc(_origin, RADIUS, 0, TAU, 48, Color(0.85, 0.7, 1.0, 0.5 * _alpha), 4.0, true)
	draw_circle(_knob, 46.0, Color(0.85, 0.7, 1.0, 0.75 * _alpha))
