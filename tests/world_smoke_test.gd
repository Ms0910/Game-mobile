extends SceneTree
## Prueba de humo del mundo 3D: mueve al jugador, usa el Espejo y el equipo, y pelea con el muñeco y el rival.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/world_smoke_test.gd
## Al final se puede pedir solo una parte, para correr las dos a la vez: «-- aspecto» o «-- combate».

var _failures := 0
var _checks := 0
var world: Node
var game: Node


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	world = load(Scenes.WORLD).instantiate()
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


## Punto de la ventana (en fracciones de su tamaño). Los eventos van en píxeles de la
## ventana, que Godot escala a la pantalla base del proyecto.
func screen(fx: float, fy: float) -> Vector2:
	return Vector2(root.size) * Vector2(fx, fy)


## El mapa: claro llano, caminos que se recorren enteros, montañas que cierran el paso y zonas cada vez más difíciles.
func test_map() -> void:
	var c := GameData.CLEARING
	var bump := 0.0
	for i in 200:
		bump = maxf(bump, absf(Terrain.height(c.position.x + fposmod(i * 0.37, 1.0) * c.size.x, c.position.y + i / 200.0 * c.size.y)))
	check(bump < 0.001, "el claro es llano (%.3f)" % bump)
	# Se anda por los cuatro caminos, del centro al final, a pasos de un cuarto de metro.
	for arm in range(1, 5):
		var p := Terrain.on_ground(Terrain.road(arm, 34.0))
		var end := absf(GameData.PLACES[1]["at"].y - Terrain.CENTER.y) - 4.0 if arm == 4 else Terrain.END - 30.0
		var at := 34.0
		var steps := 0
		var seen: Array[int] = []
		while at < end and steps < 6000:
			var goal := Terrain.road(arm, at + 3.0)
			p = Terrain.walk(p, p + Vector3(goal.x - p.x, 0, goal.z - p.z).normalized() * 0.25)
			at = Terrain.to_arm(arm, p.x, p.z).y
			var zone := Terrain.zone_at(p)
			if not zone in seen:
				seen.append(zone)
			steps += 1
		check(at >= end, "el camino %d se recorre entero (%.0f m)" % [arm, at])
		check(seen == ([0, arm] as Array[int]), "y lleva de la ciudad a su zona %s" % [seen])
	for i in range(1, GameData.ZONES.size()):
		check(GameData.ZONES[i]["levels"].x > GameData.ZONES[i - 1]["levels"].y, "cada zona es más difícil que la anterior (%s)" % GameData.ZONES[i]["name"])
	var out := 0
	for arm in range(1, 5):
		for i in 7:
			for side: float in [-1.0, 1.0]:
				var q := Terrain.on_ground(Terrain.road(arm, 250.0 + i * 95.0))
				var way := Terrain.aside(arm) * side * 0.25
				for f in 2400:
					q = Terrain.walk(q, q + Vector3(way.x, 0, way.y))
				out += int(not GameData.BOUNDS.grow(-5.0).has_point(Vector2(q.x, q.z)) or absf(Terrain.to_arm(Terrain.arm_of(q.x, q.z), q.x, q.z).x) > 420.0)
	check(out == 0, "las montañas cierran los lados de cada brazo (%d salidas)" % out)
	check(absf(Terrain.hit(Vector3(0, 2, 0), Vector3(0, -1, 0), 10.0) - 2.0) < 0.01, "un rayo hacia abajo da en el suelo")


## Los árboles secos solo salen en las zonas oscuras; los troncos cortan el paso y al cambiar de zona cambia el ambiente.
func test_zones() -> void:
	var dry := 0
	var early := 0
	for cell: Array in world.scenery.things.values():
		for thing: Array in cell:
			if (thing[2] as String).begins_with("seco"):
				dry += 1
				early += int(Terrain.share(thing[0].x, thing[0].z, 0) + Terrain.share(thing[0].x, thing[0].z, 1) > 0.99 and not City.inside(thing[0].x, thing[0].z))
	check(dry > 200 and early == 0, "los árboles secos están en las zonas oscuras (%d, %d en la ciudad o el bosque)" % [dry, early])
	world.visit(3)
	await wait(0.2)
	check(world.atmosphere.zone == 3 and absf(world.player.global_position.y - Terrain.height(world.player.global_position.x, world.player.global_position.z)) < 0.01,
		"se aparece en el Bosque de los Muertos, sobre el suelo")
	var bodies: Array = world.scenery.get_children().filter(func(n: Node) -> bool: return n is StaticBody3D)
	check(bodies.size() == 9, "solo se choca con lo de alrededor (%d casillas)" % bodies.size())
	var trunk: CollisionShape3D = null
	for body: Node in bodies:
		for shape: Node in body.get_child(0).get_children():
			if (shape as CollisionShape3D).shape.radius > 0.8 and Terrain.slope(shape.global_position.x, shape.global_position.z).length() < 0.3:
				trunk = shape
	check(trunk != null, "hay árboles secos cerca")
	if trunk:
		var at := trunk.global_position
		world.player.global_position = Terrain.on_ground(at + Vector3(0, 0, 2.6))
		await physics_frame
		await physics_frame
		var hit: KinematicCollision3D = world.player.move_and_collide(Vector3(0, 0, -4.0), true)
		check(hit != null, "el tronco de un árbol seco corta el paso")
	world.visit(0)
	await wait(0.2)
	check(world.atmosphere.zone == 0, "se vuelve al claro")
	await physics_frame


## Luces y animales: faroles y setas solo donde toca, pocas luces de verdad a la vez y pájaros que huyen.
func test_life() -> void:
	var lamps: Lamps = world.get_children().filter(func(n: Node) -> bool: return n is Lamps)[0]
	check(lamps.all.size() > 100, "el mapa tiene luces (%d)" % lamps.all.size())
	check(lamps.all.all(func(lamp: Dictionary) -> bool: return not lamp["at"].is_equal_approx(Vector3.ZERO)), "todas con su sitio")
	var home := Vector2(GameData.PLAYER_SPAWN.x, GameData.PLAYER_SPAWN.z)
	check(lamps.all.any(func(lamp: Dictionary) -> bool: return Vector2(lamp["at"].x, lamp["at"].z).distance_to(home) < 40.0), "y la ciudad está encendida")
	var painted: Image = world.scenery.light_map.get_image()
	var glow := func(p: Vector3) -> float:
		var c := painted.get_pixel(int(p.x - Terrain.ORIGIN.x), int(p.z - Terrain.ORIGIN.y))
		return c.r + c.g + c.b
	check(glow.call(lamps.all[0]["at"]) > 0.3 and glow.call(Vector3(170, 0, -230)) == 0.0, "cada luz se pinta en el suelo donde está")
	world.visit(3)
	world.player.global_position = Terrain.on_ground(lamps.all.filter(func(lamp: Dictionary) -> bool: return Terrain.zone_at(lamp["at"]) == 3 and lamp["at"].z < -60.0)[0]["at"] + Vector3(1.5, 0, 0))
	await wait(1.5)
	var lit := lamps.get_children().filter(func(n: Node) -> bool: return n is OmniLight3D and n.visible)
	check(lit.size() > 0 and lit.size() <= Lamps.REAL, "cerca de un farol se enciende una luz de verdad (%d)" % lit.size())
	await wait(8.0)
	var crows: Array = world.birds.birds.filter(func(b: Birds.Bird) -> bool: return b.data == Birds.CROW and b.flying < 0.0)
	check(not crows.is_empty(), "hay cuervos posados en el Bosque de los Muertos (%d)" % crows.size())
	if not crows.is_empty():
		# El más bajo: a los que están en lo alto de un árbol no se les asusta desde el suelo.
		var up := func(b: Birds.Bird) -> float: return b.at.y - Terrain.height(b.at.x, b.at.z)
		crows.sort_custom(func(a: Birds.Bird, b: Birds.Bird) -> bool: return up.call(a) < up.call(b))
		var crow: Birds.Bird = crows[0]
		world.player.global_position = Terrain.on_ground(crow.at + Vector3(3, 0, 0))
		await wait(1.5)
		check(crow.flying > 0.5 and crow.at.distance_to(world.player.global_position) > 6.0, "el cuervo echa a volar al acercarse")
	world.visit(0)
	await wait(0.2)


func test_ambience() -> void:
	var ambience: Ambience = world.ambience
	check(AudioServer.get_bus_index(Ambience.BUS) > 0, "hay un bus para el ambiente")
	var sounding := func() -> Array:
		return range(GameData.ZONES.size()).filter(func(zone: int) -> bool: return ambience._beds[zone].playing)
	for zone in GameData.ZONES.size():
		world.visit(zone)
		await wait(6.0)
		check(sounding.call() == [zone], "en la zona %d suena su fondo y ninguno más (%s)" % [zone + 1, sounding.call()])
	# En la frontera, los dos a la vez.
	var v := Terrain.BORDER - 80.0
	while v < Terrain.BORDER + 80.0 and Terrain.share(Terrain.road(2, v).x, Terrain.road(2, v).z, 2) < 0.5:
		v += 1.0
	world.player.global_position = Terrain.on_ground(Terrain.road(2, v))
	await wait(6.0)
	check(sounding.call() == [0, 2], "en la frontera se funden los fondos de las dos zonas (%s)" % [sounding.call()])
	for one: Dictionary in Ambience.CALLS:
		check(range(one["many"]).all(func(n: int) -> bool: return ambience._sound(one["sound"], n + 1) != null), "hay sonido «%s»" % one["sound"])
	# Las ranas, desde el agua.
	world.player.global_position = Terrain.on_ground(Terrain.road(2, 560.0))
	var frog: Dictionary = Ambience.CALLS.filter(func(one: Dictionary) -> bool: return one["sound"] == "rana")[0]
	var ponds := range(40).map(func(_n: int) -> Vector3: return ambience._place(frog, world.player.global_position)).filter(func(at: Vector3) -> bool: return at != Vector3.INF)
	check(not ponds.is_empty() and ponds.all(func(at: Vector3) -> bool: return Terrain.height(at.x, at.z) < Terrain.WATER), "las ranas cantan desde el agua (%d)" % ponds.size())
	# Los braseros crepitan de cerca y se callan de lejos.
	check(not ambience._burning.is_empty(), "hay braseros que suenan (%d)" % ambience._burning.size())
	world.player.global_position = Terrain.on_ground(ambience._burning[0] + Vector3(2, 0, 0))
	await wait(1.0)
	check(ambience._fires.any(func(fire: AudioStreamPlayer3D) -> bool: return fire.playing and fire.position == ambience._burning[0]), "el brasero de al lado crepita")
	world.player.global_position = Terrain.on_ground(Terrain.road(1, 420.0))
	await wait(1.0)
	check(ambience._fires.all(func(fire: AudioStreamPlayer3D) -> bool: return not fire.playing), "lejos de los braseros no se oye fuego")


func test_keyboard() -> void:
	# W (o la flecha arriba, o el stick del mando) mueve hacia delante según la cámara.
	var start: Vector3 = world.player.global_position
	Input.action_press(Controls.MOVE_UP)
	await wait(0.5)
	Input.action_release(Controls.MOVE_UP)
	var moved: Vector3 = world.player.global_position - start
	var forward := Vector3(-sin(world.camera_yaw), 0, -cos(world.camera_yaw))
	check(moved.dot(forward) > 1.0, "el teclado mueve al jugador hacia delante (%s)" % moved)
	await wait(0.2)


func test_mouse_does_not_move() -> void:
	var start: Vector3 = world.player.global_position
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = screen(0.25, 0.8)
	Input.parse_input_event(press)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = screen(0.25, 0.6)
	motion.relative = screen(0.0, -0.2)
	Input.parse_input_event(motion)
	await wait(0.4)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = motion.position
	Input.parse_input_event(release)
	check(world.player.global_position.distance_to(start) < 0.05, "arrastrar con el clic izquierdo no mueve al jugador")


func test_camera() -> void:
	# Tercera persona: la cámara va detrás del jugador, mirándolo.
	var cam: Camera3D = world.camera
	var player_pos: Vector3 = world.player.global_position
	var forward := Vector3(-sin(world.camera_yaw), 0, -cos(world.camera_yaw))
	var to_cam := cam.global_position - player_pos
	check(to_cam.dot(forward) < -1.0 and to_cam.y > 1.0, "la cámara está detrás y por encima del jugador (%s)" % to_cam)
	var look := -cam.global_transform.basis.z
	check(look.dot(forward) > 0.5, "la cámara mira hacia delante (%s)" % look)

	# Arrastrar con clic derecho gira la cámara, no mueve al jugador; la rueda la acerca.
	var yaw_before: float = world.camera_yaw
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	drag.relative = screen(0.08, 0.0)
	drag.position = screen(0.6, 0.5)
	Input.parse_input_event(drag)
	await wait(0.1)
	var distance_before: float = world.camera_distance
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = screen(0.5, 0.5)
	Input.parse_input_event(wheel)
	await wait(0.1)
	check(world.camera_distance < distance_before, "la rueda acerca la cámara")
	world.camera_distance = distance_before
	check(absf(angle_difference(yaw_before, world.camera_yaw)) > 0.3, "arrastrar con clic derecho gira la cámara (%s → %s)" % [yaw_before, world.camera_yaw])
	check(world.player.global_position.distance_to(player_pos) < 0.1, "girar la cámara no mueve al jugador")

	# Q gira la vista hacia la derecha (la cámara rodea al personaje por la izquierda)
	# y E hacia la izquierda.
	for spec in [[KEY_Q, -1.0], [KEY_E, 1.0]]:
		var before: float = world.camera_yaw
		var key := InputEventKey.new()
		key.physical_keycode = spec[0]
		key.pressed = true
		Input.parse_input_event(key)
		await wait(0.3)
		key = InputEventKey.new()
		key.physical_keycode = spec[0]
		key.pressed = false
		Input.parse_input_event(key)
		await wait(0.05)
		var turned := angle_difference(before, world.camera_yaw)
		check(turned * spec[1] > 0.3, "%s gira la cámara hacia su lado (%s)" % [OS.get_keycode_string(spec[0]), turned])


func test_jump() -> void:
	# Espacio salta: el cuerpo sube y vuelve al suelo, y no se puede saltar en el aire.
	var model: Node3D = world.player.model()
	if not model.has_method("play_jump"):
		return
	await wait(0.3)
	var skeleton: Skeleton3D = model.get("_skeleton")
	if skeleton:
		# Los clips de Mixamo traen la cadera a otra altura: sin corregirla el personaje
		# flotaba media altura por encima de su sombra.
		var feet := feet_height(skeleton)
		check(absf(feet) < 0.06, "los pies pisan el suelo en reposo (%.3f m)" % feet)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	key = InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = false
	Input.parse_input_event(key)
	check(world.player.is_jumping(), "Espacio hace saltar al jugador")
	check(not world.player.jump(), "no se puede volver a saltar en el aire")
	var anim: AnimationPlayer = model.get("_anim")
	var highest := 0.0
	var takeoff := -1.0
	for i in 150:
		await process_frame
		highest = maxf(highest, model.body_lift())
		if takeoff < 0.0 and model.body_lift() > 0.02:
			takeoff = (i + 1) / 60.0
	if anim:
		check(takeoff > 0.0 and takeoff < 0.3, "despega poco después de pulsar (%.2f s)" % takeoff)
	check(highest > HeroModel.JUMP_HEIGHT * 0.8, "el cuerpo sube al saltar (%s)" % highest)
	check(not world.player.is_jumping(), "el salto termina")
	check(absf(model.body_lift()) < 0.01, "vuelve al suelo (%s)" % model.body_lift())


## Altura sobre el suelo del pie más bajo (huesos de pies y dedos de los pies).
func feet_height(skeleton: Skeleton3D) -> float:
	var lowest := INF
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		if bone.ends_with("Foot") or bone.ends_with("ToeBase"):
			lowest = minf(lowest, (skeleton.global_transform * skeleton.get_bone_global_pose(i).origin).y)
	return lowest - world.player.global_position.y


func test_model() -> void:
	# Con el .glb en el proyecto, el protagonista es el modelo de Meshy elegido en HeroModel.
	if not HeroModel.is_available():
		return
	var model: Node3D = world.player.model()
	check(model is HeroModel, "el protagonista usa un modelo de Meshy (HeroModel)")
	for key in HeroModel.MODELS:
		check(ResourceLoader.exists(HeroModel.MODELS[key]), "el modelo «%s» sigue en el proyecto" % key)
	# Solo las mallas del archivo del modelo, sin la sombra ni los adornos de progresión
	# (que, con esqueleto, cuelgan del hueso de la cabeza dentro del modelo).
	var glb: Node3D = model.get("_model")
	var triangles := 0
	var box := AABB()
	for node in glb.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.owner != glb:
			continue
		for s in mi.mesh.get_surface_count():
			triangles += mi.mesh.surface_get_array_index_len(s) / 3
		var mbox := model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = mbox if box.size == Vector3.ZERO else box.merge(mbox)
	check(triangles > 5000 and triangles < 60000, "el modelo cabe en el presupuesto (%d triángulos)" % triangles)
	check(absf(box.position.y) < 0.05, "los pies del modelo están en el suelo (y = %s)" % box.position.y)
	check(absf(box.size.y - HeroModel.HEIGHT) < 0.05, "el modelo mide HEIGHT (%s)" % box.size.y)
	var anim: AnimationPlayer = model.get("_anim")
	if anim == null:
		# Sin esqueleto, la animación procedural mueve el cuerpo entero al andar.
		model.animate(0.1, 1.0)
		model.animate(0.1, 1.0)
		var body: Node3D = model.get("_body")
		check(not body.transform.is_equal_approx(Transform3D.IDENTITY), "el cuerpo se anima al andar")
		return
	# Con esqueleto: reposo, caminar y correr según la velocidad.
	for role in HeroModel.ANIMATIONS.get(HeroModel.CURRENT, {}):
		check(anim.has_animation(role), "el modelo tiene la animación «%s»" % role)
	model.animate(0.1, 0.0)
	check(anim.current_animation == "idle", "quieto reproduce el reposo (%s)" % anim.current_animation)
	model.animate(0.1, 0.3)
	check(anim.current_animation == "walk", "despacio camina (%s)" % anim.current_animation)
	model.animate(0.1, 1.0)
	check(anim.current_animation == "run", "a toda velocidad corre (%s)" % anim.current_animation)
	model.animate(0.1, 0.0)
	# La cadera no avanza: quien mueve al personaje es el juego.
	for role in ["walk", "run"]:
		var clip := anim.get_animation(role)
		for t in clip.get_track_count():
			if clip.track_get_type(t) == Animation.TYPE_POSITION_3D and String(clip.track_get_path(t)).ends_with("Hips"):
				var first: Vector3 = clip.track_get_key_value(t, 0)
				var last: Vector3 = clip.track_get_key_value(t, clip.track_get_key_count(t) - 1)
				check(is_equal_approx(first.z, last.z) and is_equal_approx(first.x, last.x),
					"«%s» va en el sitio (cadera de %s a %s)" % [role, first, last])


## Pasa un punto de la interfaz (pantalla base) a píxeles de la ventana.
func to_window(point: Vector2) -> Vector2:
	return point * Vector2(root.size) / root.get_visible_rect().size


## Clic en el centro de un control.
func click(control: Control) -> void:
	var at := to_window(control.get_global_rect().get_center())
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		Input.parse_input_event(event)
		await process_frame


## Espejo: en la ventana Cuerpo se ve el personaje entero fuera del panel, y en las demás
## la cámara se acerca a la cara. Con la ventana apaisada y con media pantalla (más alta que ancha).
func test_mirror_camera(editor: AppearanceEditor) -> void:
	var size_before := root.size
	var cam: Camera3D = world.camera
	# Sin nombrar la clase Player: este script se compila antes de que exista Game.
	var body_scale: float = world.player.get_script().get_script_constant_map()["WORLD_SCALE"]
	for layout in [[Vector2i(1280, 720), "apaisado"], [Vector2i(960, 1080), "a media pantalla"]]:
		root.size = layout[0]
		editor.open_window("cuerpo")
		await wait(1.5)
		var free: Rect2 = world.hud.style_free_rect()
		var feet: Vector3 = world.player.global_position + Vector3(0, 0.05, 0)
		var head := feet + Vector3(0, HeroModel.MAX_HEIGHT * body_scale * 0.95, 0)
		for point in [feet, head]:
			check(not cam.is_position_behind(point) and free.has_point(cam.unproject_position(point)),
				"el Espejo enseña el cuerpo entero %s" % layout[1])
		var body_distance := cam.global_position.distance_to(world.player.face_position())
		editor.open_window("ojos")
		await wait(1.5)
		var face: Vector3 = world.player.face_position()
		check(free.has_point(cam.unproject_position(face)), "en la ventana Ojos se ve la cara %s" % layout[1])
		check(cam.global_position.distance_to(face) < body_distance * 0.7,
			"en la ventana Ojos la cámara se acerca %s" % layout[1])
	root.size = size_before
	await wait(0.2)


## La armadura y las armas de iniciado se ven puestas en los cuatro cuerpos, y al quitarlas vuelven a la mochila.
func attack_key(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_J
	event.keycode = KEY_J
	event.pressed = pressed
	Input.parse_input_event(event)


func mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)
	await wait(0.05)


func wear(id: String) -> void:
	TestDresser.arm(game, id)


## El rayo de la varita se para en el primero que encuentra, y solo cargado alcanza a los de alrededor.
func _test_bolt(dummy: Node3D, way: Vector3) -> void:
	var bolt_script: GDScript = load("res://scripts/world/magic_bolt.gd")
	var behind: Node3D = load("res://scripts/world/training_dummy.gd").new()
	world.add_child(behind)
	behind.global_position = dummy.global_position - way * 1.2
	await wait(0.2)
	var health := [dummy.health, behind.health]
	attack_key(true)
	attack_key(false)
	await wait(0.45)
	check(dummy.health < health[0] and behind.health == health[1], "el rayo da al primero y no lo atraviesa")
	await wait(0.8)
	health = [dummy.health, behind.health]
	var light: OmniLight3D = world.player.combat._glow.get_child(1)
	var sound: GDScript = load("res://scripts/world/magic_sound.gd")
	var hum: AudioStreamPlayer3D = world.player.combat._hum
	attack_key(true)
	await wait(0.6)
	var before := light.light_color
	check(hum.playing and hum.stream == sound.stream("carga", 1), "la varita zumba mientras se carga")
	await wait(0.8)
	check(before.is_equal_approx(bolt_script.color_of(1, false)) and light.light_color.is_equal_approx(bolt_script.color_of(1, true)), "la varita cambia de tono al cargarse del todo")
	attack_key(false)
	await wait(1.0)
	check(not hum.playing, "el zumbido se calla al soltar")
	check(dummy.health < health[0] and behind.health < health[1], "el rayo cargado estalla y alcanza al de detrás")
	behind.queue_free()
	# De más lejos de lo que llega, y al aire: no da a nadie.
	var hits := []
	var wand: Node3D = world.player.model().weapon_node()
	for spec: Array in [[dummy.center(), 1.0], [wand.global_position + Vector3(0, 8, 0.1), 24.0], [wand.global_position, 24.0]]:
		var bolt: Node3D = bolt_script.cast(world, wand, Vector3.ZERO, spec[0], spec[1], &"blancos")
		bolt.struck.connect(func(target: Node3D, _at: Vector3): hits.append(target))
	await wait(1.0)
	check(hits.is_empty(), "el rayo no da a quien queda más lejos de su alcance (%s)" % [hits])
	check(world.get_children().all(func(node: Node) -> bool: return node.get_script() != bolt_script), "los rayos se borran al apagarse")
	# Cada rango se ve distinto, y quita lo mismo.
	check(bolt_script.RANKS.size() == GameData.BOLT_RANKS.size(), "cada rango del rayo tiene su aspecto")
	var size := 0.0
	var colors := []
	for rank in range(1, GameData.BOLT_RANKS.size() + 1):
		var key := InputEventKey.new()
		key.physical_keycode = KEY_0 + rank
		key.ctrl_pressed = true
		key.pressed = true
		Input.parse_input_event(key)
		await wait(0.1)
		check(world.player.combat.rank == rank, "la tecla %d pone el rayo en ese rango" % rank)
		var look: Dictionary = bolt_script.look_of(world.player.combat.rank)
		check(look["size"] > size and look["color"] not in colors, "el rayo de rango %d es mayor y de otro color" % rank)
		size = look["size"]
		colors.append(look["color"])
		# Con la vida entera, para que no caiga a mitad.
		dummy.health = dummy.HEALTH
		var full: float = dummy.health
		var heard := []
		var listen := func(node: Node):
			if node is AudioStreamPlayer3D:
				heard.append(node.stream)
		world.child_entered_tree.connect(listen)
		attack_key(true)
		attack_key(false)
		await wait(1.0)
		world.child_entered_tree.disconnect(listen)
		check(heard.size() == 1 and heard[0] in [sound.stream("toque", rank, "_a"), sound.stream("toque", rank, "_b")], "el rayo de rango %d suena a su rango" % rank)
		for kind: Array in [["cargado", ""], ["carga", ""], ["listo", ""]]:
			check(sound.stream(kind[0], rank, kind[1]) != null, "hay sonido «%s» de rango %d" % [kind[0], rank])
		check(dummy.health < full, "el rayo de rango %d da en el blanco" % rank)
	game.set_bolt_rank(1)


## Muñeco de práctica: se saca el arma, se pega con las tres y se guarda.
func test_combat() -> void:
	var dummy = world.dummy
	check(dummy != null, "hay un muñeco de práctica")
	var fight = world.player.combat
	var landed := []
	var note := func(amount: int, crit: bool): landed.append([amount, crit])
	fight.landed.connect(note)
	var way := Vector3(1, 0, -0.35).normalized()
	world.camera_yaw = atan2(way.x, way.z)

	wear("espada_iniciado")
	await go(GameData.DUMMY_POS + way * 2.4, 0.4)
	var hero: HeroModel = world.player.model()
	var skeleton: Skeleton3D = hero.get("_skeleton")
	if fight.is_drawn():
		# Un clic de las pruebas de antes la pudo sacar.
		fight.toggle()
		await wait(0.6)
	check(not fight.is_drawn(), "la espada empieza a la espalda")
	var heard := []
	var listen := func(node: Node):
		if node is AudioStreamPlayer3D:
			heard.append(node.stream.resource_path.get_file().get_basename())
	world.child_entered_tree.connect(listen)
	attack_key(true)
	await wait(0.3)
	check(fight.is_drawn() and (skeleton.get_node("Arma") as BoneAttachment3D).bone_name == "mixamorig_RightHand", "al atacar, la espada pasa a la mano")
	await wait(1.6)
	attack_key(false)
	check(landed.size() >= 3 and landed.size() <= 5, "manteniendo, la espada encadena tajos y cada uno da una vez (%d)" % landed.size())
	check(dummy.health < dummy.HEALTH, "los tajos quitan vida al muñeco")
	await wait(1.2)
	check(not fight.is_attacking(), "al soltar deja de atacar")
	world.child_entered_tree.disconnect(listen)
	var said := func(what: String) -> int: return heard.filter(func(one: String) -> bool: return one.begins_with(what)).size()
	check(said.call("sacar") == 1, "la espada suena al sacarla")
	check(said.call("golpe_paja") == landed.size() and said.call("golpe_cuerpo") == 0, "cada golpe al muñeco suena a paja (%d de %d)" % [said.call("golpe_paja"), landed.size()])
	check(said.call("tajo") == landed.size() and said.call("tajo_fuerte") >= 1, "cada tajo silba una vez, y el tercero más fuerte (%d)" % said.call("tajo"))
	# Las dos manos están en la empuñadura.
	var right := final_bone(skeleton, "RightHand")
	var left := final_bone(skeleton, "LeftHand")
	await wait(0.1)
	check(right.global_position.distance_to(left.global_position) < 0.42, "en guardia coge la espada con las dos manos (%.2f)" % right.global_position.distance_to(left.global_position))
	right.queue_free()
	left.queue_free()
	world.player.combat.toggle()
	await wait(0.4)
	check(not fight.is_drawn() and (skeleton.get_node("Arma") as BoneAttachment3D).bone_name == "mixamorig_Spine2", "la espada vuelve a la espalda")

	# Corriendo hacia él con el ataque pulsado, frena a distancia de tajo y no se le echa encima.
	for from: float in [2.6, 0.9]:
		landed.clear()
		await go(GameData.DUMMY_POS + way * from, 0.3)
		Input.action_press(Controls.MOVE_UP)
		attack_key(true)
		await wait(1.3)
		Input.action_release(Controls.MOVE_UP)
		attack_key(false)
		var gap := Vector2(world.player.global_position.x - dummy.global_position.x, world.player.global_position.z - dummy.global_position.z).length()
		check(gap > 1.3 and gap < 1.8 and landed.size() >= 2, "desde %.1f m pega sin quedar encima (a %.2f m, %d golpes)" % [from, gap, landed.size()])
		await wait(0.8)
		dummy.health = dummy.HEALTH
	world.player.combat.toggle()
	await wait(0.6)

	# De lejos la espada no llega.
	landed.clear()
	await go(GameData.DUMMY_POS + way * 5.0, 0.3)
	attack_key(true)
	attack_key(false)
	await wait(1.2)
	check(landed.is_empty(), "de lejos la espada no da")

	wear("arco_iniciado")
	await wait(0.2)
	attack_key(true)
	await wait(1.2)
	check(landed.is_empty() and fight.is_attacking(), "el arco se queda tensado mientras se mantiene")
	attack_key(false)
	await wait(0.8)
	check(landed.size() == 1, "al soltar, la flecha da en el muñeco (%d)" % landed.size())
	check((dummy.get("_arrows") as Array).size() == 1, "la flecha se queda clavada")

	landed.clear()
	wear("varita_iniciado")
	await wait(0.2)
	attack_key(true)
	attack_key(false)
	await wait(1.0)
	check(landed.size() == 1, "un toque de varita lanza un rayo (%d)" % landed.size())
	attack_key(true)
	await wait(1.4)
	attack_key(false)
	await wait(1.0)
	check(landed.size() == 2, "manteniendo, la varita lanza un rayo cargado (%d)" % landed.size())
	if landed.size() == 2 and not landed[0][1] and not landed[1][1]:
		check(landed[1][0] > landed[0][0], "el rayo cargado quita más que el de un toque")
	await _test_bolt(dummy, way)

	# Derribado se cae, no recibe golpes y se vuelve a levantar.
	dummy.take_hit(9999, false, Vector3.LEFT, dummy.center())
	check(dummy.is_down() and not dummy.take_hit(5, false, Vector3.LEFT, dummy.center()), "sin vida, el muñeco cae")
	await wait(dummy.DOWN_TIME + 1.0)
	check(not dummy.is_down() and dummy.health == dummy.HEALTH, "el muñeco se levanta con toda la vida")

	# Con el ratón: se apunta donde está el puntero.
	landed.clear()
	wear("arco_iniciado")
	await wait(0.2)
	var at: Vector2 = root.get_final_transform() * world.camera.unproject_position(dummy.center())
	await mouse(at, true)
	check(world.player.combat.aim.distance_to(dummy.center()) < 0.5, "el clic apunta al muñeco")
	await wait(1.0)
	await mouse(at, false)
	await wait(0.8)
	check(landed.size() == 1, "con el clic izquierdo la flecha da en el muñeco (%d)" % landed.size())
	landed.clear()
	at = root.get_final_transform() * world.camera.unproject_position(world.player.global_position + way.cross(Vector3.UP) * 5.0)
	await mouse(at, true)
	await wait(1.0)
	await mouse(at, false)
	await wait(0.8)
	check(landed.is_empty(), "apuntando a otro lado, la flecha no da")

	# Un clic sobre un botón no ataca, y con una pantalla abierta tampoco.
	wear("espada_iniciado")
	await wait(0.2)
	await click(world.hud.get("_menu_button"))
	await wait(0.1)
	check(world.hud.get("_menu_panel").visible and not fight.is_attacking(), "el clic en el botón del menú lo abre y no ataca")
	world.hud.call("_toggle_menu")
	world.hud.open_character()
	attack_key(true)
	attack_key(false)
	await wait(0.4)
	check(not fight.is_drawn(), "con la pantalla del personaje abierta no se ataca")
	world.hud.close_character()
	await wait(0.2)
	game.unequip_slot("arma")
	await wait(0.1)
	attack_key(true)
	attack_key(false)
	await wait(0.4)
	check(not fight.is_attacking(), "sin arma no se ataca")
	wear("espada_iniciado")
	fight.landed.disconnect(note)
	await wait(0.2)


## Espera a que se cumpla algo, como mucho `most` segundos. Devuelve si se cumplió.
func until(condition: Callable, most: float) -> bool:
	for i in int(most * 60.0):
		if condition.call():
			return true
		await process_frame
	return condition.call()


## Defenderse: bloquear, parar justo a tiempo y esquivar.
func test_defense() -> void:
	var player = world.player
	var fight = player.combat
	wear("espada_iniciado")
	# Lejos del Espejo, que al abrirse guarda el arma, y del rival.
	var clear := GameData.DUMMY_POS + Vector3(0, 0, 4.0)
	await go(clear, 0.5)
	var key := func(code: Key, pressed: bool):
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
	key.call(KEY_V, true)
	await wait(1.0)
	check(fight.is_guarding(), "con V saca la espada y bloquea")
	fight.press()
	fight.release()
	await wait(0.2)
	check(fight.is_attacking(), "atacar con el bloqueo puesto da el tajo entero")
	await wait(1.4)
	check(fight.is_guarding(), "y después vuelve a bloquear")
	fight.press()
	await wait(0.1)
	fight.guard(true)
	await wait(0.1)
	check(fight.is_guarding(), "bloquear corta un tajo que aún se está cargando")
	await wait(fight.STOW_AFTER + 0.5)
	check(fight.is_guarding(), "un bloqueo largo no guarda la espada")
	var facing: Vector3 = player.model().combat().get_skeleton().global_basis.z.normalized()
	var hit := func(way: Vector3) -> float:
		player.health = player.max_health()
		player.take_hit(40, false, way, player.center(), 1.35)
		return player.max_health() - player.health
	var full: float = game.damage_taken(40)
	check(hit.call(-facing) < full * 0.35 and fight.stopped == "bloqueo", "por delante, el bloqueo deja pasar poco daño")
	check(hit.call(-facing + facing.cross(Vector3.UP)) < full * 0.35, "también si el tajo viene de lado")
	check(is_equal_approx(hit.call(facing), full) and fight.stopped == "", "por la espalda no para nada")
	key.call(KEY_V, false)
	await wait(1.0)
	check(not fight.is_guarding(), "al soltar deja de bloquear")
	var parried := [0]
	var note := func(): parried[0] += 1
	player.parried.connect(note)
	key.call(KEY_V, true)
	await wait(0.1)
	check(hit.call(-facing) == 0.0 and parried[0] == 1, "justo a tiempo, para el golpe del todo")
	key.call(KEY_V, false)
	await wait(0.1)
	key.call(KEY_V, true)
	await wait(0.1)
	check(hit.call(-facing) > 0.0, "machacar el botón no vale: solo bloquea")
	key.call(KEY_V, false)
	player.parried.disconnect(note)
	await wait(0.8)

	# Un tajo del rival contra una parada: sale rebotado.
	var rival = world.rival
	rival.recoil(Vector3(0, 0, -1))
	check(not rival.combat.is_attacking() and rival.get("_reel") > 0.3, "al que le paran el golpe se tambalea")
	await wait(0.8)
	rival.global_position = GameData.RIVAL_POS

	var from: Vector3 = player.global_position
	key.call(KEY_SHIFT, true)
	key.call(KEY_SHIFT, false)
	await wait(0.1)
	check(player.is_dodging() and hit.call(-facing) == 0.0, "esquivando no le dan")
	check(not player.dodge(), "no puede esquivar otra vez enseguida")
	await wait(0.5)
	check(player.global_position.distance_to(from) > 1.0 and player.global_position.distance_to(from) < 3.0, "da un paso rápido (%.2f m)" % player.global_position.distance_to(from))
	check(is_equal_approx(hit.call(-facing), full), "después ya le pueden dar")
	await wait(0.4)
	check(player.dodge(), "y al rato puede esquivar de nuevo")
	player.health = player.max_health()
	await wait(0.6)


## El rival: espera, ataca si te acercas, te derriba, recibe golpes, cae y se levanta.
func test_rival() -> void:
	var player = world.player
	var rival = world.rival
	var data: Dictionary = GameData.RIVAL
	# Sin suerte de por medio: aquí no se defiende (lo suyo se prueba en test_wits).
	rival.wits = {"block": 0.0, "dodge": 0.0, "react": Vector2.ZERO, "hold": 0.45}
	check(rival.model() is AdultModel and rival.model().weapon_node() != null, "el rival es un humano con espada")
	await go(GameData.PLAYER_SPAWN, 1.0)
	check(rival.global_position.distance_to(GameData.RIVAL_POS) < 0.1, "de lejos, el rival espera en su sitio")

	var full: float = player.max_health()
	player.health = full
	await go(GameData.RIVAL_POS + Vector3(0, 0, 4.5), 0.0)
	check(await until(func(): return player.health < full, 6.0), "si te acercas, va a por ti y te da")
	check(player.model().get("_react").get("_bend") != Vector2.ZERO or player.model().get("_react").get("_speed") != Vector2.ZERO,
		"el golpe sacude al personaje")
	check(full - player.health < float(data["attack"]) * 4.0, "la Defensa cuenta en los golpes del rival (%.0f)" % (full - player.health))

	# Con una pantalla abierta no ataca.
	world.hud.open_character()
	await wait(1.5)
	var before: float = player.health
	await wait(2.5)
	check(player.health >= before, "con la pantalla del personaje abierta el rival no pega")
	world.hud.close_character()

	# Un golpe fuerte le corta el ataque.
	check(await until(func(): return rival.combat.is_attacking(), 6.0), "vuelve a atacar al cerrarla")
	rival.take_hit(10, true, Vector3.BACK, rival.center(), 1.6)
	check(not rival.combat.is_attacking() and rival.health == float(data["health"]) - 10.0, "un crítico le corta el ataque")
	# Se tambalea: unos pasos atrás, sin atacar.
	var stood: Vector3 = rival.global_position
	await wait(0.4)
	check(rival.global_position.distance_to(stood) > 0.35 and not rival.combat.is_attacking(), "y lo echa atrás (%.2f m)" % rival.global_position.distance_to(stood))
	# El cuerpo gira hacia donde lo empuja cada tajo.
	var react: HeroReact = rival.model().get("_react")
	var turned := []
	for side: float in [-1.0, 1.0]:
		await wait(0.6)
		var facing: Vector3 = -rival.model().global_basis.z.normalized()
		rival.take_hit(1, false, -facing + facing.cross(Vector3.UP) * side, rival.center(), 1.35)
		await wait(0.1)
		turned.append(react.get("_twist"))
	check(turned[0] * turned[1] < 0.0 and minf(absf(turned[0]), absf(turned[1])) > 0.1, "según el lado del golpe, el tronco gira a un lado o al otro (%.2f y %.2f)" % turned)

	# Sin vida, el jugador cae, no puede moverse y se levanta con toda la vida.
	player.take_hit(9999, false, Vector3.BACK, player.center())
	check(player.is_down() and player.health == 0.0, "sin vida, el jugador cae")
	check(not player.take_hit(5, false, Vector3.BACK, player.center()), "en el suelo no le pueden pegar")
	await wait(1.2)
	var hips := final_bone(player.model().get("_skeleton"), "Hips")
	await wait(0.1)
	check(hips.global_position.y < 0.45, "cae hasta el suelo (cadera a %.2f m)" % hips.global_position.y)
	var there: Vector3 = player.global_position
	Input.action_press(Controls.MOVE_UP)
	attack_key(true)
	await wait(0.4)
	Input.action_release(Controls.MOVE_UP)
	attack_key(false)
	check(player.global_position.distance_to(there) < 0.05 and not player.combat.is_attacking(), "en el suelo ni anda ni ataca")
	check(await until(func(): return not player.is_stunned(), 6.0), "se levanta")
	check(player.health == player.max_health() and hips.global_position.y > 0.9, "de pie y con toda la vida (%.2f m)" % hips.global_position.y)
	hips.queue_free()
	await wait(3.0)
	check(player.health == player.max_health(), "tras derribarte, te deja en paz")

	# El jugador le pega con su espada y lo derriba.
	var wins: int = game.victories
	await go(rival.global_position + Vector3(0, 0, 1.6), 0.1)
	var life: float = rival.health
	attack_key(true)
	await wait(0.8)
	attack_key(false)
	check(rival.health < life, "la espada del jugador le quita vida")
	rival.take_hit(9999, false, Vector3.FORWARD, rival.center())
	check(rival.is_down() and game.victories == wins + 1, "al derribarlo se cuenta la victoria")
	check(not player.is_jumping(), "y no da un salto de alegría")
	check(not rival.take_hit(5, false, Vector3.FORWARD, rival.center()), "en el suelo no recibe golpes")
	check(await until(func(): return rival.can_fight(), float(data["down_time"]) + 2.0) and rival.health == float(data["health"]),
		"el rival se levanta con toda la vida")

	# Si te vas lejos, vuelve a su sitio.
	rival.take_hit(5, false, Vector3.FORWARD, rival.center())
	await go(GameData.RIVAL_POS + Vector3(0, 0, 9.0), 0.0)
	check(await until(func(): return rival.global_position.distance_to(GameData.RIVAL_POS) > 1.5, 3.0), "herido, persigue al jugador")
	await go(GameData.PLAYER_SPAWN + Vector3(0, 0, 4), 0.0)
	check(await until(func(): return rival.global_position.distance_to(GameData.RIVAL_POS) < 0.4, 8.0), "si te alejas, vuelve a su sitio")
	await wait(0.3)
	check(rival.health == float(data["health"]), "y recupera la vida")
	player.health = player.max_health() * 0.5
	await wait(GameData.PLAYER_HEAL_AFTER + 1.0)
	check(player.health > player.max_health() * 0.5, "sin recibir golpes, el jugador se cura poco a poco")


## El rival avisa, bloquea y se aparta.
func test_wits() -> void:
	var player = world.player
	var rival = world.rival
	wear("espada_iniciado")
	await go(GameData.PLAYER_SPAWN, 0.5)
	rival.health = GameData.RIVAL["health"]
	rival.global_position = GameData.RIVAL_POS
	var near := GameData.RIVAL_POS + Vector3(0, 0, 1.6)

	# Avisa antes de cada ataque, con tiempo para defenderse.
	rival.wits = {"block": 0.0, "dodge": 0.0, "react": Vector2.ZERO, "hold": 0.45}
	rival.set("_warned", false)
	await go(near, 0.0)
	check(await until(func(): return rival.get("_warned"), 6.0), "avisa antes de atacar")
	check(not rival.model().weapon_node().find_children("*", "MeshInstance3D", false, false).is_empty(), "con un destello en la hoja")
	var life: float = player.health
	var frames := 0
	while player.health >= life and frames < 120:
		await process_frame
		frames += 1
	check(frames > 18 and frames < 60, "da tiempo a reaccionar (%.2f s)" % (frames / 60.0))

	# Bloquea: le llega poco, y el tercer tajo se lo rompe.
	var ready := func():
		player.health = player.max_health()
		rival.health = GameData.RIVAL["health"]
		rival.set("_swinging", 0.0)
		rival.set("_rest", 5.0)
		rival.combat.interrupt()
		player.global_position = rival.global_position + Vector3(0, 0, 1.6)
	await until(func(): return not rival.combat.is_attacking() and rival.get("_reel") <= 0.0, 4.0)
	rival.wits = {"block": 1.0, "dodge": 0.0, "react": Vector2(0.05, 0.05), "hold": 0.45}
	ready.call()
	await wait(1.0)
	ready.call()
	attack_key(true)
	check(await until(func(): return rival.combat.is_guarding(), 1.5), "bloquea al ver venir el tajo")
	check(await until(func(): return rival.combat.stopped == "bloqueo", 1.0), "y lo para")
	check(rival.health > float(GameData.RIVAL["health"]) - 8.0, "casi sin daño (%.0f)" % rival.health)
	check(await until(func(): return rival.get("_reel") > 0.0, 2.5) and not rival.combat.is_guarding(), "el tajo fuerte le rompe el bloqueo")
	attack_key(false)
	await wait(1.5)
	check(not rival.combat.is_guarding(), "luego baja la guardia")

	# Se aparta: el tajo no le da.
	rival.wits = {"block": 0.0, "dodge": 1.0, "react": Vector2(0.05, 0.05), "hold": 0.45}
	ready.call()
	await wait(0.6)
	ready.call()
	var stood: Vector3 = rival.global_position
	attack_key(true)
	await wait(0.05)
	attack_key(false)
	check(await until(func(): return rival.get("_dodging") > 0.0, 1.5), "se aparta al ver venir el tajo")
	await wait(0.5)
	check(rival.health == float(GameData.RIVAL["health"]) and rival.global_position.distance_to(stood) > 0.8, "y no le da (%.2f m)" % rival.global_position.distance_to(stood))

	# Con las suyas, ni siempre ni nunca.
	rival.wits = GameData.RIVAL["wits"]
	seed(5)
	var plans := {"": 0, "bloqueo": 0, "esquiva": 0}
	for i in 200:
		rival.set("_plan", "")
		rival.set("_cover", 0.0)
		rival.call("_choose")
		plans[rival.get("_plan")] += 1
	rival.set("_plan", "")
	check(plans[""] > 60 and plans["bloqueo"] > 40 and plans["esquiva"] > 15, "de serie, unas veces se defiende y otras no %s" % plans)
	rival.wits = {"block": 0.0, "dodge": 0.0, "react": Vector2.ZERO, "hold": 0.45}
	player.health = player.max_health()
	await go(GameData.PLAYER_SPAWN + Vector3(0, 0, 4), 0.0)
	await until(func(): return rival.global_position.distance_to(GameData.RIVAL_POS) < 0.4, 8.0)


## Derribar enemigos da experiencia, y al subir de nivel se cura y se avisa.
func test_level_up() -> void:
	var player = world.player
	var rival = world.rival
	game.level = 1
	game.experience = 0
	await until(func(): return rival.can_fight(), 8.0)
	rival.take_hit(9999, false, Vector3.FORWARD, rival.center())
	check(game.experience == game.kill_experience(rival.level) and game.level == 1, "derribar al rival da experiencia (%d)" % game.experience)
	player.health = 5.0
	var life: float = player.max_health()
	game.gain_experience(game.experience_needed())
	await process_frame
	check(game.level == 2 and player.max_health() > life and player.health == player.max_health(), "al subir de nivel se cura del todo")
	check(world.hud.get("_toast_label").text.contains("Nivel 2"), "y se ve en pantalla")
	# Un enemigo de más nivel aguanta y pega más.
	var strong = load("res://scripts/world/rival.gd").create("rival", GameData.RIVAL_POS, player, 10)
	check(strong.health > float(GameData.RIVAL["health"]) * 2.0 and strong.roll_damage(1.0)["amount"] > GameData.RIVAL["attack"] * 1.5, "con más nivel, aguanta y pega más")
	strong.free()
	game.level = 1
	game.experience = 0
	for drop in get_nodes_in_group(LootDrop.GROUP):
		drop.queue_free()
	await until(func(): return rival.can_fight(), 8.0)


## Las misiones en el mundo: esquivar cuenta, llegar cuenta, y el premio va a la mochila.
func test_missions() -> void:
	var player = world.player
	game.mission = 1
	game.mission_taken = true
	game.mission_count = 0
	var label: Label = world.hud.get("_mission_label")
	var had: int = game.equipment.items.size()
	for i in 3:
		player._dodging = 0.2
		player.take_hit(5, false, Vector3.FORWARD, player.center())
	check(game.mission == 2 and game.equipment.items.size() == had + 1, "esquivar tres golpes cumple la misión y da su premio")
	check(label.text.contains("Habla con Tomillo"), "la siguiente hay que ir a pedirla (%s)" % label.text)
	game.take_mission()
	check(label.text.contains("0 de 2") and world.hud.get("_toast_label").text.contains("Misión cumplida"), "y se ve en pantalla (%s)" % label.text)
	# Con la mochila llena, el premio se queda en el suelo.
	while not game.equipment.is_full():
		game.add_gear("anillo_raiz")
	game.mission = 3
	game.mission_taken = true
	game.mission_event("derribar", "bruto")
	var drops := get_nodes_in_group(LootDrop.GROUP)
	check(drops.size() == 1 and drops[0].items == ["yelmo_corteza"], "con la mochila llena, el premio cae al suelo")
	for drop in drops:
		drop.queue_free()
	check(game.mission == 4, "y la misión se cumple igual")
	world.visit(1)
	await wait(1.0)
	check(game.mission == 4, "sin que se la encarguen, llegar no cuenta")
	game.take_mission()
	await wait(1.0)
	check(game.mission == 5, "llegar a la zona cumple la suya")
	game.reset_state()
	wear("espada_iniciado")
	await go(GameData.PLAYER_SPAWN, 0.3)


## El jefe: avisa, golpea el suelo (se puede saltar y esquivar), se enfurece y llama a dos, y al perder se queda en su sitio.
func test_boss() -> void:
	var player = world.player
	var boss = world.boss
	var hud = world.hud
	game.level = GameData.MAX_LEVEL
	check(boss.level == GameData.MAX_LEVEL and Terrain.height(boss.home.x, boss.home.z) == Terrain.height(boss.home.x + 6.0, boss.home.z + 6.0), "el jefe está en la explanada")
	player.global_position = Terrain.on_ground(boss.home + Vector3(0, 0, 9.0))
	player.health = player.max_health()
	await wait(0.6)
	check(boss.mood == 1 and hud.get("_boss").visible, "te ve y sale su vida en pantalla")
	check(boss.combat != null and boss.model().get("_head").has_node("Corona"), "lleva corona")

	# El golpe al suelo: tres veces, quieto, saltando y lejos.
	var pounds := [0]
	boss.quaked.connect(func(): pounds[0] += 1)
	var lost := {}
	for how: String in ["quieto", "saltando", "lejos"]:
		boss._quake_wait = 0.0
		check(await until(func():
			player.health = player.max_health()
			return boss._danger != null, 12.0), "prepara el golpe al suelo (%s)" % how)
		var from := Time.get_ticks_msec()
		var frames := [0]
		# Solo cuenta el temblor: el tajo, que también da de cerca, se evita apartándose.
		player.global_position = Terrain.on_ground(boss.global_position + Vector3(0, 0, 8.0 if how == "lejos" else 3.9))
		var count: int = pounds[0]
		var jumped := false
		while pounds[0] == count and frames[0] < 240:
			frames[0] += 1
			player.health = player.max_health()
			if how == "saltando" and not jumped and boss.combat.time_to_cut() < 0.3:
				jumped = player.jump()
			await process_frame
		if how == "quieto":
			check(frames[0] > 45 and frames[0] < 130, "avisa con tiempo (%.2f s)" % (frames[0] / 60.0))
		check(pounds[0] == count + 1, "golpea el suelo (%s)" % how)
		lost[how] = player.max_health() - player.health
		player.health = player.max_health()
		await wait(1.2)
	check(lost["quieto"] > 0.0, "quedarse quieto dentro duele (%.0f)" % lost["quieto"])
	check(lost["saltando"] == 0.0 and lost["lejos"] == 0.0, "saltando o fuera, no (%.0f y %.0f)" % [lost["saltando"], lost["lejos"]])

	# A media vida se enfurece y llama a dos.
	var many: int = world.enemies.size()
	var slow: float = boss.combat.tempo
	player.health = player.max_health()
	await until(func():
		player.health = player.max_health()
		return boss._danger == null, 5.0)
	boss._dodging = 0.0
	boss._uncover()
	check(boss.take_hit(int(boss.full_health * 0.55), false, Vector3.FORWARD, boss.center()), "se le puede dar")
	await wait(0.2)
	check(boss.raging and boss.combat.tempo > slow and world.enemies.size() == many + 2, "a media vida se enfurece y llama a dos")
	check(hud.get("_boss_bar").value < 0.5, "su barra baja")
	# Uno de los llamados no se vuelve a levantar.
	var helper = world.helpers[0]
	helper._dodging = 0.0
	helper.take_hit(99999, false, Vector3.FORWARD, helper.center())
	player.global_position = Terrain.on_ground(boss.home + Vector3(0, 0, 60.0))
	check(await until(func(): return boss.mood != 1, 6.0), "si te vas, lo deja")
	check(not boss.raging and world.helpers.is_empty(), "se calma y se van los suyos")
	check(await until(func(): return world.enemies.size() == many, 6.0), "y no queda ninguno")
	check(await until(func(): return boss.mood == 0 and boss.health == boss.full_health, 25.0), "y vuelve a su sitio curado")
	await wait(0.2)
	check(not hud.get("_boss").visible, "sin su barra")

	# Darle de lejos también lo despierta, con su aviso.
	var calls := [0]
	boss.roused.connect(func(): calls[0] += 1)
	boss.take_hit(5, false, Vector3.FORWARD, boss.center())
	boss.take_hit(5, false, Vector3.FORWARD, boss.center())
	check(calls[0] == 1 and boss.mood == 1, "un golpe de lejos lo despierta y avisa una vez")

	# Y se le vence.
	game.mission = GameData.MISSIONS.size() - 1
	game.mission_taken = true
	player.global_position = Terrain.on_ground(boss.home + Vector3(0, 0, 3.0))
	player.health = player.max_health()
	await wait(0.3)
	boss.take_hit(int(boss.full_health * 0.6), false, Vector3.FORWARD, boss.center())
	boss.take_hit(99999, false, Vector3.FORWARD, boss.center())
	check(boss.is_down() and world.helpers.is_empty(), "se le puede vencer, y los suyos se van")
	check(game.mission == GameData.MISSIONS.size(), "cumple la última misión")
	await wait(4.0)
	check(hud.get("_popup_overlay").visible, "sale el mensaje del final")
	hud.get("_popup_overlay").visible = false
	var loot: Array = get_nodes_in_group(LootDrop.GROUP).filter(func(drop) -> bool: return drop.level == boss.level)
	check(loot.size() == 1 and loot[0].items.size() == 2, "suelta dos objetos de su nivel")
	for drop in get_nodes_in_group(LootDrop.GROUP):
		drop.queue_free()
	game.reset_state()
	wear("espada_iniciado")
	await go(GameData.PLAYER_SPAWN, 0.5)


## Los del camino: una rápida y floja, y uno lento y fuerte.
func test_enemies() -> void:
	var player = world.player
	wear("espada_iniciado")
	check(world.enemies.size() == 2 + GameData.ENEMY_SPOTS.size(), "están todos los enemigos")
	var found := {}
	for enemy in world.enemies:
		if not found.has(enemy.kind):
			found[enemy.kind] = enemy
		check(GameData.LOOT.has(enemy.kind), "%s suelta botín" % enemy.kind)
	var pace := {}
	var blow := {}
	for kind: String in ["salteadora", "bruto"]:
		var enemy = found[kind]
		var data: Dictionary = GameData.ENEMIES[kind]
		enemy.wits = {"block": 0.0, "dodge": 0.0, "react": Vector2.ZERO, "hold": 0.45}
		await go(GameData.PLAYER_SPAWN, 0.1)
		player.global_position = Terrain.on_ground(enemy.home + Vector3(0, 0, 14.0))
		await wait(1.0)
		check(enemy.visible and enemy.global_position.distance_to(enemy.home) < 0.3, "%s espera en su sitio" % kind)
		check(Terrain.road_gap(enemy.global_position.x, enemy.global_position.z) < 3.0, "%s está en el camino" % kind)
		player.global_position = Terrain.on_ground(enemy.home + Vector3(0, 0, 5.5))
		player.health = player.max_health()
		var from: Vector3 = enemy.global_position
		await wait(0.9)
		pace[kind] = enemy.global_position.distance_to(from)
		check(pace[kind] > 0.4, "%s viene a por ti" % kind)
		var hurt := [0]
		var note := func(amount: int): hurt[0] = amount
		player.hurt.connect(note)
		player.global_position = Terrain.on_ground(enemy.global_position + Vector3(0, 0, 1.6))
		check(await until(func(): return hurt[0] > 0, 8.0), "%s te da" % kind)
		player.hurt.disconnect(note)
		blow[kind] = hurt[0]
		player.health = player.max_health()
		var wins: int = game.victories
		enemy.take_hit(9999, false, Vector3.FORWARD, enemy.center())
		check(enemy.is_down() and game.victories == wins + 1 and enemy.health == 0.0, "%s se puede derribar" % kind)
	check(pace["salteadora"] > pace["bruto"] * 1.4, "la salteadora es más rápida (%.1f y %.1f m)" % [pace["salteadora"], pace["bruto"]])
	# De media: un golpe suelto puede ser crítico.
	for kind: String in blow:
		var total := 0
		for i in 400:
			total += found[kind].roll_damage(1.0)["amount"]
		blow[kind] = total / 400.0
	check(blow["bruto"] > blow["salteadora"] * 2.0, "el bruto pega más fuerte (%.1f y %.1f)" % [blow["bruto"], blow["salteadora"]])
	check(float(GameData.ENEMIES["bruto"]["health"]) > float(GameData.ENEMIES["salteadora"]["health"]) * 2.0, "y aguanta más")

	# Los de más lejos no tienen cuerpo hasta que te acercas, y lo pierden al irte.
	for spot: Array in GameData.ENEMY_SPOTS:
		check(Terrain.normal(Terrain.road(spot[1], spot[2]).x, Terrain.road(spot[1], spot[2]).z).y > 0.85, "en el camino %d, a %d m, hay suelo llano" % [spot[1], spot[2]])
	game.level = GameData.MAX_LEVEL
	for kind: String in ["vigia", "acechadora", "caido", "arquero", "quemado"]:
		var enemy = found[kind]
		await go(GameData.PLAYER_SPAWN, 0.2)
		check(enemy.combat == null and not enemy.visible, "%s, de lejos, no gasta" % kind)
		player.global_position = Terrain.on_ground(enemy.home + Vector3(0, 0, 1.7))
		player.health = player.max_health()
		await wait(0.3)
		check(enemy.combat != null and enemy.visible, "%s aparece al acercarse" % kind)
		var hurt := [0]
		var note := func(amount: int): hurt[0] = amount
		player.hurt.connect(note)
		check(await until(func():
			player.health = player.max_health()
			return hurt[0] > 0, 9.0), "%s ataca y da" % kind)
		player.hurt.disconnect(note)
		var before: float = enemy.health
		enemy.wits = {"block": 0.0, "dodge": 0.0, "react": Vector2.ZERO, "hold": 0.4}
		enemy._uncover()
		check(enemy.take_hit(10, false, Vector3.FORWARD, enemy.center()) and enemy.health < before, "a %s se le puede dar" % kind)
		enemy.take_hit(99999, false, Vector3.FORWARD, enemy.center())
		check(enemy.is_down(), "y derribar")
		enemy._down = 0.1
		player.health = player.max_health()
	game.level = 1
	game.experience = 0
	await go(GameData.PLAYER_SPAWN, 3.0)
	var bodies := 0
	for enemy in world.enemies:
		bodies += int(enemy.combat != null)
	check(bodies <= 4, "solo tienen cuerpo los de cerca (%d de %d)" % [bodies, world.enemies.size()])
	for drop in get_nodes_in_group(LootDrop.GROUP):
		drop.queue_free()

	# Un golpe suyo atraviesa la mitad del bloqueo.
	var full: float = game.damage_taken(40)
	await go(GameData.DUMMY_POS + Vector3(0, 0, 4.0), 0.3)
	player.combat.guard(true)
	await wait(1.2)
	var facing: Vector3 = player.model().combat().get_skeleton().global_basis.z.normalized()
	player.health = player.max_health()
	player.take_hit(40, false, -facing, player.center(), 2.3)
	check(is_equal_approx(player.max_health() - player.health, roundf(full * 0.5)), "un golpe fuerte pasa a medias el bloqueo (%.0f de %.0f)" % [player.max_health() - player.health, full])
	player.combat.guard(false)
	player.health = player.max_health()
	check(not found["bruto"].visible or found["bruto"].is_down() or found["bruto"].mood != 0, "de lejos y en su sitio, ni se ve")
	for drop in get_nodes_in_group(LootDrop.GROUP):
		drop.queue_free()
	await go(GameData.PLAYER_SPAWN, 1.0)


func _check_gear_models(panel) -> void:
	var hero: HeroModel = world.player.model()
	var skeleton: Skeleton3D = hero.get("_skeleton")
	check(skeleton.has_node("Armadura") and skeleton.has_node("Arma"), "se empieza con la armadura y la espada a la vista")
	var skin: ShaderMaterial = hero.get("_skin_material")
	check(skin.get_shader_parameter("cover_tex") != null, "la piel de debajo de la armadura no se dibuja")
	panel.select_slot("armadura")
	var suit: int = game.equipment.equipped_uid("armadura")
	panel.select_item(suit)
	await wait(0.1)
	await click(panel.get("_detail_button"))
	await wait(0.1)
	check(not skeleton.has_node("Armadura"), "al quitársela, la armadura desaparece del cuerpo")
	check(skin.get_shader_parameter("cover_tex") == null, "sin armadura se ve la piel")
	check(game.equipment.bag("armadura").any(func(item): return item["uid"] == suit), "la armadura queda en la mochila")
	await click(panel.get("_detail_button"))
	await wait(0.1)
	check(skeleton.has_node("Armadura"), "la armadura se vuelve a poner desde la mochila")
	var sword: int = game.equipment.equipped_uid("arma")
	for id in ["arco_iniciado", "varita_iniciado"]:
		TestDresser.arm(game, "espada_iniciado")
		check(not game.equip_item(game.equipment.add(id)) and game.equipment.equipped_uid("arma") == sword, "un guerrero no se puede poner «%s»" % id)
		check(world.hud.get("_toast_label").text.contains("guerrero solo lleva espadas"), "y se le dice por qué (%s)" % world.hud.get("_toast_label").text)
		TestDresser.arm(game, id)
		await wait(0.1)
		var hold := skeleton.get_node("Arma") as BoneAttachment3D
		check(hold.bone_name == ("mixamorig_RightHand" if id == "varita_iniciado" else "mixamorig_Spine2"),
			"«%s» va en su sitio (%s)" % [id, hold.bone_name])
	TestDresser.arm(game, "espada_iniciado")
	var style: String = game.character.appearance["cuerpo"]
	var build: String = game.character.appearance["constitucion"]
	for body in ["masculino", "femenino"]:
		for size in ["normal", "grande"]:
			hero.set_body(body)
			hero.set_build(size)
			var worn := hero.get("_skeleton").get_node_or_null("Armadura") as MeshInstance3D
			check(worn != null and hero.get("_skeleton").has_node("Arma"), "el cuerpo %s %s lleva el equipo" % [body, size])
	hero.set_body(style)
	hero.set_build(build)


## Ficha del personaje: se abre con C, cierra el Espejo, para al jugador, enseña al personaje entero
## en su visor y permite ponerse y quitarse objetos.
func test_character_panel() -> void:
	var hud = world.hud
	var panel = hud.character_panel()
	await go(GameData.MIRROR_POS, 0.4)
	check(hud.is_style_open(), "se empieza dentro del Espejo")
	await tap(KEY_C)
	await wait(0.1)
	check(hud.is_character_open(), "C abre la pantalla del personaje")
	check(not hud.is_style_open(), "la pantalla del personaje cierra el Espejo")
	check(hud.is_blocking_input(), "con la pantalla abierta el jugador no se mueve")
	await wait(0.4)
	check(not hud.is_style_open(), "el Espejo sigue cerrado aunque se esté en su círculo")
	await go(GameData.PLAYER_SPAWN, 0.1)

	# El visor: el personaje entero, por encima del hueco del arma, y los dos marcos dentro de la pantalla.
	var stage = panel.stage()
	for layout in [[Vector2i(1280, 720), "apaisado"], [Vector2i(960, 1080), "a media pantalla"]]:
		root.size = layout[0]
		await wait(0.5)
		var framing: Vector2 = stage.framing()
		var weapon: Control = panel.get("_slot_buttons")["arma"]
		var top: float = (weapon.get_global_rect().position.y - stage.get_global_rect().position.y) / stage.size.y
		check(framing.y > 0.02 and framing.x < top, "el personaje se ve entero sobre el hueco del arma %s (cabeza %.2f, pies %.2f, hueco %.2f)" % [layout[1], framing.y, framing.x, top])
		check(framing.x - framing.y > 0.6, "y llena el visor %s" % layout[1])
		var view: Rect2 = root.get_visible_rect()
		for frame: Control in panel.find_children("*", "ForgedPanel", true, false):
			if frame.is_visible_in_tree():
				check(view.encloses(frame.get_global_rect()), "los marcos caben en la pantalla %s (%s)" % [layout[1], frame.get_global_rect()])
	root.size = Vector2i(1280, 720)
	await wait(0.2)

	# La ficha a la derecha, la mochila a la izquierda y el juego en medio; la vida sigue a la vista.
	var middle_x: float = root.get_visible_rect().get_center().x
	var bag: Rect2 = panel.get("_bag_grid").get_global_rect()
	check(stage.get_global_rect().position.x > middle_x + 200.0 and bag.end.x < middle_x - 200.0, "la ficha va a la derecha y la mochila a la izquierda")
	var life: Control = hud.get("_health_bar")
	check(life.is_visible_in_tree() and life.get_global_rect().end.y < bag.position.y and not hud.get("_menu_button").is_visible_in_tree(), "la vida se sigue viendo, encima de la mochila")

	# Arrastrar gira al personaje en el visor, y no la cámara del mundo.
	var yaw: float = world.camera_yaw
	var turned: float = stage.get("_turn")
	var middle := to_window(stage.get_global_rect().get_center())
	for step in 2:
		var drag := InputEventMouseMotion.new()
		drag.position = middle + Vector2(40 * step, 0)
		drag.global_position = drag.position
		drag.relative = Vector2(40, 0)
		drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
		Input.parse_input_event(drag)
		await wait(0.05)
	check(absf(angle_difference(stage.get("_turn"), turned)) > 0.3, "arrastrar gira al personaje (%.2f)" % angle_difference(stage.get("_turn"), turned))

	await _check_gear_models(panel)

	# Elegir el hueco de la cabeza enseña lo que se puede poner ahí, y ponérselo suma.
	var defense: float = game.stat_value("defensa")
	panel.select_slot("cabeza")
	var hats: Array = game.equipment.bag("cabeza")
	check(hats.size() == 1, "la mochila enseña el gorro para la cabeza")
	panel.select_item(hats[0]["uid"])
	await wait(0.1)
	await click(panel.get("_detail_button"))
	check(game.equipment.equipped_uid("cabeza") == hats[0]["uid"], "el botón «Ponerse» pone el gorro")
	check(game.stat_value("defensa") > defense, "ponerse el gorro sube la defensa")
	var head = panel.get("_slot_buttons")["cabeza"]
	check(head.item_id() == "gorro_hongo", "el hueco enseña el gorro puesto")
	check(stage.hero.get("_looks").get("cabeza", "") == "gorro_hongo", "y el personaje del visor lo lleva")
	await wait(0.1)
	await click(panel.get("_detail_button"))
	check(game.equipment.equipped_uid("cabeza") == 0, "el botón «Quitarse» deja la cabeza vacía")

	# Con el clic derecho se pone y se quita.
	panel.show_all()
	var cell = panel.get("_bag_grid").get_child(0)
	check(cell.item_id() == "gorro_hongo", "el gorro es lo primero de la mochila")
	var place: Vector2 = cell.global_position
	panel.select_item(cell.uid)
	await wait(0.1)
	check(panel.get("_detail").visible and cell.global_position == place, "al elegir un objeto salen sus botones y las casillas no se mueven")
	await right_click(cell)
	check(game.equipment.equipped_uid("cabeza") == hats[0]["uid"], "el clic derecho lo pone")
	await right_click(head)
	check(game.equipment.equipped_uid("cabeza") == 0 and head.item_id() == "", "y sobre el hueco lo quita")

	# Sacar el arma en el visor no toca la del mundo.
	await tap(KEY_X)
	await wait(1.5)
	check(stage.hero.combat().drawn and not world.player.model().combat().drawn, "el arma se saca solo en el visor")

	await tap(KEY_C)
	check(not hud.is_character_open(), "C cierra la ficha")
	check(is_equal_approx(world.camera_yaw, yaw), "girar al personaje no ha girado la cámara")
	await tap(KEY_C)
	check(hud.is_character_open() and not world.player.combat.is_guarding(), "C la abre, y ya no bloquea")
	check(not stage.is_armed(), "y se abre con el arma guardada")
	await tap(KEY_C)
	hud.call("_toggle_menu")
	await tap(KEY_C)
	check(not hud.is_character_open(), "con el menú abierto, C no la abre")
	hud.call("_toggle_menu")
	await wait(1.0)
	check(stage.process_mode == Node.PROCESS_MODE_DISABLED, "cerrada, el visor no gasta nada")
	check(not hud.is_character_open() and not hud.is_blocking_input(), "la pantalla se cierra")

	# La espada de la vida: se vacía con ella y se pone roja cuando queda poca. La energía, vacía.
	var sword = hud.get("_health_bar")
	hud.set_health(75.0, 100.0)
	check(is_equal_approx(sword.part, 0.75) and sword.color == hud.LIFE_FULL and hud.get("_health_label").text == "75 / 100", "la espada enseña la vida")
	hud.set_health(10.0, 100.0)
	check(is_equal_approx(sword.part, 0.1) and sword.color == hud.LIFE_LOW, "con poca vida se pone roja")
	hud.set_health(world.player.health, world.player.max_health())
	hud.set_energy(25.0, 100.0)
	check(is_equal_approx(hud.get("_energy_bar").part, 0.25) and hud.get("_energy_label").text == "25 / 100", "la hoja de debajo enseña la energía")
	hud.set_health(75.0, 100.0, 20.0)
	check("+20" in hud.get("_health_label").text, "y lo que para la égida se suma a la vida")
	hud.set_health(world.player.health, world.player.max_health())

	# El retrato: nadie lo enseña, pero si se pide se hace, se rehace al cambiar de equipo y vuelve a pararse.
	check(stage.portrait() != null and stage.process_mode != Node.PROCESS_MODE_DISABLED, "si se pide el retrato, se hace")
	await wait(1.0)
	game.equip_item(hats[0]["uid"])
	check(stage.process_mode != Node.PROCESS_MODE_DISABLED, "al ponerse algo, se rehace")
	await wait(1.0)
	check(stage.hero.get("_looks").get("cabeza", "") == "gorro_hongo" and stage.process_mode == Node.PROCESS_MODE_DISABLED, "sale con ello y se para")
	game.unequip_slot("cabeza")
	await wait(1.0)
	var back := Vector3(sin(world.camera_yaw), 0, cos(world.camera_yaw))
	check((world.camera.global_position - world.player.global_position).dot(back) > 2.0,
		"al cerrarla la cámara sigue detrás del personaje")


## Pulsa y suelta una tecla.
func tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await wait(0.05)


func right_click(on: Control) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.position = to_window(on.get_global_rect().get_center())
		event.global_position = event.position
		event.pressed = down
		Input.parse_input_event(event)
		await wait(0.05)


func _run() -> void:
	await wait(0.2)
	test_model()
	test_map()
	await test_zones()
	await test_life()
	await test_ambience()
	await test_keyboard()
	await test_mouse_does_not_move()
	await test_camera()
	await test_jump()
	var part: String = "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	if part != "combate":
		await test_look()
	if HeroModel.ADULT and part != "aspecto":
		await test_combat()
		await test_defense()
		await test_rival()
		await test_wits()
		await test_enemies()
		await test_level_up()
		await test_missions()
		await test_boss()

	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## El Espejo y la pantalla del personaje.
func test_look() -> void:
	# Espejo: se abre al entrar, cambia el aspecto al momento y se cierra al salir.
	await go(GameData.MIRROR_POS, 0.4)
	check(world.hud.is_style_open(), "el Espejo se abre al entrar en su círculo")
	var style_editor: AppearanceEditor = world.hud.get("_style_editor")
	check(style_editor.window_ids() == ["cuerpo", "piel", "pelo", "ojos", "cara"] + (["marcas"] if HeroModel.ADULT else []),
		"el Espejo está dividido en ventanas")
	await test_mirror_camera(style_editor)
	var hero = world.player.model()
	var hair_before: String = hero.get_hair()
	game.cycle_appearance("pelo", 1)
	check(hero.get_hair() != hair_before and hero.get_hair() == game.appearance["pelo"],
		"el Espejo cambia el peinado del personaje (%s)" % hero.get_hair())
	if HeroModel.ADULT:
		await test_adult_look(hero, style_editor)
		await test_gestures()
		await test_body_motion()
	else:
		await test_old_look(hero, style_editor)
	await go(GameData.PLAYER_SPAWN, 0.3)
	check(not world.hud.is_style_open(), "el Espejo se cierra al salir")

	await test_character_panel()


## Dónde queda un hueso después de los gestos. El esqueleto recupera la pose del clip al acabar, así
## que se mide con un enganche.
func final_bone(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	at.bone_name = "mixamorig_" + bone
	skeleton.add_child(at)
	check(at.bone_idx >= 0, "existe el hueso %s" % bone)
	return at


## Mirada, manos y alcance (HeroGestures) en los cuatro cuerpos.
func test_gestures() -> void:
	var hero := HeroModel.create() as AdultModel
	root.add_child(hero)
	hero.position = Vector3(50, 0, 50)
	var act := func(frames: int, speed := 0.0, reach_to: Variant = null) -> void:
		for i in frames:
			if reach_to != null:
				hero.reach_for(reach_to)
			hero.animate(1.0 / 60.0, speed)
			await process_frame
	for body in AdultModel.BODIES:
		for build in AdultModel.BODIES[body]:
			var who := "%s %s" % [body, build]
			hero.set_body(body)
			hero.set_build(build)
			var gestures: HeroGestures = hero.get("_gestures")
			gestures.restless = false
			var skeleton: Skeleton3D = hero.get("_skeleton")
			var head := final_bone(skeleton, "Head")
			var hand := final_bone(skeleton, "RightHandMiddle1")
			var foot := final_bone(skeleton, "RightFoot")
			var tip := final_bone(skeleton, "RightHandMiddle3")
			var wrist := final_bone(skeleton, "RightHand")
			# El modelo mira a -Z y su izquierda es -X.
			hero.look_at_point(null)
			await act.call(90)
			var ahead := head.global_basis.orthonormalized()
			var standing := foot.global_position
			var straight := tip.global_position.distance_to(wrist.global_position)
			# Quieto, la mano cuelga en línea con el antebrazo, que es algo más corto que el brazo.
			var elbow := final_bone(skeleton, "RightForeArm").global_position
			var forearm := wrist.global_position - elbow
			var bent := rad_to_deg(forearm.angle_to(hand.global_position - wrist.global_position))
			check(bent < 25.0, "%s deja la muñeca recta en reposo (%.0f°)" % [who, bent])
			var ratio := forearm.length() / elbow.distance_to(final_bone(skeleton, "RightArm").global_position)
			check(ratio > 0.82 and ratio < 0.96, "%s tiene el antebrazo proporcionado (%.2f)" % [who, ratio])
			# Los dedos, casi paralelos: ni abiertos en abanico ni cruzados.
			var joints := []
			for finger in ["Index", "Middle", "Ring", "Pinky"]:
				joints.append([final_bone(skeleton, "RightHand%s1" % finger), final_bone(skeleton, "RightHand%s2" % finger)])
			# Recién puestos aún no llevan la postura.
			await act.call(2)
			var apart := []
			for f in 3:
				var a: Vector3 = joints[f][1].global_position - joints[f][0].global_position
				var b: Vector3 = joints[f + 1][1].global_position - joints[f + 1][0].global_position
				apart.append(snappedf(rad_to_deg(a.angle_to(b)), 0.1))
			check(apart.max() < 12.0, "%s deja los dedos juntos en reposo (%s)" % [who, apart])
			hero.look_at_point(hero.position + Vector3(-3, 1.1, -3))
			await act.call(90)
			var turned := (head.global_basis.orthonormalized() * ahead.inverse()).get_euler().y
			check(turned > 0.35 and gestures.eyes.x > 0.05, "%s gira la cabeza y los ojos a su izquierda (%.2f, %.2f)" % [who, turned, gestures.eyes.x])
			check(turned + gestures.eyes.x < 0.95, "%s no se pasa del punto" % who)
			hero.look_at_point(hero.position + Vector3(0.2, 1.1, 3))
			await act.call(90)
			turned = (head.global_basis.orthonormalized() * ahead.inverse()).get_euler().y
			check(absf(turned) < 0.12, "%s no mira lo que tiene detrás (%.2f)" % [who, turned])
			# Un hongo a su derecha, a la altura a la que se cosechan.
			var mushroom := hero.position + Vector3(0.3, 0.36, -0.4)
			hero.look_at_point(mushroom)
			await act.call(60, 0.0, mushroom)
			var off := hand.global_position.distance_to(mushroom)
			check(off < 0.09, "%s llega al hongo con la mano (a %.3f m)" % [who, off])
			check(foot.global_position.distance_to(standing) < 0.04, "%s no mueve los pies al agacharse" % who)
			check(hero.head_shift().y < -0.1, "%s baja la pila de esporas con la cabeza" % who)
			check(gestures.reach_weight("Left") == 0.0, "%s usa la mano de ese lado" % who)
			await act.call(60)
			check(gestures.reach_weight("Right") == 0.0, "%s vuelve a ponerse de pie" % who)
			await act.call(40, 1.0)
			check(tip.global_position.distance_to(wrist.global_position) < straight * 0.8, "%s corre con el puño cerrado" % who)
	check(not hero.reach_for(hero.position + Vector3(0, 0.4, 3)), "no coge lo que tiene detrás")
	check(not hero.reach_for(hero.position + Vector3(0, 0.4, -6)), "ni lo que está lejos")
	hero.queue_free()


## Cara (HeroFace), giro repartido (HeroGestures) y lo que cuelga (HeroSprings) en los cuatro cuerpos.
func test_body_motion() -> void:
	var hero := HeroModel.create() as AdultModel
	root.add_child(hero)
	hero.position = Vector3(60, 0, 60)
	var act := func(frames: int, speed := 0.0) -> void:
		for i in frames:
			hero.position.z -= speed * 5.0 / 60.0
			hero.animate(1.0 / 60.0, speed)
			await process_frame
	for body in AdultModel.BODIES:
		for build in AdultModel.BODIES[body]:
			var who := "%s %s" % [body, build]
			hero.set_body(body)
			hero.set_build(build)
			hero.expression.restless = false
			await act.call(30)
			var face: MeshInstance3D = hero.call("_part", "Cuerpo")
			var teeth: MeshInstance3D = hero.call("_part", "Boca")
			var missing := []
			for gesture in HeroFace.GESTURES:
				if face.find_blend_shape_by_name("gesto_" + gesture) == -1:
					missing.append(gesture)
			check(missing.is_empty(), "%s tiene todos los gestos de la cara (faltan %s)" % [who, missing])
			var open := face.find_blend_shape_by_name("gesto_abrir")
			hero.show_mood("risa", 0.8)
			await act.call(30)
			check(face.get_blend_shape_value(open) > 0.1, "%s abre la boca al reír" % who)
			check(is_equal_approx(teeth.get_blend_shape_value(teeth.find_blend_shape_by_name("gesto_abrir")), face.get_blend_shape_value(open)),
				"%s mueve los dientes con la boca" % who)
			await act.call(90)
			check(face.get_blend_shape_value(open) < 0.02, "%s vuelve a la cara tranquila" % who)
			var skeleton: Skeleton3D = hero.get("_skeleton")
			# El cuerpo base (en traje de baño) no lleva faldón, y tiene más huesos.
			if skeleton.find_bone("mixamorig_Falda2_1") == -1:
				var extra := ["LeftToe11", "RightToe52", "LeftHandPalm4", "RightLegTwist", "NeckTwist"].filter(
					func(b): return skeleton.find_bone("mixamorig_" + b) == -1)
				check(extra.is_empty(), "%s tiene los huesos del pie, la palma y el cuello (faltan %s)" % [who, extra])
				# Corriendo cierra los puños (AdultModel.animate).
				await act.call(40, 1.0)
				var ring := final_bone(skeleton, "LeftHandPalm4")
				var hand := final_bone(skeleton, "LeftHand")
				await act.call(20, 1.0)
				check(ring.global_basis.get_rotation_quaternion().angle_to(hand.global_basis.get_rotation_quaternion()) > 0.15,
					"%s ahueca la palma al correr con los puños cerrados" % who)
				await act.call(60)
				continue
			var hem := final_bone(skeleton, "Falda2_1")
			var hips := final_bone(skeleton, "Hips")
			# Cuánto se levanta la tira de delante respecto a la cadera (el tronco se inclina al correr).
			var low := func() -> float:
				return hem.global_basis.get_rotation_quaternion().angle_to(hips.global_basis.get_rotation_quaternion())
			await act.call(30)
			var still: float = low.call()
			var most := still
			for i in 40:
				await act.call(1, 1.0)
				most = maxf(most, low.call())
			check(most > still + 0.6, "%s levanta el faldón al correr (%.2f)" % [who, most - still])
			await act.call(90)
			check(absf(low.call() - still) < 0.08, "%s deja caer el faldón al parar (%.2f y %.2f)" % [who, still, low.call()])
	var skeleton: Skeleton3D = hero.get("_skeleton")
	var twists := ["LeftArmTwist", "RightForeArmTwist", "LeftUpLegTwist"].filter(func(b): return skeleton.find_bone("mixamorig_" + b) == -1)
	check(twists.is_empty(), "están los huesos de giro")
	# El pelo recogido cuelga de sus huesos y se queda atrás al arrancar.
	hero.set_build("normal")
	var tails := {"amazona": 1, "paje": 0, "vikingo": 1}
	for hair in tails:
		hero.set_body("masculino" if hair == "vikingo" else "femenino")
		skeleton = hero.get("_skeleton")
		var chains: int = tails[hair]
		check(hero.set_hair(hair), "se pone %s" % hair)
		var springs: HeroSprings = hero.get("_springs")
		check(springs.setting_count == (HeroSprings.SKIRT_CHAINS if skeleton.find_bone("mixamorig_Falda0_1") != -1 else 0) + chains, "%s lleva %d cadenas" % [hair, chains])
		if chains == 0:
			continue
		var tip := final_bone(skeleton, "PeloA4")
		var head := final_bone(skeleton, "Head")
		await act.call(120)
		var calm := (tip.global_position - head.global_position).z
		await act.call(20, 1.0)
		var behind := (tip.global_position - head.global_position).z - calm
		check(behind > 0.01, "%s se queda atrás al correr (%.3f m)" % [hair, behind])
		check(tip.global_position.distance_to(head.global_position) < 0.6, "%s no se dispara" % hair)
		if chains == 1:
			# Ni atraviesa el cuello: sigue detrás durante toda la carrera.
			var middle := final_bone(skeleton, "PeloA3")
			var neck := final_bone(skeleton, "Neck")
			var closest := INF
			for i in 60:
				await act.call(1, 1.0)
				closest = minf(closest, minf(middle.global_position.z, tip.global_position.z) - neck.global_position.z)
			check(closest > 0.03, "%s no atraviesa el cuello al correr (%.3f m)" % [hair, closest])
			middle.free()
			neck.free()
		tip.free()
		head.free()
	hero.queue_free()


## Aspecto del protagonista adulto (AdultModel), cambiado desde el Espejo.
func test_adult_look(hero: AdultModel, style_editor: AppearanceEditor) -> void:
	game.character.set_trait("cuerpo", "masculino")
	hero.apply_profile(game.character)
	# Cada complexión tiene sus peinados; el calvo no lleva malla.
	var hair_ok := true
	for body in HeroModel.HAIRS_BY_BODY:
		hero.set_body(body)
		for hair_name in HeroModel.HAIRS_BY_BODY[body]:
			hair_ok = hero.set_hair(hair_name) and hair_ok
			hair_ok = hair_ok and hero.get_hair() == hair_name and (hero.get("_hair") != null) == (hair_name != "calvo")
	check(hair_ok, "se pueden poner todos los peinados (%d)" % HeroModel.hair_names().size())
	# Ligeros y con el esqueleto; los que caen sobre los hombros, uno por constitución.
	var cards_ok := true
	for body in HeroModel.HAIRS_BY_BODY:
		hero.set_body(body)
		for hair_name in HeroModel.HAIRS_BY_BODY[body]:
			if hair_name == "calvo":
				continue
			var meshes := []
			for build in BodyShape.BUILDS:
				hero.set_build(build)
				hero.set_hair(hair_name)
				var strands := (hero.get("_hair") as Node3D).get_child(0) as MeshInstance3D
				meshes.append(strands.mesh)
				cards_ok = cards_ok and strands.skin != null and strands.get_node_or_null(strands.skeleton) is Skeleton3D \
					and strands.mesh.surface_get_array_index_len(0) / 3 < 17000
			cards_ok = cards_ok and (meshes[0] != meshes[1]) == (hair_name in ["cascada", "lisa", "amazona", "trenza_lateral", "bohemio", "guerrero", "vikingo"])
	check(cards_ok, "los peinados son ligeros y siguen al cuerpo")
	hero.set_build(BodyShape.BUILDS[0])
	for i in 30:
		hero.position.x += 0.08
		hero.animate(1.0 / 60.0, 1.0)
	var swing: Vector3 = hero.get("_sway")
	check(swing.length() > 0.0005 and swing.length() <= AdultModel.SWAY_MAX + 0.0001, "las puntas se mueven un poco al correr")
	hero.position.x -= 30 * 0.08
	hero.apply_profile(game.character)
	check(hero.get_body() == "masculino" and hero.get_hair() == game.appearance["pelo"], "el perfil devuelve su aspecto")
	# Barba: se mueve con la piel (los mismos huesos) y sigue a la boca.
	game.appearance["barba"] = "ninguna"
	game.cycle_appearance("barba", 5)
	var beard: MeshInstance3D = hero.get("_beard_mesh")
	check(hero.get_face()["barba"] == "completa" and beard != null and beard.skin != null and beard.mesh != null,
		"el Espejo pone una barba que sigue a la piel")
	hero.set_face({"boca": "sonrisa"})
	var smile := beard.find_blend_shape_by_name("boca_sonrisa")
	check(smile != -1 and beard.get_blend_shape_value(smile) == 1.0, "la barba sigue a la boca")
	hero.set_face({"boca": game.appearance["boca"]})
	var all_beards := true
	var solid_beards := true
	for build in BodyShape.BUILDS:
		hero.set_build(build)
		for beard_name in HeroModel.BEARD_STYLES:
			all_beards = hero.set_face({"barba": beard_name}) and all_beards
			var worn: MeshInstance3D = hero.get("_beard_mesh")
			if beard_name in ["ninguna", "sombra"]:
				solid_beards = solid_beards and worn == null
				continue
			var tint = (worn.material_override as ShaderMaterial).get_shader_parameter("hair_color")
			solid_beards = solid_beards and (worn.mesh as ArrayMesh).surface_get_name(0) == AdultModel.SOLID and tint != null \
				and worn.find_blend_shape_by_name("gesto_abrir") != -1 and worn.mesh.surface_get_array_index_len(0) / 3 < 13000 \
				and worn.mesh.resource_path.contains("_grande_") == (build == "grande" and beard_name in ["larga", "mago"])
	check(all_beards, "se pueden poner todas las barbas")
	check(solid_beards, "las barbas son macizas, del color del pelo y siguen a la boca; las largas, una por constitución")
	hero.set_build(BodyShape.BUILDS[0])
	game.appearance["barba"] = "mago"
	game.cycle_appearance("barba", 1)
	check(hero.get_face()["barba"] == "ninguna" and hero.get("_beard_mesh") == null, "sin barba no queda ninguna")
	# Ojos, nariz, boca y orejas: una forma de la malla por estilo (menos la cara tal cual).
	for spec in [["ojos", HeroModel.EYE_STYLES, "normales"], ["nariz", HeroModel.NOSE_STYLES, "recta"],
			["boca", HeroModel.MOUTH_STYLES, "neutra"], ["orejas", HeroModel.EAR_STYLES, "humanas"]]:
		var shapes_ok := true
		for style in spec[1]:
			shapes_ok = hero.set_face({spec[0]: style}) and shapes_ok
			for other in spec[1]:
				var wanted := 1.0 if other == style and other != spec[2] else 0.0
				shapes_ok = shapes_ok and hero.face_shape_weight(spec[0], other) == wanted
		check(shapes_ok, "se pueden poner todos los estilos de %s, de uno en uno" % spec[0])
		game.cycle_appearance(spec[0], 1)
		check(hero.get_face()[spec[0]] == game.appearance[spec[0]], "el Espejo cambia %s" % spec[0])
		game.cycle_appearance(spec[0], -1)
	# El material se vuelve a pedir cada vez: cambia al cambiar de cuerpo.
	var skin := func(param: String) -> Variant: return (hero.get("_skin_material") as ShaderMaterial).get_shader_parameter(param)
	var brows_ok := true
	for style in HeroModel.BROW_STYLES:
		brows_ok = hero.set_face({"cejas": style}) and brows_ok
		brows_ok = brows_ok and (skin.call("brow_thick") > 0.0) == (style != "ninguna")
	check(brows_ok, "se pueden poner todas las cejas")
	hero.set_face({"cejas": game.appearance["cejas"]})
	game.appearance["pecas"] = "ninguna"
	game.cycle_appearance("pecas", 1)
	check(skin.call("freckles") == HeroModel.FRECKLES["pocas"], "el Espejo pone pecas")
	game.cycle_appearance("pecas", -1)
	check(skin.call("freckles") == 0.0, "y las quita")
	# Marca del micelio y cicatriz.
	game.appearance["marca"] = "leve"
	game.cycle_appearance("marca", 1)
	check(skin.call("mark_amount") == 1.0, "el Espejo extiende la marca del micelio")
	game.cycle_appearance("color_marca", 1)
	check((skin.call("mark_color") as Color).is_equal_approx(game.appearance_color("color_marca")), "y le cambia el color")
	game.cycle_appearance("color_marca", -1)
	game.cycle_appearance("marca", 1)
	check(skin.call("mark_amount") == 0.0, "y la quita")
	game.cycle_appearance("cicatriz", 1)
	check(skin.call("scar") == 1.0, "el Espejo pone la cicatriz")
	game.cycle_appearance("cicatriz", -1)
	var before: Color = skin.call("skin_color")
	game.cycle_appearance("color_piel", 4)
	check(hero.get_skin_color().is_equal_approx(game.appearance_color("color_piel"))
		and (skin.call("skin_color") as Color).r < before.r,
		"el Espejo cambia el color de la piel (%s)" % game.appearance_label("color_piel"))
	# Cuerpos: cada uno es una escena, y conserva lo que llevaba puesto.
	game.appearance["orejas"] = "humanas"
	game.cycle_appearance("orejas", 2)
	game.cycle_appearance("cuerpo", 1)
	check(hero.get_body() == "femenino" and hero.get_hair() == game.appearance["pelo"] and hero.get("_hair") != null,
		"el Espejo pone el cuerpo femenino con un peinado suyo")
	check(hero.ear_shape_weight("elfo") == 1.0 and hero.get_skin_color().is_equal_approx(game.appearance_color("color_piel")),
		"y conserva las orejas y el color de piel")
	game.cycle_appearance("orejas", -2)
	game.cycle_appearance("color_piel", -4)
	var beard_row: Control = style_editor.get("_rows")["barba"]["row"]
	check(not beard_row.visible and hero.get("_beard_mesh") == null, "con el cuerpo femenino no hay barba ni su fila")
	await wait(0.5)
	check((hero.get("_body") as Node3D).get_child_count() == 1, "al cambiar de cuerpo no queda el anterior")
	# El hueso del pie está en el tobillo; el de los dedos, casi en la suela.
	var feet := feet_height(hero.get("_skeleton"))
	check(feet > -0.02 and feet < 0.08, "el cuerpo femenino pisa el suelo (%.3f m)" % feet)
	game.appearance["constitucion"] = "normal"
	game.cycle_appearance("cuerpo", 1)
	await wait(0.5)
	var face_height: float = hero.face_center().y - hero.global_position.y
	game.cycle_appearance("constitucion", 1)
	await wait(0.5)
	var taller: float = (hero.face_center().y - hero.global_position.y) / face_height
	check(hero.get_build() == "grande" and hero.get_body() == "masculino", "el Espejo pone la constitución grande")
	check(taller > 1.05 and taller < 1.13, "el cuerpo grande es más alto (la cara, ×%.3f)" % taller)
	game.cycle_appearance("constitucion", 1)
	check(hero.get_build() == "normal", "el Espejo vuelve a la constitución normal")
	await wait(0.5)
	var pose: HeroPose = hero.get("_pose")
	check(pose != null and pose.get_parent() == hero.get("_skeleton") and pose.idle > 0.9,
		"quieto en el Espejo respira y relaja los brazos (%s)" % (pose.idle if pose else -1.0))
	# Siempre vestidos: el traje de baño y el bóxer van pintados en la piel (el alfa de su textura es la tela).
	for body in ["hombre", "hombre_grande", "mujer", "mujer_grande"]:
		var scene := (load("res://assets/models/adulto/%s.scn" % body) as PackedScene).instantiate()
		var suit := (scene.find_child("Cuerpo") as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
		var cloth := (suit.get_shader_parameter("color_tex") as Texture2D).get_image()
		cloth.decompress()
		cloth.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		var covered := 0
		for i in 256 * 256:
			if cloth.get_pixel(i % 256, i / 256).a > 0.5:
				covered += 1
		check(suit.get_shader_parameter("painted") == 1.0 and covered > 1500, "%s lleva su traje de baño (%d)" % [body, covered])
		scene.free()
	var saved: Dictionary = game.to_save_dict()
	check(saved["character"]["appearance"]["marca"] == game.appearance["marca"], "el aspecto se guarda en la partida")


## Aspecto del modelo anterior (HeroModel.CURRENT = "mixamo"), cambiado desde el Espejo.
func test_old_look(hero: HeroModel, style_editor: AppearanceEditor) -> void:
	# Todos los peinados se pueden poner; el calvo no lleva malla de pelo.
	var hair_ok := true
	for hair_name in HeroModel.hair_names():
		hero.set_hair(hair_name)
		var hair_node: Node3D = hero.get("_hair")
		var has_mesh := hair_node != null and not hair_node.find_children("*", "MeshInstance3D", true, false).is_empty()
		if hero.get_hair() != hair_name or has_mesh != (hair_name != "calvo"):
			hair_ok = false
	check(hair_ok, "se pueden poner todos los peinados (%d)" % HeroModel.hair_names().size())
	hero.set_hair("coleta")
	var band := (hero.get("_hair") as Node3D).find_child("Goma*", true, false) as MeshInstance3D
	check(band != null and band.material_override == null, "la goma de la coleta conserva su color")
	hero.set_hair("largo")
	var long_hair := (hero.get("_hair") as Node3D).find_child("Pelo*", true, false) as MeshInstance3D
	check(long_hair != null and long_hair.get_aabb().position.y < 0.3, "el pelo largo cae por la espalda")
	hero.set_hair(game.appearance["pelo"])
	# Barba: se pone desde el Espejo, se mueve con la piel (misma Skin que el cuerpo) y se quita.
	# Solo con la complexión masculina.
	game.character.set_trait("cuerpo", "masculino")
	game.appearance["barba"] = "ninguna"
	game.cycle_appearance("barba", 5)
	var beard: Node3D = hero.get("_beard")
	var beard_parts := beard.find_children("*", "MeshInstance3D", true, false) if beard else []
	check(hero.get_face()["barba"] == "completa" and beard_parts.size() == 2
		and beard_parts.all(func(mi): return mi.skin != null and mi.mesh != null),
		"el Espejo pone una barba que sigue a la piel")
	var all_beards := true
	for beard_name in HeroModel.BEARD_STYLES:
		all_beards = hero.set_face({"barba": beard_name}) and all_beards
	check(all_beards, "se pueden poner todas las barbas")
	game.cycle_appearance("barba", 1)
	check(hero.get_face()["barba"] == "larga", "el Espejo cambia la barba")
	game.appearance["barba"] = "mago"
	game.cycle_appearance("barba", 1)
	check(hero.get_face()["barba"] == "ninguna" and hero.get("_beard") == null, "sin barba no queda ninguna")
	game.cycle_appearance("boca", 1)
	check(hero.get_face()["boca"] == game.appearance["boca"], "el Espejo cambia la boca")
	game.cycle_appearance("cejas", 1)
	check(hero.get_face()["cejas"] == game.appearance["cejas"], "el Espejo cambia las cejas")
	var brows: MeshInstance3D = hero.get("_brow_node")
	check(brows != null and brows.visible and brows.mesh != null and brows.mesh.get_aabb().size.x > 0.1,
		"las cejas 3D están puestas sobre la cara")
	var saved: Dictionary = game.to_save_dict()
	check(saved["character"]["appearance"]["pelo"] == game.appearance["pelo"], "el aspecto se guarda en la partida")
	game.cycle_appearance("pelo", -1)
	game.cycle_appearance("boca", -1)
	game.cycle_appearance("nariz", 1)
	check(hero.get_face()["nariz"] == game.appearance["nariz"], "el Espejo cambia la nariz")
	# Las narices salen de la piel de la cara, sin agujeros: ningún punto se queda en el centro
	# de la cabeza.
	var nose: MeshInstance3D = hero.get("_nose_node")
	var noses_ok := true
	for nose_name in HeroModel.NOSE_STYLES:
		noses_ok = hero.set_face({"nariz": nose_name}) and noses_ok
		noses_ok = noses_ok and nose.visible == (nose_name != "ninguna")
		if nose.visible:
			var nose_box := nose.mesh.get_aabb()
			noses_ok = noses_ok and nose_box.position.z > 0.12 and nose_box.size.z < 0.09
	check(noses_ok, "se pueden poner todas las narices")
	hero.set_face({"nariz": game.appearance["nariz"]})
	# Pecas: en la piel del cuerpo y en la de la nariz a la vez.
	game.appearance["pecas"] = "ninguna"
	game.cycle_appearance("pecas", 1)
	var freckled := [hero.get("_skin_material"), hero.get("_nose_material")]
	check(freckled.all(func(m): return m.get_shader_parameter("freckles") == HeroModel.FRECKLES["pocas"]),
		"el Espejo pone pecas")
	game.cycle_appearance("pecas", -1)
	check(freckled.all(func(m): return m.get_shader_parameter("freckles") == 0.0), "y las quita")
	game.appearance["orejas"] = "humanas"
	game.cycle_appearance("orejas", 2)
	check(hero.get_face()["orejas"] == "elfo" and hero.ear_shape_weight("elfo") == 1.0
		and hero.ear_shape_weight("puntiagudas") == 0.0, "el Espejo pone orejas de elfo")
	game.cycle_appearance("orejas", -1)
	check(hero.ear_shape_weight("puntiagudas") == 1.0 and hero.ear_shape_weight("elfo") == 0.0,
		"las puntiagudas quitan las de elfo")
	game.cycle_appearance("orejas", -1)
	check(hero.ear_shape_weight("puntiagudas") == 0.0 and hero.ear_shape_weight("elfo") == 0.0,
		"las orejas humanas quitan las demás")
	# Complexión: el cuerpo femenino es una forma de la misma malla, que se suma a las orejas.
	var face_mat: ShaderMaterial = hero.get("_face_material")
	game.appearance["cuerpo"] = "masculino"
	game.cycle_appearance("cuerpo", 1)
	check(hero.get_body() == "femenino" and hero.body_shape_weight("femenino") == 1.0
		and face_mat.get_shader_parameter("feminine") == 1.0, "el Espejo pone el cuerpo femenino")
	game.cycle_appearance("orejas", 2)
	check(hero.body_shape_weight("femenino") == 1.0 and hero.ear_shape_weight("elfo") == 1.0,
		"el cuerpo femenino y las orejas de elfo van juntos")
	game.cycle_appearance("orejas", -2)
	var body_mesh: MeshInstance3D = hero._skinned_mesh()
	check(body_mesh.skin != null and body_mesh.mesh.get_blend_shape_count()
		== Ears.STYLES.size() + BodyShape.shaped_bodies().size(), "el cuerpo femenino usa la misma piel y malla")
	# Constitución grande, independiente: con el cuerpo femenino es su propia forma.
	var skin_mat: ShaderMaterial = hero.get("_skin_material")
	var pose_mod: HeroPose = hero.get("_pose")
	var beard_row: Control = style_editor.get("_rows")["barba"]["row"]
	check(not beard_row.visible and hero.get("_beard") == null, "con el cuerpo femenino no hay barba ni su fila")
	game.appearance["constitucion"] = "normal"
	game.cycle_appearance("constitucion", 1)
	check(hero.get_build() == "grande" and hero.get_body() == "femenino"
		and hero.body_shape_weight("femenino", "grande") == 1.0 and hero.body_shape_weight("femenino") == 0.0,
		"el Espejo pone la constitución grande sobre el cuerpo femenino")
	check(skin_mat.get_shader_parameter("muscle") > 0.0 and skin_mat.get_shader_parameter("muscle_chest") == 0.0,
		"el cuerpo femenino grande marca los músculos sin pectorales")
	check(pose_mod.strong == 1.0, "con el cuerpo grande los brazos se separan más")
	game.cycle_appearance("cuerpo", 1)
	check(hero.get_body() == "masculino" and hero.get_build() == "grande"
		and hero.body_shape_weight("masculino", "grande") == 1.0 and hero.body_shape_weight("femenino", "grande") == 0.0
		and skin_mat.get_shader_parameter("muscle_chest") == 1.0, "cambiar la complexión deja la constitución")
	var rest: PackedFloat32Array = body_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
	check(rest.size() == (body_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4,
		"la piel tiene la posición en T-pose para el relieve de los músculos")
	# Es más alto de verdad: se mide la cara, que cuelga de la cabeza ya con la pose.
	await wait(0.5)
	var strong_face: float = hero.face_center().y - hero.global_position.y
	var strong_stack: float = world.player.carry_stack.position.y
	game.cycle_appearance("constitucion", 1)
	check(hero.get_build() == "normal" and hero.body_shape_weight("masculino", "grande") == 0.0
		and skin_mat.get_shader_parameter("muscle") == 0.0 and pose_mod.strong == 0.0,
		"el Espejo vuelve a la constitución normal")
	await wait(0.5)
	var taller: float = strong_face / (hero.face_center().y - hero.global_position.y)
	check(taller > 1.05 and taller < 1.13, "el cuerpo grande es más alto (la cara, ×%.3f)" % taller)
	check(strong_stack > world.player.carry_stack.position.y, "y la pila de esporas va más arriba")
	game.cycle_appearance("cuerpo", 1)
	game.cycle_appearance("cuerpo", 1)
	check(hero.get_body() == "masculino" and hero.body_shape_weight("femenino") == 0.0
		and face_mat.get_shader_parameter("feminine") == 0.0, "el Espejo vuelve al cuerpo masculino")
	var pose: HeroPose = hero.get("_pose")
	check(pose != null and pose.get_parent() == hero.get("_skeleton") and pose.idle > 0.9,
		"quieto en el Espejo respira y relaja los brazos (%s)" % (pose.idle if pose else -1.0))
	game.cycle_appearance("color_piel", 4)
	var skin: ShaderMaterial = hero.get("_skin_material")
	check(hero.get_skin_color().is_equal_approx(game.appearance_color("color_piel")) and skin != null
		and (skin.get_shader_parameter("skin_tint") as Color).r < 0.9,
		"el Espejo cambia el color de la piel (%s)" % game.appearance_label("color_piel"))
	var body: MeshInstance3D = hero.call("_skinned_mesh")
	var zones: PackedColorArray = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var flushed := 0
	var creased := 0
	for c in zones:
		flushed += int(c.r > 0.5)
		creased += int(c.a < 0.8)
	check(skin.shader.resource_path.ends_with("piel.gdshader") and flushed > 200,
		"la piel lleva su shader y zonas más rosadas (%d vértices)" % flushed)
	check(creased > 500, "la piel lleva la sombra de los pliegues (%d vértices)" % creased)
	game.cycle_appearance("color_piel", -4)
	game.cycle_appearance("nariz", -1)
	game.cycle_appearance("cejas", -1)
