class_name CharacterPanel
extends Control
## Pantalla del personaje: los huecos de equipo a los lados del personaje, y una hoja con
## el detalle del objeto elegido, las estadísticas y la mochila.
##
## El personaje que se ve es el del mundo: mientras está abierta, el mundo pone la cámara
## delante de él y lo encuadra en free_rect(), el hueco que dejan libre los huecos de
## equipo y la hoja. En vertical (móvil) la hoja va abajo; en horizontal (PC), a la
## derecha.
##
## Solo cambia Game (equip_item, unequip_slot); Game avisa con equipment_changed y la
## pantalla se vuelve a dibujar. Se guarda al cerrarla.

signal closed

## Ancho de la hoja en pantallas anchas, y desde qué parte de la altura empieza en
## verticales.
const SHEET_WIDTH_WIDE := 620.0
const SHEET_TOP_TALL := 0.5
const SLOT_SIZE := Vector2(150, 112)
const SLOT_GAP := 10
const MARGIN := 18.0
const BAG_COLUMNS := 3
const SELECTED_BORDER := UITheme.GLOW
const BETTER := Color("8dffb0")
const WORSE := Color("ff8f7a")

var _wide := false
## Objeto elegido (0 = ninguno) o, si no hay objeto, hueco vacío elegido.
var _selected_uid := 0
var _selected_slot := ""
## Hueco por el que se filtra la mochila ("" = todo).
var _filter := ""

var _header: HBoxContainer
var _name_label: Label
var _level_label: Label
var _columns := {}
var _slot_buttons := {}
var _sheet: PanelContainer
var _detail_title: Label
var _detail_sub: Label
var _detail_body: RichTextLabel
var _detail_button: Button
## Tira el objeto elegido; pide tocarlo dos veces. `_drop_armed`: el objeto que ya se ha tocado una.
var _drop_button: Button
var _drop_armed := -1
var _tabs: TabContainer
var _stats_box: VBoxContainer
var _bag_title: Label
var _bag_all: Button
var _bag_grid: GridContainer
var _bag_empty: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_header()
	for side in ["left", "right"]:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", SLOT_GAP)
		add_child(column)
		_columns[side] = column
	for slot in GameData.GEAR_SLOTS:
		var button := _slot_button(slot)
		_columns[GameData.GEAR_SLOTS[slot]["side"]].add_child(button)
		_slot_buttons[slot] = button
	_build_sheet()
	Game.equipment_changed.connect(func():
		if visible:
			refresh())
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()


# --- API (la usan la interfaz, el mundo y las pruebas) -------------------------------

func open() -> void:
	if visible:
		return
	visible = true
	_selected_uid = 0
	_selected_slot = ""
	_filter = ""
	_tabs.current_tab = 0
	_apply_layout()
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	Game.save_game()
	closed.emit()


func is_open() -> bool:
	return visible


## Parte de la pantalla donde debe verse el personaje: entre las dos columnas de huecos,
## bajo la cabecera y, en vertical, encima de la hoja.
func free_rect() -> Rect2:
	var view := get_viewport_rect().size
	var left: float = _columns["left"].get_global_rect().end.x + 8.0
	var right: float = _columns["right"].get_global_rect().position.x - 8.0
	var top := _header.get_global_rect().end.y + 8.0
	var bottom := view.y - MARGIN if _wide else _sheet.get_global_rect().position.y - 8.0
	return Rect2(left, top, maxf(right - left, 100.0), maxf(bottom - top, 100.0))


## Elige un hueco: se ve lo que lleva y la mochila enseña lo que se puede poner ahí.
func select_slot(slot: String) -> void:
	_drop_armed = -1
	_selected_uid = Game.equipment.equipped_uid(slot)
	_selected_slot = slot
	_filter = slot
	_tabs.current_tab = 1
	refresh()


func select_item(uid: int) -> void:
	_drop_armed = -1
	_selected_uid = uid
	_selected_slot = Game.equipment.slot_of(uid)
	refresh()


## El botón del detalle: se pone el objeto elegido o se lo quita.
func toggle_selected() -> bool:
	if _selected_uid == 0:
		return false
	if Game.equipment.is_equipped(_selected_uid):
		return Game.unequip_slot(_selected_slot)
	return Game.equip_item(_selected_uid)


## Tira el objeto elegido: la primera vez solo pregunta.
func drop_selected() -> void:
	if _drop_armed != _selected_uid:
		_drop_armed = _selected_uid
		refresh()
		return
	_drop_armed = -1
	Game.drop_item(_selected_uid)


func show_all() -> void:
	_filter = ""
	refresh()


func refresh() -> void:
	if not Game.equipment.has_item(_selected_uid):
		_selected_uid = 0
	_name_label.text = Game.character.name if Game.character.name != "" else "Tu personaje"
	var needed := Game.experience_needed()
	_level_label.text = "Nivel %d" % Game.level + ("  ·  faltan %d de experiencia" % (needed - Game.experience) if needed > 0 else "  ·  el más alto")
	for slot in _slot_buttons:
		_refresh_slot(slot)
	_refresh_detail()
	_refresh_stats()
	_refresh_bag()


# --- Construcción -------------------------------------------------------------------

func _build_header() -> void:
	_header = HBoxContainer.new()
	_header.add_theme_constant_override("separation", 12)
	add_child(_header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.add_theme_constant_override("separation", 0)
	_header.add_child(titles)
	_name_label = _label("", UITheme.FONT_SIZE_BIG, UITheme.ACCENT_LIGHT)
	titles.add_child(_name_label)
	_level_label = _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	titles.add_child(_level_label)
	for label: Label in titles.get_children():
		label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
		label.add_theme_constant_override("outline_size", 8)
	var close_button := Button.new()
	close_button.text = "Cerrar"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(140, 72)
	UITheme.style_buy_button(close_button)
	close_button.pressed.connect(close)
	_header.add_child(close_button)


func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	add_child(_sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_sheet.add_child(box)

	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.04, 0.1, 0.85), 12, UITheme.PANEL_BORDER, 2, 14))
	box.add_child(detail)
	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 4)
	detail.add_child(detail_box)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	detail_box.add_child(title_row)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	title_row.add_child(titles)
	_detail_title = _label("", UITheme.FONT_SIZE + 2, UITheme.TEXT)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(_detail_title)
	_detail_sub = _label("", UITheme.FONT_SIZE_SMALL - 2, UITheme.TEXT_DIM)
	titles.add_child(_detail_sub)
	_detail_button = Button.new()
	_detail_button.focus_mode = Control.FOCUS_NONE
	_detail_button.custom_minimum_size = Vector2(150, 68)
	_detail_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_detail_button.pressed.connect(toggle_selected)
	_drop_button = Button.new()
	_drop_button.focus_mode = Control.FOCUS_NONE
	_drop_button.custom_minimum_size = Vector2(110, 68)
	_drop_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_drop_button.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL)
	_drop_button.pressed.connect(drop_selected)
	title_row.add_child(_drop_button)
	title_row.add_child(_detail_button)
	_detail_body = RichTextLabel.new()
	_detail_body.bbcode_enabled = true
	_detail_body.fit_content = true
	_detail_body.scroll_active = false
	_detail_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_body.add_theme_font_size_override("normal_font_size", UITheme.FONT_SIZE_SMALL)
	_detail_body.add_theme_font_size_override("italics_font_size", UITheme.FONT_SIZE_SMALL - 1)
	_detail_body.add_theme_color_override("default_color", UITheme.TEXT)
	detail_box.add_child(_detail_body)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)

	var stats_scroll := ScrollContainer.new()
	stats_scroll.name = "Estadísticas"
	stats_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(stats_scroll)
	_stats_box = VBoxContainer.new()
	_stats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_box.add_theme_constant_override("separation", 4)
	stats_scroll.add_child(_stats_box)

	var bag_box := VBoxContainer.new()
	bag_box.name = "Mochila"
	bag_box.add_theme_constant_override("separation", 8)
	_tabs.add_child(bag_box)
	var bag_head := HBoxContainer.new()
	bag_box.add_child(bag_head)
	_bag_title = _label("", UITheme.FONT_SIZE_SMALL, UITheme.ACCENT_LIGHT)
	_bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bag_head.add_child(_bag_title)
	_bag_all = Button.new()
	_bag_all.text = "Ver todo"
	_bag_all.focus_mode = Control.FOCUS_NONE
	_bag_all.custom_minimum_size = Vector2(130, 52)
	_bag_all.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL)
	_bag_all.pressed.connect(show_all)
	bag_head.add_child(_bag_all)
	var bag_scroll := ScrollContainer.new()
	bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_box.add_child(bag_scroll)
	var bag_inner := VBoxContainer.new()
	bag_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_scroll.add_child(bag_inner)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = BAG_COLUMNS
	_bag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_grid.add_theme_constant_override("h_separation", 8)
	_bag_grid.add_theme_constant_override("v_separation", 8)
	bag_inner.add_child(_bag_grid)
	_bag_empty = _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	_bag_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bag_inner.add_child(_bag_empty)


## Botón de un hueco: el nombre del hueco arriba y, debajo, lo que lleva (con el color de
## su rareza en el borde).
func _slot_button(slot: String) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = SLOT_SIZE
	button.pressed.connect(select_slot.bind(slot))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 8
	box.offset_right = -8
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	button.add_child(box)
	var slot_label := _label(GameData.GEAR_SLOTS[slot]["name"], UITheme.FONT_SIZE_SMALL - 4, UITheme.TEXT_DIM)
	slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(slot_label)
	var item_label := _label("", UITheme.FONT_SIZE_SMALL - 1, UITheme.TEXT)
	item_label.name = "Item"
	item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(item_label)
	return button


## Botón de un objeto de la mochila.
func _bag_button(item: Dictionary) -> Button:
	var def := Equipment.definition(item["id"])
	var uid: int = item["uid"]
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 100)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(select_item.bind(uid))
	_style_item_button(button, GameData.RARITIES[def["rarity"]]["color"], uid == _selected_uid, 0.9)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 6
	box.offset_right = -6
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	button.add_child(box)
	var name_label := _label(def["name"], UITheme.FONT_SIZE_SMALL - 2, GameData.RARITIES[def["rarity"]]["color"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)
	var slot_label := _label("%s · Nv %d" % [GameData.GEAR_SLOTS[def["slot"]]["name"], item["level"]], UITheme.FONT_SIZE_SMALL - 5, UITheme.TEXT_DIM)
	slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(slot_label)
	return button


func _style_item_button(button: Button, rarity_color: Color, selected: bool, fill := 0.95) -> void:
	var border := SELECTED_BORDER if selected else rarity_color.darkened(0.25)
	var width := 4 if selected else 2
	var base := Color(0.07, 0.06, 0.13, fill)
	button.add_theme_stylebox_override("normal", UITheme.box(base, 12, border, width, 8))
	button.add_theme_stylebox_override("hover", UITheme.box(base.lightened(0.08), 12, border.lightened(0.15), width, 8))
	button.add_theme_stylebox_override("pressed", UITheme.box(base.darkened(0.2), 12, border, width, 8))


# --- Actualización -------------------------------------------------------------------

func _refresh_slot(slot: String) -> void:
	var button: Button = _slot_buttons[slot]
	var def := Game.equipment.equipped_def(slot)
	var item_label: Label = button.find_child("Item", true, false)
	var selected := _selected_slot == slot and (_selected_uid == 0 or Game.equipment.is_equipped(_selected_uid))
	if def.is_empty():
		item_label.text = "Vacío"
		item_label.add_theme_color_override("font_color", UITheme.TEXT_DIM.darkened(0.3))
		_style_item_button(button, UITheme.PANEL_BORDER, selected, 0.88)
	else:
		var color: Color = GameData.RARITIES[def["rarity"]]["color"]
		item_label.text = def["name"]
		item_label.add_theme_color_override("font_color", color)
		_style_item_button(button, color, selected)


func _refresh_detail() -> void:
	var gear: Equipment = Game.equipment
	_drop_button.visible = _selected_uid != 0 and not gear.is_equipped(_selected_uid)
	_drop_button.text = "¿Seguro?" if _drop_armed == _selected_uid else "Tirar"
	if _selected_uid == 0:
		_detail_button.visible = false
		_detail_title.add_theme_color_override("font_color", UITheme.TEXT)
		if _selected_slot == "":
			_detail_title.text = "Toca un hueco o un objeto"
			_detail_sub.text = ""
			_detail_body.text = "[color=#%s]Lo que te pongas cambia tus estadísticas.[/color]" % UITheme.TEXT_DIM.to_html(false)
		else:
			_detail_title.text = "%s: vacío" % GameData.GEAR_SLOTS[_selected_slot]["name"]
			_detail_sub.text = ""
			var options := gear.bag(_selected_slot).size()
			_detail_body.text = "[color=#%s]%s[/color]" % [UITheme.TEXT_DIM.to_html(false),
				"Elige qué ponerte en la mochila." if options > 0 else "Aún no tienes nada para este hueco."]
		return
	var def := gear.def_of(_selected_uid)
	var worn := gear.is_equipped(_selected_uid)
	var rarity: Dictionary = GameData.RARITIES[def["rarity"]]
	_detail_title.text = def["name"]
	_detail_title.add_theme_color_override("font_color", rarity["color"])
	_detail_sub.text = "%s · %s · Nivel %d%s" % [rarity["name"], GameData.GEAR_SLOTS[def["slot"]]["name"], gear.level_of(_selected_uid), " · Puesto" if worn else ""]
	var lines: Array[String] = []
	var own: Array[String] = []
	var stats := gear.stats_of(_selected_uid)
	for stat: String in stats:
		own.append(_stat_change(stat, float(stats[stat])))
	lines.append(", ".join(own))
	if not worn:
		var diff := gear.compare(_selected_uid)
		var changes: Array[String] = []
		for stat in diff:
			var color := BETTER if diff[stat] > 0.0 else WORSE
			changes.append("[color=#%s]%s[/color]" % [color.to_html(false), _stat_change(stat, diff[stat])])
		var replacing := gear.equipped_def(def["slot"])
		if not replacing.is_empty():
			lines.append("En vez de %s: %s" % [replacing["name"], ", ".join(changes) if not changes.is_empty() else "igual"])
	lines.append("[i][color=#%s]%s[/color][/i]" % [UITheme.TEXT_DIM.to_html(false), def["desc"]])
	_detail_body.text = "\n".join(lines)
	_detail_button.visible = true
	_detail_button.text = "Quitarse" if worn else "Ponerse"
	if worn:
		for state in ["normal", "hover", "pressed"]:
			_detail_button.remove_theme_stylebox_override(state)
	else:
		UITheme.style_buy_button(_detail_button)


func _refresh_stats() -> void:
	for child in _stats_box.get_children():
		child.queue_free()
	var group := ""
	for stat in GameData.STATS:
		var def: Dictionary = GameData.STATS[stat]
		if def["group"] != group:
			group = def["group"]
			var header := _label(group, UITheme.FONT_SIZE_SMALL, UITheme.ACCENT_LIGHT)
			_stats_box.add_child(header)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_stats_box.add_child(row)
		var name_label := _label(def["name"], UITheme.FONT_SIZE_SMALL + 1, UITheme.TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var gear_bonus := Game.equipment.bonus(stat)
		if gear_bonus != 0.0:
			var bonus_label := _label("%s equipo" % _signed(stat, gear_bonus), UITheme.FONT_SIZE_SMALL - 3, BETTER if gear_bonus > 0.0 else WORSE)
			bonus_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(bonus_label)
		var value := Game.stat_value(stat)
		var text := _number(value) + (" %" if def.get("percent", false) else "")
		if def["base"] == 0 and def.get("percent", false):
			text = _signed(stat, value)
		var value_label := _label(text, UITheme.FONT_SIZE + 2, UITheme.TEXT)
		value_label.custom_minimum_size.x = 110
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)


func _refresh_bag() -> void:
	var gear: Equipment = Game.equipment
	var items := gear.bag(_filter)
	for child in _bag_grid.get_children():
		child.queue_free()
	for item in items:
		_bag_grid.add_child(_bag_button(item))
	var total := gear.bag().size()
	_tabs.set_tab_title(1, "Mochila (%d)" % total)
	_bag_all.visible = _filter != ""
	if _filter == "":
		_bag_title.text = "Todo lo que llevas encima"
		_bag_empty.text = "La mochila está vacía."
	else:
		_bag_title.text = "Para %s" % GameData.GEAR_SLOTS[_filter]["name"].to_lower()
		_bag_empty.text = "No tienes nada más para este hueco."
	_bag_empty.visible = items.is_empty()


# --- Disposición ----------------------------------------------------------------------

## Cabecera arriba, una columna de huecos a cada lado y la hoja abajo (vertical) o a la
## derecha (horizontal).
func _apply_layout() -> void:
	var view := get_viewport_rect().size
	_wide = view.x > view.y * 1.1
	var safe := UITheme.safe_margins(self, MARGIN, MARGIN)
	var left_edge := MARGIN
	var right_edge := view.x - MARGIN
	if _wide:
		_sheet.anchor_left = 1.0
		_sheet.anchor_top = 0.0
		_sheet.offset_left = -SHEET_WIDTH_WIDE - MARGIN
		_sheet.offset_top = safe.x
		right_edge = view.x - SHEET_WIDTH_WIDE - MARGIN * 2.0
	else:
		_sheet.anchor_left = 0.0
		_sheet.anchor_top = SHEET_TOP_TALL
		_sheet.offset_left = MARGIN
		_sheet.offset_top = 0.0
	_sheet.anchor_right = 1.0
	_sheet.anchor_bottom = 1.0
	_sheet.offset_right = -MARGIN
	_sheet.offset_bottom = -safe.y

	_header.position = Vector2(left_edge, safe.x)
	_header.size = Vector2(right_edge - left_edge, 0)
	var columns_top := safe.x + 96.0
	_columns["left"].position = Vector2(left_edge, columns_top)
	_columns["right"].position = Vector2(right_edge - SLOT_SIZE.x, columns_top)
	for side in _columns:
		_columns[side].size = Vector2(SLOT_SIZE.x, 0)


# --- Ayudas -----------------------------------------------------------------------------

## «+9 Ataque», «+2 % Crítico».
func _stat_change(stat: String, amount: float) -> String:
	return "%s %s" % [_signed(stat, amount), GameData.STATS[stat]["name"]]


func _signed(stat: String, amount: float) -> String:
	var percent: bool = GameData.STATS[stat].get("percent", false)
	return ("+" if amount >= 0.0 else "-") + _number(absf(amount)) + (" %" if percent else "")


func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
