extends SceneTree
## Pruebas de la lógica del juego, sin interfaz.
## Ejecutar: godot --headless --path . -s res://tests/run_tests.gd

const GameState := preload("res://scripts/game_state.gd")

var _failures := 0
var _checks := 0


func _init() -> void:
	test_number_format()
	test_tap_and_upgrades()
	test_costs_scale()
	test_golems_gather_and_purify()
	test_zone_completion_unlocks()
	test_fabrication()
	test_offline_progress()
	test_save_roundtrip()
	print("\n%d comprobaciones, %d fallos" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func new_game() -> Node:
	var game: Node = GameState.new()
	game.save_enabled = false
	return game


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALLO: " + message)


func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (esperado %s, obtenido %s)" % [message, str(expected), str(actual)])


func check_near(actual: float, expected: float, message: String, tolerance := 0.001) -> void:
	check(absf(actual - expected) <= tolerance, "%s (esperado %s, obtenido %s)" % [message, expected, actual])


func test_number_format() -> void:
	check_eq(NumberFormat.format(0), "0", "formato de 0")
	check_eq(NumberFormat.format(999.9), "999", "formato por debajo de mil")
	check_eq(NumberFormat.format(1500), "1.50K", "formato de miles")
	check_eq(NumberFormat.format(23_400_000), "23.4M", "formato de millones")
	check_eq(NumberFormat.format(512e9), "512B", "formato de miles de millones")
	check_eq(NumberFormat.format(999_999), "1.00M", "sin 1000K por redondeo")
	check_eq(NumberFormat.format(1e36), "1.00aa", "sufijos de letras")
	check_eq(NumberFormat.format_rate(0.5), "0.5", "tasa con decimal")
	check_eq(NumberFormat.format_rate(0.25), "0.25", "tasa con dos decimales")
	check_eq(NumberFormat.format_rate(12.5), "12.5", "tasa con un decimal")
	check_eq(NumberFormat.format_rate(3.0), "3", "tasa entera")
	check_eq(NumberFormat.format_duration(3725), "1 h 2 min", "duración en horas")


func test_tap_and_upgrades() -> void:
	var g := new_game()
	check_near(g.tap(), 1.0, "un toque da 1 espora")
	g.resources["esporas"] = 100.0
	check(g.buy_upgrade("dedos_verdes"), "se puede comprar Dedos verdes")
	check(not g.buy_upgrade("dedos_verdes"), "no se compra dos veces")
	check_near(g.get_tap_value(), 2.0, "Dedos verdes duplica el toque")
	check(not g.buy_upgrade("runas_purificacion"), "Runas requiere purificar el Claro")
	g.free()


func test_costs_scale() -> void:
	var g := new_game()
	check_near(g.get_mushroom_cost("champinon_lunar")["esporas"], 10.0, "coste inicial del champiñón")
	g.resources["esporas"] = 10.0
	check(g.buy_mushroom("champinon_lunar"), "se compra el primer champiñón")
	check_near(g.get_mushroom_cost("champinon_lunar")["esporas"], 12.0, "el coste crece (ceil 11.5)")
	check(not g.buy_mushroom("champinon_lunar"), "sin esporas no se compra")
	check(not g.buy_mushroom("seta_cantera"), "la seta requiere la Cantera")
	g.free()


func test_golems_gather_and_purify() -> void:
	var g := new_game()
	g.resources["esporas"] = 1000.0
	check(g.build_golem("musgo"), "se crea un gólem de musgo")
	check(g.build_golem("musgo"), "se crea un segundo gólem de musgo")
	check(not g.build_golem("piedra"), "el gólem de piedra está bloqueado")
	var rates: Dictionary = g.get_resource_rates()
	check_near(rates["musgo"], 0.5, "dos gólems recolectan 0.5 musgo/s")
	g.assign_purifying("musgo", 1)
	check_eq(g.get_golems_gathering("musgo"), 1, "uno recolecta y otro purifica")
	check_near(g.get_purify_rate(), 1.0, "purifica 1/s")
	g.assign_purifying("musgo", 99)
	check_eq(g.golems_purifying["musgo"], 2, "no se asignan más gólems de los que hay")
	g.assign_purifying("musgo", -99)
	check_eq(g.golems_purifying["musgo"], 0, "no baja de cero")
	g.free()


func test_zone_completion_unlocks() -> void:
	var g := new_game()
	g.golems["musgo"] = 10
	g.golems_purifying["musgo"] = 10
	var completed: Array = []
	g.zone_completed.connect(func(id): completed.append(id))
	g.simulate(14.0)
	check(not g.zones_completed["claro"], "el Claro aún no está purificado a los 140")
	g.simulate(1.5)
	check(g.zones_completed["claro"], "el Claro se purifica al llegar a 150")
	check_eq(completed, ["claro"], "se emite la señal de zona completada")
	check_near(g.resources["esencia"], 5.0, "recompensa de esencia")
	check(g.is_golem_unlocked("piedra"), "se desbloquea el gólem de piedra")
	check(g.is_mushroom_unlocked("seta_cantera"), "se desbloquea la seta de la cantera")
	check_eq(g.get_active_zone()["id"], "cantera", "la zona activa pasa a la Cantera")
	check_near(g.zone_progress["cantera"], 0.0, "el sobrante no pasa a la siguiente zona")
	g.free()


func test_fabrication() -> void:
	var g := new_game()
	check(not g.is_golem_unlocked("fungico"), "el gólem fúngico empieza bloqueado")
	g.upgrades["ritual_raiz"] = true
	check(g.is_golem_unlocked("fungico"), "el Ritual de la Raíz lo desbloquea")
	g.golems["fungico"] = 2
	g.simulate(10.0)
	check_eq(g.golems["musgo"], 1, "2 fúngicos fabrican 1 gólem de musgo en 10 s")
	check(not g.is_golem_assignable("fungico"), "el fúngico no se asigna")
	g.free()


func test_offline_progress() -> void:
	var g := new_game()
	g.mushrooms["champinon_lunar"] = 10
	var report: Dictionary = g.apply_offline_progress(100.0)
	check_near(report["gains"]["esporas"], 500.0, "10 champiñones en 100 s dan 500 esporas", 0.01)
	g.apply_offline_progress(99999999.0)
	check_near(g.resources["esporas"], 500.0 + 5.0 * GameState.MAX_OFFLINE_SECONDS, "el offline tiene un máximo", 1.0)
	check(not g.take_offline_report().is_empty(), "hay un resumen pendiente")
	check(g.take_offline_report().is_empty(), "el resumen solo se entrega una vez")
	g.free()


func test_save_roundtrip() -> void:
	var g := new_game()
	g.resources["esporas"] = 1234.5
	g.mushrooms["champinon_lunar"] = 7
	g.golems["musgo"] = 4
	g.golems_purifying["musgo"] = 3
	g.zones_completed["claro"] = true
	g.upgrades["dedos_verdes"] = true
	var json := JSON.stringify(g.to_save_dict())
	var loaded := new_game()
	var data: Dictionary = JSON.parse_string(json)
	data["resources"]["recurso_que_ya_no_existe"] = 5
	loaded.from_save_dict(data)
	check_near(loaded.resources["esporas"], 1234.5, "se cargan las esporas")
	check_eq(loaded.mushrooms["champinon_lunar"], 7, "se cargan los hongos como enteros")
	check_eq(typeof(loaded.golems["musgo"]), TYPE_INT, "los gólems se cargan como enteros")
	check_eq(loaded.golems_purifying["musgo"], 3, "se carga la asignación")
	check(loaded.zones_completed["claro"], "se cargan las zonas")
	check(loaded.upgrades["dedos_verdes"], "se cargan las mejoras")
	check(not loaded.resources.has("recurso_que_ya_no_existe"), "se ignoran claves desconocidas")
	g.free()
	loaded.free()
