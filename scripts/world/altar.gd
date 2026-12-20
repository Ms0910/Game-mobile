class_name Altar
extends Node3D
## Altar de esporas: zona de entrega (azul), cristal que procesa y montón de esencia (violeta).

const ZONE_RADIUS := 1.0
const MAX_PILE_CRYSTALS := 27
const MAX_ORBITING := 10

var _crystal: MeshInstance3D
var _pile_root: Node3D
var _pile_label: Label3D
var _orbit_root: Node3D
var _orbit_nodes: Array[MeshInstance3D] = []
var _pile_nodes: Array[MeshInstance3D] = []
var _time := 0.0


func _ready() -> void:
	position = GameData.ALTAR_POS
	add_child(Props.cylinder(1.1, 1.3, 0.4, Color("4b4566"), Vector3(0, 0.2, 0), 8))
	add_child(Props.cylinder(0.7, 0.9, 0.5, Color("5d5680"), Vector3(0, 0.65, 0), 8))
	for i in 4:
		var angle := TAU * i / 4.0 + PI / 4.0
		add_child(Props.box(Vector3(0.25, 1.6, 0.25), Color("6e6790"), Vector3(cos(angle) * 1.05, 0.8, sin(angle) * 1.05)))
	_crystal = Props.box(Vector3(0.55, 0.9, 0.55), Color("e9a8ff"), Vector3(0, 1.8, 0), 1.0)
	_crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crystal)
	_orbit_root = Node3D.new()
	_orbit_root.position = Vector3(0, 1.8, 0)
	add_child(_orbit_root)
	add_child(Props.label("Altar de esporas", Vector3(0, 3.0, 0), 64, Color("f3d9ff")))

	var deposit := Node3D.new()
	deposit.position = GameData.ALTAR_DEPOSIT_OFFSET
	add_child(deposit)
	deposit.add_child(Props.disc(ZONE_RADIUS, Color("1d2b4f")))
	deposit.add_child(Props.ring(ZONE_RADIUS, 0.1, Color("4fc3ff")))
	deposit.add_child(Props.label("Entrega", Vector3(0, 0.5, 0.9), 48, Color("aee4ff")))

	_pile_root = Node3D.new()
	_pile_root.position = GameData.ALTAR_PILE_OFFSET
	add_child(_pile_root)
	_pile_root.add_child(Props.disc(ZONE_RADIUS, Color("2d1d4f")))
	_pile_root.add_child(Props.ring(ZONE_RADIUS, 0.1, Color("d79bff")))
	_pile_label = Props.label("", Vector3(0, 1.6, 0), 56, Color("f3d9ff"))
	_pile_root.add_child(_pile_label)


func deposit_point() -> Vector3:
	return global_position + GameData.ALTAR_DEPOSIT_OFFSET


func pile_point() -> Vector3:
	return global_position + GameData.ALTAR_PILE_OFFSET


func crystal_point() -> Vector3:
	return _crystal.global_position


func is_in_deposit(point: Vector3) -> bool:
	return _flat_distance(point, deposit_point()) <= ZONE_RADIUS


func is_in_pile(point: Vector3) -> bool:
	return _flat_distance(point, pile_point()) <= ZONE_RADIUS


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _process(delta: float) -> void:
	_time += delta
	Game.process_altar(delta)
	_crystal.rotation.y += delta * (3.0 if not Game.altar_queue.is_empty() else 0.8)
	_crystal.position.y = 1.8 + sin(_time * 2.0) * 0.08
	_update_orbit()
	_update_pile()


func _update_orbit() -> void:
	var wanted := mini(Game.altar_queue.size(), MAX_ORBITING)
	while _orbit_nodes.size() < wanted:
		var node := Props.spore(Game.altar_queue[_orbit_nodes.size()])
		node.scale = Vector3.ONE * 0.7
		_orbit_root.add_child(node)
		_orbit_nodes.append(node)
	while _orbit_nodes.size() > wanted:
		_orbit_nodes.pop_back().queue_free()
	for i in _orbit_nodes.size():
		var angle := _time * 2.5 + TAU * i / maxf(_orbit_nodes.size(), 1.0)
		_orbit_nodes[i].position = Vector3(cos(angle) * 0.75, sin(_time * 3.0 + i) * 0.15, sin(angle) * 0.75)


func _update_pile() -> void:
	var amount := Game.altar_pile
	var wanted := mini(int(ceilf(amount / 2.0)), MAX_PILE_CRYSTALS) if amount > 0.0 else 0
	while _pile_nodes.size() < wanted:
		var i := _pile_nodes.size()
		var node := Props.crystal()
		var layer := i / 9
		var cell := i % 9
		node.position = Vector3((cell % 3 - 1) * 0.3, 0.15 + layer * 0.28, (cell / 3 - 1) * 0.3)
		_pile_root.add_child(node)
		_pile_nodes.append(node)
	while _pile_nodes.size() > wanted:
		_pile_nodes.pop_back().queue_free()
	_pile_label.text = NumberFormat.format(amount) if amount >= 1.0 else ""
