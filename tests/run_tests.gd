extends SceneTree
## Pruebas de la lógica del juego, sin pantalla.
## Ejecutar: godot --headless --path . -s res://tests/run_tests.gd

const GameState := preload("res://scripts/game_state.gd")

var _failures := 0
var _checks := 0


func _init() -> void:
	test_number_format()
	test_carry()
	test_altar()
	test_pads()
	test_repeatable_pad()
	test_upgrades()
	test_offline_progress()
	test_save_roundtrip()
	test_character_profile()
	test_create_character()
	test_save_migration_v2()
	test_save_files()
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
	check_eq(NumberFormat.format(999_999), "1.00M", "sin 1000K por redondeo")
	check_eq(NumberFormat.format(1e36), "1.00aa", "sufijos de letras")
	check_eq(NumberFormat.format_rate(0.25), "0.25", "tasa con dos decimales")
	check_eq(NumberFormat.format_duration(3725), "1 h 2 min", "duración en horas")


func test_carry() -> void:
	var g := new_game()
	check_eq(g.carry_capacity(), GameData.PLAYER_CAPACITY, "capacidad inicial")
	for i in GameData.PLAYER_CAPACITY:
		check(g.add_carried(0), "cabe la espora %d" % i)
	check(not g.add_carried(0), "no cabe más cuando está lleno")
	check_eq(g.pop_carried(), 0, "se saca la espora de arriba")
	g.carried.clear()
	check_eq(g.pop_carried(), -1, "sin carga devuelve -1")
	g.free()


func test_altar() -> void:
	var g := new_game()
	g.deposit_at_altar(0)
	g.deposit_at_altar(1)
	check_eq(g.process_altar(GameData.ALTAR_PROCESS_TIME * 0.5), 0, "aún no termina la primera")
	check_eq(g.process_altar(GameData.ALTAR_PROCESS_TIME * 2.0), 2, "procesa las dos")
	check_near(g.altar_pile, 4.0, "verde (1) + azul (3) = 4 de esencia")
	check_near(g.collect_pile(), 4.0, "se recoge el montón")
	check_near(g.esencia, 4.0, "la esencia pasa al jugador")
	check_near(g.altar_pile, 0.0, "el montón queda vacío")
	g.free()


func test_pads() -> void:
	var g := new_game()
	check(g.is_pad_visible("herbolaria"), "la Herbolaria se ve desde el inicio")
	check(not g.is_pad_visible("purificar"), "Purificar requiere la Herbolaria")
	check(not g.is_patch_unlocked("bosquecillo"), "el bosquecillo empieza bloqueado")
	g.esencia = 5.0
	check(not g.pay_into_pad("herbolaria", 10.0), "con 5 de esencia no se completa")
	check_near(g.esencia, 0.0, "se paga lo que se tiene")
	check_near(g.pad_remaining("herbolaria"), 15.0, "quedan 15 por pagar")
	g.esencia = 100.0
	var completed: Array = []
	g.pad_completed.connect(func(id): completed.append(id))
	check(not g.pay_into_pad("herbolaria", 0.1), "se paga poco a poco")
	check(g.pay_into_pad("herbolaria", 10.0), "se completa la Herbolaria")
	check_eq(completed, ["herbolaria"], "se emite la señal")
	check_near(g.esencia, 85.0, "solo se pagan los 15 que faltaban")
	check(not g.is_pad_visible("herbolaria"), "el círculo desaparece al completarlo")
	check(g.is_pad_visible("purificar"), "aparece Purificar")
	check(g.is_pad_visible("invocacion"), "aparece Invocar gólem")
	g.esencia = 1000.0
	g.pay_into_pad("purificar", 10.0)
	check(g.is_patch_unlocked("bosquecillo"), "Purificar desbloquea el bosquecillo")
	check(g.is_pad_visible("gruta"), "aparece la Gruta (próximamente)")
	var before: float = g.esencia
	check(not g.pay_into_pad("gruta", 10.0), "la Gruta no se puede pagar todavía")
	check_near(g.esencia, before, "no se cobra por la Gruta")
	g.free()


func test_repeatable_pad() -> void:
	var g := new_game()
	g.pads_done["herbolaria"] = 1
	g.esencia = 100000.0
	check_near(g.pad_cost("invocacion"), 40.0, "el primer gólem cuesta 40")
	g.pay_into_pad("invocacion", 10.0)
	check_eq(g.golem_count(), 1, "se invoca un gólem")
	check_near(g.pad_cost("invocacion"), 68.0, "el segundo cuesta más (40 × 1.7)")
	for i in 10:
		g.pay_into_pad("invocacion", 10.0)
	check_eq(g.golem_count(), GameData.PADS["invocacion"]["max"], "no pasa del máximo de gólems")
	check(not g.is_pad_visible("invocacion"), "el círculo desaparece al llegar al máximo")
	g.free()


func test_upgrades() -> void:
	var g := new_game()
	g.esencia = 15.0
	check(g.buy_upgrade("capacidad"), "se compra la Cesta de mimbre")
	check_eq(g.carry_capacity(), GameData.PLAYER_CAPACITY + 2, "la capacidad sube en 2")
	check_near(g.upgrade_cost("capacidad"), 27.0, "el siguiente nivel cuesta más (ceil 26.25)")
	check(not g.buy_upgrade("capacidad"), "sin esencia no se compra")
	check(not g.is_upgrade_available("golem_capacidad"), "las mejoras de gólem requieren gólems")
	g.upgrade_levels["valor"] = 2
	g.deposit_at_altar(0)
	g.process_altar(1.0)
	check_near(g.altar_pile, 1.5, "Runas del altar ×1.5 en nivel 2")
	g.upgrade_levels["velocidad"] = GameData.UPGRADES["velocidad"]["max"]
	g.esencia = 1e9
	check(not g.buy_upgrade("velocidad"), "no se pasa del nivel máximo")
	g.free()


func test_offline_progress() -> void:
	var g := new_game()
	check_near(g.estimate_golem_esencia_rate(), 0.0, "sin gólems no hay producción offline")
	g.deposit_at_altar(0)
	var report: Dictionary = g.apply_offline_progress(100.0)
	check_near(report["esencia"], 1.0, "el altar termina su cola mientras no estás")
	g.pads_done["herbolaria"] = 1
	g.pads_done["invocacion"] = 1
	var one: float = g.estimate_golem_esencia_rate()
	check(one > 0.0, "un gólem produce esencia offline")
	g.pads_done["invocacion"] = 6
	var six: float = g.estimate_golem_esencia_rate()
	check(six > one, "más gólems producen más")
	var supply: float = 12.0 / g.regrow_time("claro")
	check(six <= supply + 0.0001, "la parcela limita la producción (no crece más rápido)")
	g.pads_done["purificar"] = 1
	check(g.estimate_golem_esencia_rate() > six, "el bosquecillo añade producción")
	g.altar_pile = 0.0
	g.apply_offline_progress(1e9)
	check_near(g.altar_pile, g.estimate_golem_esencia_rate() * GameState.MAX_OFFLINE_SECONDS, "el offline tiene un máximo de horas", 0.5)
	check(not g.take_offline_report().is_empty(), "hay un resumen pendiente")
	check(g.take_offline_report().is_empty(), "el resumen solo se entrega una vez")
	g.free()


func test_save_roundtrip() -> void:
	var g := new_game()
	g.esencia = 123.5
	g.carried.assign([0, 1, 1])
	g.altar_queue.assign([0])
	g.altar_pile = 9.0
	g.pads_done["herbolaria"] = 1
	g.pads_done["invocacion"] = 2
	g.pads_paid["purificar"] = 40.0
	g.upgrade_levels["capacidad"] = 3
	g.cycle_appearance("pelo", 1)
	g.cycle_appearance("color_ojos", 2)
	g.cycle_appearance("cejas", 2)
	g.cycle_appearance("color_piel", 3)
	g.cycle_appearance("orejas", 2)
	var data: Dictionary = JSON.parse_string(JSON.stringify(g.to_save_dict()))
	data["character"]["appearance"]["boca"] = "boca_que_no_existe"
	data["pads_done"]["circulo_que_ya_no_existe"] = 1
	data["upgrade_levels"]["velocidad"] = 999
	var loaded := new_game()
	loaded.from_save_dict(data)
	check_near(loaded.esencia, 123.5, "se carga la esencia")
	check_eq(loaded.carried, [0, 1, 1], "se carga la carga")
	check_eq(loaded.altar_queue, [0], "se carga la cola del altar")
	check_eq(loaded.golem_count(), 2, "se cargan los gólems")
	check_eq(typeof(loaded.pads_done["invocacion"]), TYPE_INT, "los contadores se cargan como enteros")
	check_near(loaded.pads_paid["purificar"], 40.0, "se carga lo pagado a medias")
	check_eq(loaded.upgrade_levels["capacidad"], 3, "se cargan las mejoras")
	check_eq(loaded.upgrade_levels["velocidad"], GameData.UPGRADES["velocidad"]["max"], "se recortan niveles imposibles")
	check(not loaded.pads_done.has("circulo_que_ya_no_existe"), "se ignoran claves desconocidas")
	check_eq(loaded.appearance["pelo"], g.appearance["pelo"], "se carga el peinado")
	check_eq(loaded.appearance["color_ojos"], g.appearance["color_ojos"], "se carga el color de ojos")
	check_eq(loaded.appearance["cejas"], g.appearance["cejas"], "se cargan las cejas")
	check_eq(loaded.appearance["color_piel"], g.appearance["color_piel"], "se carga el color de piel")
	check_eq(loaded.appearance["orejas"], "elfo", "se cargan las orejas")
	check_eq(g.appearance_label("color_piel"), "Trigueña", "el color de piel se enseña por su nombre")
	for hair_name in ["largo", "coleta", "mono", "afro", "calvo"]:
		check(hair_name in CharacterProfile.options("pelo"), "hay peinado «%s»" % hair_name)
	g.appearance["pelo"] = "mono"
	check_eq(g.appearance_label("pelo"), "Moño", "el moño se enseña con su tilde")
	check_eq(CharacterProfile.default_appearance()["barba"], "ninguna", "se empieza sin barba")
	g.cycle_appearance("barba", 1)
	check_eq(g.appearance_label("barba"), "De tres días", "la barba de tres días se enseña por su nombre")
	check("mago" in CharacterProfile.options("barba"), "hay barba de mago")
	g.cycle_appearance("barba", 4)
	var with_beard := new_game()
	with_beard.from_save_dict(JSON.parse_string(JSON.stringify(g.to_save_dict())))
	check_eq(with_beard.appearance["barba"], "completa", "se carga la barba")
	with_beard.free()
	check_eq(loaded.appearance["boca"], CharacterProfile.default_appearance()["boca"], "un rasgo que no existe vuelve al de por defecto")
	var old := new_game()
	old.from_save_dict({"version": 1, "resources": {"esporas": 50}})
	check_near(old.esencia, 0.0, "una partida de la versión 2D empieza de cero")
	g.free()
	loaded.free()
	old.free()


func test_character_profile() -> void:
	check_eq(CharacterProfile.sanitize_name("   Brumo    del  Musgo  "), "Brumo del Musgo", "se limpian los espacios del nombre")
	check_eq(CharacterProfile.sanitize_name("Supercalifragilístico"), "Supercalifragilí", "el nombre se corta en NAME_MAX")
	check(CharacterProfile.is_valid_name("Ñandú"), "valen tildes y eñes")
	check(CharacterProfile.is_valid_name("Ana-María O'Neil"), "valen guiones y apóstrofos")
	check(CharacterProfile.is_valid_name("Al"), "vale un nombre de dos letras")
	check(CharacterProfile.is_valid_name("Lía-2"), "valen guiones y números")
	check(not CharacterProfile.is_valid_name(""), "un nombre vacío no vale")
	check(not CharacterProfile.is_valid_name(" a "), "una sola letra no vale")
	check(not CharacterProfile.is_valid_name("<script>"), "no valen símbolos")
	check(not CharacterProfile.is_valid_name("-Brumo"), "no puede empezar por guion")
	check(CharacterProfile.name_error("x") != "", "se explica por qué no vale")

	var p := CharacterProfile.new()
	check(not p.is_created(), "un perfil nuevo aún no está creado")
	check_eq(p.appearance, CharacterProfile.default_appearance(), "empieza con el aspecto por defecto")
	check(not p.set_trait("pelo", "peinado_que_no_existe"), "no se pone un peinado que no existe")
	check(not p.set_trait("alas", "grandes"), "no se pone un rasgo que no existe")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var all_valid := true
	for i in 50:
		p.randomize_appearance(rng)
		for key in CharacterProfile.APPEARANCE_KEYS:
			all_valid = all_valid and CharacterProfile.options(key).has(p.appearance[key])
	check(all_valid, "el aspecto al azar siempre es válido")
	var names_valid := true
	for i in 50:
		names_valid = names_valid and CharacterProfile.is_valid_name(CharacterProfile.random_name(rng))
	check(names_valid, "los nombres al azar siempre valen")

	p.name = "Brumo"
	p.created_at = 1766300000
	var copy := p.duplicate_profile()
	copy.appearance["pelo"] = "afro"
	p.appearance["pelo"] = "corto"
	check_eq(copy.appearance["pelo"], "afro", "cambiar el original no cambia la copia")
	var loaded := CharacterProfile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check_eq(loaded.name, "Brumo", "se carga el nombre")
	check_eq(loaded.created_at, 1766300000, "se carga cuándo se creó")
	check_eq(loaded.appearance, p.appearance, "se carga el aspecto")
	var hacked := CharacterProfile.from_dict({"name": "<b>x</b>", "created_at": 99, "appearance": {"pelo": 7}})
	check(not hacked.is_created() and hacked.name == "", "un nombre inválido deja el perfil sin crear")
	check_eq(hacked.appearance["pelo"], HeroModel.DEFAULT_HAIR, "un valor raro vuelve al de por defecto")
	check(not CharacterProfile.from_dict("basura").is_created(), "datos que no son un diccionario dan un perfil vacío")


func test_create_character() -> void:
	var g := new_game()
	check(not g.has_character(), "una partida nueva no tiene personaje")
	var draft := CharacterProfile.new()
	draft.name = "  "
	check(not g.create_character(draft), "no se crea sin nombre")
	check(not g.has_character(), "sigue sin personaje")
	draft.name = "  Musgo   Viejo "
	draft.set_trait("pelo", "afro")
	check(g.create_character(draft), "se crea el personaje")
	check(g.has_character(), "ya hay personaje")
	check_eq(g.character.name, "Musgo Viejo", "el nombre se guarda limpio")
	check_eq(g.appearance["pelo"], "afro", "el aspecto del borrador pasa a la partida")
	draft.set_trait("pelo", "corto")
	check_eq(g.appearance["pelo"], "afro", "el borrador ya no está enlazado con la partida")
	check(g.take_welcome(), "hay un saludo pendiente")
	check(not g.take_welcome(), "el saludo solo se da una vez")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(g.to_save_dict()))
	check_eq(int(saved["version"]), 3, "se guarda en la versión 3")
	check_eq(saved["character"]["name"], "Musgo Viejo", "el nombre va dentro de character")
	var loaded := new_game()
	loaded.from_save_dict(saved)
	check(loaded.has_character() and loaded.character.name == "Musgo Viejo", "se carga el personaje")
	g.free()
	loaded.free()


func test_save_migration_v2() -> void:
	var g := new_game()
	g.from_save_dict({"version": 2, "esencia": 77.0, "pads_done": {"herbolaria": 1},
		"appearance": {"pelo": "cresta", "barba": "mago", "boca": "no_existe"}})
	check_near(g.esencia, 77.0, "una partida v2 conserva el progreso")
	check_eq(g.pads_done["herbolaria"], 1, "una partida v2 conserva los círculos")
	check_eq(g.appearance["pelo"], "cresta", "una partida v2 conserva el aspecto")
	check_eq(g.appearance["barba"], "mago", "una partida v2 conserva la barba")
	check_eq(g.appearance["boca"], CharacterProfile.default_appearance()["boca"], "un rasgo v2 inválido vuelve al de por defecto")
	check(not g.has_character(), "una partida v2 pide crear el personaje (falta el nombre)")
	g.from_save_dict({"version": 99, "esencia": 5.0})
	check_near(g.esencia, 0.0, "una partida de una versión futura no se lee a medias")
	g.free()


## Guardado de verdad en disco, en un archivo de prueba (no toca la partida real).
func test_save_files() -> void:
	var g := new_game()
	g.save_enabled = true
	g.save_path = "user://prueba_guardado.json"
	g.delete_save()
	g.esencia = 10.0
	g.save_game()
	check(FileAccess.file_exists(g.save_path), "se escribe la partida")
	check(not FileAccess.file_exists(g.save_path.get_basename() + ".tmp.json"), "no queda el archivo temporal")
	g.esencia = 20.0
	g.save_game()
	check(FileAccess.file_exists(g.backup_path()), "la partida anterior queda como copia")
	var loaded := new_game()
	loaded.save_enabled = true
	loaded.save_path = g.save_path
	loaded.load_game()
	check_near(loaded.esencia, 20.0, "se carga la última partida")
	# Partida dañada (se cortó a medias): se usa la copia.
	var file := FileAccess.open(g.save_path, FileAccess.WRITE)
	file.store_string("{\"version\": 3, \"esenc")
	file.close()
	loaded.load_game()
	check_near(loaded.esencia, 10.0, "con la partida dañada se carga la copia")
	g.delete_save()
	check(not FileAccess.file_exists(g.save_path) and not FileAccess.file_exists(g.backup_path()),
		"borrar la partida borra también la copia")
	g.free()
	loaded.free()
