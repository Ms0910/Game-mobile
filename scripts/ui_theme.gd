class_name UITheme
extends RefCounted
## Tema visual del juego: bosque nocturno con tonos violetas y verdes brillantes.

const BG_TOP := Color("120f22")
const BG_BOTTOM := Color("0b1a14")
const PANEL := Color(0.10, 0.08, 0.17, 0.88)
const PANEL_BORDER := Color("3d2f63")
const ACCENT := Color("b04fd8")
const ACCENT_LIGHT := Color("d79bff")
const GLOW := Color("8dffb0")
const TEXT := Color("efe6ff")
const TEXT_DIM := Color("a99cc6")
const BUTTON := Color("3a2a66")
const BUTTON_HOVER := Color("4a3683")
const BUTTON_PRESSED := Color("2a1e4d")
const BUTTON_DISABLED := Color(0.16, 0.13, 0.24, 0.9)
const BUY := Color("2f7a4d")
const BUY_HOVER := Color("379159")
const BUY_PRESSED := Color("235c3a")

const FONT_SIZE := 24
const FONT_SIZE_SMALL := 19
const FONT_SIZE_BIG := 34


static func box(color: Color, radius := 14, border := Color.TRANSPARENT, border_width := 0, padding := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	if border_width > 0:
		sb.border_color = border
		sb.set_border_width_all(border_width)
	sb.content_margin_left = padding
	sb.content_margin_right = padding
	sb.content_margin_top = padding * 0.6
	sb.content_margin_bottom = padding * 0.6
	return sb


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = FONT_SIZE

	theme.set_color("font_color", "Label", TEXT)

	theme.set_stylebox("normal", "Button", box(BUTTON, 12))
	theme.set_stylebox("hover", "Button", box(BUTTON_HOVER, 12))
	theme.set_stylebox("pressed", "Button", box(BUTTON_PRESSED, 12))
	theme.set_stylebox("disabled", "Button", box(BUTTON_DISABLED, 12))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", TEXT)
	theme.set_color("font_pressed_color", "Button", TEXT)
	theme.set_color("font_disabled_color", "Button", TEXT_DIM.darkened(0.25))

	theme.set_stylebox("panel", "PanelContainer", box(PANEL, 16, PANEL_BORDER, 2, 16))

	# Campo de texto (el nombre del personaje).
	theme.set_stylebox("normal", "LineEdit", box(Color(0.05, 0.04, 0.1, 0.9), 12, PANEL_BORDER, 2, 16))
	theme.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, 12, ACCENT_LIGHT, 2, 16))
	theme.set_stylebox("read_only", "LineEdit", box(BUTTON_DISABLED, 12, PANEL_BORDER, 2, 16))
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("font_placeholder_color", "LineEdit", TEXT_DIM.darkened(0.2))
	theme.set_color("caret_color", "LineEdit", GLOW)
	theme.set_color("selection_color", "LineEdit", ACCENT.darkened(0.3))
	theme.set_font_size("font_size", "LineEdit", FONT_SIZE + 2)

	var bar_bg := box(Color(0.05, 0.04, 0.1, 0.9), 10, PANEL_BORDER, 2, 0)
	var bar_fill := box(GLOW.darkened(0.15), 10, Color.TRANSPARENT, 0, 0)
	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)
	theme.set_color("font_color", "ProgressBar", TEXT)
	theme.set_font_size("font_size", "ProgressBar", FONT_SIZE_SMALL)

	theme.set_stylebox("panel", "TabContainer", box(Color(0.07, 0.06, 0.13, 0.75), 16, PANEL_BORDER, 2, 10))
	theme.set_stylebox("tab_selected", "TabContainer", box(ACCENT.darkened(0.25), 12, Color.TRANSPARENT, 0, 16))
	theme.set_stylebox("tab_unselected", "TabContainer", box(BUTTON_PRESSED, 12, Color.TRANSPARENT, 0, 16))
	theme.set_stylebox("tab_hovered", "TabContainer", box(BUTTON_HOVER, 12, Color.TRANSPARENT, 0, 16))
	theme.set_color("font_selected_color", "TabContainer", TEXT)
	theme.set_color("font_unselected_color", "TabContainer", TEXT_DIM)
	theme.set_color("font_hovered_color", "TabContainer", TEXT)
	theme.set_font_size("font_size", "TabContainer", FONT_SIZE_SMALL + 2)

	# Barras de desplazamiento finas y discretas.
	theme.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.2), 6, Color.TRANSPARENT, 0, 4))
	theme.set_stylebox("grabber", "VScrollBar", box(PANEL_BORDER, 6, Color.TRANSPARENT, 0, 4))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(ACCENT, 6, Color.TRANSPARENT, 0, 4))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(ACCENT_LIGHT, 6, Color.TRANSPARENT, 0, 4))
	return theme


## Márgenes de arriba y abajo para no quedar bajo la muesca o la barra del sistema del
## móvil, en las coordenadas de la interfaz de `control`. Nunca menos de los mínimos.
static func safe_margins(control: Control, min_top := 20.0, min_bottom := 24.0) -> Vector2:
	var top := min_top
	var bottom := min_bottom
	var window_size := DisplayServer.window_get_size()
	if window_size.y > 0 and OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var ratio := control.get_viewport_rect().size.y / float(window_size.y)
		top = maxf(top, safe.position.y * ratio + 8.0)
		bottom = maxf(bottom, (window_size.y - safe.end.y) * ratio + 8.0)
	return Vector2(top, bottom)


## Botón que abre una ventana de un panel: apagado, y morado cuando está abierta.
static func style_tab_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", FONT_SIZE_SMALL + 1)
	button.add_theme_stylebox_override("normal", box(BUTTON_PRESSED, 12, Color.TRANSPARENT, 0, 6))
	button.add_theme_stylebox_override("hover", box(BUTTON_HOVER, 12, Color.TRANSPARENT, 0, 6))
	for state in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, box(ACCENT.darkened(0.25), 12, Color.TRANSPARENT, 0, 6))
	button.add_theme_color_override("font_color", TEXT_DIM)
	button.add_theme_color_override("font_hover_pressed_color", TEXT)


## Estilo verde para los botones de compra.
static func style_buy_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", box(BUY, 12))
	button.add_theme_stylebox_override("hover", box(BUY_HOVER, 12))
	button.add_theme_stylebox_override("pressed", box(BUY_PRESSED, 12))
