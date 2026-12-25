class_name TalkPanel
extends PanelContainer
## Ventana de conversación, abajo: quién habla, lo que dice de página en página y, en la última, lo que se puede contestar.
## La usan los personajes y las hogueras.

signal closed

const WIDTH := 980.0
## Por encima de la barra de habilidades.
const BELOW := ActionBar.HEIGHT + 14.0

var _name: Label
var _text: Label
var _choices: HFlowContainer
var _pages: Array = []
var _page := 0
var _answers: Array = []


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	custom_minimum_size = Vector2(WIDTH, 0)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -WIDTH * 0.5
	offset_right = WIDTH * 0.5
	_settle()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", UITheme.FONT_SIZE + 4)
	_name.add_theme_color_override("font_color", UITheme.GLOW)
	box.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 96)
	_text.add_theme_font_size_override("font_size", UITheme.FONT_SIZE)
	box.add_child(_text)
	_choices = HFlowContainer.new()
	_choices.add_theme_constant_override("h_separation", 10)
	_choices.add_theme_constant_override("v_separation", 10)
	box.add_child(_choices)


## `answers`: [texto, qué hace] de cada botón de la última página. Al pulsar uno se cierra y lo hace.
func open(who: String, pages: Array, answers: Array) -> void:
	_name.text = who
	_pages = pages
	_answers = answers
	_page = 0
	visible = true
	_show_page()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_last_page() -> bool:
	return _page >= _pages.size() - 1


## Pasa de página. En la última, contesta lo primero si solo hay una cosa que contestar.
func advance() -> void:
	if not is_last_page():
		_page += 1
		_show_page()
	elif _answers.size() == 1:
		answer(0)


func answer(which: int) -> void:
	var what: Callable = _answers[which][1]
	close()
	if what.is_valid():
		what.call()


func _show_page() -> void:
	_text.text = _pages[_page]
	for button in _choices.get_children():
		_choices.remove_child(button)
		button.queue_free()
	if not is_last_page():
		_button("Seguir  [G]", advance, true)
	else:
		for i in _answers.size():
			_button(_answers[i][0], answer.bind(i), i == 0)
	_settle.call_deferred()


## Se ajusta a lo que hay escrito, creciendo hacia arriba.
func _settle() -> void:
	offset_top = -BELOW
	offset_bottom = -BELOW


func _button(text: String, what: Callable, main: bool) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(210, 58)
	if main:
		UITheme.style_buy_button(button)
	button.pressed.connect(what)
	_choices.add_child(button)
	if main:
		button.grab_focus()
