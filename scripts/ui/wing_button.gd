class_name WingButton
extends Button
## Acceso a una pantalla del juego (GameData.SYSTEMS) en un ala de la barra: un medallón con su emblema. Los de lo que aún no está
## en el juego salen apagados.

const SIDE := 54.0
const EMBLEM := 33.0
const MAGIC := Color("6fe0a0")

var id := ""
## Su pantalla está abierta.
var lit := false:
	set(value):
		if value != lit:
			lit = value
			queue_redraw()

static var _halo: GradientTexture2D


func _init(system: String) -> void:
	id = system
	custom_minimum_size = Vector2.ONE * SIDE
	size = custom_minimum_size
	pivot_offset = size * 0.5
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for change: Signal in [mouse_entered, mouse_exited, button_down, button_up]:
		change.connect(queue_redraw)


func is_ready() -> bool:
	return GameData.SYSTEMS[id]["ready"]


func about() -> Array:
	var data: Dictionary = GameData.SYSTEMS[id]
	return [data["name"], data["key"] if is_ready() else "Aún no está en el juego", data["text"]]


## Es redondo.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) < size.x * 0.5


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	var dim := Color.WHITE if is_ready() else Color(0.62, 0.60, 0.58)
	draw_texture_rect(ActionBar.art("medallon"), all, false, dim)
	if lit or (is_hovered() and is_ready()):
		draw_texture_rect(halo(), all.grow(-7.0), false, Color(MAGIC, 0.55) if lit else Color(1.0, 0.75, 0.4, 0.45))
	var emblem := Rect2(size * 0.5 - Vector2.ONE * EMBLEM * 0.5, Vector2.ONE * EMBLEM)
	if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]:
		emblem = emblem.grow(-2.0)
	draw_texture_rect(ActionBar.art(id), emblem, false, Color(1.5, 1.45, 1.35) if is_ready() else Color(0.5, 0.5, 0.52))


## Un resplandor redondo que se apaga hacia fuera.
static func halo() -> Texture2D:
	if _halo == null:
		var tones := Gradient.new()
		tones.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = tones
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
	return _halo
