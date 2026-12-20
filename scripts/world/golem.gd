class_name Golem
extends Node3D
## Gólem de musgo: cosecha en la parcela más valiosa y lleva las esporas al altar, en bucle.

enum State { TO_PATCH, HARVESTING, TO_ALTAR, DEPOSITING, WAITING }

var world: Node  # world.gd: da acceso a parcelas, altar y animaciones.
var carried: Array[int] = []
var state := State.TO_PATCH
var _target := Vector3.ZERO
var _patch: MushroomPatch
var _timer := 0.0
var _walk_time := 0.0
var _body: Node3D
var _arm_left: Node3D
var _arm_right: Node3D
var _stack: CarryStack


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_body.add_child(Props.disc(0.5, Color(0, 0, 0, 0.35), 0.02, 0.0, true))
	_body.add_child(Props.box(Vector3(0.75, 0.7, 0.55), Color("6f7a5a"), Vector3(0, 0.6, 0)))
	_body.add_child(Props.box(Vector3(0.8, 0.18, 0.6), Color("4f8f45"), Vector3(0, 0.98, 0)))
	_body.add_child(Props.box(Vector3(0.48, 0.4, 0.44), Color("7b8566"), Vector3(0, 1.25, 0)))
	_body.add_child(Props.box(Vector3(0.5, 0.1, 0.46), Color("5fa64f"), Vector3(0, 1.48, 0)))
	_body.add_child(Props.box(Vector3(0.09, 0.07, 0.05), Color("8dffb0"), Vector3(-0.11, 1.28, -0.23), 2.5))
	_body.add_child(Props.box(Vector3(0.09, 0.07, 0.05), Color("8dffb0"), Vector3(0.11, 1.28, -0.23), 2.5))
	_body.add_child(Props.box(Vector3(0.22, 0.3, 0.24), Color("5b6449"), Vector3(-0.2, 0.15, 0)))
	_body.add_child(Props.box(Vector3(0.22, 0.3, 0.24), Color("5b6449"), Vector3(0.2, 0.15, 0)))
	_arm_left = Props.box(Vector3(0.2, 0.55, 0.22), Color("66704f"), Vector3(-0.5, 0.6, 0))
	_arm_right = Props.box(Vector3(0.2, 0.55, 0.22), Color("66704f"), Vector3(0.5, 0.6, 0))
	_body.add_child(_arm_left)
	_body.add_child(_arm_right)
	_stack = CarryStack.new()
	_stack.position = Vector3(0, 1.65, 0)
	add_child(_stack)
	_choose_patch()


func _process(delta: float) -> void:
	match state:
		State.TO_PATCH:
			if _walk_to(_target, delta):
				state = State.HARVESTING
				_timer = GameData.GOLEM_HARVEST_INTERVAL
		State.HARVESTING:
			_timer -= delta
			if _timer <= 0.0:
				_timer = GameData.GOLEM_HARVEST_INTERVAL
				var from: Variant = _patch.harvest_near(global_position)
				if from != null:
					carried.append(_patch.item_type)
					world.fly_item(Props.spore(_patch.item_type), from, _stack.top_global_position())
				if carried.size() >= Game.golem_capacity() or (from == null and not carried.is_empty()):
					_go_to_altar()
				elif from == null:
					state = State.WAITING
					_timer = 1.0
		State.TO_ALTAR:
			if _walk_to(_target, delta):
				state = State.DEPOSITING
				_timer = 0.0
		State.DEPOSITING:
			_timer -= delta
			if _timer <= 0.0:
				_timer = GameData.GOLEM_DEPOSIT_INTERVAL
				if carried.is_empty():
					_choose_patch()
				else:
					var item_type: int = carried.pop_back()
					Game.deposit_at_altar(item_type)
					var altar: Altar = world.altar
					world.fly_item(Props.spore(item_type), _stack.top_global_position(), altar.crystal_point())
		State.WAITING:
			_idle(delta)
			_timer -= delta
			if _timer <= 0.0:
				_choose_patch()
	_stack.sync(carried)


## Elige la parcela desbloqueada más valiosa que tenga hongos; si no hay, espera en la primera.
func _choose_patch() -> void:
	var best: MushroomPatch = null
	for patch: MushroomPatch in world.patches:
		if not patch.is_unlocked() or patch.grown_count() == 0:
			continue
		if best == null or GameData.item_value(patch.item_type) > GameData.item_value(best.item_type):
			best = patch
	if best == null:
		for patch: MushroomPatch in world.patches:
			if patch.is_unlocked():
				best = patch
				break
	_patch = best
	if _patch == null:
		state = State.WAITING
		_timer = 1.0
		return
	_target = _patch.random_point()
	state = State.TO_PATCH


func _go_to_altar() -> void:
	var altar: Altar = world.altar
	_target = altar.deposit_point() + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.3, 0.3))
	state = State.TO_ALTAR


## Camina hacia un punto. Devuelve true al llegar.
func _walk_to(target: Vector3, delta: float) -> bool:
	var to_target := Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	var dist := to_target.length()
	if dist < 0.1:
		_idle(delta)
		return true
	var step := minf(dist, Game.golem_speed() * delta)
	global_position += to_target / dist * step
	var angle := atan2(-to_target.x, -to_target.z)
	_body.rotation.y = lerp_angle(_body.rotation.y, angle, minf(1.0, delta * 8.0))
	_walk_time += delta * 9.0
	_body.position.y = absf(sin(_walk_time)) * 0.06
	_arm_left.rotation.x = sin(_walk_time) * 0.5
	_arm_right.rotation.x = -sin(_walk_time) * 0.5
	return false


func _idle(delta: float) -> void:
	_body.position.y = lerpf(_body.position.y, 0.0, minf(1.0, delta * 8.0))
	_arm_left.rotation.x = lerpf(_arm_left.rotation.x, 0.0, minf(1.0, delta * 8.0))
	_arm_right.rotation.x = lerpf(_arm_right.rotation.x, 0.0, minf(1.0, delta * 8.0))
