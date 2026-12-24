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

## Partida en disco (JSON). Junto a ella van «.bak.json», la copia de la partida anterior
## (si un guardado se corta a medias, se carga esa), y «.tmp.json», donde se escribe
## antes de reemplazarla. user:// en Windows es %APPDATA%/Godot/app_userdata/<proyecto>.
const SAVE_PATH := "user://save.json"
## 4: el equipo va en "equipment". 3: el personaje (nombre y aspecto) va en "character".
## 2: solo había "appearance".
## 5: hay armadura y armas de iniciado; a las de antes se les meten en la mochila.
## 6: ya no hay hongos ni nada de lo que daban (esencia, círculos, mejoras y gólems). De las de antes se conservan el
## personaje y el equipo, y queda una copia tal cual en save.v<versión>.json.
const SAVE_VERSION := 6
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
## Rango del rayo de la varita, desde 1 (GameData.BOLT_RANKS). Sube con el nivel (LEVELS_PER_BOLT), así que no se guarda.
var bolt_rank := 1
## El personaje: nombre y aspecto (ver CharacterProfile). Se crea en la pantalla de
## creación y su aspecto se cambia después en el Espejo.
var character := CharacterProfile.new()
## Equipo: mochila y objetos puestos (ver Equipment).
var equipment := Equipment.starter()
## Atajo al aspecto del personaje (el mismo diccionario, no una copia).
var appearance: Dictionary:
	get:
		return character.appearance

var _welcome_pending := false
var _autosave_timer := 0.0


func _init() -> void:
	reset_state()


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]:
		save_game()


func reset_state() -> void:
	victories = 0
	level = 1
	experience = 0
	mission = 0
	mission_count = 0
	_match_bolt()
	character = CharacterProfile.new()
	equipment = Equipment.starter()


# --- Lo que sale del equipo -------------------------------------------------------

func player_speed() -> float:
	return GameData.PLAYER_SPEED * (1.0 + equipment.bonus("velocidad") / 100.0)


# --- Personaje ----------------------------------------------------------------

## true si ya se pasó por la pantalla de creación (si no, el juego empieza por ella).
func has_character() -> bool:
	return character.is_created()


## Guarda el personaje hecho en la pantalla de creación y la partida, al momento.
## Devuelve false si el nombre no vale.
func create_character(profile: CharacterProfile) -> bool:
	var clean := CharacterProfile.sanitize_name(profile.name)
	if not CharacterProfile.is_valid_name(clean):
		return false
	character = profile.duplicate_profile()
	character.name = clean
	if character.created_at <= 0:
		character.created_at = int(Time.get_unix_time_from_system())
	_welcome_pending = true
	appearance_changed.emit()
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

## Valor final de una estadística (GameData.STATS): la base, lo que se ha ganado con los niveles y lo que suma el equipo.
func stat_value(stat: String) -> float:
	return float(GameData.STATS[stat]["base"]) + level_bonus(stat) + equipment.bonus(stat)


func level_bonus(stat: String) -> float:
	return float(GameData.LEVEL_GROWTH.get(stat, 0.0)) * (level - 1)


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
		leveled_up.emit(level)
	experience_changed.emit()
	save_game()


# --- Misiones -------------------------------------------------------------------

## La misión que toca. Acabadas todas, la última, que se repite.
func mission_data() -> Dictionary:
	return GameData.MISSIONS[mission] if mission < GameData.MISSIONS.size() else GameData.LAST_MISSION


## Lo que hay que hacer, con lo que se lleva hecho.
func mission_text() -> String:
	var data := mission_data()
	return data["text"] + (" (%d de %d)" % [mission_count, data["count"]] if int(data["count"]) > 1 else "")


## Ha pasado algo que puede contar: «derribar» (a `who`), «evitar» un golpe o «llegar» (a la zona `zone`).
func mission_event(what: String, who := "", zone := 0) -> void:
	var data := mission_data()
	if data["do"] != what:
		return
	if (what == "derribar" and data["who"] != "" and data["who"] != who) or (what == "llegar" and zone < int(data["zone"])):
		return
	mission_count += 1
	if mission_count < int(data["count"]):
		mission_changed.emit()
		return
	mission_count = 0
	mission = mini(mission + 1, GameData.MISSIONS.size())
	mission_changed.emit()
	mission_completed.emit(data)
	gain_experience(int(data["xp"]))
	save_game()


## El rayo de la varita, al rango que toca por el nivel.
func _match_bolt() -> void:
	@warning_ignore("integer_division")
	set_bolt_rank(1 + (level - 1) / GameData.LEVELS_PER_BOLT)


## Lo que quita un golpe que vale `mult` veces el Ataque: {amount, crit}.
func attack_damage(mult := 1.0) -> Dictionary:
	var crit := randf() * 100.0 < stat_value("critico")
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


## Se pone un objeto de la mochila. No guarda al momento: lo hace la pantalla del
## personaje al cerrarse (o el autoguardado).
func equip_item(uid: int) -> bool:
	if not equipment.equip(uid):
		return false
	equipment_changed.emit()
	return true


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
	mission = clampi(int(data.get("mission", 0)), 0, GameData.MISSIONS.size())
	mission_count = clampi(int(data.get("mission_count", 0)), 0, int(mission_data()["count"]) - 1)
	# Las partidas de antes del equipo (v2 y v3) se quedan con el equipo inicial.
	if version >= 4:
		equipment = Equipment.from_dict(data.get("equipment", {}))
		if version < 5:
			equipment.add_missing_starters()
	if version >= 3:
		character = CharacterProfile.from_dict(data.get("character", {}))
	else:
		# Versión 2: el aspecto ya existía, pero sin nombre. Se conserva y el personaje queda
		# sin crear: la pantalla de creación pide el nombre con ese aspecto ya puesto.
		character.load_appearance(data.get("appearance", {}))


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
