extends SceneTree
## Prueba de humo del mundo 3D: juega el bucle completo moviendo al jugador por el mapa.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/world_smoke_test.gd

var _failures := 0
var _checks := 0
var world: Node
var game: Node


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: " + message)


func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await process_frame


func go(pos: Vector3, seconds: float) -> void:
	world.player.global_position = pos
	await wait(seconds)


func test_joystick() -> void:
	var start: Vector3 = world.player.global_position
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(360, 900)
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(360, 760)
	Input.parse_input_event(drag)
	await wait(0.5)
	var moved: Vector3 = world.player.global_position - start
	# Arrastrar hacia arriba en pantalla mueve al jugador «hacia delante» según la cámara.
	var forward := Vector3(-sin(world.CAMERA_YAW), 0, -cos(world.CAMERA_YAW))
	check(moved.dot(forward) > 1.0, "el joystick mueve al jugador hacia delante (%s)" % moved)
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = false
	touch.position = Vector2(360, 760)
	Input.parse_input_event(touch)
	await wait(0.2)
	check(world.hud.joystick.output == Vector2.ZERO, "al soltar el dedo el joystick vuelve a cero")


func test_keyboard() -> void:
	# En PC, W (o la flecha arriba, o el stick del mando) mueve hacia delante según la cámara.
	var start: Vector3 = world.player.global_position
	Input.action_press(Controls.MOVE_UP)
	await wait(0.5)
	Input.action_release(Controls.MOVE_UP)
	var moved: Vector3 = world.player.global_position - start
	var forward := Vector3(-sin(world.CAMERA_YAW), 0, -cos(world.CAMERA_YAW))
	check(moved.dot(forward) > 1.0, "el teclado mueve al jugador hacia delante (%s)" % moved)
	await wait(0.2)


func test_model() -> void:
	# Con el .glb en el proyecto, el protagonista es el modelo de Meshy.
	if not AmanitaModel.is_available():
		return
	var model: Node3D = world.player.model()
	check(model is AmanitaModel, "el protagonista usa el modelo de Meshy (AmanitaModel)")
	# Solo las mallas del .glb, sin la sombra ni los adornos de progresión.
	var glb: Node3D = model.get("_model")
	var triangles := 0
	var box := AABB()
	for node in glb.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			triangles += mi.mesh.surface_get_array_index_len(s) / 3
		var mbox := model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = mbox if box.size == Vector3.ZERO else box.merge(mbox)
	check(triangles > 5000 and triangles < 60000, "el modelo cabe en el presupuesto de móvil (%d triángulos)" % triangles)
	check(absf(box.position.y) < 0.05, "los pies del modelo están en el suelo (y = %s)" % box.position.y)
	check(absf(box.size.y - AmanitaModel.HEIGHT) < 0.05, "el modelo mide HEIGHT (%s)" % box.size.y)
	# Sin esqueleto, la animación procedural mueve el cuerpo entero al andar.
	model.animate(0.1, 1.0)
	model.animate(0.1, 1.0)
	var body: Node3D = model.get("_body")
	check(not body.transform.is_equal_approx(Transform3D.IDENTITY), "el cuerpo se anima al andar")


func _run() -> void:
	await wait(0.2)
	test_model()
	await test_joystick()
	await test_keyboard()
	var patch_claro: Vector3 = GameData.PATCHES["claro"]["center"]
	var altar: Node3D = world.altar

	await go(patch_claro, 3.0)
	check(game.carried.size() == game.carry_capacity(), "se llena la carga cosechando (%d)" % game.carried.size())

	await go(altar.deposit_point(), 1.5)
	check(game.carried.is_empty(), "se entregan todas las esporas en el altar")
	await wait(GameData.ALTAR_PROCESS_TIME * game.carry_capacity() + 0.5)
	check(game.altar_pile >= 8.0, "el altar convierte las esporas en esencia (%s)" % game.altar_pile)

	await go(altar.pile_point(), 0.5)
	check(game.esencia >= 8.0, "se recoge la esencia del montón (%s)" % game.esencia)

	game.esencia += 20.0
	await go(GameData.PADS["herbolaria"]["pos"], 2.0)
	check(game.pads_done["herbolaria"] == 1, "se construye la Herbolaria pagando en el círculo")
	check(world.get("_herbolaria") != null, "aparece el edificio de la Herbolaria")

	await go(GameData.HERBOLARIA_POS + GameData.SHOP_ZONE_OFFSET, 0.3)
	var shop: Control = world.hud.get("_shop_panel")
	check(shop.visible, "la tienda se abre al entrar en su círculo")
	await go(GameData.PLAYER_SPAWN, 0.3)
	check(not shop.visible, "la tienda se cierra al salir")

	game.esencia += 40.0
	await go(GameData.PADS["invocacion"]["pos"], 2.0)
	check(game.golem_count() == 1, "se invoca un gólem")
	check(world.golems.size() == 1, "el gólem aparece en el mundo")

	var pile_before: float = game.altar_pile + game.esencia
	await go(GameData.PLAYER_SPAWN + Vector3(-3, 0, 4), 25.0)
	check(game.altar_pile + game.esencia > pile_before, "el gólem cosecha y entrega solo")

	game.esencia += 150.0
	await go(GameData.PADS["purificar"]["pos"], 2.0)
	check(game.pads_done["purificar"] == 1, "se purifica el bosquecillo")
	await wait(1.5)
	check(world.get("_fog_root") == null and world.get("_fog_wall") == null, "desaparecen la niebla y el muro")
	game.carried.clear()
	await go(GameData.PATCHES["bosquecillo"]["center"], 2.0)
	check(game.carried.has(1), "se cosechan hongos de rocío en el bosquecillo")

	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
