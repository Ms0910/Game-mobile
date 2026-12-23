class_name CharacterCreation
extends Node3D
## Pantalla de creación de personaje: nombre y aspecto, con el personaje en 3D. El panel
## está dividido en ventanas (Nombre, Cuerpo, Pelo, Ojos y Cara; ver AppearanceEditor).
##
## Se edita un borrador (una copia de Game.character), no la partida: solo al pulsar
## «Comenzar» pasa a Game.create_character, que lo guarda en disco. Si se cierra el juego
## antes, no queda un personaje a medias.
##
## El personaje se dibuja en la misma escena 3D que la interfaz (sin SubViewport, que
## costaría otra pasada de dibujo), y la cámara lo encuadra en la parte de la pantalla
## que deja libre el panel: a la izquierda en pantallas anchas (PC) o arriba en
## verticales (móvil).

## Ancho del panel en pantallas anchas. El alto es siempre el de su contenido.
const PANEL_WIDTH_WIDE := 620.0
const MARGIN := 24.0
## Encuadres: «size» es la altura (metros) que debe llenar el personaje en la zona libre,
## «width» su ancho en proporción a esa altura, «height» la altura del punto al que se
## mira (sobre los pies; en la cara, sobre el centro de la lámina de la cara, para que
## entre el pelo).
const FRAMES := {
	"cara": {"size": HeroModel.FACE_VIEW.y, "width": HeroModel.FACE_VIEW.x / HeroModel.FACE_VIEW.y,
		"height": HeroModel.FACE_VIEW_ABOVE},
	"cuerpo": {"size": HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 1.12, "width": 0.55,
		"height": HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 0.5},
}
## Encuadre que se pone al abrir cada ventana (el del nombre no cambia el que haya).
const WINDOW_FRAMES := {"cuerpo": "cuerpo", "piel": "cara", "pelo": "cara", "ojos": "cara", "cara": "cara", "marcas": "cuerpo"}
## Parte de la zona libre que llena el encuadre.
const FRAME_FILL := 0.88
## Dirección de la cámara desde el personaje: delante (el modelo mira a -Z) y algo arriba.
const CAMERA_DIR := Vector3(0.0, 0.2, -1.0)
const CAMERA_FOV := 36.0
const CAMERA_SMOOTH := 7.0
## Giro inicial (de tres cuartos) y velocidad de giro al arrastrar o con Q/E y el mando.
const START_YAW := 0.35
const DRAG_TURN := 0.012
const KEY_TURN := 2.6
## Lo que dura el salto de celebración antes de pasar al bosque, y el fundido.
const CELEBRATE_TIME := 1.1
const FADE_TIME := 0.35
const ERROR_COLOR := Color("ffb36b")

## Lo que se está editando; pasa a Game al pulsar «Comenzar».
var draft: CharacterProfile
var hero: HeroModel
var editor: AppearanceEditor

var _spirit: SpiritModel
var _pivot: Node3D
var _camera: Camera3D
var _yaw := START_YAW
var _frame := "cara"
var _wide := false
var _leaving := false
var _name_touched := false
var _drag_index := -1
var _rng := RandomNumberGenerator.new()

var _root: Control
var _panel: PanelContainer
var _title_box: VBoxContainer
var _name_edit: LineEdit
var _name_status: Label
var _start_button: Button
var _frame_button: Button
var _fade: ColorRect


func _ready() -> void:
	Controls.setup()
	_rng.randomize()
	draft = Game.character.duplicate_profile()
	_build_stage()
	_build_ui()
	_apply_layout()
	get_viewport().size_changed.connect(_apply_layout)
	_name_edit.text = draft.name
	_update_name_status()
	_apply_look()
	_update_camera(0.0, true)
	if not Controls.uses_touch():
		# En PC se puede escribir el nombre nada más entrar. En el móvil no: abriría el teclado.
		_name_edit.grab_focus()
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 0.0, FADE_TIME)


func _process(delta: float) -> void:
	if not _is_typing():
		_yaw -= Controls.camera_vector().x * KEY_TURN * delta
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _yaw, minf(1.0, delta * 10.0))
	if hero:
		hero.look_at_point(_camera.global_position)
		hero.animate(delta, 0.0)
	elif _spirit:
		_spirit.animate(delta, 0.0)
	_update_camera(delta)


# --- API (la usan los botones y las pruebas) --------------------------------------

## Pone el nombre como si se escribiera en el campo.
func set_player_name(text: String) -> void:
	_name_edit.text = text
	_on_name_changed(text)


## Guarda el personaje y pasa al bosque. Devuelve false si el nombre no vale.
func start_adventure() -> bool:
	if _leaving:
		return false
	_name_touched = true
	draft.name = CharacterProfile.sanitize_name(_name_edit.text)
	if not CharacterProfile.is_valid_name(draft.name) or not Game.create_character(draft):
		editor.open_window("nombre")
		_update_name_status()
		return false
	_leaving = true
	_name_edit.editable = false
	_start_button.disabled = true
	_name_edit.release_focus()
	_play("celebrate")
	var tween := create_tween()
	tween.tween_interval(CELEBRATE_TIME)
	tween.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	tween.tween_callback(func(): get_tree().change_scene_to_file(Scenes.WORLD))
	return true


## Aspecto al azar (el nombre no se toca).
func randomize_look() -> void:
	draft.randomize_appearance(_rng)
	editor.refresh()
	_apply_look()
	_play("pickup")


func set_frame(frame: String) -> void:
	_frame = frame
	_frame_button.text = "Ver cuerpo entero" if frame == "cara" else "Ver la cara"


# --- Escenario 3D -----------------------------------------------------------------

func _build_stage() -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("1d1a3f")
	sky_mat.sky_horizon_color = Color("40506f")
	sky_mat.ground_horizon_color = Color("40506f")
	sky_mat.ground_bottom_color = Color("40506f")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("40506f")
	env.fog_depth_begin = 6.0
	env.fog_depth_end = 22.0
	env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a82c4")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# Luz principal desde delante y a un lado (la cara bien iluminada), con sombra.
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-40), deg_to_rad(215), 0)
	key.light_color = Color("fff1e0")
	key.light_energy = 0.8
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 12.0
	add_child(key)
	# Contraluz violeta: separa la silueta del fondo.
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 2.4, 1.4)
	rim.light_color = Color("c58bff")
	rim.light_energy = 2.2
	rim.omni_range = 4.0
	add_child(rim)

	var ground := PlaneMesh.new()
	ground.size = Vector2(60, 60)
	add_child(Props.mesh_node(ground, Props.mat(Color("23502f")), Vector3(0, 0, 8)))
	add_child(Props.disc(2.6, Color("3f7a3e"), 0.005))
	add_child(Props.ring(0.95, 0.06, Color("8fd8ff"), 0.02, 1.2))

	# Bosque de fondo, siempre igual (semilla fija): unos hongos cerca y árboles detrás.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 7:
		var angle := rng.randf_range(-1.1, 1.1)
		var radius := rng.randf_range(1.5, 3.0)
		var cap := Color("d84f8a") if i % 2 == 0 else Color("f0b44f")
		var m := Props.mushroom(cap, rng.randf_range(0.7, 1.1))
		m.position = Vector3(sin(angle) * radius * 1.4, 0, cos(angle) * radius)
		add_child(m)
	for i in 22:
		var t := Props.tree(rng)
		t.position = Vector3(rng.randf_range(-10.0, 10.0), 0, rng.randf_range(4.0, 14.0))
		add_child(t)
	_add_motes()

	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * Player.WORLD_SCALE
	_pivot.rotation.y = _yaw
	add_child(_pivot)
	hero = HeroModel.create()
	if hero:
		_pivot.add_child(hero)
	else:
		_spirit = SpiritModel.new()
		_pivot.add_child(_spirit)

	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_camera)
	_camera.make_current()


## Esporas que flotan despacio alrededor del personaje (partículas por CPU: pocas y
## baratas, y funcionan igual en el renderizador Compatibility de móvil).
func _add_motes() -> void:
	var motes := CPUParticles3D.new()
	motes.amount = 28
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(2.5, 1.2, 2.0)
	motes.position = Vector3(0, 1.3, 0.8)
	motes.gravity = Vector3(0, 0.06, 0)
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.initial_velocity_min = 0.02
	motes.initial_velocity_max = 0.1
	var dot := SphereMesh.new()
	dot.radius = 0.018
	dot.height = 0.036
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = Props.mat(Color("8dffb0"), 2.0)
	motes.mesh = dot
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


func _apply_look() -> void:
	if hero:
		hero.apply_profile(draft)


func _play(reaction: String) -> void:
	var model: Node3D = hero if hero else _spirit
	if model:
		model.call("play_" + reaction)


## Coloca la cámara para que el encuadre elegido llene la zona libre de la pantalla.
## La cámara mira siempre en la misma dirección y se desplaza de lado (o arriba y abajo)
## para que el personaje quede en el centro de esa zona, no en el de la pantalla.
func _update_camera(delta: float, instant := false) -> void:
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var free := _free_rect(view)
	var frame: Dictionary = FRAMES[_frame]
	var focus := _pivot.global_position + Vector3(0, frame["height"], 0)
	if _frame == "cara":
		var face := hero.face_center() if hero else _pivot.global_position + Vector3(0, 1.4, 0)
		focus = face + Vector3(0, frame["height"], 0)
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


## Parte de la pantalla donde se ve al personaje: lo que no tapan el panel ni el título.
func _free_rect(view: Vector2) -> Rect2:
	var panel := _panel.get_global_rect()
	var top := _title_box.get_global_rect().end.y + 8.0
	if _wide:
		return Rect2(0.0, top, maxf(panel.position.x - MARGIN, 100.0), maxf(view.y - top - MARGIN, 100.0))
	return Rect2(0.0, top, view.x, maxf(panel.position.y - top - 8.0, 100.0))


# --- Interfaz -----------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build()
	layer.add_child(_root)

	_title_box = VBoxContainer.new()
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_theme_constant_override("separation", 2)
	_root.add_child(_title_box)
	var title := _label("Crea tu personaje", UITheme.FONT_SIZE_BIG + 4, UITheme.ACCENT_LIGHT)
	_title_box.add_child(title)
	# Partida de antes de que existiera esta pantalla: el progreso se conserva.
	var returning := Game.total_harvested > 0
	var subtitle := "Tu progreso se conserva: solo falta darle un nombre." if returning \
		else "Así te verán en el Reino Micelial."
	_title_box.add_child(_label(subtitle, UITheme.FONT_SIZE_SMALL, UITheme.TEXT))
	var help := "Arrastra para girarlo" if Controls.uses_touch() \
		else "Arrastra o usa Q/E para girarlo · rueda para acercar"
	_title_box.add_child(_label(help, UITheme.FONT_SIZE_SMALL - 2, UITheme.TEXT_DIM))
	# Contorno oscuro: el título va encima del bosque y tiene que leerse sobre cualquier color.
	for label: Label in _title_box.get_children():
		label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
		label.add_theme_constant_override("outline_size", 8)

	_panel = PanelContainer.new()
	_root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)

	editor = AppearanceEditor.new(true)
	editor.profile = draft
	editor.changed.connect(func(_key): _apply_look())
	box.add_child(editor)

	# El nombre es la primera ventana, y la que se ve al entrar.
	var name_page := VBoxContainer.new()
	name_page.add_theme_constant_override("separation", 10)
	name_page.add_child(_label("¿Cómo se llama?", UITheme.FONT_SIZE, UITheme.TEXT))
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_page.add_child(name_row)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Escribe un nombre"
	_name_edit.max_length = CharacterProfile.NAME_MAX
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 64)
	_name_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(_on_name_submitted)
	name_row.add_child(_name_edit)
	var random_name := _button("Al azar", func():
		set_player_name(CharacterProfile.random_name(_rng)))
	random_name.custom_minimum_size = Vector2(130, 64)
	name_row.add_child(random_name)
	_name_status = _label("", UITheme.FONT_SIZE_SMALL - 2, UITheme.TEXT_DIM)
	_name_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_page.add_child(_name_status)
	editor.add_window("nombre", "Nombre", name_page, 0)
	editor.open_window("nombre")
	editor.window_opened.connect(_on_window_opened)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	box.add_child(tools)
	var random_look := _button("Aspecto al azar", randomize_look)
	random_look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(random_look)
	_frame_button = _button("", func(): set_frame("cuerpo" if _frame == "cara" else "cara"))
	_frame_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(_frame_button)
	set_frame(_frame)

	_start_button = _button("Comenzar la aventura", func(): start_adventure())
	_start_button.custom_minimum_size = Vector2(0, 84)
	_start_button.add_theme_font_size_override("font_size", UITheme.FONT_SIZE + 2)
	UITheme.style_buy_button(_start_button)
	box.add_child(_start_button)

	# Negro encima de todo para entrar y salir con un fundido.
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.05, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


## Panel a la derecha (centrado de alto) en pantallas anchas o abajo en verticales; el
## título, en lo que queda. El panel crece desde ahí hasta el alto de su contenido.
func _apply_layout() -> void:
	var view := _root.get_viewport_rect().size
	_wide = view.x > view.y * 1.1
	var safe := UITheme.safe_margins(_root, MARGIN, MARGIN)
	if _wide:
		_panel.anchor_left = 1.0
		_panel.anchor_top = 0.5
		_panel.anchor_bottom = 0.5
		_panel.offset_left = -PANEL_WIDTH_WIDE - MARGIN
		_panel.offset_top = 0.0
		_panel.offset_bottom = 0.0
		_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		_title_box.anchor_right = 1.0
		_title_box.offset_right = -PANEL_WIDTH_WIDE - MARGIN * 2.0
	else:
		_panel.anchor_left = 0.0
		_panel.anchor_top = 1.0
		_panel.anchor_bottom = 1.0
		_panel.offset_left = MARGIN * 0.75
		_panel.offset_top = -safe.y
		_panel.offset_bottom = -safe.y
		_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_title_box.anchor_right = 1.0
		_title_box.offset_right = -MARGIN
	_panel.anchor_right = 1.0
	_panel.offset_right = -MARGIN * (1.0 if _wide else 0.75)
	_title_box.anchor_left = 0.0
	_title_box.anchor_top = 0.0
	_title_box.offset_left = MARGIN + 8.0
	_title_box.offset_top = safe.x


## Encuadra lo que se edita en la ventana abierta; el botón de encuadre lo puede cambiar.
func _on_window_opened(id: String) -> void:
	if WINDOW_FRAMES.has(id):
		set_frame(WINDOW_FRAMES[id])
	_update_name_status()


func _on_name_changed(_text: String) -> void:
	_name_touched = true
	_update_name_status()


## Intro: en PC empieza (si el nombre vale); en el móvil solo cierra el teclado.
func _on_name_submitted(_text: String) -> void:
	if Controls.uses_touch() or not CharacterProfile.is_valid_name(_name_edit.text):
		_name_edit.release_focus()
		return
	start_adventure()


func _update_name_status() -> void:
	var error := CharacterProfile.name_error(_name_edit.text)
	if error == "":
		_name_status.text = "Te llamarás %s." % CharacterProfile.sanitize_name(_name_edit.text)
		_name_status.add_theme_color_override("font_color", UITheme.GLOW)
	elif _name_touched and _name_edit.text.strip_edges() != "":
		_name_status.text = error
		_name_status.add_theme_color_override("font_color", ERROR_COLOR)
	else:
		_name_status.text = "Escribe un nombre (o pulsa «Al azar») para empezar."
		_name_status.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	_start_button.disabled = error != "" or _leaving
	# En las demás ventanas no se ve el aviso del nombre: lo dice el propio botón.
	var name_hidden := error != "" and editor.current_window() != "nombre"
	_start_button.text = "Falta el nombre para empezar" if name_hidden else "Comenzar la aventura"


func _is_typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit


# --- Girar al personaje y acercar la cámara -----------------------------------------------

## Arrastrar fuera del panel gira al personaje; la rueda cambia entre cara y cuerpo.
## En el móvil se usan los toques y en PC el ratón (cada uno ignora los del otro, que
## Godot emula).
func _input(event: InputEvent) -> void:
	if _leaving:
		return
	var touch := Controls.uses_touch()
	if touch and event is InputEventScreenTouch:
		if event.pressed and _drag_index == -1 and not _over_panel(event.position):
			_drag_index = event.index
		elif not event.pressed and event.index == _drag_index:
			_drag_index = -1
	elif touch and event is InputEventScreenDrag and event.index == _drag_index:
		_yaw += event.relative.x * DRAG_TURN
	elif not touch and event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_drag_index = 0 if button.pressed and not _over_panel(button.position) else -1
		elif button.pressed and not _over_panel(button.position):
			if button.button_index == MOUSE_BUTTON_WHEEL_UP:
				set_frame("cara")
			elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				set_frame("cuerpo")
	elif not touch and event is InputEventMouseMotion and _drag_index == 0:
		_yaw += event.relative.x * DRAG_TURN


func _over_panel(pos: Vector2) -> bool:
	return _panel.get_global_rect().has_point(pos)


func _button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 64)
	button.add_theme_font_size_override("font_size", UITheme.FONT_SIZE_SMALL + 1)
	button.pressed.connect(on_press)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
