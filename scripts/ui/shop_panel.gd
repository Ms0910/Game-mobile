class_name ShopPanel
extends PanelContainer
## La tienda: a la izquierda, lo que vende el mercader; a la derecha, lo que se lleva en la mochila, que compra más barato.
## Abajo, el detalle de lo elegido, comparado con lo puesto. Los precios y el género, en Game (GameData.SHOP).

signal closed

const COIN := Color("ffd56b")
const LIST_SIZE := Vector2(500, 430)

var _coins: Label
var _stock: VBoxContainer
var _bag: VBoxContainer
var _title: Label
var _about: RichTextLabel
var _deal: Button
var _leave: Button
## Lo elegido: puesto de la tienda, u objeto de la mochila (-1 y 0: nada).
var _place := -1
var _uid := 0
## Objeto valioso que ya se ha pulsado una vez para vender.
var _armed := 0


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := _label("El carro de Tomillo", UITheme.FONT_SIZE_BIG - 4, UITheme.ACCENT_LIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_coins = _label("", UITheme.FONT_SIZE + 2, COIN)
	top.add_child(_coins)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 18)
	box.add_child(sides)
	_stock = _list(sides, "Vende")
	_bag = _list(sides, "Te compra")
	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.04, 0.1, 0.85), 12, UITheme.PANEL_BORDER, 2, 14))
	box.add_child(detail)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	detail.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_title = _label("", UITheme.FONT_SIZE, UITheme.TEXT)
	words.add_child(_title)
	_about = RichTextLabel.new()
	_about.bbcode_enabled = true
	_about.scroll_active = false
	_about.custom_minimum_size = Vector2(0, 84)
	_about.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_about.add_theme_font_size_override("normal_font_size", UITheme.FONT_SIZE_SMALL)
	words.add_child(_about)
	_deal = _button("", deal)
	_leave = _button("Salir", close)
	row.add_child(_deal)
	row.add_child(_leave)
	Game.equipment_changed.connect(_on_changed)
	Game.coins_changed.connect(_on_changed)


func open() -> void:
	_pick(-1, 0)
	visible = true
	refresh()
	_leave.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func pick_stock(place: int) -> void:
	_pick(place, 0)
	refresh()


func pick_bag(uid: int) -> void:
	_pick(-1, uid)
	refresh()


func _pick(place: int, uid: int) -> void:
	_place = place
	_uid = uid
	_armed = 0


## Compra o vende lo elegido. Lo épico y lo legendario pide pulsar dos veces para venderlo.
func deal() -> bool:
	var done := _trade()
	if done:
		Chime.play(self, "moneda")
	return done


func _trade() -> bool:
	if _place >= 0:
		return Game.buy(_place)
	if _uid == 0:
		return false
	if Game.equipment.def_of(_uid)["rarity"] in ["epica", "legendaria"] and _armed != _uid:
		_armed = _uid
		refresh()
		return false
	return Game.sell(_uid)


func _on_changed() -> void:
	if visible:
		refresh()


func refresh() -> void:
	_coins.text = "%d monedas" % Game.coins
	if not Game.equipment.has_item(_uid):
		_uid = 0
	for list: VBoxContainer in [_stock, _bag]:
		for row in list.get_children():
			list.remove_child(row)
			row.queue_free()
	var items := Game.shop_items()
	for i in items.size():
		_row(_stock, items[i]["id"], items[i]["level"], "Vendido" if items[i]["sold"] else str(items[i]["price"]), i == _place,
			bool(items[i]["sold"]) or Game.coins < int(items[i]["price"]), pick_stock.bind(i))
	var bag := Game.equipment.bag()
	for item in bag:
		var uid: int = item["uid"]
		_row(_bag, item["id"], item["level"], "+%d" % Game.sell_price(uid), uid == _uid, false, pick_bag.bind(uid))
	if bag.is_empty():
		_bag.add_child(_label("No llevas nada que venderle.", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM))
	_show_detail(items)


func _show_detail(items: Array[Dictionary]) -> void:
	_deal.disabled = true
	_deal.text = "Comprar"
	_title.text = "Elige algo para verlo"
	_title.add_theme_color_override("font_color", UITheme.TEXT)
	_about.text = "[color=#%s]Cambia lo que trae cada vez que subes de nivel o cumples una misión.[/color]" % UITheme.TEXT_DIM.to_html(false)
	var id := ""
	var level := 1
	if _place >= 0:
		var item := items[_place]
		id = item["id"]
		level = item["level"]
		_deal.disabled = item["sold"] or Game.coins < int(item["price"]) or Game.equipment.is_full()
		_deal.text = "Vendido" if item["sold"] else "Mochila llena" if Game.equipment.is_full() else "Comprar\n%d" % item["price"]
	elif _uid != 0:
		id = Game.equipment.id_of(_uid)
		level = Game.equipment.level_of(_uid)
		_deal.disabled = false
		_deal.text = "¿Seguro?" if _armed == _uid else "Vender\n+%d" % Game.sell_price(_uid)
	if id == "":
		return
	var gear: Dictionary = GameData.GEAR[id]
	var rarity: Dictionary = GameData.RARITIES[gear["rarity"]]
	_title.text = "%s  ·  %s  ·  %s  ·  Nivel %d" % [gear["name"], rarity["name"], GameData.GEAR_SLOTS[gear["slot"]]["name"], level]
	_title.add_theme_color_override("font_color", rarity["color"])
	var own: Array[String] = []
	var stats := Equipment.stats_at(id, level)
	for stat: String in stats:
		own.append(CharacterPanel.stat_change(stat, float(stats[stat])))
	var changes: Array[String] = []
	var diff := Game.equipment.compare_new(id, level)
	for stat: String in diff:
		var tone: Color = IronTheme.BETTER if diff[stat] > 0.0 else IronTheme.WORSE
		changes.append("[color=#%s]%s[/color]" % [tone.to_html(false), CharacterPanel.stat_change(stat, diff[stat])])
	var no := ItemCard.owner_text(id) if Game.refusal(id) != "" else ""
	_about.text = "%s\n%s\n[color=#%s]%s[/color]" % [", ".join(own), "[color=#%s]%s[/color]" % [IronTheme.WORSE.to_html(false), no] if no != "" else
		"Puesto en vez de lo que llevas: %s" % (", ".join(changes) if not changes.is_empty() else "igual"), UITheme.TEXT_DIM.to_html(false), gear["desc"]]


func _list(parent: Control, text: String) -> VBoxContainer:
	var side := VBoxContainer.new()
	parent.add_child(side)
	side.add_child(_label(text, UITheme.FONT_SIZE_SMALL, UITheme.GLOW))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = LIST_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	return list


func _row(list: VBoxContainer, id: String, level: int, price: String, chosen: bool, dim: bool, what: Callable) -> void:
	var gear: Dictionary = GameData.GEAR[id]
	var color: Color = GameData.RARITIES[gear["rarity"]]["color"]
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 47)
	button.pressed.connect(what)
	var border := UITheme.GLOW if chosen else color.darkened(0.45)
	var base := Color(0.07, 0.06, 0.13, 0.9)
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, UITheme.box(base.lightened(0.08) if state == "hover" else base, 10, border, 3 if chosen else 1, 6))
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 12
	line.offset_right = -14
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(line)
	var name_label := _label("%s  ·  Nv %d" % [gear["name"], level], UITheme.FONT_SIZE_SMALL, color)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	line.add_child(_label(price, UITheme.FONT_SIZE_SMALL, COIN))
	if dim:
		line.modulate.a = 0.45
	list.add_child(button)


func _button(text: String, what: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 84)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(what)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
