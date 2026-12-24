class_name OptionsPanel
extends PanelContainer
## La pantalla de opciones, que se abre desde el menú: volúmenes, calidad, cámara y pantalla completa. Cada cambio se nota
## al momento (Settings); al cerrarla las guarda el Hud.

signal closed

const VOLUMES := {"general": "Volumen general", "musica": "Música", "efectos": "Efectos", "voces": "Voces", "ambiente": "Ambiente"}
const LABEL_WIDTH := 250.0

var _sliders := {}
var _values := {}
var _quality: Array[Button] = []
var _full: CheckButton
var _back: Button


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(680, 0)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := Label.new()
	title.text = "Opciones"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_BIG)
	title.add_theme_color_override("font_color", UITheme.ACCENT_LIGHT)
	box.add_child(title)
	_section(box, "Sonido")
	for id: String in VOLUMES:
		_slider(box, id, VOLUMES[id], Vector2(0.0, 1.0))
	_section(box, "Imagen")
	var row := _row(box, "Calidad")
	var group := ButtonGroup.new()
	for i in Settings.QUALITY.size():
		var button := Button.new()
		button.text = Settings.QUALITY[i]["name"]
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 46)
		UITheme.style_tab_button(button)
		button.pressed.connect(func(): Settings.change("calidad", i))
		row.add_child(button)
		_quality.append(button)
	_full = CheckButton.new()
	_full.toggled.connect(func(on: bool): Settings.change("completa", on))
	_row(box, "Pantalla completa").add_child(_full)
	_section(box, "Cámara")
	_slider(box, "camara", "Velocidad de giro", Settings.CAMERA)
	_back = Button.new()
	_back.text = "Volver"
	_back.custom_minimum_size = Vector2(0, 64)
	UITheme.style_buy_button(_back)
	_back.pressed.connect(close)
	box.add_child(_back)


func open() -> void:
	refresh()
	visible = true
	_back.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


## Pone cada control como está su opción.
func refresh() -> void:
	for id: String in _sliders:
		(_sliders[id] as HSlider).set_value_no_signal(Settings.value(id))
		_show_value(id)
	for i in _quality.size():
		_quality[i].set_pressed_no_signal(i == Settings.value("calidad"))
	_full.set_pressed_no_signal(Settings.value("completa"))


func _section(box: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL)
	label.add_theme_color_override("font_color", UITheme.GLOW)
	box.add_child(label)


func _row(box: Control, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0)
	label.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL + 2)
	row.add_child(label)
	return row


func _slider(box: Control, id: String, text: String, reach: Vector2) -> void:
	var row := _row(box, text)
	var slider := HSlider.new()
	slider.min_value = reach.x
	slider.max_value = reach.y
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 28)
	row.add_child(slider)
	var number := Label.new()
	number.custom_minimum_size = Vector2(70, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL)
	row.add_child(number)
	_sliders[id] = slider
	_values[id] = number
	slider.value_changed.connect(func(to: float):
		Settings.change(id, to)
		_show_value(id))


func _show_value(id: String) -> void:
	(_values[id] as Label).text = "%d %%" % roundi(float(Settings.value(id)) * 100.0)
