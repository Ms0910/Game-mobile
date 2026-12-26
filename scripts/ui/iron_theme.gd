class_name IronTheme
extends RefCounted
## Aspecto de la ficha del personaje y del marcador de la vida: piedra, bronce y letra de libro. El del resto de la interfaz es UITheme.

const GOLD := Color("ffd98a")
const TEXT := Color("f2e9d8")
const DIM := Color("a8997f")
const BETTER := Color("7fe28a")
const WORSE := Color("ff7d66")
const BRONZE := Color("8c6d42")
const DARK := Color("0d0b0a")

const SIZE := 20
const SMALL := 17
const TITLE := 27

## Los fondos de un botón en cada estado.
const BUTTON := [["normal", Color("3b2416")], ["hover", Color("553420")], ["pressed", Color("2a1910")], ["disabled", Color("1e1a17")]]

static var _font: Font
static var _bold: Font


static func font(bold := false) -> Font:
	if _font == null:
		_font = _book(400)
		_bold = _book(700)
	return _bold if bold else _font


## La primera que haya en el ordenador.
static func _book(weight: int) -> SystemFont:
	var one := SystemFont.new()
	one.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Palatino", "URW Palladio L", "Georgia", "serif"])
	one.font_weight = weight
	return one


static func build() -> Theme:
	var theme := UITheme.build()
	theme.default_font = font()
	theme.default_font_size = SIZE
	theme.set_color("font_color", "Label", TEXT)
	theme.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	for state: Array in BUTTON:
		theme.set_stylebox(state[0], "Button", button_box(state))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		theme.set_color(state, "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", DIM.darkened(0.3))
	theme.set_font("font", "Button", font(true))
	# Lo que tiene el foco del teclado o del mando.
	theme.set_stylebox("focus", "Button", UITheme.box(Color.TRANSPARENT, 3, GOLD, 1, 14))
	theme.set_stylebox("normal", "LineEdit", bevel(DARK, BRONZE.darkened(0.3)))
	theme.set_stylebox("focus", "LineEdit", UITheme.box(Color.TRANSPARENT, 3, GOLD, 2, 14))
	theme.set_stylebox("read_only", "LineEdit", bevel(DARK, BRONZE.darkened(0.5)))
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_placeholder_color", "LineEdit", DIM.darkened(0.25))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_color("selection_color", "LineEdit", BRONZE.darkened(0.2))
	theme.set_font_size("font_size", "LineEdit", 24)
	theme.set_stylebox("scroll", "VScrollBar", bevel(DARK, Color("2c241b"), 0))
	for state: Array in [["grabber", 0.25], ["grabber_highlight", 0.0], ["grabber_pressed", 0.0]]:
		theme.set_stylebox(state[0], "VScrollBar", bevel(BRONZE.darkened(state[1]), BRONZE.darkened(0.5), 5))
	return theme


static func button_box(state: Array, padding := 14) -> StyleBoxFlat:
	return bevel(state[1], BRONZE if state[0] != "disabled" else BRONZE.darkened(0.5), padding)


## Caja de cantos rectos con un filo.
static func bevel(color: Color, border: Color, padding := 14) -> StyleBoxFlat:
	var box := UITheme.box(color, 3, border, 2, padding)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 2
	return box


## Raya de bronce que se apaga hacia los lados, con un rombo en el centro.
static func rule() -> Control:
	var one := Control.new()
	one.custom_minimum_size = Vector2(0, 9)
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	one.draw.connect(func():
		var mid := one.size * 0.5
		var none := Color(BRONZE, 0.0)
		one.draw_polyline_colors([Vector2(0, mid.y), mid, Vector2(one.size.x, mid.y)], [none, BRONZE, none], 1.5, true)
		for step: Array in [[5.0, DARK], [4.0, BRONZE.lightened(0.2)]]:
			var r: float = step[0]
			one.draw_colored_polygon([mid + Vector2(-r, 0), mid + Vector2(0, -r), mid + Vector2(r, 0), mid + Vector2(0, r)], step[1]))
	return one


static func label(text: String, size := SIZE, color := TEXT, bold := false) -> Label:
	var one := Label.new()
	one.text = text
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	one.add_theme_font_override("font", font(bold))
	one.add_theme_font_size_override("font_size", size)
	one.add_theme_color_override("font_color", color)
	one.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	one.add_theme_constant_override("shadow_offset_x", 1)
	one.add_theme_constant_override("shadow_offset_y", 2)
	return one
