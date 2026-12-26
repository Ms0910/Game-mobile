extends SceneTree
## Hogueras, campamento, monedas, mercader y personajes: que se enciendan y curen, que al caer se despierte en la última, que
## se viaje de una a otra, que se compre y se venda, y que cada misión la dé quien toca.
##   godot --headless --path . --fixed-fps 60 -s res://tests/camp_test.gd

const GameState := preload("res://scripts/game_state.gd")

var checks := 0
var failures := 0
var world: Node
var game: Node
var player: Node


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO: ", what)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func until(what: Callable, seconds: float) -> bool:
	for i in ceili(seconds * 60.0):
		if what.call():
			return true
		await process_frame
	return what.call()


func press(action: StringName) -> void:
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	await process_frame


func person(id: String) -> Node:
	for one in world.people:
		if one.id == id:
			return one
	return null


func beside(node: Node3D, gap := 1.6) -> void:
	player.global_position = Terrain.on_ground(node.global_position + Vector3(-gap, 0, 0.3))
	await wait(0.3)


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	_run.call_deferred()


func _run() -> void:
	test_data()
	test_coins()
	test_save()
	game.reset_state()
	world = load(Scenes.WORLD).instantiate()
	root.add_child(world)
	player = world.player
	for enemy in world.enemies:
		enemy.foe = null
	await wait(0.5)
	await test_places()
	await test_talk()
	await test_shop()
	await test_fires()
	await test_fall()
	await test_moves()
	print("%d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)


## Que los datos cuadren: quién da cada misión existe, está en una hoguera y tiene de qué hablar.
func test_data() -> void:
	for data: Dictionary in GameData.MISSIONS:
		check(not data.has("from") or (GameData.PEOPLE.has(data["from"]) and data["say"].size() > 0), "%s: la da alguien que existe" % data["name"])
	check(GameData.MISSIONS[0].has("from"), "la primera la da alguien")
	for i in GameData.MISSIONS.size() + 1:
		game.mission = i
		for id: String in GameData.PEOPLE:
			var spot: Array = game.person_spot(id)
			check(spot.size() == 2 and spot[0] < GameData.CAMPFIRES.size() and game.person_idle(id).size() > 0, "%s tiene sitio y conversación en la misión %d" % [id, i])
	# Se puede llegar a quien da la siguiente: su hoguera no está más allá de la zona a la que ya se ha mandado ir.
	var zone := 0
	for i in GameData.MISSIONS.size():
		var data: Dictionary = GameData.MISSIONS[i]
		game.mission = i
		if data.has("from"):
			var fire: Vector2 = GameData.CAMPFIRES[game.person_spot(data["from"])[0]]["at"]
			check(Terrain.zone_at(Vector3(fire.x, 0, fire.y)) <= zone, "%s la dan donde ya se ha llegado" % data["name"])
		if data["do"] == "llegar":
			zone = data["zone"]
	for fire: Dictionary in GameData.CAMPFIRES:
		var at: Vector2 = fire["at"]
		var away := Terrain.road_gap(at.x, at.y)
		check(away < 16.0 and (Terrain.height(at.x, at.y) > Terrain.WATER or fire == GameData.CAMPFIRES[0]), "%s está junto al camino y en seco" % fire["name"])
		for spot: Array in GameData.ENEMY_SPOTS:
			var home := Terrain.road(spot[1], spot[2], spot[3])
			var foe := Vector2(home.x, home.z)
			check(foe.distance_to(at) > float(GameData.ENEMIES[spot[0]]["leash"]), "%s: nadie pega ahí (%s)" % [fire["name"], spot[0]])
	game.reset_state()


func test_coins() -> void:
	check(game.coins == 0, "se empieza sin monedas")
	check(game.kill_coins(20) > game.kill_coins(1) and game.kill_coins(1) >= 1, "los enemigos de más nivel dan más")
	check(GameState.price("hoz_cristal", 1) > GameState.price("alas_polilla", 1) and GameState.price("alas_polilla", 10) > GameState.price("alas_polilla", 1), "lo raro y lo de más nivel vale más")
	for level: int in [1, 5, 6, 12, 18, 25]:
		game.level = level
		var items: Array = game.shop_items()
		check(items.size() == GameData.SHOP["count"], "a nivel %d trae sus %d cosas (%d)" % [level, GameData.SHOP["count"], items.size()])
		var ids := {}
		for item: Dictionary in items:
			ids[item["id"]] = true
			check(item["level"] == level and not item["id"] in GameData.SHOP["never"] and not item["sold"], "%s: de tu nivel y de los que vende" % item["id"])
		check(ids.size() == items.size(), "sin repetir")
		check(str(items) == str(game.shop_items()), "y no cambian al volver a mirar")
	game.level = 1
	check(not game.buy(0), "sin monedas no se compra")
	game.gain_coins(1000)
	var item: Dictionary = game.shop_items()[2]
	var had: int = game.equipment.items.size()
	check(game.buy(2) and game.coins == 1000 - item["price"] and game.equipment.items.size() == had + 1, "comprar cobra y lo da")
	check(game.shop_items()[2]["sold"] and not game.buy(2) and not game.buy(-1) and not game.buy(99), "y solo una vez")
	var uid: int = game.equipment.items.back()["uid"]
	var paid: int = game.sell_price(uid)
	var before: int = game.coins
	check(paid < int(item["price"]) and game.sell(uid) and game.coins == before + paid and not game.equipment.has_item(uid), "vender paga menos de lo que costó")
	check(not game.sell(uid), "y no se vende dos veces")
	check(not game.sell(game.equipment.equipped_uid("arma")), "lo puesto no se vende")
	while not game.equipment.is_full():
		game.add_gear("anillo_raiz")
	before = game.coins
	check(not game.buy(0) and game.coins == before, "con la mochila llena, ni compra ni cobra")
	game.reset_state()


func test_save() -> void:
	game.coins = 77
	game.light_fire(3)
	game.rest_at(3)
	game.rest_at(4)
	game.take_mission()
	game.gain_coins(500)
	game.buy(1)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	var left: int = game.coins
	var other: Node = GameState.new()
	other.save_enabled = false
	other.from_save_dict(saved)
	check(other.coins == left and other.fires == ([0, 3] as Array[int]) and other.fire == 3 and other.mission_taken, "se guardan monedas, hogueras y encargo")
	check(other.shop_items()[1]["sold"], "y lo ya comprado")
	other.from_save_dict({"version": 6, "mission": 2, "mission_count": 1})
	check(other.mission_taken and other.mission_count == 1 and other.coins == 0 and other.fires == ([0] as Array[int]), "una partida de antes sigue con su misión en marcha")
	other.from_save_dict({"version": 6, "coins": -5, "fires": [2, 2, 99, "x", -1], "fire": 4, "shop_sold": "nada"})
	check(other.coins == 0 and other.fires == ([0, 2] as Array[int]) and other.fire == 0, "y unos datos imposibles se recortan")
	other.free()


func test_places() -> void:
	check(world.campfires.size() == GameData.CAMPFIRES.size() and world.people.size() == GameData.PEOPLE.size(), "están las hogueras y la gente")
	check(world.campfires[0].lit and not world.campfires[1].lit, "solo arde la del campamento")
	var camp: Node = world.get_children().filter(func(one: Node) -> bool: return one is Camp)[0]
	var pieces := camp.find_children("*", "MeshInstance3D", true, false)
	var corners := 0
	for piece: MeshInstance3D in pieces:
		corners += piece.mesh.surface_get_array_len(0) if piece.mesh.get_surface_count() > 0 else 0
	check(pieces.size() < 45 and corners > 5000, "el campamento se ve, con pocas mallas (%d, %d puntos)" % [pieces.size(), corners])
	var fresno := person("fresno")
	check(fresno.visible and fresno.get("_hero") != null and not person("vela").visible and person("vela").get("_hero") == null, "solo tienen cuerpo los que están cerca")
	check(person("enebro").has_news and not fresno.has_news, "la señal, sobre quien tiene misión")
	for cell: Array in world.scenery.things.values():
		for thing: Array in cell:
			var flat := Vector2(thing[0].x, thing[0].z)
			for fire: Dictionary in GameData.CAMPFIRES:
				if thing[1] > 0.0 and flat.distance_to(fire["at"]) < 4.0:
					check(false, "%s estorba en %s" % [thing[2], fire["name"]])
	# Andar por el campamento: se puede ir del camino a cada uno, y no se atraviesa el fuego.
	player.global_position = Terrain.on_ground(Vector3(6.0, 0, -4.0))
	world.camera_yaw = -PI * 0.5
	Input.action_press(Controls.MOVE_UP)
	await wait(2.5)
	Input.action_release(Controls.MOVE_UP)
	var gap: float = Vector2(player.global_position.x - 13.0, player.global_position.z + 4.0).length()
	check(gap > 0.9 and gap < 6.5, "se choca con la hoguera (a %.2f m)" % gap)


func test_talk() -> void:
	var hud = world.hud
	var talk = hud.talk_panel()
	await beside(person("enebro"))
	check(hud.get("_loot_button").visible and hud.get("_loot_button").text.contains("Enebro"), "de cerca se puede hablar (%s)" % hud.get("_loot_button").text)
	await press(Controls.LOOT)
	check(hud.is_talking() and hud.is_blocking_input() and not talk.is_last_page(), "habla")
	var where: Vector3 = player.global_position
	Input.action_press(Controls.MOVE_UP)
	await wait(0.4)
	Input.action_release(Controls.MOVE_UP)
	check(player.global_position.distance_to(where) < 0.1, "mientras, no se anda")
	hud.talk_panel().close()
	check(not game.mission_taken, "irse a medias no la acepta")
	await press(Controls.LOOT)
	var pages: int = GameData.MISSIONS[0]["say"].size()
	for i in pages:
		check(not talk.get("_text").text.contains("{"), "el nombre está puesto")
		await press(Controls.LOOT)
	check(not hud.is_talking() and game.mission_taken and not person("enebro").has_news, "al acabar, la acepta")
	check(hud.get("_mission_label").text.contains("rival"), "y se ve qué hacer")
	await press(Controls.LOOT)
	check(hud.is_talking() and talk.get("_text").text == GameData.PEOPLE["enebro"]["idle"][0][1][0], "si se le habla otra vez, cuenta algo")
	talk.close()
	await wait(0.2)


func test_shop() -> void:
	var hud = world.hud
	var shop = hud.shop_panel()
	await beside(person("tomillo"), 1.2)
	await press(Controls.LOOT)
	check(hud.is_talking(), "Tomillo saluda")
	hud.talk_panel().answer(0)
	check(shop.visible and not hud.is_talking() and hud.is_blocking_input(), "y enseña lo que vende")
	game.gain_coins(5000 - game.coins)
	shop.pick_stock(0)
	check(not shop.get("_deal").disabled and shop.get("_deal").text.contains("Comprar"), "se puede comprar")
	var had: int = game.equipment.items.size()
	check(shop.deal() and game.equipment.items.size() == had + 1 and shop.get("_deal").disabled, "comprado")
	hud.call("_toggle_menu")
	hud.call("_process", 1.0)
	check(hud.get("_menu_stats").text.contains("Monedas: %d" % game.coins), "las monedas se ven en el menú")
	hud.call("_toggle_menu")
	var uid: int = game.add_gear("alas_polilla", 3)
	shop.pick_bag(uid)
	check(not shop.deal() and game.equipment.has_item(uid), "lo épico pide confirmar")
	check(shop.deal() and not game.equipment.has_item(uid), "y a la segunda se vende")
	shop.close()
	check(not hud.is_blocking_input(), "al cerrar se sigue jugando")


func test_fires() -> void:
	var hud = world.hud
	var second = world.campfires[1]
	player.global_position = Terrain.on_ground(second.global_position + Vector3(1.6, 0, 1.2))
	world.atmosphere.jump()
	player.health = 10.0
	await wait(0.4)
	check(hud.get("_loot_button").text.contains("Encender"), "una apagada se puede encender (%s)" % hud.get("_loot_button").text)
	await press(Controls.LOOT)
	check(second.lit and game.is_fire_lit(1) and game.fire == 1 and player.health == player.max_health(), "se enciende, cura y queda como la última")
	check(not hud.is_talking(), "sin más preguntas")
	await wait(1.4)
	check(second.get("_light").light_energy > 1.0, "da luz")
	await press(Controls.LOOT)
	check(hud.is_talking() and hud.talk_panel().get("_answers").size() == 2, "descansar deja ir a la otra encendida")
	hud.talk_panel().answer(1)
	check(await until(func(): return player.global_position.distance_to(world.campfires[0].global_position) < 3.0, 2.0), "y se llega")
	check(game.fire == 0 and world.camera.global_position.distance_to(player.global_position) < 12.0, "con la cámara")
	await wait(1.2)
	check(not hud.is_blocking_input(), "y se puede seguir")
	# Con alguien encima no se descansa.
	var rival = world.rival
	rival.mood = 1
	world._use_fire(0)
	check(not hud.is_talking(), "peleando no se descansa")
	rival.mood = 0


func test_fall() -> void:
	game.rest_at(1)
	player.global_position = Terrain.on_ground(Vector3(0, 0, -30))
	await wait(0.3)
	player.take_hit(99999, false, Vector3.BACK, player.center())
	check(player.is_down(), "cae")
	check(await until(func(): return player.global_position.distance_to(world.campfires[1].global_position) < 3.0, 4.0), "y despierta en la última hoguera")
	check(await until(func(): return not player.is_stunned(), 5.0) and player.health == player.max_health(), "de pie y con toda la vida")
	await wait(1.0)
	check(world.hud.get("_black").color.a < 0.05, "la pantalla vuelve")
	game.rest_at(0)


## Fresno sube a la hoguera de los quemados cuando le toca, pero no delante del jugador.
func test_moves() -> void:
	var fresno := person("fresno")
	player.global_position = Terrain.on_ground(fresno.global_position + Vector3(-2, 0, 0))
	await wait(0.3)
	game.mission = 11
	game.mission_taken = false
	await wait(0.8)
	check(fresno.position.distance_to(world.campfires[0].position) < 6.0 and fresno.has_news, "a la vista no se va")
	player.global_position = Terrain.on_ground(Vector3(0, 0, -200))
	await wait(0.8)
	check(fresno.position.distance_to(world.campfires[4].position) < 4.0, "cuando no se le ve, sube a la suya")
	game.reset_state()
