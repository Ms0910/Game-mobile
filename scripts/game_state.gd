extends Node
## Autoload «Game»: estado persistente de la partida, economía, guardado y progreso offline.
## El mundo 3D (jugador, gólems, parcelas) llama a estos métodos; aquí no hay nada visual,
## así que se puede probar sin pantalla.

signal pad_completed(pad_id: String)
## El aspecto del personaje cambió (Espejo): el modelo del mundo se vuelve a dibujar.
signal appearance_changed
## Se puso, se quitó o se consiguió un objeto de equipo.
signal equipment_changed

## Partida en disco (JSON). Junto a ella van «.bak.json», la copia de la partida anterior
## (si un guardado se corta a medias, se carga esa), y «.tmp.json», donde se escribe
## antes de reemplazarla. user:// en Windows es %APPDATA%/Godot/app_userdata/<proyecto>.
const SAVE_PATH := "user://save.json"
## 4: el equipo va en "equipment". 3: el personaje (nombre y aspecto) va en "character".
## 2: solo había "appearance".
## 5: hay armadura y armas de iniciado; a las de antes se les meten en la mochila.
const SAVE_VERSION := 5
const AUTOSAVE_INTERVAL := 10.0
const MAX_OFFLINE_SECONDS := 8.0 * 3600.0
const MIN_OFFLINE_SECONDS := 10.0
const PAD_MIN_RATE := 12.0
const PAD_FILL_SECONDS := 1.2

## Desactívalo en pruebas para no tocar el guardado real.
var save_enabled := true
## Dónde se guarda; las pruebas usan otro archivo.
var save_path := SAVE_PATH

var esencia := 0.0
var carried: Array[int] = []
var altar_queue: Array[int] = []
var altar_pile := 0.0
var pads_paid: Dictionary = {}
var pads_done: Dictionary = {}
var upgrade_levels: Dictionary = {}
var total_esencia := 0.0
var total_harvested := 0
## El personaje: nombre y aspecto (ver CharacterProfile). Se crea en la pantalla de
## creación y su aspecto se cambia después en el Espejo.
var character := CharacterProfile.new()
## Equipo: mochila y objetos puestos (ver Equipment).
var equipment := Equipment.starter()
## Atajo al aspecto del personaje (el mismo diccionario, no una copia).
var appearance: Dictionary:
	get:
		return character.appearance

## Resumen del último progreso offline, para que la interfaz lo muestre una vez.
var pending_offline_report: Dictionary = {}

var _welcome_pending := false
var _altar_timer := 0.0
var _autosave_timer := 0.0
var _last_saved_at := 0.0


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
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			# En móvil el juego se congela en segundo plano: al volver aplicamos el tiempo perdido.
			_apply_offline_since_last_save()


func reset_state() -> void:
	esencia = 0.0
	carried.clear()
	altar_queue.clear()
	altar_pile = 0.0
	_altar_timer = 0.0
	pads_paid.clear()
	pads_done.clear()
	for id in GameData.PADS:
		pads_paid[id] = 0.0
		pads_done[id] = 0
	upgrade_levels.clear()
	for id in GameData.UPGRADES:
		upgrade_levels[id] = 0
	total_esencia = 0.0
	total_harvested = 0
	pending_offline_report = {}
	character = CharacterProfile.new()
	equipment = Equipment.starter()


# --- Estadísticas derivadas de las mejoras y del equipo ------------------------

func carry_capacity() -> int:
	return GameData.PLAYER_CAPACITY + 2 * upgrade_levels["capacidad"] + int(equipment.bonus("carga"))


func player_speed() -> float:
	return GameData.PLAYER_SPEED * (1.0 + 0.10 * upgrade_levels["velocidad"] + equipment.bonus("velocidad") / 100.0)


func regrow_time(patch_id: String) -> float:
	return GameData.PATCHES[patch_id]["regrow"] * pow(0.88, upgrade_levels["crecimiento"])


func value_mult() -> float:
	return 1.0 + 0.25 * upgrade_levels["valor"] + equipment.bonus("esencia") / 100.0


func golem_count() -> int:
	return pads_done["invocacion"]


func golem_capacity() -> int:
	return GameData.GOLEM_CAPACITY + 2 * upgrade_levels["golem_capacidad"]


func golem_speed() -> float:
	return GameData.GOLEM_SPEED * (1.0 + 0.15 * upgrade_levels["golem_velocidad"])


# --- Carga del jugador ------------------------------------------------------

func can_carry_more() -> bool:
	return carried.size() < carry_capacity()


func add_carried(item_type: int) -> bool:
	if not can_carry_more():
		return false
	carried.append(item_type)
	total_harvested += 1
	return true


## Saca el objeto de arriba de la pila. Devuelve -1 si no lleva nada.
func pop_carried() -> int:
	if carried.is_empty():
		return -1
	return carried.pop_back()


# --- Altar ------------------------------------------------------------------

func deposit_at_altar(item_type: int) -> void:
	altar_queue.append(item_type)


## Transforma esporas en esencia, una cada ALTAR_PROCESS_TIME. Devuelve cuántas procesó.
func process_altar(dt: float) -> int:
	if altar_queue.is_empty():
		_altar_timer = 0.0
		return 0
	_altar_timer += dt
	var processed := 0
	while _altar_timer >= GameData.ALTAR_PROCESS_TIME and not altar_queue.is_empty():
		_altar_timer -= GameData.ALTAR_PROCESS_TIME
		var item_type: int = altar_queue.pop_front()
		altar_pile += GameData.item_value(item_type) * value_mult()
		processed += 1
	return processed


## Recoge el montón de esencia del altar. Devuelve la cantidad recogida.
func collect_pile() -> float:
	var amount := altar_pile
	if amount <= 0.0:
		return 0.0
	altar_pile = 0.0
	add_esencia(amount)
	return amount


func add_esencia(amount: float) -> void:
	esencia += amount
	total_esencia += amount


# --- Círculos rúnicos ---------------------------------------------------------

func is_pad_done(pad_id: String) -> bool:
	var def: Dictionary = GameData.PADS[pad_id]
	if def.get("repeatable", false):
		return pads_done[pad_id] >= def.get("max", 1)
	return pads_done[pad_id] > 0


func requirements_met(requires: Array) -> bool:
	for req in requires:
		if pads_done[req] <= 0:
			return false
	return true


## Un círculo se ve si sus requisitos están completos y él aún no.
func is_pad_visible(pad_id: String) -> bool:
	return requirements_met(GameData.PADS[pad_id]["requires"]) and not is_pad_done(pad_id)


func pad_cost(pad_id: String) -> float:
	var def: Dictionary = GameData.PADS[pad_id]
	if def.get("repeatable", false):
		return ceilf(def["cost"] * pow(def["growth"], pads_done[pad_id]))
	return def["cost"]


func pad_remaining(pad_id: String) -> float:
	return maxf(pad_cost(pad_id) - pads_paid[pad_id], 0.0)


## Paga esencia poco a poco mientras el jugador está encima. Devuelve true al completarlo.
func pay_into_pad(pad_id: String, dt: float) -> bool:
	var def: Dictionary = GameData.PADS[pad_id]
	if def.get("coming_soon", false) or not is_pad_visible(pad_id):
		return false
	var cost := pad_cost(pad_id)
	var rate := maxf(cost / PAD_FILL_SECONDS, PAD_MIN_RATE)
	var amount := minf(minf(rate * dt, esencia), pad_remaining(pad_id))
	if amount > 0.0:
		esencia -= amount
		pads_paid[pad_id] += amount
	if pads_paid[pad_id] >= cost - 0.0001:
		pads_paid[pad_id] = 0.0
		pads_done[pad_id] += 1
		pad_completed.emit(pad_id)
		return true
	return false


func is_patch_unlocked(patch_id: String) -> bool:
	var req: String = GameData.PATCHES[patch_id].get("requires", "")
	return req == "" or pads_done[req] > 0


# --- Mejoras ----------------------------------------------------------------

func upgrade_cost(upgrade_id: String) -> float:
	var def: Dictionary = GameData.UPGRADES[upgrade_id]
	return ceilf(def["cost"] * pow(def["growth"], upgrade_levels[upgrade_id]))


func is_upgrade_maxed(upgrade_id: String) -> bool:
	return upgrade_levels[upgrade_id] >= GameData.UPGRADES[upgrade_id]["max"]


func is_upgrade_available(upgrade_id: String) -> bool:
	if GameData.UPGRADES[upgrade_id].get("requires_golems", false) and golem_count() == 0:
		return false
	return true


func can_buy_upgrade(upgrade_id: String) -> bool:
	return is_upgrade_available(upgrade_id) and not is_upgrade_maxed(upgrade_id) and esencia >= upgrade_cost(upgrade_id)


func buy_upgrade(upgrade_id: String) -> bool:
	if not can_buy_upgrade(upgrade_id):
		return false
	esencia -= upgrade_cost(upgrade_id)
	upgrade_levels[upgrade_id] += 1
	return true


# --- Progreso offline -------------------------------------------------------

## Esencia por segundo que generan los gólems trabajando solos.
## Cada gólem va a la parcela más valiosa con hongos libres; cada parcela
## solo da tantos hongos como le permite su tiempo de crecimiento.
func estimate_golem_esencia_rate() -> float:
	var golems_left := float(golem_count())
	if golems_left <= 0.0:
		return 0.0
	var patch_ids: Array = []
	for id in GameData.PATCHES:
		if is_patch_unlocked(id):
			patch_ids.append(id)
	patch_ids.sort_custom(func(a, b):
		return GameData.item_value(GameData.PATCHES[a]["item"]) > GameData.item_value(GameData.PATCHES[b]["item"]))

	var deposit_pos := GameData.ALTAR_POS + GameData.ALTAR_DEPOSIT_OFFSET
	var capacity := float(golem_capacity())
	var rate := 0.0
	for id in patch_ids:
		if golems_left <= 0.0:
			break
		var def: Dictionary = GameData.PATCHES[id]
		var distance: float = (def["center"] as Vector3).distance_to(deposit_pos)
		var cycle := capacity * GameData.GOLEM_HARVEST_INTERVAL + 2.0 * distance / golem_speed() + capacity * GameData.GOLEM_DEPOSIT_INTERVAL
		var per_golem := capacity / cycle
		var supply: float = def["cols"] * def["rows"] / regrow_time(id)
		var golems_used := minf(golems_left, supply / per_golem)
		rate += golems_used * per_golem * GameData.item_value(def["item"]) * value_mult()
		golems_left -= golems_used
	return rate


## Aplica el tiempo ausente: el altar termina su cola y los gólems siguen trabajando.
## Todo va al montón del altar, para que el jugador lo recoja al volver.
func apply_offline_progress(seconds: float) -> Dictionary:
	seconds = clampf(seconds, 0.0, MAX_OFFLINE_SECONDS)
	if seconds <= 0.0:
		return {}
	var pile_before := altar_pile
	process_altar(seconds)
	altar_pile += estimate_golem_esencia_rate() * seconds
	var gained := altar_pile - pile_before
	pending_offline_report = {"seconds": seconds, "esencia": gained}
	return pending_offline_report


func take_offline_report() -> Dictionary:
	var report := pending_offline_report
	pending_offline_report = {}
	return report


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

## Valor final de una estadística (GameData.STATS): la base más el equipo y, en las del
## bosque, las mejoras de la Herbolaria. Velocidad y esencia son el % de más sobre lo
## normal.
func stat_value(stat: String) -> float:
	match stat:
		"carga":
			return carry_capacity()
		"velocidad":
			return roundf((player_speed() / GameData.PLAYER_SPEED - 1.0) * 1000.0) / 10.0
		"esencia":
			return roundf((value_mult() - 1.0) * 1000.0) / 10.0
	return float(GameData.STATS[stat]["base"]) + equipment.bonus(stat)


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
func add_gear(id: String) -> int:
	var uid := equipment.add(id)
	if uid > 0:
		equipment_changed.emit()
	return uid


# --- Guardado ---------------------------------------------------------------

func to_save_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"esencia": esencia,
		"carried": carried,
		"altar_queue": altar_queue,
		"altar_pile": altar_pile,
		"pads_paid": pads_paid,
		"pads_done": pads_done,
		"upgrade_levels": upgrade_levels,
		"total_esencia": total_esencia,
		"total_harvested": total_harvested,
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
	esencia = maxf(float(data.get("esencia", 0.0)), 0.0)
	altar_pile = maxf(float(data.get("altar_pile", 0.0)), 0.0)
	total_esencia = float(data.get("total_esencia", 0.0))
	total_harvested = int(data.get("total_harvested", 0))
	_merge(pads_paid, data.get("pads_paid", {}), false)
	_merge(pads_done, data.get("pads_done", {}), true)
	_merge(upgrade_levels, data.get("upgrade_levels", {}), true)
	for id in upgrade_levels:
		upgrade_levels[id] = clampi(upgrade_levels[id], 0, GameData.UPGRADES[id]["max"])
	# Antes que la carga, porque el equipo cambia cuántas esporas caben. Las partidas de
	# antes del equipo (v2 y v3) se quedan con el equipo inicial.
	if version >= 4:
		equipment = Equipment.from_dict(data.get("equipment", {}))
		if version < 5:
			equipment.add_missing_starters()
	_load_items(carried, data.get("carried", []))
	_load_items(altar_queue, data.get("altar_queue", []))
	while carried.size() > carry_capacity():
		carried.pop_back()
	for id in pads_done:
		var def: Dictionary = GameData.PADS[id]
		pads_done[id] = clampi(pads_done[id], 0, def.get("max", 1) if def.get("repeatable", false) else 1)
	if version >= 3:
		character = CharacterProfile.from_dict(data.get("character", {}))
	else:
		# Versión 2: el aspecto ya existía, pero sin nombre. Se conserva y el personaje queda
		# sin crear: la pantalla de creación pide el nombre con ese aspecto ya puesto, y el
		# progreso sigue intacto.
		character.load_appearance(data.get("appearance", {}))


func _load_items(target: Array[int], source: Variant) -> void:
	if typeof(source) != TYPE_ARRAY:
		return
	for value in source:
		var item_type := int(value)
		if item_type >= 0 and item_type < GameData.ITEM_TYPES.size():
			target.append(item_type)


func _merge(target: Dictionary, source: Variant, as_int: bool) -> void:
	if typeof(source) != TYPE_DICTIONARY:
		return
	for key in target:
		if source.has(key):
			var value := float(source[key])
			target[key] = int(value) if as_int else value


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
	_last_saved_at = data["saved_at"]


## Carga la partida; si está dañada o no está, prueba con la copia.
func load_game() -> void:
	if not save_enabled:
		return
	for path in [save_path, backup_path()]:
		var data := _read_save(path)
		if data.is_empty():
			continue
		from_save_dict(data)
		_last_saved_at = float(data.get("saved_at", 0.0))
		_apply_offline_since_last_save()
		return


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
	_last_saved_at = 0.0
	if not save_enabled:
		return
	for path in [save_path, backup_path(), _temp_path()]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _apply_offline_since_last_save() -> void:
	if _last_saved_at <= 0.0:
		return
	var elapsed := Time.get_unix_time_from_system() - _last_saved_at
	if elapsed >= MIN_OFFLINE_SECONDS:
		apply_offline_progress(elapsed)
		save_game()
