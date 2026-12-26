extends SceneTree
## Barra de habilidades: que las alas se plieguen y se desplieguen a la vez, también a medio camino, sin que el centro se mueva; que
## las habilidades vayan con los números y con el ratón, estén como estén; y que cada acceso abra su pantalla.
##   godot --headless --path . --fixed-fps 60 -s res://tests/action_bar_test.gd
## Con nombres detrás de «--», solo esas partes, para repartirlas: abierta, plegada, resto.

var checks := 0
var failures := 0
var world: Node
var game: Node
var hud: Node
var bar: Control
var player: Node


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO: ", what)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func key(code: Key, down: bool, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.ctrl_pressed = ctrl
	Input.parse_input_event(event)
	await wait(0.05)


func tap(code: Key, ctrl := false) -> void:
	await key(code, true, ctrl)
	await key(code, false, ctrl)


func mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	event.pressed = down
	Input.parse_input_event(event)
	await process_frame


func click(control: Control) -> void:
	await mouse(control.get_global_rect().get_center(), true)
	await mouse(control.get_global_rect().get_center(), false)


func point(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
	await wait(0.3)


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	_run.call_deferred()


func _run() -> void:
	world = load(Scenes.WORLD).instantiate()
	root.add_child(world)
	hud = world.hud
	bar = hud.action_bar()
	player = world.player
	for enemy in world.enemies:
		enemy.foe = null
	await wait(0.5)
	var wanted := OS.get_cmdline_user_args()
	test_data()
	if wanted.is_empty() or "abierta" in wanted:
		await test_layout()
		await test_fold()
		await test_interrupted()
		await test_skills("con las alas abiertas")
	if wanted.is_empty() or "plegada" in wanted:
		bar.set_unfolded(true)
		await wait(0.5)
		await click(bar.dragon)
		await wait(0.5)
		check(not bar.unfolded, "las alas están plegadas")
		await test_skills("con las alas plegadas")
		bar.set_unfolded(true)
		await wait(0.5)
	if wanted.is_empty() or "resto" in wanted:
		await test_blocked()
		await test_debug_keys()
		await test_systems()
		await test_experience()
	print("%d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)


func test_data() -> void:
	for who: String in GameData.CLASSES:
		var start: Array = GameData.CLASSES[who]["bar"]
		check(start.size() == Controls.SKILLS.size(), "hay una tecla por casilla (%s)" % who)
		for id: String in start:
			check(id == "" or id in GameData.CLASSES[who]["moves"] or GameData.SPELLS[id]["class"] == who, "«%s» es del %s" % [id, who])
	for id: String in GameData.SYSTEMS:
		check(ResourceLoader.exists("res://assets/textures/barra/%s.png" % id) and bar.button(id) != null, "el acceso «%s» tiene emblema y botón" % id)
	check(bar.core.slots.map(func(slot: Node) -> String: return slot.key_text()) == ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"], "las casillas van del 1 al 0")


## Centrada y dentro de la pantalla con cualquier forma de ventana.
func test_layout() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(960, 1080), Vector2i(2560, 1080), Vector2i(1024, 768)]:
		root.size = size
		await wait(0.1)
		var view: Rect2 = root.get_visible_rect()
		var middle: Rect2 = bar.core.get_global_rect()
		check(absf(middle.get_center().x - view.get_center().x) < 1.0, "el centro queda centrado a %s" % size)
		check(view.encloses(middle), "y cabe a %s" % size)
		check(absf(bar.dragon.get_global_rect().get_center().x - view.get_center().x) < 1.0, "la cabeza va en medio a %s" % size)
		var wings: Array = bar.wings()
		for wing: Control in wings:
			check(view.encloses(wing.get_global_rect()), "el ala cabe a %s (%s)" % [size, wing.get_global_rect()])
			for button: Control in wing.buttons:
				check(wing.get_global_rect().encloses(button.get_global_rect()) and not button.get_global_rect().intersects(middle.grow(-16.0 * bar.scale.x)), "«%s» se ve entero a %s" % [button.id, size])
		var left: Rect2 = wings[0].get_global_rect()
		var right: Rect2 = wings[1].get_global_rect()
		check(absf((view.get_center().x - left.position.x) - (right.end.x - view.get_center().x)) < 1.0, "las alas son simétricas a %s" % size)
		for slot: Control in bar.core.slots:
			check(not bar.dragon._has_point(bar.dragon.get_global_transform().affine_inverse() * slot.get_global_rect().get_center()), "la cabeza no tapa la casilla %s" % slot.key_text())
	root.size = Vector2i(1280, 720)
	await wait(0.1)


## Un clic en la cabeza las pliega, y otro las despliega. El centro ni se entera.
func test_fold() -> void:
	var before: Array = bar.core.slots.map(func(slot: Control) -> Rect2: return slot.get_global_rect())
	var nodes: int = bar.find_children("*", "", true, false).size()
	var links: int = bar.dragon.pressed.get_connections().size()
	var wings: Array = bar.wings()
	for goal: float in [0.0, 1.0]:
		await click(bar.dragon)
		check(bar.unfolded == (goal == 1.0), "el clic en la cabeza cambia el estado")
		var last: float = bar.spread
		var frames := 0
		var seen_middle := false
		while bar.spread != goal and frames < 60:
			await process_frame
			frames += 1
			check(wings[0].spread == wings[1].spread, "las dos alas van a la par")
			check((bar.spread - last) * (goal * 2.0 - 1.0) >= 0.0, "sin volver atrás")
			last = bar.spread
			if bar.spread > 0.3 and bar.spread < 0.7:
				seen_middle = true
				var inner: float = wings[0].buttons[0].modulate.a
				check(inner > wings[0].buttons[-1].modulate.a, "los accesos salen y se van uno detrás de otro")
			check(bar.core.visible and bar.core.slots.map(func(slot: Control) -> Rect2: return slot.get_global_rect()) == before, "el centro no se mueve")
		check(seen_middle and frames >= 12 and frames <= 22, "tarda entre 0,25 y 0,35 s (%d fotogramas)" % frames)
		for wing: Control in wings:
			check(wing.visible == (goal == 1.0), "al acabar, las alas %s" % ("se ven" if goal == 1.0 else "no se ven"))
		check(bar.dragon.is_visible_in_tree() and bar.dragon.modulate.a == 1.0, "la cabeza sigue ahí")
	check(wings.all(func(wing: Node) -> bool: return wing.buttons.all(func(one: Control) -> bool: return one.modulate.a == 1.0 and one.scale == Vector2.ONE)), "los accesos vuelven a su sitio")
	check(bar.find_children("*", "", true, false).size() == nodes and bar.dragon.pressed.get_connections().size() == links, "no se crean nodos ni conexiones")

	# Plegadas, donde estaban no hay nada que pulsar.
	var spot: Vector2 = bar.button("menu").get_global_rect().get_center()
	bar.set_unfolded(false)
	await mouse(spot, true)
	await mouse(spot, false)
	check(not hud.is_blocking_input(), "en cuanto empiezan a plegarse ya no se pulsan")
	await wait(0.5)
	await mouse(spot, true)
	await mouse(spot, false)
	check(not hud.is_blocking_input(), "ni plegadas")
	player.combat.stop()
	bar.set_unfolded(true)
	await wait(1.0)


## Pulsar otra vez a medio camino da la vuelta desde donde están.
func test_interrupted() -> void:
	bar.toggle()
	await wait(0.08)
	var half: float = bar.spread
	check(half > 0.0 and half < 1.0, "a medio plegar (%.2f)" % half)
	bar.toggle()
	check(bar.spread == half, "al cortarla no da un salto")
	await process_frame
	await process_frame
	check(bar.spread > half, "y vuelve a abrirse desde ahí")
	await wait(0.4)
	check(bar.spread == 1.0 and bar.unfolded, "hasta el final")
	# A lo loco: acaba como diga el último clic.
	for i in 7:
		await click(bar.dragon)
	await wait(0.5)
	check(not bar.unfolded and bar.spread == 0.0 and not bar.wings()[0].visible and not bar.wings()[1].visible, "siete clics seguidos la dejan plegada del todo")
	bar.toggle()
	await wait(0.5)
	check(bar.spread == 1.0 and bar.wings()[0].live and bar.wings()[1].live, "y se puede volver a abrir")
	await point(bar.dragon.get_global_rect().get_center())
	check(bar.dragon.glow > 0.95, "al pasar el ratón se le encienden los ojos")
	await point(Vector2(800, 300))
	check(bar.dragon.glow < 0.05, "y se le apagan al irse")
	# Las tarjetas salen encima de lo que explican, enteras.
	var card: Control = bar.get("_card")
	for on: Control in [bar.button("misiones"), bar.button("inventario"), bar.core.slots[2]]:
		await point(on.get_global_rect().get_center())
		var place: Rect2 = card.get_global_rect()
		check(card.visible and root.get_visible_rect().encloses(place) and place.end.y <= on.get_global_rect().position.y, "sale su tarjeta, encima (%s)" % place)
	await point(Vector2(800, 300))
	check(not card.visible, "y se quita")


func test_skills(how: String) -> void:
	var fight: Node = player.combat
	var slots: Array = bar.core.slots
	fight.stop()
	await wait(1.5)
	# Atacar, con el 1 y con el ratón.
	check(not fight.is_attacking(), "quieto, no ataca")
	await tap(KEY_1)
	await wait(0.2)
	check(fight.is_attacking(), "el 1 ataca %s" % how)
	await wait(2.0)
	await click(slots[0])
	await wait(0.1)
	check(fight.is_attacking(), "y el clic en su casilla %s" % how)
	await wait(2.0)
	# Bloquear mientras se mantiene.
	await key(KEY_2, true)
	await wait(0.5)
	check(fight.is_guarding(), "el 2 bloquea mientras se mantiene %s" % how)
	check(slots[1].get("_active"), "y su casilla se enciende")
	await key(KEY_2, false)
	await wait(0.3)
	check(not fight.is_guarding(), "al soltarlo deja de bloquear")
	await mouse(slots[1].get_global_rect().get_center(), true)
	await wait(0.5)
	check(fight.is_guarding(), "con el ratón también se mantiene")
	await mouse(slots[1].get_global_rect().get_center(), false)
	await wait(0.5)
	check(not fight.is_guarding(), "y se suelta")
	# Esquivar, con su recarga.
	check(slots[2].cooldown() == 0.0, "la esquiva está lista")
	await tap(KEY_3)
	check(player.is_dodging(), "el 3 esquiva %s" % how)
	var first: float = slots[2].cooldown()
	check(first > 0.5, "y se ve su recarga (%.2f)" % first)
	await wait(0.2)
	check(slots[2].cooldown() < first, "que va bajando")
	await wait(0.8)
	check(slots[2].cooldown() == 0.0, "hasta estar lista otra vez")
	# Saltar y guardar el arma.
	await tap(KEY_4)
	check(player.is_jumping(), "el 4 salta %s" % how)
	await wait(1.5)
	var drawn: bool = fight.is_drawn()
	await tap(KEY_5)
	await wait(1.5)
	check(fight.is_drawn() != drawn, "el 5 saca o guarda el arma %s" % how)
	# Las teclas de siempre.
	await tap(KEY_J)
	await wait(0.2)
	check(fight.is_attacking(), "la J sigue atacando")
	await wait(2.0)
	await tap(KEY_SHIFT)
	check(player.is_dodging(), "Mayús sigue esquivando")
	await wait(1.0)
	# El poder de su clase.
	check(slots[5].id == "sismo" and slots[5].is_usable(), "el guerrero empieza con el golpe sísmico listo")
	await tap(KEY_6)
	await wait(0.2)
	check(fight.casting() == "sismo", "y el 6 lo hace")
	await wait(2.0)
	check(slots[5].cooldown() > 0.0, "luego tarda en volver")
	# Las libres no hacen nada.
	var at: Vector3 = player.global_position
	for code: Key in [KEY_7, KEY_8, KEY_9, KEY_0]:
		await tap(code)
	check(player.global_position.distance_to(at) < 0.1 and not fight.is_attacking(), "las casillas libres no hacen nada")
	# Lo que no se puede usar se apaga.
	var sword: int = game.equipment.equipped_uid("arma")
	game.unequip_slot("arma")
	await wait(0.3)
	check(not slots[1].is_usable() and not slots[5].is_usable(), "sin arma no se puede bloquear ni usar poderes, y se ve")
	game.equip_item(sword)
	await wait(0.3)
	check(slots[1].is_usable(), "con la espada, sí")
	# Cada clase, la suya.
	TestDresser.arm(game, "varita_iniciado")
	await wait(0.3)
	check(slots.map(func(slot: Node) -> String: return slot.id).slice(0, 4) == ["ataque", "esquiva", "salto", "brasa"], "la barra del hechicero no tiene bloqueo ni guardar el arma")
	check(slots[0].get("_icon") == load("res://assets/textures/iconos/varita_iniciado.png"), "la casilla de atacar enseña el arma que se lleva")
	TestDresser.arm(game, "espada_iniciado")
	await wait(0.3)


## Con una pantalla delante no se pelea, pero soltar cuenta.
func test_blocked() -> void:
	var fight: Node = player.combat
	await key(KEY_2, true)
	await wait(0.5)
	check(fight.is_guarding(), "bloquea")
	hud.open_system("menu")
	await key(KEY_2, false)
	check(not bar.core.slots[1].is_held(), "se suelta aunque se haya abierto el menú")
	await tap(KEY_1)
	await click(bar.core.slots[3])
	await wait(0.1)
	check(not fight.is_attacking() and not player.is_jumping(), "con el menú abierto la barra no pelea")
	hud.open_system("menu")
	await wait(1.0)
	check(not fight.is_guarding() and not fight.is_attacking(), "y al cerrarlo no se queda nada pulsado")


## Los atajos de probar el juego van con Ctrl, y no usan la barra.
func test_debug_keys() -> void:
	await tap(KEY_3, true)
	check(player.combat.rank == 1, "un guerrero no tiene rayo que cambiar")
	TestDresser.arm(game, "varita_iniciado")
	await tap(KEY_3, true)
	check(player.combat.rank == 3 and not player.is_dodging(), "Ctrl+3 cambia el rango del rayo y no esquiva")
	game.set_bolt_rank(1)
	TestDresser.arm(game, "espada_iniciado")


func test_systems() -> void:
	var panel: Node = hud.character_panel()
	var frames := {"personaje": [true, true], "inventario": [false, true], "equipo": [true, false]}
	for id: String in frames:
		await click(bar.button(id))
		await wait(0.15)
		check(hud.is_character_open() and panel.view == id, "«%s» abre su pantalla" % id)
		check([panel.get("_hero_frame").visible, panel.get("_bag_frame").visible] == frames[id], "con lo suyo (%s)" % id)
		check(bar.button(id).lit and bar.is_visible_in_tree(), "se marca, y la barra sigue a la vista")
	panel.select_slot("arma")
	check(panel.get("_bag_frame").visible, "al elegir un hueco sale la mochila")
	await click(bar.button("equipo"))
	check(not hud.is_blocking_input(), "otro clic la cierra")
	await tap(KEY_C)
	check(hud.is_character_open() and panel.view == "personaje", "la C abre la ficha entera")
	await click(bar.button("opciones"))
	check(hud.get("_options").visible and not hud.is_character_open(), "de una pantalla se pasa a otra")
	await tap(KEY_ESCAPE)
	check(not hud.is_blocking_input(), "al cerrar las opciones se vuelve al juego")
	await click(bar.button("menu"))
	check(hud.get("_menu_panel").visible, "el menú")
	await click(bar.button("menu"))
	check(not hud.is_blocking_input(), "y otra vez, lo cierra")
	await click(bar.button("misiones"))
	check(hud.get("_popup_overlay").visible and hud.get("_popup_title").text == game.mission_data()["name"], "las misiones enseñan la que toca")
	await tap(KEY_ESCAPE)
	for id: String in GameData.SYSTEMS:
		if not GameData.SYSTEMS[id]["ready"]:
			await click(bar.button(id))
			check(not hud.is_blocking_input() and hud.get("_toast_label").text.contains("aún no está"), "«%s» avisa de que aún no está" % id)
	hud.talk("Alguien", ["Hola"], [["Adiós", Callable()]])
	await click(bar.button("inventario"))
	check(hud.is_talking() and not hud.is_character_open(), "hablando no se abre nada")
	hud.talk_panel().close()
	await wait(0.2)


func test_experience() -> void:
	var line: Control = bar.core.experience
	game.gain_experience(40)
	await wait(1.0)
	check(is_equal_approx(line.get("_part"), 40.0 / game.experience_needed()), "la barra enseña la experiencia (%.2f)" % line.get("_part"))
	game.gain_experience(game.experience_needed() - 40 + 12)
	await wait(1.5)
	check(game.level == 2 and line.get("_level").text == "Nivel 2", "al subir de nivel cambia el número")
	check(is_equal_approx(line.get("_part"), 12.0 / game.experience_needed()), "y empieza otra vez (%.2f)" % line.get("_part"))
