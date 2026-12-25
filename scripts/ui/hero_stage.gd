class_name HeroStage
extends Control
## El visor de la ficha: el personaje, con lo que lleva puesto, de pie sobre negro. Se gira arrastrando (o con Q/E y el
## stick derecho) y se acerca con la rueda, del cuerpo entero a la cara; con la tecla de siempre
## (X) saca y guarda el arma.
##
## Es otro muñeco en su propio mundo (SubViewport), no el del bosque: así siempre está bien alumbrado y no hay nada delante. Solo se
## mueve y se dibuja con la ficha abierta.
##
## De aquí sale también un retrato de su cara (portrait), por si algo lo enseña; se ve redondo con retrato.gdshader. Mientras nadie
## lo pida no se hace. Con la ficha cerrada es una foto: se repite al cambiar de aspecto o de equipo (renew_portrait).

const START_TURN := 0.32
const DRAG := 0.011
const KEY_TURN := 2.6
const FOV := 26.0
## Lo que mide el personaje más alto (m).
const TALL := HeroModel.MAX_HEIGHT * Player.WORLD_SCALE
## Encuadre de lejos y de cerca, en partes de esa altura: lo que se ve de arriba abajo, y a qué altura se mira. De lejos queda
## sitio debajo de los pies para el hueco del arma.
const FAR := Vector2(1.37, 0.41)
const NEAR := Vector2(0.34, 0.90)
const WHEEL := 0.14
const SMOOTH := 9.0
const PORTRAIT := 220
## Fotogramas que se dibuja al empezar aunque esté cerrado, detrás del telón de WarmUp: así no da un tirón al abrirlo.
const WARM := 8
## Segundos que se mueve antes de quedarse quieta la foto del retrato: lo que tarda en posarse lo que lleva.
const SETTLE := 0.6

var hero: HeroModel

var _view: SubViewport
var _screen: TextureRect
var _camera: Camera3D
var _pivot: Node3D
var _place: Environment
var _face: SubViewport
var _face_camera: Camera3D
var _turn := START_TURN
var _zoom := 0.0
var _zoom_now := 0.0
var _on := false
var _warm := WARM
var _want_armed := false
## Lo que le falta al retrato para quedarse quieto, y si antes hay que volver a vestirlo.
var _settle := 0.0
var _stale := false


func _ready() -> void:
	clip_contents = true
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	_screen = TextureRect.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.texture = _view.get_texture()
	add_child(_screen)
	_build_place()
	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * Player.WORLD_SCALE
	_pivot.rotation.y = PI + _turn
	_view.add_child(_pivot)
	hero = HeroModel.create()
	if hero:
		_pivot.add_child(hero)
		wear_look()
		dress()
	_camera = Camera3D.new()
	_camera.fov = FOV
	_view.add_child(_camera)
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_aim(1.0)
	Game.equipment_changed.connect(renew_portrait)
	Game.appearance_changed.connect(renew_portrait)
	_wake()


## Con la ficha abierta se mueve y se dibuja; si no, está parado.
func set_on(on: bool) -> void:
	_on = on
	_turn = START_TURN
	_want_armed = false
	if on:
		wear_look()
		_zoom = 0.0
		_zoom_now = 0.0
		dress()
		_fit()
		_wake()
	else:
		renew_portrait()
		_wake()


## Vuelve a hacer la foto del retrato, con el aspecto y el equipo de ahora. Con la ficha abierta ya se ve en directo.
func renew_portrait() -> void:
	if _on or _face == null:
		return
	_stale = true
	_settle = SETTLE
	_wake()


## Solo se dibuja lo que se está viendo o le falta por hacer; sin nada que hacer, se para.
func _wake() -> void:
	var whole := _on or _warm > 0
	var face := _face != null and (_on or _settle > 0.0)
	process_mode = Node.PROCESS_MODE_INHERIT if whole or face else Node.PROCESS_MODE_DISABLED
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if whole else SubViewport.UPDATE_DISABLED
	if _face:
		_face.render_target_update_mode = SubViewport.UPDATE_ALWAYS if face else SubViewport.UPDATE_DISABLED


## Le pone el aspecto del personaje de la partida.
func wear_look() -> void:
	if hero:
		hero.apply_profile(Game.character)


## Le pone el equipo de la partida.
func dress() -> void:
	if hero == null:
		return
	var models := {}
	var looks := {}
	for slot: String in GameData.GEAR_SLOTS:
		models[slot] = Game.equipment.equipped_def(slot).get("model", "")
		looks[slot] = Game.equipment.id_of(Game.equipment.equipped_uid(slot))
	hero.wear_gear(models, looks)


func turn(angle: float) -> void:
	_turn = wrapf(_turn + angle, -PI, PI)


## Saca el arma o la guarda. La varita va siempre en la mano.
func toggle_weapon() -> void:
	if can_draw():
		_want_armed = not _want_armed


func can_draw() -> bool:
	var fight := hero.combat() if hero else null
	return fight != null and fight.kind != "varita"


func is_armed() -> bool:
	return _want_armed


func portrait() -> Texture2D:
	if _face == null:
		_build_portrait()
		renew_portrait()
	return _face.get_texture()


## Dónde quedan los pies y lo alto de la cabeza, en partes del visor.
func framing() -> Vector2:
	return Vector2(_camera.unproject_position(Vector3.ZERO).y, _camera.unproject_position(Vector3(0, TALL, 0)).y) / float(_view.size.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		turn(event.relative.x * DRAG)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom + (WHEEL if event.button_index == MOUSE_BUTTON_WHEEL_UP else -WHEEL), 0.0, 1.0)
		accept_event()


func _process(delta: float) -> void:
	if _on:
		turn(-Controls.camera_vector().x * KEY_TURN * delta)
		if Input.is_action_just_pressed(Controls.STOW):
			toggle_weapon()
	else:
		if _stale:
			wear_look()
			dress()
		_warm -= 1
		_settle -= delta
		_wake()
	_stale = false
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, PI + _turn, minf(1.0, delta * 12.0))
	_aim(minf(1.0, delta * SMOOTH))
	if hero == null:
		return
	# Mira a quien lo mira, mientras no se le dé la vuelta.
	hero.look_at_point(_camera.global_position if absf(_turn) < 1.1 else null)
	hero.animate(delta, 0.0)
	_hold_weapon()
	if _face == null:
		return
	var face := hero.face_center() + Vector3(0, 0.02, 0)
	_face_camera.look_at_from_position(face - _pivot.global_basis.z.normalized() * 1.9 + Vector3(0, 0.04, 0), face)


func _hold_weapon() -> void:
	var fight := hero.combat()
	if fight == null or fight.kind == "varita" or fight.is_busy():
		return
	if fight.drawn != _want_armed:
		fight.grab("sacar" if _want_armed else "guardar")
	elif fight.drawn and fight.kind == "espada" and fight.move() == "":
		fight.play("guardia")


func _aim(part: float) -> void:
	_zoom_now = lerpf(_zoom_now, _zoom, part)
	var how := FAR.lerp(NEAR, smoothstep(0.0, 1.0, _zoom_now))
	var away := how.x * TALL * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var focus := Vector3(0, TALL * how.y, 0)
	_camera.look_at_from_position(focus + Vector3(0, 0.05, 1).normalized() * away, focus)


## Se dibuja a los píxeles que ocupa de verdad en la pantalla.
func _fit() -> void:
	var scale_now := get_viewport().get_screen_transform().get_scale().x
	_view.size = Vector2i((size * scale_now).max(Vector2(16, 16)))


# --- El sitio ---------------------------------------------------------------------

func _build_place() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa3b8")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var around := WorldEnvironment.new()
	around.environment = env
	_place = env
	_view.add_child(around)
	# De frente y a un lado, cálida, como de una hoguera; por detrás, la luna.
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffe2b8")
	key.light_energy = 1.05
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 9.0
	_view.add_child(key)
	key.look_at_from_position(Vector3(-1.6, 2.2, 2.6), Vector3.ZERO)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8fc4ff")
	moon.light_energy = 1.5
	_view.add_child(moon)
	moon.look_at_from_position(Vector3(1.8, 1.6, -2.4), Vector3.ZERO)

	# Un resplandor muy leve a su espalda, para que lo oscuro que lleve no se pierda en el negro.
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.115, 0.09, 0.065), Color(0.045, 0.035, 0.028), Color.BLACK])
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var glow := GradientTexture2D.new()
	glow.gradient = fade
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 1.0)
	glow.width = 256
	glow.height = 256
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = glow
	var wall := QuadMesh.new()
	wall.size = Vector2.ONE * TALL * 1.9
	_view.add_child(Props.mesh_node(wall, paint, Vector3(0, TALL * 0.58, -2.5)))


## La cara, para el retrato: otra cámara en el mismo mundo, que gira con el personaje.
func _build_portrait() -> void:
	_face = SubViewport.new()
	_face.size = Vector2i.ONE * PORTRAIT
	_face.msaa_3d = Viewport.MSAA_4X
	_face.world_3d = _view.find_world_3d()
	add_child(_face)
	_face_camera = Camera3D.new()
	_face_camera.fov = 15.0
	# Detrás de la cara, algo de color: sobre negro se perdería el pelo oscuro.
	var env: Environment = _place.duplicate()
	env.background_color = Color("24343a")
	_face_camera.environment = env
	_face.add_child(_face_camera)
