extends SceneTree
## Prueba de la pantalla de creación de personaje: nombre, aspecto, vista previa 3D y paso
## al bosque. No toca la partida real.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/character_creation_test.gd

var _failures := 0
var _checks := 0
var game: Node
var screen: Node


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	screen = load(Scenes.CHARACTER_CREATION).instantiate()
	root.add_child(screen)
	current_scene = screen
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: " + message)


func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await process_frame


## Punto de la ventana (en fracciones de su tamaño). Los eventos van en píxeles de la
## ventana, que Godot escala a la pantalla base del proyecto.
func screen_point(fx: float, fy: float) -> Vector2:
	return Vector2(root.size) * Vector2(fx, fy)


## Pasa un punto de la interfaz (pantalla base) a píxeles de la ventana.
func to_window(point: Vector2) -> Vector2:
	return point * Vector2(root.size) / root.get_visible_rect().size


## El punto se ve en la zona libre (fuera del panel) y delante de la cámara.
func shows_in_free_area(point: Vector3) -> bool:
	var camera: Camera3D = screen.get("_camera")
	if camera.is_position_behind(point):
		return false
	var free: Rect2 = screen.call("_free_rect", root.get_visible_rect().size)
	return free.has_point(camera.unproject_position(point))


func _run() -> void:
	await wait(0.3)
	var hero = screen.hero
	check(not HeroModel.is_available() or hero != null, "la vista previa usa el modelo del protagonista")
	var start: Button = screen.get("_start_button")
	check(start.disabled, "sin nombre no se puede empezar")
	check(not screen.start_adventure(), "start_adventure falla sin nombre")
	check(not game.has_character(), "sin nombre no se crea el personaje")

	# El editor cambia el borrador y el modelo, no la partida.
	var hair_in_game: String = game.appearance["pelo"]
	screen.editor.step("pelo", 1)
	check(screen.draft.appearance["pelo"] != hair_in_game, "el editor cambia el peinado del borrador")
	check(game.appearance["pelo"] == hair_in_game, "la partida no cambia hasta pulsar «Comenzar»")
	if hero:
		check(hero.get_hair() == screen.draft.appearance["pelo"], "la vista previa enseña el peinado elegido")
	screen.randomize_look()
	if hero:
		var face: Dictionary = hero.get_face()
		check(face["barba"] == screen.draft.appearance["barba"] and face["ojos"] == screen.draft.appearance["ojos"],
			"el aspecto al azar se ve en la vista previa")
		check(hero.get_skin_color().is_equal_approx(screen.draft.color("color_piel")), "el color de piel al azar se ve")

	# El panel está dividido en ventanas: solo se ve una, y entre todas están todos los rasgos.
	var pages: Dictionary = screen.editor.get("_pages")
	var tabs: Dictionary = screen.editor.get("_tabs")
	check(screen.editor.window_ids() == ["nombre", "cuerpo", "piel", "pelo", "ojos", "cara"] + (["marcas"] if HeroModel.ADULT else []), "las ventanas salen en orden")
	check(screen.editor.current_window() == "nombre", "se empieza en la ventana del nombre")
	for id in screen.editor.window_ids():
		screen.editor.open_window(id)
		var visible_pages := pages.keys().filter(func(p): return pages[p].is_visible_in_tree())
		check(visible_pages == [id], "la ventana «%s» se abre sola" % id)
		var lit := tabs.keys().filter(func(t): return tabs[t].button_pressed)
		check(lit == [id], "solo queda encendido el botón de la ventana «%s» (%s)" % [id, lit])
	(tabs["pelo"] as Button).button_pressed = true
	(tabs["pelo"] as Button).pressed.emit()
	check(screen.editor.current_window() == "pelo", "pulsar un botón abre su ventana")
	var editable := []
	for window in AppearanceEditor.WINDOWS:
		for row in window[2]:
			editable.append(row[0])
	editable.sort()
	var traits := CharacterProfile.APPEARANCE_KEYS.duplicate()
	traits.sort()
	check(editable == traits, "cada rasgo está en una ventana, y solo en una")
	screen.editor.open_window("cuerpo")
	check(screen.get("_frame") == "cuerpo", "la ventana del cuerpo enseña el cuerpo entero")
	check(start.disabled and start.text.contains("nombre"), "fuera de la ventana del nombre, el botón avisa de que falta")
	screen.editor.open_window("pelo")
	check(screen.get("_frame") == "cara", "la ventana del pelo enseña la cara")
	check(not screen.start_adventure() and screen.editor.current_window() == "nombre",
		"si falta el nombre se vuelve a su ventana")

	# En PC (apaisado, panel a la derecha) y en el móvil (vertical, panel abajo), la cámara
	# encuadra la cara y luego el cuerpo entero en la zona que deja libre el panel.
	for layout in [[Vector2i(1280, 720), true, "en PC"], [Vector2i(720, 1280), false, "en el móvil"]]:
		root.size = layout[0]
		screen.set_frame("cara")
		await wait(1.2)
		check(screen.get("_wide") == layout[1], "disposición %s" % layout[2])
		check(root.get_visible_rect().encloses((screen.get("_panel") as Control).get_global_rect()),
			"el panel cabe en la pantalla %s" % layout[2])
		if hero == null:
			continue
		check(shows_in_free_area(hero.face_center()), "la cara se ve fuera del panel %s" % layout[2])
		screen.set_frame("cuerpo")
		await wait(1.2)
		var feet: Vector3 = hero.global_position + Vector3(0, 0.05, 0)
		# Altura del personaje en pantalla: la del modelo por la escala del jugador.
		var scale: float = (hero.get_parent() as Node3D).scale.y
		var head: Vector3 = hero.global_position + Vector3(0, HeroModel.MAX_HEIGHT * scale * 0.98, 0)
		check(shows_in_free_area(feet) and shows_in_free_area(head), "el cuerpo entero cabe fuera del panel %s" % layout[2])
	screen.set_frame("cara")

	# Arrastrar con el ratón fuera del panel gira al personaje; sobre el panel no.
	var free: Rect2 = screen.call("_free_rect", root.get_visible_rect().size)
	var yaw_before: float = screen.get("_yaw")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = to_window(free.get_center())
	Input.parse_input_event(press)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = press.position + Vector2(40, 0)
	motion.relative = Vector2(40, 0)
	Input.parse_input_event(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = motion.position
	Input.parse_input_event(release)
	await wait(0.1)
	check(not is_equal_approx(screen.get("_yaw"), yaw_before), "arrastrar gira al personaje")
	var panel: Control = screen.get("_panel")
	yaw_before = screen.get("_yaw")
	press.position = to_window(panel.get_global_rect().get_center())
	Input.parse_input_event(press)
	motion.position = press.position + Vector2(50, 0)
	Input.parse_input_event(motion)
	release.position = motion.position
	Input.parse_input_event(release)
	await wait(0.1)
	check(is_equal_approx(screen.get("_yaw"), yaw_before), "arrastrar sobre el panel no gira al personaje")

	# Nombre: se valida y se limpia.
	screen.set_player_name("<x>")
	check(start.disabled, "un nombre con símbolos no deja empezar")
	var status: Label = screen.get("_name_status")
	check(status.text == CharacterProfile.name_error("<x>"), "se explica por qué no vale el nombre")
	screen.set_player_name("   Brumo   ")
	check(not start.disabled, "con un nombre válido se puede empezar")
	var chosen: Dictionary = screen.draft.appearance.duplicate()
	check(screen.start_adventure(), "se crea el personaje")
	check(game.has_character() and game.character.name == "Brumo", "el personaje se guarda con el nombre limpio")
	check(game.appearance == chosen, "el aspecto elegido pasa a la partida")
	check(not screen.start_adventure(), "no se puede empezar dos veces")

	# Tras la celebración y el fundido se pasa al bosque con ese aspecto.
	var consts: Dictionary = screen.get_script().get_script_constant_map()
	await wait(consts["CELEBRATE_TIME"] + consts["FADE_TIME"] + 0.8)
	var world := current_scene
	check(world != null and world.get("player") != null, "se pasa al bosque")
	if world != null and world.get("player") != null and HeroModel.is_available():
		check(world.player.model().get_hair() == game.appearance["pelo"], "en el bosque se ve el aspecto elegido")
	check(not game.take_welcome(), "el bosque saluda al personaje nuevo (y solo una vez)")

	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
