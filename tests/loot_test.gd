extends SceneTree
## Botín: con los cuatro cuerpos, la mano llega al saquito y el gesto no hunde las piernas en el suelo; y en el mundo, el
## rival lo suelta al morir y el jugador lo recoge.
##   godot --headless --path . --fixed-fps 60 -s res://tests/loot_test.gd
## Al final se puede pedir solo una parte: «-- gesto» o «-- mundo».

## Lo que se perdona: de la mano al cuello del saquito, y lo que se mete un hueso en el suelo (m).
const OFF := 0.05
const SUNK := 0.015
## La de Player.WORLD_SCALE. Player y Rival no se nombran aquí: usan Game, que al leer este archivo aún no existe.
const SCALE := 1.45

var _checks := 0
var _failures := 0
var game: Node


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: " + message)


func _run() -> void:
	var part: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	_test_tables()
	if part != "mundo":
		await _test_gesture()
	if part != "gesto":
		await _test_world()
	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## Lo que suelta cada enemigo existe, y sale el número de objetos que toca.
func _test_tables() -> void:
	for table: String in GameData.LOOT:
		var data: Dictionary = GameData.LOOT[table]
		for id: String in data["items"]:
			check(GameData.GEAR.has(id), "%s suelta algo que existe (%s)" % [table, id])
		var right := true
		for i in 200:
			var found := LootDrop.roll(table)
			if found.is_empty() and float(data["chance"]) < 1.0:
				continue
			right = right and found.size() >= data["count"].x and found.size() <= data["count"].y
		check(right, "%s suelta los que toca" % table)
	check(LootDrop.roll("nadie").is_empty(), "quien no está en la tabla no suelta nada")
	# Las armas salen siempre de la clase de quien lo tira.
	for who: String in GameData.CLASSES:
		var arms := {}
		for table: String in GameData.LOOT:
			for i in 400:
				for id: String in LootDrop.roll(table, who):
					check(GameData.can_wear(who, id), "%s no le suelta «%s» a un %s" % [table, id, who])
					if GameData.GEAR[id]["slot"] == "arma":
						arms[id] = true
		check(arms.size() >= 4, "un %s encuentra armas de todas las rarezas (%s)" % [who, arms.keys()])


func _bone(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	at.bone_name = "mixamorig_" + bone
	skeleton.add_child(at)
	return at


func _test_gesture() -> void:
	var hero := HeroModel.create() as AdultModel
	hero.scale = Vector3.ONE * SCALE
	root.add_child(hero)
	var times := {}
	for body: String in AdultModel.BODIES:
		for build: String in AdultModel.BODIES[body]:
			hero.set_body(body)
			hero.set_build(build)
			for weapon: String in ["espada", "varita"]:
				hero.wear_gear({"armadura": "armadura", "arma": weapon})
				var took: String = await _gesture(hero, "%s %s con %s" % [body, build, weapon], "Left" if weapon == "varita" else "Right")
				times[took] = true
	check(times.size() == 1, "todos los cuerpos tardan lo mismo (%s)" % [times.keys()])
	hero.queue_free()


## Un gesto entero. Devuelve cuándo coge, guarda y acaba.
func _gesture(hero: AdultModel, who: String, side: String) -> String:
	var skeleton: Skeleton3D = hero.get("_skeleton")
	var act := func(frames: int) -> void:
		for i in frames:
			hero.animate(1.0 / 60.0, 0.0)
			await process_frame
	await act.call(40)
	var item := Vector3(0, LootDrop.NECK, -hero.pickup_distance())
	var head := _bone(skeleton, "Head")
	var palm := _bone(skeleton, side + "HandMiddle1")
	var low := {}
	for key in ["LeftLeg", "RightLeg", "LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot"]:
		low[key] = _bone(skeleton, key)
	await act.call(2)
	var tall := head.global_position.y
	var least := {}
	for key: String in low:
		# Las rodillas, con lo que abultan; los pies, no más abajo que de pie.
		least[key] = 0.05 if key.ends_with("Leg") else low[key].global_position.y
	var seen := {"now": 0, "took": -1, "stashed": -1, "end": -1, "off": 9.0, "hand": 9.0, "sunk": 0.0, "down": 9.0, "jump": 0.0}
	var on_took := func(): seen["took"] = seen["now"]
	var on_stash := func(): seen["stashed"] = seen["now"]
	hero.loot_taken.connect(on_took)
	hero.loot_stashed.connect(on_stash)
	check(hero.pick_up(item), "%s puede recoger" % who)
	check(not hero.pick_up(item), "%s no empieza otra vez a medias" % who)
	var was := head.global_position
	for i in 100:
		seen["now"] = i
		await act.call(1)
		seen["jump"] = maxf(seen["jump"], head.global_position.distance_to(was))
		was = head.global_position
		seen["down"] = minf(seen["down"], was.y)
		for key: String in low:
			seen["sunk"] = maxf(seen["sunk"], least[key] - low[key].global_position.y)
		if seen["took"] == i:
			seen["off"] = palm.global_position.distance_to(item)
			seen["hand"] = hero.pickup_hand().global_position.distance_to(item)
		if seen["end"] < 0 and not hero.is_picking():
			seen["end"] = i
	hero.loot_taken.disconnect(on_took)
	hero.loot_stashed.disconnect(on_stash)
	check(seen["took"] > 0 and seen["stashed"] > seen["took"] and seen["end"] > seen["stashed"], "%s coge, guarda y acaba (%s)" % [who, seen])
	check(seen["off"] < OFF, "%s llega con la mano (a %.3f m)" % [who, seen["off"]])
	check(seen["hand"] < 0.12, "%s: el saquito no salta a la mano (%.3f m)" % [who, seen["hand"]])
	check(seen["sunk"] < SUNK, "%s no hunde las piernas en el suelo (%.3f m)" % [who, seen["sunk"]])
	check(seen["down"] < tall * 0.66, "%s se agacha de verdad (%.2f de %.2f m)" % [who, seen["down"], tall])
	check(absf(was.y - tall) < 0.03, "%s vuelve a ponerse de pie" % who)
	check(seen["jump"] < 0.09, "%s se mueve sin saltos (%.3f m por fotograma)" % [who, seen["jump"]])
	return "%d %d %d" % [seen["took"], seen["stashed"], seen["end"]]


func _until(condition: Callable, most: float) -> bool:
	for i in int(most * 60.0):
		if condition.call():
			return true
		await process_frame
	return condition.call()


func _drops() -> Array:
	return get_nodes_in_group(LootDrop.GROUP).filter(func(d: LootDrop) -> bool: return not d.is_queued_for_deletion())


func _press(action: StringName) -> void:
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)


## Derriba al rival y devuelve lo que ha soltado, ya en el suelo.
func _kill(player: Node3D, rival: Node3D) -> LootDrop:
	await _until(func(): return rival.can_fight(), 8.0)
	player.global_position = rival.global_position + Vector3(0, 0, 1.5)
	rival.take_hit(9999, false, Vector3.FORWARD, rival.center())
	check(_drops().size() == 1, "el rival suelta un botín al morir (%d)" % _drops().size())
	var drop: LootDrop = _drops()[0]
	check(await _until(func(): return drop.is_ready(), 2.0), "y llega al suelo")
	return drop


func _test_world() -> void:
	var world: Node = load(Scenes.WORLD).instantiate()
	root.add_child(world)
	var player: Node3D = world.player
	var rival: Node3D = world.rival
	for i in 10:
		await process_frame
	# Con la espada en la mano.
	player.combat.toggle()
	await _until(func(): return player.combat.is_drawn(), 2.0)
	var had: int = game.equipment.items.size()
	var drop: LootDrop = await _kill(player, rival)
	check(absf(drop.global_position.y - Terrain.height(drop.global_position.x, drop.global_position.z)) < 0.02, "se queda encima del suelo")
	await process_frame
	await process_frame
	check(world.hud.get("_loot_button").visible, "de cerca sale el botón de recoger")
	var inside: String = drop.items[0]
	await _press(Controls.LOOT)
	check(player.is_collecting(), "la tecla empieza a recogerlo")
	check(await _until(func(): return player.model().is_picking(), 3.0), "guarda la espada y se agacha")
	check(not player.combat.is_drawn(), "no se agacha con la espada en la mano")
	check(not player.can_fight() and not player.jump(), "agachado ni ataca ni salta")
	for i in 6:
		await process_frame
	var there: Vector3 = player.global_position
	check(await _until(func(): return game.equipment.items.size() == had + 1, 2.0), "el objeto pasa a la mochila")
	check(game.equipment.items.back()["id"] == inside, "y es el que había en el suelo")
	check(player.global_position.distance_to(there) < 0.02, "no resbala mientras lo coge")
	check(await _until(func(): return not player.is_collecting() and player.can_fight(), 2.0), "acaba y puede volver a pelear")
	check(await _until(func(): return _drops().is_empty(), 1.0), "el saquito desaparece")

	# Un golpe antes de cogerlo lo deja en el suelo.
	drop = await _kill(player, rival)
	player.collect(drop)
	check(await _until(func(): return player.model().is_picking(), 4.0), "se agacha otra vez")
	player.take_hit(1, false, Vector3.BACK, player.center())
	check(not player.is_collecting() and not player.model().is_picking(), "un golpe lo corta")
	check(drop.is_ready() and game.equipment.items.size() == had + 1, "y el botín sigue en el suelo")

	# Echar a andar mientras va a por él también lo deja.
	for i in 30:
		await process_frame
	player.global_position = drop.global_position + Vector3(0, 0, 2.4)
	check(player.collect(drop), "se puede volver a intentar")
	await _press(Controls.MOVE_DOWN)
	check(not player.is_collecting(), "si anda, lo deja")

	# Encima del saquito, se aparta y lo coge.
	for i in 30:
		await process_frame
	player.global_position = drop.global_position + Vector3(0.05, 0, 0.05)
	player.collect(drop)
	check(await _until(func(): return game.equipment.items.size() == had + 2, 5.0), "lo coge aunque lo esté pisando")
	await _until(func(): return not player.is_collecting() and _drops().is_empty(), 2.0)

	# Con la mochila llena no se pierde.
	while not game.equipment.is_full():
		game.equipment.add("anillo_raiz")
	drop = await _kill(player, rival)
	check(not player.collect(drop) and drop.is_ready(), "con la mochila llena se queda en el suelo")
	world.queue_free()
	await process_frame
