class_name Equipment
extends RefCounted
## El equipo del personaje: los objetos que tiene (la mochila) y cuál lleva puesto en cada
## hueco. Solo datos, nada visual, para poder probarlo sin pantalla. Lo guarda Game
## (scripts/game_state.gd) dentro de la partida; los objetos y huecos se definen en
## GameData.GEAR y GameData.GEAR_SLOTS.
##
## Es de alguien de una clase (`hero_class`), que solo se puede poner las armas de la suya (GameData.can_wear). La regla está aquí, en
## `equip` y en `from_dict`: ni la pantalla, ni la tienda, ni una partida editada a mano se la pueden saltar.
##
## Cada objeto que se tiene es un diccionario {"uid": 7, "id": "rama_nudosa", "level": 1}. El uid
## distingue dos objetos iguales. Con más nivel, el mismo objeto da más (stats_at). Lo puesto no sale de la lista: «equipped» solo dice qué uid
## lleva cada hueco.
##
## En disco va como un diccionario JSON (to_dict / from_dict):
##   {"next_uid": 8, "items": [{"uid": 1, "id": "rama_nudosa"}, …], "equipped": {"arma": 1}}
## from_dict acepta datos viejos o editados a mano: lo que no valga se descarta.

## Máximo de objetos (puestos incluidos). Al llegar, no se recogen más.
const MAX_ITEMS := 60

## Objetos que se tienen, en el orden en que se consiguieron.
var items: Array[Dictionary] = []
## Hueco → uid del objeto puesto. Un hueco vacío no está en el diccionario.
var equipped: Dictionary = {}
## De qué clase es quien lo lleva (GameData.CLASSES).
var hero_class := GameData.DEFAULT_CLASS

var _next_uid := 1


## Con lo que empieza una partida nueva alguien de esa clase.
static func starter(who := GameData.DEFAULT_CLASS) -> Equipment:
	var gear := Equipment.new()
	gear.hero_class = who
	var start: Dictionary = GameData.class_of(who)["gear"]
	for id: String in start["equipped"]:
		gear.equip(gear.add(id))
	for id: String in start["bag"]:
		gear.add(id)
	return gear


## Mete en la mochila lo de iniciado que falte (las partidas de antes de que existiera).
func add_missing_starters() -> void:
	var have := items.map(func(item: Dictionary) -> String: return item["id"])
	var start: Dictionary = GameData.class_of(hero_class)["gear"]
	for id: String in start["equipped"] + start["bag"]:
		if id.ends_with("_iniciado") and not have.has(id):
			add(id)


## De qué clase es quien lleva ese equipo guardado: la del arma puesta y, si no lleva, la de la mejor que tenga ("" si no tiene ninguna).
## Para las partidas de antes de que hubiera clases.
static func guess_class(data: Variant) -> String:
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("items")) != TYPE_ARRAY:
		return ""
	var slots: Variant = data.get("equipped")
	var worn := int(slots.get("arma", 0)) if typeof(slots) == TYPE_DICTIONARY else 0
	var found := ""
	var best := -1.0
	for item: Variant in data["items"]:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var id := str(item.get("id", ""))
		if definition(id).get("slot", "") != "arma":
			continue
		var who := GameData.class_for(definition(id)["model"])
		if int(item.get("uid", 0)) == worn:
			return who
		var worth := float(stats_at(id, clampi(int(item.get("level", 1)), 1, GameData.MAX_LEVEL)).get("ataque", 0))
		if worth > best:
			best = worth
			found = who
	return found


## Si tiene algún arma que se pueda poner.
func has_weapon() -> bool:
	return items.any(func(item: Dictionary) -> bool: return definition(item["id"])["slot"] == "arma" and can_wear(item["uid"]))


static func definition(id: String) -> Dictionary:
	return GameData.GEAR.get(id, {})


# --- Objetos ----------------------------------------------------------------------

## Añade un objeto. Devuelve su uid, o 0 si no existe o no caben más.
func add(id: String, level := 1) -> int:
	if not GameData.GEAR.has(id) or is_full():
		return 0
	var uid := _next_uid
	_next_uid += 1
	items.append({"uid": uid, "id": id, "level": clampi(level, 1, GameData.MAX_LEVEL)})
	return uid


## Quita un objeto (si estaba puesto, deja su hueco vacío). Devuelve false si no lo tenía.
func remove(uid: int) -> bool:
	for i in items.size():
		if items[i]["uid"] == uid:
			if is_equipped(uid):
				unequip(slot_of(uid))
			items.remove_at(i)
			return true
	return false


func is_full() -> bool:
	return items.size() >= MAX_ITEMS


func has_item(uid: int) -> bool:
	return not find(uid).is_empty()


## El objeto con ese uid ({} si no lo tiene).
func find(uid: int) -> Dictionary:
	for item in items:
		if item["uid"] == uid:
			return item
	return {}


## Id del objeto ("" si no lo tiene).
func id_of(uid: int) -> String:
	return find(uid).get("id", "")


## Definición del objeto en GameData.GEAR ({} si no lo tiene).
func def_of(uid: int) -> Dictionary:
	return definition(id_of(uid))


## Hueco en el que se pone el objeto ("" si no lo tiene).
func slot_of(uid: int) -> String:
	return def_of(uid).get("slot", "")


## Objetos que no están puestos, ordenados por hueco y, dentro de cada hueco, del más
## raro al más común. Con `slot` solo los de ese hueco.
func bag(slot := "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in items:
		if is_equipped(item["uid"]):
			continue
		if slot != "" and definition(item["id"])["slot"] != slot:
			continue
		result.append(item)
	var slots := GameData.GEAR_SLOTS.keys()
	var rarities := GameData.RARITIES.keys()
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := definition(a["id"])
		var db := definition(b["id"])
		var sa := slots.find(da["slot"])
		var sb := slots.find(db["slot"])
		if sa != sb:
			return sa < sb
		var ra := rarities.find(da["rarity"])
		var rb := rarities.find(db["rarity"])
		if ra != rb:
			return ra > rb
		if a["level"] != b["level"]:
			return a["level"] > b["level"]
		return a["uid"] < b["uid"])
	return result


func level_of(uid: int) -> int:
	return int(find(uid).get("level", 1))


## Lo que da un objeto de ese nivel: la vida y el ataque crecen; lo demás no.
static func stats_at(id: String, level: int) -> Dictionary:
	var result := {}
	var stats: Dictionary = definition(id).get("stats", {})
	for stat: String in stats:
		var grown := 1.0 + GameData.GEAR_GROWTH * (level - 1) if stat in GameData.GEAR_GROWS else 1.0
		result[stat] = roundi(float(stats[stat]) * grown)
	return result


func stats_of(uid: int) -> Dictionary:
	return stats_at(id_of(uid), level_of(uid))


# --- Equipar ----------------------------------------------------------------------

## Si es de los que se puede poner alguien de su clase.
func can_wear(uid: int) -> bool:
	return GameData.can_wear(hero_class, id_of(uid))


## Se pone un objeto en su hueco; lo que hubiera ahí vuelve a la mochila. Devuelve false
## si no lo tiene o no es para su clase.
func equip(uid: int) -> bool:
	var slot := slot_of(uid)
	if slot == "" or not can_wear(uid):
		return false
	equipped[slot] = uid
	return true


## Deja vacío un hueco (el objeto vuelve a la mochila). Devuelve false si ya estaba vacío.
func unequip(slot: String) -> bool:
	return equipped.erase(slot)


func is_equipped(uid: int) -> bool:
	var slot := slot_of(uid)
	return slot != "" and equipped.get(slot, 0) == uid


## Uid del objeto puesto en un hueco (0 si está vacío).
func equipped_uid(slot: String) -> int:
	return equipped.get(slot, 0)


## Definición del objeto puesto en un hueco ({} si está vacío).
func equipped_def(slot: String) -> Dictionary:
	return def_of(equipped_uid(slot))


# --- Estadísticas -----------------------------------------------------------------

## Lo que suma a una estadística todo lo que se lleva puesto.
func bonus(stat: String) -> float:
	var total := 0.0
	for slot in equipped:
		total += float(stats_of(equipped[slot]).get(stat, 0))
	return total


## Cuánto cambiaría cada estadística al ponerse este objeto en vez de lo que hay en su
## hueco (solo las que cambian). Si ya está puesto, compara con llevar el hueco vacío.
func compare(uid: int) -> Dictionary:
	var def := def_of(uid)
	if def.is_empty():
		return {}
	if not is_equipped(uid):
		return compare_new(id_of(uid), level_of(uid))
	return _changes({}, stats_of(uid))


## Lo mismo con uno que aún no se tiene (el mercader).
func compare_new(id: String, level: int) -> Dictionary:
	return _changes(stats_at(id, level), stats_of(equipped_uid(definition(id)["slot"])))


static func _changes(after: Dictionary, before: Dictionary) -> Dictionary:
	var result := {}
	for stat: String in GameData.STATS:
		var delta := float(after.get(stat, 0)) - float(before.get(stat, 0))
		if delta != 0.0:
			result[stat] = delta
	return result


# --- Guardado ---------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"next_uid": _next_uid, "items": items.duplicate(true), "equipped": equipped.duplicate()}


## Lee un diccionario guardado, de alguien de esa clase. Nunca falla: descarta objetos que ya no existen, uids
## repetidos y huecos que apuntan a un objeto que no tiene o que no va en ese hueco. Un arma de otra clase se queda en la mochila.
static func from_dict(data: Variant, who := GameData.DEFAULT_CLASS) -> Equipment:
	var gear := Equipment.new()
	gear.hero_class = who
	if typeof(data) != TYPE_DICTIONARY:
		return gear
	var max_uid := 0
	var source: Variant = data.get("items", [])
	if typeof(source) == TYPE_ARRAY:
		for value in source:
			if typeof(value) != TYPE_DICTIONARY or gear.is_full():
				continue
			var uid := int(value.get("uid", 0))
			var id := str(value.get("id", ""))
			if uid <= 0 or not GameData.GEAR.has(id) or gear.has_item(uid):
				continue
			gear.items.append({"uid": uid, "id": id, "level": clampi(int(value.get("level", 1)), 1, GameData.MAX_LEVEL)})
			max_uid = maxi(max_uid, uid)
	gear._next_uid = maxi(int(data.get("next_uid", 1)), max_uid + 1)
	var slots: Variant = data.get("equipped", {})
	if typeof(slots) == TYPE_DICTIONARY:
		for slot in GameData.GEAR_SLOTS:
			var uid := int(slots.get(slot, 0))
			if gear.slot_of(uid) == slot:
				gear.equip(uid)
	return gear
