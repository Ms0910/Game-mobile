extends Node3D
## Mundo 3D: construye el bosque, conecta jugador, gólems, parcelas, altar y círculos,
## y gestiona las interacciones (cosechar, entregar, recoger y pagar).

# --- Cámara en tercera persona -------------------------------------------------
# Va detrás del personaje, mirándolo desde algo más arriba. Nunca sale del mapa (ni
# se mete entre los árboles o en la niebla): si detrás no hay sitio, sube en vez de
# acercarse, así no acaba dentro del sombrero.
# Se gira con clic derecho, Q/E o el stick derecho (PC) o arrastrando el dedo por la
# mitad derecha de la pantalla (móvil); la rueda del ratón acerca y aleja.

## Giro inicial alrededor del eje Y: 0 mira hacia el norte, por el camino del bosque.
const CAMERA_START_YAW := 0.0
## Inclinación hacia abajo (radianes) al empezar, y sus límites.
const CAMERA_PITCH := 0.36
const CAMERA_PITCH_MIN := 0.08
const CAMERA_PITCH_MAX := 1.1
## Distancia de la cámara al personaje, y sus límites con la rueda del ratón.
const CAMERA_DISTANCE := 5.5
const CAMERA_DISTANCE_MIN := 3.0
const CAMERA_DISTANCE_MAX := 9.0
## Altura del punto alrededor del que gira la cámara (hombros del personaje).
const CAMERA_PIVOT_HEIGHT := 1.5
## La cámara mira algo por encima del personaje: así queda en la parte baja de la
## pantalla y se ve más camino por delante.
const CAMERA_LOOK_ABOVE := 0.7
## Distancia mínima en planta cuando la cámara está pegada al borde del mapa.
const CAMERA_MIN_HORIZONTAL := 0.8
## Margen de la cámara con el borde del mapa (donde empiezan los árboles).
const CAMERA_EDGE_MARGIN := 0.4
## Velocidad de giro con teclado o mando (radianes por segundo).
const CAMERA_TURN_SPEED := 2.6
## Ángulo de visión horizontal en pantallas verticales (móvil).
const CAMERA_FOV := 62.0
## Ángulo de visión vertical en pantallas horizontales (PC).
const CAMERA_FOV_WIDE := 55.0
## Con la pantalla del personaje abierta: ángulo de visión vertical, parte del hueco libre
## que llena el personaje, y cuánto mira la cámara desde arriba (y por x/z, hacia atrás).
const CHARACTER_FOV := 50.0
const CHARACTER_FILL := 0.9
const CHARACTER_CAMERA_RISE := 0.2
## Encuadres del personaje (ancho y alto, en metros): entero y solo la cabeza. El de la
## cabeza se centra algo por encima de la cara, para que entre el pelo.
const BODY_FRAME := Vector2(0.55, 1.0) * HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 1.12
const FACE_FRAME := HeroModel.FACE_VIEW
const FACE_FRAME_ABOVE := HeroModel.FACE_VIEW_ABOVE
## Rapidez con la que la cámara va y vuelve de la pantalla del personaje.
const CHARACTER_CAMERA_SMOOTH := 7.0
const CHARACTER_RETURN_TIME := 0.6
const FLY_TIME := 0.28
## El personaje mira lo que tiene cerca: hasta qué distancia, y cada cuánto elige otra cosa.
const LOOK_RANGE := 5.0
const LOOK_EVERY := 0.6
## Color de la niebla lejana y del horizonte (azul de noche).
const FOG_COLOR := Color("40506f")

var player: Player
var altar: Altar
var patches: Array[MushroomPatch] = []
var pads: Dictionary = {}
var golems: Array[Golem] = []
var hud: Hud
var camera: Camera3D
## Giro de la cámara alrededor del eje Y; «adelante» en el joystick es hacia donde mira.
var camera_yaw := CAMERA_START_YAW
var camera_pitch := CAMERA_PITCH
var camera_distance := CAMERA_DISTANCE
## Ángulo de visión vertical actual: va poco a poco al que toque (normal o pantalla del
## personaje), así el cambio no da un salto.
var camera_fov := -1.0
## Dirección (horizontal) del personaje a la cámara con su pantalla abierta: se elige al
## abrirla, del lado en que ya estaba la cámara.
var _character_camera_dir := Vector3.ZERO
## Segundos que le quedan a la cámara para volver girando poco a poco tras cerrar la
## pantalla del personaje.
var _camera_return := 0.0

var _fog_root: Node3D
var _fog_wall: StaticBody3D
var _dead_trees: Array[Node3D] = []
var _herbolaria: Node3D
var _shop_zone: Node3D
var _mirror_label: Label3D
var _harvest_timer := 0.0
var _deposit_timer := 0.0
var _pay_fx_timer := 0.0
var _incoming := 0
var _look_timer := 0.0
var _has_moved := false


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_bounds()
	_build_forest()

	altar = Altar.new()
	add_child(altar)
	for id in GameData.PATCHES:
		var patch := MushroomPatch.new()
		add_child(patch)
		patch.setup(id)
		patches.append(patch)
	_build_fog()

	_build_mirror()

	player = Player.new()
	player.position = GameData.PLAYER_SPAWN
	player.camera_yaw = camera_yaw
	add_child(player)

	hud = Hud.new()
	add_child(hud)
	hud.reset_requested.connect(_on_reset_requested)

	camera = Camera3D.new()
	add_child(camera)
	_update_camera(1.0)

	Game.pad_completed.connect(_on_pad_completed)
	_sync_world(false)

	if Game.take_welcome():
		hud.toast("¡Hola, %s! El bosque te estaba esperando." % Game.character.name)
	var report: Dictionary = Game.take_offline_report()
	if not report.is_empty() and report["esencia"] >= 1.0:
		var title := "¡Hola de nuevo, %s!" % Game.character.name if Game.has_character() else "Mientras no estabas…"
		hud.show_popup(title,
			"Tus gólems trabajaron durante %s y dejaron %s de esencia en el altar." % [
				NumberFormat.format_duration(report["seconds"]), NumberFormat.format(report["esencia"])])


func _process(delta: float) -> void:
	# Joystick táctil (o ratón) y teclado/mando: gana el que empuje más.
	var input: Vector2 = hud.joystick.output
	var keys := Controls.move_vector()
	if keys.length() > input.length():
		input = keys
	if hud.is_blocking_input():
		input = Vector2.ZERO
	player.move_input = input
	if Controls.jump_pressed() and not hud.is_blocking_input():
		player.jump()
	if player.is_moving():
		_has_moved = true
	_update_camera(delta)
	_handle_harvest(delta)
	_handle_altar(delta)
	_handle_pads(delta)
	if hud.is_character_open():
		# La tienda y el Espejo se quedan cerrados; el personaje mira a la cámara.
		player.face_target = camera.global_position
	else:
		_handle_shop()
		_handle_mirror()
	_update_look(delta)
	_update_hint()
	# Si el juego volvió de segundo plano con progreso offline, avisamos.
	var report: Dictionary = Game.take_offline_report()
	if not report.is_empty() and report["esencia"] >= 1.0:
		hud.toast("Tus gólems dejaron %s de esencia en el altar" % NumberFormat.format(report["esencia"]))


func _update_camera(delta: float) -> void:
	# Siempre en vertical: en pantallas verticales, el que da CAMERA_FOV de ancho.
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	var want_fov := CAMERA_FOV_WIDE
	if hud.is_character_open() or hud.is_style_open():
		want_fov = CHARACTER_FOV
	elif view.x <= view.y:
		want_fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(CAMERA_FOV) * 0.5) / aspect))
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera_fov = want_fov if camera_fov < 0.0 else lerpf(camera_fov, want_fov, minf(1.0, delta * CHARACTER_CAMERA_SMOOTH))
	camera.fov = camera_fov
	# Los letreros no tienen profundidad: con la pantalla del personaje se le pintarían encima.
	camera.set_cull_mask_value(Props.LABEL_LAYER, not hud.is_character_open())
	if hud.is_character_open():
		_update_character_camera(delta, view)
		_camera_return = CHARACTER_RETURN_TIME
		return
	_character_camera_dir = Vector3.ZERO

	# Giro: arrastre (dedo o clic derecho), teclas Q/E y stick derecho del mando.
	if not hud.is_blocking_input():
		var drag := hud.camera_drag.take_rotation()
		var turn := Controls.camera_vector() * CAMERA_TURN_SPEED * delta
		camera_yaw = wrapf(camera_yaw - drag.x - turn.x, -PI, PI)
		camera_pitch = clampf(camera_pitch + drag.y + turn.y, CAMERA_PITCH_MIN, CAMERA_PITCH_MAX)
		camera_distance = clampf(camera_distance + hud.camera_drag.take_zoom(), CAMERA_DISTANCE_MIN, CAMERA_DISTANCE_MAX)
	player.camera_yaw = camera_yaw

	# Detrás del personaje (hacia +Z del giro) y por encima, según la inclinación.
	var pivot := player.global_position + Vector3(0, CAMERA_PIVOT_HEIGHT, 0)
	var back := Vector3(sin(camera_yaw), 0, cos(camera_yaw))
	var horizontal := camera_distance * cos(camera_pitch)
	var height := camera_distance * sin(camera_pitch)
	var room := _camera_room(pivot, back)
	if hud.is_style_open():
		_update_mirror_camera(delta, view)
		_camera_return = CHARACTER_RETURN_TIME
		return
	if horizontal > room:
		# Sin sitio detrás: se sube manteniendo la distancia, en vez de acercarse.
		horizontal = maxf(room, CAMERA_MIN_HORIZONTAL)
		height = sqrt(maxf(camera_distance * camera_distance - horizontal * horizontal, 0.0))
	var target := pivot + back * horizontal + Vector3(0, height, 0)
	camera.global_position = camera.global_position.lerp(target, minf(1.0, delta * 12.0))
	var look := Basis.looking_at(pivot + Vector3(0, CAMERA_LOOK_ABOVE, 0) - camera.global_position, Vector3.UP)
	if _camera_return > 0.0:
		# Al volver de la pantalla del personaje o del Espejo la cámara gira poco a poco, no de golpe.
		_camera_return -= delta
		look = camera.global_basis.slerp(look, minf(1.0, delta * CHARACTER_CAMERA_SMOOTH * 1.5)).orthonormalized()
	camera.global_basis = look


## Pantalla del personaje: la cámara se pone delante de él (del lado en que ya estaba) y
## lo encuadra entero en el hueco que dejan libre los huecos de equipo y la hoja.
func _update_character_camera(delta: float, view: Vector2) -> void:
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var free := hud.character_free_rect()
	if _character_camera_dir == Vector3.ZERO:
		_character_camera_dir = _pick_character_camera_dir(_body_center(), _frame_distance(view, free, BODY_FRAME))
	_frame_player(delta, view, free, _character_camera_dir, _body_center(), BODY_FRAME)


func _body_center() -> Vector3:
	return player.global_position + Vector3(0, HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 0.5, 0)


## Distancia a la que un encuadre de `size` metros (ancho y alto) cabe en la parte `free`
## de la pantalla.
func _frame_distance(view: Vector2, free: Rect2, size: Vector2) -> float:
	var half_tan := tan(deg_to_rad(camera.fov) * 0.5)
	var room := free.size / view.y * CHARACTER_FILL
	return maxf(size.x / room.x, size.y / room.y) / (2.0 * half_tan)


## Lleva la cámara hacia el lado `dir` de `focus`, con un encuadre de `size` metros a su
## alrededor en el centro de la parte `free` de la pantalla.
func _frame_player(delta: float, view: Vector2, free: Rect2, dir: Vector3, focus: Vector3, size: Vector2) -> void:
	var half_tan := tan(deg_to_rad(camera.fov) * 0.5)
	var aspect := view.x / view.y
	var distance := _frame_distance(view, free, size)
	var to_camera := (dir + Vector3(0, CHARACTER_CAMERA_RISE, 0)).normalized()
	var forward := -to_camera
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	var visible_height := 2.0 * distance * half_tan
	# Se corre de lado o en vertical para que el personaje quede en el centro del hueco
	# libre, no en el de la pantalla.
	var center := free.get_center() / view
	var target := focus - forward * distance \
		+ right * (0.5 - center.x) * visible_height * aspect \
		- up * (0.5 - center.y) * visible_height
	var k := minf(1.0, delta * CHARACTER_CAMERA_SMOOTH)
	camera.global_position = camera.global_position.lerp(target, k)
	camera.global_basis = camera.global_basis.slerp(Basis.looking_at(forward, Vector3.UP), k).orthonormalized()


## Del lado en que está la cámara si ahí cabe; si no (pegado a los árboles o a la niebla),
## hacia el centro del mapa.
func _pick_character_camera_dir(focus: Vector3, distance: float) -> Vector3:
	var back := Vector3(sin(camera_yaw), 0, cos(camera_yaw))
	var needed := distance * cos(atan(CHARACTER_CAMERA_RISE))
	var room := _camera_room(focus, back)
	if room >= needed:
		return back
	var to_center := Vector3(GameData.BOUNDS.get_center().x, 0, GameData.BOUNDS.get_center().y) - focus
	to_center.y = 0.0
	if to_center.length() < 0.01:
		return back
	to_center = to_center.normalized()
	return to_center if _camera_room(focus, to_center) > room else back


## Distancia en planta que cabe desde `from` en la dirección `dir` sin salir del
## mapa: dentro del borde de árboles y, mientras no se purifique, fuera de la niebla.
func _camera_room(from: Vector3, dir: Vector3) -> float:
	var area := GameData.BOUNDS.grow(-CAMERA_EDGE_MARGIN)
	if _fog_wall != null:
		var fog_edge := GameData.FOG_RECT.end.y + CAMERA_EDGE_MARGIN + 0.3
		area = Rect2(area.position.x, fog_edge, area.size.x, area.end.y - fog_edge)
	var room := INF
	if dir.x > 0.001:
		room = minf(room, (area.end.x - from.x) / dir.x)
	elif dir.x < -0.001:
		room = minf(room, (area.position.x - from.x) / dir.x)
	if dir.z > 0.001:
		room = minf(room, (area.end.y - from.z) / dir.z)
	elif dir.z < -0.001:
		room = minf(room, (area.position.y - from.z) / dir.z)
	return maxf(room, 0.0)


# --- Interacciones ------------------------------------------------------------

func _handle_harvest(delta: float) -> void:
	_harvest_timer -= delta
	if _harvest_timer > 0.0:
		return
	if Game.carried.size() + _incoming >= Game.carry_capacity():
		return
	for patch in patches:
		if not patch.is_unlocked() or not patch.contains_point(player.global_position, 0.6):
			continue
		var from: Variant = patch.harvest_near(player.global_position)
		if from == null:
			continue
		_harvest_timer = GameData.PLAYER_HARVEST_INTERVAL
		_incoming += 1
		player.react_harvest(from)
		var item_type := patch.item_type
		fly_item(Props.spore(item_type), from, player.carry_stack.top_global_position(), func():
			_incoming -= 1
			Game.add_carried(item_type)
			player.react_pickup()
		)
		return


func _handle_altar(delta: float) -> void:
	var pos := player.global_position
	_deposit_timer -= delta
	if altar.is_in_deposit(pos) and not Game.carried.is_empty() and _deposit_timer <= 0.0:
		_deposit_timer = GameData.DEPOSIT_INTERVAL
		var from := player.carry_stack.top_global_position() - Vector3(0, CarryStack.SPACING, 0)
		var item_type := Game.pop_carried()
		Game.deposit_at_altar(item_type)
		fly_item(Props.spore(item_type), from, altar.crystal_point())
		if Game.carried.is_empty():
			player.react_deliver()
	if altar.is_in_pile(pos) and Game.altar_pile >= 0.5:
		var amount := Game.collect_pile()
		var crystals := clampi(int(amount / 2.0), 1, 8)
		for i in crystals:
			var start := altar.pile_point() + Vector3(randf_range(-0.3, 0.3), 0.3 + i * 0.1, randf_range(-0.3, 0.3))
			fly_item(Props.crystal(), start, player.global_position + Vector3(0, 1.0, 0), Callable(), FLY_TIME + i * 0.03)


func _handle_pads(delta: float) -> void:
	_pay_fx_timer -= delta
	for id in pads.keys():
		var pad: UnlockPad = pads[id]
		if not pad.contains_point(player.global_position):
			continue
		var paying := Game.esencia > 0.0 and Game.pad_remaining(id) > 0.0
		if paying and _pay_fx_timer <= 0.0 and not GameData.PADS[id].get("coming_soon", false):
			_pay_fx_timer = 0.08
			fly_item(Props.crystal(), player.global_position + Vector3(0, 1.0, 0), pad.global_position + Vector3(0, 0.1, 0))
		Game.pay_into_pad(id, delta)


func _handle_shop() -> void:
	if _shop_zone == null:
		hud.set_shop_open(false)
		return
	var p := player.global_position
	var z := _shop_zone.global_position
	hud.set_shop_open(Vector2(p.x - z.x, p.z - z.z).length() <= GameData.SHOP_ZONE_RADIUS)


## Espejo: dentro del círculo se abre el panel para cambiar el aspecto, la cámara se
## pone delante y el personaje se gira hacia ella.
func _handle_mirror() -> void:
	var p := player.global_position
	var m := GameData.MIRROR_POS
	var inside := Vector2(p.x - m.x, p.z - m.z).length() <= GameData.MIRROR_RADIUS
	hud.set_style_open(inside)
	# El letrero quedaría entre la cámara y el personaje.
	_mirror_label.visible = not inside
	player.face_target = camera.global_position if inside else null


## Cámara del Espejo: de cerca, a la cara, o de lejos, con el cuerpo entero, en la ventana
## Cuerpo.
func _update_mirror_camera(delta: float, view: Vector2) -> void:
	var dir := GameData.MIRROR_CAMERA_DIR.normalized()
	# Así el joystick va según lo que se ve: hacia abajo es acercarse a la cámara.
	camera_yaw = atan2(dir.x, dir.z)
	player.camera_yaw = camera_yaw
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var free := hud.style_free_rect()
	if hud.style_shows_body():
		_frame_player(delta, view, free, dir, _body_center(), BODY_FRAME)
	else:
		_frame_player(delta, view, free, dir, player.face_position() + Vector3(0, FACE_FRAME_ABOVE, 0), FACE_FRAME)


## Qué mira el personaje: a la cámara en su pantalla y en el Espejo; en el bosque, lo más cercano
## de lo que le interesa (hongos si puede cargar más, el altar si lleva esporas, y los gólems).
func _update_look(delta: float) -> void:
	if hud.is_character_open() or hud.is_style_open():
		player.look_at_point(camera.global_position)
		_look_timer = 0.0
		return
	_look_timer -= delta
	if _look_timer > 0.0:
		return
	_look_timer = LOOK_EVERY
	var points: Array[Vector3] = []
	if Game.can_carry_more():
		for patch in patches:
			var mushroom: Variant = patch.nearest_mushroom(player.global_position)
			if mushroom != null:
				points.append(mushroom)
	if not Game.carried.is_empty():
		points.append(altar.crystal_point())
	for golem in golems:
		points.append(golem.global_position + Vector3(0, 1.25, 0))
	var best: Variant = null
	var best_distance := LOOK_RANGE
	for point in points:
		var distance := Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length()
		if distance < best_distance:
			best = point
			best_distance = distance
	player.look_at_point(best)


func _update_hint() -> void:
	var text := ""
	if not _has_moved:
		if Controls.uses_touch():
			text = "Arrastra a la izquierda para moverte y a la derecha para girar la cámara"
		else:
			text = "Muévete con WASD o las flechas · gira la cámara con clic derecho o Q/E"
	elif Game.pads_done["herbolaria"] == 0:
		if Game.altar_pile >= 1.0:
			text = "Recoge la esencia del círculo violeta junto al altar"
		elif not Game.carried.is_empty() and (not Game.can_carry_more() or Game.esencia < 1.0):
			text = "Lleva las esporas al círculo azul del altar"
		elif Game.esencia >= 1.0 and Game.carried.is_empty():
			text = "Párate en el círculo rúnico para construir la Herbolaria"
		elif Game.carried.is_empty() and Game.altar_queue.is_empty():
			text = "Camina hasta los hongos lunares para cosecharlos"
	elif Game.golem_count() == 0 and Game.esencia >= 10.0:
		text = "Invoca un gólem: te ayudará a cosechar"
	elif Game.pads_done["purificar"] == 0 and Game.golem_count() > 0 and Game.esencia >= 60.0:
		text = "Purifica el bosquecillo al norte"
	hud.set_hint(text)


## Anima un objeto volando en arco de «from» a «to»; luego lo borra y llama a «on_done».
func fly_item(node: Node3D, from: Vector3, to: Vector3, on_done := Callable(), duration := FLY_TIME) -> void:
	add_child(node)
	node.global_position = from
	var tween := node.create_tween()
	tween.tween_method(func(t: float):
		node.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 1.2, 0)
		node.scale = Vector3.ONE * lerpf(1.0, 0.7, t)
	, 0.0, 1.0, duration)
	tween.tween_callback(func():
		if on_done.is_valid():
			on_done.call()
		node.queue_free()
	)


# --- Desbloqueos ----------------------------------------------------------------

func _on_pad_completed(pad_id: String) -> void:
	var def: Dictionary = GameData.PADS[pad_id]
	if def.has("message"):
		hud.toast(def["message"])
	player.react_celebrate()
	_sync_world(true)
	Game.save_game()


## Pone el mundo de acuerdo con el estado guardado: círculos, edificios, gólems y niebla.
func _sync_world(animate: bool) -> void:
	for id in GameData.PADS:
		var should_show := Game.is_pad_visible(id)
		if should_show and not pads.has(id):
			var pad := UnlockPad.new()
			add_child(pad)
			pad.setup(id)
			pads[id] = pad
		elif not should_show and pads.has(id):
			var old: UnlockPad = pads[id]
			pads.erase(id)
			_pop_out(old)

	if Game.pads_done["herbolaria"] > 0 and _herbolaria == null:
		_herbolaria = Props.herbolaria()
		_herbolaria.position = GameData.HERBOLARIA_POS
		add_child(_herbolaria)
		_shop_zone = Node3D.new()
		_shop_zone.position = GameData.HERBOLARIA_POS + GameData.SHOP_ZONE_OFFSET
		add_child(_shop_zone)
		_shop_zone.add_child(Props.disc(GameData.SHOP_ZONE_RADIUS, Color("2a1d40")))
		_shop_zone.add_child(Props.ring(GameData.SHOP_ZONE_RADIUS, 0.1, Color("ffd27a")))
		_shop_zone.add_child(Props.label("Tienda", Vector3(0, 0.6, 0), 52, Color("ffe7b0")))
		if animate:
			_pop_in(_herbolaria)

	while golems.size() < Game.golem_count():
		var golem := Golem.new()
		golem.world = self
		add_child(golem)
		golem.global_position = GameData.SUMMON_SPAWN + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.4, 0.4))
		golems.append(golem)
		if animate:
			_pop_in(golem)

	if Game.pads_done[GameData.FOG_PAD] > 0 and _fog_root != null:
		_clear_fog(animate)


func _clear_fog(animate: bool) -> void:
	_fog_wall.queue_free()
	_fog_wall = null
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for dead in _dead_trees:
		var alive := Props.tree(rng)
		alive.position = dead.position
		add_child(alive)
		if animate:
			_pop_in(alive, randf_range(0.2, 0.8))
		dead.queue_free()
	_dead_trees.clear()
	if animate:
		for puff in _fog_root.get_children():
			var tween := puff.create_tween()
			tween.tween_interval(randf_range(0.0, 0.5))
			tween.tween_property(puff, "scale", Vector3.ONE * 0.01, 0.6).set_ease(Tween.EASE_IN)
		var root := _fog_root
		get_tree().create_timer(1.3).timeout.connect(root.queue_free)
	else:
		_fog_root.queue_free()
	_fog_root = null


func _pop_in(node: Node3D, delay := 0.0) -> void:
	var target_scale := node.scale
	node.scale = Vector3.ONE * 0.01
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(node, "scale", target_scale, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop_out(node: Node3D) -> void:
	node.set_process(false)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.01, 0.25).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


## Partida nueva: se borra todo y se vuelve a crear el personaje.
func _on_reset_requested() -> void:
	Game.delete_save()
	get_tree().change_scene_to_file(Scenes.CHARACTER_CREATION)


# --- Construcción del escenario ----------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	# Cielo de noche de luna: en tercera persona se ve el horizonte.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("1d1a3f")
	# Bajo el horizonte, el mismo color que la niebla: el suelo lejano se funde con él.
	sky_mat.sky_horizon_color = FOG_COLOR
	sky_mat.ground_horizon_color = FOG_COLOR
	sky_mat.ground_bottom_color = FOG_COLOR
	sky_mat.sun_angle_max = 6.0
	sky_mat.sun_curve = 0.3
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Niebla solo a lo lejos: tapa el borde del suelo y funde el bosque con el cielo.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = FOG_COLOR
	env.fog_depth_begin = 16.0
	env.fog_depth_end = 42.0
	env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7d74b8")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(deg_to_rad(-58), deg_to_rad(35), 0)
	moon.light_color = Color("f4ecff")
	moon.light_energy = 1.35
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	add_child(moon)


func _build_ground() -> void:
	var ground := PlaneMesh.new()
	# Grande para que llegue al horizonte: la niebla lejana tapa dónde acaba.
	ground.size = Vector2(400, 400)
	add_child(Props.mesh_node(ground, Props.mat(Color("23502f")), Vector3(0, 0, -6)))
	# Claro central más claro.
	var clearing := Props.disc(9.0, Color("3f7a3e"), 0.005)
	clearing.position = Vector3(0, 0.005, 0)
	clearing.scale = Vector3(1.0, 1.0, 1.2)
	add_child(clearing)
	# Camino de tierra hacia el norte.
	add_child(Props.box(Vector3(2.2, 0.02, 13.0), Color("6b5a45"), Vector3(0, 0.01, -9.0)))


func _build_bounds() -> void:
	var b := GameData.BOUNDS
	var walls := [
		[Vector3(b.get_center().x, 1, b.position.y - 0.5), Vector3(b.size.x + 2, 2, 1)],
		[Vector3(b.get_center().x, 1, b.end.y + 0.5), Vector3(b.size.x + 2, 2, 1)],
		[Vector3(b.position.x - 0.5, 1, b.get_center().y), Vector3(1, 2, b.size.y + 2)],
		[Vector3(b.end.x + 0.5, 1, b.get_center().y), Vector3(1, 2, b.size.y + 2)],
	]
	for w in walls:
		add_child(_wall(w[0], w[1]))


func _wall(pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body


func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var b := GameData.BOUNDS
	# Anillo de árboles alrededor del mapa.
	for i in 140:
		var x := rng.randf_range(b.position.x - 7.0, b.end.x + 7.0)
		var z := rng.randf_range(b.position.y - 7.0, b.end.y + 7.0)
		var inside := x > b.position.x + 0.3 and x < b.end.x - 0.3 and z > b.position.y + 0.3 and z < b.end.y - 0.3
		if inside:
			continue
		var t := Props.tree(rng)
		t.position = Vector3(x, 0, z)
		add_child(t)
	# Rocas y hongos sueltos de decoración.
	for i in 18:
		var r := Props.rock(rng)
		r.position = Vector3(rng.randf_range(b.position.x + 0.5, b.end.x - 0.5), 0, rng.randf_range(-8.0, b.end.y - 0.5))
		if _is_clear_spot(r.position):
			add_child(r)
		else:
			r.queue_free()
	for i in 16:
		var m := Props.mushroom(Color("d84f8a") if rng.randf() < 0.5 else Color("f0b44f"), rng.randf_range(0.6, 1.0))
		m.position = Vector3(rng.randf_range(b.position.x + 0.5, b.end.x - 0.5), 0, rng.randf_range(-8.5, b.end.y - 0.5))
		if _is_clear_spot(m.position):
			add_child(m)
		else:
			m.queue_free()


## Evita poner decoración encima de parcelas, altar, círculos o la Herbolaria.
func _is_clear_spot(p: Vector3) -> bool:
	var points: Array[Vector3] = [GameData.ALTAR_POS, GameData.ALTAR_POS + GameData.ALTAR_PILE_OFFSET,
		GameData.ALTAR_POS + GameData.ALTAR_DEPOSIT_OFFSET, GameData.HERBOLARIA_POS, GameData.PLAYER_SPAWN,
		GameData.SUMMON_SPAWN, GameData.MIRROR_POS]
	for id in GameData.PADS:
		points.append(GameData.PADS[id]["pos"])
	for q in points:
		if Vector2(p.x - q.x, p.z - q.z).length() < 2.2:
			return false
	for id in GameData.PATCHES:
		var c: Vector3 = GameData.PATCHES[id]["center"]
		var s := GameData.patch_size(id)
		if absf(p.x - c.x) < s.x * 0.5 + 1.2 and absf(p.z - c.z) < s.y * 0.5 + 1.2:
			return false
	return absf(p.x) > 1.4  # el camino central


## Círculo del Espejo, junto a la salida.
func _build_mirror() -> void:
	var spot := Node3D.new()
	spot.position = GameData.MIRROR_POS
	add_child(spot)
	spot.add_child(Props.disc(GameData.MIRROR_RADIUS, Color("1d2b45")))
	spot.add_child(Props.ring(GameData.MIRROR_RADIUS, 0.1, Color("8fd8ff")))
	_mirror_label = Props.label("Espejo", Vector3(0, 0.6, 0), 52, Color("c9eeff"))
	spot.add_child(_mirror_label)


func _build_fog() -> void:
	if Game.pads_done[GameData.FOG_PAD] > 0:
		return
	var rect := GameData.FOG_RECT
	_fog_root = Node3D.new()
	add_child(_fog_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var fog_mat := Props.mat(Color(0.55, 0.53, 0.6, 0.55), 0.0, true)
	for i in 46:
		var m := SphereMesh.new()
		var r := rng.randf_range(1.6, 2.8)
		m.radius = r
		m.height = r * 1.4
		m.radial_segments = 12
		m.rings = 6
		var puff := Props.mesh_node(m, fog_mat, Vector3(
			rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(0.2, 1.4),
			rng.randf_range(rect.position.y, rect.end.y - r * 0.9)), false)
		_fog_root.add_child(puff)
	# Árboles marchitos dentro de la niebla.
	for i in 12:
		var t := Props.tree(rng, true)
		t.position = Vector3(rng.randf_range(rect.position.x + 0.5, rect.end.x - 0.5), 0, rng.randf_range(rect.position.y + 0.5, rect.end.y - 1.5))
		if _is_clear_spot(t.position):
			add_child(t)
			_dead_trees.append(t)
		else:
			t.queue_free()
	# Muro invisible: no se puede entrar hasta purificar.
	_fog_wall = _wall(Vector3(rect.get_center().x, 1, rect.end.y + 0.3), Vector3(rect.size.x, 2, 0.6))
	add_child(_fog_wall)
