extends SceneTree
## La carrera (HeroRun) de los cuatro cuerpos: el pie que pisa no patina ni se hunde, corra lo que corra; el tronco va
## derecho y suelto; cada uno corre a su manera; y arrancar, girar y parar no dan tirones.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/stride_test.gd

const SPEEDS := [3.4, 5.0, 6.5]
## Lo más que patina el pie que pisa, en partes de la velocidad, y lo más que se hunde la punta (m).
const SLIP := 0.06
const SINK := 0.012
## Inclinación del tronco respecto a estar de pie (grados).
const LEAN := Vector2(3.0, 18.0)
## Soltura: lo menos que se mueven, en un ciclo, el codo y la muñeca, y lo más que se mueve la cabeza (grados).
const LOOSE := {"LeftForeArm": 28.0, "LeftHand": 14.0}
const HEAD_MOST := 16.0
## Lo más que cambia en un fotograma lo que se mueven manos y rodillas (m, en el esqueleto).
const JUMP := {"manos": 0.08, "rodillas": 0.07}
## Lo más que se separan los pies, de lado, atacando o bloqueando en marcha con la espada (m, en el esqueleto).
const APART := 0.21
## Y lo que se separan las rodillas: ni se cruzan ni va patizambo (con los pasos anchos llegaban a 0,61).
const KNEES := Vector2(0.04, 0.45)

var failed := 0
var stage: Node3D
## Sin tipo: Player usa Game, que aún no existe al compilar esto.
var player: Node3D


func _initialize() -> void:
	root.get_node("Game").save_enabled = false
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("  ok  " if ok else "  FALLO  ", what)
	failed += 0 if ok else 1


func _run() -> void:
	var rhythms := {}
	stage = Node3D.new()
	stage.scale = Vector3.ONE * 1.45
	root.add_child(stage)
	var hero: Node3D = load("res://scripts/world/hero_model.gd").create()
	stage.add_child(hero)
	player = load("res://scripts/world/player.gd").new()
	root.add_child(player)
	for body in ["masculino", "femenino"]:
		for build in ["normal", "grande"]:
			var who := "%s %s" % [body, build]
			for model: Node3D in [hero, player.model()]:
				model.set_body(body)
				model.set_build(build)
			for speed: float in SPEEDS:
				rhythms[[who, speed]] = await _pace(who, hero, speed)
			check(rhythms[[who, 6.5]] < rhythms[[who, 3.4]], "%s: más deprisa, más ritmo" % who)
			await _change(who)
			await _narrow(who)
	var own := {}
	for key: Array in rhythms:
		if key[1] == 5.0:
			own[snappedf(rhythms[key], 0.01)] = true
	check(own.size() == 4, "cada cuerpo tiene su ritmo (%s)" % str(own.keys()))
	print("Carrera: ", "todo bien" if failed == 0 else "%d fallos" % failed)
	quit(1 if failed > 0 else 0)


## Corre recto a esa velocidad. Devuelve lo que dura un ciclo.
func _pace(who: String, hero: Node3D, speed: float) -> float:
	var skeleton: Skeleton3D = hero.get("_skeleton")
	var run: Node = skeleton.get_node("Carrera")
	var at := func(key: String) -> Vector3: return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin
	var floor_y := (skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_LeftToeBase")).origin).y
	var rest := _lean(skeleton, true)
	var slip := 0.0
	var low := 1.0
	var lean := Vector2(90, -90)
	var bends := {"LeftForeArm": [], "LeftHand": [], "Head": []}
	var last := {}
	var cycles := 0
	var first := -1
	var latest := 0
	var was := 0.0
	for i in 150:
		stage.position.z -= speed / 60.0
		hero.travel = Vector3(0, 0, -speed)
		hero.animate(1.0 / 60.0, speed / 5.0)
		await skeleton.skeleton_updated
		if i < 40:
			continue
		if run.phase < was:
			if first < 0:
				first = i
			else:
				cycles += 1
			latest = i
		was = run.phase
		for side in ["Left", "Right"]:
			var p: float = fposmod(run.phase + (0.0 if side == "Left" else 0.5), 1.0) / run.get("_stance")
			var toe: Vector3 = at.call(side + "ToeBase")
			low = minf(low, toe.y - floor_y)
			var on := p > 0.25 and p < 0.95
			if on and last.has(side):
				slip = maxf(slip, Vector2(toe.x - last[side].x, toe.z - last[side].z).length() * 60.0 / speed)
			if on:
				last[side] = toe
			else:
				last.erase(side)
		for key: String in bends:
			var bone := skeleton.find_bone("mixamorig_" + key)
			# La cabeza, respecto al frente; el codo y la muñeca, respecto al hueso del que salen.
			bends[key].append(skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion() if key == "Head" else skeleton.get_bone_pose_rotation(bone))
		var now := _lean(skeleton, false) - rest
		lean = Vector2(minf(lean.x, now), maxf(lean.y, now))
	check(slip < SLIP, "%s a %.1f m/s: el pie que pisa no patina (%.1f %% de la velocidad)" % [who, speed, slip * 100.0])
	check(low > -SINK, "%s a %.1f m/s: los pies no se hunden (%.1f cm)" % [who, speed, low * 100.0])
	check(lean.x > LEAN.x and lean.y < LEAN.y, "%s a %.1f m/s: tronco derecho (%.0f° a %.0f°)" % [who, speed, lean.x, lean.y])
	for key: String in LOOSE:
		var most := _range(bends[key])
		check(most > LOOSE[key], "%s a %.1f m/s: %s va suelto (%.0f°)" % [who, speed, key, most])
	check(_range(bends["Head"]) < HEAD_MOST, "%s a %.1f m/s: la cabeza no se bambolea (%.0f°)" % [who, speed, _range(bends["Head"])])
	return float(latest - first) / 60.0 / maxi(cycles, 1)


## Lo más que se separan dos de esos giros, en grados.
func _range(turns: Array) -> float:
	var most := 0.0
	for i in turns.size():
		for j in range(i + 1, turns.size()):
			most = maxf(most, rad_to_deg((turns[i] as Quaternion).angle_to(turns[j])))
	return most


## De la cadera al cuello, en grados hacia delante.
func _lean(skeleton: Skeleton3D, rest: bool) -> float:
	var at := func(key: String) -> Vector3:
		var bone := skeleton.find_bone("mixamorig_" + key)
		return (skeleton.get_bone_global_rest(bone) if rest else skeleton.get_bone_global_pose(bone)).origin
	var up: Vector3 = at.call("Neck") - at.call("Hips")
	return rad_to_deg(atan2(up.z, up.y))


## Con la espada, atacando y bloqueando en marcha no va con los pies abiertos.
func _narrow(who: String) -> void:
	var game := root.get_node("Game")
	for item in game.equipment.bag("arma"):
		if item["id"] == "espada_iniciado":
			game.equip_item(item["uid"])
			break
	player.combat.aim = Vector3(0, 1.4, -4000)
	if not player.combat.is_drawn():
		player.combat.toggle()
	player.move_input = Vector2(0, -1)
	for i in 100:
		await process_frame
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	for how in ["atacando", "bloqueando"]:
		if how == "atacando":
			player.combat.press()
		else:
			player.combat.release()
			player.combat.guard(true)
		var most := 0.0
		var knees := Vector2(9, -9)
		for i in 110:
			await skeleton.skeleton_updated
			var at := func(key: String) -> float: return skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin.x
			if i > 30:
				most = maxf(most, absf(at.call("LeftFoot") - at.call("RightFoot")))
				var gap: float = at.call("LeftLeg") - at.call("RightLeg")
				knees = Vector2(minf(knees.x, gap), maxf(knees.y, gap))
		check(most < APART, "%s: %s en marcha, los pies no se abren (%.0f cm)" % [who, how, most * 100.0])
		check(knees.x > KNEES.x and knees.y < KNEES.y, "%s: ni las rodillas (%.0f a %.0f cm)" % [who, knees.x * 100.0, knees.y * 100.0])
	player.combat.guard(false)
	player.move_input = Vector2.ZERO
	game.equipment.unequip("arma")
	game.equipment_changed.emit()


## Con el jugador de verdad: arranca, gira, da media vuelta y para.
func _change(who: String) -> void:
	player.global_position = Vector3.ZERO
	player.move_input = Vector2.ZERO
	for i in 40:
		await process_frame
	var skeleton: Skeleton3D = player.model().get("_skeleton")
	var seen := []
	for part: Array in [[Vector2(0, -1), 50], [Vector2(1, 0), 40], [Vector2(-1, 0), 45], [Vector2.ZERO, 40], [Vector2(0, 1), 40], [Vector2.ZERO, 40]]:
		player.move_input = part[0]
		for i in part[1]:
			await process_frame
			await skeleton.skeleton_updated
			var at := func(key: String) -> Vector3: return skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + key)).origin
			seen.append({"manos": [at.call("LeftHand"), at.call("RightHand")], "rodillas": [at.call("LeftLeg"), at.call("RightLeg")]})
	for key: String in JUMP:
		var worst := 0.0
		for i in range(1, seen.size() - 1):
			for j in 2:
				worst = maxf(worst, (seen[i + 1][key][j] - seen[i][key][j] * 2.0 + seen[i - 1][key][j]).length())
		check(worst < JUMP[key], "%s: arranca, gira y para sin tirones de %s (%.0f cm como mucho)" % [who, key, worst * 100.0])
