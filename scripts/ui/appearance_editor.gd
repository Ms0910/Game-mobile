class_name AppearanceEditor
extends VBoxContainer
## Editor del aspecto de un CharacterProfile, dividido en ventanas (Cuerpo, Piel, Pelo, Ojos, Cara, Marcas): arriba los botones para
## cambiar de ventana y debajo solo los rasgos de la que está abierta. Los estilos se pasan con «◀ valor ▶»; los colores se eligen de una
## fila de muestras. Lo usan la pantalla de creación (sobre un borrador) y el Espejo (sobre Game.character). Solo edita el perfil y avisa
## con `changed`; quien lo usa decide qué hacer (redibujar el modelo, guardar…).

signal changed(key: String)
## Se abre otra ventana (con su botón o con open_window).
signal window_opened(id: String)

## Ventanas y sus filas: [id, título, [[rasgo, nombre de la fila], …]].
const WINDOWS := [
	["cuerpo", "Cuerpo", [["cuerpo", "Complexión"], ["constitucion", "Constitución"]]],
	["piel", "Piel", [["color_piel", "Color"], ["pecas", "Pecas"]]],
	["pelo", "Pelo", [["pelo", "Peinado"], ["color_pelo", "Color"], ["barba", "Barba"]]],
	["ojos", "Ojos", [["ojos", "Forma"], ["color_ojos", "Color"], ["cejas", "Cejas"]]],
	["cara", "Cara", [["nariz", "Nariz"], ["boca", "Boca"], ["orejas", "Orejas"]]],
	["marcas", "Marcas", [["marca", "Micelio"], ["color_marca", "Color"], ["cicatriz", "Cicatriz"]]],
]
const ROW_GAP := 10
const ROW_HEIGHT := 92.0
const TAB_HEIGHT := 46.0
const ARROW_SIZE := Vector2(64, 52)
const SWATCH := 44.0

## Perfil que se edita. Al cambiarlo se actualizan las filas.
var profile: CharacterProfile:
	set(value):
		profile = value
		refresh()

## Por rasgo: {row, value, count (null en los colores), swatches (color → Swatch)}.
var _rows := {}
var _focusable := false
## Botones de las ventanas y contenido de cada una, por id.
var _tabs := {}
var _pages := {}
var _open := ""


## focusable: si los botones pueden tener el foco (para manejarlos con teclado o mando).
## En el mundo no, porque Espacio (saltar) volvería a pulsarlos.
func _init(focusable := false) -> void:
	_focusable = focusable
	add_theme_constant_override("separation", 16)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	add_child(tab_bar)
	var page_area := VBoxContainer.new()
	add_child(page_area)
	var group := ButtonGroup.new()
	var most_rows := 0
	for window: Array in WINDOWS:
		# Una ventana sin nada que elegir (las marcas, con el modelo anterior) no se enseña.
		if window[2].all(func(row_def): return CharacterProfile.options(row_def[0]).size() < 2):
			continue
		var id: String = window[0]
		var tab := tab_button(window[1], TAB_HEIGHT)
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_ALL if _focusable else Control.FOCUS_NONE
		# Se reparten el ancho según su texto, para que quepan todos los nombres.
		tab.size_flags_stretch_ratio = tab.text.length() + 2.0
		tab.pressed.connect(func(): open_window(id))
		tab_bar.add_child(tab)
		_tabs[id] = tab
		var page := VBoxContainer.new()
		page.visible = false
		page.add_theme_constant_override("separation", ROW_GAP)
		page_area.add_child(page)
		_pages[id] = page
		for row_def: Array in window[2]:
			_add_row(page, row_def[0], row_def[1])
		most_rows = maxi(most_rows, window[2].size())
	# Todas las ventanas miden como la más alta, para que el panel no salte al cambiar.
	page_area.custom_minimum_size.y = most_rows * ROW_HEIGHT + (most_rows - 1) * ROW_GAP
	open_window(WINDOWS[0][0])


## Botón que abre una ventana: apagado, y con el canto dorado cuando está abierta.
static func tab_button(text: String, tall: float, font_size := 19) -> Button:
	var tab := Button.new()
	tab.text = text
	tab.toggle_mode = true
	tab.custom_minimum_size = Vector2(0, tall)
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.clip_text = true
	tab.add_theme_font_size_override("font_size", font_size)
	tab.add_theme_stylebox_override("normal", IronTheme.bevel(Color("1b1411"), IronTheme.BRONZE.darkened(0.45), 6))
	tab.add_theme_stylebox_override("hover", IronTheme.bevel(Color("2e2018"), IronTheme.BRONZE, 6))
	for state: String in ["pressed", "hover_pressed"]:
		tab.add_theme_stylebox_override(state, IronTheme.bevel(Color("5a3820"), IronTheme.GOLD.darkened(0.15), 6))
	tab.add_theme_color_override("font_color", IronTheme.DIM)
	tab.add_theme_color_override("font_hover_pressed_color", IronTheme.GOLD)
	return tab


## Enseña una ventana y esconde las demás.
func open_window(id: String) -> void:
	if not _pages.has(id) or id == _open:
		return
	_open = id
	for other: String in _pages:
		(_pages[other] as Control).visible = other == id
		# Sin señal, el ButtonGroup no apaga los demás: se hace aquí.
		(_tabs[other] as Button).set_pressed_no_signal(other == id)
	window_opened.emit(id)


func current_window() -> String:
	return _open


## Ids de las ventanas, en el orden de sus botones.
func window_ids() -> Array:
	return _tabs.keys()


## Vuelve a leer todos los valores del perfil (por si cambió desde fuera).
func refresh() -> void:
	if profile == null:
		return
	for key: String in _rows:
		_refresh_row(key)


## Pasa al valor siguiente o anterior de un rasgo, como al pulsar ◀ o ▶.
func step(key: String, direction: int) -> void:
	if profile == null:
		return
	profile.cycle(key, direction)
	_after(key)


## Pone un valor concreto, como al pulsar una muestra de color.
func pick(key: String, value: String) -> void:
	if profile != null and profile.set_trait(key, value):
		_after(key)


func _after(key: String) -> void:
	# Cambiar la complexión cambia también el peinado y la barba.
	if key == "cuerpo":
		refresh()
	else:
		_refresh_row(key)
	changed.emit(key)


## Una fila: el nombre del rasgo y su valor encima; debajo, con qué se cambia.
func _add_row(page: Control, key: String, title: String) -> void:
	var row := VBoxContainer.new()
	row.custom_minimum_size.y = ROW_HEIGHT
	row.add_theme_constant_override("separation", 5)
	page.add_child(row)
	var head := HBoxContainer.new()
	row.add_child(head)
	var name_label := IronTheme.label(title, 19, IronTheme.DIM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	var value := IronTheme.label("", 23, IronTheme.GOLD, true)
	var parts := {"row": row, "value": value, "count": null, "swatches": {}}
	_rows[key] = parts
	if key in CharacterProfile.COLOR_KEYS:
		value.add_theme_font_size_override("font_size", 19)
		head.add_child(value)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 7)
		row.add_child(line)
		for color: String in CharacterProfile.options(key):
			var swatch := Swatch.new(Color.html(color))
			swatch.focus_mode = Control.FOCUS_ALL if _focusable else Control.FOCUS_NONE
			swatch.pressed.connect(func(): pick(key, color))
			line.add_child(swatch)
			parts["swatches"][color] = swatch
		return
	var count := IronTheme.label("", 16, IronTheme.DIM)
	head.add_child(count)
	parts["count"] = count
	var field := HBoxContainer.new()
	field.add_theme_constant_override("separation", 8)
	row.add_child(field)
	field.add_child(_arrow("◀", func(): step(key, -1)))
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.size_flags_vertical = Control.SIZE_FILL
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.clip_text = true
	value.add_theme_stylebox_override("normal", IronTheme.bevel(Color("120e0c"), IronTheme.BRONZE.darkened(0.5), 6))
	field.add_child(value)
	field.add_child(_arrow("▶", func(): step(key, 1)))


func _refresh_row(key: String) -> void:
	var parts: Dictionary = _rows[key]
	var choices := profile.choices(key)
	(parts["value"] as Label).text = profile.label(key)
	# Un rasgo sin nada que elegir (la barba con la complexión femenina) no se enseña.
	(parts["row"] as Control).visible = choices.size() > 1
	if parts["count"] != null:
		(parts["count"] as Label).text = "%d de %d" % [choices.find(profile.appearance[key]) + 1, choices.size()]
	for color: String in parts["swatches"]:
		(parts["swatches"][color] as Swatch).set_chosen(color == profile.appearance[key])


func _arrow(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL if _focusable else Control.FOCUS_NONE
	button.custom_minimum_size = ARROW_SIZE
	button.pressed.connect(on_press)
	return button


## Una muestra de color; la elegida, con un aro dorado.
class Swatch extends Button:
	var _color: Color
	var _chosen := false

	func _init(color: Color) -> void:
		_color = color
		custom_minimum_size = Vector2.ONE * SWATCH
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for change: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			change.connect(queue_redraw)

	func set_chosen(on: bool) -> void:
		_chosen = on
		queue_redraw()

	func _draw() -> void:
		var mid := size * 0.5
		var near := is_hovered() or has_focus()
		if _chosen or near:
			draw_circle(mid, SWATCH * 0.49, IronTheme.GOLD if _chosen else IronTheme.BRONZE, true, -1.0, true)
		draw_circle(mid, SWATCH * 0.42, IronTheme.DARK, true, -1.0, true)
		draw_circle(mid, SWATCH * (0.36 if _chosen or near else 0.38), _color, true, -1.0, true)
