extends Node
## Autoload «Game»: estado de la partida, simulación, compras, guardado y progreso offline.
## No depende de la interfaz: la interfaz lee de aquí y llama a sus métodos.

signal zone_completed(zone_id: String)
signal golem_fabricated(golem_id: String, amount: int)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1
const AUTOSAVE_INTERVAL := 10.0
const MAX_OFFLINE_SECONDS := 8.0 * 3600.0
const MIN_OFFLINE_SECONDS := 10.0
const OFFLINE_STEP_SECONDS := 5.0
const OFFLINE_MAX_STEPS := 2000

## Desactívalo en pruebas para no tocar el guardado real.
var save_enabled := true

var resources: Dictionary = {}
var mushrooms: Dictionary = {}
var golems: Dictionary = {}
var golems_purifying: Dictionary = {}
var fabrication_progress: Dictionary = {}
var zone_progress: Dictionary = {}
var zones_completed: Dictionary = {}
var upgrades: Dictionary = {}
var total_taps := 0
var total_esporas_earned := 0.0

## Resumen del último progreso offline, para que la interfaz lo muestre una vez.
## Formato: {"seconds": float, "gains": {recurso: cantidad}} o vacío.
var pending_offline_report: Dictionary = {}

var _autosave_timer := 0.0
var _last_saved_at := 0.0


func _init() -> void:
	reset_state()


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	simulate(delta)
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			# En móvil el juego no avanza en segundo plano: al volver aplicamos el tiempo perdido.
			_apply_offline_since_last_save()


func reset_state() -> void:
	resources.clear()
	for id in GameData.RESOURCES:
		resources[id] = 0.0
	mushrooms.clear()
	for id in GameData.MUSHROOMS:
		mushrooms[id] = 0
	golems.clear()
	golems_purifying.clear()
	fabrication_progress.clear()
	for id in GameData.GOLEMS:
		golems[id] = 0
		golems_purifying[id] = 0
		fabrication_progress[id] = 0.0
	zone_progress.clear()
	zones_completed.clear()
	for zone in GameData.ZONES:
		zone_progress[zone["id"]] = 0.0
		zones_completed[zone["id"]] = false
	upgrades.clear()
	for id in GameData.UPGRADES:
		upgrades[id] = false
	total_taps = 0
	total_esporas_earned = 0.0
	pending_offline_report = {}


# --- Simulación -------------------------------------------------------------

func simulate(dt: float) -> void:
	if dt <= 0.0:
		return
	var rates := get_resource_rates()
	for id in rates:
		add_resource(id, rates[id] * dt)

	var zone := get_active_zone()
	if not zone.is_empty():
		var zone_id: String = zone["id"]
		zone_progress[zone_id] = minf(zone_progress[zone_id] + get_purify_rate() * dt, zone["blight"])
		if zone_progress[zone_id] >= zone["blight"]:
			_complete_zone(zone_id)

	for id in GameData.GOLEMS:
		var def: Dictionary = GameData.GOLEMS[id]
		if not def.has("fabricates") or golems[id] <= 0:
			continue
		fabrication_progress[id] += golems[id] * def["fabricate_rate"] * get_global_mult() * dt
		var whole := int(floorf(fabrication_progress[id]))
		if whole > 0:
			fabrication_progress[id] -= whole
			var target: String = def["fabricates"]
			golems[target] += whole
			golem_fabricated.emit(target, whole)


func add_resource(id: String, amount: float) -> void:
	resources[id] = resources.get(id, 0.0) + amount
	if id == "esporas" and amount > 0.0:
		total_esporas_earned += amount


func tap() -> float:
	var amount := get_tap_value()
	add_resource("esporas", amount)
	total_taps += 1
	return amount


func _complete_zone(zone_id: String) -> void:
	if zones_completed[zone_id]:
		return
	zones_completed[zone_id] = true
	var zone: Dictionary = GameData.ZONES[GameData.zone_index(zone_id)]
	for id in zone["reward"]:
		add_resource(id, zone["reward"][id])
	zone_completed.emit(zone_id)


# --- Multiplicadores y tasas ------------------------------------------------

func _upgrade_mult(effect_type: String, target := "") -> float:
	var mult := 1.0
	for id in GameData.UPGRADES:
		if not upgrades[id]:
			continue
		var effect: Dictionary = GameData.UPGRADES[id]["effect"]
		if effect["type"] != effect_type:
			continue
		if effect.has("target") and effect["target"] != target:
			continue
		mult *= effect["value"]
	return mult


func get_global_mult() -> float:
	return _upgrade_mult("global_mult")


func get_tap_value() -> float:
	var value := GameData.TAP_BASE * _upgrade_mult("tap_mult") * get_global_mult()
	var percent := 0.0
	for id in GameData.UPGRADES:
		var effect: Dictionary = GameData.UPGRADES[id]["effect"]
		if upgrades[id] and effect["type"] == "tap_percent":
			percent += effect["value"]
	return value + get_resource_rates().get("esporas", 0.0) * percent


func get_mushroom_rate(id: String) -> float:
	return mushrooms[id] * GameData.MUSHROOMS[id]["production"] * _upgrade_mult("mushroom_mult") * get_global_mult()


func get_golems_gathering(id: String) -> int:
	return golems[id] - golems_purifying[id]


func get_resource_rates() -> Dictionary:
	var rates := {}
	for id in GameData.RESOURCES:
		rates[id] = 0.0
	for id in GameData.MUSHROOMS:
		rates["esporas"] += get_mushroom_rate(id)
	var global_mult := get_global_mult()
	for id in GameData.GOLEMS:
		var gathering := get_golems_gathering(id)
		if gathering <= 0:
			continue
		var mult := _upgrade_mult("golem_gather_mult", id) * global_mult
		var gather: Dictionary = GameData.GOLEMS[id]["gather"]
		for res in gather:
			rates[res] += gathering * gather[res] * mult
	return rates


func get_purify_rate() -> float:
	var rate := 0.0
	for id in GameData.GOLEMS:
		rate += golems_purifying[id] * GameData.GOLEMS[id]["purify"]
	return rate * _upgrade_mult("purify_mult") * get_global_mult()


# --- Zonas y desbloqueos ----------------------------------------------------

## Devuelve la primera zona sin completar, o {} si están todas purificadas.
func get_active_zone() -> Dictionary:
	for zone in GameData.ZONES:
		if not zones_completed[zone["id"]]:
			return zone
	return {}


## Una zona es accesible si es la primera o si la anterior está purificada.
func is_zone_accessible(zone_id: String) -> bool:
	var index := GameData.zone_index(zone_id)
	if index <= 0:
		return index == 0
	return zones_completed[GameData.ZONES[index - 1]["id"]]


func is_mushroom_unlocked(id: String) -> bool:
	return is_zone_accessible(GameData.MUSHROOMS[id]["zone"])


func is_golem_unlocked(id: String) -> bool:
	var def: Dictionary = GameData.GOLEMS[id]
	if def.has("unlock_zone") and not zones_completed[def["unlock_zone"]]:
		return false
	if def.has("unlock_upgrade") and not upgrades[def["unlock_upgrade"]]:
		return false
	return true


func is_upgrade_available(id: String) -> bool:
	var def: Dictionary = GameData.UPGRADES[id]
	if def.has("requires_zone") and not zones_completed[def["requires_zone"]]:
		return false
	return true


func is_golem_assignable(id: String) -> bool:
	return not GameData.GOLEMS[id].has("fabricates")


# --- Costes y compras -------------------------------------------------------

static func scaled_cost(base_cost: Dictionary, growth: float, owned: int) -> Dictionary:
	var cost := {}
	var factor := pow(growth, owned)
	for id in base_cost:
		cost[id] = ceilf(base_cost[id] * factor)
	return cost


func get_mushroom_cost(id: String) -> Dictionary:
	var def: Dictionary = GameData.MUSHROOMS[id]
	return scaled_cost(def["base_cost"], def["growth"], mushrooms[id])


func get_golem_cost(id: String) -> Dictionary:
	var def: Dictionary = GameData.GOLEMS[id]
	return scaled_cost(def["base_cost"], def["growth"], golems[id])


func get_upgrade_cost(id: String) -> Dictionary:
	return GameData.UPGRADES[id]["cost"]


func can_afford(cost: Dictionary) -> bool:
	for id in cost:
		if resources.get(id, 0.0) < cost[id]:
			return false
	return true


func _spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for id in cost:
		resources[id] -= cost[id]
	return true


func buy_mushroom(id: String) -> bool:
	if not is_mushroom_unlocked(id) or not _spend(get_mushroom_cost(id)):
		return false
	mushrooms[id] += 1
	return true


func build_golem(id: String) -> bool:
	if not is_golem_unlocked(id) or not _spend(get_golem_cost(id)):
		return false
	golems[id] += 1
	return true


func buy_upgrade(id: String) -> bool:
	if upgrades[id] or not is_upgrade_available(id) or not _spend(get_upgrade_cost(id)):
		return false
	upgrades[id] = true
	return true


## Mueve gólems entre recolectar y purificar. delta > 0 los manda a purificar.
func assign_purifying(id: String, delta: int) -> void:
	if not is_golem_assignable(id):
		return
	golems_purifying[id] = clampi(golems_purifying[id] + delta, 0, golems[id])


# --- Guardado y progreso offline --------------------------------------------

func to_save_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"resources": resources,
		"mushrooms": mushrooms,
		"golems": golems,
		"golems_purifying": golems_purifying,
		"fabrication_progress": fabrication_progress,
		"zone_progress": zone_progress,
		"zones_completed": zones_completed,
		"upgrades": upgrades,
		"total_taps": total_taps,
		"total_esporas_earned": total_esporas_earned,
	}


## Carga un diccionario guardado. Ignora claves desconocidas para que
## partidas antiguas sigan funcionando cuando cambie el contenido.
func from_save_dict(data: Dictionary) -> void:
	reset_state()
	_merge_numbers(resources, data.get("resources", {}), false)
	_merge_numbers(mushrooms, data.get("mushrooms", {}), true)
	_merge_numbers(golems, data.get("golems", {}), true)
	_merge_numbers(golems_purifying, data.get("golems_purifying", {}), true)
	_merge_numbers(fabrication_progress, data.get("fabrication_progress", {}), false)
	_merge_numbers(zone_progress, data.get("zone_progress", {}), false)
	_merge_bools(zones_completed, data.get("zones_completed", {}))
	_merge_bools(upgrades, data.get("upgrades", {}))
	total_taps = int(data.get("total_taps", 0))
	total_esporas_earned = float(data.get("total_esporas_earned", 0.0))
	for id in golems:
		golems_purifying[id] = clampi(golems_purifying[id], 0, golems[id])


func _merge_numbers(target: Dictionary, source: Variant, as_int: bool) -> void:
	if typeof(source) != TYPE_DICTIONARY:
		return
	for key in target:
		if source.has(key):
			var value: float = float(source[key])
			target[key] = int(value) if as_int else value


func _merge_bools(target: Dictionary, source: Variant) -> void:
	if typeof(source) != TYPE_DICTIONARY:
		return
	for key in target:
		if source.has(key):
			target[key] = bool(source[key])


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
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(text)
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
	save_game()


func _apply_offline_since_last_save() -> void:
	if _last_saved_at <= 0.0:
		return
	var elapsed := Time.get_unix_time_from_system() - _last_saved_at
	if elapsed >= MIN_OFFLINE_SECONDS:
		apply_offline_progress(elapsed)
		save_game()


## Simula el tiempo ausente en pasos (para que fabricación y zonas avancen bien)
## y deja un resumen en pending_offline_report.
func apply_offline_progress(seconds: float) -> Dictionary:
	seconds = clampf(seconds, 0.0, MAX_OFFLINE_SECONDS)
	if seconds <= 0.0:
		return {}
	var before := resources.duplicate()
	var golems_before := golems.duplicate()
	var steps := clampi(int(ceilf(seconds / OFFLINE_STEP_SECONDS)), 1, OFFLINE_MAX_STEPS)
	var dt := seconds / steps
	for i in steps:
		simulate(dt)
	var gains := {}
	for id in resources:
		var diff: float = resources[id] - before[id]
		if diff > 0.0:
			gains[id] = diff
	var new_golems := 0
	for id in golems:
		new_golems += golems[id] - golems_before[id]
	pending_offline_report = {"seconds": seconds, "gains": gains, "golems": new_golems}
	return pending_offline_report


func take_offline_report() -> Dictionary:
	var report := pending_offline_report
	pending_offline_report = {}
	return report
