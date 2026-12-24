extends SceneTree
## El arquero de hueso: su cuerpo y su arco, que guarda las distancias, avisa antes de soltar, da al que se queda quieto, falla al que
## cambia de rumbo a tiempo, huye si te le echas encima y no dispara al dejar la pelea.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/archer_test.gd

const DT := 1.0 / 60.0

var failed := 0
## Sin tipo: Player y Rival usan Game, que aún no existe al compilar esto.
var game: Node
var player: Node3D
var archer: Node3D
var hurt := 0
var seen := {}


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


func away() -> float:
	var to: Vector3 = player.global_position - archer.global_position
	return Vector2(to.x, to.z).length()


func arrows() -> int:
	return root.get_children().filter(func(n: Node) -> bool: return n.has_signal("struck") and n.get("foes") == &"jugador" and not n._stuck).size()


## Espera a que suelte; devuelve los segundos entre el destello y la flecha, o -1.
func shot(limit := 8.0) -> float:
	var warned := -1.0
	var time := 0.0
	while time < limit:
		await process_frame
		time += DT
		if archer._warned and archer._swinging > 0.0 and warned < 0.0:
			warned = time
		if arrows() > 0:
			return time - warned if warned >= 0.0 else 0.0
	return -1.0


## Apunta los huesos tal como se ven: fuera de esa señal, el esqueleto ya no lleva puesto el movimiento.
func watch(skeleton: Skeleton3D) -> void:
	skeleton.skeleton_updated.connect(func():
		for bone: String in ["Hips", "Spine2", "Neck", "Head", "LeftToeBase", "RightToeBase"]:
			seen[bone] = skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + bone)))


## Dónde está ese hueso respecto a los pies del modelo (m).
func place(bone: String) -> Vector3:
	return (seen[bone] as Transform3D).origin


## Hacia dónde mira el pecho.
func chest_way(skeleton: Skeleton3D) -> Vector3:
	var bone := skeleton.find_bone("mixamorig_Spine2")
	return (seen["Spine2"] as Transform3D).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse() * Vector3.BACK


## Cómo se mueve (HeroUndead): encorvado, cojeando y a tirones, sin que patine el pie que pisa.
func undead() -> void:
	var hero: Node3D = load("res://scripts/world/hero_model.gd").create()
	root.add_child(hero)
	hero.become("esqueleto")
	hero.wear_gear({"armadura": "", "arma": "arco"})
	var skeleton: Skeleton3D = hero.get("_skeleton")
	watch(skeleton)
	for i in 30:
		hero.animate(DT, 0.0)
		await process_frame
	check(place("Neck").z - place("Hips").z > 0.2, "va encorvado")
	for way: Vector3 in [Vector3(0, 0, -2.0), Vector3(0, 0, 2.0), Vector3(1.6, 0, 0)]:
		var slip := 0.0
		var steps := 0
		var high := {"Left": 0.0, "Right": 0.0}
		var pace := Vector2(INF, 0.0)
		var before := Vector3.INF
		var low := INF
		for i in 150:
			var v: Vector3 = way * hero.lurch()
			hero.position += v * DT
			hero.travel = v
			hero.animate(DT, v.length() / 5.0)
			await process_frame
			if i < 60:
				low = minf(low, place("LeftToeBase").y)
				continue
			pace = Vector2(minf(pace.x, v.length()), maxf(pace.y, v.length()))
			for side: String in high:
				high[side] = maxf(high[side], place(side + "ToeBase").y - low)
			# La punta del pie bueno, en la primera mitad de su apoyo.
			var phase: float = hero.get("_undead").phase
			var toe: Vector3 = skeleton.global_transform * place("LeftToeBase")
			if phase > 0.06 and phase < 0.5:
				if before != Vector3.INF:
					slip += Vector2(toe.x - before.x, toe.z - before.z).length()
					steps += 1
				before = toe
			else:
				before = Vector3.INF
		var speed := slip / maxi(steps, 1) / DT
		check(steps > 10 and speed < 0.35, "el pie que pisa no patina yendo hacia %s (%.2f m/s)" % [way, speed])
		check(high["Left"] > 0.06 and high["Right"] < 0.04, "cojea: levanta un pie %.2f m y arrastra el otro (%.2f)" % [high["Left"], high["Right"]])
		check(pace.y > pace.x * 1.6, "avanza a tirones (%.1f a %.1f m/s)" % [pace.x, pace.y])
	hero.queue_free()


func _run() -> void:
	var ground: Vector3 = GameData.PLAYER_SPAWN
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	player.global_position = ground
	player.hurt.connect(func(amount: int): hurt += amount)
	await frames(5)
	archer = load("res://scripts/world/rival.gd").create("arquero", ground + Vector3(0, 0, -9.0), player)
	root.add_child(archer)
	await frames(3)

	var skeleton: Skeleton3D = archer.model().get("_skeleton")
	var body := skeleton.get_node_or_null("Ser") as MeshInstance3D
	check(body != null and body.visible, "lleva el cuerpo de esqueleto")
	check(not (skeleton.get_node("Cuerpo") as Node3D).visible and not (skeleton.get_node("Ojos") as Node3D).visible, "y no se ve el de persona")
	check(archer.model().weapon_node().has_method("draw_string") and archer.combat.is_drawn(), "con su arco en la mano")
	for i in body.skin.get_bind_count():
		if skeleton.find_bone(body.skin.get_bind_name(i)) == -1:
			check(false, "falta el hueso %s" % body.skin.get_bind_name(i))
	check(body.mesh.get_faces().size() / 3 < 70000, "aligerado (%d triángulos)" % (body.mesh.get_faces().size() / 3))

	# Quieto delante de él: avisa, dispara y da.
	var gap := await shot()
	check(gap > 0.35, "avisa con tiempo antes de soltar (%.2f s)" % gap)
	var from := away()
	await frames(60)
	check(hurt > 0, "da al que está quieto a %.1f m (%d)" % [from, hurt])

	# Andando en línea recta también puede dar; cambiando de rumbo al ver que fija el tiro, no.
	var missed := 0
	for i in 5:
		player.health = player.max_health()
		player.global_position = archer.global_position + Vector3(0, 0, 9.0)
		var before := hurt
		var side := 1.0 if i % 2 == 0 else -1.0
		var limit := 0.0
		while archer._swinging <= 0.0 and limit < 6.0:
			await process_frame
			limit += DT
		while archer._swinging > 0.12:
			await process_frame
		player.move_input = Vector2(side, 0)
		await frames(45)
		player.move_input = Vector2.ZERO
		await frames(10)
		missed += int(hurt == before)
	check(missed >= 4, "se esquiva apartándose cuando suelta (%d de 5)" % missed)

	# Encima de él: se aleja corriendo.
	player.health = player.max_health()
	archer._flee_wait = 0.0
	archer._rest = 1.0
	archer._swinging = 0.0
	archer.combat.interrupt()
	await frames(5)
	player.global_position = archer.global_position + Vector3(0, 0, 2.0)
	await frames(80)
	check(away() > 3.6, "si te echas encima, retrocede (queda a %.1f m)" % away())
	var looking: Vector3 = -(archer.get("_pivot") as Node3D).global_basis.z
	check(looking.dot((player.global_position - archer.global_position).normalized()) > 0.8, "sin darte la espalda")
	# Y no se va más allá de lo que persigue.
	check(archer.global_position.distance_to(archer.home) < 22.0, "sin irse del todo de su sitio")

	# Un golpe fuerte le quita el tiro.
	var waited := 0.0
	while archer.combat.pull() < 0.5 and waited < 8.0:
		await process_frame
		waited += DT
	check(archer.combat.pull() >= 0.5, "vuelve a tensar")
	archer.take_hit(5, true, Vector3.FORWARD, archer.center(), 2.4)
	await frames(6)
	check(archer.combat.pull() == 0.0 and arrows() == 0, "un golpe fuerte le corta el tiro")

	# Con una pantalla abierta destensa sin disparar.
	waited = 0.0
	player.health = player.max_health()
	while archer.combat.pull() < 0.9 and waited < 8.0:
		await process_frame
		waited += DT
	archer.calm = true
	await frames(40)
	check(waited < 8.0 and arrows() == 0 and archer.combat.is_drawn(), "con una pantalla abierta no suelta la flecha")
	archer.calm = false

	archer.take_hit(9999, false, Vector3.FORWARD, archer.center())
	await frames(90)
	check(archer.is_down() and archer.model().is_lying(), "se le puede derribar")
	watch(skeleton)
	await frames(3)
	check(place("Head").y < 0.4 and chest_way(skeleton).y < -0.7, "y cae de bruces")
	await undead()

	# El mismo modelo vuelve a ser una persona (lo hace WarmUp).
	var hero: Node3D = archer.model()
	hero.become("")
	check(skeleton.get_node_or_null("Ser") == null and (skeleton.get_node("Cuerpo") as Node3D).visible, "y el modelo puede volver a ser una persona")
	print("Arquero: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)
