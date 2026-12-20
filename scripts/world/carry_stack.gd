class_name CarryStack
extends Node3D
## Pila de esporas que un personaje lleva sobre la cabeza.

const SPACING := 0.3

var _items: Array[MeshInstance3D] = []
var _types: Array[int] = []
var _time := 0.0


func sync(types: Array[int]) -> void:
	if types == _types:
		return
	for node in _items:
		node.queue_free()
	_items.clear()
	_types = types.duplicate()
	for i in types.size():
		var node := Props.spore(types[i])
		node.position = Vector3(0, i * SPACING, 0)
		add_child(node)
		_items.append(node)


## Posición global donde aparecería la siguiente espora (para animaciones).
func top_global_position() -> Vector3:
	return global_position + Vector3(0, _items.size() * SPACING, 0)


func _process(delta: float) -> void:
	_time += delta
	# Balanceo suave: cuanto más alta la pila, más se mueve la punta.
	for i in _items.size():
		_items[i].position.x = sin(_time * 3.0 + i * 0.2) * 0.012 * i
