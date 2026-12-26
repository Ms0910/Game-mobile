class_name ClassPage
extends VBoxContainer
## La elección de clase de la pantalla de creación: una tarjeta por clase y, debajo, qué tal se le da cada cosa a la elegida, con qué
## empieza y los poderes que irá aprendiendo; al pasar por uno se lee lo que hace. Todo sale de GameData.CLASSES y SPELLS.
##
## Solo avisa con `chosen`: quien la usa decide qué hacer.

signal chosen(who: String)

## De cuánto es cada escala («rates»).
const MOST := 5
const LABEL_WIDTH := 78.0

var _current := ""
var _cards := {}
var _role: Label
var _text: Label
var _rates := {}
var _growth: Label
var _weapon_icon: TextureRect
var _weapon: Label
var _powers: HBoxContainer
var _power_name: Label
var _power_facts: Label
var _power_text: Label
var _power := ""


func _init() -> void:
	add_theme_constant_override("separation", 11)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for who: String in GameData.CLASSES:
		var card := Card.new(who)
		card.pressed.connect(func(): chosen.emit(who))
		row.add_child(card)
		_cards[who] = card
	_role = IronTheme.label("", 21, IronTheme.GOLD, true)
	_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_role)
	_text = _paragraph(18, 2)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_text)
	add_child(IronTheme.rule())
	_build_rates()
	add_child(IronTheme.rule())
	_build_powers()


func current() -> String:
	return _current


func power() -> String:
	return _power


## Enseña esa clase, sin avisar.
func show_class(who: String) -> void:
	if who == _current:
		return
	_current = who
	var data: Dictionary = GameData.CLASSES[who]
	for one: String in _cards:
		(_cards[one] as Card).set_pressed_no_signal(one == who)
	_role.text = data["role"]
	_role.add_theme_color_override("font_color", (data["color"] as Color).lerp(Color.WHITE, 0.2))
	_text.text = data["text"]
	var stats: Dictionary = data["stats"]
	var values := {"Vida": str(stats["vida"]), "Daño": str(stats["ataque"]), "Defensa": str(stats["defensa"]), "Energía": "%d" % data["energy"]["base"],
		"Alcance": "de cerca" if data["rates"]["Alcance"] == 1 else "de lejos"}
	for rate: String in _rates:
		(_rates[rate][0] as Pips).put(data["rates"][rate], data["color"])
		(_rates[rate][1] as Label).text = values[rate]
	var extra := "Crítico %d %%" % stats["critico"]
	if stats["velocidad"] > 0:
		extra += "  ·  Velocidad +%d %%" % stats["velocidad"]
	_growth.text = "%s\nCada nivel: +%d de vida, +%d de ataque\ny +%s de energía" \
		% [extra, data["growth"]["vida"], data["growth"]["ataque"], SpellBook.number(data["energy"]["level"])]
	var arm: String = data["gear"]["equipped"][0]
	_weapon_icon.texture = ItemSlot.icon_of(arm)
	_weapon.text = "Solo usa %s" % data["wields"]
	for old in _powers.get_children():
		_powers.remove_child(old)
		old.queue_free()
	var own := GameData.powers_of(who)
	for id: String in own:
		var one := PowerIcon.new(id)
		one.focus_entered.connect(show_power.bind(id))
		one.mouse_entered.connect(show_power.bind(id))
		_powers.add_child(one)
	_power = ""
	show_power(own[0])


## Escribe lo que hace ese poder.
func show_power(id: String) -> void:
	if id == _power:
		return
	_power = id
	var data := GameData.skill(id)
	_power_name.text = data["name"]
	_power_facts.text = "%s  ·  %d de energía" % ["desde el principio" if data["level"] == 1 else "nivel %d" % data["level"], data["cost"]]
	_power_text.text = data["text"]
	for one: PowerIcon in _powers.get_children():
		one.set_lit(one.id == id)


func _build_rates() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	add_child(row)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3)
	row.add_child(grid)
	for rate: String in GameData.CLASSES[GameData.DEFAULT_CLASS]["rates"]:
		var title := IronTheme.label(rate, 18, IronTheme.DIM)
		title.custom_minimum_size.x = LABEL_WIDTH
		grid.add_child(title)
		var pips := Pips.new()
		grid.add_child(pips)
		var value := IronTheme.label("", 18, IronTheme.TEXT, true)
		value.custom_minimum_size.x = 76.0
		grid.add_child(value)
		_rates[rate] = [pips, value]
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	var arm := HBoxContainer.new()
	arm.add_theme_constant_override("separation", 10)
	side.add_child(arm)
	_weapon_icon = _picture(50.0)
	arm.add_child(_weapon_icon)
	_weapon = _paragraph(18, 0)
	_weapon.add_theme_color_override("font_color", IronTheme.GOLD)
	_weapon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arm.add_child(_weapon)
	_growth = _paragraph(16, 0)
	_growth.add_theme_color_override("font_color", IronTheme.DIM)
	side.add_child(_growth)


func _build_powers() -> void:
	var title := IronTheme.label("Sus poderes", 18, IronTheme.DIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	_powers = HBoxContainer.new()
	_powers.alignment = BoxContainer.ALIGNMENT_CENTER
	_powers.add_theme_constant_override("separation", 6)
	add_child(_powers)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	add_child(line)
	_power_name = IronTheme.label("", 20, IronTheme.GOLD, true)
	line.add_child(_power_name)
	_power_facts = IronTheme.label("", 16, IronTheme.DIM)
	_power_facts.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(_power_facts)
	_power_text = _paragraph(17, 3)
	add_child(_power_text)


## Texto de varias líneas; con `lines`, ocupa siempre ese alto, para que lo de debajo no baile al cambiarlo.
static func _paragraph(font_size: int, lines: int) -> Label:
	var one := IronTheme.label("", font_size)
	one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if lines > 0:
		one.custom_minimum_size.y = lines * ceilf(IronTheme.font().get_height(font_size)) + (lines - 1) * one.get_theme_constant("line_spacing")
	return one


static func _picture(side: float) -> TextureRect:
	var one := TextureRect.new()
	one.custom_minimum_size = Vector2.ONE * side
	one.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	one.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	one.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return one


# --- Piezas -------------------------------------------------------------------------------

## La tarjeta de una clase: su emblema y su nombre. La elegida, encendida de su color.
class Card extends Button:
	const TALL := 122.0
	const EMBLEM := 78.0
	var _data: Dictionary
	var _box := IronTheme.bevel(Color("17120f"), IronTheme.BRONZE.darkened(0.35), 0)

	func _init(who: String) -> void:
		_data = GameData.CLASSES[who]
		toggle_mode = true
		custom_minimum_size = Vector2(0, TALL)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for change: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			change.connect(queue_redraw)
		# Una elegida no se apaga al pulsarla otra vez.
		toggled.connect(func(on: bool):
			if not on:
				set_pressed_no_signal(true))

	func _draw() -> void:
		var tint: Color = _data["color"]
		var lit := button_pressed
		var near := lit or is_hovered() or has_focus()
		_box.bg_color = Color("17120f").lerp(tint, 0.20 if lit else 0.07 if near else 0.0)
		_box.border_color = tint if lit else IronTheme.BRONZE if near else IronTheme.BRONZE.darkened(0.4)
		_box.set_border_width_all(3 if lit else 2)
		draw_style_box(_box, Rect2(Vector2.ZERO, size))
		var light := Color.WHITE if near else Color(0.62, 0.60, 0.58)
		draw_texture_rect(ActionBar.art(_data["emblem"]), Rect2(Vector2((size.x - EMBLEM) * 0.5, 6.0), Vector2.ONE * EMBLEM), false, light)
		draw_string(IronTheme.font(true), Vector2(0, size.y - 12.0), _data["name"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 23,
			IronTheme.GOLD if lit else IronTheme.TEXT if near else IronTheme.DIM)


## Rombos encendidos y apagados.
class Pips extends Control:
	const STEP := 21.0
	const SIDE := 8.0
	var _on := 0
	var _tint := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(STEP * MOST, STEP)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func put(on: int, tint: Color) -> void:
		_on = on
		_tint = tint
		queue_redraw()

	func _draw() -> void:
		for i in MOST:
			var mid := Vector2((i + 0.5) * STEP, size.y * 0.5)
			for part: Array in [[SIDE, IronTheme.BRONZE.darkened(0.2)], [SIDE - 2.0, _tint if i < _on else Color("1a1512")]]:
				var r: float = part[0]
				draw_colored_polygon([mid + Vector2(-r, 0), mid + Vector2(0, -r), mid + Vector2(r, 0), mid + Vector2(0, r)], part[1])


## Un poder: su dibujo en el marco de la barra y, debajo, el nivel al que se aprende.
class PowerIcon extends Control:
	const SIDE := 60.0
	const FOOT := 18.0
	var id := ""
	var _lit := false

	func _init(skill: String) -> void:
		id = skill
		custom_minimum_size = Vector2(SIDE, SIDE + FOOT)
		focus_mode = Control.FOCUS_ALL
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func set_lit(on: bool) -> void:
		_lit = on
		queue_redraw()

	func _draw() -> void:
		var frame := Rect2(0, 0, SIDE, SIDE)
		var inside := frame.grow(-SIDE * (1.0 - SkillSlot.HOLE) * 0.5)
		draw_rect(inside.grow(1.0), Color("1d1510"))
		draw_texture_rect(SkillSlot.icon_of(id), inside, false, Color(1.25, 1.22, 1.15) if _lit else Color(0.85, 0.83, 0.80))
		draw_texture_rect(ActionBar.art("casilla"), frame, false, Color.WHITE if _lit else Color(0.75, 0.72, 0.70))
		draw_string(IronTheme.font(_lit), Vector2(-6.0, SIDE + FOOT - 3.0), "Niv. %d" % GameData.skill(id)["level"], HORIZONTAL_ALIGNMENT_CENTER, SIDE + 12.0, 15,
			IronTheme.GOLD if _lit else IronTheme.DIM)
