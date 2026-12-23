extends SceneTree
## Fluidez con la espada: corriendo, atacando y volviendo a correr, con los cuatro cuerpos, nada da tirones. Va a 74 fotogramas por
## segundo a propósito: si el cuerpo se moviera con los pasos de física (60), se quedaría quieto en algunos.
## Ejecutar: godot --headless --path . --fixed-fps 74 -s res://tests/fluid_test.gd

## Lo más que cambia en un fotograma lo que se mueve cada cosa (m, en el esqueleto): la punta, los codos y las rodillas.
const JUMP := {"punta": 0.32, "codos": 0.17, "rodillas": 0.12}
## Lo más que cambia en un fotograma la velocidad del cuerpo (m/s).
const JERK := 1.6

var failed := 0
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D


func _initialize() -> void:
	root.get_node("Game").save_enabled = false
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func _run() -> void:
	var game := root.get_node("Game")
	for item in game.equipment.bag("arma"):
		if item["id"] == "espada_iniciado":
			game.equip_item(item["uid"])
			break
	for body in ["masculino", "femenino"]:
		for build in ["normal", "grande"]:
			player.model().set_body(body)
			player.model().set_build(build)
			await _body("%s %s" % [body, build])
	print("Fluidez: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


func _body(who: String) -> void:
	player.global_position = Vector3.ZERO
	player.combat.aim = Vector3(0, 1.5, -400)
	player.combat.press()
	player.combat.release()
	for i in 130:
		await process_frame
	var seen := []
	for part: Array in [["correr", Vector2(0, -1), false, 60], ["atacar", Vector2(0, -1), true, 130], ["seguir", Vector2(0, -1), false, 60],
			["de lado", Vector2(-1, 0), true, 60], ["huir", Vector2(-1, 0), false, 60], ["parar", Vector2.ZERO, false, 60]]:
		player.move_input = part[1]
		if part[2]:
			player.combat.press()
		else:
			player.combat.release()
		for i in part[3]:
			await process_frame
			seen.append(await _look())
	var worst := {"punta": 0.0, "codos": 0.0, "rodillas": 0.0}
	var jerk := 0.0
	for i in range(1, seen.size() - 1):
		for key: String in worst:
			for j in (seen[i][key] as Array).size():
				worst[key] = maxf(worst[key], (seen[i + 1][key][j] - seen[i][key][j] * 2.0 + seen[i - 1][key][j]).length())
		jerk = maxf(jerk, (seen[i + 1]["cuerpo"] - seen[i]["cuerpo"] * 2.0 + seen[i - 1]["cuerpo"]).length() * 74.0)
	for key: String in worst:
		check(worst[key] < JUMP[key], "%s: %s sin saltos (%.0f cm como mucho)" % [who, key, worst[key] * 100.0])
	check(jerk < JERK, "%s: el cuerpo arranca, frena y avanza sin tirones (%.1f m/s como mucho)" % [who, jerk])


func _look() -> Dictionary:
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	await skeleton.skeleton_updated
	var at := func(key: String) -> Vector3: return skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin
	var tip := skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_RightHand")) * (player.model().weapon_node() as Node3D).transform * Vector3(0, 1.1, 0)
	return {"punta": [tip], "codos": [at.call("LeftForeArm"), at.call("RightForeArm")], "rodillas": [at.call("LeftLeg"), at.call("RightLeg")],
		"cuerpo": player.global_position}
