extends SceneTree
## El salto (HeroJump) de los cuatro cuerpos, sin nada y con la espada, parado y corriendo: despega enseguida, sube, no hunde los
## pies, no resbala ni da tirones. Y en combate: se salta en guardia, atacando y apuntando, y en el aire se puede atacar.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/jump_test.gd

## Lo más que se hunde un pie, y lo que se mueve en un fotograma el que está en el suelo, parado (m).
const SINK := 0.03
const SLIDE := 0.02
## Lo más que cambia en un fotograma lo que se mueven la cadera, las rodillas y las manos (m, en el esqueleto).
const JERK := {"Hips": 0.06, "Leg": 0.10, "Hand": 0.09}

var failed := 0
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D
var dummy: Node3D
var game: Node


func _initialize() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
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
	for body in ["masculino", "femenino"]:
		for build in ["normal", "grande"]:
			player.model().set_body(body)
			player.model().set_build(build)
			for weapon in ["", "espada_iniciado"]:
				await _take(weapon)
				var who := "%s %s %s" % [body, build, "con espada" if weapon else "sin nada"]
				await _jump(who + ", parado", -1)
				# Desde varios momentos de la zancada.
				for wait in [0, 8, 17, 26]:
					await _jump("%s, corriendo (%d)" % [who, wait], wait)
	await _fight()
	print("Salto: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


func _take(weapon: String) -> void:
	player.move_input = Vector2.ZERO
	dummy.global_position = Vector3(50, 0, 0)
	game.equipment.unequip("arma")
	if weapon == "":
		game.equipment_changed.emit()
		await frames(30)
		return
	for item in game.equipment.bag("arma"):
		if item["id"] == weapon:
			game.equip_item(item["uid"])
			break
	player.combat.toggle()
	await frames(70)


func _skeleton() -> Skeleton3D:
	return player.model().get("_skeleton")


## Punto de ese hueso, en el esqueleto.
func _bone(key: String) -> Vector3:
	return _skeleton().get_bone_global_pose(_skeleton().find_bone("mixamorig_" + key)).origin


## Alto del pie más bajo sobre el suelo (m).
func _low() -> float:
	var skeleton := _skeleton()
	var low := INF
	for key in ["LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_" + key)).origin.y
		low = minf(low, (skeleton.global_transform * _bone(key)).y - rest * skeleton.global_basis.get_scale().y)
	return low


## `wait`: corriendo, lo que espera de más (fotogramas); -1, parado.
func _jump(who: String, wait: int) -> void:
	var run := wait >= 0
	player.global_position = Vector3.ZERO
	player.move_input = Vector2(0, -1) if run else Vector2.ZERO
	# Que no le toque guardar sola la espada en medio.
	player.combat.set("_since", 0.0)
	await frames(70 + maxi(wait, 0))
	var ground: float = _skeleton().global_position.y
	check(player.jump() and player.is_jumping(), "%s: salta" % who)
	var seen := []
	var off := -1.0
	var top := 0.0
	var low := 0.0
	var slide := 0.0
	var was := {}
	var done := -1.0
	var speed := INF
	for i in 75:
		await _skeleton().skeleton_updated
		var high := _low()
		low = minf(low, high)
		top = maxf(top, high)
		speed = minf(speed, player.velocity.length())
		if off < 0.0 and _skeleton().global_position.y > ground + 0.005:
			off = i / 60.0
		if done < 0.0 and not player.is_jumping():
			done = i / 60.0
		if not run and _skeleton().global_position.y < ground + 0.001:
			for side in ["Left", "Right"]:
				var toe: Vector3 = _skeleton().global_transform * _bone(side + "ToeBase")
				if was.has(side):
					slide = maxf(slide, Vector2(toe.x - was[side].x, toe.z - was[side].z).length())
				was[side] = toe
		else:
			was.clear()
		seen.append({"Hips": [_bone("Hips")], "Leg": [_bone("LeftLeg"), _bone("RightLeg")], "Hand": [_bone("LeftHand"), _bone("RightHand")]})
	check(off > 0.0 and off < 0.2, "%s: despega enseguida (%.2f s)" % [who, off])
	check(top > 0.45, "%s: los pies suben (%.2f m)" % [who, top])
	check(done > 0.5 and done < 0.8, "%s: y puede volver a saltar (%.2f s)" % [who, done])
	check(low > -SINK, "%s: no hunde los pies (%.1f cm)" % [who, low * 100.0])
	if run:
		check(speed > 4.5, "%s: no pierde velocidad (%.1f m/s)" % [who, speed])
	else:
		check(slide < SLIDE, "%s: en el suelo no resbala (%.1f cm)" % [who, slide * 100.0])
	for key: String in JERK:
		var worst := 0.0
		var when := 0
		for i in range(1, seen.size() - 1):
			for j in seen[i][key].size():
				var jerk: float = (seen[i + 1][key][j] - seen[i][key][j] * 2.0 + seen[i - 1][key][j]).length()
				if jerk > worst:
					worst = jerk
					when = i
		check(worst < JERK[key], "%s: %s sin tirones (%.1f cm, a %.2f s)" % [who, key, worst * 100.0, when / 60.0])


func _fight() -> void:
	player.model().set_body("masculino")
	player.model().set_build("normal")
	await _take("espada_iniciado")
	player.global_position = Vector3.ZERO
	dummy.global_position = Vector3(0, 0, -1.6)
	player.combat.aim = dummy.center()
	var hits := []
	player.combat.landed.connect(func(amount: int, _crit: bool): hits.append(player.model().body_lift() if amount > 0 else -1.0))
	await frames(60)

	# En el aire, los tres tajos dan.
	for swing in 3:
		hits.clear()
		await frames(60)
		player.combat.set("_next", swing)
		player.combat.set("_since", 0.0)
		player.jump()
		await frames(6 if swing < 2 else 1)
		player.combat.press()
		player.combat.release()
		await frames(3)
		check(player.combat.is_attacking() and player.is_jumping(), "en el aire sale el tajo %d" % (swing + 1))
		await frames(60)
		check(not hits.is_empty(), "y da (%d)" % hits.size())

	# Preparando el tajo se puede saltar, y el tajo sigue.
	await frames(60)
	hits.clear()
	player.combat.press()
	player.combat.release()
	await frames(6)
	var move: String = player.model().combat().move()
	check(player.jump(), "atacando se puede saltar")
	await frames(4)
	check(player.is_jumping() and player.model().combat().move() == move, "y el tajo sigue (%s)" % move)
	await frames(60)
	check(not hits.is_empty(), "y da")

	# Con la hoja cortando espera un poco y sale solo.
	await frames(60)
	dummy.global_position = Vector3(50, 0, 0)
	player.combat.press()
	player.combat.release()
	var waited := false
	for i in 60:
		await process_frame
		if player.model().combat().cutting:
			waited = not player.jump()
			break
	check(waited, "a medio corte no salta")
	await frames(12)
	check(player.is_jumping(), "pero sale nada más acabar")
	await frames(60)

	# Bloqueando, y sin esquivar en el aire.
	player.combat.guard(true)
	await frames(30)
	check(player.jump(), "bloqueando se puede saltar")
	await frames(15)
	check(player.combat.is_guarding(), "y sigue bloqueando")
	check(not player.dodge() and not player.is_dodging(), "en el aire no se esquiva")
	player.combat.guard(false)
	await frames(60)

	# No guarda la espada en el aire.
	player.combat.set("_since", 6.9)
	player.jump()
	await frames(20)
	check(player.is_jumping() and not player.combat.is_attacking(), "en el aire no guarda la espada")
	await frames(100)
	check(not player.combat.is_drawn(), "la guarda al caer")
	player.combat.toggle()
	await frames(70)

	# Moviéndose hacia todos lados, pegando y saltando a la vez, el cuerpo vuelve siempre al suelo.
	for way: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		player.move_input = way
		await frames(25)
		player.combat.press()
		player.jump()
		await frames(80)
		player.combat.release()
	player.move_input = Vector2.ZERO
	await frames(90)
	check(absf(player.model().body_lift()) < 0.001 and absf(_low()) < 0.05, "tras saltar pegando hacia todos lados, pisa el suelo (%.3f m)" % _low())

	# Con el arco tensado y la varita cargada salta sin soltar.
	for weapon: Array in [["arco_iniciado", "tensar"], ["varita_iniciado", "cargar"]]:
		await _take(weapon[0])
		player.combat.aim = Vector3(0, 1.4, -30)
		player.combat.press()
		await frames(50)
		check(player.model().combat().move() == weapon[1] and player.jump(), "%s: apuntando se puede saltar" % weapon[0])
		var fired := [false]
		player.model().combat().fired.connect(func(): fired[0] = true, CONNECT_ONE_SHOT)
		await frames(15)
		check(player.model().combat().move() == weapon[1] and player.is_jumping(), "%s: y sigue apuntando" % weapon[0])
		player.combat.release()
		await frames(40)
		check(fired[0], "%s: dispara en el aire" % weapon[0])
