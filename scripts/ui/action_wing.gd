class_name ActionWing
extends Control
## Un ala de la barra, con sus accesos (los de GameData.SYSTEMS de ese lado). Se pliega hacia el centro según `spread`, que lo mueve
## ActionBar para las dos a la vez: baja y resbala por detrás del marco, se apaga, y los accesos se van de fuera adentro.

signal asked(id: String)

const SIZE := Vector2(356, 168)
## Dónde van los accesos: lo que se separa cada uno del nacimiento del ala, y su altura.
const SPOTS: Array[Vector2] = [Vector2(66, 106), Vector2(122, 107), Vector2(178, 105), Vector2(234, 99), Vector2(289, 88)]
## Cuánto se retrasa el último acceso en salir respecto al primero (parte del recorrido).
const STAGGER := 0.55
## Lo que baja al plegarse, y como mucho (px): es más alta que el marco, y si no se vería cortada por encima de él.
const SINK := Vector2(120.0, 50.0)

## A qué lado está: -1 a la izquierda, 1 a la derecha.
var side := -1.0
## Abierta o abriéndose: solo entonces se puede pulsar.
var live := true:
	set(value):
		live = value
		mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE
		for button in buttons:
			button.mouse_filter = mouse_filter
var spread := 1.0:
	set(value):
		spread = value
		_pose()
var buttons: Array[WingButton] = []

var _sail: Control


func _init(which: float) -> void:
	side = which
	# Lo que ya ha pasado por detrás del marco no se ve.
	clip_contents = true
	_sail = Control.new()
	_sail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sail.size = SIZE
	add_child(_sail)
	var skin := TextureRect.new()
	skin.texture = ActionBar.art("ala")
	skin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	skin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skin.flip_h = side > 0.0
	skin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sail.add_child(skin)
	for id: String in GameData.SYSTEMS:
		if GameData.SYSTEMS[id]["side"] != ("left" if side < 0.0 else "right"):
			continue
		var button := WingButton.new(id)
		buttons.append(button)
		_sail.add_child(button)
		button.pressed.connect(func(): asked.emit(id))
	# En GameData van de izquierda a derecha; aquí, del centro hacia fuera.
	if side < 0.0:
		buttons.reverse()
	for i in buttons.size():
		var spot := SPOTS[mini(i, SPOTS.size() - 1)]
		buttons[i].position = Vector2(SIZE.x - spot.x if side < 0.0 else spot.x, spot.y) - buttons[i].size * 0.5
	live = true


## Se engancha al lado del marco (su padre), `tuck` píxeles por detrás de él.
func attach(tuck: float) -> void:
	var edge := 0.0 if side < 0.0 else 1.0
	anchor_left = edge
	anchor_right = edge
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = tuck - SIZE.x if side < 0.0 else -tuck
	offset_right = offset_left + SIZE.x
	offset_top = -SIZE.y
	offset_bottom = 0.0


func _pose() -> void:
	visible = spread > 0.001
	var folded := 1.0 - spread
	_sail.position = Vector2(-side * folded * SIZE.x, minf(folded * SINK.x, SINK.y))
	_sail.modulate.a = smoothstep(0.0, 0.7, spread)
	for i in buttons.size():
		# El 0 es el más cercano al centro: sale el primero y se va el último.
		var late := STAGGER * i / maxf(buttons.size() - 1, 1.0)
		var shown := clampf((spread - late) / (1.0 - STAGGER), 0.0, 1.0)
		buttons[i].modulate.a = shown
		buttons[i].scale = Vector2.ONE * lerpf(0.6, 1.0, shown)


## Las puntas de arriba, donde no hay ala, dejan pasar el ratón.
func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2(0, SIZE.y * 0.3), Vector2(SIZE.x, SIZE.y * 0.7)).has_point(point)
