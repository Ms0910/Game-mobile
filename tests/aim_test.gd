extends SceneTree
## Prueba del cuerpo al atacar (HeroStride). Con el arco y la varita: apuntando y andando hacia cualquier lado, los pies que pisan no
## resbalan, siempre hay uno en el suelo y se sigue apuntando; al girar en el sitio, los pies se recolocan.
## Con la varita, además, los toques encadenan los cuatro hechizos, cada uno sale apuntando al blanco y luego se queda en guardia; ni la
## muñeca ni los codos dan saltos, parado o andando.
## Con la espada, encadenando tajos hacia cualquier lado y embistiendo, los pies tampoco resbalan.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/aim_test.gd
## Cada complexión hace los hechizos a su manera, pero en los mismos tiempos.
## Al final se puede pedir solo un cuerpo, y solo un arma, para correr varios a la vez: «-- masculino» o «-- femenino grande varita».

const WEAPONS := ["arco_iniciado", "varita_iniciado"]
const WAYS := {"adelante": Vector2(0, -1), "atrás": Vector2(0, 1), "a la izquierda": Vector2(-1, 0), "a la derecha": Vector2(1, 0),
	"en diagonal": Vector2(-0.707, -0.707)}
## Lo más que puede resbalar de media un pie apoyado (m/s; se anda a 2,25), y a qué altura (m) está apoyada la punta.
const SLIP := 0.35
const DOWN := 0.05
const LIFTED := 0.09
## Con la varita: lo más que se va la cabeza del blanco (grados) y lo menos que se acercan las manos a la cadera (m, en el
## esqueleto): no se llevan a la cintura.
const HEAD_OFF := 25.0
const WAIST := 0.38
## Con la varita, lo más que cambian los brazos en un fotograma, parado y andando: cargando, la varita (grados) y los codos
## (m, en el esqueleto); lanzando, el giro de la muñeca (grados) y los codos. Más es que algo se ha volteado.
const CHARGE_JUMP := Vector2(10.0, 0.07)
const CAST_JUMP := Vector2(90.0, 0.19)

var _failures := 0
var _checks := 0
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D


func _initialize() -> void:
	var game := root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: " + message)


func frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func wear(id: String) -> void:
	var game := root.get_node("Game")
	for item in game.equipment.bag("arma"):
		if item["id"] == id:
			game.equip_item(item["uid"])
			return


func hook(bone: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	at.bone_name = "mixamorig_" + bone
	(player.model().get("_skeleton") as Skeleton3D).add_child(at)
	return at


func _run() -> void:
	await frames(10)
	var hero: AdultModel = player.model()
	var only := OS.get_cmdline_user_args()
	var arm := only[2] if only.size() > 2 else ""
	_check_styles()
	for body: String in AdultModel.BODIES:
		if not only.is_empty() and only[0] != body:
			continue
		for build: String in AdultModel.BODIES[body]:
			if only.size() > 1 and only[1] != build:
				continue
			hero.set_body(body)
			hero.set_build(build)
			for weapon: String in WEAPONS:
				if arm != "" and not weapon.begins_with(arm):
					continue
				wear(weapon)
				await _check_body("%s %s con %s" % [body, build, weapon.get_slice("_", 0)])
			if arm in ["", "varita"]:
				check(hero.combat().wand == WandMoves.STYLES[body], "%s %s lleva la varita a su manera" % [body, build])
				await _check_spells("%s %s" % [body, build])
				await _check_arms("%s %s" % [body, build])
			if arm in ["", "espada"]:
				wear("espada_iniciado")
				await _check_sword("%s %s con espada" % [body, build])
	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


## Elegir cuerpo no da ventaja: el hechizo sale, se encadena y acaba a la vez, aunque el gesto sea otro.
func _check_styles() -> void:
	var one: Dictionary = WandMoves.STYLES["masculino"]["moves"]
	var other: Dictionary = WandMoves.STYLES["femenino"]["moves"]
	check(one.keys() == other.keys(), "las dos complexiones tienen los mismos movimientos de varita")
	for move: String in one:
		for when in ["fire", "chain", "hold"]:
			check(one[move].get(when) == other[move].get(when), "«%s» tiene el mismo «%s» en las dos complexiones" % [move, when])
		check(one[move]["keys"][-1][0] == other[move]["keys"][-1][0], "«%s» dura lo mismo en las dos complexiones" % move)
		check(one[move]["keys"] != other[move]["keys"], "«%s» es distinto en cada complexión" % move)
		for style: String in WandMoves.STYLES:
			check(WandMoves.STYLES[style]["free"].has(move), "«%s» dice dónde va la otra mano (%s)" % [move, style])


func _check_body(who: String) -> void:
	player.global_position = Vector3.ZERO
	player.combat.aim = Vector3(0, 1.5, -40)
	await frames(5)
	var toes := [hook("LeftToeBase"), hook("RightToeBase")]
	var combat: HeroCombat = player.model().combat()
	player.combat.press()
	await frames(75)
	var archer := combat.kind == "arco"
	check(combat.is_striding() and (combat.pull >= 1.0 or not archer), "%s prepara el disparo" % who)
	for way: String in WAYS:
		player.move_input = WAYS[way]
		await frames(20)
		var slip := 0.0
		var steps := 0
		var floating := 0
		var turned := 0.0
		var last := [toes[0].global_position, toes[1].global_position]
		for i in 60:
			await frames(1)
			var low := INF
			for foot in 2:
				var at: Vector3 = toes[foot].global_position
				low = minf(low, at.y)
				if at.y < DOWN and last[foot].y < DOWN:
					slip += Vector2(at.x - last[foot].x, at.z - last[foot].z).length() * 60.0
					steps += 1
				last[foot] = at
			floating += 1 if low > LIFTED else 0
			var to: Vector3 = player.combat.aim - player.global_position
			if not archer:
				# El modelo mira a -Z.
				var ahead: Vector3 = -player.model().global_basis.z
				turned = maxf(turned, absf(rad_to_deg(Vector2(ahead.x, ahead.z).angle_to(Vector2(to.x, to.z)))))
				continue
			# La flecha va de la cuerda a la empuñadura.
			var bow: Node3D = player.model().weapon_node()
			var arrow: Vector3 = bow.global_transform * Vector3(0, HeroCombat.REST, 0) - bow.global_transform * (AdultModel.HANDLE["arco"].affine_inverse() * combat.nock)
			turned = maxf(turned, rad_to_deg(arrow.angle_to(player.combat.aim - bow.global_position)))
		check(steps > 40 and slip / maxf(steps, 1.0) < SLIP, "%s, andando %s, no resbala (%.2f m/s)" % [who, way, slip / maxf(steps, 1.0)])
		check(floating == 0, "%s, andando %s, tiene siempre un pie en el suelo (%d fotogramas sin él)" % [who, way, floating])
		check(turned < 12.0, "%s, andando %s, sigue apuntando (%.0f°)" % [who, way, turned])
	player.move_input = Vector2.ZERO
	await frames(60)
	var feet := [toes[0].global_position, toes[1].global_position]
	await frames(20)
	check(feet[0].distance_to(toes[0].global_position) + feet[1].distance_to(toes[1].global_position) < 0.02, "%s, parado, deja los pies quietos" % who)
	player.combat.aim = player.global_position + Vector3(40, 1.5, 0)
	await frames(70)
	check(feet[0].distance_to(toes[0].global_position) > 0.1 or feet[1].distance_to(toes[1].global_position) > 0.1, "%s, al girar, recoloca los pies" % who)
	player.combat.release()
	# Con la varita se queda un rato en guardia.
	await frames(100 if archer else 110 + int(WandMoves.READY * 60.0))
	check(combat.stride.weight == 0.0 and not player.combat.is_attacking(), "%s, tras el disparo, vuelve a los clips" % who)
	for toe: Node in toes:
		toe.queue_free()


## Los hechizos de la varita, que ya lleva puesta.
func _check_spells(who: String) -> void:
	player.global_position = Vector3.ZERO
	player.combat.aim = Vector3(0, 1.5, -40)
	await frames(5)
	var combat: HeroCombat = player.model().combat()
	# FighterCombat también usa Game.
	var wand_tip: float = load("res://scripts/world/fighter_combat.gd").WAND_TIP
	var shots := []
	var note := func() -> void:
		var wand: Node3D = player.model().weapon_node()
		var tip: Vector3 = wand.global_transform * Vector3(0, wand_tip, 0)
		shots.append([combat.move(), rad_to_deg(wand.global_basis.y.angle_to(player.combat.aim - tip))])
	combat.fired.connect(note)
	player.model().get("_gestures").restless = false
	var parts := {"Head": hook("Head"), "Hips": hook("Hips"), "LeftHand": hook("LeftHand"), "RightHand": hook("RightHand")}
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	var level := skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_Head")).basis.orthonormalized().inverse()
	var seen := {"head": 0.0, "waist": INF}
	var watch := func() -> void:
		var here := skeleton.global_transform.affine_inverse()
		var look: Vector3 = (here * parts["Head"].global_transform).basis.orthonormalized() * level * Vector3.BACK
		seen["head"] = maxf(seen["head"], absf(rad_to_deg(atan2(look.x, look.z))))
		for hand in ["LeftHand", "RightHand"]:
			seen["waist"] = minf(seen["waist"], (here * parts[hand].global_position).distance_to(here * parts["Hips"].global_position))
	# Ya en guardia: al sacarla, las manos suben desde los muslos.
	player.combat.press()
	await frames(30)
	player.combat.release()
	await frames(60)
	shots.clear()
	for i in WandMoves.SPELLS.size():
		player.combat.press()
		player.combat.release()
		# Pulsa otra vez en cuanto sale el hechizo.
		for wait in 60:
			await frames(1)
			watch.call()
			if shots.size() > i:
				break
	check(shots.map(func(shot: Array) -> String: return shot[0]) == WandMoves.SPELLS, "%s: cuatro toques, cuatro hechizos distintos (%s)" % [who, shots])
	for i in 70:
		await frames(1)
		watch.call()
	check(combat.move() == "duelo" and not player.combat.is_attacking(), "%s se queda en guardia tras los hechizos" % who)
	player.combat.press()
	await frames(70)
	check(combat.move() == "cargar", "%s carga al mantener" % who)
	player.combat.release()
	for i in 30:
		await frames(1)
		watch.call()
	check(not shots.is_empty() and shots[-1][0] == "lanzar", "%s lanza lo cargado al soltar" % who)
	for shot: Array in shots:
		check(shot[1] < 25.0, "%s: con «%s» la varita apunta al blanco (%.0f°)" % [who, shot[0], shot[1]])
	await frames(50)
	check(combat.move() == "duelo", "%s vuelve a la guardia" % who)
	player.move_input = Vector2(0, -1)
	await frames(20)
	check(combat.move() == "", "%s deja la guardia al echar a andar" % who)
	player.move_input = Vector2.ZERO
	combat.fired.disconnect(note)
	check(seen["head"] < HEAD_OFF, "%s no pierde de vista el blanco al girar el cuerpo (%.0f°)" % [who, seen["head"]])
	check(seen["waist"] > WAIST, "%s no se lleva las manos a la cintura (%.2f m)" % [who, seen["waist"]])
	player.model().get("_gestures").restless = true
	for part: Node in parts.values():
		part.queue_free()
	await frames(40)


## Los brazos no dan saltos al cargar y lanzar, parado y andando hacia cualquier lado.
func _check_arms(who: String) -> void:
	player.global_position = Vector3.ZERO
	await frames(5)
	var combat: HeroCombat = player.model().combat()
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	var parts := {}
	for part in ["RightForeArm", "RightHand", "LeftForeArm"]:
		parts[part] = hook(part)
	var rest := skeleton.get_bone_rest(skeleton.find_bone("mixamorig_RightHand")).basis.get_rotation_quaternion()
	# [dirección de la varita, codo derecho, codo izquierdo, giro de la muñeca], en el esqueleto.
	var read := func() -> Array:
		var here := skeleton.global_transform.affine_inverse()
		var fore: Transform3D = here * parts["RightForeArm"].global_transform
		var hand: Transform3D = here * parts["RightHand"].global_transform
		var q := (fore.basis.get_rotation_quaternion() * rest).inverse() * hand.basis.get_rotation_quaternion()
		return [(here.basis * player.model().weapon_node().global_basis.y).normalized(), fore.origin, (here * parts["LeftForeArm"].global_transform).origin,
				2.0 * atan2(q.y, q.w)]
	var ways := {"parado": Vector2.ZERO}
	ways.merge(WAYS)
	for way: String in ways:
		var charge := Vector2.ZERO
		var cast := Vector2.ZERO
		player.combat.aim = player.global_position + Vector3(0, 1.5, -40)
		player.move_input = ways[way]
		# Primero lo cargado, que se queda andando con la varita en alto, y luego los cuatro toques.
		for shot in 1 + WandMoves.SPELLS.size():
			player.combat.press()
			if shot > 0:
				player.combat.release()
			var last := []
			for i in 130 if shot == 0 else 32:
				if shot == 0 and i == 95:
					player.combat.release()
				await frames(1)
				var now: Array = read.call()
				if not last.is_empty() and combat.is_busy():
					var elbows := maxf(now[1].distance_to(last[1]), now[2].distance_to(last[2]))
					if combat.move() == "cargar" and combat.time() > 0.5:
						charge = charge.max(Vector2(rad_to_deg(now[0].angle_to(last[0])), elbows))
					elif combat.move() in WandMoves.CASTS:
						cast = cast.max(Vector2(absf(rad_to_deg(angle_difference(last[3], now[3]))), elbows))
				last = now
		check(charge.x < CHARGE_JUMP.x and charge.y < CHARGE_JUMP.y, "%s, cargando %s, lleva el brazo sin saltos (varita %.0f°, codo %.2f m)" % [who, way, charge.x, charge.y])
		check(cast.x < CAST_JUMP.x and cast.y < CAST_JUMP.y, "%s, lanzando %s, no se le voltean la muñeca ni los codos (%.0f°, %.2f m)" % [who, way, cast.x, cast.y])
	player.move_input = Vector2.ZERO
	for part: Node in parts.values():
		part.queue_free()
	await frames(40)


func _check_sword(who: String) -> void:
	player.global_position = Vector3.ZERO
	player.combat.aim = Vector3(0, 1.5, -40)
	await frames(5)
	var combat: HeroCombat = player.model().combat()
	# El primer toque la saca.
	player.combat.press()
	player.combat.release()
	await frames(110)
	check(combat.move() == "guardia" and combat.stride.weight == 1.0, "%s: en guardia, los pies están plantados" % who)
	player.combat.press()
	for way: String in WAYS:
		player.move_input = WAYS[way]
		await frames(20)
		var feet := await _watch(70)
		check(feet[0] < SLIP, "%s, atacando %s, no resbala (%.2f m/s)" % [who, way, feet[0]])
		check(feet[1] == 0, "%s, atacando %s, tiene siempre un pie en el suelo (%d fotogramas sin él)" % [who, way, feet[1]])
	player.combat.release()
	player.move_input = Vector2.ZERO
	await frames(90)
	player.combat.press()
	player.combat.release()
	await frames(2)
	var toe := hook("LeftToeBase")
	await frames(1)
	var ahead := toe.global_position
	player.push(Vector3(0, 0, -7))
	var feet := await _watch(50)
	check(feet[0] < SLIP, "%s, al embestir, no resbala (%.2f m/s)" % [who, feet[0]])
	check(ahead.z - toe.global_position.z > 0.6, "%s, al embestir, adelanta el pie" % who)
	await frames(40)
	player.move_input = Vector2(0, -1)
	await frames(40)
	check(combat.stride.weight == 0.0, "%s, al correr en guardia, vuelve a los clips" % who)
	player.move_input = Vector2.ZERO
	await frames(20)
	toe.queue_free()


## Mira los pies tantos fotogramas: lo que resbalan de media los apoyados (m/s) y cuántos pasa sin ninguno en el suelo.
## Los mira con el esqueleto recién calculado, como se dibuja: en una embestida la velocidad cambia de golpe, y un fotograma
## antes el cuerpo ya se ha movido y los pies aún no.
func _watch(count: int) -> Array:
	var slip := 0.0
	var steps := 0
	var floating := 0
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	var last := []
	for i in count:
		await physics_frame
		await skeleton.skeleton_updated
		var now := []
		for side in ["Left", "Right"]:
			now.append(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_%sToeBase" % side)).origin)
		if last.is_empty():
			last = now
		var low := INF
		for foot in 2:
			var at: Vector3 = now[foot]
			low = minf(low, at.y)
			if at.y < DOWN and last[foot].y < DOWN:
				slip += Vector2(at.x - last[foot].x, at.z - last[foot].z).length() * 60.0
				steps += 1
		last = now
		floating += 1 if low > LIFTED else 0
	return [slip / steps if steps > 0 else INF, floating]
