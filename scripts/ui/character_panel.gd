class_name CharacterPanel
extends Control
## Ficha del personaje, con la tecla C: dos marcos de piedra y bronce encima del juego, que espera detrás. A la derecha, el
## personaje en 3D (HeroStage) entre los huecos de su equipo, con sus atributos debajo; a la izquierda, la mochila.
##
## Clic en un hueco: la mochila enseña solo lo que va ahí. Clic en un objeto: lo elige. Clic derecho o doble clic: se lo pone o se
## lo quita. Al pasar por encima sale su tarjeta (ItemCard).
##
## Se puede abrir solo una parte (`open`): la mochila («inventario») o el personaje con su equipo («equipo»). Al elegir ahí un hueco,
## sale también la mochila.
##
## Solo cambia Game (equip_item, unequip_slot); Game avisa con equipment_changed y la
## pantalla se vuelve a dibujar. Se guarda al cerrarla.

signal closed

## Lo que miden los dos marcos (la interfaz mide como poco 1600×900) y lo que se separan del borde de la pantalla.
const HERO_SIZE := Vector2(380, 560)
const BAG_WIDTH := 440.0
## Dónde empieza la mochila, desde media altura: crece hacia abajo al elegir un objeto, y las casillas no se mueven.
const BAG_TOP := -120.0
const MARGIN := 26.0
const SLOT_SIDE := 50.0
const CELL_SIDE := 40.0
const CELL_GAP := 5
const BAG_COLUMNS := 9
## Filas que se ven sin bajar, aunque estén vacías.
const BAG_ROWS := 4
const SHADE := Color(0.02, 0.02, 0.03, 0.35)
const TEXT := 14

## Objeto elegido (0 = ninguno) o, si no hay objeto, hueco vacío elegido.
var _selected_uid := 0
var _selected_slot := ""
## Hueco por el que se filtra la mochila ("" = todo).
var _filter := ""

## Lo que se enseña: «personaje» (todo), «inventario» o «equipo».
var view := "personaje"

var _stage: HeroStage
var _hero_frame: Control
var _bag_frame: Control
var _card: ItemCard
var _name_label: Label
var _level_label: Label
var _slot_buttons := {}
var _stat_values := {}
var _bag_title: Label
var _bag_all: Button
var _bag_grid: GridContainer
## Lo que se puede hacer con el objeto elegido: solo sale si hay alguno.
var _detail: Control
var _detail_title: Label
var _detail_sub: Label
var _detail_button: Button
## Tira el objeto elegido; pide tocarlo dos veces. `_drop_armed`: el objeto que ya se ha tocado una.
var _drop_button: Button
var _drop_armed := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = IronTheme.build()
	visible = false
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var hero := _frame(HERO_SIZE, 1.0)
	_hero_frame = hero.get_parent()
	_build_hero(hero)
	var bag := _frame(Vector2(BAG_WIDTH, 0), 0.0)
	_build_bag(bag)
	_bag_frame = bag.get_parent()
	_bag_frame.grow_vertical = Control.GROW_DIRECTION_END
	_bag_frame.offset_top = BAG_TOP
	_bag_frame.offset_bottom = BAG_TOP
	_card = ItemCard.new()
	add_child(_card)
	Game.equipment_changed.connect(_on_changed)
	Game.appearance_changed.connect(func():
		if visible:
			_stage.wear_look())
	Game.experience_changed.connect(_on_changed)


# --- API (la usan la interfaz, el mundo y las pruebas) -------------------------------

func open(part := "personaje") -> void:
	if visible:
		return
	visible = true
	view = part
	_hero_frame.visible = view != "inventario"
	_bag_frame.visible = view != "equipo"
	_selected_uid = 0
	_selected_slot = ""
	_filter = ""
	_drop_armed = -1
	_stage.set_on(_hero_frame.visible)
	refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	_card.visible = false
	_stage.set_on(false)
	Game.save_game()
	closed.emit()


func is_open() -> bool:
	return visible


func stage() -> HeroStage:
	return _stage


## Elige un hueco: se ve lo que lleva y la mochila enseña lo que se puede poner ahí. Si ya lo estaba, vuelve a enseñarlo todo.
func select_slot(slot: String) -> void:
	_drop_armed = -1
	_selected_uid = Game.equipment.equipped_uid(slot)
	_selected_slot = slot
	_filter = "" if _filter == slot else slot
	_bag_frame.visible = true
	refresh()


func select_item(uid: int) -> void:
	_drop_armed = -1
	_selected_uid = uid
	_selected_slot = Game.equipment.slot_of(uid)
	refresh()


## El botón de abajo: se pone el objeto elegido o se lo quita.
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
	_level_label.text = "%s · Nivel %d" % [Game.class_data()["name"], Game.level]
	for slot: String in _slot_buttons:
		var button: ItemSlot = _slot_buttons[slot]
		button.put(Game.equipment.find(Game.equipment.equipped_uid(slot)), _selected_slot == slot and (_selected_uid == 0 or _selected_uid == button.uid))
	_refresh_stats()
	_refresh_bag()
	_refresh_detail()


func _on_changed() -> void:
	if not visible:
		return
	_card.visible = false
	_stage.dress()
	refresh()


## Marco pegado a un lado de la pantalla (`side`: 0 izquierda, 1 derecha), a media altura. Devuelve dónde va lo de dentro.
func _frame(least: Vector2, side: float) -> VBoxContainer:
	var frame := ForgedPanel.new(14, 5.0, 13.0)
	frame.custom_minimum_size = least
	frame.anchor_left = side
	frame.anchor_right = side
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.grow_horizontal = Control.GROW_DIRECTION_BEGIN if side > 0.5 else Control.GROW_DIRECTION_END
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	frame.offset_left = lerpf(MARGIN, -MARGIN, side)
	frame.offset_right = frame.offset_left
	add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	frame.add_child(box)
	return box


# --- El personaje -------------------------------------------------------------------

func _build_hero(box: Control) -> void:
	# El nombre y debajo el nivel, centrados; la cruz, en la esquina.
	var head := Control.new()
	head.custom_minimum_size = Vector2(0, 50)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	var titles := VBoxContainer.new()
	titles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", -3)
	head.add_child(titles)
	_name_label = IronTheme.label("", IronTheme.TITLE - 3, IronTheme.GOLD, true)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(_name_label)
	_level_label = IronTheme.label("", TEXT + 1, IronTheme.DIM.lightened(0.25))
	_level_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_level_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_level_label.mouse_entered.connect(_hover_level)
	_level_label.mouse_exited.connect(_unhover)
	titles.add_child(_level_label)
	var cross := _button("✕", close, Vector2(28, 26))
	cross.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	cross.position = Vector2(-28, 0)
	head.add_child(cross)
	box.add_child(IronTheme.rule())

	# El visor de lado a lado, con los huecos del equipo por encima.
	var window := ForgedPanel.new(3, 3.0, 0.0)
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(window)
	var layers := Control.new()
	layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(layers)
	_stage = HeroStage.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layers.add_child(_stage)
	var left := _column(layers, 0.0)
	var right := _column(layers, 1.0)
	for slot: String in GameData.GEAR_SLOTS:
		var button := ItemSlot.new(SLOT_SIDE, slot)
		button.pressed.connect(select_slot.bind(slot))
		button.used.connect(func(): Game.unequip_slot(slot))
		button.mouse_entered.connect(_hover_slot.bind(button))
		button.mouse_exited.connect(_unhover)
		_slot_buttons[slot] = button
		match GameData.GEAR_SLOTS[slot]["side"]:
			"left": left.add_child(button)
			"right": right.add_child(button)
			_:
				# El arma, abajo y en el centro.
				button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
				button.offset_top = -SLOT_SIDE - 8.0
				button.offset_bottom = -8.0
				button.offset_left = -SLOT_SIDE * 0.5
				button.offset_right = SLOT_SIDE * 0.5
				layers.add_child(button)
	# Girar a los lados, junto al arma.
	for side: float in [-1.0, 1.0]:
		var spin := _button("‹" if side < 0.0 else "›", func(): _stage.turn(side * PI / 4.0), Vector2(30, 34))
		spin.add_theme_font_size_override("font_size", 30)
		for state: Array in IronTheme.BUTTON:
			spin.add_theme_stylebox_override(state[0], StyleBoxEmpty.new())
		spin.add_theme_color_override("font_color", IronTheme.BRONZE)
		spin.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		spin.position = Vector2(side * (SLOT_SIDE * 0.5 + 24.0) - 15.0, -SLOT_SIDE * 0.5 - 27.0)
		layers.add_child(spin)
	box.add_child(IronTheme.rule())
	_build_stats(box)


## Los huecos de un lado del visor.
func _column(layers: Control, side: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	column.anchor_left = side
	column.anchor_right = side
	column.anchor_bottom = 1.0
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN if side > 0.5 else Control.GROW_DIRECTION_END
	column.offset_left = lerpf(8.0, -8.0, side)
	column.offset_right = column.offset_left
	layers.add_child(column)
	return column


# --- Los atributos --------------------------------------------------------------------

func _build_stats(parent: Control) -> void:
	var boxes := HBoxContainer.new()
	boxes.add_theme_constant_override("separation", 22)
	parent.add_child(boxes)
	var groups := {"Atributos": ["vida", "ataque", "defensa", "critico", "velocidad"], "Combate": ["golpe", "fuerte", "aguante", "paso", "caidos"]}
	var names := {"golpe": "Daño por golpe", "fuerte": "Golpe crítico", "aguante": "Daño que evitas", "paso": "Metros por segundo", "caidos": "Enemigos derribados"}
	for group: String in groups:
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", -1)
		boxes.add_child(rows)
		var title := IronTheme.label(group, TEXT, IronTheme.GOLD, true)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(title)
		for key: String in groups[group]:
			var row := HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			row.mouse_entered.connect(_hover_stat.bind(key, row))
			row.mouse_exited.connect(_unhover)
			rows.add_child(row)
			var label := IronTheme.label(names.get(key, "") if names.has(key) else GameData.STATS[key]["name"], TEXT - 1, IronTheme.DIM.lightened(0.25))
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(label)
			_stat_values[key] = IronTheme.label("", TEXT - 1, IronTheme.TEXT, true)
			row.add_child(_stat_values[key])


func _refresh_stats() -> void:
	for stat: String in GameData.STATS:
		var def: Dictionary = GameData.STATS[stat]
		var value := Game.stat_value(stat)
		var text := _number(value) + (" %" if def.get("percent", false) else "")
		if def.get("extra", false):
			text = _signed(stat, value)
		var gear := Game.equipment.bonus(stat)
		_put(stat, text, IronTheme.TEXT if gear == 0.0 else IronTheme.BETTER if gear > 0.0 else IronTheme.WORSE)
	var hit := hit_range()
	_put("golpe", "%d – %d" % [hit.x, hit.y] if hit.y > 0 else "Sin arma")
	_put("fuerte", "%d – %d" % [roundi(hit.x * GameData.CRIT_MULT), roundi(hit.y * GameData.CRIT_MULT)] if hit.y > 0 else "Sin arma")
	_put("aguante", "%d %%" % roundi(damage_avoided() * 100.0))
	_put("paso", "%.1f" % Game.player_speed())
	_put("caidos", str(Game.victories))


func _put(key: String, text: String, color := IronTheme.TEXT) -> void:
	var label: Label = _stat_values[key]
	label.text = text
	label.add_theme_color_override("font_color", color)


## Lo que quita un golpe sin crítico con el arma que se lleva, del más flojo al más fuerte (cero sin arma).
static func hit_range() -> Vector2i:
	var data: Dictionary = GameData.ATTACKS.get(Game.equipment.equipped_def("arma").get("model", ""), {})
	if data.is_empty():
		return Vector2i.ZERO
	var mults: Array = []
	if data.has("swings"):
		mults = (data["swings"] as Array).map(func(swing: Dictionary) -> float: return swing["mult"])
	else:
		mults = [data["mult"].x, data["mult"].y]
	var attack := Game.stat_value("ataque")
	return Vector2i(maxi(1, roundi(attack * mults.min() * (1.0 - GameData.DAMAGE_SPREAD))), maxi(1, roundi(attack * mults.max() * (1.0 + GameData.DAMAGE_SPREAD))))


## Parte del daño que quita la Defensa (0 a 1), como en Game.damage_taken.
static func damage_avoided() -> float:
	return 1.0 - 100.0 / (100.0 + GameData.DEFENSE_SCALE * Game.stat_value("defensa"))


# --- La mochila -----------------------------------------------------------------------

func _build_bag(box: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, BAG_ROWS * (CELL_SIDE + CELL_GAP) - CELL_GAP)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = BAG_COLUMNS
	_bag_grid.add_theme_constant_override("h_separation", CELL_GAP)
	_bag_grid.add_theme_constant_override("v_separation", CELL_GAP)
	scroll.add_child(_bag_grid)
	_add_cells(BAG_COLUMNS * BAG_ROWS)

	var foot := HBoxContainer.new()
	foot.custom_minimum_size = Vector2(0, 24)
	box.add_child(foot)
	_bag_title = IronTheme.label("", TEXT - 1, IronTheme.DIM)
	_bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_bag_title)
	_bag_all = _button("Ver todo", show_all, Vector2(76, 24))
	foot.add_child(_bag_all)

	_detail = VBoxContainer.new()
	box.add_child(_detail)
	_detail.add_child(IronTheme.rule())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_detail.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", -2)
	row.add_child(words)
	_detail_title = IronTheme.label("", TEXT + 1, IronTheme.TEXT, true)
	_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_detail_title)
	_detail_sub = IronTheme.label("", TEXT - 1, IronTheme.DIM)
	words.add_child(_detail_sub)
	_drop_button = _button("", drop_selected, Vector2(76, 28))
	_drop_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_drop_button)
	_detail_button = _button("", toggle_selected, Vector2(84, 28))
	_detail_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_detail_button)


## Casillas hasta que haya `count`.
func _add_cells(count: int) -> void:
	while _bag_grid.get_child_count() < count:
		var cell := ItemSlot.new(CELL_SIDE)
		cell.pressed.connect(func():
			if cell.uid != 0:
				select_item(cell.uid))
		cell.used.connect(func(): Game.equip_item(cell.uid))
		cell.mouse_entered.connect(_hover_slot.bind(cell))
		cell.mouse_exited.connect(_unhover)
		_bag_grid.add_child(cell)


func _refresh_bag() -> void:
	var gear: Equipment = Game.equipment
	var items := gear.bag(_filter)
	# Llenas y vacías, y siempre filas enteras.
	var cells := maxi(BAG_COLUMNS * BAG_ROWS, ceili(items.size() / float(BAG_COLUMNS)) * BAG_COLUMNS)
	_add_cells(cells)
	for i in _bag_grid.get_child_count():
		var cell: ItemSlot = _bag_grid.get_child(i)
		cell.visible = i < cells
		cell.put(items[i] if i < items.size() else {}, i < items.size() and items[i]["uid"] == _selected_uid)
	_bag_all.visible = _filter != ""
	if _filter == "":
		_bag_title.text = "%d de %d objetos, contando lo puesto" % [gear.items.size(), Equipment.MAX_ITEMS]
	else:
		var where: String = GameData.GEAR_SLOTS[_filter]["name"]
		_bag_title.text = "%s: %s" % [where, "no tienes nada más" if items.is_empty() else "lo que te puedes poner"]


func _refresh_detail() -> void:
	var gear: Equipment = Game.equipment
	var worn := gear.is_equipped(_selected_uid)
	_detail.visible = _selected_uid != 0
	if _selected_uid == 0:
		return
	_drop_button.visible = not worn
	_drop_button.text = "¿Seguro?" if _drop_armed == _selected_uid else "Tirar"
	_detail_button.text = "Quitarse" if worn else "Ponerse"
	_detail_button.disabled = not gear.can_wear(_selected_uid)
	var def := gear.def_of(_selected_uid)
	_detail_title.text = def["name"]
	_detail_title.add_theme_color_override("font_color", GameData.RARITIES[def["rarity"]]["color"])
	_detail_sub.text = "%s · Nivel %d%s" % [GameData.GEAR_SLOTS[def["slot"]]["name"], gear.level_of(_selected_uid),
		" · Puesto" if worn else "" if gear.can_wear(_selected_uid) else " · %s" % ItemCard.owner_text(gear.id_of(_selected_uid))]


# --- Tarjetas ---------------------------------------------------------------------------

func _hover_slot(button: ItemSlot) -> void:
	if button.uid != 0:
		_card.show_item(button.uid, button)
	elif button.slot != "":
		var count := Game.equipment.bag(button.slot).filter(func(item: Dictionary) -> bool: return Game.equipment.can_wear(item["uid"])).size()
		_card.show_text(GameData.GEAR_SLOTS[button.slot]["name"], "Vacío",
			"No tienes nada para este hueco." if count == 0 else "Pulsa para ver lo que te puedes poner (%d)." % count, button)


func _hover_level() -> void:
	var needed := Game.experience_needed()
	_card.show_text("%s de nivel %d" % [Game.class_data()["name"], Game.level], Game.class_data()["role"], "Experiencia: %d de %d" % [Game.experience, needed] if needed > 0 else "Es el nivel máximo.", _level_label)


func _hover_stat(key: String, row: Control) -> void:
	var title: String = (row.get_child(0) as Label).text
	var body := ""
	match key:
		"golpe": body = "Con el arma que llevas, del golpe más flojo al más fuerte."
		"fuerte": body = "Un crítico quita %d veces más. Te sale el %s %% de las veces." % [roundi(GameData.CRIT_MULT), _number(Game.stat_value("critico"))]
		"aguante": body = "Lo que tu Defensa le quita a cada golpe que recibes."
		"paso": body = "Lo deprisa que corres."
		"caidos": body = "Los que has derribado desde que empezaste."
		_:
			var parts: Array[String] = ["Por ser %s: %s" % [str(Game.class_data()["name"]).to_lower(), _number(Game.base_stat(key))]]
			if Game.level_bonus(key) != 0.0:
				parts.append("Por tu nivel: %s" % _signed(key, Game.level_bonus(key)))
			parts.append("Por el equipo: %s" % _signed(key, Game.equipment.bonus(key)))
			body = "\n".join(parts)
	_card.show_text(title, "", body, row)


func _unhover() -> void:
	_card.visible = false


# --- Ayudas -----------------------------------------------------------------------------

## «+9 Ataque», «+2 % Crítico».
static func stat_change(stat: String, amount: float) -> String:
	return "%s %s" % [_signed(stat, amount), GameData.STATS[stat]["name"]]


static func _signed(stat: String, amount: float) -> String:
	var percent: bool = GameData.STATS[stat].get("percent", false)
	return ("+" if amount >= 0.0 else "-") + _number(absf(amount)) + (" %" if percent else "")


static func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


func _button(text: String, action: Callable, least: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = least
	button.add_theme_font_size_override("font_size", TEXT)
	for state: Array in IronTheme.BUTTON:
		button.add_theme_stylebox_override(state[0], IronTheme.button_box(state, 6))
	button.pressed.connect(action)
	return button
