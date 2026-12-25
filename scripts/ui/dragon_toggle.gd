class_name DragonToggle
extends TextureButton
## La cabeza del dragón de la barra. Al pasar el ratón se le encienden los ojos, y al pulsarla da un cabezazo. Lo que hace al
## pulsarla lo decide ActionBar.

## Centro de cada ojo y lo que mide su resplandor (partes del dibujo).
const EYES: Array[Vector2] = [Vector2(0.390, 0.512), Vector2(0.610, 0.512)]
const EYE_SIZE := Vector2(0.17, 0.12)
const MAGIC := Color(0.45, 1.0, 0.62)
const HOVER_TIME := 0.18
## Lo que se puede pulsar: un óvalo que coge la cabeza entera y las púas (partes del dibujo).
const REACH := Rect2(0.10, 0.12, 0.80, 0.84)

## Lo encendidos que están los ojos, de 0 a 1 (algo más al pulsar).
var glow := 0.0:
	set(value):
		glow = value
		_eyes.queue_redraw()

var _eyes := Control.new()
var _glow_tween: Tween
var _nod: Tween


func _init() -> void:
	texture_normal = ActionBar.art("dragon")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	focus_mode = Control.FOCUS_NONE
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_eyes.material = light
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)
	resized.connect(func(): pivot_offset = size * Vector2(0.5, 0.6))
	mouse_entered.connect(_light.bind(1.0))
	mouse_exited.connect(_light.bind(0.0))
	pressed.connect(_answer)


func _has_point(point: Vector2) -> bool:
	var at := (point / size - REACH.get_center()) / (REACH.size * 0.5)
	return at.length() < 1.0


func _light(to: float) -> void:
	if _glow_tween:
		_glow_tween.kill()
	_glow_tween = create_tween()
	_glow_tween.tween_property(self, "glow", to, HOVER_TIME).set_ease(Tween.EASE_OUT)


## Se encoge y vuelve, con un fogonazo en los ojos.
func _answer() -> void:
	if _nod:
		_nod.kill()
	scale = Vector2.ONE * 0.93
	_nod = create_tween()
	_nod.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	glow = 1.7
	_light(1.0 if is_hovered() else 0.0)


func _draw_eyes() -> void:
	if glow <= 0.0:
		return
	var half := size * EYE_SIZE * 0.5
	for eye in EYES:
		for ring: Array in [[1.0, 0.6], [2.4, 0.2]]:
			var reach: Vector2 = half * ring[0]
			_eyes.draw_texture_rect(WingButton.halo(), Rect2(size * eye - reach, reach * 2.0), false, Color(MAGIC, ring[1] * glow))
