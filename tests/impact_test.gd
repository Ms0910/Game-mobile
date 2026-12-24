extends SceneTree
## Impacto y esquiva: al dar, los dos se quedan clavados un instante y siguen; y los cuatro cuerpos esquivan hacia los cuatro lados,
## con la espada y sin nada, sin que resbale el pie que pisa ni dar tirones, y pueden contestar enseguida.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/impact_test.gd

const WAYS := {"adelante": Vector2(0, -1), "atras": Vector2(0, 1), "izquierda": Vector2(-1, 0), "derecha": Vector2(1, 0)}
## Lo más que se mueve en un fotograma la punta del pie que está en el suelo (m).
const SLIDE := 0.02
## Lo más que cambia en un fotograma lo que se mueven la cadera, las rodillas y las manos (m, en el esqueleto).
const JUMP := {"Hips": 0.03, "Leg": 0.16, "Hand": 0.12}

var failed := 0
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D
var dummy: Node3D


func _initialize() -> void:
	root.get_node("Game").save_enabled = false
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	dummy = load("res://scripts/world/training_dummy.gd").new()
	root.add_child(dummy)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func frames(count: int) -> void:
	for i in count:
		await process_frame


func _run() -> void:
	await frames(5)
	var game := root.get_node("Game")
	for body in ["masculino", "femenino"]:
		for build in ["normal", "grande"]:
			player.model().set_body(body)
			player.model().set_build(build)
			for armed in [false, true]:
				game.equipment.unequip("arma")
				if armed:
					for item in game.equipment.bag("arma"):
						if item["id"] == "espada_iniciado":
							game.equip_item(item["uid"])
							break
					dummy.global_position = Vector3(50, 0, 0)
					player.combat.toggle()
					await frames(60)
				else:
					game.equipment_changed.emit()
				await _dodges("%s %s %s" % [body, build, "con espada" if armed else "sin nada"])
	await _impact()
	await _answer()
	print("Impacto y esquiva: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


## Punto de ese hueso, en el esqueleto.
func _bone(key: String) -> Vector3:
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	return skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin


func _dodges(who: String) -> void:
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	var dodge: HeroDodge = player.model().get("_dodge")
	var worst := {"Hips": 0.0, "Leg": 0.0, "Hand": 0.0}
	var slide := 0.0
	var where := ""
	var far := [INF, 0.0]
	for way: String in WAYS:
		player.global_position = Vector3.ZERO
		player.get("_pivot").rotation.y = 0.0
		# Un enemigo delante, para que no le pierda la cara.
		dummy.global_position = Vector3(0, 0, -3)
		player.move_input = Vector2.ZERO
		await frames(60)
		player.set("_going", Vector3(WAYS[way].x, 0, WAYS[way].y))
		check(player.dodge(), "%s: esquiva hacia %s" % [who, way])
		var was := {}
		var seen := []
		for i in 40:
			await skeleton.skeleton_updated
			var now := {}
			for side in ["Left", "Right"]:
				var foot: Variant = dodge.get("_feet").get(side)
				if dodge.is_on() and foot != null and dodge.get("_weight") >= 1.0 and (dodge.call("_gone", foot) <= 0.0 or dodge.call("_gone", foot) >= 1.0):
					now[side] = skeleton.global_transform * _bone(side + "ToeBase")
					if was.has(side):
						var moved: float = Vector2(now[side].x - was[side].x, now[side].z - was[side].z).length()
						if moved > slide:
							slide = moved
							where = "%s, %s a %.2f s" % [way, side, dodge.get("_time")]
			was = now
			seen.append({"Hips": [_bone("Hips")], "Leg": [_bone("LeftLeg"), _bone("RightLeg")], "Hand": [_bone("LeftHand"), _bone("RightHand")]})
		for i in range(1, seen.size() - 1):
			for key: String in worst:
				for j in seen[i][key].size():
					worst[key] = maxf(worst[key], (seen[i + 1][key][j] - seen[i][key][j] * 2.0 + seen[i - 1][key][j]).length())
		var gone: float = Vector2(player.global_position.x, player.global_position.z).length()
		far = [minf(far[0], gone), maxf(far[1], gone)]
		check(player.global_position.normalized().dot(Vector3(WAYS[way].x, 0, WAYS[way].y)) > 0.98, "%s: va hacia %s" % [who, way])
		check(absf(angle_difference(player.get("_pivot").rotation.y, atan2(player.global_position.x, player.global_position.z + 3.0))) < 0.35, "%s: hacia %s sin perder la cara al enemigo" % [who, way])
	check(slide < SLIDE, "%s: el pie que pisa no resbala (%.1f cm, %s)" % [who, slide * 100.0, where])
	for key: String in worst:
		check(worst[key] < JUMP[key], "%s: %s sin tirones (%.1f cm)" % [who, key, worst[key] * 100.0])
	check(far[0] > 1.0 and far[1] < 3.0, "%s: se aparta lo mismo hacia todos lados (%.2f a %.2f m)" % [who, far[0], far[1]])


## Pega al muñeco: los dos clavados, y luego siguen.
func _impact() -> void:
	player.global_position = Vector3.ZERO
	dummy.global_position = Vector3(0, 0, -1.4)
	player.combat.aim = dummy.center()
	await frames(60)
	var kicks := []
	player.combat.struck.connect(func(way: Vector3, force: float): kicks.append([way, force]))
	player.combat.press()
	player.combat.release()
	var held := 0
	var moved := 0.0
	var tilt := 0.0
	var before := Vector3.INF
	var leaned := Vector2.ZERO
	for i in 60:
		await process_frame
		if player.combat.is_frozen():
			held += 1
			var hand := _bone("RightHand")
			if before != Vector3.INF:
				moved = maxf(moved, hand.distance_to(before))
			before = hand
			tilt = maxf(tilt, (dummy.get("_tilt") as Vector2).distance_to(leaned)) if held > 2 else 0.0
			leaned = dummy.get("_tilt")
	check(kicks.size() == 1 and absf(kicks[0][0].x) > 0.3, "el golpe avisa a la vista de hacia dónde va")
	check(held >= 3 and held <= 8, "al dar se queda clavado (%d fotogramas)" % held)
	check(moved < 0.0001 and tilt < 0.0001 and leaned.length() > 0.02, "del todo, y el golpeado, ya encajándolo (%.1f mm, %.2f)" % [moved * 1000.0, leaned.length()])
	check(player.model().process_mode == Node.PROCESS_MODE_INHERIT and player.model().position == Vector3.ZERO, "y luego sigue en su sitio")


## Ataca mientras esquiva: contesta en cuanto pisa. Y una esquiva pedida un poco antes sale sola.
func _answer() -> void:
	for side: float in [-1.0, 1.0]:
		player.combat.interrupt()
		player.global_position = Vector3.ZERO
		await frames(90)
		player.set("_going", Vector3(side, 0, 0))
		check(player.dodge(), "esquiva")
		await frames(4)
		player.combat.press()
		player.combat.release()
		await frames(4)
		check(not player.combat.is_attacking(), "aún en el aire no ataca")
		var waited := 8
		while not player.combat.is_attacking() and waited < 40:
			await process_frame
			waited += 1
		check(waited < 18, "contesta nada más pisar (%.2f s)" % (waited / 60.0))
		check(player.model().combat().move() == ("tajo2" if side > 0.0 else "tajo1"), "con el tajo de ese lado (%s)" % player.model().combat().move())
	await frames(90)
	check(player.dodge(), "esquiva")
	await frames(35)
	check(not player.dodge(), "todavía no puede")
	await frames(20)
	check(player.get("_dodge_wait") > 0.4, "pero sale en cuanto puede")
