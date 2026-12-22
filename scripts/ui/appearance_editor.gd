class_name AppearanceEditor
extends VBoxContainer
## Filas «◀ valor ▶» para cada rasgo del aspecto de un CharacterProfile, agrupadas por
## secciones. Lo usan la pantalla de creación (sobre un borrador) y el Espejo (sobre
## Game.character). Solo edita el perfil y avisa con `changed`; quien lo usa decide qué
## hacer (redibujar el modelo, guardar…).

signal changed(key: String)

## Secciones y filas: [título, [[rasgo, nombre de la fila], …]].
const SECTIONS := [
	["Cuerpo", [["cuerpo", "Complexión"], ["color_piel", "Color de piel"]]],
	["Pelo", [["pelo", "Peinado"], ["color_pelo", "Color"], ["cejas", "Cejas"], ["barba", "Barba"]]],
	["Cara", [["ojos", "Ojos"], ["color_ojos", "Color de ojos"], ["nariz", "Nariz"], ["boca", "Boca"],
		["orejas", "Orejas"]]],
]
const VALUE_WIDTH := 170.0
const ARROW_SIZE := Vector2(72, 64)

## Perfil que se edita. Al cambiarlo se actualizan las filas.
var profile: CharacterProfile:
	set(value):
		profile = value
		refresh()

## Por rasgo: [etiqueta del valor, muestra de color o null].
var _rows := {}
var _focusable := false


## focusable: si las flechas pueden tener el foco (para manejarlas con teclado o mando).
## En el mundo no, porque Espacio (saltar) volvería a pulsarlas.
func _init(focusable := false) -> void:
	_focusable = focusable
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for section in SECTIONS:
		var header := _label(section[0], UITheme.FONT_SIZE_SMALL, UITheme.ACCENT_LIGHT)
		add_child(header)
		for row_def in section[1]:
			_add_row(row_def[0], row_def[1])


## Vuelve a leer todos los valores del perfil (por si cambió desde fuera).
func refresh() -> void:
	if profile == null:
		return
	for key in _rows:
		_refresh_row(key)


## Pasa al valor siguiente o anterior de un rasgo, como al pulsar ◀ o ▶.
func step(key: String, direction: int) -> void:
	if profile == null:
		return
	profile.cycle(key, direction)
	# Cambiar la complexión puede cambiar también el peinado.
	if key == "cuerpo":
		refresh()
	else:
		_refresh_row(key)
	changed.emit(key)


func _add_row(key: String, title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var name_label := _label(title, UITheme.FONT_SIZE, UITheme.TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	row.add_child(name_label)
	row.add_child(_arrow("◀", func(): step(key, -1)))
	var swatch: ColorRect = null
	if key in CharacterProfile.COLOR_KEYS:
		swatch = ColorRect.new()
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(swatch)
	var value := _label("", UITheme.FONT_SIZE, UITheme.GLOW)
	value.custom_minimum_size = Vector2(VALUE_WIDTH, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	row.add_child(_arrow("▶", func(): step(key, 1)))
	_rows[key] = [value, swatch]


func _refresh_row(key: String) -> void:
	var parts: Array = _rows[key]
	(parts[0] as Label).text = profile.label(key)
	if parts[1] != null:
		(parts[1] as ColorRect).color = profile.color(key)


func _arrow(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL if _focusable else Control.FOCUS_NONE
	button.custom_minimum_size = ARROW_SIZE
	button.pressed.connect(on_press)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
