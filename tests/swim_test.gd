extends SceneTree
## Nadar: los cuatro cuerpos cruzan el río a crol sin tirones, se quedan a flote, salen y pueden pelear; nadando, no. Se pasa por debajo
## del puente pero no a través de sus pilares, no se remonta la cascada y los enemigos se quedan en la orilla.
##   godot --headless --path . --fixed-fps 60 -s res://tests/swim_test.gd [-- cuerpos | agua]

const FROM := Vector2(-100.0, -796.0)
const TO := Vector2(-100.0, -825.0)

var failed := 0
var game: Node
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D
var skeleton: Skeleton3D
var seen := {}


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FALLO ", what)
	failed += int(not ok)


func _run() -> void:
	game = root.get_node("Game")
	game.save_enabled = false
	var part := OS.get_cmdline_user_args()
	root.add_child(Camera3D.new())
	root.add_child(River.new())
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	player.camera_yaw = 0.0
	await process_frame
	game.equipment.unequip("arma")
	for item in game.equipment.bag("arma"):
		if item["id"] == "espada_iniciado":
			game.equip_item(item["uid"])
			break
	if part.is_empty() or part[0] == "cuerpos":
		for body: String in ["masculino", "femenino"]:
			for build: String in ["normal", "grande"]:
				await _crossing(body, build)
	if part.is_empty() or part[0] == "agua":
		await _dry_things()
		await _bridge_and_fall()
		await _ashore()
		await _plunge()
		await _faint()
	print("Resultado: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


func _put(at: Vector2) -> void:
	player.move_input = Vector2.ZERO
	player.global_position = Terrain.on_ground(Vector3(at.x, 0, at.y))
	player.push(Vector3.ZERO)
	for i in 40:
		await process_frame


## Lo manda hacia ese sitio; devuelve lo que le falta.
func _head_for(to: Vector2) -> float:
	var left := Vector2(to.x - player.global_position.x, to.y - player.global_position.z)
	player.move_input = left.normalized() if left.length() > 0.3 else Vector2.ZERO
	return left.length()


func _go(to: Vector2, most: float) -> bool:
	for i in int(most * 60.0):
		if _head_for(to) < 0.7:
			break
		await process_frame
	player.move_input = Vector2.ZERO
	return Vector2(to.x - player.global_position.x, to.y - player.global_position.z).length() < 0.8


## Dónde ha quedado ese hueso, con todos los modificadores puestos: solo se sabe mientras el esqueleto avisa.
func _bone(key: String) -> Vector3:
	return seen[key]


func _look() -> void:
	if not skeleton.is_inside_tree():
		return
	for key: String in ["Hips", "Neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg",
			"LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
		seen[key] = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin


## Lo que dobla esa articulación (grados; 0, recta).
func _bend(a: String, b: String, c: String) -> float:
	return rad_to_deg((_bone(b) - _bone(a)).angle_to(_bone(c) - _bone(b)))


# --- Los cuatro cuerpos --------------------------------------------------------------

func _crossing(body: String, build: String) -> void:
	print("%s, %s:" % [body, build])
	player.model().set_body(body)
	player.model().set_build(build)
	player.move_input = Vector2.ZERO
	await process_frame
	skeleton = player.model().get("_skeleton")
	skeleton.skeleton_updated.connect(_look)
	await _put(FROM)
	player.combat.toggle()
	for i in 60:
		await process_frame
	var arms = player.model().combat()
	check(arms.drawn, "empieza con la espada en la mano")
	const WATCHED := ["LeftHand", "RightHand", "LeftForeArm", "RightForeArm", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "Hips", "Head"]
	var was := {}
	var speeds := {}
	var worst := {}
	var swam := 0
	var hands := {"Left": Vector2(9, -9), "Right": Vector2(9, -9)}
	var feet := Vector2(9, -9)
	var head := 9.0
	var flat := 0.0
	var elbow := 0.0
	var knee := 0.0
	var strokes := [0]
	var count := func(_at: Vector3) -> void: strokes[0] += 1
	player.model().dipped.connect(count)
	var rest := -1
	var up := 90.0
	var chin := 9.0
	var began := -1
	for i in 1100:
		# A mitad del río se para un rato a flote.
		var middle: bool = player.global_position.z < -810.0 and rest < 150
		if middle:
			rest += 1
			player.move_input = Vector2.ZERO
		elif _head_for(TO) < 0.7:
			break
		await process_frame
		for key: String in WATCHED:
			# Desde el cuerpo, que ya va suave.
			var at := _bone(key) - player.global_position
			if was.has(key):
				var speed: Vector3 = (at - was[key]) * 60.0
				# En tierra manda la carrera, que tiene su prueba.
				if speeds.has(key) and (player.is_swimming() or player.model()._swim.is_on()):
					worst[key] = maxf(worst.get(key, 0.0), (speed - (speeds[key] as Vector3)).length())
				speeds[key] = speed
			was[key] = at
		if not player.is_swimming():
			continue
		swam += 1
		if began < 0:
			began = i
		var top := Water.level(player.global_position)
		var lean := rad_to_deg((_bone("Neck") - _bone("Hips")).angle_to(Vector3.UP))
		if i - began > 90 and not middle and rest < 0:
			for side: String in hands:
				var high := _bone(side + "Hand").y - top
				hands[side] = Vector2(minf(hands[side].x, high), maxf(hands[side].y, high))
				elbow = maxf(elbow, _bend(side + "Arm", side + "ForeArm", side + "Hand"))
				knee = maxf(knee, _bend(side + "UpLeg", side + "Leg", side + "Foot"))
				var foot := _bone(side + "Foot").y - top
				feet = Vector2(minf(feet.x, foot), maxf(feet.y, foot))
			head = minf(head, _bone("Head").y - top)
			flat = maxf(flat, lean)
		if rest > 90 and middle:
			up = minf(up, lean)
			chin = minf(chin, _bone("Head").y - top)
	player.model().dipped.disconnect(count)
	check(swam > 200 and player.global_position.z < -823.0, "cruza el río nadando (%.1f s)" % (swam / 60.0))
	check(flat > 68.0 and flat < 95.0, "va tumbado (%.0f°)" % flat)
	check(hands.values().all(func(one: Vector2) -> bool: return one.x < -0.25 and one.y > 0.12), "cada mano tira por debajo y vuelve por el aire (de %.2f a %.2f m)" % [hands["Left"].x, hands["Left"].y])
	check(strokes[0] >= 5, "salpica en cada brazada (%d)" % strokes[0])
	check(feet.x > -0.55 and feet.y < 0.16, "los pies baten a flor de agua (de %.2f a %.2f m)" % [feet.x, feet.y])
	check(head > -0.08, "con la cabeza a flote (%.2f m)" % head)
	check(elbow < 125.0 and knee < 60.0, "ni codos ni rodillas se doblan de más (%.0f° y %.0f°)" % [elbow, knee])
	check(up < 25.0 and chin > 0.05, "quieto, a flote de pie y con la cabeza fuera (%.0f°, %.2f m)" % [up, chin])
	var most: float = worst.values().max()
	check(most < 3.6, "sin tirones (el mayor, %.2f m/s de un fotograma a otro: %s)" % [most, worst.find_key(most)])
	check(not arms.drawn, "con la espada a la espalda")
	check(not player.is_swimming() and player.can_fight(), "y al salir puede pelear")


# --- Lo demás ------------------------------------------------------------------------

func _dry_things() -> void:
	print("Nadando no se pelea:")
	var out := River.WADE - 0.05
	check(Water.depth(Terrain.on_ground(Vector3(FROM.x, 0, FROM.y))) < out, "la orilla no cubre")
	await _put(Vector2(-100.0, -810.0))
	check(player.is_swimming(), "donde cubre, nada")
	check(absf(player.global_position.y - Water.level(player.global_position) + float(player.get("_motion").FLOAT)) < 0.05, "y flota (%.2f m)" % (player.global_position.y - Water.level(player.global_position)))
	player.combat.press()
	await process_frame
	check(not player.combat.is_attacking() and not player.can_fight() and not player.jump() and not player.dodge(), "ni ataca, ni salta, ni esquiva")
	check(["ataque", "salto", "esquiva", "arma"].all(func(id: String) -> bool: return not player.skill_state(id)["usable"]), "y la barra lo enseña")
	player.combat.release()
	# Andando con el agua por la cintura cuesta más.
	var motion = player.get("_motion")
	check(motion.pace() < 0.55, "donde cubre, andar cuesta el doble (%.2f)" % motion.pace())
	await _put(FROM)
	check(is_equal_approx(motion.pace(), 1.0) and motion.water == -INF, "y en seco, lo de siempre")


func _bridge_and_fall() -> void:
	print("El puente y la cascada:")
	var along := River.along()
	var across := along.orthogonal()
	for side: float in [-1.0, 1.0]:
		var arch: Vector2 = River.BRIDGE + along * 8.6 * side
		await _put(arch + across * 7.0)
		check(await _go(arch - across * 7.0, 8.0) and player.is_swimming(), "por debajo de cada arco se pasa nadando")
	await _put(River.BRIDGE + across * 7.0)
	check(not await _go(River.BRIDGE - across * 7.0, 5.0), "a través del pilar, no")
	# Por encima sigue siendo el puente.
	var deck := Terrain.on_ground(Vector3(River.BRIDGE.x, 0, River.BRIDGE.y))
	check(Water.level(deck) == -INF and Water.depth(Vector3(deck.x, deck.y - 6.0, deck.z)) > 0.5, "encima del puente no hay agua, y debajo sí")
	await _put(Vector2(304.0, -821.5))
	await _go(Vector2(326.0, -813.5), 9.0)
	check(player.global_position.y < 12.0, "la cascada no se remonta (se queda a %.1f m)" % player.global_position.y)


## Los enemigos no nadan.
func _ashore() -> void:
	print("Los enemigos:")
	var foe: Node3D = load("res://scripts/world/rival.gd").create("rival", Terrain.on_ground(Vector3(-100.0, 0, -797.0)), player)
	root.add_child(foe)
	await _put(Vector2(-100.0, -800.0))
	await _put(Vector2(-100.0, -805.5))
	var most := 0.0
	for i in 300:
		await process_frame
		most = maxf(most, Water.depth(foe.global_position))
	check(foe.combat != null and foe.global_position.z < -798.0, "te persiguen hasta el agua (z %.1f)" % foe.global_position.z)
	check(most <= River.WADE + 0.01, "pero no entran donde cubre (%.2f m)" % most)
	foe.queue_free()
	await process_frame
	# Las flechas sí llegan.
	var archer: Node3D = load("res://scripts/world/rival.gd").create("arquero", Terrain.on_ground(Vector3(-100.0, 0, -798.5)), player)
	root.add_child(archer)
	var health: int = player.health
	for i in 600:
		await process_frame
		if player.health < health:
			break
	check(player.is_swimming() and player.health < health, "y el arquero alcanza a quien nada")
	archer.queue_free()
	await process_frame


## De un salto y con el paso de luz.
func _plunge() -> void:
	print("De golpe al agua:")
	await _put(Vector2(-100.0, -799.5))
	player.move_input = Vector2(0, -1)
	for i in 20:
		await process_frame
	check(player.jump(), "salta desde la orilla")
	var last := player.global_position.y
	var step := 0.0
	var early := false
	for i in 80:
		await process_frame
		step = maxf(step, absf(player.global_position.y - last))
		last = player.global_position.y
		early = early or (player.is_swimming() and player.model().body_lift() > 0.02)
	check(player.is_swimming() and not early, "y nada al caer, no en el aire")
	check(step < 0.12, "sin bajar de golpe (%.3f m)" % step)
	player.move_input = Vector2.ZERO


## Sin sentido no flota: se hunde despacio.
func _faint() -> void:
	print("Sin vida en el agua:")
	await _put(Vector2(-100.0, -810.0))
	var from := player.global_position.y
	player.take_hit(100000, false, Vector3(0, 0, 1), player.center())
	var last := from
	var step := 0.0
	for i in 100:
		await process_frame
		step = maxf(step, absf(player.global_position.y - last))
		last = player.global_position.y
	check(player.is_down() and not player.is_swimming(), "deja de nadar")
	check(from - last > 0.4 and step < 0.03, "y se hunde despacio (%.2f m)" % (from - last))
