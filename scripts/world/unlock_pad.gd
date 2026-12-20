class_name UnlockPad
extends Node3D
## Círculo rúnico en el suelo. Al pararte encima pagas esencia hasta completarlo.

const RADIUS := 1.05

var pad_id: String
var _fill: MeshInstance3D
var _label: Label3D
var _ring: MeshInstance3D
var _time := 0.0


func setup(id: String) -> void:
	pad_id = id
	var def: Dictionary = GameData.PADS[id]
	position = def["pos"]
	var soon: bool = def.get("coming_soon", false)
	var ring_color := Color("8dffb0") if not soon else Color("8a8399")
	add_child(Props.disc(RADIUS, Color("17122b")))
	_fill = Props.disc(RADIUS - 0.12, Color("3f9f6a"), 0.035, 0.6)
	_fill.scale = Vector3(0.001, 1, 0.001)
	add_child(_fill)
	_ring = Props.ring(RADIUS, 0.12, ring_color)
	add_child(_ring)
	# Runas: pequeñas piedras brillantes alrededor.
	for i in 6:
		var angle := TAU * i / 6.0
		add_child(Props.box(Vector3(0.12, 0.08, 0.2), ring_color, Vector3(cos(angle) * (RADIUS + 0.2), 0.04, sin(angle) * (RADIUS + 0.2)), 1.0))
	_label = Props.label("", Vector3(0, 1.0, 0), 60)
	add_child(_label)
	# Aparece con un pequeño rebote.
	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func contains_point(point: Vector3) -> bool:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length() <= RADIUS


func _process(delta: float) -> void:
	_time += delta
	var def: Dictionary = GameData.PADS[pad_id]
	_ring.rotation.y += delta * 0.6
	if def.get("coming_soon", false):
		_label.text = "%s\nPróximamente" % def["name"]
		_label.modulate = Color("b9b2c9")
		return
	var cost := Game.pad_cost(pad_id)
	var fraction := clampf(Game.pads_paid[pad_id] / cost, 0.0, 1.0) if cost > 0.0 else 0.0
	var s := maxf(fraction, 0.001)
	_fill.scale = Vector3(s, 1, s)
	var title: String = def["name"]
	if def.get("repeatable", false):
		title += " (%d/%d)" % [Game.pads_done[pad_id], def.get("max", 1)]
	_label.text = "%s\n%s esencia" % [title, NumberFormat.format(Game.pad_remaining(pad_id))]
	var affordable: bool = Game.esencia >= 1.0 or Game.pads_paid[pad_id] > 0.0
	_label.modulate = Color.WHITE if affordable else Color("c9c0dd")
