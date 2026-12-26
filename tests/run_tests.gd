extends SceneTree
## Pruebas de la lógica del juego, sin pantalla.
## Ejecutar: godot --headless --path . -s res://tests/run_tests.gd

const GameState := preload("res://scripts/game_state.gd")

var _failures := 0
var _checks := 0


func _init() -> void:
	test_save_roundtrip()
	test_character_profile()
	test_create_character()
	test_save_migration_v2()
	test_save_files()
	test_gear_data()
	test_equipment()
	test_equipment_stats()
	test_equipment_save()
	test_levels()
	test_foes_and_gear_levels()
	test_missions()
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


func test_save_roundtrip() -> void:
	var g := new_game()
	g.victories = 3
	g.cycle_appearance("pelo", 1)
	g.cycle_appearance("color_ojos", 2)
	g.cycle_appearance("cejas", 2)
	g.cycle_appearance("color_piel", 3)
	g.cycle_appearance("orejas", 2)
	var data: Dictionary = JSON.parse_string(JSON.stringify(g.to_save_dict()))
	data["character"]["appearance"]["boca"] = "boca_que_no_existe"
	var loaded := new_game()
	loaded.from_save_dict(data)
	check_eq(loaded.victories, 3, "se cargan las victorias")
	check_eq(typeof(loaded.victories), TYPE_INT, "las victorias se cargan como entero")
	check_eq(loaded.appearance["pelo"], g.appearance["pelo"], "se carga el peinado")
	check_eq(loaded.appearance["color_ojos"], g.appearance["color_ojos"], "se carga el color de ojos")
	check_eq(loaded.appearance["cejas"], g.appearance["cejas"], "se cargan las cejas")
	check_eq(loaded.appearance["color_piel"], g.appearance["color_piel"], "se carga el color de piel")
	check_eq(loaded.appearance["orejas"], "elfo", "se cargan las orejas")
	check_eq(g.appearance_label("color_piel"), "Trigueña", "el color de piel se enseña por su nombre")
	for hair_name in ["lisa", "corona", "corto", "afro", "calvo"]:
		check(hair_name in CharacterProfile.options("pelo"), "hay peinado «%s»" % hair_name)
	g.appearance["pelo"] = "corona"
	check_eq(g.appearance_label("pelo"), "Corona trenzada", "la corona se enseña por su nombre")
	check_eq(CharacterProfile.default_appearance()["cuerpo"], "masculino", "se empieza con el cuerpo masculino")
	check_eq(CharacterProfile.options("cuerpo"), ["masculino", "femenino"], "hay cuerpo masculino y femenino")
	g.cycle_appearance("cuerpo", 1)
	check_eq(g.appearance_label("cuerpo"), "Femenino", "el cuerpo se enseña por su nombre")
	var female := new_game()
	female.from_save_dict(JSON.parse_string(JSON.stringify(g.to_save_dict())))
	check_eq(female.appearance["cuerpo"], "femenino", "se carga el cuerpo")
	check_eq(female.appearance["pelo"], g.appearance["pelo"], "se carga el peinado junto al cuerpo")
	female.free()
	for hair_name in ["cascada", "paje", "amazona", "trenza_lateral", "vikingo"]:
		check(hair_name in CharacterProfile.options("pelo"), "hay peinado «%s»" % hair_name)
	for old_hair in HeroModel.RETIRED_HAIRS:
		var owner := "masculino" if old_hair == "rapado" else "femenino"
		check(not old_hair in CharacterProfile.options("pelo"), "«%s» ya no se ofrece" % old_hair)
		var old := CharacterProfile.from_dict({"appearance": {"cuerpo": owner, "pelo": old_hair}})
		check_eq(old.appearance["pelo"], HeroModel.RETIRED_HAIRS[old_hair], "una partida con «%s» pasa a su sustituto" % old_hair)
	var body_profile := CharacterProfile.new()
	body_profile.cycle("cuerpo", 1)
	check_eq(body_profile.appearance["pelo"], HeroModel.BODY_HAIRS["femenino"],
		"con el cuerpo femenino se pone su peinado si se llevaba el de por defecto")
	body_profile.cycle("cuerpo", 1)
	check_eq(body_profile.appearance["pelo"], HeroModel.DEFAULT_HAIR, "y al volver, el de por defecto")
	# Los peinados y la barba dependen de la complexión.
	var in_lists := {}
	for body_name in BodyShape.STYLES:
		for hair_name in HeroModel.HAIRS_BY_BODY[body_name]:
			in_lists[hair_name] = true
		check(HeroModel.BODY_HAIRS[body_name] in HeroModel.HAIRS_BY_BODY[body_name],
			"el peinado por defecto del cuerpo %s es de los suyos" % body_name)
	var listed := in_lists.keys()
	var existing := CharacterProfile.options("pelo").duplicate()
	listed.sort()
	existing.sort()
	check_eq(listed, existing, "todos los peinados son de alguna complexión, y todos existen")
	check(body_profile.set_trait("pelo", "afro") and body_profile.set_trait("barba", "corta"),
		"el cuerpo masculino lleva peinados de hombre y barba")
	check(not body_profile.set_trait("pelo", "trenza_lateral"), "el cuerpo masculino no lleva peinados de mujer")
	body_profile.set_trait("cuerpo", "femenino")
	check(body_profile.appearance["pelo"] in HeroModel.HAIRS_BY_BODY["femenino"],
		"al pasar a femenino se pone un peinado de mujer")
	check_eq(body_profile.appearance["barba"], "ninguna", "al pasar a femenino se quita la barba")
	check(not body_profile.set_trait("barba", "corta"), "el cuerpo femenino no lleva barba")
	body_profile.cycle("barba", 1)
	check_eq(body_profile.appearance["barba"], "ninguna", "ni se le pone con las flechas")
	check(not body_profile.set_trait("pelo", "cresta"), "el cuerpo femenino no lleva peinados de hombre")
	var all_feminine := true
	for i in HeroModel.HAIRS_BY_BODY["femenino"].size():
		body_profile.cycle("pelo", 1)
		all_feminine = all_feminine and body_profile.appearance["pelo"] in HeroModel.HAIRS_BY_BODY["femenino"]
	check(all_feminine, "las flechas solo recorren los peinados de mujer")
	body_profile.set_trait("cuerpo", "masculino")
	check(body_profile.appearance["pelo"] == "afro" and body_profile.appearance["barba"] == "corta",
		"al volver a masculino se recuperan su peinado y su barba")
	var bearded := CharacterProfile.from_dict({"name": "Brisa", "created_at": 1,
		"appearance": {"cuerpo": "femenino", "pelo": "cresta", "barba": "larga"}})
	check(bearded.appearance["barba"] == "ninguna" and bearded.appearance["pelo"] == HeroModel.BODY_HAIRS["femenino"],
		"una partida de antes con barba o peinado de la otra complexión se corrige al cargar")
	var hair_rng := RandomNumberGenerator.new()
	hair_rng.seed = 11
	var matching := true
	var beards := 0
	for i in 200:
		body_profile.randomize_appearance(hair_rng)
		var look: Dictionary = body_profile.appearance
		matching = matching and look["pelo"] in HeroModel.HAIRS_BY_BODY[look["cuerpo"]] \
			and (look["cuerpo"] == "masculino" or look["barba"] == "ninguna")
		beards += int(look["barba"] != "ninguna")
	check(matching and beards > 10, "al azar, el peinado y la barba son de su complexión (%d barbas)" % beards)
	# Constitución: independiente de la complexión.
	check_eq(CharacterProfile.default_appearance()["constitucion"], "normal", "se empieza con la constitución normal")
	check_eq(CharacterProfile.options("constitucion"), ["normal", "grande"], "hay constitución normal y grande")
	var build_profile := CharacterProfile.new()
	build_profile.set_trait("cuerpo", "femenino")
	var hair_before: String = build_profile.appearance["pelo"]
	build_profile.cycle("constitucion", 1)
	check_eq(build_profile.label("constitucion"), "Grande", "la constitución se enseña por su nombre")
	check(build_profile.appearance["cuerpo"] == "femenino" and build_profile.appearance["pelo"] == hair_before,
		"cambiar la constitución no cambia la complexión ni el peinado")
	var built := CharacterProfile.from_dict(JSON.parse_string(JSON.stringify(build_profile.to_dict())))
	check(built.appearance["constitucion"] == "grande" and built.appearance["cuerpo"] == "femenino",
		"se cargan la constitución y la complexión")
	var before_build := CharacterProfile.from_dict({"name": "Brumo", "created_at": 1,
		"appearance": {"cuerpo": "femenino", "pelo": "trenza"}})
	check_eq(before_build.appearance["constitucion"], "normal", "una partida de antes de la constitución la tiene normal")
	check(not build_profile.set_trait("constitucion", "gigante"), "no se pone una constitución que no existe")
	check_eq(BodyShape.shape_name("masculino", "normal"), "", "el cuerpo masculino normal es la malla tal cual")
	check_eq(BodyShape.shaped_bodies().size(), 3, "hay tres cuerpos con forma: femenino, grande y femenino grande")
	var builds := {}
	for i in 100:
		build_profile.randomize_appearance(hair_rng)
		builds[build_profile.appearance["constitucion"]] = true
	check(builds.size() == 2, "al azar sale cualquier constitución")
	check_eq(CharacterProfile.default_appearance()["pecas"], "ninguna", "se empieza sin pecas")
	check_eq(CharacterProfile.options("pecas"), ["ninguna", "pocas", "bastantes", "muchas"], "se elige cuántas pecas")
	var freckled := CharacterProfile.new()
	freckled.cycle("pecas", -1)
	check_eq(freckled.label("pecas"), "Muchas", "las pecas se enseñan por su nombre")
	check_eq(CharacterProfile.from_dict(JSON.parse_string(JSON.stringify(freckled.to_dict()))).appearance["pecas"], "muchas",
		"se cargan las pecas")
	# Una partida de antes de los adultos: lo que ya no existe o no estaba queda en lo de por defecto.
	var from_before := CharacterProfile.from_dict({"name": "Brumo", "created_at": 1, "appearance": {
		"cuerpo": "femenino", "pelo": "trenza", "nariz": "inventada", "boca": "sonrisa"}})
	check(from_before.is_created() and from_before.appearance["pelo"] == "trenza_lateral" and from_before.appearance["boca"] == "sonrisa",
		"una partida anterior conserva su aspecto")
	check_eq(from_before.appearance["nariz"], HeroModel.DEFAULT_FACE["nariz"], "una nariz que no existe pasa a la de por defecto")
	check_eq(from_before.appearance["marca"], HeroModel.DEFAULT_FACE["marca"], "y estrena la marca de por defecto")
	if HeroModel.ADULT:
		check(not "ninguna" in CharacterProfile.options("nariz"), "los adultos siempre tienen nariz")
		var marked := CharacterProfile.new()
		check(marked.set_trait("marca", "extendida") and marked.set_trait("cicatriz", "ceja"), "se eligen marca y cicatriz")
		marked.cycle("color_marca", 1)
		check_eq(marked.label("color_marca"), "Ámbar", "el color de la marca se enseña por su nombre")
		check_eq(CharacterProfile.from_dict(JSON.parse_string(JSON.stringify(marked.to_dict()))).appearance, marked.appearance,
			"se cargan la marca, su color y la cicatriz")
	check_eq(CharacterProfile.default_appearance()["barba"], "ninguna", "se empieza sin barba")
	g.character.set_trait("cuerpo", "masculino")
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
	check(old.victories == 0 and not old.has_character(), "una partida de la versión 2D empieza de cero")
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
			all_valid = all_valid and p.choices(key).has(p.appearance[key])
	check(all_valid, "el aspecto al azar siempre es válido")
	var names_valid := true
	for i in 50:
		names_valid = names_valid and CharacterProfile.is_valid_name(CharacterProfile.random_name(rng))
	check(names_valid, "los nombres al azar siempre valen")

	p.name = "Brumo"
	p.created_at = 1766300000
	var copy := p.duplicate_profile()
	copy.appearance["pelo"] = "afro"
	p.set_trait("cuerpo", "masculino")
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
	check_eq(int(saved["version"]), GameState.SAVE_VERSION, "se guarda en la versión actual")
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
	check_eq(g.appearance["pelo"], "cresta", "una partida v2 conserva el aspecto")
	check_eq(g.appearance["barba"], "mago", "una partida v2 conserva la barba")
	check_eq(g.appearance["boca"], CharacterProfile.default_appearance()["boca"], "un rasgo v2 inválido vuelve al de por defecto")
	check(not g.has_character(), "una partida v2 pide crear el personaje (falta el nombre)")
	g.from_save_dict({"version": 99, "victories": 5})
	check_eq(g.victories, 0, "una partida de una versión futura no se lee a medias")
	g.free()


## Guardado de verdad en disco, en un archivo de prueba (no toca la partida real).
func test_save_files() -> void:
	var g := new_game()
	g.save_enabled = true
	g.save_path = "user://prueba_guardado.json"
	g.delete_save()
	g.victories = 1
	g.save_game()
	check(FileAccess.file_exists(g.save_path), "se escribe la partida")
	check(not FileAccess.file_exists(g.save_path.get_basename() + ".tmp.json"), "no queda el archivo temporal")
	g.victories = 2
	g.save_game()
	check(FileAccess.file_exists(g.backup_path()), "la partida anterior queda como copia")
	var loaded := new_game()
	loaded.save_enabled = true
	loaded.save_path = g.save_path
	loaded.load_game()
	check_eq(loaded.victories, 2, "se carga la última partida")
	# Partida dañada (se cortó a medias): se usa la copia.
	var file := FileAccess.open(g.save_path, FileAccess.WRITE)
	file.store_string("{\"version\": 6, \"victo")
	file.close()
	loaded.load_game()
	check_eq(loaded.victories, 1, "con la partida dañada se carga la copia")
	# Partida del formato con hongos: conserva el personaje, lo puesto y una copia tal cual.
	var kept: String = g.save_path.get_basename() + ".v5.json"
	var text := JSON.stringify({"version": 5, "esencia": 900.0, "carried": [0, 1], "pads_done": {"invocacion": 3},
		"character": {"name": "Brumo", "created_at": 1, "appearance": {"pelo": "afro"}},
		"equipment": {"next_uid": 3, "items": [{"uid": 1, "id": "saquito_esporas"}, {"uid": 2, "id": "arco_iniciado"}],
			"equipped": {"abalorio": 1, "arma": 2}}})
	file = FileAccess.open(g.save_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	loaded.load_game()
	check(loaded.character.name == "Brumo" and loaded.appearance["pelo"] == "afro", "una partida v5 conserva el personaje")
	check(loaded.equipment.equipped_uid("arma") == 2 and loaded.equipment.equipped_uid("abalorio") == 1, "una partida v5 conserva lo puesto")
	loaded.save_game()
	check(FileAccess.get_file_as_string(kept) == text, "queda una copia de la partida v5 tal cual")
	check(not loaded.to_save_dict().has("esencia"), "lo de los hongos ya no se guarda")
	DirAccess.remove_absolute(kept)
	g.delete_save()
	check(not FileAccess.file_exists(g.save_path) and not FileAccess.file_exists(g.backup_path()),
		"borrar la partida borra también la copia")
	g.free()
	loaded.free()


## Los datos del equipo están bien escritos: cada objeto va en un hueco que existe, con
## una rareza que existe y estadísticas que existen.
func test_gear_data() -> void:
	check_eq(GameData.GEAR_SLOTS.size(), 7, "hay 7 huecos de equipo")
	for slot in ["cabeza", "collar", "espalda", "armadura", "anillo", "abalorio", "arma"]:
		check(GameData.GEAR_SLOTS.has(slot), "hay hueco «%s»" % slot)
	var all_valid := true
	for id in GameData.GEAR:
		var def: Dictionary = GameData.GEAR[id]
		var valid: bool = GameData.GEAR_SLOTS.has(def["slot"]) and GameData.RARITIES.has(def["rarity"]) \
			and def["name"] != "" and def.has("model") and not def["stats"].is_empty()
		for stat in def["stats"]:
			valid = valid and GameData.STATS.has(stat)
		if not valid:
			printerr("Objeto mal definido: " + id)
		all_valid = all_valid and valid
	check(all_valid, "todos los objetos están bien definidos")
	for id: String in GameData.GEAR:
		check(ResourceLoader.exists("res://assets/textures/iconos/%s.png" % id), "«%s» tiene icono (art/iconos/crear_iconos.gd)" % id)
	for slot in GameData.GEAR_SLOTS:
		var has_one := false
		for id in GameData.GEAR:
			has_one = has_one or GameData.GEAR[id]["slot"] == slot
		check(has_one, "hay algún objeto para «%s»" % slot)
	for id in GameData.STARTER_GEAR["equipped"] + GameData.STARTER_GEAR["bag"]:
		check(GameData.GEAR.has(id), "el objeto inicial «%s» existe" % id)


func test_equipment() -> void:
	var gear := Equipment.starter()
	check_eq(gear.items.size(), GameData.STARTER_GEAR["equipped"].size() + GameData.STARTER_GEAR["bag"].size(),
		"se empieza con el equipo inicial")
	check_eq(gear.id_of(gear.equipped_uid("arma")), "espada_iniciado", "se empieza con la espada puesta")
	check_eq(gear.id_of(gear.equipped_uid("armadura")), "armadura_iniciado", "se empieza con la armadura puesta")
	var weapons := gear.bag("arma").map(func(item: Dictionary) -> String: return item["id"])
	check(weapons.has("arco_iniciado") and weapons.has("varita_iniciado"), "el arco y la varita empiezan en la mochila")
	check_eq(gear.equipped_uid("cabeza"), 0, "la cabeza empieza vacía")
	check_eq(gear.bag().size(), GameData.STARTER_GEAR["bag"].size(), "lo no puesto está en la mochila")

	var staff := gear.add("baston_micelio")
	check(staff > 0, "se consigue un bastón")
	check_eq(gear.add("objeto_que_no_existe"), 0, "no se añade un objeto que no existe")
	var spares := gear.bag("arma").size()
	var sword := gear.equipped_uid("arma")
	check(gear.equip(staff), "se pone el bastón")
	check_eq(gear.equipped_uid("arma"), staff, "el bastón ocupa el hueco del arma")
	check(not gear.is_equipped(sword), "la espada vuelve a la mochila")
	check(gear.has_item(sword), "la espada no se pierde al cambiarla")
	check(not gear.equip(9999), "no se pone un objeto que no se tiene")

	var second := gear.add("baston_micelio")
	check(second != staff, "dos objetos iguales tienen uid distinto")
	check(gear.bag("arma").size() == spares + 1, "la mochila filtra por hueco (con la espada y el segundo bastón)")
	check_eq(gear.def_of(gear.bag("arma")[0]["uid"])["rarity"], "rara", "en la mochila va primero lo más raro")

	check(gear.unequip("arma"), "se quita el arma")
	check(not gear.unequip("arma"), "no se quita un hueco vacío")
	check(gear.equip(staff) and gear.remove(staff), "se quita de la partida un objeto puesto")
	check_eq(gear.equipped_uid("arma"), 0, "su hueco queda vacío")

	var full := Equipment.new()
	for i in Equipment.MAX_ITEMS:
		full.add("anillo_raiz")
	check(full.is_full(), "la mochila tiene un máximo")
	check_eq(full.add("anillo_raiz"), 0, "con la mochila llena no se recogen más")


func test_equipment_stats() -> void:
	var g := new_game()
	var gear: Equipment = g.equipment
	check_near(g.stat_value("ataque"), GameData.STATS["ataque"]["base"] + 5, "la espada suma 5 de ataque")
	_check_damage(g)
	check_near(g.stat_value("vida"), GameData.STATS["vida"]["base"] + 10, "la armadura suma 10 de vida")
	check_near(g.stat_value("defensa"), 5.0, "la armadura suma 5 de defensa")

	var events := [0]
	g.equipment_changed.connect(func(): events[0] += 1)
	var sack: int = gear.bag("abalorio")[0]["uid"]
	check(g.equip_item(sack), "se pone el saquito de hierbas")
	check_eq(events[0], 1, "ponerse algo avisa")
	check_near(g.stat_value("vida"), GameData.STATS["vida"]["base"] + 18, "el saquito suma 8 de vida")

	g.equip_item(g.add_gear("alas_polilla"))
	check_near(g.player_speed(), GameData.PLAYER_SPEED * 1.15, "las alas suman velocidad")
	check_near(g.stat_value("velocidad"), 15.0, "la velocidad se enseña como % de más")

	# La Defensa rebaja los golpes, pero siempre quitan algo.
	var soft: int = g.damage_taken(100.0)
	check_eq(soft, roundi(10000.0 / (100.0 + GameData.DEFENSE_SCALE * g.stat_value("defensa"))), "la Defensa rebaja los golpes")
	g.unequip_slot("armadura")
	check(g.damage_taken(100.0) > soft, "sin armadura los golpes quitan más")
	check_eq(g.damage_taken(0.1), 1, "un golpe quita al menos 1")

	var staff: int = g.add_gear("baston_micelio")
	var diff: Dictionary = gear.compare(staff)
	check_near(diff.get("ataque", 0.0), 4.0, "el bastón tiene 4 de ataque más que la espada")
	check_near(diff.get("critico", 0.0), 2.0, "el bastón añade crítico")
	check(not diff.has("vida"), "la comparación solo trae lo que cambia")
	var worn: Dictionary = gear.compare(gear.equipped_uid("arma"))
	check_near(worn.get("ataque", 0.0), -5.0, "quitarse la espada resta su ataque")

	check(g.unequip_slot("abalorio"), "se quita el saquito")
	check_near(g.stat_value("vida"), GameData.STATS["vida"]["base"], "sin equipo se vuelve a la vida normal")
	g.add_victory()
	check_eq(g.victories, 1, "derribar al rival cuenta una victoria")
	g.free()


func test_equipment_save() -> void:
	var g := new_game()
	var staff: int = g.add_gear("baston_micelio")
	g.equip_item(staff)
	g.equip_item(g.add_gear("saquito_esporas"))
	var data: Dictionary = JSON.parse_string(JSON.stringify(g.to_save_dict()))
	var loaded := new_game()
	loaded.from_save_dict(data)
	check_eq(loaded.equipment.items.size(), g.equipment.items.size(), "se cargan los objetos")
	check_eq(loaded.equipment.equipped_uid("arma"), staff, "se carga lo puesto")
	var next: int = loaded.equipment.add("anillo_raiz")
	check(not g.equipment.has_item(next), "los objetos nuevos no repiten uid tras cargar")

	# Datos dañados o editados a mano.
	var hacked := Equipment.from_dict({"next_uid": 1, "items": [
		{"uid": 3, "id": "rama_nudosa"}, {"uid": 3, "id": "hoz_cristal"}, {"uid": 4, "id": "objeto_borrado"},
		{"uid": -2, "id": "gorro_hongo"}, "basura", {"uid": 5, "id": "gorro_hongo"}],
		"equipped": {"arma": 3, "cabeza": 3, "anillo": 99, "hueco_inventado": 5}})
	check_eq(hacked.items.size(), 2, "se descartan objetos repetidos, borrados o con uid raro")
	check_eq(hacked.equipped_uid("arma"), 3, "lo puesto válido se conserva")
	check_eq(hacked.equipped_uid("cabeza"), 0, "un objeto no se pone en un hueco que no es el suyo")
	check_eq(hacked.equipped_uid("anillo"), 0, "no se pone un objeto que no se tiene")
	check(hacked.add("gorro_hongo") > 5, "el siguiente uid no choca con los cargados")
	check(Equipment.from_dict("basura").items.is_empty(), "datos que no son un diccionario dan un equipo vacío")

	# Partida de antes de los objetos de iniciado: los recibe en la mochila, sin tocar lo puesto.
	var before := new_game()
	before.from_save_dict({"version": 4, "equipment": {"next_uid": 3, "items": [{"uid": 1, "id": "rama_nudosa"},
		{"uid": 2, "id": "arco_iniciado"}], "equipped": {"arma": 1}}})
	check_eq(before.equipment.id_of(before.equipment.equipped_uid("arma")), "rama_nudosa", "una partida v4 conserva lo puesto")
	check_eq(before.equipment.items.size(), 5, "una partida v4 recibe lo de iniciado que le falta, sin repetir")
	before.unequip_slot("arma")
	before.equipment.remove(2)
	var again := new_game()
	again.from_save_dict(JSON.parse_string(JSON.stringify(before.to_save_dict())))
	check_eq(again.equipment.items.size(), 4, "en una partida nueva no se vuelve a dar lo que se quitó")
	before.free()
	again.free()

	# Partida de antes del equipo: se queda con el equipo inicial.
	var old := new_game()
	old.from_save_dict({"version": 3, "esencia": 5.0, "character": {"name": "Brumo", "created_at": 1}})
	check_eq(old.equipment.items.size(), Equipment.starter().items.size(), "una partida v3 recibe el equipo inicial")
	check(old.has_character(), "una partida v3 conserva el personaje")
	g.free()
	loaded.free()
	old.free()


## Experiencia y niveles: se suben, dan vida y ataque, y se guardan.
func test_levels() -> void:
	var g := new_game()
	var life: float = g.stat_value("vida")
	var attack: float = g.stat_value("ataque")
	var ups: Array[int] = []
	g.leveled_up.connect(func(level: int): ups.append(level))
	g.gain_experience(g.experience_needed() - 1)
	check(g.level == 1 and ups.is_empty(), "sin llegar a la que hace falta no se sube")
	g.gain_experience(1)
	check(g.level == 2 and g.experience == 0 and ups == [2], "al llegar, sí")
	check_near(g.stat_value("vida"), life + GameData.LEVEL_GROWTH["vida"], "subir da vida")
	check_near(g.stat_value("ataque"), attack + GameData.LEVEL_GROWTH["ataque"], "y ataque")
	g.gain_experience(g.experience_needed() + 5)
	check(g.level == 3 and g.experience == 5, "lo que sobra cuenta para el siguiente")
	check(g.kill_experience(10) > g.kill_experience(2), "un enemigo de más nivel da más")
	check(g.kill_experience(3, 1.6) > g.kill_experience(3), "y uno más duro también")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(g.to_save_dict()))
	var loaded := new_game()
	loaded.from_save_dict(saved)
	check(loaded.level == 3 and loaded.experience == 5, "el nivel se guarda")
	# La barra de habilidades.
	check("escarcha" in g.skill_bar and not "egida" in g.skill_bar, "los hechizos nuevos van a las casillas libres")
	g.set_skill(0, "brasa")
	check(g.skill_bar[0] == "brasa" and g.skill_bar[5] == "ataque", "poner uno que ya estaba cambia los dos de sitio")
	check(not g.set_skill(0, "estrellas") and not g.set_skill(0, "nada") and not g.set_skill(10, "brasa"), "no se pone lo que no se sabe ni donde no hay casilla")
	g.set_skill(3, "")
	loaded.from_save_dict(JSON.parse_string(JSON.stringify(g.to_save_dict())))
	check(loaded.skill_bar == g.skill_bar, "la barra se guarda")
	loaded.from_save_dict({"version": 6, "level": 3, "skill_bar": ["brasa", "brasa", "estrellas", 7, "ataque"]})
	check(loaded.skill_bar == (["brasa", "", "", "", "ataque", "", "", "", "", ""] as Array[String]), "de una barra estropeada solo queda lo que vale")
	loaded.from_save_dict({"version": 6, "level": 6})
	check(loaded.skill_bar.slice(5) == (["brasa", "escarcha", "egida", "cadena", ""] as Array[String]), "una partida de antes de los hechizos los encuentra puestos")
	loaded.from_save_dict({"version": 6, "level": 900, "experience": -4})
	check(loaded.level == GameData.MAX_LEVEL and loaded.experience == 0, "un nivel imposible se recorta")
	check(loaded.bolt_rank == GameData.BOLT_RANKS.size(), "en el último, la varita está en su rango más alto")
	loaded.gain_experience(100)
	check(loaded.level == GameData.MAX_LEVEL and loaded.experience_needed() == 0, "y ya no se sube más")
	loaded.from_save_dict({"version": 6})
	check(loaded.level == 1 and loaded.experience == 0 and loaded.bolt_rank == 1, "una partida de antes empieza en el nivel 1")
	g.level = 12
	check(g.kill_experience(3) < g.kill_experience(11) * 0.2, "los de mucho menos nivel casi no dan")
	var kills := 0
	g.reset_state()
	while g.level < GameData.MAX_LEVEL and kills < 1000:
		g.gain_experience(g.kill_experience(g.level))
		kills += 1
	check(kills > 100 and kills < 220, "llegar al final lleva un rato razonable (%d enemigos)" % kills)
	g.free()
	loaded.free()


## Los enemigos del camino: cada uno en su zona y de su nivel, con aspecto y botín que existen; y los objetos con nivel.
func test_foes_and_gear_levels() -> void:
	var before := {}
	var zones := {}
	for spot: Array in GameData.ENEMY_SPOTS:
		var kind: String = spot[0]
		check(GameData.ENEMIES.has(kind) and GameData.LOOT.has(kind), "%s existe y suelta algo" % kind)
		var zone: int = spot[1] if spot[2] > Terrain.BORDER else 0
		zones[zone] = zones.get(zone, 0) + 1
		var levels: Vector2i = GameData.ZONES[zone]["levels"]
		check(spot[4] >= levels.x and spot[4] <= levels.y, "%s de nivel %d va con su zona" % [kind, spot[4]])
		check(spot[2] > before.get(spot[1], Terrain.GATE + 25.0), "van en orden por cada camino, y lejos de las puertas")
		before[spot[1]] = spot[2]
	check(zones.size() == GameData.ZONES.size() and zones.values().min() >= 4, "hay enemigos en todas las zonas")
	for kind: String in GameData.ENEMIES:
		var look: Dictionary = GameData.ENEMIES[kind].get("look", {})
		var profile := CharacterProfile.new()
		for key: String in ["cuerpo", "constitucion", "pelo", "barba", "ojos", "cejas", "orejas", "marca", "cicatriz"]:
			if look.has(key):
				check(profile.set_trait(key, look[key]), "%s: %s «%s» existe" % [kind, key, look[key]])
	for table: String in GameData.LOOT:
		for id: String in GameData.LOOT[table]["items"]:
			var def: Dictionary = GameData.GEAR.get(id, {})
			check(not def.is_empty(), "%s suelta %s, que existe" % [table, id])
			check(not def.get("slot", "") in ["arma", "armadura"] or def["model"] != "", "%s se puede usar" % id)

	var g := new_game()
	var gear: Equipment = g.equipment
	var low: int = g.add_gear("espadon_ceniza")
	var high: int = g.add_gear("espadon_ceniza", 21)
	check(gear.stats_of(low)["ataque"] == 13, "a nivel 1, lo que dice el objeto")
	check(gear.stats_of(high)["ataque"] == roundi(13 * (1.0 + 20 * GameData.GEAR_GROWTH)), "con más nivel, más ataque")
	check(gear.stats_of(high)["critico"] == 3, "pero el mismo crítico")
	g.equip_item(low)
	check(gear.compare(high).get("ataque", 0.0) > 5.0 and not gear.compare(high).has("critico"), "se compara con el nivel de cada uno")
	var attack: float = g.stat_value("ataque")
	g.equip_item(high)
	check(g.stat_value("ataque") > attack, "y al ponérselo se nota")
	var loaded := new_game()
	loaded.from_save_dict(JSON.parse_string(JSON.stringify(g.to_save_dict())))
	check(loaded.equipment.level_of(high) == 21 and loaded.stat_value("ataque") == g.stat_value("ataque"), "el nivel del objeto se guarda")
	loaded.from_save_dict({"version": 6, "equipment": {"next_uid": 3, "items": [{"uid": 1, "id": "anillo_raiz"}, {"uid": 2, "id": "anillo_raiz", "level": 999}]}})
	check(loaded.equipment.level_of(1) == 1 and loaded.equipment.level_of(2) == GameData.MAX_LEVEL, "uno de antes es de nivel 1, y uno imposible se recorta")
	check(not g.drop_item(high) and gear.has_item(high), "lo puesto no se tira")
	check(g.drop_item(low) and not gear.has_item(low), "lo de la mochila, sí")
	g.free()
	loaded.free()


## Las misiones: solo avanza lo que toca, dan experiencia, se guardan y la última se repite.
func test_missions() -> void:
	for data: Dictionary in GameData.MISSIONS + [GameData.LAST_MISSION]:
		check(int(data["count"]) >= 1 and int(data["xp"]) > 0 and data["do"] in ["derribar", "evitar", "llegar"], "la misión «%s» está completa" % data["name"])
		check(not data.has("item") or GameData.GEAR.has(data["item"]), "y su premio existe")
		if data["do"] == "derribar" and data["who"] != "":
			check(GameData.ENEMIES.has(data["who"]), "y su enemigo también")
		if data["do"] == "llegar":
			check(int(data["zone"]) < GameData.ZONES.size(), "y su zona también")
	var g := new_game()
	var done: Array[String] = []
	g.mission_completed.connect(func(data: Dictionary): done.append(data["name"]))
	g.mission_event("derribar", "rival")
	check(g.mission == 0 and g.mission_giver() == "enebro" and g.mission_text().contains("Enebro"), "sin hablar con quien la da, no cuenta")
	g.take_mission()
	g.mission_event("derribar", "bruto")
	g.mission_event("llegar", "", 4)
	check(g.mission == 0 and g.mission_count == 0, "lo que no toca no cuenta")
	g.mission_event("derribar", "rival")
	check(g.mission == 1 and done.size() == 1 and g.experience == int(GameData.MISSIONS[0]["xp"]), "cumplirla da experiencia y pasa a la siguiente")
	check(not g.mission_taken and g.mission_giver() == "fresno", "la siguiente la da otro")
	g.take_mission()
	g.mission_event("evitar")
	check(g.mission_count == 1 and g.mission_text().contains("1 de 3"), "se ve por dónde va")
	var loaded := new_game()
	loaded.from_save_dict(JSON.parse_string(JSON.stringify(g.to_save_dict())))
	check(loaded.mission == 1 and loaded.mission_count == 1, "se guarda por dónde va")
	loaded.from_save_dict({"version": 6})
	check(loaded.mission == 0, "una partida de antes empieza por la primera")
	loaded.from_save_dict({"version": 6, "mission": 77, "mission_count": 500})
	check(loaded.mission == GameData.MISSIONS.size() and loaded.mission_count < int(GameData.LAST_MISSION["count"]), "y una imposible se recorta")
	# De principio a fin.
	g.reset_state()
	done.clear()
	for i in GameData.MISSIONS.size():
		var data: Dictionary = g.mission_data()
		g.take_mission()
		for n in int(data["count"]):
			g.mission_event(data["do"], data.get("who", ""), data.get("zone", 0))
	check(done.size() == GameData.MISSIONS.size() and g.mission == GameData.MISSIONS.size(), "se pueden cumplir todas")
	for n in int(GameData.LAST_MISSION["count"]):
		g.mission_event("derribar", "caido")
	check(done.size() == GameData.MISSIONS.size() + 1 and g.mission_data() == GameData.LAST_MISSION and g.mission_count == 0, "y la última se repite")
	g.free()
	loaded.free()


## Daño de los ataques: sale del Ataque, varía un poco y los críticos quitan el doble.
func _check_damage(g) -> void:
	var attack: float = g.stat_value("ataque")
	var spread := GameData.DAMAGE_SPREAD
	var crits := 0
	var inside := true
	for i in 2000:
		var hit: Dictionary = g.attack_damage(2.0)
		var top := attack * 2.0 * (GameData.CRIT_MULT if hit["crit"] else 1.0)
		inside = inside and hit["amount"] >= roundi(top * (1.0 - spread)) and hit["amount"] <= roundi(top * (1.0 + spread))
		crits += int(hit["crit"])
	check(inside, "el daño sale del Ataque")
	check(absf(crits / 20.0 - g.stat_value("critico")) < 3.0, "los críticos salen con su probabilidad (%.1f %%)" % (crits / 20.0))
	check(g.attack_damage(0.0)["amount"] == 1, "un golpe quita al menos 1")
