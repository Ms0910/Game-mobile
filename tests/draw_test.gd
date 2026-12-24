extends SceneTree
## Sacar y guardar la espada y el arco, parado y corriendo, con los cuatro cuerpos: ni las manos ni los codos dan tirones, al
## empezar, al coger el arma o al soltarla, ni el cuerpo se gira. Tampoco atacando con la espada aún guardada.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/draw_test.gd

## Lo más que cambia en un fotograma lo que se mueven las manos y los codos (m, en el esqueleto). Antes llegaba a 0,8.
const JERK := {"Hand": 0.16, "ForeArm": 0.09}
## Lo más que se mueve el arma en un fotograma (m) y que cambia lo que gira de uno al siguiente (grados). Al sacarla se veía un
## instante en la cadera (0,7 m y 97°) y al guardarla se enderezaba de golpe (46°).
const WEAPON := Vector2(0.20, 20.0)

var failed := 0
## Lo más que se ha apartado el cuerpo de donde miraba en el último _watch (grados).
var _turned := 0.0
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D
var game: Node


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func frames(count: int) -> void:
	for i in count:
		await process_frame


func _run() -> void:
	await frames(5)
	for body in ["masculino", "femenino"]:
		for build in ["normal", "grande"]:
			player.model().set_body(body)
			player.model().set_build(build)
			for weapon in ["espada_iniciado", "arco_iniciado"]:
				_equip(weapon)
				for way in ["parado", "corriendo"]:
					player.move_input = Vector2(0, -1) if way == "corriendo" else Vector2.ZERO
					for what in ["saca", "guarda"]:
						await frames(60)
						player.combat.toggle()
						# De espaldas a donde apunta: antes, al guardar, se giraba hacia allí un instante.
						player.combat.aim = player.global_position + Vector3(0, 0, 30)
						var who := "%s %s %s: %s %s" % [body, build, way, what, weapon.get_slice("_", 0)]
						await _watch(who, 40)
						check(_turned < 3.0, "%s, el cuerpo sigue mirando a donde iba (se gira %.0f°)" % [who, _turned])
						check(player.combat.is_drawn() == (what == "saca"), "y %s" % ("queda fuera" if what == "saca" else "queda guardada"))
			_equip("espada_iniciado")
			player.move_input = Vector2.ZERO
			await frames(60)
			player.combat.press()
			player.combat.release()
			# Hasta que empieza el tajo: ya cortando, las manos van así de deprisa.
			await _watch("%s %s: ataca con la espada guardada" % [body, build], 18)
			await frames(5)
			check(player.combat.is_attacking(), "y sale el tajo")
			await frames(90)
	print("Sacar y guardar: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


func _equip(weapon: String) -> void:
	game.equipment.unequip("arma")
	for item in game.equipment.bag("arma"):
		if item["id"] == weapon:
			game.equip_item(item["uid"])
			return


func _watch(who: String, count: int) -> void:
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	var seen := []
	var moved := Vector2.ZERO
	var was := Transform3D.IDENTITY
	var turned := 0.0
	var ahead := skeleton.global_basis.z
	_turned = 0.0
	for i in count:
		await process_frame
		_turned = maxf(_turned, rad_to_deg(ahead.angle_to(skeleton.global_basis.z)))
		# Donde se ha dibujado, respecto al cuerpo.
		var weapon: Transform3D = (skeleton.global_transform.affine_inverse() * player.model().weapon_node().global_transform).orthonormalized()
		if i > 0:
			var turn := rad_to_deg(weapon.basis.get_rotation_quaternion().angle_to(was.basis.get_rotation_quaternion()))
			moved = moved.max(Vector2(weapon.origin.distance_to(was.origin), absf(turn - turned) if i > 1 else 0.0))
			turned = turn
		was = weapon
		await skeleton.skeleton_updated
		var now := {}
		for key: String in JERK:
			now[key] = ["Left", "Right"].map(func(side: String) -> Vector3: return skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + side + key)).origin)
		seen.append(now)
	check(moved.x < WEAPON.x and moved.y < WEAPON.y, "%s, el arma no salta de sitio (%.0f cm; el giro cambia %.0f°)" % [who, moved.x * 100.0, moved.y])
	for key: String in JERK:
		var worst := 0.0
		var when := 0
		for i in range(1, count - 1):
			for j in 2:
				var jerk: float = (seen[i + 1][key][j] - seen[i][key][j] * 2.0 + seen[i - 1][key][j]).length()
				if jerk > worst:
					worst = jerk
					when = i
		check(worst < JERK[key], "%s, %s sin tirones (%.0f cm, a %.2f s)" % [who, "manos" if key == "Hand" else "codos", worst * 100.0, when / 60.0])
