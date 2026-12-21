class_name Controls
extends RefCounted
## Controles de PC: movimiento con WASD, flechas y mando; cámara con Q/E y el stick
## derecho. En móvil se juega con el dedo: la mitad izquierda de la pantalla es el
## joystick (scripts/ui/joystick.gd) y la derecha gira la cámara
## (scripts/ui/camera_drag.gd). Con el ratón también se puede arrastrar, porque el
## proyecto emula toques desde el ratón.

const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_UP := &"move_up"
const MOVE_DOWN := &"move_down"
const CAMERA_LEFT := &"camera_left"
const CAMERA_RIGHT := &"camera_right"
const CAMERA_UP := &"camera_up"
const CAMERA_DOWN := &"camera_down"
const DEADZONE := 0.2

## Teclas físicas (misma posición en cualquier distribución de teclado) por acción.
const KEYS := {
	MOVE_LEFT: [KEY_A, KEY_LEFT],
	MOVE_RIGHT: [KEY_D, KEY_RIGHT],
	MOVE_UP: [KEY_W, KEY_UP],
	MOVE_DOWN: [KEY_S, KEY_DOWN],
	CAMERA_LEFT: [KEY_Q],
	CAMERA_RIGHT: [KEY_E],
	CAMERA_UP: [KEY_R],
	CAMERA_DOWN: [KEY_F],
}
## Botones del mando por acción (la cruceta mueve, como el stick izquierdo).
const PAD_BUTTONS := {
	MOVE_LEFT: JOY_BUTTON_DPAD_LEFT,
	MOVE_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	MOVE_UP: JOY_BUTTON_DPAD_UP,
	MOVE_DOWN: JOY_BUTTON_DPAD_DOWN,
}
## Eje del mando y su signo por acción.
const PAD_AXES := {
	MOVE_LEFT: [JOY_AXIS_LEFT_X, -1.0],
	MOVE_RIGHT: [JOY_AXIS_LEFT_X, 1.0],
	MOVE_UP: [JOY_AXIS_LEFT_Y, -1.0],
	MOVE_DOWN: [JOY_AXIS_LEFT_Y, 1.0],
	CAMERA_LEFT: [JOY_AXIS_RIGHT_X, -1.0],
	CAMERA_RIGHT: [JOY_AXIS_RIGHT_X, 1.0],
	CAMERA_UP: [JOY_AXIS_RIGHT_Y, -1.0],
	CAMERA_DOWN: [JOY_AXIS_RIGHT_Y, 1.0],
}


## Registra las acciones si no existen (se puede llamar varias veces).
static func setup() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, DEADZONE)
		for key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
		if PAD_BUTTONS.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD_BUTTONS[action]
			InputMap.action_add_event(action, button)
		var motion := InputEventJoypadMotion.new()
		motion.axis = PAD_AXES[action][0]
		motion.axis_value = PAD_AXES[action][1]
		InputMap.action_add_event(action, motion)


## Dirección de movimiento por teclado o mando (x derecha, y abajo), longitud 0..1.
static func move_vector() -> Vector2:
	setup()
	return Input.get_vector(MOVE_LEFT, MOVE_RIGHT, MOVE_UP, MOVE_DOWN)


## Giro de cámara por teclado o mando (x: girar a la derecha, y: mirar más abajo).
static func camera_vector() -> Vector2:
	setup()
	return Input.get_vector(CAMERA_LEFT, CAMERA_RIGHT, CAMERA_UP, CAMERA_DOWN)


## true si se juega con el dedo (móvil, también desde el navegador). No sirve
## DisplayServer.is_touchscreen_available(): da true en PC porque el proyecto emula
## toques con el ratón.
static func uses_touch() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
