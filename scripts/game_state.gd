extends Node
## Autoload «Game»: lo que dura de la partida (el personaje, su equipo y sus victorias), sus estadísticas y el
## guardado. Aquí no hay nada visual, así que se puede probar sin pantalla.

## El aspecto del personaje cambió (Espejo): el modelo del mundo se vuelve a dibujar.
signal appearance_changed
## Se puso, se quitó o se consiguió un objeto de equipo.
signal equipment_changed
## El rayo de la varita cambió de rango.
signal bolt_rank_changed
## Ha ganado experiencia, y ha subido a ese nivel.
signal experience_changed
signal leveled_up(level: int)
## Ha avanzado la misión, y se ha cumplido esa.
signal mission_changed
signal mission_completed(done: Dictionary)
signal coins_changed
## Ha cambiado lo que hay en la barra de habilidades, los poderes que se saben o la clase.
signal skills_changed
## Ha querido ponerse algo que no es para su clase: por qué no puede.
signal gear_refused(why: String)

## Partida en disco (JSON). Junto a ella van «.bak.json», la copia de la partida anterior
## (si un guardado se corta a medias, se carga esa), y «.tmp.json», donde se escribe
## antes de reemplazarla. user:// en Windows es %APPDATA%/Godot/app_userdata/<proyecto>.
const SAVE_PATH := "user://save.json"
## 4: el equipo va en "equipment". 3: el personaje (nombre y aspecto) va en "character".
## 2: solo había "appearance".
## 5: hay armadura y armas de iniciado; a las de antes se les meten en la mochila.
## 6: ya no hay hongos ni nada de lo que daban (esencia, círculos, mejoras y gólems). De las de antes se conservan el
## personaje y el equipo, y queda una copia tal cual en save.v<versión>.json.
## 7: el personaje tiene clase. A los de antes se les da la del arma que llevaban; las de otras clases se quedan en la mochila.
const SAVE_VERSION := 7
const AUTOSAVE_INTERVAL := 10.0
## Desactívalo en pruebas para no tocar el guardado real.
var save_enabled := true
## Dónde se guarda; las pruebas usan otro archivo.
var save_path := SAVE_PATH

## Veces que se ha derribado al rival.
var victories := 0
## Nivel (de 1 a GameData.MAX_LEVEL) y experiencia que lleva hacia el siguiente.
var level := 1
var experience := 0
## Por qué misión va (GameData.MISSIONS) y lo que lleva hecho de ella.
var mission := 0
var mission_count := 0
## Si ya se la han encargado. Si no, hay que hablar con quien la da.
var mission_taken := false
var coins := 0
## Hogueras encendidas (GameData.CAMPFIRES), y en la que se descansó por última vez.
var fires: Array[int] = [0]
var fire := 0
## Qué género del mercader se ha comprado ya, y de cuál era (shop_items).
var _shop_key := ""
var _shop_sold: Array[int] = []
## Lo que hay en cada casilla de la barra de habilidades ("" = libre), y si se saben todos los poderes de la clase (solo al probar el juego; no
## se guarda).
var skill_bar: Array[String] = []
var all_spells := false
## Rango del rayo de la varita, desde 1 (GameData.BOLT_RANKS). Sube con el nivel (LEVELS_PER_BOLT), así que no se guarda.
var bolt_rank := 1
## El personaje: nombre, clase y aspecto (ver CharacterProfile). Se crea en la pantalla de
## creación y su aspecto se cambia después en el Espejo; la clase, ya no.
var character := CharacterProfile.new()
## Equipo: mochila y objetos puestos (ver Equipment).
var equipment := Equipment.starter()
## Atajo al aspecto del personaje (el mismo diccionario, no una copia).
var appearance: Dictionary:
	get:
		return character.appearance

## La clase del personaje (GameData.CLASSES). Se pone con choose_class.
var hero_class: String:
	get:
		return character.hero_class

var _welcome_pending := false
## La partida era de antes de que hubiera clases: hay que contarle cuál le ha tocado.
var _class_pending := false
var _autosave_timer := 0.0


func _init() -> void:
	reset_state()


func _ready() -> void:
	Settings.load_from()
	load_game()


func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func reset_state() -> void:
	victories = 0
	level = 1
	experience = 0
	mission = 0
	mission_count = 0
	mission_taken = false
	coins = 0
	fires = [0]
	fire = 0
	_shop_key = ""
	_shop_sold = []
	all_spells = false
	_class_pending = false
	_match_bolt()
	character = CharacterProfile.new()
	_start_as(character.hero_class)


# --- Clase --------------------------------------------------------------------

## Los datos de su clase (GameData.CLASSES).
func class_data() -> Dictionary:
	return GameData.class_of(hero_class)


## Empieza de cero con esa clase: su equipo y su barra. Devuelve false si no existe.
func choose_class(who: String) -> bool:
	if not GameData.CLASSES.has(who):
		return false
	character.hero_class = who
	_start_as(who)
	equipment_changed.emit()
	skills_changed.emit()
	return true


func _start_as(who: String) -> void:
	equipment = Equipment.starter(who)
	_clear_bar()


## La barra con la que empieza su clase.
func _clear_bar() -> void:
	skill_bar.assign(class_data()["bar"])


## Si aún no ha hecho nada que se pueda perder.
func _is_fresh() -> bool:
	return level == 1 and experience == 0 and victories == 0 and mission == 0 and coins == 0


## Lo que hay que contarle al que entra con una partida de antes de las clases, una sola vez ("" si nada).
func take_class_news() -> String:
	if not _class_pending:
		return ""
	_class_pending = false
	var who := class_data()
	return "Ahora cada personaje tiene su clase. Por el arma que llevabas, eres %s: llevas %s, y tus poderes están en el libro (tecla H)." \
		% [who["name"], who["wields"]]


## Un texto de los diálogos o de las misiones, con el nombre y las palabras de su clase en su sitio.
func speak(text: String) -> String:
	return text.format(class_data()["words"]).format({"nombre": character.name if character.name != "" else "caminante"})


# --- Lo que sale del equipo -------------------------------------------------------

func player_speed() -> float:
	return GameData.PLAYER_SPEED * (1.0 + stat_value("velocidad") / 100.0)


# --- Personaje ----------------------------------------------------------------

## true si ya se pasó por la pantalla de creación (si no, el juego empieza por ella).
func has_character() -> bool:
	return character.is_created()


## Guarda el personaje hecho en la pantalla de creación y la partida, al momento. Empieza con el equipo y la barra de su clase.
## Devuelve false si el nombre no vale.
func create_character(profile: CharacterProfile) -> bool:
	var clean := CharacterProfile.sanitize_name(profile.name)
	if not CharacterProfile.is_valid_name(clean):
		return false
	character = profile.duplicate_profile()
	character.name = clean
	if _is_fresh():
		_start_as(hero_class)
	else:
		# Una partida empezada a la que solo le faltaba el nombre: lo que tiene es suyo.
		equipment = Equipment.from_dict(equipment.to_dict(), hero_class)
		_arm()
		_load_skill_bar(skill_bar.duplicate())
		_fill_bar()
	if character.created_at <= 0:
		character.created_at = int(Time.get_unix_time_from_system())
	_welcome_pending = true
	appearance_changed.emit()
	equipment_changed.emit()
	skills_changed.emit()
	save_game()
	return true


## true una sola vez tras crear el personaje, para que el mundo lo salude.
func take_welcome() -> bool:
	var pending := _welcome_pending
	_welcome_pending = false
	return pending


## Pasa al valor siguiente (step = 1) o anterior (step = -1) de un rasgo del aspecto.
## No guarda al momento: lo hace el autoguardado o el Espejo al cerrarse.
func cycle_appearance(key: String, step: int) -> void:
	character.cycle(key, step)
	appearance_changed.emit()


## Avisa de que el aspecto cambió (lo llama el Espejo, que edita Game.character).
func notify_appearance_changed() -> void:
	appearance_changed.emit()


func appearance_label(key: String) -> String:
	return character.label(key)


func appearance_color(key: String) -> Color:
	return character.color(key)


# --- Equipo y estadísticas del personaje ------------------------------------------

## Valor final de una estadística (GameData.STATS): la de su clase, lo que se ha ganado con los niveles y lo que suma el equipo.
func stat_value(stat: String) -> float:
	return base_stat(stat) + level_bonus(stat) + equipment.bonus(stat)


## Con lo que empieza su clase.
func base_stat(stat: String) -> float:
	return float(class_data()["stats"][stat])


func level_bonus(stat: String) -> float:
	return float(class_data()["growth"].get(stat, 0.0)) * (level - 1)


# --- Niveles --------------------------------------------------------------------

## La experiencia que hace falta para pasar al nivel siguiente (0 en el último).
func experience_needed() -> int:
	if level >= GameData.MAX_LEVEL:
		return 0
	var next: Vector2 = GameData.XP["next"]
	return roundi(next.x + next.y * (level - 1))


## La que da un enemigo de ese nivel, que vale `worth` veces uno normal.
func kill_experience(foe_level: int, worth := 1.0) -> int:
	var kill: Vector2 = GameData.XP["kill"]
	var amount := (kill.x + kill.y * foe_level) * worth
	if level - foe_level > int(GameData.XP["fair"]):
		amount *= float(GameData.XP["low"])
	return maxi(1, roundi(amount))


func gain_experience(amount: int) -> void:
	if level >= GameData.MAX_LEVEL or amount <= 0:
		return
	experience += amount
	var before := level
	while level < GameData.MAX_LEVEL and experience >= experience_needed():
		experience -= experience_needed()
		level += 1
	if level >= GameData.MAX_LEVEL:
		experience = 0
	if level > before:
		_match_bolt()
		_learn(before)
		leveled_up.emit(level)
	experience_changed.emit()
	save_game()


# --- Poderes y barra de habilidades ----------------------------------------------

func max_energy() -> float:
	return float(class_data()["energy"]["base"]) + float(class_data()["energy"]["level"]) * (level - 1)


## Los poderes de su clase, los sepa ya o no.
func spells() -> Array[String]:
	return GameData.powers_of(hero_class)


func knows_spell(id: String) -> bool:
	return GameData.SPELLS.has(id) and GameData.SPELLS[id]["class"] == hero_class and (all_spells or level >= int(GameData.SPELLS[id]["level"]))


## Si es un movimiento de su clase (GameData.SKILLS).
func has_move(id: String) -> bool:
	return id in class_data()["moves"]


## Si la puede poner en la barra: un movimiento de su clase o un poder que ya sabe.
func can_use(id: String) -> bool:
	return has_move(id) or knows_spell(id)


## Los que se han aprendido al pasar de ese nivel al de ahora.
func spells_since(before: int) -> Array[String]:
	var out: Array[String] = []
	for id in spells():
		var at := int(GameData.SPELLS[id]["level"])
		if at > before and at <= level:
			out.append(id)
	return out


## Los nuevos van solos a las casillas libres.
func _learn(before: int) -> void:
	var fresh := spells_since(before)
	for id in fresh:
		_fill_slot(id)
	if not fresh.is_empty():
		skills_changed.emit()


func _fill_slot(id: String) -> void:
	var free := skill_bar.find("")
	if free >= 0 and not id in skill_bar:
		skill_bar[free] = id


## Pone en las casillas libres los poderes que sabe.
func _fill_bar() -> void:
	for id in spells():
		if knows_spell(id):
			_fill_slot(id)


## Sabe todos los poderes de su clase, o solo los de su nivel (para probar).
func set_all_spells(on: bool) -> void:
	all_spells = on
	if on:
		_fill_bar()
	skills_changed.emit()


## Pone una habilidad en esa casilla ("" la vacía). Si ya estaba en otra, se cambian el sitio. Devuelve false si no se sabe o no existe.
func set_skill(place: int, id: String) -> bool:
	if place < 0 or place >= skill_bar.size() or not (id == "" or can_use(id)):
		return false
	var other := skill_bar.find(id) if id != "" else -1
	if other >= 0:
		skill_bar[other] = skill_bar[place]
	skill_bar[place] = id
	skills_changed.emit()
	return true


## Vuelve a como estaba al empezar, con los poderes que se saben en las casillas libres.
func reset_skill_bar() -> void:
	_clear_bar()
	_fill_bar()
	skills_changed.emit()


## La barra guardada. Lo que no exista, no sea de su clase, no se sepa o esté repetido, se quita; una partida de antes de los hechizos los
## encuentra puestos.
func _load_skill_bar(saved: Variant) -> void:
	if not saved is Array:
		reset_skill_bar()
		return
	for i in skill_bar.size():
		var id := str(saved[i]) if i < (saved as Array).size() else ""
		skill_bar[i] = ""
		if can_use(id) and not id in skill_bar.slice(0, i):
			skill_bar[i] = id
	skills_changed.emit()


# --- Misiones -------------------------------------------------------------------

## La misión que toca. Acabadas todas, la última, que se repite.
func mission_data() -> Dictionary:
	return GameData.MISSIONS[mission] if mission < GameData.MISSIONS.size() else GameData.LAST_MISSION


## Quién tiene que encargar la que toca ("" si ya está encargada).
func mission_giver() -> String:
	return "" if mission_taken else str(mission_data().get("from", ""))


## La acepta.
func take_mission() -> void:
	if mission_taken:
		return
	mission_taken = true
	mission_changed.emit()
	save_game()


## En qué hoguera está ahora ese personaje, y a qué distancia de ella: [número, Vector2].
func person_spot(id: String) -> Array:
	var spot: Array = []
	for one: Array in GameData.PEOPLE[id]["stands"]:
		if mission >= int(one[0]):
			spot = [one[1], one[2]]
	return spot


## Lo que cuenta cuando no tiene nada que encargar.
func person_idle(id: String) -> Array:
	var lines: Array = []
	for one: Array in GameData.PEOPLE[id]["idle"]:
		if mission >= int(one[0]):
			lines = one[1]
	return lines


## El objeto que da una misión, si es un arma, de su clase ("" si no da nada).
func mission_item(data: Dictionary) -> String:
	return GameData.suited(hero_class, data["item"]) if data.has("item") else ""


func mission_coins(data: Dictionary) -> int:
	return roundi(float(data["xp"]) * float(GameData.COINS["mission"]))


## Lo que hay que hacer, con lo que se lleva hecho.
func mission_text() -> String:
	var data := mission_data()
	var giver := mission_giver()
	if giver != "":
		return "Habla con %s (%s)" % [GameData.PEOPLE[giver]["name"], GameData.CAMPFIRES[person_spot(giver)[0]]["name"]]
	return speak(data["text"]) + (" (%d de %d)" % [mission_count, data["count"]] if int(data["count"]) > 1 else "")


## Ha pasado algo que puede contar: «derribar» (a `who`), «evitar» un golpe o «llegar» (a la zona `zone`).
func mission_event(what: String, who := "", zone := 0) -> void:
	var data := mission_data()
	if data["do"] != what or not mission_taken:
		return
	if (what == "derribar" and data["who"] != "" and data["who"] != who) or (what == "llegar" and zone != int(data["zone"])):
		return
	mission_count += 1
	if mission_count < int(data["count"]):
		mission_changed.emit()
		return
	mission_count = 0
	mission = mini(mission + 1, GameData.MISSIONS.size())
	mission_taken = not mission_data().has("from")
	mission_changed.emit()
	mission_completed.emit(data)
	gain_coins(mission_coins(data))
	gain_experience(int(data["xp"]))
	save_game()


# --- Hogueras -------------------------------------------------------------------

func is_fire_lit(which: int) -> bool:
	return which in fires


func light_fire(which: int) -> void:
	if not is_fire_lit(which):
		fires.append(which)
		fires.sort()
		save_game()


## Descansa en una encendida: ahí se despierta si cae.
func rest_at(which: int) -> void:
	if is_fire_lit(which):
		fire = which
		save_game()


# --- Monedas y mercader ---------------------------------------------------------

func gain_coins(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	coins_changed.emit()


## Las que da un enemigo de ese nivel, que vale `worth` veces uno normal.
func kill_coins(foe_level: int, worth := 1.0) -> int:
	var kill: Vector2 = GameData.COINS["kill"]
	var vary: float = GameData.COINS["vary"]
	return maxi(1, roundi((kill.x + kill.y * foe_level) * worth * randf_range(1.0 - vary, 1.0 + vary)))


static func price(id: String, item_level: int) -> int:
	var base: float = GameData.SHOP["price"][GameData.GEAR[id]["rarity"]]
	return roundi(base * (1.0 + float(GameData.SHOP["grow"]) * (item_level - 1)))


## Lo que paga el mercader por algo de la mochila.
func sell_price(uid: int) -> int:
	return maxi(1, floori(price(equipment.id_of(uid), equipment.level_of(uid)) * float(GameData.SHOP["sell"])))


## Lo que vende ahora: [{id, level, price, sold}]. Es siempre lo mismo hasta que se sube de nivel o se cumple una misión.
func shop_items() -> Array[Dictionary]:
	var key := "%d-%d-%d" % [character.created_at, level, mission]
	if key != _shop_key:
		_shop_key = key
		_shop_sold = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var chances := {}
	for from: int in GameData.SHOP["chances"]:
		if level >= from:
			chances = GameData.SHOP["chances"][from]
	var left := {}
	for id: String in GameData.GEAR:
		var part: int = chances.get(GameData.GEAR[id]["rarity"], 0)
		if part > 0 and not id in GameData.SHOP["never"] and GameData.can_wear(hero_class, id):
			left[id] = part
	var found: Array[Dictionary] = []
	while found.size() < int(GameData.SHOP["count"]) and not left.is_empty():
		var total := 0
		for id: String in left:
			total += int(left[id])
		var dice := rng.randi_range(1, total)
		for id: String in left:
			dice -= int(left[id])
			if dice <= 0:
				found.append({"id": id, "level": level, "price": price(id, level), "sold": found.size() in _shop_sold})
				left.erase(id)
				break
	return found


## Compra lo que está en ese puesto de shop_items. Devuelve false si no le llega, no le cabe o ya no está.
func buy(place: int) -> bool:
	var items := shop_items()
	if place < 0 or place >= items.size():
		return false
	var item := items[place]
	if item["sold"] or coins < int(item["price"]) or add_gear(item["id"], item["level"]) == 0:
		return false
	_shop_sold.append(place)
	gain_coins(-int(item["price"]))
	save_game()
	return true


## Vende algo de la mochila. Lo que se lleva puesto no se puede.
func sell(uid: int) -> bool:
	if not equipment.has_item(uid) or equipment.is_equipped(uid):
		return false
	var paid := sell_price(uid)
	drop_item(uid)
	gain_coins(paid)
	save_game()
	return true


## El rayo de la varita, al rango que toca por el nivel.
func _match_bolt() -> void:
	@warning_ignore("integer_division")
	set_bolt_rank(1 + (level - 1) / GameData.LEVELS_PER_BOLT)


## Lo que quita un golpe que vale `mult` veces el Ataque: {amount, crit}. `more_crit`: puntos de crítico de más.
func attack_damage(mult := 1.0, more_crit := 0.0) -> Dictionary:
	var crit := randf() * 100.0 < stat_value("critico") + more_crit
	var amount := stat_value("ataque") * mult * randf_range(1.0 - GameData.DAMAGE_SPREAD, 1.0 + GameData.DAMAGE_SPREAD)
	return {"amount": maxi(1, roundi(amount * (GameData.CRIT_MULT if crit else 1.0))), "crit": crit}


## Lo que quita de verdad al jugador un golpe de `amount`, con su Defensa.
func damage_taken(amount: float) -> int:
	return maxi(1, roundi(amount * 100.0 / (100.0 + GameData.DEFENSE_SCALE * stat_value("defensa"))))


func set_bolt_rank(rank: int) -> void:
	bolt_rank = clampi(rank, 1, GameData.BOLT_RANKS.size())
	bolt_rank_changed.emit()


## Ha derribado al rival.
func add_victory() -> void:
	victories += 1
	save_game()


## Se pone un objeto de la mochila. Si no es para su clase, no puede, y avisa con gear_refused. No guarda al momento: lo hace la
## pantalla del personaje al cerrarse (o el autoguardado).
func equip_item(uid: int) -> bool:
	if not equipment.equip(uid):
		if equipment.has_item(uid):
			gear_refused.emit(refusal(equipment.id_of(uid)))
		return false
	equipment_changed.emit()
	return true


## Por qué no se puede poner ese objeto alguien de su clase ("" si puede).
func refusal(id: String) -> String:
	if GameData.can_wear(hero_class, id) or not GameData.GEAR.has(id):
		return ""
	var owner := GameData.class_of(GameData.class_for(GameData.GEAR[id]["model"]))
	return "«%s» es para un %s: un %s solo lleva %s" % [GameData.GEAR[id]["name"], str(owner["name"]).to_lower(), str(class_data()["name"]).to_lower(),
		class_data()["wields"]]


## Si no tiene ningún arma que se pueda poner, le da la de iniciado de su clase; y si no lleva ninguna, se pone la mejor que tenga.
func _arm() -> void:
	if equipment.equipped_uid("arma") != 0:
		return
	if not equipment.has_weapon():
		equipment.add(class_data()["gear"]["equipped"][0])
	var best := 0
	for item in equipment.bag("arma"):
		if equipment.can_wear(item["uid"]) and (best == 0 or equipment.stats_of(item["uid"]).get("ataque", 0) > equipment.stats_of(best).get("ataque", 0)):
			best = item["uid"]
	equipment.equip(best)


func unequip_slot(slot: String) -> bool:
	if not equipment.unequip(slot):
		return false
	equipment_changed.emit()
	return true


## Da un objeto al jugador (tienda, recompensa…). Devuelve su uid, o 0 si no existe o la
## mochila está llena.
func add_gear(id: String, item_level := 1) -> int:
	var uid := equipment.add(id, item_level)
	if uid > 0:
		equipment_changed.emit()
	return uid


## Tira un objeto de la mochila, para siempre. Lo que se lleva puesto no se puede.
func drop_item(uid: int) -> bool:
	if equipment.is_equipped(uid) or not equipment.remove(uid):
		return false
	equipment_changed.emit()
	return true


# --- Guardado ---------------------------------------------------------------

func to_save_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"victories": victories,
		"level": level,
		"experience": experience,
		"mission": mission,
		"mission_count": mission_count,
		"mission_taken": mission_taken,
		"coins": coins,
		"fires": fires.duplicate(),
		"fire": fire,
		"shop_key": _shop_key,
		"shop_sold": _shop_sold.duplicate(),
		"skill_bar": skill_bar.duplicate(),
		"character": character.to_dict(),
		"equipment": equipment.to_dict(),
	}


## Carga un diccionario guardado. Ignora claves desconocidas y valores raros,
## para que partidas antiguas sigan funcionando cuando cambie el contenido.
func from_save_dict(data: Dictionary) -> void:
	reset_state()
	var version := int(data.get("version", 0))
	if version < 2 or version > SAVE_VERSION:
		return  # Partida de la versión 2D (o de una más nueva que esta): se empieza de cero.
	victories = maxi(int(data.get("victories", 0)), 0)
	level = clampi(int(data.get("level", 1)), 1, GameData.MAX_LEVEL)
	experience = clampi(int(data.get("experience", 0)), 0, maxi(experience_needed() - 1, 0))
	_match_bolt()
	if version >= 3:
		character = CharacterProfile.from_dict(data.get("character", {}))
	else:
		# Versión 2: el aspecto ya existía, pero sin nombre. Se conserva y el personaje queda
		# sin crear: la pantalla de creación pide el nombre con ese aspecto ya puesto.
		character.load_appearance(data.get("appearance", {}))
	if version < 7:
		var who := Equipment.guess_class(data.get("equipment"))
		character.hero_class = who if who != "" else GameData.DEFAULT_CLASS
		_class_pending = character.is_created()
	_start_as(hero_class)
	_load_skill_bar(data.get("skill_bar"))
	if version < 7:
		# En el sitio de lo que ya no es suyo, lo que sabe su clase.
		_fill_bar()
	mission = clampi(int(data.get("mission", 0)), 0, GameData.MISSIONS.size())
	mission_count = clampi(int(data.get("mission_count", 0)), 0, int(mission_data()["count"]) - 1)
	# Las de antes de que hubiera personajes ya la tenían en marcha.
	mission_taken = bool(data.get("mission_taken", version >= 6)) or not mission_data().has("from")
	coins = maxi(int(data.get("coins", 0)), 0)
	for one: Variant in _list(data, "fires"):
		var which := int(one) if one is float or one is int else -1
		if which > 0 and which < GameData.CAMPFIRES.size() and not which in fires:
			fires.append(which)
	fires.sort()
	fire = int(data.get("fire", 0)) if is_fire_lit(int(data.get("fire", 0))) else 0
	_shop_key = str(data.get("shop_key", ""))
	for one: Variant in _list(data, "shop_sold"):
		if one is float or one is int:
			_shop_sold.append(int(one))
	# Las partidas de antes del equipo (v2 y v3) se quedan con el equipo inicial.
	if version >= 4:
		equipment = Equipment.from_dict(data.get("equipment", {}), hero_class)
		if version < 5:
			equipment.add_missing_starters()
		if version < 7 and not equipment.has_weapon():
			_arm()


static func _list(data: Dictionary, key: String) -> Array:
	var value: Variant = data.get(key, [])
	return value if value is Array else []


## Escribe la partida sin riesgo de dejarla a medias: primero en un archivo temporal y,
## si salió bien, la partida anterior pasa a ser la copia (backup_path) y el temporal
## ocupa su lugar. Si se corta en medio, queda la partida anterior o su copia.
func save_game() -> void:
	if not save_enabled:
		return
	var data := to_save_dict()
	var temp := _temp_path()
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar la partida: %s" % error_string(FileAccess.get_open_error()))
		return
	var written := file.store_string(JSON.stringify(data))
	file.close()
	if not written:
		push_warning("No se pudo escribir la partida.")
		return
	if FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(save_path, backup_path())
	var err := DirAccess.rename_absolute(temp, save_path)
	if err != OK:
		push_warning("No se pudo guardar la partida: %s" % error_string(err))
		return


## Carga la partida; si está dañada o no está, prueba con la copia.
func load_game() -> void:
	if not save_enabled:
		return
	for path in [save_path, backup_path()]:
		var data := _read_save(path)
		if data.is_empty():
			continue
		from_save_dict(data)
		_keep_old(path, int(data.get("version", 0)))
		return


## Antes de guardar encima con el formato nuevo, deja aparte la partida del formato viejo.
func _keep_old(path: String, version: int) -> void:
	var copy := "%s.v%d.json" % [save_path.get_basename(), version]
	if version < SAVE_VERSION and not FileAccess.file_exists(copy):
		DirAccess.copy_absolute(path, copy)


## Copia de la partida anterior (save.bak.json junto a save.json).
func backup_path() -> String:
	return save_path.get_basename() + ".bak.json"


func _temp_path() -> String:
	return save_path.get_basename() + ".tmp.json"


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Partida dañada en %s." % path)
		return {}
	return parsed


## Borra la partida y su copia. La próxima vez el juego empieza por la creación de
## personaje.
func delete_save() -> void:
	reset_state()
	if not save_enabled:
		return
	for path in [save_path, backup_path(), _temp_path()]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
