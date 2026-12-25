extends SceneTree
## Hechizos y su libro: que cada uno haga lo suyo contra enemigos de verdad y contra el muñeco, que cuesten energía y tarden en volver,
## que los del suelo se apunten manteniendo la tecla, y que el libro cambie la barra. Con nombres detrás de «--», solo esas partes.
##   godot --headless --path . --fixed-fps 60 -s res://tests/spells_test.gd
##   godot --headless --path . --fixed-fps 60 -s res://tests/spells_test.gd -- fuego control libro

const PARTS := {
	"base": ["test_data", "test_learning", "test_costs", "test_wand_needed"],
	"fuego": ["test_ember", "test_chain", "test_stars"],
	"control": ["test_frost", "test_roots", "test_vortex", "test_boss"],
	"luz": ["test_ward", "test_blink"],
	"libro": ["test_book", "test_placing", "test_drag"],
}

var checks := 0
var failures := 0
var world: Node
var game: Node
var player: Node
var foes: Array = []


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO: ", what)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


## Espera a que se cumpla, como mucho esos segundos.
func until(done: Callable, most: float) -> bool:
	for i in ceili(most * 60.0):
		if done.call():
			return true
		await process_frame
	return done.call()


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


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	_run.call_deferred()


func _run() -> void:
	world = load(Scenes.WORLD).instantiate()
	root.add_child(world)
	player = world.player
	# Los del mapa, lejos: aquí solo cuentan los que pone cada prueba.
	for enemy in world.enemies:
		enemy.foe = null
		enemy.global_position.x += 200.0
	game.level = 20
	game.skills_changed.emit()
	_wear("varita")
	player.energy = game.max_energy()
	await wait(1.0)
	await _calm()
	var wanted := OS.get_cmdline_user_args()
	for part: String in PARTS:
		if wanted.is_empty() or part in wanted:
			for test: String in PARTS[part]:
				await call(test)
				await _calm()
	print("%d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)


## Se pone el arma de ese tipo.
func _wear(kind: String) -> void:
	for id: String in GameData.GEAR:
		if GameData.GEAR[id].get("weapon", "") == kind or GameData.GEAR[id].get("attack", "") == kind or id.begins_with(kind):
			var uid: int = game.equipment.add(id, 1)
			game.equip_item(uid)
			return


## Todo como al empezar: jugador sano, con energía y sin esperas, y sin efectos por medio.
func _calm() -> void:
	for foe in foes:
		foe.queue_free()
	foes.clear()
	player.combat.stop()
	await wait(0.2)
	await until(func() -> bool: return not player.combat.is_attacking(), 2.0)
	player.health = player.max_health()
	player.energy = game.max_energy()
	player._spell_wait.clear()
	player._spell_asked = ""
	player._drop_ward()


## Un enemigo quieto a esa distancia del jugador, en ese sitio.
func _foe(at: Vector3, kind := "rival", level := 20) -> Node:
	var foe: Node = load("res://scripts/world/rival.gd").create(kind, load("res://scripts/world/terrain.gd").on_ground(at), player, level)
	world.add_child(foe)
	foes.append(foe)
	return foe


## Que no se mueva ni ataque por su cuenta.
func _still(foe: Node) -> void:
	foe.data = foe.data.duplicate(true)
	foe.data["speed"] = 0.0
	foe.data["attack"] = 0.0
	foe.calm = true


func _cast(id: String, at := Vector3.ZERO) -> bool:
	player.combat.aim = at + Vector3(0, 1.2, 0)
	var out := [false]
	var heard := func(done: String): out[0] = out[0] or done == id
	player.spell_cast.connect(heard)
	player.cast(id, at)
	# El mundo vuelve a apuntar en cada fotograma: aquí manda la prueba.
	world.set_process(false)
	await until(func() -> bool: return out[0], 2.5)
	world.set_process(true)
	player.spell_cast.disconnect(heard)
	return out[0]


# --- Datos --------------------------------------------------------------------------------

func test_data() -> void:
	var moves: Script = load("res://scripts/world/wand_moves.gd")
	for id: String in GameData.SPELLS:
		var how: Dictionary = GameData.SPELLS[id]
		check(ResourceLoader.exists("res://assets/textures/barra/%s.png" % how["icon"]), "«%s» tiene emblema" % id)
		check(how["how"] in ["mira", "suelo", "propio"], "«%s» se apunta de una forma conocida" % id)
		check(how["move"] == "" or how["move"] in moves.CASTS, "«%s» tiene gesto" % id)
		check(how["how"] == "propio" or how.has("range"), "«%s» tiene alcance" % id)
		check(float(how["cost"]) <= game.max_energy(), "«%s» se puede pagar" % id)
		check(not GameData.SKILLS.has(id), "«%s» no se llama como un movimiento" % id)
	var areas := GameData.SPELLS.values().filter(func(how: Dictionary) -> bool: return how["how"] == "suelo").size()
	check(areas >= 3, "hay hechizos de área que se ponen en el suelo")


func test_learning() -> void:
	game.reset_state()
	check(game.knows_spell("brasa") and not game.knows_spell("escarcha"), "al empezar se sabe el orbe de brasa y nada más")
	check(not game.set_skill(6, "escarcha"), "lo que no se sabe no se puede poner")
	game.gain_experience(game.experience_needed())
	check(game.level == 2 and game.knows_spell("escarcha"), "en el nivel 2 se aprende la nova de escarcha")
	check("escarcha" in game.skill_bar, "y va sola a una casilla libre")
	check(player.spell_trouble("estrellas") != "", "no se lanza lo que no se sabe")
	game.reset_state()
	game.level = 20
	game.reset_skill_bar()
	_wear("varita")
	await wait(0.5)


func test_costs() -> void:
	var foe := _foe(player.global_position + Vector3(0, 0, -6))
	_still(foe)
	await wait(0.3)
	var had: float = player.energy
	check(await _cast("brasa", foe.global_position), "el orbe sale")
	check(player.energy < had - 15.0, "cuesta energía")
	check(player.spell_wait("brasa") > 3.0 and not player.cast("brasa", foe.global_position), "y tarda en poder repetirse")
	await wait(0.5)
	had = player.energy
	await wait(1.0)
	check(player.energy > had + 3.0, "la energía vuelve sola")
	player.energy = 5.0
	player._spell_wait.clear()
	check(not player.cast("brasa", foe.global_position) and "energía" in player.spell_trouble("brasa"), "sin energía no sale, y dice por qué")
	await wait(0.8)
	had = player.energy
	player.combat.aim = foe.center()
	world.set_process(false)
	player.combat.press()
	await wait(0.1)
	player.combat.release()
	await wait(0.5)
	world.set_process(true)
	check(player.energy > had + 5.0, "un rayo que da devuelve energía (%.1f → %.1f)" % [had, player.energy])


func test_wand_needed() -> void:
	_wear("espada")
	await wait(0.5)
	check(player.combat != null and not player.has_wand(), "lleva la espada")
	check(not player.cast("brasa", player.global_position) and "varita" in player.spell_trouble("brasa"), "con la espada no hay hechizos")
	_wear("varita")
	await wait(0.5)


# --- Los que hieren ----------------------------------------------------------------------------

func test_ember() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -8))
	var two := _foe(here + Vector3(1.4, 0, -8.5))
	var far := _foe(here + Vector3(7, 0, -8))
	for foe in [one, two, far]:
		_still(foe)
	await wait(0.3)
	check(await _cast("brasa", one.global_position), "el orbe sale")
	await until(func() -> bool: return one.health < one.full_health, 1.5)
	check(one.health < one.full_health and two.health < two.full_health, "estalla y hiere a los dos que están juntos")
	check(far.health == far.full_health, "y no al que está lejos")
	var burning: Node = one.get_node_or_null("Males")
	check(one.is_down() or (burning != null and burning.is_burning()), "los deja ardiendo")
	var left: float = two.health
	await wait(1.6)
	check(two.health < left, "y arder sigue quitando vida")
	await wait(2.5)
	check(two.get_node_or_null("Males") == null, "hasta que se apaga")


func test_chain() -> void:
	var here: Vector3 = player.global_position
	for i in 4:
		_still(_foe(here + Vector3(i * 3.0, 0, -7)))
	var far := _foe(here + Vector3(-13, 0, -7))
	_still(far)
	await wait(0.3)
	check(await _cast("cadena", foes[0].global_position), "la cadena sale")
	await wait(0.9)
	for i in 4:
		check(foes[i].health < foes[i].full_health, "salta hasta el %d" % (i + 1))
	check(far.health == far.full_health, "pero no tan lejos")


func test_stars() -> void:
	var at: Vector3 = player.global_position + Vector3(0, 0, -10)
	var one := _foe(at + Vector3(1, 0, 0))
	var two := _foe(at + Vector3(-3, 0, 1))
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("estrellas", at), "la lluvia sale")
	await wait(4.2)
	check(one.health < one.full_health and two.health < two.full_health, "las estrellas dan a los que están dentro")
	check(player.health == player.max_health(), "y no a quien las llama")


# --- Los que frenan --------------------------------------------------------------------------------

func test_frost() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var near := _foe(player.global_position + Vector3(0, 0, -3))
	var far := _foe(player.global_position + Vector3(0, 0, -9))
	_still(near)
	_still(far)
	await wait(0.3)
	check(await _cast("escarcha"), "la nova sale")
	await wait(0.1)
	check(near.health < near.full_health and far.health == far.full_health, "hiere solo a los que rodea")
	check(ailments.pace_of(near) < 0.8 and ailments.drag_of(near) < 0.9, "los deja lentos, también al atacar")
	check(ailments.pace_of(far) == 1.0, "y a los demás no")
	await wait(4.3)
	check(ailments.pace_of(near) == 1.0, "a los 4 segundos se le pasa")


func test_roots() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var at: Vector3 = player.global_position + Vector3(0, 0, -7)
	var foe := _foe(at)
	await wait(0.2)
	player.health = player.max_health() * 0.5
	var had: float = player.health
	check(await _cast("raices", foe.global_position), "las raíces salen")
	await wait(0.4)
	check(ailments.pace_of(foe) == 0.0, "lo atrapan")
	var stuck: Vector3 = foe.global_position
	await wait(0.8)
	check(foe.global_position.distance_to(stuck) < 0.6, "y no puede venir (%.2f m)" % foe.global_position.distance_to(stuck))
	check(foe.health < foe.full_health, "lo hieren")
	check(player.health > had, "y devuelven vida")
	await until(func() -> bool: return ailments.pace_of(foe) > 0.0 or foe.is_down(), 3.0)
	check(ailments.pace_of(foe) > 0.0, "luego se suelta")


func test_vortex() -> void:
	var at: Vector3 = player.global_position + Vector3(0, 0, -11)
	var one := _foe(at + Vector3(4.5, 0, 0))
	var two := _foe(at + Vector3(-4, 0, -2))
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("vortice", at), "el vórtice sale")
	await wait(2.2)
	var gaps := [Vector2(one.global_position.x - at.x, one.global_position.z - at.z).length(), Vector2(two.global_position.x - at.x, two.global_position.z - at.z).length()]
	check(gaps[0] < 2.8 and gaps[1] < 2.8, "los arrastra al centro (%.1f y %.1f m)" % gaps)
	var left: float = one.health
	await wait(1.4)
	check(one.health < left - 1.0, "y al cerrarse da el golpe fuerte")


## Con el jefe pueden poco: ni clavado ni arrastrado del todo.
func test_boss() -> void:
	check(world.boss.yielding() < 0.5, "el jefe apenas lo nota")
	var ailments: Script = load("res://scripts/world/ailments.gd")
	ailments.root(world.boss, 2.5)
	ailments.chill(world.boss, GameData.SPELLS["escarcha"]["chill"])
	await wait(1.1)
	check(ailments.pace_of(world.boss) > 0.7, "las raíces le duran menos de un segundo, y el frío lo frena poco")
	ailments.burn(world.dummy, player.combat, GameData.SPELLS["brasa"]["burn"])
	var had: float = world.dummy.health
	await wait(1.2)
	check(world.dummy.health < had, "el muñeco también arde")


# --- Luz -----------------------------------------------------------------------------------------------

func test_ward() -> void:
	check(await _cast("egida"), "la égida sale")
	var full: float = player.max_health()
	check(player.ward > full * 0.3, "protege un 35 % de la vida")
	player.take_hit(5, false, Vector3.BACK, player.center())
	check(player.health == full and player.ward < player.ward_full, "para los golpes")
	var foe := _foe(player.global_position + Vector3(0, 0, -2))
	_still(foe)
	await wait(0.2)
	player.take_hit(ceili(player.max_health()), false, Vector3.BACK, player.center())
	check(player.ward == 0.0 and player.health < full, "un golpe muy fuerte la rompe, y pasa lo que sobra")
	check(not player.is_down(), "pero sigue en pie")
	check(foe.health < foe.full_health, "al romperse hiere a los de cerca")
	player.health = full
	player._spell_wait.clear()
	await wait(1.0)
	player.energy = game.max_energy()
	check(await _cast("egida"), "se puede volver a poner")
	await wait(8.3)
	check(player.ward == 0.0, "sola se acaba a los 8 segundos")


func test_blink() -> void:
	var from: Vector3 = player.global_position
	var way: Vector3 = -Vector3(sin(player._pivot.rotation.y), 0, cos(player._pivot.rotation.y))
	var foe := _foe(from + way * 1.8)
	_still(foe)
	await wait(0.3)
	from = player.global_position
	check(player.cast("paso"), "sale al momento")
	var gone: float = Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
	check(gone > 6.5 and gone < 8.3, "aparece unos 8 m más allá, a través del enemigo (%.1f)" % gone)
	check(absf(player.global_position.y - load("res://scripts/world/terrain.gd").height(player.global_position.x, player.global_position.z)) < 0.05, "con los pies en el suelo")
	check(foe.health < foe.full_health, "y donde estaba queda un fogonazo")
	await wait(0.2)
	check(player.get_collision_exceptions().is_empty(), "después vuelve a chocar con todos")
	# Contra el borde del mapa no se sale.
	player._spell_wait.clear()
	var home: Vector3 = player.global_position
	player.global_position = load("res://scripts/world/terrain.gd").on_ground(Vector3(GameData.BOUNDS.end.x - 1.0, 0, home.z))
	player._pivot.rotation.y = -PI * 0.5
	player._going = Vector3.RIGHT
	player.cast("paso")
	check(player.global_position.x <= GameData.BOUNDS.end.x + 0.01, "no se sale del mapa")
	player.global_position = home


# --- El libro ----------------------------------------------------------------------------------------------

func test_book() -> void:
	var hud: Node = world.hud
	var book: Node = hud.spell_book()
	game.reset_skill_bar()
	await tap(KEY_H)
	check(book.visible and hud.is_blocking_input(), "la H abre el libro")
	for id: String in GameData.SPELLS:
		book.choose(id)
		check(book.selected() == id and book._name.text == GameData.SPELLS[id]["name"], "enseña «%s»" % id)
	await wait(0.1)
	var page: Rect2 = book._book.get_global_rect()
	for box: Node in book.find_children("*", "VBoxContainer", true, false):
		check(page.encloses(box.get_global_rect()), "todo cabe en el libro (%s)" % box.get_global_rect())
	var energy: float = player.energy
	book.choose("vortice")
	await tap(KEY_1)
	check(game.skill_bar[0] == "vortice", "con un número se pone en esa casilla")
	check(hud.action_bar().core.slots[0].id == "vortice", "y la barra lo enseña")
	check(player.energy >= energy and not player.combat.is_attacking(), "sin lanzarlo")
	check(game.skill_bar.count("vortice") == 1, "no se repite")
	await tap(KEY_2)
	check(game.skill_bar[1] == "vortice" and game.skill_bar[0] == "bloqueo", "si ya estaba, se cambian el sitio")
	book._remove.pressed.emit()
	check(not "vortice" in game.skill_bar, "se puede quitar")
	await tap(KEY_ESCAPE)
	check(not book.visible and not hud._menu_panel.visible, "Esc lo cierra, sin abrir el menú")
	hud.open_system("hechizos")
	check(book.visible, "también se abre desde su ala")
	await tap(KEY_C)
	check(not book.visible and hud.is_character_open(), "la C pasa a la ficha")
	await tap(KEY_H)
	check(book.visible and not hud.is_character_open(), "y la H vuelve al libro")
	await tap(KEY_H)
	check(not book.visible, "la H lo cierra")
	game.reset_skill_bar()


func test_placing() -> void:
	game.reset_skill_bar()
	game.set_skill(7, "raices")
	var foe := _foe(player.global_position + Vector3(0, 0, -7))
	_still(foe)
	await wait(0.3)
	await key(KEY_8, true)
	check(world._placing == "raices" and world._mark != null, "manteniendo la tecla sale el círculo")
	check(player.energy == game.max_energy(), "sin gastar nada")
	check(world._spot.distance_to(player.global_position) <= 17.0, "nunca más lejos de lo que llega")
	await key(KEY_8, false)
	check(world._placing == "" and world._mark == null, "al soltar se quita")
	check(await until(func() -> bool: return player.spell_wait("raices") > 0.0, 1.5), "y sale el hechizo")
	await _calm()
	await key(KEY_8, true)
	await tap(KEY_H)
	check(world._placing == "", "abrir el libro lo cancela")
	await key(KEY_8, false)
	await wait(0.8)
	check(player.spell_wait("raices") == 0.0, "y soltar ya no lanza nada")
	await tap(KEY_H)


func test_drag() -> void:
	var hud: Node = world.hud
	game.reset_skill_bar()
	hud.open_book()
	var slots: Array = hud.action_bar().core.slots
	check(slots[2]._can_drop_data(Vector2.ZERO, {"skill": "cadena"}), "una casilla acepta un hechizo")
	slots[2]._drop_data(Vector2.ZERO, {"skill": "cadena"})
	check(game.skill_bar[2] == "cadena", "al soltarlo se queda ahí")
	hud.spell_book().choose("paso")
	slots[4].hold(true)
	check(hud.spell_book().selected() == game.skill_bar[4], "clic en una casilla llena enseña su página")
	game.set_skill(9, "")
	hud.spell_book().choose("paso")
	slots[9].hold(true)
	check(game.skill_bar[9] == "paso", "y en una vacía pone la elegida")
	hud.spell_book().close()
	check(not slots[2]._can_drop_data(Vector2.ZERO, {"skill": "cadena"}), "con el libro cerrado no se cambia nada")
	game.reset_skill_bar()
