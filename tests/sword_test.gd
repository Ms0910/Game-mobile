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
	check(worst["cabeza"] > HEAD, "%s: la hoja no toca la cabeza (%.0f cm)" % [who, worst["cabeza"] * 100.0])
	for key in hands:
		hands[key].queue_free()
	combat.reset()
