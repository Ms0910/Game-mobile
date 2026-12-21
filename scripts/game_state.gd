extends Node
## Autoload «Game»: estado persistente de la partida, economía, guardado y progreso offline.
## El mundo 3D (jugador, gólems, parcelas) llama a estos métodos; aquí no hay nada visual,
## así que se puede probar sin pantalla.

signal pad_completed(pad_id: String)
signal appearance_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2
const AUTOSAVE_INTERVAL := 10.0
const MAX_OFFLINE_SECONDS := 8.0 * 3600.0
const MIN_OFFLINE_SECONDS := 10.0
const PAD_MIN_RATE := 12.0
const PAD_FILL_SECONDS := 1.2

## Desactívalo en pruebas para no tocar el guardado real.
var save_enabled := true

var esencia := 0.0
var carried: Array[int] = []
var altar_queue: Array[int] = []
var altar_pile := 0.0
var pads_paid: Dictionary = {}
var pads_done: Dictionary = {}
var upgrade_levels: Dictionary = {}
var total_esencia := 0.0
var total_harvested := 0
## Aspecto del protagonista (se cambia en el Espejo). Claves de APPEARANCE_KEYS; los
## colores van en hexadecimal.
var appearance: Dictionary = {}
const APPEARANCE_KEYS := ["pelo", "color_pelo", "color_piel", "cejas", "ojos", "color_ojos", "nariz", "barba",
	"boca", "orejas"]

## Resumen del último progreso offline, para que la interfaz lo muestre una vez.
var pending_offline_report: Dictionary = {}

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
	appearance = default_appearance()


# --- Estadísticas derivadas de las mejoras ------------------------------------

func carry_capacity() -> int:
	return GameData.PLAYER_CAPACITY + 2 * upgrade_levels["capacidad"]


func player_speed() -> float:
	return GameData.PLAYER_SPEED * (1.0 + 0.10 * upgrade_levels["velocidad"])


func regrow_time(patch_id: String) -> float:
	return GameData.PATCHES[patch_id]["regrow"] * pow(0.88, upgrade_levels["crecimiento"])


func value_mult() -> float:
	return 1.0 + 0.25 * upgrade_levels["valor"]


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


# --- Aspecto del protagonista (Espejo) ----------------------------------------

func default_appearance() -> Dictionary:
	return {
		"pelo": HeroModel.DEFAULT_HAIR,
		"color_pelo": (GameData.HAIR_COLORS[0]["color"] as Color).to_html(false),
		"cejas": HeroModel.DEFAULT_FACE["cejas"],
		"ojos": HeroModel.DEFAULT_FACE["ojos"],
		"color_ojos": (GameData.EYE_COLORS[0]["color"] as Color).to_html(false),
		"color_piel": (GameData.SKIN_COLORS[0]["color"] as Color).to_html(false),
		"nariz": HeroModel.DEFAULT_FACE["nariz"],
		"orejas": HeroModel.DEFAULT_FACE["orejas"],
		"barba": HeroModel.DEFAULT_FACE["barba"],
		"boca": HeroModel.DEFAULT_FACE["boca"],
	}


## Valores que puede tomar cada clave del aspecto, en el orden en que se recorren.
func appearance_options(key: String) -> Array:
	match key:
		"pelo":
			return HeroModel.hair_names()
		"cejas":
			return HeroModel.BROW_STYLES
		"ojos":
			return HeroModel.EYE_STYLES
		"boca":
			return HeroModel.MOUTH_STYLES
		"color_pelo":
			return GameData.HAIR_COLORS.map(func(c): return (c["color"] as Color).to_html(false))
		"color_ojos":
			return GameData.EYE_COLORS.map(func(c): return (c["color"] as Color).to_html(false))
		"color_piel":
			return GameData.SKIN_COLORS.map(func(c): return (c["color"] as Color).to_html(false))
		"nariz":
			return HeroModel.NOSE_STYLES
		"orejas":
			return HeroModel.EAR_STYLES
		"barba":
			return HeroModel.BEARD_STYLES
	return []


## Pasa al valor siguiente (step = 1) o anterior (step = -1) de una clave del aspecto.
func cycle_appearance(key: String, step: int) -> void:
	var options := appearance_options(key)
	if options.is_empty():
		return
	var index := options.find(appearance.get(key, ""))
	appearance[key] = options[wrapi(index + step, 0, options.size())]
	appearance_changed.emit()
	save_game()


## Nombre para enseñar del valor actual de una clave («Ondulado», «Caoba»…).
func appearance_label(key: String) -> String:
	var value: String = appearance.get(key, "")
	var presets: Array = {"color_pelo": GameData.HAIR_COLORS, "color_ojos": GameData.EYE_COLORS,
		"color_piel": GameData.SKIN_COLORS}.get(key, [])
	for preset in presets:
		if (preset["color"] as Color).to_html(false) == value:
			return preset["name"]
	return GameData.STYLE_NAMES.get(value, value.capitalize())


func appearance_color(key: String) -> Color:
	return Color.html(appearance.get(key, "ffffff"))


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
		"appearance": appearance,
	}


## Carga un diccionario guardado. Ignora claves desconocidas y valores raros,
## para que partidas antiguas sigan funcionando cuando cambie el contenido.
func from_save_dict(data: Dictionary) -> void:
	reset_state()
	if int(data.get("version", 0)) != SAVE_VERSION:
		return  # Partida de la versión 2D: se empieza de cero.
	esencia = maxf(float(data.get("esencia", 0.0)), 0.0)
	altar_pile = maxf(float(data.get("altar_pile", 0.0)), 0.0)
	total_esencia = float(data.get("total_esencia", 0.0))
	total_harvested = int(data.get("total_harvested", 0))
	_load_items(carried, data.get("carried", []))
	_load_items(altar_queue, data.get("altar_queue", []))
	while carried.size() > carry_capacity():
		carried.pop_back()
	_merge(pads_paid, data.get("pads_paid", {}), false)
	_merge(pads_done, data.get("pads_done", {}), true)
	_merge(upgrade_levels, data.get("upgrade_levels", {}), true)
	for id in upgrade_levels:
		upgrade_levels[id] = clampi(upgrade_levels[id], 0, GameData.UPGRADES[id]["max"])
	for id in pads_done:
		var def: Dictionary = GameData.PADS[id]
		pads_done[id] = clampi(pads_done[id], 0, def.get("max", 1) if def.get("repeatable", false) else 1)
	var saved_look: Variant = data.get("appearance", {})
	if typeof(saved_look) == TYPE_DICTIONARY:
		for key in APPEARANCE_KEYS:
			if saved_look.has(key) and appearance_options(key).has(saved_look[key]):
				appearance[key] = saved_look[key]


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


func save_game() -> void:
	if not save_enabled:
		return
	var data := to_save_dict()
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar la partida: %s" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(data))
	_last_saved_at = data["saved_at"]


func load_game() -> void:
	if not save_enabled or not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Partida guardada dañada; se empieza de cero.")
		return
	from_save_dict(parsed)
	_last_saved_at = float(parsed.get("saved_at", 0.0))
	_apply_offline_since_last_save()


func delete_save() -> void:
	reset_state()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	_last_saved_at = 0.0
	save_game()


func _apply_offline_since_last_save() -> void:
	if _last_saved_at <= 0.0:
		return
	var elapsed := Time.get_unix_time_from_system() - _last_saved_at
	if elapsed >= MIN_OFFLINE_SECONDS:
		apply_offline_progress(elapsed)
		save_game()
