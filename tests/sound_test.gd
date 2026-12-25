extends SceneTree
## Lo que se oye y las opciones: una pisada por paso y según el suelo, el arco, las voces, qué música toca en cada momento,
## y que las opciones se aplican, se guardan y se recuperan.
##   godot --headless --path . --fixed-fps 60 -s res://tests/sound_test.gd

const SAVED := "user://ajustes_prueba.cfg"

var checks := 0
var failures := 0
var world: Node
var game: Node
var player: Node
## Los sonidos que han empezado, por su archivo («pasos/hierba_1»).
var heard: Array[String] = []


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO: ", what)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func count(start: String) -> int:
	return heard.filter(func(one: String) -> bool: return one.begins_with(start)).size()


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	Settings.load_from("user://no_existe.cfg")
	world = load(Scenes.WORLD).instantiate()
	root.add_child(world)
	world.child_entered_tree.connect(func(node: Node):
		if node is AudioStreamPlayer3D:
			heard.append((node as AudioStreamPlayer3D).stream.resource_path.trim_prefix("res://assets/sounds/").get_basename()))
	_run.call_deferred()


func _run() -> void:
	await wait(0.4)
	player = world.player
	# Nadie se mete: si no, se cuentan también sus pisadas.
	for enemy: Node in world.enemies:
		enemy.foe = null
	await test_steps()
	await test_water()
	await test_bow_and_voice()
	await test_music()
	await test_options()
	print("%d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)


func test_steps() -> void:
	var road: Vector3 = Vector3(Terrain.road_x(-60.0), 0, -60.0)
	for spot: Array in [[Vector3(-34, 0, -60), "hierba"], [road, "tierra"], [Vector3(Terrain.road_x(-600.0) + 30.0, 0, -600), "hojas"],
			[Vector3(Terrain.road_x(-2200.0) + 30.0, 0, -2200), "ceniza"], [Vector3(River.BRIDGE.x + 38.0, 0, River.BRIDGE.y - 26.0), "agua"]]:
		check(Footsteps.ground_at(spot[0]) == spot[1], "en %s se pisa %s (%s)" % [spot[0], spot[1], Footsteps.ground_at(spot[0])])
	var wet := false
	for i in 400:
		wet = wet or Footsteps.ground_at(Vector3(-60 + (i % 20) * 6.0, 0, -1050 - (i / 20) * 12.0)) == "agua"
	check(wet, "en la ciénaga hay agua que pisar")
	for ground: String in Footsteps.GROUNDS + ["agua", "tierra"]:
		for n in Footsteps.MANY:
			check(ResourceLoader.exists(Footsteps.PATH % [ground, n + 1]), "existe la pisada %s %d" % [ground, n + 1])
	for body: String in ["masculino", "femenino"]:
		game.character.appearance["cuerpo"] = body
		game.notify_appearance_changed()
		player.global_position = Terrain.on_ground(GameData.PLAYER_SPAWN)
		await wait(1.0)
		heard.clear()
		await wait(2.0)
		check(count("pasos/") == 0, "%s: quieto no pisa (%d)" % [body, count("pasos/")])
		Input.action_press(Controls.MOVE_UP)
		await wait(0.5)
		heard.clear()
		await wait(2.0)
		var steps := count("pasos/")
		check(steps >= 4 and steps <= 9, "%s: corriendo, una pisada por paso (%d en 2 s)" % [body, steps])
		Input.action_release(Controls.MOVE_UP)
		await wait(0.8)
		heard.clear()
		player.jump()
		await wait(1.6)
		check(count("pasos/") in [1, 2, 3], "%s: al caer de un salto se oye (%d)" % [body, count("pasos/")])


## El río suena desde la orilla más cercana, la cascada desde su pie, y lejos no se oye ninguno.
func test_water() -> void:
	print("agua:")
	var player: Node3D = world.player
	var before := player.global_position
	var ambience: Node = world.ambience
	var river: AudioStreamPlayer3D = ambience._river
	var fall: AudioStreamPlayer3D = ambience._fall
	check(river.stream.loop and fall.stream.loop and river.bus == &"Ambiente", "el agua suena en bucle y con el volumen del ambiente")
	check(fall.position.x > 300.0 and fall.position.y < 12.0, "la cascada suena al pie de la caída (%s)" % fall.position)
	for spot: Array in [
		[Vector3(River.BRIDGE.x, 0, River.BRIDGE.y), true, false, "en el puente"],
		[Vector3(-34, 0, -775), true, false, "en la orilla"],
		[Vector3(285, 0, -845), true, true, "junto a la cascada"],
		[Vector3(Terrain.road_x(-500.0), 0, -500), false, false, "en el camino, lejos"],
	]:
		player.global_position = Terrain.on_ground(spot[0])
		await wait(1.2)
		check(river.playing == spot[1] and fall.playing == spot[2], "%s: río %s, cascada %s" % [spot[3], river.playing, fall.playing])
		if spot[1]:
			check(river.position.distance_to(player.global_position) < 25.0, "y el río se oye al lado (%.0f m)" % river.position.distance_to(player.global_position))
	player.global_position = before


func test_bow_and_voice() -> void:
	player.global_position = Terrain.on_ground(GameData.DUMMY_POS + Vector3(0, 0, 7))
	game.equip_item(game.add_gear("arco_iniciado"))
	await wait(0.3)
	heard.clear()
	player.combat.aim = GameData.DUMMY_POS + Vector3(0, 1.2, 0)
	player.combat.press()
	await wait(2.4)
	player.combat.release()
	await wait(1.2)
	check(count("arco/tensar") == 1, "el arco cruje una vez al tensarlo (%d)" % count("arco/tensar"))
	check(count("arco/soltar") == 1, "la cuerda suena al soltar (%d)" % count("arco/soltar"))
	check(count("arco/paja") == 1, "la flecha se clava en la paja (%d)" % count("arco/paja"))
	for who: String in ["masculino", "femenino"]:
		for what: String in Voice.LINES:
			for letter: String in Voice.LINES[what]:
				check(ResourceLoader.exists(Voice.PATH % [who, what, letter]), "existe la voz %s %s %s" % [who, what, letter])
	var voice: Voice = player.combat.voice
	check(voice.who == "femenino", "la voz es la de su cuerpo (%s)" % voice.who)
	player.take_hit(100000, false, Vector3.FORWARD, player.center())
	check(voice.playing and voice.stream.resource_path.contains("femenino_caida"), "al caer se le oye")


func test_music() -> void:
	var music: Music = world.music
	while player.is_stunned():
		await process_frame
	player.global_position = Terrain.on_ground(GameData.PLAYER_SPAWN)
	await wait(1.0)
	check(music.playing() == "zona_0", "en el claro suena la suya (%s)" % music.playing())
	var foe: Node = world.enemies[1]
	foe.foe = player
	player.global_position = Terrain.on_ground(foe.global_position + Vector3(0, 0, 3))
	await wait(1.2)
	check(foe.mood == foe.Mood.FIGHT and music.fight == "" and not music.get("_fight").playing, "pelear con un enemigo no cambia la música")
	player.global_position = Terrain.on_ground(GameData.PLAYER_SPAWN)
	await wait(1.0)
	world.visit(3)
	await wait(5.0)
	check(music.playing() == "zona_3", "en otra zona suena la suya (%s)" % music.playing())
	world.boss.mood = foe.Mood.FIGHT
	world.call("_update_music")
	check(music.fight == "jefe", "el jefe tiene la suya")
	music.call("_process", 1.0)
	check(music.playing() == "jefe" and (music.get("_calm").stream_paused or music.get("_calm_part") < 0.7), "y la de la zona se calla (%s)" % music.playing())
	world.boss.mood = foe.Mood.WAIT
	for zone in GameData.ZONES.size():
		check(ResourceLoader.exists(Music.PATH % ("zona_%d" % zone)), "la zona %d tiene música" % zone)


func test_options() -> void:
	var hud = world.hud
	hud.call("_toggle_menu")
	hud.open_options()
	var panel: OptionsPanel = hud.get("_options")
	await wait(0.1)
	check(panel.visible and not hud.get("_menu_panel").visible and hud.is_blocking_input(), "las opciones se abren en el sitio del menú")
	check(root.get_visible_rect().encloses(panel.get_global_rect()), "caben en la pantalla (%s)" % panel.get_global_rect())
	var slider: HSlider = panel.get("_sliders")["musica"]
	var general := AudioServer.get_bus_volume_db(0)
	slider.value = 0.0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musica")), "a cero, la música se calla")
	slider.value = 0.4
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Musica")) and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) < -8.0, "y al subirla vuelve, más baja")
	check(AudioServer.get_bus_volume_db(0) == general, "el resto no cambia")
	for quality in 3:
		(panel.get("_quality")[quality] as Button).pressed.emit()
		await wait(0.1)
		check(is_equal_approx(root.scaling_3d_scale, Settings.QUALITY[quality]["scale"]), "la calidad %d se aplica" % quality)
		check(world.scenery.get("_grass_far") == Settings.QUALITY[quality]["grass"], "y la hierba llega hasta donde toca")
	(panel.get("_sliders")["camara"] as HSlider).value = 1.5
	Settings.save(SAVED)
	Settings.load_from("user://no_existe.cfg")
	check(Settings.value("camara") == 1.0 and Settings.value("calidad") == 1, "sin archivo, lo de entrada")
	Settings.load_from(SAVED)
	check(is_equal_approx(Settings.value("camara"), 1.5) and is_equal_approx(Settings.value("musica"), 0.4) and Settings.value("calidad") == 2, "lo guardado se recupera")
	var file := ConfigFile.new()
	file.set_value("opciones", "calidad", 99)
	file.set_value("opciones", "general", "mucho")
	file.save(SAVED)
	Settings.load_from(SAVED)
	check(Settings.value("calidad") == 2 and Settings.value("general") == 0.8, "un archivo estropeado no rompe nada")
	DirAccess.remove_absolute(SAVED)
	Settings.load_from("user://no_existe.cfg")
	panel.close()
	check(not panel.visible and hud.get("_menu_panel").visible, "al volver, el menú")
	hud.call("_toggle_menu")
	check(not hud.is_blocking_input(), "y al cerrarlo se sigue jugando")
