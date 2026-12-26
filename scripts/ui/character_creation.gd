class_name CharacterCreation
extends Node3D
## Pantalla de creación de personaje, en dos pasos: la clase (ClassPage) y el aspecto (AppearanceEditor). El nombre y el botón de empezar
## están siempre a la vista. El personaje se ve al lado, de pie en un claro del bosque (CreationStage), con el equipo y el arma de la clase
## que se elija.
##
## Se edita un borrador (una copia de Game.character), no la partida: solo al pulsar «Comenzar» pasa a Game.create_character, que lo
## guarda en disco. Si se cierra el juego antes, no queda un personaje a medias.
##
## La cámara encuadra al personaje en la parte de la pantalla que deja libre el panel, a la izquierda.

## Lo que mide el panel (la interfaz mide como poco 1600×900), y lo que se separa todo del borde.
const PANEL := Vector2(664, 868)
const MARGIN := 16.0
const STEPS := {"clase": "1 · Clase", "aspecto": "2 · Aspecto"}
## Encuadres: «size» es la altura (metros) que debe llenar el personaje en la zona libre,
## «width» su ancho en proporción a esa altura, «height» la altura del punto al que se
## mira (sobre los pies; en la cara, sobre el centro de la lámina de la cara, para que
## entre el pelo).
const FRAMES := {
	"cara": {"size": HeroModel.FACE_VIEW.y, "width": HeroModel.FACE_VIEW.x / HeroModel.FACE_VIEW.y,
		"height": HeroModel.FACE_VIEW_ABOVE},
	"cuerpo": {"size": HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 1.24, "width": 0.62,
		"height": HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 0.50},
}
## Encuadre que se pone al abrir cada ventana del aspecto.
const WINDOW_FRAMES := {"cuerpo": "cuerpo", "piel": "cara", "pelo": "cara", "ojos": "cara", "cara": "cara", "marcas": "cuerpo"}
## Parte de la zona libre que llena el encuadre.
const FRAME_FILL := 0.94
## Dirección de la cámara desde el personaje: delante (el modelo mira a -Z) y algo arriba.
const CAMERA_DIR := Vector3(0.0, 0.12, -1.0)
const CAMERA_FOV := 34.0
const CAMERA_SMOOTH := 7.0
## Giro inicial (de tres cuartos) y velocidad de giro al arrastrar o con Q/E y el mando.
const START_YAW := 0.35
const DRAG_TURN := 0.012
const KEY_TURN := 2.6
## Lo que dura el salto de celebración antes de pasar al bosque, y el fundido.
const CELEBRATE_TIME := 1.1
const FADE_TIME := 0.35

## Lo que se está editando; pasa a Game al pulsar «Comenzar».
var draft: CharacterProfile
var hero: HeroModel
var editor: AppearanceEditor

var _stage: CreationStage
var _camera: Camera3D
var _yaw := START_YAW
var _frame := "cuerpo"
var _step := ""
var _leaving := false
var _name_touched := false
var _dragging := false
var _rng := RandomNumberGenerator.new()

var _root: Control
var _panel: ForgedPanel
var _title_box: VBoxContainer
var _plate: VBoxContainer
var _plate_name: Label
var _plate_class: Label
var _tabs := {}
var _pages := {}
var _classes: ClassPage
var _name_edit: LineEdit
var _name_status: Label
var _start_button: Button
var _frame_button: Button
var _fade: ColorRect


func _ready() -> void:
	Controls.setup()
	_rng.randomize()
	draft = Game.character.duplicate_profile()
	_stage = CreationStage.new()
	add_child(_stage)
	hero = _stage.hero
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_camera)
	_camera.make_current()
	add_child(Music.new())
	_build_ui()
	_name_edit.text = draft.name
	_stage.apply_look(draft)
	_stage.pivot.rotation.y = _yaw
	choose_class(draft.hero_class)
	open_step("clase")
	_update_name_status()
	# Los contenedores aún no han colocado nada: el encuadre bueno, en cuanto lo hagan.
	_update_camera(0.0, true)
	_reframe.call_deferred()
	# Se puede escribir el nombre nada más entrar.
	_name_edit.grab_focus()
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 0.0, FADE_TIME)


func _reframe() -> void:
	await get_tree().process_frame
	_update_camera(0.0, true)


func _process(delta: float) -> void:
	if not _is_typing():
		_yaw -= Controls.camera_vector().x * KEY_TURN * delta
	_stage.pivot.rotation.y = lerp_angle(_stage.pivot.rotation.y, _yaw, minf(1.0, delta * 10.0))
	_stage.tick(delta, _camera.global_position)
	_update_camera(delta)


# --- API (la usan los botones y las pruebas) --------------------------------------

## Pone el nombre como si se escribiera en el campo.
func set_player_name(text: String) -> void:
	_name_edit.text = text
	_on_name_changed(text)


## Elige la clase: el personaje se viste y se arma como empezará, y lo enseña. Devuelve false si no existe.
func choose_class(who: String) -> bool:
	if _leaving or not GameData.CLASSES.has(who):
		return false
	draft.hero_class = who
	_classes.show_class(who)
	_stage.wear(who)
	_stage.present()
	_plate_class.text = GameData.CLASSES[who]["name"]
	_plate_class.add_theme_color_override("font_color", GameData.CLASSES[who]["color"])
	return true


## Pasa a un paso (STEPS). En el de la clase tiene el arma en la mano; en el del aspecto la guarda, para que se le vea bien.
func open_step(step: String) -> void:
	if step == _step or not STEPS.has(step):
		return
	_step = step
	for one: String in STEPS:
		(_pages[one] as Control).visible = one == step
		(_tabs[one] as Button).set_pressed_no_signal(one == step)
	_stage.hold(step == "clase")
	set_frame("cuerpo" if step == "clase" else WINDOW_FRAMES[editor.current_window()])


func current_step() -> String:
	return _step


## Guarda el personaje y pasa al bosque. Devuelve false si el nombre no vale.
func start_adventure() -> bool:
	if _leaving:
		return false
	_name_touched = true
	draft.name = CharacterProfile.sanitize_name(_name_edit.text)
	if not CharacterProfile.is_valid_name(draft.name) or not Game.create_character(draft):
		_update_name_status()
		_name_edit.grab_focus()
		return false
	_leaving = true
	_name_edit.editable = false
	_start_button.disabled = true
	_name_edit.release_focus()
	set_frame("cuerpo")
	_stage.celebrate()
	var tween := create_tween()
	tween.tween_interval(CELEBRATE_TIME)
	tween.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	tween.tween_callback(func(): get_tree().change_scene_to_file(Scenes.WORLD))
	return true


## Aspecto al azar (el nombre y la clase no se tocan).
func randomize_look() -> void:
	draft.randomize_appearance(_rng)
	editor.refresh()
	_stage.apply_look(draft)


func set_frame(frame: String) -> void:
	_frame = frame
	_frame_button.text = "Ver cuerpo entero" if frame == "cara" else "Ver la cara"


# --- Cámara -------------------------------------------------------------------------

## Coloca la cámara para que el encuadre elegido llene la zona libre de la pantalla.
## La cámara mira siempre en la misma dirección y se desplaza de lado (o arriba y abajo)
## para que el personaje quede en el centro de esa zona, no en el de la pantalla.
func _update_camera(delta: float, instant := false) -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var free := _free_rect(view)
	var frame: Dictionary = FRAMES[_frame]
	var focus := _stage.global_position + Vector3(0, frame["height"], 0)
	if _frame == "cara":
		focus = _stage.face() + Vector3(0, frame["height"], 0)
	var half_tan := tan(deg_to_rad(_camera.fov) * 0.5)
	var aspect := view.x / view.y
	var size: float = frame["size"]
	# Distancia para que quepa de alto y de ancho en la zona libre.
	var distance := size / (2.0 * half_tan * FRAME_FILL * free.size.y / view.y)
	distance = maxf(distance, size * frame["width"] / (2.0 * half_tan * aspect * FRAME_FILL * free.size.x / view.x))
	var visible_height := 2.0 * distance * half_tan
	var center := free.get_center() / view
	var forward := -CAMERA_DIR.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	var target := focus - forward * distance \
		+ right * (0.5 - center.x) * visible_height * aspect \
		- up * (0.5 - center.y) * visible_height
	var k := 1.0 if instant else minf(1.0, delta * CAMERA_SMOOTH)
	_camera.global_position = _camera.global_position.lerp(target, k)
	_camera.look_at(_camera.global_position + forward, Vector3.UP)


## Parte de la pantalla donde se ve al personaje: lo que no tapan el panel, el título ni la placa del nombre.
func _free_rect(_view: Vector2) -> Rect2:
	var top := _title_box.get_global_rect().end.y + 4.0
	return Rect2(0.0, top, maxf(_panel.get_global_rect().position.x - MARGIN, 100.0), maxf(_plate.get_global_rect().position.y - 8.0 - top, 100.0))


# --- Interfaz -----------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = IronTheme.build()
	layer.add_child(_root)

	_title_box = _caption(true)
	_title_box.add_child(IronTheme.label("Crea tu personaje", 46, IronTheme.GOLD, true))
	_title_box.add_child(IronTheme.label("Elige quién serás en el Reino Micelial", 20, IronTheme.TEXT))
	_plate = _caption(false)
	_plate_name = IronTheme.label("", 34, IronTheme.TEXT, true)
	_plate_class = IronTheme.label("", 22, IronTheme.GOLD, true)
	_plate.add_child(_plate_name)
	_plate.add_child(_plate_class)
	_plate.add_child(IronTheme.label("Arrastra o usa Q/E para girarlo  ·  rueda para acercar", 17, IronTheme.DIM.lightened(0.25)))
	# Contorno oscuro: van encima del bosque y tienen que leerse sobre cualquier color.
	for label: Label in _title_box.get_children() + _plate.get_children():
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.9))
		label.add_theme_constant_override("outline_size", 8)

	_panel = ForgedPanel.new(24)
	_panel.custom_minimum_size = PANEL
	_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_left = -MARGIN
	_panel.offset_right = -MARGIN
	_root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	_panel.add_child(box)
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 8)
	box.add_child(steps)
	var group := ButtonGroup.new()
	for step: String in STEPS:
		var tab := AppearanceEditor.tab_button(STEPS[step], 46.0, 22)
		tab.button_group = group
		tab.pressed.connect(open_step.bind(step))
		steps.add_child(tab)
		_tabs[step] = tab
	_classes = ClassPage.new()
	_classes.chosen.connect(choose_class)
	_pages["clase"] = _classes
	_pages["aspecto"] = _build_look()
	for step: String in STEPS:
		(_pages[step] as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(_pages[step])
	_build_foot(box)
	set_frame(_frame)

	# Negro encima de todo para entrar y salir con un fundido.
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.05, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


## Letreros centrados sobre el personaje, arriba o abajo de lo que deja libre el panel.
func _caption(top: bool) -> VBoxContainer:
	var one := VBoxContainer.new()
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	one.add_theme_constant_override("separation", -2)
	one.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
	one.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
	one.offset_right = -PANEL.x - MARGIN * 2.0
	one.offset_top = MARGIN if top else -MARGIN
	one.offset_bottom = one.offset_top
	_root.add_child(one)
	return one


func _build_look() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 16)
	editor = AppearanceEditor.new(true)
	editor.profile = draft
	editor.changed.connect(func(_key): _stage.apply_look(draft))
	editor.window_opened.connect(func(id: String): set_frame(WINDOW_FRAMES[id]))
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(editor)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	page.add_child(tools)
	tools.add_child(_button("Aspecto al azar", randomize_look))
	_frame_button = _button("", func(): set_frame("cuerpo" if _frame == "cara" else "cara"))
	tools.add_child(_frame_button)
	return page


## El nombre y el botón de empezar, siempre al pie del panel.
func _build_foot(box: VBoxContainer) -> void:
	box.add_child(IronTheme.rule())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var title := IronTheme.label("Nombre", 20, IronTheme.GOLD, true)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Escribe un nombre"
	_name_edit.max_length = CharacterProfile.NAME_MAX
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.size_flags_stretch_ratio = 3.0
	_name_edit.custom_minimum_size.y = 46.0
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(_on_name_submitted)
	row.add_child(_name_edit)
	row.add_child(_button("Al azar", func(): set_player_name(CharacterProfile.random_name(_rng))))
	_name_status = IronTheme.label("", 16, IronTheme.DIM)
	_name_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name_status)
	_start_button = _button("Comenzar la aventura", func(): start_adventure())
	_start_button.custom_minimum_size.y = 56.0
	_start_button.add_theme_font_size_override("font_size", 25)
	_start_button.add_theme_stylebox_override("normal", IronTheme.bevel(Color("6a3a1a"), IronTheme.GOLD.darkened(0.25)))
	_start_button.add_theme_stylebox_override("hover", IronTheme.bevel(Color("8a4c22"), IronTheme.GOLD))
	box.add_child(_start_button)


func _on_name_changed(_text: String) -> void:
	_name_touched = true
	_update_name_status()


## Intro: empieza, si el nombre vale.
func _on_name_submitted(_text: String) -> void:
	if not CharacterProfile.is_valid_name(_name_edit.text):
		_name_edit.release_focus()
		return
	start_adventure()


func _update_name_status() -> void:
	var clean := CharacterProfile.sanitize_name(_name_edit.text)
	var error := CharacterProfile.name_error(_name_edit.text)
	var wrong := error != "" and _name_touched and clean != ""
	_name_status.text = ""
	if error != "":
		_name_status.text = error if wrong else "Entre %d y %d letras. Es lo único que falta para empezar." % [CharacterProfile.NAME_MIN, CharacterProfile.NAME_MAX]
	_name_status.add_theme_color_override("font_color", IronTheme.WORSE if wrong else IronTheme.DIM)
	_plate_name.text = clean if clean != "" else "Sin nombre"
	_plate_name.modulate.a = 1.0 if clean != "" else 0.55
	_start_button.disabled = error != "" or _leaving
	_start_button.text = "Comenzar la aventura" if error == "" else "Falta el nombre para empezar"


func _is_typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


# --- Girar al personaje y acercar la cámara -----------------------------------------------

## Arrastrar fuera del panel gira al personaje; la rueda cambia entre cara y cuerpo.
func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed and not _over_panel(button.position)
		elif button.pressed and not _over_panel(button.position):
			if button.button_index == MOUSE_BUTTON_WHEEL_UP:
				set_frame("cara")
			elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				set_frame("cuerpo")
	elif event is InputEventMouseMotion and _dragging:
		_yaw += event.relative.x * DRAG_TURN


func _over_panel(pos: Vector2) -> bool:
	return _panel.get_global_rect().has_point(pos)


func _button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 46.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(on_press)
	return button
