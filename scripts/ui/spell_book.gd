class_name SpellBook
extends Control
## Libro de poderes, con la tecla H: a la izquierda, los de la clase del jugador (los que aún no se saben, apagados y con su nivel) y sus movimientos;
## a la derecha, lo que hace el elegido. Con él se decide lo que va en cada casilla de la barra de abajo, que sigue a la vista: se
## arrastra, o se elige y se pulsa su número o su casilla.
##
## Solo cambia Game (set_skill, reset_skill_bar), que avisa con skills_changed. Se guarda al cerrarlo.

signal closed

## Lo que mide el libro, y a qué altura empieza (la interfaz mide como poco 1600×900): cabe entre la vida y la barra.
const SIZE := Vector2(1180, 652)
const TOP := 96.0
const SHADE := Color(0.02, 0.02, 0.03, 0.45)
## Lo que se separa el texto del borde de fuera, del lomo y de arriba.
const PAGE := {"out": 48, "in": 42, "top": 34, "bottom": 34}
## Las tintas.
const INK := Color("35210f")
const FADED := Color("7a5f3e")
const RED := Color("8c2a16")
const HOWS := {"mira": "Sale hacia donde apuntas, al pulsar.", "suelo": "Mantén la tecla para poner el círculo; sale al soltarla.",
	"propio": "Sale al pulsar, desde donde estás."}

var _book: Control
var _entries: Array[Entry] = []
## De qué clase son los de la lista, y dónde van.
var _class := ""
var _title: Label
var _grid: GridContainer
var _moves: HBoxContainer
var _count: Label
var _selected := ""
## Lo que cambia de la página derecha.
var _icon: TextureRect
var _name: Label
var _school: Label
var _facts: GridContainer
var _text: Label
var _how: Label
var _lore: Label
var _remove: Button
var _place: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = IronTheme.build()
	visible = false
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_book = ColorRect.new()
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/libro.gdshader")
	look.set_shader_parameter("size", SIZE)
	_book.material = look
	_book.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_book.offset_left = -SIZE.x * 0.5
	_book.offset_right = SIZE.x * 0.5
	_book.offset_top = TOP
	_book.offset_bottom = TOP + SIZE.y
	add_child(_book)
	_build_list(_page(0.0))
	_build_detail(_page(1.0))
	var close_button := Button.new()
	close_button.text = "✕"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.tooltip_text = "Cerrar (H)"
	close_button.position = Vector2(SIZE.x - 58.0, 24.0)
	close_button.size = Vector2(34, 34)
	close_button.add_theme_font_size_override("font_size", 16)
	for state: Array in IronTheme.BUTTON:
		close_button.add_theme_stylebox_override(state[0], IronTheme.button_box(state, 4))
	close_button.pressed.connect(close)
	_book.add_child(close_button)
	Game.skills_changed.connect(_refresh_if_open)
	Game.experience_changed.connect(_refresh_if_open)
	Game.equipment_changed.connect(_refresh_if_open)


# --- API (la usan la interfaz y las pruebas) ----------------------------------------------

func open() -> void:
	if visible:
		return
	visible = true
	SkillSlot.editing = true
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	SkillSlot.editing = false
	Game.save_game()
	closed.emit()


## El libro no puede quedarse abierto si se quita la interfaz (al volver al menú).
func _exit_tree() -> void:
	SkillSlot.editing = false


## Abre la página de esa habilidad.
func choose(id: String) -> void:
	_selected = id
	_refresh()


func selected() -> String:
	return _selected


## Clic en una casilla de la barra: pone ahí la elegida o, si ya hay algo, enseña su página.
func pick_slot(place: int) -> void:
	if not visible:
		return
	var there := Game.skill_bar[place]
	if there == "" and _known(_selected):
		Game.set_skill(place, _selected)
	elif there != "":
		choose(there)


# --- Construcción ----------------------------------------------------------------------------

func _page(side: float) -> VBoxContainer:
	var room := MarginContainer.new()
	room.position = Vector2(SIZE.x * 0.5 * side, 0)
	room.size = Vector2(SIZE.x * 0.5, SIZE.y)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_theme_constant_override("margin_left", PAGE["out"] if side == 0.0 else PAGE["in"])
	room.add_theme_constant_override("margin_right", PAGE["in"] if side == 0.0 else PAGE["out"])
	room.add_theme_constant_override("margin_top", PAGE["top"])
	room.add_theme_constant_override("margin_bottom", PAGE["bottom"])
	_book.add_child(room)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	room.add_child(box)
	return box


func _build_list(page: VBoxContainer) -> void:
	_title = _ink("", 29, INK, true)
	page.add_child(_title)
	_count = _ink("", 15, FADED)
	page.add_child(_count)
	page.add_child(_line())
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 6)
	page.add_child(_grid)
	page.add_child(_gap())
	page.add_child(_ink("Movimientos", 19, INK, true))
	page.add_child(_line())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	_moves = HBoxContainer.new()
	_moves.add_theme_constant_override("separation", 10)
	row.add_child(_moves)
	var rest := Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rest)
	var again := _button("Restaurar barra")
	again.pressed.connect(Game.reset_skill_bar)
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(again)


## Pone los de la clase del jugador, si no estaban ya.
func _list_own() -> void:
	if _class == Game.hero_class:
		return
	_class = Game.hero_class
	for entry in _entries:
		entry.get_parent().remove_child(entry)
		entry.queue_free()
	_entries.clear()
	for id in Game.spells():
		_enter(_grid, Entry.new(id, true))
	for id: String in Game.class_data()["moves"]:
		_enter(_moves, Entry.new(id, false))
	_title.text = Game.class_data()["book"]
	_selected = Game.spells()[0]


func _enter(to: Container, entry: Entry) -> void:
	entry.pressed.connect(choose.bind(entry.id))
	_entries.append(entry)
	to.add_child(entry)


func _build_detail(page: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	page.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2.ONE * 100.0
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# El mismo fondo oscuro que en la barra: sobre el pergamino, los claros no se verían.
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", IronTheme.bevel(Color("1d1510"), IronTheme.BRONZE, 8))
	frame.add_child(_icon)
	head.add_child(frame)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	_name = _ink("", 28, INK, true)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(_name)
	_school = _ink("", 17, FADED)
	names.add_child(_school)
	page.add_child(_line())
	_facts = GridContainer.new()
	_facts.columns = 4
	_facts.add_theme_constant_override("h_separation", 14)
	_facts.add_theme_constant_override("v_separation", 3)
	page.add_child(_facts)
	page.add_child(_line())
	_text = _ink("", 19)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_text)
	_how = _ink("", 16, FADED)
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_how)
	page.add_child(_gap())
	_lore = _ink("", 17, RED)
	_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_lore)
	page.add_child(_gap())
	page.add_child(_line())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	page.add_child(foot)
	_place = _ink("", 16)
	_place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_place)
	_remove = _button("Quitar de la barra")
	_remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_remove.pressed.connect(func():
		var at := Game.skill_bar.find(_selected)
		if at >= 0:
			Game.set_skill(at, ""))
	foot.add_child(_remove)


static func _ink(text: String, font_size := 18, color := INK, bold := false) -> Label:
	var one := IronTheme.label(text, font_size, color, bold)
	one.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	return one


static func _line() -> Control:
	var one := Control.new()
	one.custom_minimum_size = Vector2(0, 7)
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	one.draw.connect(func():
		var mid := one.size * 0.5
		var none := Color(FADED, 0.0)
		one.draw_polyline_colors([Vector2(0, mid.y), mid, Vector2(one.size.x, mid.y)], [none, FADED, none], 1.5, true))
	return one


static func _gap() -> Control:
	var one := Control.new()
	one.size_flags_vertical = Control.SIZE_EXPAND_FILL
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return one


static func _button(text: String) -> Button:
	var one := Button.new()
	one.text = text
	one.focus_mode = Control.FOCUS_NONE
	one.add_theme_font_size_override("font_size", 15)
	for state: Array in IronTheme.BUTTON:
		one.add_theme_stylebox_override(state[0], IronTheme.button_box(state, 8))
	return one


# --- Actualización ------------------------------------------------------------------------------

static func _known(id: String) -> bool:
	return Game.can_use(id)


func _refresh_if_open() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	_list_own()
	var known := Game.spells().filter(Game.knows_spell).size()
	_count.text = "%s de nivel %d  ·  sabes %d de %d poderes  ·  %d de energía" % [Game.class_data()["name"], Game.level, known, Game.spells().size(), roundi(Game.max_energy())]
	for entry in _entries:
		entry.set_look(_known(entry.id), entry.id == _selected, Game.skill_bar.find(entry.id))
	var data := GameData.skill(_selected)
	var knows := _known(_selected)
	_icon.texture = SkillSlot.icon_of(_selected)
	_icon.self_modulate = Color.WHITE if knows else Color(0.45, 0.45, 0.45)
	_name.text = data["name"]
	_text.text = data["text"]
	for fact in _facts.get_children():
		_facts.remove_child(fact)
		fact.queue_free()
	if GameData.SPELLS.has(_selected):
		_school.text = "%s  ·  %s" % [data["school"], "nivel %d" % data["level"] if knows else "lo aprenderás en el nivel %d" % data["level"]]
		_school.add_theme_color_override("font_color", FADED if knows else RED)
		for fact in facts(_selected):
			_facts.add_child(_ink(fact[0], 16, FADED))
			var value := _ink(fact[1], 17, INK, true)
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_facts.add_child(value)
		_how.text = HOWS[data["how"]]
		_lore.text = "«%s»" % data["lore"]
	else:
		_school.text = "Movimiento"
		_school.add_theme_color_override("font_color", FADED)
		_facts.add_child(_ink("Tecla propia", 16, FADED))
		_facts.add_child(_ink(data["key"], 17, INK, true))
		_how.text = "Su tecla sirve siempre, esté o no en la barra."
		_lore.text = ""
	var at := Game.skill_bar.find(_selected)
	_remove.visible = at >= 0
	if not knows:
		_place.text = "Aún no lo puedes poner en la barra."
	elif at >= 0:
		_place.text = "En la barra, con el %d. Pulsa otro número para cambiarlo de sitio." % ((at + 1) % 10)
	else:
		_place.text = "Pulsa un número del 1 al 0, o arrástralo a la barra."


## Sin decimales si no hacen falta, y con coma.
static func number(value: float) -> String:
	return str(roundi(value)) if is_equal_approx(value, roundf(value)) else ("%.1f" % value).replace(".", ",")


## Los números de un poder: [qué, cuánto].
static func facts(id: String) -> Array[Array]:
	var data: Dictionary = GameData.SPELLS[id]
	var out: Array[Array] = [["Energía", str(int(data["cost"]))], ["Recarga", "%s s" % number(data["every"])]]
	if data.has("range"):
		out.append(["Alcance", "%s m" % number(data["range"])])
	elif data.has("reach"):
		out.append(["Alcance", "a tu alrededor"])
	if data.has("arrows"):
		out.append(["Flechas", str(int(data["arrows"]))])
	if data.has("reach") and data["how"] != "mira" or data.has("jumps") or data.has("burn") or data.has("chill"):
		out.append(["Salto" if data.has("jumps") else "Radio", "%s m" % number(data["reach"])])
	if data.has("mult"):
		var hurt := "%d %% del ataque" % roundi(float(data["mult"]) * 100.0)
		if data.has("tick"):
			hurt = "%d %% cada %s s" % [roundi(float(data["mult"]) * 100.0), number(data["tick"])]
		out.append(["Daño", hurt])
	if data.has("poison"):
		var venom: Dictionary = data["poison"]
		out.append(["Veneno", "%d %% cada %s s" % [roundi(float(venom["mult"]) * 100.0), number(venom["tick"])]])
		out.append(["Dosis", "hasta %d" % int(venom["doses"])])
	if data.has("boost"):
		out.append(["Tu daño", "+%d %%" % roundi(float(data["boost"]) * 100.0)])
	if data.has("crit"):
		out.append(["Críticos", "+%d %%" % roundi(float(data["crit"]))])
	if data.has("heal"):
		out.append(["Cura", "%d %% por enemigo" % roundi(float(data["heal"]) * 100.0)])
	if data.has("leap"):
		out.append(["Saltas", "%s m" % number(data["leap"])])
	if data.has("ward"):
		out.append(["Protege", "%d %% de tu vida" % roundi(float(data["ward"]) * 100.0)])
	if data.has("time"):
		out.append(["Dura", "%s s" % number(data["time"])])
	return out


# --- Teclado ----------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for i in Controls.SKILLS.size():
		if event.is_action_pressed(Controls.SKILLS[i]):
			if _known(_selected):
				Game.set_skill(i, _selected)
			get_viewport().set_input_as_handled()
			return


## Una habilidad de la lista. Con nombre, los poderes; solo el dibujo, los movimientos.
class Entry extends Button:
	const TALL := 72.0
	const ICON := 56.0
	var id := ""
	var _wide := true
	var _known := true
	var _chosen := false
	## Su casilla en la barra (-1 = ninguna).
	var _at := -1
	var _box := StyleBoxFlat.new()

	func _init(skill: String, wide: bool) -> void:
		id = skill
		_wide = wide
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(240, TALL) if wide else Vector2(ICON, ICON + 4.0)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		if not wide:
			tooltip_text = GameData.skill(id)["name"]
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func set_look(known: bool, chosen: bool, at: int) -> void:
		_known = known
		_chosen = chosen
		_at = at
		queue_redraw()

	func _get_drag_data(_at_point: Vector2) -> Variant:
		if not _known:
			return null
		set_drag_preview(SkillSlot.ghost(id))
		return {"skill": id}

	func _draw() -> void:
		var data := GameData.skill(id)
		if _chosen or is_hovered():
			_box.bg_color = Color(0.45, 0.25, 0.08, 0.20 if _chosen else 0.10)
			_box.set_corner_radius_all(6)
			_box.set_border_width_all(2 if _chosen else 0)
			_box.border_color = Color(RED, 0.75)
			draw_style_box(_box, Rect2(Vector2.ZERO, size))
		var frame := Rect2(Vector2((TALL - ICON) * 0.5, (size.y - ICON) * 0.5), Vector2.ONE * ICON) if _wide else Rect2(Vector2(0, (size.y - ICON) * 0.5), Vector2.ONE * ICON)
		var inside := frame.grow(-ICON * (1.0 - SkillSlot.HOLE) * 0.5)
		draw_rect(inside.grow(1.0), Color("1d1510"))
		draw_texture_rect(SkillSlot.icon_of(id), inside, false, Color(1.2, 1.18, 1.12) if _known else Color(0.30, 0.28, 0.28))
		draw_texture_rect(ActionBar.art("casilla"), frame, false)
		if _at >= 0:
			_mark(frame.end - Vector2(9, 9))
		if not _wide:
			return
		var left := frame.end.x + 10.0
		var font := IronTheme.font(true)
		var room := size.x - left - 4.0
		var title: String = data["name"]
		var tall := 18
		while tall > 13 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x > room:
			tall -= 1
		draw_string(font, Vector2(left, size.y * 0.5 - 3.0), title, HORIZONTAL_ALIGNMENT_LEFT, room, tall, INK if _known else FADED)
		draw_string(IronTheme.font(), Vector2(left, size.y * 0.5 + 17.0), "%s" % data["school"] if _known else "Nivel %d" % data["level"],
			HORIZONTAL_ALIGNMENT_LEFT, room, 15, FADED if _known else RED)

	## El número de su casilla, en un sello.
	func _mark(at: Vector2) -> void:
		draw_circle(at, 10.0, Color("1d1510"), true, -1.0, true)
		draw_circle(at, 10.0, IronTheme.GOLD, false, 1.5, true)
		var text := str((_at + 1) % 10)
		var font := IronTheme.font(true)
		draw_string(font, at + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, IronTheme.GOLD)
