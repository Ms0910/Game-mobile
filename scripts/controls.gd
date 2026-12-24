class_name Controls
extends RefCounted
## Controles de PC: movimiento con WASD, flechas y mando; saltar con Espacio o el
## botón A; cámara con Q/E y el stick derecho; atacar con el clic izquierdo, J o el botón X, y sacar o guardar el arma con
## X o el botón Y; bloquear con C, K o LB (manteniendo) y esquivar con Mayúsculas, L o RB; recoger el botín con G o el botón B. En móvil se juega con el dedo: la mitad izquierda de la pantalla es el
## joystick (scripts/ui/joystick.gd) y la derecha gira la cámara
## (scripts/ui/camera_drag.gd), con los botones de pelear en la esquina (scripts/ui/fight_buttons.gd). En PC el clic izquierdo no mueve: el proyecto solo
## emula toques con el ratón fuera de PC (pointing/emulate_touch_from_mouse.pc=false).

const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_UP := &"move_up"
const MOVE_DOWN := &"move_down"
const CAMERA_LEFT := &"camera_left"
const CAMERA_RIGHT := &"camera_right"
const CAMERA_UP := &"camera_up"
const CAMERA_DOWN := &"camera_down"
const JUMP := &"jump"
const ATTACK := &"attack"
const STOW := &"stow"
const LOOT := &"loot"
const BLOCK := &"block"
const DODGE := &"dodge"
const DEADZONE := 0.2

## Teclas físicas (misma posición en cualquier distribución de teclado) por acción.
const KEYS := {
	MOVE_LEFT: [KEY_A, KEY_LEFT],
	MOVE_RIGHT: [KEY_D, KEY_RIGHT],
	MOVE_UP: [KEY_W, KEY_UP],
	MOVE_DOWN: [KEY_S, KEY_DOWN],
	# Q gira la cámara alrededor del personaje hacia la izquierda (la vista va hacia la
	# derecha) y E al revés, como un carrusel; el ratón y el stick miran hacia donde
	# se mueven.
	CAMERA_LEFT: [KEY_E],
	CAMERA_RIGHT: [KEY_Q],
	CAMERA_UP: [KEY_R],
	CAMERA_DOWN: [KEY_F],
	JUMP: [KEY_SPACE],
	ATTACK: [KEY_J],
	STOW: [KEY_X],
	LOOT: [KEY_G],
	BLOCK: [KEY_C, KEY_K],
	DODGE: [KEY_SHIFT, KEY_L],
}
## Botones del mando por acción (la cruceta mueve, como el stick izquierdo).
const PAD_BUTTONS := {
	MOVE_LEFT: JOY_BUTTON_DPAD_LEFT,
	MOVE_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	MOVE_UP: JOY_BUTTON_DPAD_UP,
	MOVE_DOWN: JOY_BUTTON_DPAD_DOWN,
	JUMP: JOY_BUTTON_A,
	ATTACK: JOY_BUTTON_X,
	STOW: JOY_BUTTON_Y,
	LOOT: JOY_BUTTON_B,
	BLOCK: JOY_BUTTON_LEFT_SHOULDER,
	DODGE: JOY_BUTTON_RIGHT_SHOULDER,
}
## Botones del ratón por acción.
const MOUSE_BUTTONS := {ATTACK: MOUSE_BUTTON_LEFT}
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
		if MOUSE_BUTTONS.has(action):
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTONS[action]
			InputMap.action_add_event(action, click)
		if PAD_AXES.has(action):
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


## true en el fotograma en que se pulsa saltar.
static func jump_pressed() -> bool:
	setup()
	return Input.is_action_just_pressed(JUMP)


## true si se juega con el dedo (móvil, también desde el navegador). No sirve
## DisplayServer.is_touchscreen_available(): da true cuando se emulan toques con el
## ratón.
static func uses_touch() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
