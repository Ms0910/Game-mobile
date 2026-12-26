extends Node3D
## Mundo 3D: construye el bosque con el Espejo, el muñeco de práctica y el rival, y lleva la cámara, el ataque y los
## avisos.

# --- Cámara en tercera persona -------------------------------------------------
# Va detrás del personaje, mirándolo desde algo más arriba. Nunca sale del mapa (ni
# se mete entre los árboles): si detrás no hay sitio, sube en vez de
# acercarse.
# Se gira con clic derecho, Q/E o el stick derecho; la rueda del ratón acerca y aleja.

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
## Ángulo de visión vertical.
const CAMERA_FOV := 55.0
## Tirón de la vista con cada golpe: velocidad (m/s) por su fuerza y como mucho, la parte de lo que empuja hacia delante que
## la levanta, y el muelle con el que vuelve. Lo que cuenta un golpe que recibe el jugador.
const KICK := 1.2
const KICK_MOST := 4.0
const KICK_AHEAD := 0.4
const KICK_SPRING := Vector2(420.0, 24.0)
const HURT_KICK := 1.3
## Lo que se acerca la vista con un golpe fuerte (grados): por su fuerza y como mucho; y lo rápido que se le pasa.
const PUNCH := Vector2(0.9, 3.0)
const PUNCH_FADE := 9.0
## En el Espejo: ángulo de visión vertical, parte del hueco libre que llena el personaje, y cuánto mira la cámara desde arriba
## (y por x/z, hacia atrás).
const CHARACTER_FOV := 50.0
const CHARACTER_FILL := 0.9
const CHARACTER_CAMERA_RISE := 0.2
## Encuadres del personaje (ancho y alto, en metros): entero y solo la cabeza. El de la
## cabeza se centra algo por encima de la cara, para que entre el pelo.
const BODY_FRAME := Vector2(0.55, 1.0) * HeroModel.MAX_HEIGHT * Player.WORLD_SCALE * 1.12
const FACE_FRAME := HeroModel.FACE_VIEW
const FACE_FRAME_ABOVE := HeroModel.FACE_VIEW_ABOVE
## Rapidez con la que la cámara va y vuelve del Espejo.
const CHARACTER_CAMERA_SMOOTH := 7.0
const CHARACTER_RETURN_TIME := 0.6
## El personaje mira lo que tiene cerca: hasta qué distancia, y cada cuánto elige otra cosa.
const LOOK_RANGE := 5.0
const LOOK_EVERY := 0.6
## Hasta dónde se puede recoger un botín.
const LOOT_RANGE := 2.6
## Y hasta dónde se habla con alguien o se usa una hoguera.
const TALK_RANGE := 2.9
const FIRE_RANGE := 2.6
## Y hasta dónde se lee una estela.
const READ_RANGE := 2.7
## Al despertar o llegar a una hoguera, a qué distancia de ella (m).
const FIRE_GAP := 2.3
## Un personaje solo se muda de hoguera si el jugador no lo ve: a más de esto (m).
const MOVE_UNSEEN := 45.0
## Lo que queda siempre entre la cámara y el suelo, y hasta dónde se ve.
const CAMERA_ABOVE := 0.45
## Y del agua, que se ve desde más cerca sin cortarla.
const CAMERA_WET := 0.22
const CAMERA_FAR := 1600.0

var player: Player
var dummy: TrainingDummy
var rival: Rival
## El rival y los del camino.
var enemies: Array[Rival] = []
## El jefe del final del camino, y los que llama.
var boss: Rival
var helpers: Array[Rival] = []
var campfires: Array[Campfire] = []
var people: Array[Villager] = []
var hud: Hud
var scenery: Scenery
var atmosphere: Atmosphere
var birds: Birds
var ambience: Ambience
var music: Music
var camera: Camera3D
## Giro de la cámara alrededor del eje Y; «adelante» en el mando es hacia donde mira.
var camera_yaw := CAMERA_START_YAW
var camera_pitch := CAMERA_PITCH
var camera_distance := CAMERA_DISTANCE
## Ángulo de visión vertical actual: va poco a poco al que toque (normal o Espejo), así el cambio no da un salto.
var camera_fov := -1.0
## Segundos que le quedan a la cámara para volver girando poco a poco al salir del Espejo.
var _camera_return := 0.0

var _mirror_label: Label3D
var _look_timer := 0.0
var _place_timer := 0.0
var _has_moved := false
## Se ataca con el ratón (se apunta donde esté el puntero) o con teclado o mando (hacia donde mira la cámara).
var _aim_by_mouse := false
var _pointer := Vector2.ZERO
## El poder del suelo que se está poniendo ("" = ninguno), dónde, y el círculo con el que se ve.
var _placing := ""
var _spot := Vector3.ZERO
var _mark: Spells.Seal
var _has_attacked := false
## El nivel que tenía la última vez que se avisó de los poderes nuevos.
var _known_level := 1
var _has_fought := false
var _shake := 0.0
## Tirón de la vista con cada golpe (m, a la derecha y arriba), su velocidad, y lo que se acerca con los fuertes (grados).
var _jolt := Vector2.ZERO
var _jolt_speed := Vector2.ZERO
var _punch := 0.0


func _ready() -> void:
	_known_level = Game.level
	_build_mirror()

	player = Player.new()
	player.position = GameData.PLAYER_SPAWN if Game.fire == 0 else _fire_side(Game.fire)
	if Game.fire > 0:
		_face_fire(Game.fire)
	player.camera_yaw = camera_yaw
	add_child(player)
	_build_map()

	_build_fires()

	hud = Hud.new()
	add_child(hud)
	hud.reset_requested.connect(_on_reset_requested)
	hud.action_requested.connect(_act)
	hud.action_bar().skill_used.connect(_use_skill)
	dummy = TrainingDummy.new()
	add_child(dummy)
	dummy.position = GameData.DUMMY_POS
	# De cara al claro.
	dummy.rotation.y = deg_to_rad(70)
	rival = _add_enemy("rival", GameData.RIVAL_POS)
	for spot: Array in GameData.ENEMY_SPOTS:
		_add_enemy(spot[0], Terrain.on_ground(Terrain.road(spot[1], spot[2], spot[3])), spot[4])
	boss = _add_enemy(GameData.BOSS[0], Terrain.on_ground(GameData.BOSS[1]), GameData.BOSS[2])
	boss.roused.connect(_on_boss_roused)
	boss.raged.connect(_on_boss_raged)
	boss.settled.connect(_send_away)
	boss.quaked.connect(func():
		_shake = maxf(_shake, 0.12)
		Chime.play(self, "temblor"))
	player.hurt.connect(_on_player_hurt)
	player.avoided.connect(Game.mission_event.bind("evitar"))
	player.parried.connect(Game.mission_event.bind("evitar"))
	Game.mission_completed.connect(_on_mission_completed)
	player.downed.connect(_on_player_downed)
	player.looted.connect(_on_looted)
	Game.leveled_up.connect(_on_leveled_up)
	player.bag_full.connect(func(): hud.toast("La mochila está llena"))
	Game.gear_refused.connect(hud.toast)
	if player.combat:
		player.combat.notice.connect(hud.toast)
		player.combat.struck.connect(_kick_view)
		player.spell_cast.connect(func(_id: String): _has_attacked = true)
		player.combat.thunder.connect(func(force: float): _shake = maxf(_shake, force))

	camera = Camera3D.new()
	camera.far = CAMERA_FAR
	add_child(camera)
	_update_camera(1.0)

	if WarmUp.is_needed():
		add_child(WarmUp.new())
	if Game.take_welcome():
		hud.toast("¡Hola, %s! El bosque te estaba esperando." % Game.character.name)
	var news := Game.take_class_news()
	if news != "":
		hud.show_popup("Eres %s" % Game.class_data()["name"], news)


## Solo al probar el juego, no en el exportado: con Ctrl, 1 a 5 cambian el rango del rayo, y 6 a 0 llevan
## al principio de cada zona del mapa; H enseña todos los poderes de la clase, o los vuelve a quitar. Sin Ctrl, los números son de la barra de habilidades.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not OS.is_debug_build() or key == null or not key.pressed or key.echo or not key.ctrl_pressed:
		return
	var rank := key.physical_keycode - KEY_0
	if key.physical_keycode in [KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]:
		visit(posmod(rank - 6, 10))
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == KEY_H:
		Game.set_all_spells(not Game.all_spells)
		get_viewport().set_input_as_handled()
		hud.toast("Poderes: %s" % ("todos" if Game.all_spells else "los de tu nivel"))
	elif rank >= 1 and rank <= GameData.BOLT_RANKS.size():
		get_viewport().set_input_as_handled()
		if Game.class_data()["weapon"] == "varita":
			Game.set_bolt_rank(rank)
			hud.toast("Rayo de rango %d: %s" % [rank, GameData.BOLT_RANKS[rank - 1]])


func _process(delta: float) -> void:
	player.move_input = Vector2.ZERO if hud.is_blocking_input() else Controls.move_vector()
	if Controls.jump_pressed() and not hud.is_blocking_input():
		player.jump()
	_handle_combat()
	_handle_placing()
	_handle_action()
	if player.is_moving():
		_has_moved = true
	_update_camera(delta)
	_shake = move_toward(_shake, 0.0, delta * 0.25)
	_settle_view(delta)
	camera.h_offset = _jolt.x + randf_range(-_shake, _shake)
	camera.v_offset = _jolt.y + randf_range(-_shake, _shake)
	if hud.is_character_open() or hud.spell_book().visible:
		# El Espejo se queda cerrado.
		player.face_target = null
	else:
		_handle_mirror()
	_update_look(delta)
	_update_hint()
	hud.set_health(player.health, player.max_health(), player.ward, player.ward_color())
	hud.set_energy(player.energy, Game.max_energy())
	for id: String in Game.skill_bar:
		if id != "":
			hud.action_bar().core.set_state(id, player.skill_state(id))
	# Con una pantalla abierta no se puede uno defender.
	var calm: bool = hud.is_blocking_input() or hud.is_style_open()
	for enemy in enemies:
		enemy.calm = calm
	if boss.mood == Rival.Mood.FIGHT and not boss.is_down():
		hud.set_boss("%s  ·  Nivel %d" % [boss.data["name"], boss.level], boss.health / boss.full_health)
	else:
		hud.set_boss("")
	_update_music()
	_place_timer -= delta
	if _place_timer <= 0.0:
		_place_timer = 0.5
		Game.mission_event("llegar", "", Terrain.zone_at(player.global_position))
		_place_people()


## La de la zona. Pelear no la cambia, salvo contra el jefe.
func _update_music() -> void:
	music.zone = atmosphere.zone
	music.fight = ""
	for enemy: Rival in [boss] + helpers:
		if enemy.mood == Rival.Mood.FIGHT and not enemy.is_down():
			music.fight = "jefe"
			return


func _update_camera(delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var want_fov := CHARACTER_FOV if hud.is_style_open() else CAMERA_FOV
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera_fov = want_fov if camera_fov < 0.0 else lerpf(camera_fov, want_fov, minf(1.0, delta * CHARACTER_CAMERA_SMOOTH))
	camera.fov = camera_fov - _punch

	# Giro: arrastre con clic derecho, teclas Q/E y stick derecho del mando.
	# Lo que se arrastre con una pantalla abierta (girar al personaje en su ficha) no cuenta.
	var drag := hud.camera_drag.take_rotation()
	var zoom := hud.camera_drag.take_zoom()
	if not hud.is_blocking_input():
		var turn := Controls.camera_vector() * CAMERA_TURN_SPEED * float(Settings.value("camara")) * delta
		camera_yaw = wrapf(camera_yaw - drag.x - turn.x, -PI, PI)
		camera_pitch = clampf(camera_pitch + drag.y + turn.y, CAMERA_PITCH_MIN, CAMERA_PITCH_MAX)
		camera_distance = clampf(camera_distance + zoom, CAMERA_DISTANCE_MIN, CAMERA_DISTANCE_MAX)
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
	var target := _clear_view(pivot, pivot + back * horizontal + Vector3(0, height, 0))
	camera.global_position = _above_ground(camera.global_position.lerp(target, minf(1.0, delta * 12.0)))
	var look := Basis.looking_at(pivot + Vector3(0, CAMERA_LOOK_ABOVE, 0) - camera.global_position, Vector3.UP)
	if _camera_return > 0.0:
		# Al volver del Espejo la cámara gira poco a poco, no de golpe.
		_camera_return -= delta
		look = camera.global_basis.slerp(look, minf(1.0, delta * CHARACTER_CAMERA_SMOOTH * 1.5)).orthonormalized()
	camera.global_basis = look


## A dónde puede ir la cámara: por encima del suelo y sin meterse detrás de una loma o de un tronco grueso.
func _clear_view(pivot: Vector3, target: Vector3) -> Vector3:
	target = _above_ground(target)
	var way := target - pivot
	var far := way.length()
	way /= far
	var free := Terrain.hit(pivot, way, far, CAMERA_ABOVE * 0.5)
	var ray := PhysicsRayQueryParameters3D.create(pivot, target, Layers.CAMERA)
	var wall := get_world_3d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		free = minf(free, pivot.distance_to(wall["position"]) - 0.3)
	return pivot + way * maxf(free, minf(far, 1.0))


## Por encima del suelo y del agua. Si nada por debajo del puente, el suelo es el del río: si no, la cámara saltaría al tablero.
func _above_ground(at: Vector3) -> Vector3:
	var where := Vector3(at.x, player.global_position.y, at.z) if player.is_swimming() else at
	return Vector3(at.x, maxf(at.y, maxf(Terrain.floor_at(where) + CAMERA_ABOVE, Water.level(where) + CAMERA_WET)), at.z)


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
	camera.global_position = _above_ground(camera.global_position.lerp(target, k))
	camera.global_basis = camera.global_basis.slerp(Basis.looking_at(forward, Vector3.UP), k).orthonormalized()


## Distancia en planta que cabe desde `from` en la dirección `dir` sin salir del
## mapa: dentro del borde de árboles.
func _camera_room(from: Vector3, dir: Vector3) -> float:
	var area := GameData.BOUNDS.grow(-CAMERA_EDGE_MARGIN)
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

## Ratón, tecla o botón de atacar. Lo que cae en la interfaz no llega aquí.
func _unhandled_input(event: InputEvent) -> void:
	Controls.setup()
	if player.combat == null or hud.is_blocking_input():
		return
	if event.is_action_pressed(Controls.ATTACK):
		_attack(event is InputEventMouseButton)
	elif event.is_action_pressed(Controls.STOW):
		_use_skill("arma", true)
	elif event.is_action_pressed(Controls.BLOCK):
		_use_skill("bloqueo", true)
	elif event.is_action_pressed(Controls.DODGE):
		_use_skill("esquiva", true)


## Hace una habilidad (GameData.SKILLS o SPELLS), con su tecla o desde la barra. `on` = false: la suelta, que cuenta siempre.
func _use_skill(id: String, on: bool) -> void:
	if player.combat == null or (on and (hud.is_blocking_input() or _is_afloat())):
		return
	if on:
		_stop_placing()
	if GameData.SPELLS.has(id):
		_use_spell(id, on)
		return
	match id:
		"ataque":
			if on:
				_attack(false)
			else:
				player.combat.release()
		"bloqueo":
			player.combat.guard(on)
		"esquiva" when on:
			player.dodge()
		"salto" when on:
			player.jump()
		"arma" when on:
			player.combat.toggle()


## Nadando no puede hacer nada de eso, y se le dice.
func _is_afloat() -> bool:
	if player.is_swimming():
		hud.toast("Nadando no puedes: sal a donde hagas pie")
	return player.is_swimming()


## Los del suelo enseñan el círculo mientras se mantiene la tecla y salen al soltarla; los demás, al pulsarla.
func _use_spell(id: String, on: bool) -> void:
	var how: Dictionary = GameData.SPELLS[id]
	if not on:
		if _placing == id:
			_spot = _spell_spot(how["range"])
			_stop_placing()
			player.cast(id, _spot)
		return
	if player.spell_trouble(id) != "":
		hud.toast(player.spell_trouble(id))
		return
	if how["how"] == "suelo" and player.can_fight():
		_placing = id
		_mark = Spells.Seal.new(how["color"], how["reach"])
		add_child(_mark)
		_mark.settle(_spell_spot(how["range"]))
		_mark.open(0.15)
		return
	_aim_by_mouse = _points_at_world()
	player.combat.aim = _aim_point()
	player.cast(id)


## El círculo sigue al puntero. Con una pantalla delante o en el suelo, se quita sin lanzar nada.
func _handle_placing() -> void:
	if _placing == "":
		return
	if hud.is_blocking_input() or hud.is_style_open() or not player.can_fight():
		_stop_placing()
		return
	_spot = _spell_spot(GameData.SPELLS[_placing]["range"])
	_mark.settle(_spot)


func _stop_placing() -> void:
	_placing = ""
	if _mark:
		_mark.queue_free()
		_mark = null


## Si el puntero está en el mundo, y no encima de la barra (o aún no se ha movido).
func _points_at_world() -> bool:
	return _pointer != Vector2.ZERO and not hud.action_bar().covers(_pointer)


## Dónde se pone un poder del suelo: donde señala el puntero o, con él en la barra, donde mira la cámara. Nunca más lejos de `far`.
func _spell_spot(far: float) -> Vector3:
	var point := _pointer if _points_at_world() else get_viewport().get_visible_rect().size * Vector2(0.5, 0.42)
	var from := camera.project_ray_origin(point)
	var way := camera.project_ray_normal(point)
	var ground := from + way * Terrain.hit(from, way, 60.0)
	var me := player.global_position
	return Terrain.on_ground(me + Vector3(ground.x - me.x, 0, ground.z - me.z).limit_length(far))


## `by_mouse`: apunta a donde está el puntero; si no, hacia donde mira la cámara.
func _attack(by_mouse: bool) -> void:
	if _is_afloat():
		return
	_stop_placing()
	_aim_by_mouse = by_mouse
	player.combat.aim = _aim_point()
	player.combat.press()
	_has_attacked = _has_attacked or player.combat.is_drawn()


## Sigue al puntero para apuntar. Soltar cuenta aunque esté ya encima de un botón.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = (event as InputEventMouse).position
	if player and player.combat and InputMap.has_action(Controls.ATTACK) and event.is_action_released(Controls.ATTACK):
		player.combat.release()
	if player and player.combat and InputMap.has_action(Controls.BLOCK) and event.is_action_released(Controls.BLOCK):
		player.combat.guard(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and player and player.combat:
		player.combat.release()
		player.combat.guard(false)


func _handle_combat() -> void:
	if player.combat == null:
		return
	if hud.is_blocking_input() or hud.is_style_open():
		player.combat.stop()
	else:
		player.combat.aim = _aim_point()


## Enseña lo que se tiene al lado (un botín, alguien con quien hablar o una hoguera) y lo hace con la tecla o el botón.
func _handle_action() -> void:
	var pressed := Input.is_action_just_pressed(Controls.LOOT)
	if hud.is_talking():
		hud.set_action("")
		if pressed:
			hud.talk_panel().advance()
		return
	var near := _near_action()
	if near.is_empty():
		hud.set_action("")
		return
	hud.set_action(near["text"], near["color"])
	if pressed:
		(near["do"] as Callable).call()


func _act() -> void:
	var near := _near_action()
	if not near.is_empty():
		(near["do"] as Callable).call()


## Lo que se puede hacer aquí: {text, color, do}, o {} si nada. El botín manda; si no, lo que esté más cerca.
func _near_action() -> Dictionary:
	var loot := _near_loot()
	if loot:
		return {"text": "Recoger: %s" % loot.title(), "color": loot.color(), "do": player.collect.bind(loot)}
	if player.is_collecting() or player.is_stunned() or player.is_swimming() or hud.is_blocking_input() or hud.is_style_open():
		return {}
	var best := {}
	var best_part := 1.0
	for one in people:
		var part := one.global_position.distance_to(player.global_position) / TALK_RANGE
		if part < best_part:
			best_part = part
			best = {"text": "Hablar con %s" % one.data["name"], "color": Color("b9f5c8"), "do": _talk_to.bind(one)}
	for one: Dictionary in GameData.MEMORIES:
		var part := Landmarks.memory_at(one).distance_to(player.global_position) / (READ_RANGE + float(one.get("wide", 0.0)))
		if part < best_part:
			best_part = part
			best = {"text": "Leer", "color": Color("9ff0d4"), "do": _read.bind(one)}
	for i in campfires.size():
		var part := campfires[i].global_position.distance_to(player.global_position) / FIRE_RANGE
		if part < best_part:
			best_part = part
			best = {"text": "Descansar" if campfires[i].lit else "Encender la hoguera", "color": Color("ffc07a"), "do": _use_fire.bind(i)}
	return best


## El botín más cercano que puede recoger ahora (null si no hay).
func _near_loot() -> LootDrop:
	if player.is_collecting() or player.is_stunned() or player.is_swimming() or hud.is_blocking_input() or hud.is_style_open():
		return null
	var best: LootDrop = null
	var best_distance := LOOT_RANGE
	for drop: LootDrop in get_tree().get_nodes_in_group(LootDrop.GROUP):
		var distance := drop.global_position.distance_to(player.global_position)
		if drop.is_ready() and distance < best_distance:
			best = drop
			best_distance = distance
	return best


## A dónde se apunta: el blanco que quede cerca de la mira y, si no hay, el suelo a la altura del pecho.
func _aim_point() -> Vector3:
	var point := _pointer
	if not _aim_by_mouse:
		point = get_viewport().get_visible_rect().size * Vector2(0.5, 0.42)
	var from := camera.project_ray_origin(point)
	var way := camera.project_ray_normal(point)
	var chest := Vector3(0, 1.2, 0)
	var best: Variant = null
	# Con teclado o mando ayuda más.
	var best_angle := 0.05 if _aim_by_mouse else 0.45
	for target: Node3D in get_tree().get_nodes_in_group(FighterCombat.FOES):
		var to: Vector3 = target.center() - from
		if to.dot(way) <= 0.0 or target.is_down():
			continue
		var near: Array = target.nearest(from, from + way * 40.0)
		var angle := maxf(float(near[1]) - FighterCombat.RADIUS, 0.0) / to.length()
		if angle < best_angle:
			best = near[0] if _aim_by_mouse else target.center()
			best_angle = angle
	if best != null:
		return best
	var me := player.global_position
	var ground := from + way * Terrain.hit(from, way, 40.0)
	var out := Vector3(ground.x - me.x, 0, ground.z - me.z)
	if out.length() < 1.2:
		out = Vector3(way.x, 0, way.z).normalized() * 6.0
	return Terrain.on_ground(me + out.limit_length(22.0)) + chest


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
	# Así se anda según lo que se ve: hacia abajo es acercarse a la cámara.
	camera_yaw = atan2(dir.x, dir.z)
	player.camera_yaw = camera_yaw
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var free := hud.style_free_rect()
	if hud.style_shows_body():
		_frame_player(delta, view, free, dir, _body_center(), BODY_FRAME)
	else:
		_frame_player(delta, view, free, dir, player.face_position() + Vector3(0, FACE_FRAME_ABOVE, 0), FACE_FRAME)


## Qué mira el personaje: a la cámara en el Espejo; en el bosque, al rival o al muñeco si están cerca.
func _update_look(delta: float) -> void:
	if hud.is_style_open():
		player.look_at_point(camera.global_position)
		_look_timer = 0.0
		return
	if player.is_collecting():
		player.look_at_point(player.loot_point())
		_look_timer = 0.0
		return
	if player.combat and player.combat.is_attacking():
		player.look_at_point(player.combat.aim)
		_look_timer = 0.3
		return
	_look_timer -= delta
	if _look_timer > 0.0:
		return
	_look_timer = LOOK_EVERY
	var points: Array[Vector3] = []
	for target: Node3D in get_tree().get_nodes_in_group(FighterCombat.FOES):
		if not target.is_down():
			points.append(target.center() + Vector3(0, 0.35, 0))
	for drop: LootDrop in get_tree().get_nodes_in_group(LootDrop.GROUP):
		if drop.is_ready():
			points.append(drop.neck())
	for one in people:
		points.append(one.head())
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
		text = "Muévete con WASD o las flechas · gira la cámara con clic derecho o Q/E"
	elif Game.mission == 0 and not Game.mission_taken:
		text = "Acércate a la hoguera y habla con %s  ·  G" % GameData.PEOPLE["enebro"]["name"]
	elif not _has_attacked:
		text = Game.class_data()["hint"]
	elif not _has_fought:
		text = "El rival del patio te atacará si te acercas · %sMayús esquiva" % ("V bloquea · " if Game.has_move("bloqueo") else "")
	hud.set_hint(text)


# --- Hogueras y personajes ------------------------------------------------------

## Las hogueras, el campamento de la primera y la gente.
func _build_fires() -> void:
	for i in GameData.CAMPFIRES.size():
		var fire := Campfire.new()
		fire.position = _fire_at(i)
		add_child(fire)
		campfires.append(fire)
		if Game.is_fire_lit(i):
			fire.ignite(true)
			ambience.add_fire(fire.position + Vector3(0, 0.4, 0))
	var camp := Camp.new()
	camp.position = _fire_at(0)
	add_child(camp)
	for id: String in GameData.PEOPLE:
		var one := Villager.create(id, player)
		people.append(one)
		_stand(one)
		add_child(one)
	_place_people()


static func _fire_at(which: int) -> Vector3:
	var at: Vector2 = GameData.CAMPFIRES[which]["at"]
	return Terrain.on_ground(Vector3(at.x, 0, at.y))


## Junto a esa hoguera, por el lado del camino.
static func _fire_side(which: int) -> Vector3:
	var at := _fire_at(which)
	var arm := Terrain.arm_of(at.x, at.z)
	var way := Terrain.road(arm, Terrain.to_arm(arm, at.x, at.z).y) - at
	return Terrain.on_ground(at + Vector3(way.x, 0, way.z).normalized() * FIRE_GAP)


## La cámara, detrás del jugador y mirando a esa hoguera, algo de lado para que no la tape.
func _face_fire(which: int) -> void:
	var back := _fire_side(which) - _fire_at(which)
	camera_yaw = wrapf(atan2(back.x, back.z) + 0.55, -PI, PI)
	player.camera_yaw = camera_yaw


## Lo pone en la hoguera que le toca, de cara a ella.
func _stand(one: Villager) -> void:
	var spot := Game.person_spot(one.id)
	var fire := _fire_at(spot[0])
	var off: Vector2 = spot[1]
	one.position = Terrain.on_ground(fire + Vector3(off.x, 0, off.y))
	one.rest_turn = atan2(off.x, off.y)


## Quién tiene algo que encargar; y los que ya deberían estar en otra hoguera, se van cuando no se les ve.
func _place_people(at_once := false) -> void:
	var giver := Game.mission_giver()
	for one in people:
		one.has_news = one.id == giver
		var goes := _fire_at(Game.person_spot(one.id)[0])
		if one.position.distance_to(goes) < 8.0:
			continue
		var here := player.global_position
		if at_once or (here.distance_to(one.position) > MOVE_UNSEEN and here.distance_to(goes) > MOVE_UNSEEN):
			_stand(one)


## Habla: encarga la misión si le toca y, si no, cuenta algo. Tomillo, además, vende.
func _talk_to(one: Villager) -> void:
	var answers := []
	var pages: Array = Game.person_idle(one.id)
	if Game.mission_giver() == one.id:
		pages = Game.mission_data()["say"]
		answers.append(["Acepto", _take_mission])
	if one.data["shop"]:
		answers.append(["Ver qué vende", hud.open_shop])
	if answers.is_empty() or Game.mission_giver() != one.id:
		answers.append(["Hasta luego", Callable()])
	hud.talk(one.data["name"], pages.map(Game.speak), answers)


## Lee una estela del micelio.
func _read(one: Dictionary) -> void:
	hud.talk(one["title"], one["text"], [["Seguir el camino", Callable()]])


func _take_mission() -> void:
	Game.take_mission()
	_place_people()
	hud.toast("Misión nueva: %s" % Game.mission_data()["name"])


func _in_fight() -> bool:
	return enemies.any(func(enemy: Rival) -> bool: return enemy.mood == Rival.Mood.FIGHT and not enemy.is_down())


## Enciende la hoguera o descansa en ella: cura, se despierta ahí al caer y desde ahí se va a las otras.
func _use_fire(which: int) -> void:
	if _in_fight():
		hud.toast("Con enemigos encima no hay quien descanse")
		return
	var fire := campfires[which]
	var place: String = GameData.CAMPFIRES[which]["name"]
	var kindled := not fire.lit
	if kindled:
		Game.light_fire(which)
		fire.ignite()
		ambience.add_fire(fire.position + Vector3(0, 0.4, 0))
		Chime.play(self, "hoguera")
	Game.rest_at(which)
	player.health = player.max_health()
	if kindled:
		hud.toast("Hoguera encendida: %s\nSi caes, despertarás aquí" % place)
		return
	var answers := [["Seguir el camino", Callable()]]
	for i in campfires.size():
		if i != which and campfires[i].lit:
			answers.append(["Ir a: %s" % GameData.CAMPFIRES[i]["name"], travel.bind(i)])
	var text := "Descansas junto al fuego y te curas del todo. Si caes, despertarás aquí."
	text += " Por el micelio puedes ir a cualquier hoguera que hayas encendido." if answers.size() > 1 else " Cuando enciendas más hogueras, podrás ir de una a otra."
	hud.talk(place, [text], answers)


## Va a otra hoguera encendida, fundiendo a negro.
func travel(which: int) -> void:
	hud.through_black(func():
		Game.rest_at(which)
		_arrive(which))


func _arrive(which: int) -> void:
	player.global_position = _fire_side(which)
	player.push(Vector3.ZERO)
	_face_fire(which)
	_place_people(true)
	atmosphere.jump()
	_on_zone_entered(Terrain.zone_at(player.global_position))
	_update_camera(1.0)


## Al caer, el bosque lo lleva a la última hoguera en la que descansó, y ahí se levanta.
func _on_player_downed() -> void:
	hud.toast("Has caído…")
	var wait := create_tween()
	wait.tween_interval(GameData.PLAYER_DOWN_TIME - 0.75)
	wait.tween_callback(func(): hud.through_black(func():
		_arrive(Game.fire)
		hud.toast("El bosque te ha traído de vuelta")))


# --- Combate con el rival -------------------------------------------------------

## Un golpe hacia `way` tira de la vista hacia ese lado, y los fuertes la acercan.
func _kick_view(way: Vector3, force: float) -> void:
	var view := camera.global_basis
	_jolt_speed = (_jolt_speed + Vector2(way.dot(view.x), way.dot(view.y) - way.dot(view.z) * KICK_AHEAD) * KICK * force).limit_length(KICK_MOST)
	if force >= FighterCombat.HEAVY:
		_punch = minf(force * PUNCH.x, PUNCH.y)


func _settle_view(delta: float) -> void:
	var next := Spring.step(_jolt, _jolt_speed, Vector2.ZERO, KICK_SPRING.x, KICK_SPRING.y, delta, 0.008)
	_jolt = next[0]
	_jolt_speed = next[1]
	_punch *= exp(-delta * PUNCH_FADE)


func _on_player_hurt(_amount: int) -> void:
	_has_fought = true
	_kick_view(player.hit_way, HURT_KICK)
	hud.flash_hurt()


func _add_enemy(kind: String, at: Vector3, level := 0) -> Rival:
	var enemy := Rival.create(kind, at, player, level)
	enemies.append(enemy)
	add_child(enemy)
	enemy.defeated.connect(_on_enemy_defeated.bind(enemy))
	return enemy


func _on_mission_completed(done: Dictionary) -> void:
	Chime.play(self, "mision")
	var text := "Misión cumplida: %s. +%d de experiencia y +%d monedas" % [done["name"], done["xp"], Game.mission_coins(done)]
	var gift := Game.mission_item(done)
	if gift != "":
		var gear: Dictionary = GameData.GEAR[gift]
		if Game.add_gear(gift, Game.level) > 0:
			text += "\nTe dan: %s (%s)" % [gear["name"], GameData.RARITIES[gear["rarity"]]["name"]]
		else:
			# No cabe: se queda en el suelo.
			LootDrop.drop(self, player.global_position, player.global_position, [gift] as Array[String], Game.level)
			text += "\nTe dan: %s, pero la mochila está llena. Lo tienes a los pies" % gear["name"]
	if Game.mission_giver() != "":
		text += "\n%s" % Game.mission_text()
	hud.toast(text)
	if done.get("who", "") == boss.kind:
		var wait := create_tween()
		wait.tween_interval(3.5)
		wait.tween_callback(func():
			hud.show_popup("¡El Rey de Ceniza ha caído!", "Se apaga el Corazón de Raíz, y por debajo de la ceniza vuelve a correr un hilo blanco. %s le dijo que no al rey dos veces, y esta vez el bosque no ha tenido que traer a nadie de vuelta.\n\nEl rey volverá a levantarse, y el camino siempre necesita quien lo guarde." % Game.character.name))


func _on_boss_roused() -> void:
	Chime.play(self, "jefe")
	hud.toast("El Rey de Ceniza te ha visto. Cuando el suelo se ponga rojo, sal de ahí o salta")


## A media vida llama a dos más, que se van si la pelea acaba.
func _on_boss_raged() -> void:
	var rage: Dictionary = boss.data["rage"]
	hud.toast("¡El Rey de Ceniza se enfurece y llama a los suyos!")
	_send_away()
	for i in int(rage["count"]):
		var side := 1.0 if i % 2 == 0 else -1.0
		var helper := _add_enemy(rage["call"], Terrain.on_ground(boss.global_position + Vector3(side * 5.0, 0, -2.0)), rage["level"])
		helper.data = helper.data.duplicate()
		helper.data["see"] = 30.0
		helper.data["leash"] = 60.0
		helpers.append(helper)
		CombatFx.burst(self, helper.center(), Color("ff7a3a"), 30, 3.0, 2.5, 0.05)


func _send_away() -> void:
	for helper in helpers:
		_dismiss(helper)
	helpers.clear()


func _dismiss(helper: Rival) -> void:
	enemies.erase(helper)
	CombatFx.burst(self, helper.center(), Color("8a8078"), 24, 2.0)
	helper.queue_free()


## Sube de nivel: se cura del todo y se nota.
func _on_leveled_up(level: int) -> void:
	if not player.is_down():
		player.health = player.max_health()
		player.energy = Game.max_energy()
	CombatFx.rise(player)
	Chime.play(self, "nivel")
	var growth: Dictionary = Game.class_data()["growth"]
	var text := "¡Nivel %d! +%d de vida y +%d de ataque" % [level, growth["vida"], growth["ataque"]]
	if Game.class_data()["weapon"] == "varita" and (level - 1) % GameData.LEVELS_PER_BOLT == 0:
		text += "\nTu varita lanza ahora: %s" % GameData.BOLT_RANKS[Game.bolt_rank - 1]
	for id in Game.spells_since(_known_level):
		text += "\nPoder nuevo: %s (libro: tecla H)" % GameData.SPELLS[id]["name"]
	_known_level = level
	hud.toast(text)


func _on_enemy_defeated(enemy: Rival) -> void:
	_has_fought = true
	Game.add_victory()
	var gained := Game.kill_experience(enemy.level, enemy.data.get("worth", 1.0))
	var coins := Game.kill_coins(enemy.level, enemy.data.get("worth", 1.0))
	Game.gain_coins(coins)
	var prize := "+%d de experiencia y +%d monedas" % [gained, coins] if Game.level < GameData.MAX_LEVEL else "+%d monedas" % coins
	hud.toast("¡Has derribado %s! %s" % [enemy.data["fallen"], prize])
	Game.gain_experience(gained)
	Game.mission_event("derribar", enemy.kind)
	if enemy == boss:
		_send_away()
	elif enemy in helpers:
		# No se vuelve a levantar.
		helpers.erase(enemy)
		var away := create_tween()
		away.tween_interval(3.0)
		away.tween_callback(_dismiss.bind(enemy))
	LootDrop.spawn(self, enemy.global_position, player.global_position, enemy.kind, enemy.level, Game.hero_class)


func _on_looted(items: Array[String]) -> void:
	var names := items.map(func(id: String) -> String:
		var gear: Dictionary = GameData.GEAR[id]
		return "%s (%s)" % [gear["name"], GameData.RARITIES[gear["rarity"]]["name"]])
	hud.toast("Has conseguido: %s" % ", ".join(names))


## Partida nueva: se borra todo y se vuelve a crear el personaje.
func _on_reset_requested() -> void:
	Game.delete_save()
	get_tree().change_scene_to_file(Scenes.CHARACTER_CREATION)


# --- Construcción del escenario ----------------------------------------------

## Suelo, plantas, cielo y luz. Todo sigue al jugador.
func _build_map() -> void:
	var terrain := Terrain.new()
	add_child(terrain)
	add_child(Buildings.new())
	scenery = Scenery.new()
	scenery.follow = player
	add_child(scenery)
	for look: ShaderMaterial in [terrain.ground, terrain.swamp]:
		look.set_shader_parameter("painted", scenery.light_map)
	var air := Air.new()
	air.follow = player
	air.scenery = scenery
	add_child(air)
	birds = Birds.new()
	birds.follow = player
	birds.scenery = scenery
	add_child(birds)
	var lamps := Lamps.new()
	lamps.follow = player
	lamps.all = scenery.lamps
	add_child(lamps)
	atmosphere = Atmosphere.new()
	atmosphere.shaded = [terrain.ground] as Array[ShaderMaterial]
	for leaves in Scenery.leaves():
		Terrain.dress(leaves)
		atmosphere.shaded.append(leaves)
	atmosphere.pool = terrain.swamp
	atmosphere.follow = player
	add_child(atmosphere)
	atmosphere.entered.connect(_on_zone_entered)
	ambience = Ambience.new()
	ambience.follow = player
	ambience.birds = birds
	ambience.lamps = scenery.lamps
	add_child(ambience)
	music = Music.new()
	add_child(music)


func _on_zone_entered(zone: int) -> void:
	var data: Dictionary = GameData.ZONES[zone]
	hud.toast("%s · Nivel %d a %d" % [data["name"], data["levels"].x, data["levels"].y])


## Lleva al jugador al camino, al principio de una zona (para probar).
func visit(zone: int) -> void:
	var at := GameData.PLAYER_SPAWN
	if zone > 0:
		at = Terrain.road(zone, Terrain.BORDER + 60.0)
	player.global_position = Terrain.on_ground(at)
	atmosphere.jump()
	_on_zone_entered(zone)


## Círculo del Espejo, junto a la salida.
func _build_mirror() -> void:
	var spot := Node3D.new()
	spot.position = GameData.MIRROR_POS
	add_child(spot)
	spot.add_child(Props.disc(GameData.MIRROR_RADIUS, Color("1d2b45")))
	spot.add_child(Props.ring(GameData.MIRROR_RADIUS, 0.1, Color("8fd8ff")))
	_mirror_label = Props.label("Espejo", Vector3(0, 0.6, 0), 52, Color("c9eeff"))
	spot.add_child(_mirror_label)
