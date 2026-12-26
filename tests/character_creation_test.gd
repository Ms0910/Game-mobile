extends SceneTree
## Prueba de la pantalla de creación de personaje: clase, nombre, aspecto, vista previa 3D y paso al bosque. No toca la partida real.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/character_creation_test.gd
## Al final se puede decir con qué clase se acaba empezando: «-- arquero».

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


## Elegir clase: la tarjeta, lo que se lee, el equipo del muñeco y que la partida no cambie hasta empezar.
func test_classes(hero: Node3D) -> void:
	var page: Node = screen.get("_classes")
	check(screen.current_step() == "clase" and page.is_visible_in_tree(), "se empieza eligiendo la clase")
	check(page.current() == GameData.DEFAULT_CLASS, "hay una clase elegida desde el principio")
	check(not screen.choose_class("panadero"), "una clase que no existe no se puede elegir")
	var cards: Dictionary = page.get("_cards")
	check(cards.keys() == GameData.CLASSES.keys(), "hay una tarjeta por clase")
	for who: String in ["arquero", "hechicero", "guerrero"]:
		var data: Dictionary = GameData.CLASSES[who]
		(cards[who] as Button).pressed.emit()
		check(screen.draft.hero_class == who and page.current() == who, "pulsar su tarjeta elige la clase «%s»" % who)
		check(cards.keys().filter(func(one): return cards[one].button_pressed) == [who], "solo queda encendida la tarjeta «%s»" % who)
		(cards[who] as Button).button_pressed = false
		check((cards[who] as Button).button_pressed, "pulsarla otra vez no la apaga")
		check(game.hero_class == GameData.DEFAULT_CLASS, "la partida no cambia de clase hasta empezar")
		var written := page.find_children("*", "Label", true, false).map(func(one: Label): return one.text)
		for text: String in [data["role"], data["text"], str(data["stats"]["vida"]), "Solo usa %s" % data["wields"]]:
			check(written.has(text), "se lee «%s»" % text)
		# Sus poderes, cada uno con lo que hace.
		var icons: Array = page.get("_powers").get_children()
		check(icons.map(func(one): return one.id) == Array(GameData.powers_of(who)), "se enseñan los poderes de su clase")
		for icon: Control in icons:
			icon.mouse_entered.emit()
			check(page.power() == icon.id and (page.get("_power_text") as Label).text == GameData.SPELLS[icon.id]["text"], "se lee lo que hace «%s»" % icon.id)
			check((page.get("_power_text") as Label).get_line_count() <= 3, "lo que hace «%s» cabe en tres líneas" % icon.id)
		if hero == null:
			continue
		check(hero.combat().kind == data["weapon"], "el muñeco lleva el arma de su clase")
		await wait(4.0)
		check(hero.combat().drawn or data["weapon"] == "varita", "y la tiene en la mano")
	if hero:
		screen.open_step("aspecto")
		await wait(1.0)
		check(not hero.combat().drawn, "en el aspecto se guarda el arma")
		screen.open_step("clase")
		await wait(1.0)
		check(hero.combat().drawn, "y al volver a la clase la saca")


## Los colores se eligen de una fila de muestras.
func test_colors(hero: Node3D) -> void:
	for key: String in CharacterProfile.COLOR_KEYS:
		var swatches: Dictionary = screen.editor.get("_rows")[key]["swatches"]
		check(swatches.keys() == CharacterProfile.options(key), "hay una muestra por cada «%s»" % key)
		var last: String = swatches.keys()[-1]
		(swatches[last] as Button).pressed.emit()
		check(screen.draft.appearance[key] == last, "pulsar una muestra pone ese «%s»" % key)
	if hero:
		check(hero.get_skin_color().is_equal_approx(screen.draft.color("color_piel")), "el color elegido se ve en el muñeco")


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

	await test_classes(hero)
	await test_colors(hero)

	# El aspecto está dividido en ventanas: solo se ve una, y entre todas están todos los rasgos.
	screen.open_step("aspecto")
	check(screen.current_step() == "aspecto" and not screen.get("_classes").is_visible_in_tree(), "el paso del aspecto esconde el de la clase")
	var pages: Dictionary = screen.editor.get("_pages")
	var tabs: Dictionary = screen.editor.get("_tabs")
	check(screen.editor.window_ids() == ["cuerpo", "piel", "pelo", "ojos", "cara"] + (["marcas"] if HeroModel.ADULT else []), "las ventanas salen en orden")
	check(screen.editor.current_window() == "cuerpo", "se empieza en la ventana del cuerpo")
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
	check(start.disabled and start.text.contains("nombre"), "el botón avisa de que falta el nombre")
	screen.editor.open_window("pelo")
	check(screen.get("_frame") == "cara", "la ventana del pelo enseña la cara")
	check(not screen.start_adventure() and (screen.get("_name_edit") as LineEdit).is_visible_in_tree(), "sin nombre no se empieza, y su campo está a la vista")
	screen.open_step("clase")
	check(screen.get("_frame") == "cuerpo", "al volver a la clase se ve el cuerpo entero")

	# Con la ventana apaisada y con media pantalla (más alta que ancha), la cámara encuadra
	# la cara y luego el cuerpo entero en la zona que deja libre el panel.
	for layout in [[Vector2i(1280, 720), "apaisado"], [Vector2i(960, 1080), "a media pantalla"]]:
		root.size = layout[0]
		screen.set_frame("cara")
		await wait(1.2)
		check(root.get_visible_rect().encloses((screen.get("_panel") as Control).get_global_rect()),
			"el panel cabe en la pantalla %s" % layout[1])
		if hero == null:
			continue
		check(shows_in_free_area(hero.face_center()), "la cara se ve fuera del panel %s" % layout[1])
		screen.set_frame("cuerpo")
		await wait(1.2)
		var feet: Vector3 = hero.global_position + Vector3(0, 0.05, 0)
		# Altura del personaje en pantalla: la del modelo por la escala del jugador.
		var scale: float = (hero.get_parent() as Node3D).scale.y
		var head: Vector3 = hero.global_position + Vector3(0, HeroModel.MAX_HEIGHT * scale * 0.98, 0)
		check(shows_in_free_area(feet) and shows_in_free_area(head), "el cuerpo entero cabe fuera del panel %s" % layout[1])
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
	var who: String = (OS.get_cmdline_user_args() + PackedStringArray(["hechicero"]))[0]
	check(screen.choose_class(who), "se elige la clase con la que se empieza")
	check(screen.start_adventure(), "se crea el personaje")
	check(game.has_character() and game.character.name == "Brumo", "el personaje se guarda con el nombre limpio")
	check(game.appearance == chosen, "el aspecto elegido pasa a la partida")
	check(not screen.start_adventure(), "no se puede empezar dos veces")
	check(not screen.choose_class("guerrero") and game.hero_class == who, "ni cambiar de clase mientras empieza")
	var data: Dictionary = GameData.CLASSES[who]
	check(game.equipment.id_of(game.equipment.equipped_uid("arma")) == data["gear"]["equipped"][0], "se empieza con el arma de su clase")
	check(game.skill_bar == data["bar"], "y con su barra de habilidades")
	check(game.stat_value("vida") > data["stats"]["vida"], "y con su vida, más la del equipo")

	# Tras la celebración y el fundido se pasa al bosque con ese aspecto.
	var consts: Dictionary = screen.get_script().get_script_constant_map()
	await wait(consts["CELEBRATE_TIME"] + consts["FADE_TIME"] + 0.8)
	var world := current_scene
	check(world != null and world.get("player") != null, "se pasa al bosque")
	if world != null and world.get("player") != null and HeroModel.is_available():
		check(world.player.model().get_hair() == game.appearance["pelo"], "en el bosque se ve el aspecto elegido")
		check(world.player.model().combat().kind == data["weapon"], "en el bosque lleva el arma de su clase")
	check(not game.take_welcome(), "el bosque saluda al personaje nuevo (y solo una vez)")

	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
