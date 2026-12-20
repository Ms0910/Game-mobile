extends Control
## Pantalla principal. La interfaz se construye por código para que sea fácil
## de modificar sin el editor y para que lea siempre del estado de «Game».

const MushroomButton := preload("res://scripts/mushroom_button.gd")
const Background := preload("res://scripts/background.gd")

const REFRESH_INTERVAL := 0.1
const FUTURE_ZONES := ["Pantano de Luciérnagas", "Gruta de Cristal", "Corazón del Bosque"]

var _margin: MarginContainer
var _resource_boxes: Dictionary = {}
var _resource_values: Dictionary = {}
var _resource_rates: Dictionary = {}
var _tap_info: Label
var _zone_title: Label
var _zone_percent: Label
var _zone_bar: ProgressBar
var _zone_hint: Label
var _tabs: TabContainer
var _lists: Dictionary = {}
var _row_updaters: Array[Callable] = []
var _structure_key := ""
var _refresh_timer := 0.0
var _float_layer: Control
var _popup_overlay: Control
var _popup_title: Label
var _popup_body: Label
var _popup_queue: Array[Array] = []
var _reset_armed := false


func _ready() -> void:
	theme = UITheme.build()

	var bg := Background.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	_apply_safe_area()

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_margin.add_child(column)

	_build_resource_bar(column)
	_build_tap_area(column)
	_build_zone_panel(column)
	_build_tabs(column)

	_float_layer = Control.new()
	_float_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_float_layer)

	_build_popup()

	Game.zone_completed.connect(_on_zone_completed)
	get_viewport().size_changed.connect(_apply_safe_area)

	_rebuild_lists()
	_refresh()

	var report: Dictionary = Game.take_offline_report()
	if not report.is_empty():
		_show_offline_report(report)


func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= REFRESH_INTERVAL:
		_refresh_timer = 0.0
		_refresh()
	var report: Dictionary = Game.take_offline_report()
	if not report.is_empty():
		_show_offline_report(report)


## Deja espacio para el notch y las barras del sistema en móviles.
func _apply_safe_area() -> void:
	var top := 24.0
	var bottom := 20.0
	var window_size := DisplayServer.window_get_size()
	if window_size.y > 0 and OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var ratio := get_viewport_rect().size.y / float(window_size.y)
		top = maxf(top, safe.position.y * ratio + 8.0)
		bottom = maxf(bottom, (window_size.y - safe.end.y) * ratio + 8.0)
	_margin.add_theme_constant_override("margin_left", 18)
	_margin.add_theme_constant_override("margin_right", 18)
	_margin.add_theme_constant_override("margin_top", int(top))
	_margin.add_theme_constant_override("margin_bottom", int(bottom))


# --- Construcción de la interfaz --------------------------------------------

func _build_resource_bar(parent: Control) -> void:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	for id in GameData.RESOURCES:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 0)
		row.add_child(box)
		var name_label := _label(GameData.resource_name(id), UITheme.FONT_SIZE_SMALL, GameData.RESOURCES[id]["color"])
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_label)
		var value := _label("0", UITheme.FONT_SIZE + 4)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(value)
		var rate := _label("", UITheme.FONT_SIZE_SMALL - 3, UITheme.TEXT_DIM)
		rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(rate)
		_resource_boxes[id] = box
		_resource_values[id] = value
		_resource_rates[id] = rate


func _build_tap_area(parent: Control) -> void:
	var mushroom := MushroomButton.new()
	mushroom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mushroom.tapped.connect(_on_mushroom_tapped.bind(mushroom))
	parent.add_child(mushroom)
	_tap_info = _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	_tap_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(_tap_info)


func _build_zone_panel(parent: Control) -> void:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	_zone_title = _label("", UITheme.FONT_SIZE, UITheme.ACCENT_LIGHT)
	_zone_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_zone_title)
	_zone_percent = _label("", UITheme.FONT_SIZE_SMALL, UITheme.GLOW)
	header.add_child(_zone_percent)
	_zone_bar = ProgressBar.new()
	_zone_bar.show_percentage = false
	_zone_bar.custom_minimum_size = Vector2(0, 22)
	box.add_child(_zone_bar)
	_zone_hint = _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	_zone_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_zone_hint)


func _build_tabs(parent: Control) -> void:
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	parent.add_child(_tabs)
	for tab_name in ["Hongos", "Gólems", "Zonas", "Herbolaria", "Más"]:
		var scroll := ScrollContainer.new()
		scroll.name = tab_name
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 10)
		scroll.add_child(list)
		_lists[tab_name] = list


func _build_popup() -> void:
	_popup_overlay = ColorRect.new()
	(_popup_overlay as ColorRect).color = Color(0, 0, 0, 0.6)
	_popup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_popup_overlay.visible = false
	add_child(_popup_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_popup_title = _label("", UITheme.FONT_SIZE_BIG, UITheme.ACCENT_LIGHT)
	_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_popup_title)
	_popup_body = _label("", UITheme.FONT_SIZE)
	_popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_popup_body)
	var ok := Button.new()
	ok.text = "¡Genial!"
	ok.custom_minimum_size = Vector2(0, 72)
	UITheme.style_buy_button(ok)
	ok.pressed.connect(_close_popup)
	box.add_child(ok)


# --- Listas de las pestañas -------------------------------------------------

## Cadena que cambia cuando hay que añadir o quitar filas (desbloqueos, compras).
func _compute_structure_key() -> String:
	var parts: PackedStringArray = []
	for id in GameData.MUSHROOMS:
		parts.append("m%d" % int(Game.is_mushroom_unlocked(id)))
	for id in GameData.GOLEMS:
		parts.append("g%d" % int(Game.is_golem_unlocked(id)))
	for id in GameData.UPGRADES:
		parts.append("u%d%d" % [int(Game.is_upgrade_available(id)), int(Game.upgrades[id])])
	for zone in GameData.ZONES:
		parts.append("z%d" % int(Game.zones_completed[zone["id"]]))
	return "".join(parts)


func _rebuild_lists() -> void:
	_structure_key = _compute_structure_key()
	_row_updaters.clear()
	for list: VBoxContainer in _lists.values():
		for child in list.get_children():
			child.queue_free()

	for id in GameData.MUSHROOMS:
		if Game.is_mushroom_unlocked(id):
			_add_mushroom_row(_lists["Hongos"], id)

	_add_golem_help(_lists["Gólems"])
	for id in GameData.GOLEMS:
		if Game.is_golem_unlocked(id):
			_add_golem_row(_lists["Gólems"], id)
	_add_locked_golem_hints(_lists["Gólems"])

	for zone in GameData.ZONES:
		_add_zone_row(_lists["Zonas"], zone)
	for zone_name in FUTURE_ZONES:
		var content := _make_card(_lists["Zonas"], zone_name, "Próximamente…")
		content.get_parent().modulate = Color(1, 1, 1, 0.45)

	# Primero las mejoras disponibles, luego las compradas.
	for id in GameData.UPGRADES:
		if Game.is_upgrade_available(id) and not Game.upgrades[id]:
			_add_upgrade_row(_lists["Herbolaria"], id)
	for id in GameData.UPGRADES:
		if Game.upgrades[id]:
			_add_upgrade_row(_lists["Herbolaria"], id)

	_add_more_tab(_lists["Más"])


func _add_mushroom_row(list: VBoxContainer, id: String) -> void:
	var def: Dictionary = GameData.MUSHROOMS[id]
	var content := _make_card(list, def["name"], def["desc"])
	var row := _side_by_side(content)
	var info := _label("", UITheme.FONT_SIZE_SMALL, UITheme.GLOW)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var buy := _buy_button()
	buy.pressed.connect(func(): Game.buy_mushroom(id); _refresh())
	row.add_child(buy)
	_row_updaters.append(func():
		info.text = "Tienes %d\n+%s esporas/s" % [Game.mushrooms[id], NumberFormat.format_rate(Game.get_mushroom_rate(id))]
		var cost := Game.get_mushroom_cost(id)
		buy.text = "Cultivar\n" + _cost_text(cost)
		buy.disabled = not Game.can_afford(cost)
	)


func _add_golem_help(list: VBoxContainer) -> void:
	var help := _label("Los gólems recolectan por defecto. Usa − y + para mandarlos a purificar la zona actual.", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(help)


func _add_golem_row(list: VBoxContainer, id: String) -> void:
	var def: Dictionary = GameData.GOLEMS[id]
	var content := _make_card(list, def["name"], def["desc"])
	var row := _side_by_side(content)
	var info := _label("", UITheme.FONT_SIZE_SMALL, UITheme.GLOW)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(info)
	var build := _buy_button()
	build.pressed.connect(func(): Game.build_golem(id); _refresh())
	row.add_child(build)

	var assign_label: Label = null
	if Game.is_golem_assignable(id):
		var assign_row := HBoxContainer.new()
		assign_row.add_theme_constant_override("separation", 8)
		content.add_child(assign_row)
		assign_label = _label("", UITheme.FONT_SIZE_SMALL)
		assign_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		assign_row.add_child(assign_label)
		for spec in [["−", -1], ["+", 1], ["Todos", 1000000], ["Nadie", -1000000]]:
			var b := Button.new()
			b.text = spec[0]
			b.custom_minimum_size = Vector2(64 if spec[0].length() == 1 else 96, 60)
			var amount: int = spec[1]
			b.pressed.connect(func(): Game.assign_purifying(id, amount); _refresh())
			assign_row.add_child(b)

	_row_updaters.append(func():
		var lines: PackedStringArray = []
		if def.has("fabricates"):
			var target_name: String = GameData.GOLEMS[def["fabricates"]]["name"]
			var per_min: float = Game.golems[id] * def["fabricate_rate"] * Game.get_global_mult() * 60.0
			lines.append("Tienes %d · fabrica %s %s/min" % [Game.golems[id], NumberFormat.format_rate(per_min), target_name.to_lower()])
		else:
			lines.append("Tienes %d · recolectando %d" % [Game.golems[id], Game.get_golems_gathering(id)])
			var gather_parts: PackedStringArray = []
			for res in def["gather"]:
				gather_parts.append("+%s %s" % [NumberFormat.format_rate(def["gather"][res]), GameData.resource_name(res).to_lower()])
			lines.append("Cada uno: %s/s · purifica %s/s" % [", ".join(gather_parts), NumberFormat.format_rate(def["purify"])])
		info.text = "\n".join(lines)
		if assign_label:
			assign_label.text = "Purificando: %d" % Game.golems_purifying[id]
		var cost := Game.get_golem_cost(id)
		build.text = "Crear\n" + _cost_text(cost)
		build.disabled = not Game.can_afford(cost)
	)


func _add_locked_golem_hints(list: VBoxContainer) -> void:
	for id in GameData.GOLEMS:
		if Game.is_golem_unlocked(id):
			continue
		var def: Dictionary = GameData.GOLEMS[id]
		var hint := "Bloqueado."
		if def.has("unlock_zone"):
			hint = "Se desbloquea al purificar: %s." % GameData.ZONES[GameData.zone_index(def["unlock_zone"])]["name"]
		elif def.has("unlock_upgrade"):
			hint = "Se desbloquea con la mejora: %s." % GameData.UPGRADES[def["unlock_upgrade"]]["name"]
		var content := _make_card(list, "??? " + def["name"], hint)
		content.get_parent().modulate = Color(1, 1, 1, 0.5)


func _add_zone_row(list: VBoxContainer, zone: Dictionary) -> void:
	var zone_id: String = zone["id"]
	var accessible := Game.is_zone_accessible(zone_id)
	var title: String = zone["name"] if accessible else "??? " + zone["name"]
	var content := _make_card(list, title, zone["desc"])
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	bar.max_value = zone["blight"]
	content.add_child(bar)
	var status := _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(status)
	if not accessible:
		content.get_parent().modulate = Color(1, 1, 1, 0.5)
	_row_updaters.append(func():
		bar.value = Game.zone_progress[zone_id]
		if Game.zones_completed[zone_id]:
			status.text = "Purificada. " + zone["unlock_text"]
		elif accessible:
			status.text = "Marchitez restante: %s · Recompensa: %s\n%s" % [
				NumberFormat.format(zone["blight"] - Game.zone_progress[zone_id]),
				_cost_text(zone["reward"]), zone["unlock_text"]]
		else:
			status.text = "Purifica la zona anterior para llegar aquí."
	)


func _add_upgrade_row(list: VBoxContainer, id: String) -> void:
	var def: Dictionary = GameData.UPGRADES[id]
	var content := _make_card(list, def["name"], def["desc"])
	var row := _side_by_side(content)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var buy := _buy_button()
	row.add_child(buy)
	if Game.upgrades[id]:
		buy.text = "Comprada"
		buy.disabled = true
		content.get_parent().modulate = Color(1, 1, 1, 0.55)
		return
	buy.pressed.connect(func(): Game.buy_upgrade(id); _refresh())
	_row_updaters.append(func():
		var cost := Game.get_upgrade_cost(id)
		buy.text = "Comprar\n" + _cost_text(cost)
		buy.disabled = not Game.can_afford(cost)
	)


func _add_more_tab(list: VBoxContainer) -> void:
	var stats := _make_card(list, "Estadísticas", "")
	var stats_label := _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT)
	stats.add_child(stats_label)
	_row_updaters.append(func():
		var total_golems := 0
		for id in Game.golems:
			total_golems += Game.golems[id]
		stats_label.text = "Toques: %d\nEsporas totales: %s\nGólems: %d" % [
			Game.total_taps, NumberFormat.format(Game.total_esporas_earned), total_golems]
	)

	var reset_card := _make_card(list, "Reiniciar partida", "Borra todo el progreso. No se puede deshacer.")
	var reset := Button.new()
	reset.custom_minimum_size = Vector2(0, 64)
	reset.text = "Reiniciar"
	reset.pressed.connect(func():
		if not _reset_armed:
			_reset_armed = true
			reset.text = "Toca otra vez para confirmar"
			return
		_reset_armed = false
		Game.delete_save()
		_rebuild_lists()
		_refresh()
	)
	reset_card.add_child(reset)
	_reset_armed = false

	var about := _label("Reino Micelial · prototipo v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0"), UITheme.FONT_SIZE_SMALL - 2, UITheme.TEXT_DIM)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(about)


# --- Actualización ----------------------------------------------------------

func _refresh() -> void:
	if _compute_structure_key() != _structure_key:
		_rebuild_lists()

	var rates := Game.get_resource_rates()
	for id in GameData.RESOURCES:
		var amount: float = Game.resources[id]
		var rate: float = rates.get(id, 0.0)
		_resource_boxes[id].visible = id == "esporas" or amount > 0.0 or rate > 0.0
		_resource_values[id].text = NumberFormat.format(amount)
		_resource_rates[id].text = ("+%s/s" % NumberFormat.format_rate(rate)) if rate > 0.0 else ""

	_tap_info.text = "Toca el hongo: +%s esporas" % NumberFormat.format_rate(Game.get_tap_value())

	var zone := Game.get_active_zone()
	if zone.is_empty():
		_zone_title.text = "¡El bosque está purificado!"
		_zone_percent.text = "100%"
		_zone_bar.max_value = 1.0
		_zone_bar.value = 1.0
		_zone_hint.text = "Has completado el prototipo. Más zonas en la próxima versión."
	else:
		var progress: float = Game.zone_progress[zone["id"]]
		_zone_title.text = zone["name"]
		_zone_bar.max_value = zone["blight"]
		_zone_bar.value = progress
		_zone_percent.text = "%d%% purificado" % int(floorf(progress / zone["blight"] * 100.0))
		var purify_rate := Game.get_purify_rate()
		if purify_rate > 0.0:
			var remaining: float = (zone["blight"] - progress) / purify_rate
			_zone_hint.text = "Purificando %s/s · termina en %s" % [NumberFormat.format_rate(purify_rate), NumberFormat.format_duration(remaining)]
		elif Game.golems["musgo"] == 0:
			_zone_hint.text = "Crea gólems en la pestaña Gólems para purificar la Marchitez."
		else:
			_zone_hint.text = "Manda gólems a purificar desde la pestaña Gólems."

	for updater in _row_updaters:
		updater.call()


# --- Eventos ----------------------------------------------------------------

func _on_mushroom_tapped(at_position: Vector2, mushroom: Control) -> void:
	var amount := Game.tap()
	_spawn_floating_text("+" + NumberFormat.format_rate(amount), mushroom.global_position + at_position)
	_refresh()


func _spawn_floating_text(text: String, at: Vector2) -> void:
	var label := _label(text, UITheme.FONT_SIZE_BIG, UITheme.GLOW)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 6)
	_float_layer.add_child(label)
	label.position = at - Vector2(30, 40) + Vector2(randf_range(-20, 20), 0)
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 110.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


func _on_zone_completed(zone_id: String) -> void:
	var zone: Dictionary = GameData.ZONES[GameData.zone_index(zone_id)]
	_queue_popup("¡%s purificado!" % zone["name"], "La Marchitez retrocede.\nRecompensa: %s\n\n%s" % [_cost_text(zone["reward"]), zone["unlock_text"]])


func _show_offline_report(report: Dictionary) -> void:
	var lines: PackedStringArray = []
	for id in report["gains"]:
		lines.append("+%s %s" % [NumberFormat.format(report["gains"][id]), GameData.resource_name(id).to_lower()])
	if report.get("golems", 0) > 0:
		lines.append("+%d gólems fabricados" % report["golems"])
	if lines.is_empty():
		lines.append("Tu red descansó, pero aún no produce nada.")
	_queue_popup("Mientras no estabas…", "Tu micelio trabajó durante %s:\n\n%s" % [NumberFormat.format_duration(report["seconds"]), "\n".join(lines)])


func _queue_popup(title: String, body: String) -> void:
	_popup_queue.append([title, body])
	if not _popup_overlay.visible:
		_show_next_popup()


func _show_next_popup() -> void:
	if _popup_queue.is_empty():
		_popup_overlay.visible = false
		return
	var entry: Array = _popup_queue.pop_front()
	_popup_title.text = entry[0]
	_popup_body.text = entry[1]
	_popup_overlay.visible = true


func _close_popup() -> void:
	_show_next_popup()


# --- Utilidades -------------------------------------------------------------

func _label(text: String, font_size: int, color := UITheme.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## Crea una tarjeta con título y descripción; devuelve su contenedor interior.
func _make_card(list: VBoxContainer, title: String, desc: String) -> VBoxContainer:
	var card := PanelContainer.new()
	list.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	card.add_child(content)
	content.add_child(_label(title, UITheme.FONT_SIZE, UITheme.ACCENT_LIGHT))
	if desc != "":
		var d := _label(desc, UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(d)
	return content


func _side_by_side(content: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	content.add_child(row)
	return row


func _buy_button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(230, 76)
	b.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL)
	UITheme.style_buy_button(b)
	return b


func _cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in cost:
		parts.append("%s %s" % [NumberFormat.format(cost[id]), GameData.resource_name(id).to_lower()])
	return ", ".join(parts)
