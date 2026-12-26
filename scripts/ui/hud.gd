class_name Hud
extends CanvasLayer
## Interfaz sobre el mundo 3D: vida, barra de habilidades, consejos, Espejo, menú y avisos.

signal reset_requested
## Ha pulsado el botón de lo que tiene cerca (recoger, hablar o descansar).
signal action_requested

## Ancho del panel del Espejo.
const PANEL_WIDTH := 600.0
## Vida por debajo de la cual la barra se pone roja (parte del total).
const LOW_HEALTH := 0.3
## El marcador de arriba a la izquierda: el nombre, la espada de la vida y la hoja de la energía.
const LIFE_SIZE := Vector2(440, 104)
## Tamaño al que se ve el marcador (el de la barra de abajo, en ActionBar.SCALE), y lado del botón del menú.
const LIFE_SCALE := 0.75
const MENU_SIDE := 52.0
const LIFE_FULL := Color("3c8f3a")
const LIFE_LOW := Color("b02a22")
const ENERGY := Color("3a6fb8")
## Dónde va el botón de lo que se tiene cerca (partes de la pantalla): a un lado del personaje, que va en el centro y abajo.
const LOOT_AT := Vector2(0.70, 0.62)
## Avisos con menos de estos milisegundos entre ellos salen juntos.
const TOAST_TOGETHER := 250

## Giro de la cámara con clic derecho, y la rueda del ratón.
var camera_drag: CameraDrag

var _root: Control
var _margin: MarginContainer
var _health_bar: SwordBar
## La energía de los poderes, y su cifra.
var _energy_bar: SwordBar
var _energy_label: Label
var _health_label: Label
var _name_label: Label
## Destello rojo al recibir un golpe.
var _hurt: ColorRect
var _hurt_tween: Tween
var _hint_label: Label
var _mission_label: Label
## Nombre y vida del jefe, mientras se pelea con él.
var _boss: VBoxContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _loot_button: Button
var _toast_label: Label
var _toast_at := -10000
var _toast_tween: Tween
## Panel del Espejo: cambia el aspecto, dividido en ventanas (ver AppearanceEditor).
var _style_panel: PanelContainer
var _style_editor: AppearanceEditor
var _menu_panel: PanelContainer
var _menu_stats: Label
var _reset_button: Button
var _reset_armed := false
var _popup_overlay: ColorRect
var _popup_title: Label
var _popup_body: Label
var _menu_button: Button
## Ficha del personaje (equipo, atributos y mochila).
var _character: CharacterPanel
## Libro de poderes, con el que también se cambia la barra.
var _book: SpellBook
var _refresh_timer := 0.0
var _menu_close: Button
var _options: OptionsPanel
## Se ha llegado a las opciones desde el menú: al cerrarlas se vuelve a él.
var _from_menu := false
## Las habilidades, la experiencia y los accesos, abajo.
var _action_bar: ActionBar
## Conversación, y la tienda.
var _talk: TalkPanel
var _shop: ShopPanel
## Tela negra para ir de un sitio a otro.
var _black: ColorRect
var _black_tween: Tween
var _popup_ok: Button


func _ready() -> void:
	Controls.setup()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build()
	add_child(_root)

	_hurt = ColorRect.new()
	_hurt.color = Color(0.8, 0.08, 0.05, 0.0)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hurt)

	camera_drag = CameraDrag.new()
	_root.add_child(camera_drag)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, {"top": 20, "bottom": int(ActionBar.HEIGHT) + 6}.get(side, 18))
	_root.add_child(_margin)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	_margin.add_child(column)

	_build_top_bar(column)

	_mission_label = _label("", UITheme.FONT_SIZE_SMALL - 3, UITheme.TEXT)
	_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
	_mission_label.add_theme_constant_override("outline_size", 8)
	column.add_child(_mission_label)
	Game.mission_changed.connect(_refresh_mission)
	_refresh_mission()
	_build_boss(column)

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

	_loot_button = Button.new()
	_loot_button.visible = false
	_loot_button.focus_mode = Control.FOCUS_NONE
	_loot_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_loot_button.custom_minimum_size = Vector2(0, 60)
	_loot_button.pressed.connect(func(): action_requested.emit())
	_loot_button.anchor_left = LOOT_AT.x
	_loot_button.anchor_right = LOOT_AT.x
	_loot_button.anchor_top = LOOT_AT.y
	_loot_button.anchor_bottom = LOOT_AT.y
	_root.add_child(_loot_button)

	_hint_label = _label("", UITheme.FONT_SIZE_SMALL, UITheme.TEXT)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
	_hint_label.add_theme_constant_override("outline_size", 10)
	column.add_child(_hint_label)
	# Arriba: abajo taparía las piernas del personaje.
	column.move_child(_hint_label, spacer.get_index())

	_build_style()
	_character = CharacterPanel.new()
	_root.add_child(_character)
	_character.closed.connect(func(): _margin.visible = true)
	_book = SpellBook.new()
	_root.add_child(_book)
	_book.closed.connect(func(): _margin.visible = true)
	# Encima de la ficha y del libro, para pasar de una pantalla a otra, y debajo de lo demás.
	_action_bar = ActionBar.new()
	_action_bar.system_asked.connect(open_system)
	_root.add_child(_action_bar)
	_action_bar.core.picked.connect(_book.pick_slot)
	_build_life()
	_build_menu()
	_options = OptionsPanel.new()
	_root.add_child(_options)
	_options.closed.connect(func():
		_save_options()
		if _from_menu:
			_toggle_menu())
	_talk = TalkPanel.new()
	_root.add_child(_talk)
	_shop = ShopPanel.new()
	_root.add_child(_shop)
	_build_popup()
	_black = ColorRect.new()
	_black.color = Color(0.01, 0.01, 0.02, 0.0)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)

	camera_drag.blockers = [_talk, _shop, _style_panel, _menu_panel, _options, _menu_button, _loot_button,
		_character, _book, _popup_overlay]


# --- Construcción -------------------------------------------------------------

func _build_top_bar(parent: Control) -> void:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 10)
	parent.add_child(bar)

	# El sitio de la vida, que va aparte: ver _build_life.
	var room := Control.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.custom_minimum_size = LIFE_SIZE * LIFE_SCALE
	bar.add_child(room)

	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)

	_menu_button = Button.new()
	_menu_button.text = "≡"
	_menu_button.custom_minimum_size = Vector2.ONE * MENU_SIDE
	_menu_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_menu_button.add_theme_font_size_override("font_size", UITheme.FONT_SIZE)
	_menu_button.pressed.connect(_toggle_menu)
	bar.add_child(_menu_button)


## Arriba a la izquierda: el nombre, y debajo la vida, con forma de espada, y la energía. Se sigue viendo con la ficha abierta.
func _build_life() -> void:
	var life := Control.new()
	life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	life.position = Vector2(18, 12)
	life.size = LIFE_SIZE
	life.scale = Vector2.ONE * LIFE_SCALE
	_root.add_child(life)
	_health_bar = SwordBar.new(LIFE_FULL, 13.0)
	_health_bar.position = Vector2(0, 22)
	_health_bar.size = Vector2(LIFE_SIZE.x, 62)
	life.add_child(_health_bar)
	_energy_bar = SwordBar.new(ENERGY, 7.0, false)
	_energy_bar.position = Vector2(SwordBar.HILT + 10.0, 72)
	_energy_bar.size = Vector2(LIFE_SIZE.x - SwordBar.HILT - 70.0, 20)
	life.add_child(_energy_bar)
	# El nombre y la cifra, en el centro de la hoja.
	_name_label = IronTheme.label("", 20, IronTheme.GOLD, true)
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_health_label = IronTheme.label("", 16, IronTheme.TEXT, true)
	_energy_label = IronTheme.label("", 14, Color("cfe2ff"), true)
	for one: Array in [[_name_label, 8.0, 28.0], [_health_label, 40.0, 26.0], [_energy_label, 70.0, 24.0]]:
		var label: Label = one[0]
		label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.9))
		label.add_theme_constant_override("outline_size", 6)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = Vector2(SwordBar.HILT, one[1])
		label.size = Vector2(LIFE_SIZE.x - SwordBar.HILT - 20.0, one[2])
		life.add_child(label)
	Game.appearance_changed.connect(_refresh_name)
	_refresh_name()


## Panel del Espejo: las ventanas del editor de aspecto. Su alto es el del contenido.
## Cada cambio se ve al momento en el personaje (Game.appearance_changed) y se guarda.
func _build_style() -> void:
	# A la derecha, bajo la barra superior; el menú y los avisos se dibujan encima.
	_style_panel = ForgedPanel.new(24)
	_style_panel.theme = IronTheme.build()
	_style_panel.visible = false
	_style_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_style_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_style_panel.offset_left = -PANEL_WIDTH - 24.0
	_style_panel.offset_right = -24.0
	_style_panel.offset_top = 120.0
	_style_panel.offset_bottom = 120.0
	_root.add_child(_style_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_style_panel.add_child(box)
	var title := IronTheme.label("Espejo", 34, IronTheme.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var subtitle := IronTheme.label("Cambia el aspecto de tu personaje", 18, IronTheme.DIM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	_style_editor = AppearanceEditor.new()
	_style_editor.profile = Game.character
	_style_editor.changed.connect(func(_key): Game.notify_appearance_changed())
	box.add_child(_style_editor)
	Game.appearance_changed.connect(func():
		if _style_panel.visible:
			_style_editor.refresh())
	box.add_child(IronTheme.rule())
	var leave := IronTheme.label("Sal del círculo para cerrar", 17, IronTheme.DIM)
	leave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(leave)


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
	var options := Button.new()
	options.custom_minimum_size = Vector2(0, 70)
	options.text = "Opciones"
	options.pressed.connect(open_options)
	box.add_child(options)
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
	version_text += "\nClic izquierdo: atacar  ·  X: sacar o guardar el arma  ·  G: recoger, hablar y descansar"
	version_text += "\nV (mantener): bloquear, el guerrero  ·  Mayús: esquivar  ·  C: personaje  ·  H: poderes"
	version_text += "\nEspacio: saltar  ·  1 a 0: barra de habilidades  ·  Rueda: acercar la cámara"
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
	ok.text = "Continuar"
	ok.custom_minimum_size = Vector2(0, 72)
	UITheme.style_buy_button(ok)
	ok.pressed.connect(func(): _popup_overlay.visible = false)
	box.add_child(ok)


# --- API para el mundo --------------------------------------------------------

func set_style_open(open: bool) -> void:
	if open == _style_panel.visible:
		return
	_style_panel.visible = open
	if open:
		# Game.character se sustituye al crear o cargar una partida: se vuelve a enlazar.
		_style_editor.profile = Game.character
	else:
		# Los cambios del Espejo se guardan al salir de él, no en cada clic.
		Game.save_game()


func is_style_open() -> bool:
	return _style_panel.visible


## true si la ventana abierta del Espejo se ve mejor con el cuerpo entero que con la cara.
func style_shows_body() -> bool:
	return _style_editor.current_window() == "cuerpo"


## Parte de la pantalla que dejan libre la barra de arriba, la de habilidades y el panel del Espejo.
func style_free_rect() -> Rect2:
	var view := _root.get_viewport_rect().size
	var panel := _style_panel.get_global_rect()
	var top := _menu_button.get_global_rect().end.y + 12.0
	return Rect2(0.0, top, maxf(panel.position.x - 12.0, 100.0), maxf(view.y - ActionBar.HEIGHT - top, 100.0))


func set_hint(text: String) -> void:
	_hint_label.text = text
	_hint_label.visible = text != "" and not _style_panel.visible and not is_blocking_input()


## Botón de lo que se tiene al lado, un botín, alguien o una hoguera ("" = nada).
func set_action(title: String, color := Color.WHITE) -> void:
	_loot_button.visible = title != "" and not _style_panel.visible
	if not _loot_button.visible:
		return
	_loot_button.text = "[G] %s" % title
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		_loot_button.add_theme_color_override(state, color)


## `ward`: lo que aún para la égida, o lo que le proteja, y su color.
func set_health(health: float, full: float, ward := 0.0, tint := Color.WHITE) -> void:
	_health_bar.part = health / maxf(full, 1.0)
	_health_bar.color = LIFE_LOW if health < full * LOW_HEALTH else LIFE_FULL
	_health_label.text = "%d / %d" % [ceili(health), roundi(full)]
	if ward > 0.0:
		_health_label.text += "  +%d" % ceili(ward)
	_health_label.add_theme_color_override("font_color", IronTheme.TEXT if ward <= 0.0 else tint)


func set_energy(energy: float, full: float) -> void:
	_energy_bar.part = energy / maxf(full, 1.0)
	_energy_label.text = "%d / %d" % [floori(energy), roundi(full)]


func _refresh_mission() -> void:
	_mission_label.text = "%s: %s" % [Game.mission_data()["name"], Game.mission_text()]


func _build_boss(parent: Control) -> void:
	_boss = VBoxContainer.new()
	_boss.visible = false
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss.custom_minimum_size = Vector2(520, 0)
	_boss.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(_boss)
	_boss_name = _label("", UITheme.FONT_SIZE, Color("ff9a78"))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
	_boss_name.add_theme_constant_override("outline_size", 8)
	_boss.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	_boss_bar.max_value = 1.0
	_boss_bar.step = 0.001
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.custom_minimum_size = Vector2(0, 18)
	_boss_bar.add_theme_stylebox_override("background", UITheme.box(Color(0.05, 0.04, 0.1, 0.9), 8, Color("5a2a24"), 2, 0))
	_boss_bar.add_theme_stylebox_override("fill", UITheme.box(Color("d8442a"), 8, Color.TRANSPARENT, 0, 0))
	_boss.add_child(_boss_bar)


## Enseña la vida del jefe (`part`, de 0 a 1), o la quita con «».
func set_boss(boss_name: String, part := 0.0) -> void:
	_boss.visible = boss_name != ""
	if _boss.visible:
		_boss_name.text = boss_name
		_boss_bar.value = part


func _refresh_name() -> void:
	_name_label.text = Game.character.name


## Conversación: ver TalkPanel.open.
func talk(who: String, pages: Array, answers: Array) -> void:
	_talk.open(who, pages, answers)


func is_talking() -> bool:
	return _talk.visible


func talk_panel() -> TalkPanel:
	return _talk


func open_shop() -> void:
	_shop.open()


func shop_panel() -> ShopPanel:
	return _shop


## Funde a negro, hace `what` y vuelve.
func through_black(what: Callable) -> void:
	if _black_tween and _black_tween.is_running():
		return
	_black_tween = create_tween()
	_black_tween.tween_property(_black, "color:a", 1.0, 0.45)
	_black_tween.tween_callback(what)
	_black_tween.tween_interval(0.25)
	_black_tween.tween_property(_black, "color:a", 0.0, 0.7)


func is_black() -> bool:
	return _black.color.a > 0.4


func flash_hurt() -> void:
	if _hurt_tween:
		_hurt_tween.kill()
	_hurt.color.a = 0.22
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(_hurt, "color:a", 0.0, 0.35)


## Aviso. Los que llegan casi a la vez (derribar, cumplir la misión, subir de nivel) salen juntos, uno debajo de otro.
func toast(text: String) -> void:
	var now := Time.get_ticks_msec()
	var together := now - _toast_at < TOAST_TOGETHER and _toast_label.modulate.a > 0.0
	_toast_at = now
	_toast_label.text = _toast_label.text + "\n" + text if together else text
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
	_popup_ok.grab_focus()


func is_blocking_input() -> bool:
	return _popup_overlay.visible or _menu_panel.visible or _options.visible or _character.visible or _book.visible or _talk.visible or _shop.visible or is_black()


## Abre las opciones, en el sitio del menú. Al cerrarlas se vuelve a él, si se venía de ahí.
func open_options() -> void:
	_from_menu = _menu_panel.visible
	_menu_panel.visible = false
	_options.open()


## Abre la ficha del personaje, si no hay otra pantalla. Quita la barra de arriba, menos la vida, y cierra el Espejo (el mundo lo deja cerrado
## mientras esté abierta). `part`: ver CharacterPanel.open.
func open_character(part := "personaje") -> void:
	if is_blocking_input():
		return
	set_style_open(false)
	_margin.visible = false
	_character.open(part)


func close_character() -> void:
	_character.close()


func is_character_open() -> bool:
	return _character.visible


func character_panel() -> CharacterPanel:
	return _character


## Abre el libro de poderes, si no hay otra pantalla.
func open_book() -> void:
	if is_blocking_input():
		return
	set_style_open(false)
	_margin.visible = false
	_book.open()


func spell_book() -> SpellBook:
	return _book


func action_bar() -> ActionBar:
	return _action_bar


## La pantalla de un acceso de la barra (GameData.SYSTEMS): la abre, cambia a ella desde otra o, si ya estaba, la cierra. Con una
## conversación, la tienda o un aviso delante no hace nada.
func open_system(id: String) -> void:
	if not GameData.SYSTEMS[id]["ready"]:
		toast("%s: aún no está en el juego" % GameData.SYSTEMS[id]["name"])
		return
	var shown := _shown_system()
	if shown == "menu":
		_toggle_menu()
	elif shown == "opciones":
		_from_menu = false
		_options.close()
	elif shown == "hechizos":
		_book.close()
	elif shown != "":
		_character.close()
	if shown == id or is_blocking_input():
		return
	match id:
		"inventario", "personaje", "equipo": open_character(id)
		"hechizos": open_book()
		"misiones": _show_mission()
		"opciones": open_options()
		"menu": _toggle_menu()


## El acceso cuya pantalla está abierta ("" = ninguno).
func _shown_system() -> String:
	if _character.visible:
		return _character.view
	if _book.visible:
		return "hechizos"
	if _options.visible:
		return "opciones"
	return "menu" if _menu_panel.visible else ""


## La misión que se tiene entre manos, y lo que dará.
func _show_mission() -> void:
	var data := Game.mission_data()
	show_popup(data["name"], "%s\n\nRecompensa: %d de experiencia y %d monedas" % [Game.mission_text(), int(data["xp"]), Game.mission_coins(data)])


# --- Actualización -----------------------------------------------------------

func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer < 0.1:
		return
	_refresh_timer = 0.0
	_action_bar.mark(_shown_system())
	if _menu_panel.visible:
		var needed := Game.experience_needed()
		_menu_stats.text = "Personaje: %s, %s de nivel %d%s\nMonedas: %d\nEnemigos derribados: %d\nMisión: %s" % [Game.character.name, str(Game.class_data()["name"]).to_lower(), Game.level,
			" (experiencia: %d de %d)" % [Game.experience, needed] if needed > 0 else "", Game.coins, Game.victories, Game.mission_text()]


func _toggle_menu() -> void:
	if _options.visible:
		_options.close()
		return
	_menu_panel.visible = not _menu_panel.visible
	if _menu_panel.visible:
		_menu_close.grab_focus()
	_reset_armed = false
	_reset_button.text = "Reiniciar partida"


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "Pulsa otra vez para borrar todo"
		return
	_toggle_menu()
	reset_requested.emit()


# --- Teclado y mando ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Esc o Start: abre o cierra el menú (o cierra el aviso).
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if (event is InputEventKey and event.is_action_pressed("ui_cancel")) or start:
		if _popup_overlay.visible:
			_popup_overlay.visible = false
		elif _options.visible:
			_options.close()
		elif _shop.visible:
			_shop.close()
		elif _talk.visible:
			_talk.close()
		elif _character.visible and not _menu_panel.visible:
			_character.close()
		elif _book.visible and not _menu_panel.visible:
			_book.close()
		else:
			_toggle_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Controls.CHARACTER):
		if _character.visible:
			_character.close()
		else:
			_book.close()
			open_character()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Controls.BOOK):
		if _book.visible:
			_book.close()
		else:
			_character.close()
			open_book()
		get_viewport().set_input_as_handled()
	elif _is_fullscreen_key(event):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()


## F11 o Alt+Intro.
func _is_fullscreen_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed)


func _toggle_fullscreen() -> void:
	Settings.change("completa", not Settings.is_fullscreen())
	_options.refresh()
	_save_options()


func _save_options() -> void:
	if Game.save_enabled:
		Settings.save()


func _label(text: String, font_size: int, color := UITheme.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
