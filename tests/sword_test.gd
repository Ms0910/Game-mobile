extends SceneTree
## Agarre de la espada: en guardia y durante el combo, con los cuatro cuerpos, la hoja va por donde dice
## HeroCombat.MOVES y las dos manos siguen en el mango.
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
## Molinete: lo más cerca que pasa la hoja del cuerpo y del suelo, y lo más que cambia la punta en un fotograma (m; a 60 por
## segundo, los 0,32 de fluid_test, que va a 74, serían 0,49).
const CLEAR := 0.2
const JUMP := 0.45
## Distancia mínima de la hoja al centro de la cabeza (m).
const HEAD := 0.13

var failed := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func _run() -> void:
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
	for move in ["guardia", "tajo1", "tajo2", "tajo3"]:
		if move != "guardia":
			combat.play(move)
		var data: Dictionary = HeroCombat.MOVES[move]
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
	await _whirl(hero, skeleton, combat, who)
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
		var data: Dictionary = HeroCombat.MOVES[move]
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


## El molinete: sale solo al acabar el combo, da la vuelta sin tocar el cuerpo ni el suelo y vuelve a la guardia con las dos
## manos. Si se ataca a media vuelta, la espada ya está en su sitio cuando corta.
func _whirl(hero: HeroModel, skeleton: Skeleton3D, combat: HeroCombat, who: String) -> void:
	for cut in [false, true]:
		combat.play("tajo3")
		var near := 9.0
		var jump := 0.0
		var turned := false
		var astray := 0.0
		var tips: Array[Vector3] = []
		for i in 110:
			hero.animate(1.0 / 60.0, 0.0)
			await process_frame
			var weapon := skeleton.global_transform.affine_inverse() * hero.weapon_node().global_transform
			var tip := weapon * Vector3(0, 1.1, 0)
			tips.append(tip)
			if tips.size() > 3:
				jump = maxf(jump, (tips[-1] - tips[-2] * 2.0 + tips[-3]).length())
			if combat.is_whirling():
				turned = true
				near = minf(near, tip.y)
				for key in ["Head", "Hips", "Spine2", "RightLeg"]:
					var at := skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin
					near = minf(near, at.distance_to(Geometry3D.get_closest_point_to_segment(at, weapon * Vector3(0, 0.12, 0), tip)))
				if cut and combat.time() > 0.25:
					combat.play("tajo1")
			if combat.cutting and combat.move() == "tajo1":
				astray = maxf(astray, rad_to_deg(weapon.basis.y.angle_to(Basis(combat.get("_now")[1] as Quaternion).y)))
		if cut:
			check(turned and astray < BLADE + 4.0, "%s: atacar a medio molinete corta bien (%.0f°)" % [who, astray])
		else:
			check(turned and combat.move() == "guardia" and float(combat.get("_second")) == 1.0, "%s: el molinete sale solo y vuelve a la guardia" % who)
			check(near > CLEAR, "%s: el molinete no roza el cuerpo ni el suelo (%.0f cm)" % [who, near * 100.0])
		check(jump < JUMP, "%s: el molinete no da saltos (%.0f cm)" % [who, jump * 100.0])
