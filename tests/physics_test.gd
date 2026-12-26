extends SceneTree
## Físicas: los troncos, las rocas y las tiendas paran flechas y hechizos (LineOfFire), los caídos no estorban (BodyMotion), y lo que
## tira y tambalea hace lo mismo a cualquier número de fotogramas por segundo (Spring y el muñeco en el vórtice).
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/physics_test.gd

const DT := 1.0 / 60.0

var failed := 0
## Sin tipo: Player y Rival usan Game, que aún no existe al compilar esto.
var game: Node
var player: Node3D
var dummy: Node3D
var line: Script
var at := Vector3.ZERO


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	# Si algo se queda esperando, que no se cuelgue.
	create_timer(150.0).timeout.connect(func():
		print("  FALLO  no acaba")
		quit(1))
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func frames(count: int) -> void:
	for i in count:
		await process_frame


func until(done: Callable, most: float) -> bool:
	for i in ceili(most * 60.0):
		if done.call():
			return true
		await process_frame
	return done.call()


func _run() -> void:
	line = load("res://scripts/world/line_of_fire.gd")
	at = GameData.PLAYER_SPAWN
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	player.global_position = at
	dummy = load("res://scripts/world/training_dummy.gd").new()
	root.add_child(dummy)
	dummy.global_position = at + Vector3(0, 0, -7)
	await frames(5)
	_layers()
	_springs()
	_vortex()
	await _cover()
	await _hugging()
	await _archer()
	await _fallen()
	await _forest()
	print("Físicas: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


## Un tronco de ese radio y altura.
func _trunk(where: Vector3, radius := 0.5, high := 3.0) -> StaticBody3D:
	var round := CylinderShape3D.new()
	round.radius = radius
	round.height = high
	var shape := CollisionShape3D.new()
	shape.shape = round
	shape.position.y = high * 0.5
	var trunk := StaticBody3D.new()
	trunk.collision_layer = Layers.WALLS | Layers.SHOTS
	trunk.add_child(shape)
	trunk.position = where
	root.add_child(trunk)
	return trunk


func _wear(id: String) -> void:
	game.equip_item(game.equipment.add(id, 1))


func _layers() -> void:
	for i in 4:
		check(str(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % (i + 1), "")) != "", "la capa de choque %d tiene nombre en el editor" % (i + 1))
	check([Layers.WALLS, Layers.CAMERA, Layers.SHOTS, Layers.FIGHTERS] == [1, 2, 4, 8], "y no se pisan")


func _springs() -> void:
	var spring: Script = load("res://scripts/world/spring.gd")
	var ends := []
	for fps: int in [10, 30, 60, 144]:
		var now := [Vector2(0.4, 0), Vector2.ZERO]
		for i in fps / 2:
			now = spring.step(now[0], now[1], Vector2.ZERO, 95.0, 6.5, 1.0 / fps)
		ends.append(now[0].x)
	check(ends.max() - ends.min() < 0.06, "un muelle queda igual a 10, 30, 60 y 144 fotogramas por segundo (%.3f a %.3f)" % [ends.min(), ends.max()])
	check(absf(spring.step(1.0, 0.0, 0.0, 200.0, 12.0, 0.5)[0]) < 1.0, "y no se dispara con un parón de medio segundo")


## El tirón del vórtice, en cada fotograma, sobre un muñeco clavado en el suelo.
func _vortex() -> void:
	var leans := []
	for fps: int in [30, 60, 144]:
		var one: Node3D = load("res://scripts/world/training_dummy.gd").new()
		root.add_child(one)
		one.set_process(false)
		for i in fps * 2:
			one.push(Vector3(5.5, 0, 0))
			one._process(1.0 / fps)
		leans.append((one.get("_tilt") as Vector2).x)
		one.free()
	check(leans.min() > 0.1 and leans.max() - leans.min() < 0.02, "el vórtice inclina lo mismo al muñeco a 30, 60 y 144 (%.3f, %.3f, %.3f)" % leans)


## Lo que pierde el muñeco con cada cosa que se le puede disparar.
func _shoot(what: String) -> float:
	# Que no siga ardiendo por el disparo de antes.
	var burning: Node = load("res://scripts/world/ailments.gd").on(dummy)
	if burning:
		burning.free()
	player.combat.stop()
	await until(func() -> bool: return not player.combat.is_attacking(), 2.0)
	player.global_position = at
	player.combat.aim = dummy.center()
	player.energy = game.max_energy()
	player._spell_wait.clear()
	dummy.health = dummy.HEALTH
	if what in ["arco", "varita"]:
		player.combat.press()
		await frames(70 if what == "arco" else 6)
		player.combat.release()
	else:
		player.cast(what)
	await frames(100)
	return dummy.HEALTH - dummy.health


func _cover() -> void:
	game.level = 20
	for spec: Array in [["arco_iniciado", ["arco"]], ["varita_iniciado", ["varita", "brasa", "cadena"]]]:
		_wear(spec[0])
		await frames(10)
		player.combat.toggle()
		await frames(70)
		for what: String in spec[1]:
			var open: float = await _shoot(what)
			var trunk := _trunk(at + Vector3(0, 0, -3.5))
			await frames(2)
			var covered: float = await _shoot(what)
			trunk.free()
			# Una roca baja por delante no estorba.
			var rock := _trunk(at + Vector3(0, 0, -3.5), 0.9, 0.7)
			await frames(2)
			var low: float = await _shoot(what)
			rock.free()
			check(open > 0.0 and covered == 0.0 and low > 0.0, "«%s»: da sin nada en medio (%d), no a través de un tronco (%d) y sí por encima de una roca baja (%d)" % [what, open, covered, low])


## Pegado al tronco, el arma asoma por dentro: tampoco lo atraviesa. Y de lado sí se puede disparar.
func _hugging() -> void:
	for spec: Array in [["arco_iniciado", "arco"], ["varita_iniciado", "varita"]]:
		_wear(spec[0])
		await frames(10)
		player.combat.toggle()
		await frames(70)
		var trunk := _trunk(at + Vector3(0, 0, -1.45), 1.0)
		await frames(2)
		var through: float = await _shoot(spec[1])
		trunk.position = at + Vector3(1.45, 0, 0)
		await frames(2)
		var beside: float = await _shoot(spec[1])
		trunk.free()
		check(through == 0.0 and beside > 0.0, "«%s» pegado a un tronco: no lo atraviesa (%d), y al lado no estorba (%d)" % [spec[1], through, beside])


## A cubierto, el arquero no gasta flechas: rodea hasta verte.
func _archer() -> void:
	dummy.global_position = at + Vector3(40, 0, 0)
	player.global_position = at
	player.health = player.max_health()
	var trunk := _trunk(at + Vector3(0, 0, -1.6), 0.9)
	var archer: Node3D = load("res://scripts/world/rival.gd").create("arquero", at + Vector3(0, 0, -9.0), player)
	root.add_child(archer)
	await frames(10)
	var eyes := Vector3(0, 1.6, 0)
	check(not line.is_clear(archer, archer.global_position + eyes, player.center()), "un tronco tapa al jugador")
	var early := [false]
	var seen: bool = await until(func() -> bool:
		early[0] = early[0] or archer.combat.pull() > 0.0
		return line.is_clear(archer, archer.global_position + eyes, player.center()), 8.0)
	check(seen and not early[0], "el arquero rodea hasta verlo, sin tensar antes")
	var health: float = player.health
	check(await until(func() -> bool: return player.health < health, 8.0), "y entonces le da")
	archer.free()
	trunk.free()


func _fallen() -> void:
	var rival: Node3D = load("res://scripts/world/rival.gd").create("rival", at + Vector3(0, 0, -3), player)
	root.add_child(rival)
	rival.calm = true
	player.health = player.max_health()
	player.global_position = at
	player.camera_yaw = 0.0
	await frames(30)
	player.move_input = Vector2(0, -1)
	await frames(90)
	check(player.global_position.z > at.z - 3.0, "un rival en pie corta el paso")
	player.move_input = Vector2.ZERO
	player.global_position = at
	rival.take_hit(99999, false, Vector3.FORWARD, rival.center())
	await frames(20)
	var body: Vector3 = rival.global_position
	player.move_input = Vector2(0, -1)
	var off := 0.0
	for i in 100:
		await process_frame
		off = maxf(off, absf(player.global_position.x - at.x))
	check(player.global_position.z < body.z - 1.0 and off < 0.05, "caído, se le pasa por encima en línea recta")
	# Un tronco sí lo para, aunque esté en el suelo.
	var trunk := _trunk(rival.global_position + Vector3(0, 0, -1.6), 0.5)
	await frames(2)
	rival.push(Vector3(0, 0, -14))
	await frames(40)
	check(rival.global_position.z > trunk.position.z + 0.85, "pero él sigue chocando con los troncos")
	trunk.free()
	# Encima de él cuando se levanta: se apartan sin saltos.
	player.move_input = Vector2.ZERO
	player.global_position = rival.global_position + Vector3(0.1, 0, 0)
	var most := 0.0
	var rose := await until(func() -> bool: return rival.can_fight(), 20.0)
	for i in 60:
		var before := [player.global_position, rival.global_position]
		await process_frame
		most = maxf(most, maxf(player.global_position.distance_to(before[0]), rival.global_position.distance_to(before[1])))
	var gap := Vector2(player.global_position.x - rival.global_position.x, player.global_position.z - rival.global_position.z).length()
	check(rose and gap > 0.8, "al levantarse vuelve a estorbar (quedan a %.2f m)" % gap)
	check(most < 0.25, "y se apartan sin un salto (%.2f m en un fotograma)" % most)
	player.take_hit(99999, false, Vector3.BACK, player.center())
	await frames(3)
	check(player.is_down() and player.collision_layer == 0, "el jugador caído tampoco estorba")
	check(await until(func() -> bool: return not player.is_stunned(), 12.0), "se levanta")
	await frames(2)
	check(player.collision_layer == Layers.FIGHTERS, "y vuelve a chocar")
	rival.free()
	check(dummy.collision_layer == Layers.FIGHTERS, "el muñeco en pie estorba")
	dummy.take_hit(9999, false, Vector3.LEFT, dummy.center())
	await frames(2)
	check(dummy.collision_layer == 0, "y caído no")


## Con los árboles y las rocas del mapa, y el campamento.
func _forest() -> void:
	var scenery: Node3D = load("res://scripts/world/scenery.gd").new()
	scenery.follow = player
	root.add_child(scenery)
	var camp: Node3D = load("res://scripts/world/camp.gd").new()
	camp.position = at + Vector3(0, 60, 0)
	root.add_child(camp)
	var found := {}
	for cell: Vector2i in scenery.things:
		for thing: Array in scenery.things[cell]:
			if thing[1] > 0.0 and not found.has(thing[2]):
				found[thing[2]] = thing
	for id: String in found:
		var spot: Vector3 = found[id][0]
		player.global_position = spot + Vector3(3, 0, 0)
		await frames(4)
		var high: float = minf(scenery._height(id) * float(found[id][4]), scenery.TRUNK)
		var side := Vector3(found[id][1] + 0.6, 0, 0)
		var low := spot + Vector3(0, high * 0.6, 0)
		var over := spot + Vector3(0, high + 0.3, 0)
		check(not line.is_clear(scenery, low + side, low - side), "«%s» para los disparos" % id)
		var bark: float = float(scenery.KINDS[id].get("trunk", scenery.KINDS[id]["solid"])) * float(found[id][4])
		var wall: Dictionary = line.wall(scenery, low + side, low - side)
		check(not wall.is_empty() and absf(Vector2(wall["position"].x - spot.x, wall["position"].z - spot.z).length() - bark) < 0.05, "y se clavan en lo que se ve, no en el aire")
		if high < scenery.TRUNK:
			check(line.is_clear(scenery, over + side, over - side), "y por encima (%.1f m) pasan" % high)
	var tent := camp.global_position + Vector3(4.6, 1.0, 1.9)
	check(not line.is_clear(camp, tent + Vector3(5, 0, 0), tent - Vector3(5, 0, 0)), "la tienda del campamento para los disparos")
