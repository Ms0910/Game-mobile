class_name AppearanceEditor
extends VBoxContainer
## Editor del aspecto de un CharacterProfile, dividido en ventanas (Cuerpo, Piel, Pelo,
## Ojos, Cara, Marcas): arriba los botones para cambiar de ventana y debajo solo las filas «◀ valor ▶» de
## la que está abierta. Lo usan la pantalla de creación (sobre un borrador) y el Espejo (sobre
## Game.character). Solo edita el perfil y avisa con `changed`; quien lo usa decide qué
## hacer (redibujar el modelo, guardar…).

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
const ROW_GAP := 8
const TAB_HEIGHT := 60.0
const VALUE_WIDTH := 170.0
const ARROW_SIZE := Vector2(72, 64)

## Perfil que se edita. Al cambiarlo se actualizan las filas.
var profile: CharacterProfile:
	set(value):
		profile = value
		refresh()

## Por rasgo: [etiqueta del valor, muestra de color o null, fila entera].
var _rows := {}
var _focusable := false
## Botones de las ventanas y contenido de cada una, por id.
var _tabs := {}
var _pages := {}
var _open := ""
var _tab_bar: HBoxContainer
var _page_area: VBoxContainer
var _tab_group := ButtonGroup.new()


## focusable: si las flechas pueden tener el foco (para manejarlas con teclado o mando).
## En el mundo no, porque Espacio (saltar) volvería a pulsarlas.
func _init(focusable := false) -> void:
	_focusable = focusable
	add_theme_constant_override("separation", 14)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 6)
	add_child(_tab_bar)
	_page_area = VBoxContainer.new()
	add_child(_page_area)
	var most_rows := 0
	for window in WINDOWS:
		# Una ventana sin nada que elegir (las marcas, con el modelo anterior) no se enseña.
		if window[2].all(func(row_def): return CharacterProfile.options(row_def[0]).size() < 2):
			continue
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", ROW_GAP)
		for row_def in window[2]:
			_add_row(page, row_def[0], row_def[1])
		add_window(window[0], window[1], page)
		most_rows = maxi(most_rows, window[2].size())
	# Todas las ventanas miden como la más alta, para que el panel no salte al cambiar.
	_page_area.custom_minimum_size.y = most_rows * ARROW_SIZE.y + (most_rows - 1) * ROW_GAP
	open_window(WINDOWS[0][0])


## Añade una ventana con su botón, en la posición `index` (al final si es -1). La pantalla
## de creación la usa para el nombre, que no es parte del aspecto.
func add_window(id: String, title: String, page: Control, index := -1) -> void:
	var tab := Button.new()
	tab.text = title
	tab.toggle_mode = true
	tab.button_group = _tab_group
	tab.focus_mode = Control.FOCUS_ALL if _focusable else Control.FOCUS_NONE
	tab.custom_minimum_size = Vector2(0, TAB_HEIGHT)
	# Se reparten el ancho según su texto, para que quepan todos los nombres.
	tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.size_flags_stretch_ratio = title.length() + 2.0
	tab.clip_text = true
	UITheme.style_tab_button(tab)
	tab.pressed.connect(func(): open_window(id))
	_tab_bar.add_child(tab)
	_tab_bar.move_child(tab, index)
	page.visible = false
	_page_area.add_child(page)
	_tabs[id] = tab
	_pages[id] = page


## Enseña una ventana y esconde las demás.
func open_window(id: String) -> void:
	if not _pages.has(id) or id == _open:
		return
	_open = id
	for other in _pages:
		(_pages[other] as Control).visible = other == id
		# Sin señal, el ButtonGroup no apaga los demás: se hace aquí.
		(_tabs[other] as Button).set_pressed_no_signal(other == id)
	window_opened.emit(id)


func current_window() -> String:
	return _open


## Ids de las ventanas, en el orden de sus botones.
func window_ids() -> Array:
	var ids := _tabs.keys()
	ids.sort_custom(func(a, b): return _tabs[a].get_index() < _tabs[b].get_index())
	return ids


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
	# Cambiar la complexión cambia también el peinado y la barba.
	if key == "cuerpo":
		refresh()
	else:
		_refresh_row(key)
	changed.emit(key)


func _add_row(page: Control, key: String, title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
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
	_rows[key] = [value, swatch, row]


func _refresh_row(key: String) -> void:
	var parts: Array = _rows[key]
	(parts[0] as Label).text = profile.label(key)
	# Un rasgo sin nada que elegir (la barba con la complexión femenina) no se enseña.
	(parts[2] as Control).visible = profile.choices(key).size() > 1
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
