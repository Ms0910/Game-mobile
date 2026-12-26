extends SceneTree
## Lo que se lleva puesto se ve: cada objeto de GameData.GEAR cambia al personaje con los cuatro cuerpos, el casco tapa el pelo
## que quedaría dentro, los colgantes van por encima de la ropa y la capa no atraviesa el cuerpo al correr.
##   godot --headless --path . --fixed-fps 60 -s res://tests/gear_test.gd

var checks := 0
var failures := 0
var world: Node
var game: Node


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO: ", what)


func wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await process_frame


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	world = load(Scenes.WORLD).instantiate()
	root.add_child(world)
	_run.call_deferred()


func strip() -> void:
	for slot: String in GameData.GEAR_SLOTS:
		if game.equipment.equipped_uid(slot) != 0:
			game.unequip_slot(slot)
	for item: Dictionary in game.equipment.bag():
		game.equipment.remove(item["uid"])


func wear(id: String) -> void:
	if GameData.GEAR[id]["slot"] == "arma":
		TestDresser.arm(game, id)
	else:
		game.equip_item(game.add_gear(id, 1))


func hair_size(hero: Node) -> int:
	var hair := hero.get("_hair").get_child(0) as MeshInstance3D
	return (hair.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()


func _run() -> void:
	await wait(0.3)
	var hero = world.player.get("_hero")
	for body: String in ["masculino", "femenino"]:
		for size: String in ["normal", "grande"]:
			game.character.appearance["cuerpo"] = body
			game.character.appearance["constitucion"] = size
			game.character.appearance["pelo"] = "bohemio" if body == "masculino" else "cascada"
			game.notify_appearance_changed()
			strip()
			await wait(0.05)
			var who := "%s %s" % [body, size]
			var skeleton: Skeleton3D = hero.get("_skeleton")
			check(not skeleton.has_node("Adornos"), "%s: sin nada puesto no lleva adornos" % who)
			var full := hair_size(hero)
			for id: String in GameData.GEAR:
				_check_item(id, who, hero, skeleton, full)
			strip()
			await _check_cape(who, skeleton)
	# Cambiar de cuerpo con todo puesto no lo pierde.
	for id: String in ["yelmo_ceniza", "capa_cuervo", "collar_colmillos", "coraza_ceniza", "espadon_rey", "anillo_ambar", "farolillo_luciernaga"]:
		wear(id)
	hero.set_body("masculino")
	hero.set_build("normal")
	await wait(0.2)
	check(hero.get("_skeleton").has_node("Adornos/Capa") and hero.get("_skeleton").has_node("Armadura"), "al cambiar de cuerpo sigue vestido")
	print("%d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _check_item(id: String, who: String, hero: Node, skeleton: Skeleton3D, full: int) -> void:
	strip()
	wear(id)
	var name_of: String = GameData.GEAR[id]["name"]
	var extras := skeleton.get_node_or_null("Adornos")
	match GameData.GEAR[id]["slot"]:
		"arma":
			var weapon: Node3D = hero.weapon_node()
			check(weapon != null, "%s: «%s» se lleva" % [who, name_of])
			check(id.ends_with("_iniciado") or weapon.find_children("*", "MeshInstance3D", true, false).size() > 3, "%s: «%s» tiene su propio aspecto" % [who, name_of])
		"armadura":
			var armor := skeleton.get_node("Armadura") as MeshInstance3D
			check(id == "armadura_iniciado" or armor.get_surface_override_material(0) != null, "%s: «%s» tiene su propio aspecto" % [who, name_of])
		"cabeza":
			check(extras.get("_pieces").size() > 0, "%s: «%s» se ve" % [who, name_of])
			check(id == "corona_rey" or hair_size(hero) < full, "%s: el pelo no atraviesa «%s»" % [who, name_of])
		"collar":
			var pieces: Array = extras.get("_pieces")
			var pendant: Transform3D = pieces[-1][4]
			check(pendant.origin.z >= extras._front_at(pendant.origin.x, pendant.origin.y), "%s: «%s» va por encima de la ropa" % [who, name_of])
		_:
			check(extras.get("_pieces").size() > 0 or extras.has_node("Capa"), "%s: «%s» se ve" % [who, name_of])


func _check_cape(who: String, skeleton: Skeleton3D) -> void:
	wear("armadura_iniciado")
	wear("capa_cuervo")
	world.player.global_position = Vector3(0, 0, 4)
	await wait(0.4)
	var cape := skeleton.get_node("Adornos/Capa")
	Input.action_press(Controls.MOVE_UP)
	var inside := 0
	var torn := 0.0
	for i in 60:
		await process_frame
		var chest: Transform3D = cape._moved("Spine2").affine_inverse()
		var now: PackedVector3Array = cape.get("_now")
		for r in range(1, 5):
			# Las cuatro filas de la espalda, por el centro.
			var at := chest * now[r * 8 + 4]
			if at.z > -0.04:
				inside += 1
		for r in range(1, 10):
			torn = maxf(torn, now[r * 8 + 4].distance_to(now[r * 8 - 4]) / float(cape.get("_down")))
	Input.action_release(Controls.MOVE_UP)
	check(inside == 0, "%s: corriendo, la capa no se mete en la espalda (%d)" % [who, inside])
	check(torn < 1.5, "%s: la capa no se estira (%.2f)" % [who, torn])
	await wait(0.2)
