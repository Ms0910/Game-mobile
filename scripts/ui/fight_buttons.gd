class_name FightButtons
extends Control
## Botones para pelear con el dedo, abajo a la derecha: atacar (mantener, para tensar el arco, cargar la varita o encadenar
## tajos), bloquear (mantener), esquivar y saltar. Hacen lo mismo que las teclas: lanzan las acciones de Controls. Cada uno sigue a su
## dedo, así que se puede andar, girar la cámara y pelear a la vez.

## Acción, tamaño (radio) y dónde va, desde la esquina de abajo a la derecha.
const SPOTS := [
	[Controls.ATTACK, 78.0, Vector2(-112, -128)],
	[Controls.BLOCK, 54.0, Vector2(-262, -92)],
	[Controls.DODGE, 54.0, Vector2(-206, -240)],
	[Controls.JUMP, 46.0, Vector2(-82, -276)],
]

## Se usan (se juega con el dedo). Con una pantalla abierta se esconden igual (lo hace el mundo).
var on := false
## Sus zonas, para que el joystick y la cámara no cojan ese dedo.
var zones: Array[Control] = []

var _fingers := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for spot: Array in SPOTS:
		var zone := Control.new()
		zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zone.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		var r: float = spot[1]
		var at: Vector2 = spot[2]
		zone.offset_left = at.x - r
		zone.offset_right = at.x + r
		zone.offset_top = at.y - r
		zone.offset_bottom = at.y + r
		zone.draw.connect(_paint.bind(zone, spot[0], r))
		add_child(zone)
		zones.append(zone)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			_let_go())


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed and is_visible_in_tree():
		for i in zones.size():
			if touch.position.distance_to(zones[i].get_global_rect().get_center()) <= float(SPOTS[i][1]) and not SPOTS[i][0] in _fingers.values():
				_fingers[touch.index] = SPOTS[i][0]
				_send(SPOTS[i][0], true)
				get_viewport().set_input_as_handled()
				return
	elif not touch.pressed and _fingers.has(touch.index):
		_send(_fingers[touch.index], false)
		_fingers.erase(touch.index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_let_go()


func _let_go() -> void:
	for finger: int in _fingers:
		_send(_fingers[finger], false)
	_fingers.clear()


func _send(action: StringName, pressed: bool) -> void:
	Controls.setup()
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	for zone in zones:
		zone.queue_redraw()


func _paint(zone: Control, action: StringName, r: float) -> void:
	var center := zone.size * 0.5
	var held := action in _fingers.values()
	zone.draw_circle(center, r, Color(0.05, 0.03, 0.12, 0.62 if held else 0.42))
	zone.draw_arc(center, r - 2.0, 0, TAU, 48, Color(0.85, 0.7, 1.0, 0.95 if held else 0.6), 4.0, true)
	var ink := Color(1, 1, 1, 0.95 if held else 0.8)
	var k := r / 54.0
	match action:
		Controls.ATTACK:
			# Una espada en diagonal.
			var way := Vector2(1, -1).normalized()
			var side := way.orthogonal()
			var tip := center + way * 34.0 * k
			var hilt := center - way * 12.0 * k
			zone.draw_colored_polygon([tip, tip - way * 9.0 * k + side * 5.0 * k, hilt + side * 5.0 * k, hilt - side * 5.0 * k, tip - way * 9.0 * k - side * 5.0 * k], ink)
			zone.draw_line(hilt - side * 14.0 * k, hilt + side * 14.0 * k, ink, 5.0 * k, true)
			zone.draw_line(hilt, center - way * 30.0 * k, ink, 5.0 * k, true)
		Controls.BLOCK:
			var shape := PackedVector2Array()
			for p: Vector2 in [Vector2(-20, -22), Vector2(0, -28), Vector2(20, -22), Vector2(19, 4), Vector2(11, 18), Vector2(0, 28), Vector2(-11, 18), Vector2(-19, 4)]:
				shape.append(center + p * k)
			zone.draw_colored_polygon(shape, ink)
		Controls.JUMP:
			for y: float in [14.0, -6.0]:
				zone.draw_polyline([center + Vector2(-18, y) * k, center + Vector2(0, y - 16.0) * k, center + Vector2(18, y) * k], ink, 7.0 * k, true)
		Controls.DODGE:
			# Dos puntas de flecha.
			for x: float in [-14.0, 6.0]:
				zone.draw_polyline([center + Vector2(x, -18) * k, center + Vector2(x + 16.0, 0) * k, center + Vector2(x, 18) * k], ink, 7.0 * k, true)
