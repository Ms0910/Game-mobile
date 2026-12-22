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


## Punto de la ventana (en fracciones de su tamaño). Los toques van en píxeles de la
## ventana, que Godot escala a la pantalla base del proyecto.
func screen(fx: float, fy: float) -> Vector2:
	return Vector2(root.size) * Vector2(fx, fy)


func test_joystick() -> void:
	# La mitad izquierda de la pantalla es el joystick.
	var start: Vector3 = world.player.global_position
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = screen(0.25, 0.8)
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = screen(0.25, 0.7)
	Input.parse_input_event(drag)
	await wait(0.5)
	var moved: Vector3 = world.player.global_position - start
	# Arrastrar hacia arriba en pantalla mueve al jugador «hacia delante» según la cámara.
	var forward := Vector3(-sin(world.camera_yaw), 0, -cos(world.camera_yaw))
	check(moved.dot(forward) > 1.0, "el joystick mueve al jugador hacia delante (%s)" % moved)
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = false
	touch.position = drag.position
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
	var forward := Vector3(-sin(world.camera_yaw), 0, -cos(world.camera_yaw))
	check(moved.dot(forward) > 1.0, "el teclado mueve al jugador hacia delante (%s)" % moved)
	await wait(0.2)


func test_mouse_does_not_move() -> void:
	# En PC el clic izquierdo no es el joystick táctil: arrastrar no mueve al jugador.
	if not OS.has_feature("pc"):
		return
	check(not Input.is_emulating_touch_from_mouse(), "en PC no se emulan toques con el ratón")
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
	check(world.hud.joystick.output == Vector2.ZERO, "el clic izquierdo no activa el joystick")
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

	# Arrastrar en la mitad derecha de la pantalla gira la cámara, no mueve al jugador.
	var yaw_before: float = world.camera_yaw
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = screen(0.75, 0.5)
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.relative = screen(0.08, 0.0)
	drag.position = touch.position + drag.relative
	Input.parse_input_event(drag)
	await wait(0.3)
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = false
	touch.position = drag.position
	Input.parse_input_event(touch)
	await wait(0.1)
	check(absf(angle_difference(yaw_before, world.camera_yaw)) > 0.3, "arrastrar a la derecha gira la cámara (%s → %s)" % [yaw_before, world.camera_yaw])
	check(world.player.global_position.distance_to(player_pos) < 0.1, "girar la cámara no mueve al jugador")
	check(world.hud.joystick.output == Vector2.ZERO, "el joystick no se activa en la mitad derecha")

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
	if anim:
		check(anim.current_animation == "jump", "se reproduce la animación de salto (%s)" % anim.current_animation)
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
	check(triangles > 5000 and triangles < 60000, "el modelo cabe en el presupuesto de móvil (%d triángulos)" % triangles)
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


## Clic (o toque emulado) en el centro de un control.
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
## la cámara se acerca a la cara. En PC (panel a la derecha) y en el móvil (abajo).
func test_mirror_camera(editor: AppearanceEditor) -> void:
	var size_before := root.size
	var cam: Camera3D = world.camera
	# Sin nombrar la clase Player: este script se compila antes de que exista Game.
	var body_scale: float = world.player.get_script().get_script_constant_map()["WORLD_SCALE"]
	for layout in [[Vector2i(1280, 720), "en PC"], [Vector2i(720, 1280), "en el móvil"]]:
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


## Pantalla del personaje: se abre con el botón «Equipo», cierra la tienda y el Espejo,
## para al jugador, encuadra al personaje entre los huecos (en PC y en el móvil) y
## permite ponerse y quitarse objetos.
func test_character_panel() -> void:
	var hud = world.hud
	var panel = hud.character_panel()
	await go(GameData.MIRROR_POS, 0.4)
	check(hud.is_style_open(), "se empieza dentro del Espejo")
	await click(hud.get("_character_button"))
	await wait(0.1)
	check(hud.is_character_open(), "el botón «Equipo» abre la pantalla del personaje")
	check(not hud.is_style_open(), "la pantalla del personaje cierra el Espejo")
	check(hud.is_blocking_input(), "con la pantalla abierta el jugador no se mueve")
	await wait(0.4)
	check(not hud.is_style_open(), "el Espejo sigue cerrado aunque se esté en su círculo")
	await go(GameData.PLAYER_SPAWN, 0.1)

	for layout in [[Vector2i(1280, 720), "en PC"], [Vector2i(720, 1280), "en el móvil"]]:
		root.size = layout[0]
		await wait(1.6)
		var cam: Camera3D = world.camera
		var free: Rect2 = hud.character_free_rect()
		var body_height: float = HeroModel.MAX_HEIGHT * world.player.get_script().get_script_constant_map()["WORLD_SCALE"]
		var feet: Vector3 = world.player.global_position + Vector3(0, 0.05, 0)
		var head: Vector3 = feet + Vector3(0, body_height * 0.95, 0)
		var inside := not cam.is_position_behind(feet) and free.grow(4.0).has_point(cam.unproject_position(feet)) \
			and free.grow(4.0).has_point(cam.unproject_position(head))
		check(inside, "el personaje se ve entero entre los huecos %s (pies %s, cabeza %s, hueco %s)" % [
			layout[1], cam.unproject_position(feet), cam.unproject_position(head), free])
		var span := cam.unproject_position(feet).y - cam.unproject_position(head).y
		check(span > free.size.y * 0.6, "el personaje llena el hueco %s (%d de %d px)" % [layout[1], span, free.size.y])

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
	var slot_label: Label = panel.get("_slot_buttons")["cabeza"].find_child("Item", true, false)
	check(slot_label.text == GameData.GEAR["gorro_hongo"]["name"], "el hueco enseña el gorro puesto")
	await wait(0.1)
	await click(panel.get("_detail_button"))
	check(game.equipment.equipped_uid("cabeza") == 0, "el botón «Quitarse» deja la cabeza vacía")

	root.size = Vector2i(1280, 720)
	hud.close_character()
	await wait(1.0)
	check(not hud.is_character_open() and not hud.is_blocking_input(), "la pantalla se cierra")
	var back := Vector3(sin(world.camera_yaw), 0, cos(world.camera_yaw))
	check((world.camera.global_position - world.player.global_position).dot(back) > 2.0,
		"al cerrarla la cámara vuelve detrás del personaje")


func _run() -> void:
	await wait(0.2)
	test_model()
	await test_joystick()
	await test_keyboard()
	await test_mouse_does_not_move()
	await test_camera()
	await test_jump()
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

	# Espejo: se abre al entrar, cambia el aspecto al momento y se cierra al salir.
	await go(GameData.MIRROR_POS, 0.4)
	check(world.hud.is_style_open(), "el Espejo se abre al entrar en su círculo")
	var style_editor: AppearanceEditor = world.hud.get("_style_editor")
	check(style_editor.window_ids() == ["cuerpo", "pelo", "ojos", "cara"], "el Espejo está dividido en ventanas")
	await test_mirror_camera(style_editor)
	var hero = world.player.model()
	var hair_before: String = hero.get_hair()
	game.cycle_appearance("pelo", 1)
	check(hero.get_hair() != hair_before and hero.get_hair() == game.appearance["pelo"],
		"el Espejo cambia el peinado del personaje (%s)" % hero.get_hair())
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
	var beard_row: Control = style_editor.get("_rows")["barba"][2]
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
	await go(GameData.PLAYER_SPAWN, 0.3)
	check(not world.hud.is_style_open(), "el Espejo se cierra al salir")

	await test_character_panel()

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
