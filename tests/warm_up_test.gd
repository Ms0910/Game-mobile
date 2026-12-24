extends SceneTree
## Preparación del mundo (WarmUp): se prueba todo el equipo, tira los efectos, no para el juego más de la cuenta y no deja nada.
## Ejecutar: godot --headless --path . --fixed-fps 60 -s res://tests/warm_up_test.gd

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: " + message)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.save_enabled = false
	game.reset_state()
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	check(not world.has_node("Calentar"), "sin pantalla no se prepara nada")
	var script: GDScript = load("res://scripts/world/warm_up.gd")
	var data: GDScript = load("res://scripts/game_data.gd")
	var worn := {}
	for outfit: Array in script._outfits():
		for slot: String in outfit[1]:
			worn[outfit[1][slot]] = slot
	for id: String in data.GEAR:
		check(worn.get(id, "") == data.GEAR[id]["slot"], "el maniquí se prueba «%s»" % id)
	var at: Vector3 = world.player.global_position
	var life: float = world.player.health
	var loot := get_nodes_in_group("botin").size()
	var warm: Node = script.new()
	world.add_child(warm)
	var stopped := 0
	var frames := 0
	while is_instance_valid(warm) and frames < 400:
		await process_frame
		frames += 1
		stopped += 1 if paused else 0
	check(stopped > 0, "el mundo espera mientras se prepara")
	check(not is_instance_valid(warm), "acaba (%d fotogramas)" % frames)
	check(not paused, "y el juego sigue")
	check(world.player.global_position.distance_to(at) < 0.1 and world.player.health == life, "el jugador no se ha movido ni le han dado")
	check(get_nodes_in_group("botin").size() == loot, "no deja botín suelto")
	var fresh := script.new() as Node
	world.add_child(fresh)
	for i in 12:
		await process_frame
	check(paused, "a medias, el juego está parado")
	fresh.free()
	check(not paused, "si se corta a medias, el juego sigue")
	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures else 0)
