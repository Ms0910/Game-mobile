class_name Hud
extends CanvasLayer
## Interfaz sobre el mundo 3D: esencia, carga, consejos, tienda, menú y avisos.
## Se adapta a la forma de la pantalla: en vertical (móvil) la tienda sale abajo; en
## horizontal (PC) la barra superior se centra y la tienda sale a la derecha.

signal reset_requested

## Ancho y alto máximo de la tienda en pantallas horizontales.
const SHOP_WIDTH_WIDE := 600.0
const SHOP_HEIGHT_WIDE := 660.0
## Alto de la tienda en pantallas verticales.
const SHOP_HEIGHT_TALL := 560.0

var joystick: TouchJoystick
## Giro de la cámara con el dedo (mitad derecha), clic derecho y rueda del ratón.
var camera_drag: CameraDrag

var _root: Control
var _margin: MarginContainer
var _esencia_label: Label
var _esencia_panel: Control
var _carry_label: Label
var _hint_label: Label
var _toast_label: Label
var _toast_tween: Tween
var _shop_panel: PanelContainer
var _shop_list: VBoxContainer
var _shop_rows: Array[Callable] = []
var _shop_key := ""
## Panel del Espejo: cambia pelo, piel, cejas, ojos, nariz, boca, barba y orejas.
var _style_panel: PanelContainer
var _style_rows: Array[Callable] = []
var _menu_panel: PanelContainer
var _menu_stats: Label
var _reset_button: Button
var _reset_armed := false
var _popup_overlay: ColorRect
var _popup_title: Label
var _popup_body: Label
var _menu_button: Button
var _last_esencia := -1.0
var _refresh_timer := 0.0
var _column: VBoxContainer
var _bar_spacers: Array[Control] = []
var _menu_close: Button
var _popup_ok: Button
## true con la disposición de pantalla ancha.
var _wide := false


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build()
	add_child(_root)

	joystick = TouchJoystick.new()
	_root.add_child(joystick)
	camera_drag = CameraDrag.new()
	_root.add_child(camera_drag)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)
	_apply_safe_area()

	var column := VBoxContainer.new()
	_column = column
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	_margin.add_child(column)

	_build_top_bar(column)

	_toast_label = _label("", UITheme.FONT_SIZE, UITheme.GLOW)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.9))
	_toast_label.add_theme_constant_override("outline_size", 8)
	_toast_label.modulate.a = 0.0
	column.add_child(_toast_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	_hint_label = _label("", UITheme.FONT_SIZE, UITheme.TEXT)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
	_hint_label.add_theme_constant_override("outline_size", 10)
	column.add_child(_hint_label)

	_build_shop(column)
	_build_style(column)
	_build_menu()
	_build_popup()

	joystick.blockers = [_shop_panel, _style_panel, _menu_panel, _menu_button, _popup_overlay]
	camera_drag.blockers = joystick.blockers
	_apply_layout()
	_root.get_viewport().size_changed.connect(_on_resized)


func _on_resized() -> void:
	_apply_safe_area()
	_apply_layout()


## Coloca la barra superior y la tienda según la forma de la pantalla.
func _apply_layout() -> void:
	var view := _root.get_viewport_rect().size
	var wide := view.x > view.y * 1.1
	if wide != _wide:
		_wide = wide
		for spacer in _bar_spacers:
			spacer.visible = wide
		_esencia_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_EXPAND_FILL
		_esencia_panel.custom_minimum_size.x = 360.0 if wide else 0.0
		for panel: PanelContainer in [_shop_panel, _style_panel]:
			if wide:
				panel.reparent(_root, false)
				# Debajo del menú y del aviso, que se dibujan encima.
				_root.move_child(panel, _margin.get_index() + 1)
				panel.custom_minimum_size = Vector2(SHOP_WIDTH_WIDE, 0)
				panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			else:
				panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
				panel.reparent(_column, false)
				panel.custom_minimum_size = Vector2(0, SHOP_HEIGHT_TALL)
	if wide:
		# A la derecha, bajo la barra superior; más baja si la ventana es pequeña.
		for panel: PanelContainer in [_shop_panel, _style_panel]:
			panel.offset_left = -SHOP_WIDTH_WIDE - 24.0
			panel.offset_right = -24.0
			panel.offset_top = 120.0
			panel.offset_bottom = 120.0 + minf(SHOP_HEIGHT_WIDE, view.y - 144.0)


func _apply_safe_area() -> void:
	var top := 20.0
	var bottom := 24.0
	var window_size := DisplayServer.window_get_size()
	if window_size.y > 0 and OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var ratio := _root.get_viewport_rect().size.y / float(window_size.y)
		top = maxf(top, safe.position.y * ratio + 8.0)
		bottom = maxf(bottom, (window_size.y - safe.end.y) * ratio + 8.0)
	_margin.add_theme_constant_override("margin_left", 18)
	_margin.add_theme_constant_override("margin_right", 18)
	_margin.add_theme_constant_override("margin_top", int(top))
	_margin.add_theme_constant_override("margin_bottom", int(bottom))


# --- Construcción -------------------------------------------------------------

func _build_top_bar(parent: Control) -> void:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 10)
	parent.add_child(bar)

	var carry_panel := PanelContainer.new()
	carry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carry_panel.custom_minimum_size = Vector2(170, 0)
	bar.add_child(carry_panel)
	var carry_box := VBoxContainer.new()
	carry_box.add_theme_constant_override("separation", 0)
	carry_panel.add_child(carry_box)
	carry_box.add_child(_label("Carga", UITheme.FONT_SIZE_SMALL - 2, GameData.ITEM_TYPES[0]["color"]))
	_carry_label = _label("0/8", UITheme.FONT_SIZE + 2)
	carry_box.add_child(_carry_label)

	var left_spacer := _bar_spacer()
	bar.add_child(left_spacer)

	var esencia_panel := PanelContainer.new()
	esencia_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esencia_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(esencia_panel)
	_esencia_panel = esencia_panel
	var esencia_box := HBoxContainer.new()
	esencia_box.alignment = BoxContainer.ALIGNMENT_CENTER
	esencia_box.add_theme_constant_override("separation", 14)
	esencia_panel.add_child(esencia_box)
	var gem := Panel.new()
	gem.custom_minimum_size = Vector2(26, 26)
	gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gem.add_theme_stylebox_override("panel", UITheme.box(Color("e9a8ff"), 4, Color("ffffff"), 2, 0))
	gem.rotation = deg_to_rad(45)
	gem.pivot_offset = Vector2(13, 13)
	esencia_box.add_child(gem)
	_esencia_label = _label("0", UITheme.FONT_SIZE_BIG + 6, Color("f3d9ff"))
	esencia_box.add_child(_esencia_label)
	bar.add_child(_bar_spacer())

	_menu_button = Button.new()
	_menu_button.text = "≡"
	_menu_button.custom_minimum_size = Vector2(76, 76)
	_menu_button.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_BIG)
	_menu_button.pressed.connect(_toggle_menu)
	bar.add_child(_menu_button)


func _build_shop(parent: Control) -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.visible = false
	_shop_panel.custom_minimum_size = Vector2(0, SHOP_HEIGHT_TALL)
	parent.add_child(_shop_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_shop_panel.add_child(box)
	var title := _label("Herbolaria", UITheme.FONT_SIZE_BIG, UITheme.ACCENT_LIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := _label("«Hierbas, runas y remedios para tu micelio»", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_shop_list = VBoxContainer.new()
	_shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_shop_list)
	var leave := _label("Sal del círculo para cerrar", UITheme.FONT_SIZE_SMALL - 2, UITheme.TEXT_DIM)
	leave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(leave)


## Panel del Espejo: una fila por rasgo con ◀ valor ▶. Cada cambio se ve al momento en
## el personaje (Game.appearance_changed) y se guarda.
func _build_style(parent: Control) -> void:
	_style_panel = PanelContainer.new()
	_style_panel.visible = false
	_style_panel.custom_minimum_size = Vector2(0, SHOP_HEIGHT_TALL)
	parent.add_child(_style_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_style_panel.add_child(box)
	var title := _label("Espejo", UITheme.FONT_SIZE_BIG, UITheme.ACCENT_LIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := _label("Cambia el aspecto de tu personaje", UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	# Las filas no caben todas en pantallas bajas: van en una lista que se desliza.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	scroll.add_child(rows)
	for row_def in [["pelo", "Peinado"], ["color_pelo", "Color del pelo"], ["color_piel", "Color de piel"],
			["cejas", "Cejas"], ["ojos", "Ojos"], ["color_ojos", "Color de ojos"], ["nariz", "Nariz"],
			["boca", "Boca"], ["barba", "Barba"], ["orejas", "Orejas"]]:
		var key: String = row_def[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		rows.add_child(row)
		var name_label := _label(row_def[1], UITheme.FONT_SIZE, UITheme.TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var prev := _arrow_button("◀")
		row.add_child(prev)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.visible = key.begins_with("color_")
		row.add_child(swatch)
		var value := _label("", UITheme.FONT_SIZE, UITheme.GLOW)
		value.custom_minimum_size = Vector2(170, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(value)
		var next := _arrow_button("▶")
		row.add_child(next)
		var refresh := func():
			value.text = Game.appearance_label(key)
			swatch.color = Game.appearance_color(key) if swatch.visible else Color.TRANSPARENT
		prev.pressed.connect(func():
			Game.cycle_appearance(key, -1)
			refresh.call())
		next.pressed.connect(func():
			Game.cycle_appearance(key, 1)
			refresh.call())
		_style_rows.append(refresh)
	Game.appearance_changed.connect(func():
		for refresh_row in _style_rows:
			refresh_row.call())
	var leave := _label("Sal del círculo para cerrar", UITheme.FONT_SIZE_SMALL - 2, UITheme.TEXT_DIM)
	leave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(leave)


func _arrow_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	# Sin foco: si no, Espacio (saltar) volvería a pulsarlo.
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72, 64)
	return button


## Hueco que centra la esencia en pantallas anchas (oculto en vertical).
func _bar_spacer() -> Control:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.visible = false
	_bar_spacers.append(spacer)
	return spacer


func _rebuild_shop() -> void:
	_shop_rows.clear()
	for child in _shop_list.get_children():
		child.queue_free()
	for id in GameData.UPGRADES:
		if not Game.is_upgrade_available(id):
			continue
		var def: Dictionary = GameData.UPGRADES[id]
		var card := PanelContainer.new()
		_shop_list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		var name_label := _label(def["name"], UITheme.FONT_SIZE, UITheme.ACCENT_LIGHT)
		info.add_child(name_label)
		var desc := _label(def["desc"], UITheme.FONT_SIZE_SMALL, UITheme.TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc)
		var level := _label("", UITheme.FONT_SIZE_SMALL, UITheme.GLOW)
		info.add_child(level)
		var buy := Button.new()
		# Sin foco: si no, Espacio (saltar) volvería a pulsar el último botón comprado.
		buy.focus_mode = Control.FOCUS_NONE
		buy.custom_minimum_size = Vector2(190, 84)
		buy.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL + 1)
		UITheme.style_buy_button(buy)
		buy.pressed.connect(func():
			if Game.buy_upgrade(id):
				_pop(card)
		)
		row.add_child(buy)
		_shop_rows.append(func():
			level.text = "Nivel %d/%d" % [Game.upgrade_levels[id], def["max"]]
			if Game.is_upgrade_maxed(id):
				buy.text = "Máximo"
				buy.disabled = true
			else:
				buy.text = "Mejorar\n%s esencia" % NumberFormat.format(Game.upgrade_cost(id))
				buy.disabled = not Game.can_buy_upgrade(id)
		)


func _build_menu() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.visible = false
	_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_menu_panel.custom_minimum_size = Vector2(560, 0)
	_menu_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_menu_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_menu_panel.add_child(box)
	var title := _label("Reino Micelial", UITheme.FONT_SIZE_BIG, UITheme.ACCENT_LIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_menu_stats = _label("", UITheme.FONT_SIZE_SMALL + 2)
	box.add_child(_menu_stats)
	_reset_button = Button.new()
	_reset_button.custom_minimum_size = Vector2(0, 70)
	_reset_button.text = "Reiniciar partida"
	_reset_button.pressed.connect(_on_reset_pressed)
	box.add_child(_reset_button)
	var close := Button.new()
	_menu_close = close
	close.custom_minimum_size = Vector2(0, 70)
	close.text = "Volver al bosque"
	UITheme.style_buy_button(close)
	close.pressed.connect(_toggle_menu)
	box.add_child(close)
	var version_text := "Prototipo 3D v%s" % ProjectSettings.get_setting("application/config/version", "0.2.0")
	if not Controls.uses_touch():
		version_text += "\nEspacio: saltar  ·  Rueda: acercar la cámara"
		version_text += "\nClic derecho o Q/E: girar la cámara"
		version_text += "\nEsc: menú  ·  F11: pantalla completa"
	var version := _label(version_text, UITheme.FONT_SIZE_SMALL - 3, UITheme.TEXT_DIM)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(version)


func _build_popup() -> void:
	_popup_overlay = ColorRect.new()
	_popup_overlay.color = Color(0, 0, 0, 0.55)
	_popup_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_popup_overlay.visible = false
	_root.add_child(_popup_overlay)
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
	box.add_child(_popup_title)
	_popup_body = _label("", UITheme.FONT_SIZE)
	_popup_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_popup_body)
	var ok := Button.new()
	_popup_ok = ok
	ok.text = "¡A trabajar!"
	ok.custom_minimum_size = Vector2(0, 72)
	UITheme.style_buy_button(ok)
	ok.pressed.connect(func(): _popup_overlay.visible = false)
	box.add_child(ok)


# --- API para el mundo --------------------------------------------------------

func set_shop_open(open: bool) -> void:
	if open == _shop_panel.visible:
		return
	_shop_panel.visible = open
	if open:
		_shop_key = ""
		_refresh_shop()


func set_style_open(open: bool) -> void:
	if open == _style_panel.visible:
		return
	_style_panel.visible = open
	if open:
		for row in _style_rows:
			row.call()


func is_style_open() -> bool:
	return _style_panel.visible


## true si en la disposición actual los paneles salen a la derecha (pantalla ancha).
func is_wide() -> bool:
	return _wide


func set_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.visible = text != "" and not _shop_panel.visible and not _style_panel.visible


func toast(text: String) -> void:
	_toast_label.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.8)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.6)


func show_popup(title: String, body: String) -> void:
	_popup_title.text = title
	_popup_body.text = body
	_popup_overlay.visible = true
	_focus_for_keys(_popup_ok)


func is_blocking_input() -> bool:
	return _popup_overlay.visible or _menu_panel.visible


# --- Actualización -----------------------------------------------------------

func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer < 0.1:
		return
	_refresh_timer = 0.0
	if Game.esencia > _last_esencia + 0.5 and _last_esencia >= 0.0:
		_pop(_esencia_panel)
	_last_esencia = Game.esencia
	_esencia_label.text = NumberFormat.format(Game.esencia)
	var full := not Game.can_carry_more()
	_carry_label.text = "%d/%d" % [Game.carried.size(), Game.carry_capacity()] + ("  ¡Lleno!" if full else "")
	_carry_label.add_theme_color_override("font_color", Color("ffb36b") if full else UITheme.TEXT)
	if _shop_panel.visible:
		_refresh_shop()
	if _menu_panel.visible:
		_menu_stats.text = "Esporas cosechadas: %d\nEsencia total: %s\nGólems: %d" % [
			Game.total_harvested, NumberFormat.format(Game.total_esencia), Game.golem_count()]


func _refresh_shop() -> void:
	var key := str(Game.golem_count() > 0)
	if key != _shop_key:
		_shop_key = key
		_rebuild_shop()
	for row in _shop_rows:
		row.call()


func _toggle_menu() -> void:
	_menu_panel.visible = not _menu_panel.visible
	if _menu_panel.visible:
		_focus_for_keys(_menu_close)
	_reset_armed = false
	_reset_button.text = "Reiniciar partida"


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = ("Toca" if Controls.uses_touch() else "Pulsa") + " otra vez para borrar todo"
		return
	_toggle_menu()
	reset_requested.emit()


# --- Teclado y mando (PC) -----------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Esc o Start: abre o cierra el menú (o cierra el aviso).
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if (event is InputEventKey and event.is_action_pressed("ui_cancel")) or start:
		if _popup_overlay.visible:
			_popup_overlay.visible = false
		else:
			_toggle_menu()
		get_viewport().set_input_as_handled()
	elif _is_fullscreen_key(event):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()


## F11 o Alt+Intro, solo en PC.
func _is_fullscreen_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or OS.has_feature("mobile"):
		return false
	return key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed)


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## Con teclado o mando, deja el foco en un botón para poder pulsarlo con Intro o A.
func _focus_for_keys(button: Button) -> void:
	if not Controls.uses_touch():
		button.grab_focus()


func _pop(node: Control) -> void:
	node.pivot_offset = node.size * 0.5
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * 1.08, 0.07)
	tween.tween_property(node, "scale", Vector2.ONE, 0.12)


func _label(text: String, font_size: int, color := UITheme.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
