class_name MushroomPatch
extends Node3D
## Parcela de hongos. Cada hueco tiene un hongo que se cosecha y vuelve a crecer.

var patch_id: String
var item_type: int
var _slots: Array[Dictionary] = []  # {"node": Node3D, "grown": bool, "timer": float}
var _soil: MeshInstance3D


func setup(id: String) -> void:
	patch_id = id
	var def: Dictionary = GameData.PATCHES[id]
	item_type = def["item"]
	position = def["center"]
	var size := GameData.patch_size(id)
	_soil = Props.box(Vector3(size.x + 0.5, 0.12, size.y + 0.5), Color("3a2a26"), Vector3(0, 0.06, 0))
	add_child(_soil)
	var border := Props.box(Vector3(size.x + 0.8, 0.08, size.y + 0.8), Color("2b3d6b"), Vector3(0, 0.04, 0))
	add_child(border)
	var spacing: float = def["spacing"]
	for row in def["rows"]:
		for col in def["cols"]:
			var node := Props.mushroom(def["cap_color"])
			node.position = Vector3(
				(col - (def["cols"] - 1) * 0.5) * spacing,
				0.12,
				(row - (def["rows"] - 1) * 0.5) * spacing)
			node.rotation.y = randf() * TAU
			add_child(node)
			_slots.append({"node": node, "grown": true, "timer": 0.0})
	var title := Props.label(def["name"], Vector3(0, 1.4, -size.y * 0.5 - 0.3), 56, Color("f3d9ff"))
	add_child(title)


func is_unlocked() -> bool:
	return Game.is_patch_unlocked(patch_id)


func grown_count() -> int:
	var n := 0
	for slot in _slots:
		if slot["grown"]:
			n += 1
	return n


## ¿Está este punto (global) encima de la parcela, con un margen?
func contains_point(point: Vector3, margin := 0.5) -> bool:
	var size := GameData.patch_size(patch_id)
	var local := point - global_position
	return absf(local.x) <= size.x * 0.5 + margin and absf(local.z) <= size.y * 0.5 + margin


## Cosecha el hongo crecido más cercano a «near». Devuelve su posición global o null.
func harvest_near(near: Vector3) -> Variant:
	var best := _nearest_grown(near)
	if best < 0:
		return null
	var slot := _slots[best]
	var node: Node3D = slot["node"]
	slot["grown"] = false
	slot["timer"] = Game.regrow_time(patch_id)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.01, 0.15)
	return node.global_position + Vector3(0, 0.4, 0)


## Dónde está el hongo crecido más cercano a «near», sin cosecharlo (null si no hay).
func nearest_mushroom(near: Vector3) -> Variant:
	var best := _nearest_grown(near)
	return (_slots[best]["node"] as Node3D).global_position + Vector3(0, 0.3, 0) if best >= 0 else null


## Hueco del hongo crecido más cercano (-1 si no hay o la parcela está cerrada).
func _nearest_grown(near: Vector3) -> int:
	if not is_unlocked():
		return -1
	var best := -1
	var best_dist := INF
	for i in _slots.size():
		if not _slots[i]["grown"]:
			continue
		var d := (_slots[i]["node"] as Node3D).global_position.distance_squared_to(near)
		if d < best_dist:
			best_dist = d
			best = i
	return best


## Punto aleatorio dentro de la parcela (para que los gólems no se amontonen).
func random_point() -> Vector3:
	var size := GameData.patch_size(patch_id)
	return global_position + Vector3(randf_range(-0.4, 0.4) * size.x, 0, randf_range(-0.4, 0.4) * size.y)


func _process(delta: float) -> void:
	for slot in _slots:
		if slot["grown"]:
			continue
		slot["timer"] -= delta
		if slot["timer"] <= 0.0:
			slot["grown"] = true
			var node: Node3D = slot["node"]
			var tween := node.create_tween()
			tween.tween_property(node, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
