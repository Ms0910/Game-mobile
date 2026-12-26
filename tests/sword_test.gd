extends SceneTree
## Agarre de la espada: en guardia y durante el combo, con los cuatro cuerpos, la hoja va por donde dice
## SwordMoves y las dos manos siguen en el mango.
##   godot --headless --path . --fixed-fps 60 -s res://tests/sword_test.gd

## Lo que se perdona: la hoja (grados), la mano izquierda (m y grados) y, seguidos, los fotogramas en los que rueda de
## un lado al otro del mango.
const BLADE := 16.0
const OFF := 0.03
const TURN := 30.0
const SLIP := 5
## El tronco no es una tabla: en guardia el pecho se mueve al menos esto (grados), en cada tajo la espalda se arquea o se
## ladea entre la cadera y el pecho al menos esto, y la cintura llega al golpe antes que la hoja (s).
const ALIVE := 8.0
const CURVE := 17.0
const FIRST := 0.012
## Distancia mínima de la hoja al centro de la cabeza (m).
const HEAD := 0.13

var failed := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func _run() -> void:
	# Si no, el autoguardado escribe en la partida de verdad.
	root.get_node("Game").save_enabled = false
	_fair()
	var hero := HeroModel.create()
	root.add_child(hero)
	for style in ["masculino", "femenino"]:
		for build in ["normal", "grande"]:
			hero.set_body(style)
			hero.set_build(build)
			hero.wear_gear({"armadura": "armadura", "arma": "espada"})
			await _body(hero, "%s %s" % [style, build])
	print("Agarre de la espada: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


## Cada cuerpo pega a su manera, pero elegir uno no da ventaja: cortan, encadenan y acaban a la vez.
func _fair() -> void:
	var one: Dictionary = SwordMoves.STYLES["masculino"]
	var other: Dictionary = SwordMoves.STYLES["femenino"]
	for move in ["tajo1", "tajo2", "tajo3"]:
		var a: Dictionary = one["moves"][move]
		var b: Dictionary = other["moves"][move]
		check(a["cut"] == b["cut"] and a["chain"] == b["chain"] and a["keys"][-1][0] == b["keys"][-1][0], "el %s dura lo mismo con los dos cuerpos" % move)
		check(a["axis"] != b["axis"], "y va por otro camino")


func _body(hero: HeroModel, who: String) -> void:
	var skeleton: Skeleton3D = hero.get("_skeleton")
	var combat := hero.combat()
	var hands := {}
	for key in ["RightHand", "LeftHand", "Head"]:
		var at := BoneAttachment3D.new()
		at.bone_name = "mixamorig_" + key
		skeleton.add_child(at)
		hands[key] = at
	combat.grab("sacar")
	for i in 60:
		hero.animate(1.0 / 60.0, 0.0)
		await process_frame
	check(combat.drawn and combat.move() == "guardia", "%s: saca la espada y se pone en guardia" % who)
	for side in ["Left", "Right"]:
		check(combat.hand_pose(side) == combat.sword_hand and HeroGestures.HANDS.has(combat.sword_hand), "%s: la mano %s rodea el mango" % [who, side])
	var worst := {"hoja": 0.0, "mano": 0.0, "resbala": 0, "cabeza": 1.0}
	var slip := 0
	# El primero, otra vez: manteniendo el ataque, el combo vuelve a empezar desde donde acaba.
	for move in ["guardia", "tajo1", "tajo2", "tajo3", "tajo1"]:
		if move != "guardia":
			combat.play(move)
		var data: Dictionary = combat.call("_data", move)
		var long: float = data.get("chain", 0.3)
		for i in ceili(long * 60.0):
			hero.animate(1.0 / 60.0, 0.0)
			await process_frame
			var here := skeleton.global_transform.affine_inverse()
			var right: Transform3D = (here * hands["RightHand"].global_transform).orthonormalized() * combat.holds["Right"]
			var left: Transform3D = (here * hands["LeftHand"].global_transform).orthonormalized() * combat.holds["Left"]
			worst["hoja"] = maxf(worst["hoja"], rad_to_deg(right.basis.y.angle_to(Basis(combat.get("_now")[1] as Quaternion).y)))
			var off := left.origin.distance_to(right * Vector3(0, -HeroCombat.SECOND_HAND, 0))
			worst["mano"] = maxf(worst["mano"], off)
			slip = slip + 1 if rad_to_deg(left.basis.y.angle_to(right.basis.y)) > TURN else 0
			worst["resbala"] = maxi(worst["resbala"], slip)
			var head: Vector3 = here * hands["Head"].global_position + Vector3(0, 0.09, 0.02)
			worst["cabeza"] = minf(worst["cabeza"], head.distance_to(Geometry3D.get_closest_point_to_segment(head, right * Vector3(0, 0.1, 0), right * Vector3(0, 1.17, 0))))
	check(worst["hoja"] < BLADE, "%s: la hoja va por donde debe (%.0f° como mucho)" % [who, worst["hoja"]])
	check(worst["mano"] < OFF, "%s: la izquierda no suelta el mango (%.1f cm como mucho)" % [who, worst["mano"] * 100.0])
	check(worst["resbala"] <= SLIP, "%s: la izquierda no se tuerce (%d fotogramas como mucho)" % [who, worst["resbala"]])
	await _loose(hero, skeleton, combat, who)
	check(worst["cabeza"] > HEAD, "%s: la hoja no toca la cabeza (%.0f cm)" % [who, worst["cabeza"] * 100.0])
	for key in hands:
		hands[key].queue_free()
	combat.reset()


## Lo que ha girado ese hueso desde su postura de reposo, en el esqueleto.
func _turned(skeleton: Skeleton3D, key: String) -> Basis:
	var bone := skeleton.find_bone("mixamorig_" + key)
	return skeleton.get_bone_global_pose(bone).basis.orthonormalized() * skeleton.get_bone_global_rest(bone).basis.orthonormalized().inverse()


## La fuerza sube por el cuerpo: la espalda hace curva, la cintura va delante de la hoja y en guardia no está quieto.
func _loose(hero: HeroModel, skeleton: Skeleton3D, combat: HeroCombat, who: String) -> void:
	combat.play("guardia")
	var seen: Array[Quaternion] = []
	for i in 270:
		hero.animate(1.0 / 60.0, 0.0)
		await skeleton.skeleton_updated
		if i > 60 and i % 6 == 0:
			seen.append(_turned(skeleton, "Spine2").get_rotation_quaternion())
	var alive := 0.0
	for a in seen:
		for b in seen:
			alive = maxf(alive, rad_to_deg(a.angle_to(b)))
	check(alive > ALIVE, "%s: en guardia el pecho no está quieto (%.0f°)" % [who, alive])
	for move in ["tajo1", "tajo2", "tajo3"]:
		combat.play(move)
		var data: Dictionary = combat.call("_data", move)
		var curve := 0.0
		# Cuándo va cada parte por la mitad del giro del tajo: se compara la cintura con lo que marca la clave de la hoja.
		var fastest := {"cintura": 0.0, "hoja": 0.0}
		var when := {"cintura": 0.0, "hoja": 0.0}
		var was := {}
		for i in ceili(float(data["chain"]) * 120.0):
			hero.animate(1.0 / 120.0, 0.0)
			await skeleton.skeleton_updated
			var up_hips := _turned(skeleton, "Hips").y
			curve = maxf(curve, rad_to_deg(up_hips.angle_to(_turned(skeleton, "Spine2").y)))
			var now := {"cintura": _turned(skeleton, "Spine").get_rotation_quaternion(), "hoja": combat.get("_now")[1] as Quaternion}
			for part: String in was:
				var speed: float = (was[part] as Quaternion).angle_to(now[part])
				if combat.time() > float(data["cut"][0]) - 0.06 and speed > fastest[part]:
					fastest[part] = speed
					when[part] = combat.time()
			was = now
		check(curve > CURVE, "%s: en el %s la espalda hace curva (%.0f°)" % [who, move, curve])
		var ahead: float = when["hoja"] - when["cintura"]
		check(ahead > FIRST, "%s: en el %s la cintura va delante de la hoja (%.0f ms)" % [who, move, ahead * 1000.0])
