class_name Ailments
extends Node3D
## Lo que un hechizo le deja puesto a un enemigo: arder y el veneno (pierde vida poco a poco), el frío (anda y ataca despacio) y las raíces (no
## anda). Cuelga de él y se quita solo, cuando se acaba todo o cuando cae. Quien es muy grande lo nota menos (yielding).

const NAME := "Males"
const EMBER := Color("ff8a3c")
const FROST := Color("8fdcff")
const MOSS := Color("9be36a")
const VENOM := Color("8fe04a")

var _who: Node3D
var _combat: FighterCombat
var _size := 1.0
var _burn := {}
var _burn_left := 0.0
var _burn_wait := 0.0
var _poison := {}
var _poison_by: FighterCombat
var _poison_left := 0.0
var _poison_wait := 0.0
var _doses := 0
var _pace := 1.0
var _chill_left := 0.0
var _root_left := 0.0
var _flames: CPUParticles3D
var _flakes: CPUParticles3D
var _fumes: CPUParticles3D
var _roots: Node3D
var _iced: Array[GeometryInstance3D] = []
static var _ice: StandardMaterial3D


static func on(target: Node3D) -> Ailments:
	return target.get_node_or_null(NAME) as Ailments


static func _give(target: Node3D) -> Ailments:
	var had := on(target)
	if had and not had.is_queued_for_deletion():
		return had
	var mine := Ailments.new()
	mine.name = NAME
	mine._who = target
	mine._size = float(target.data.get("size", 1.0)) if "data" in target else 1.0
	target.add_child(mine)
	return mine


## Lo deja ardiendo: `how`, el «burn» del hechizo. Otra vez no suma, pero vuelve a empezar.
static func burn(target: Node3D, combat: FighterCombat, how: Dictionary) -> void:
	if target.is_down():
		return
	var mine := _give(target)
	mine._combat = combat
	mine._burn = how
	if mine._burn_left <= 0.0:
		mine._burn_wait = how["tick"]
	mine._burn_left = how["time"]
	if mine._flames == null:
		mine._flames = Spells.motes(EMBER, 26, 0.55, Vector3(0.24, 0.6, 0.24) * mine._size, 0.17, 2.2)
		mine._flames.position.y = 0.8 * mine._size
		mine.add_child(mine._flames)
	mine._flames.emitting = true


## Lo envenena: `how`, el «poison» del poder. Cada vez suma una dosis, hasta «doses», y vuelve a empezar.
static func poison(target: Node3D, combat: FighterCombat, how: Dictionary) -> void:
	if target.is_down():
		return
	var mine := _give(target)
	mine._poison_by = combat
	mine._poison = how
	if mine._poison_left <= 0.0:
		mine._doses = 0
		mine._poison_wait = how["tick"]
	mine._doses = mini(mine._doses + 1, how["doses"])
	mine._poison_left = how["time"]
	if mine._fumes == null:
		mine._fumes = Spells.motes(VENOM, 20, 1.0, Vector3(0.28, 0.6, 0.28) * mine._size, 0.13, 0.7)
		mine._fumes.position.y = 0.9 * mine._size
		mine.add_child(mine._fumes)
	# Con más dosis, motas más grandes.
	mine._fumes.scale_amount_min = 0.6 + 0.4 * mine._doses
	mine._fumes.scale_amount_max = 0.6 + 0.4 * mine._doses
	mine._fumes.emitting = true


## Lo deja lento: `how`, el «chill» del hechizo.
static func chill(target: Node3D, how: Dictionary) -> void:
	if target.is_down():
		return
	var mine := _give(target)
	mine._pace = lerpf(1.0, how["pace"], target.yielding())
	mine._chill_left = how["time"]
	mine._freeze_over(true)


## Lo deja clavado en el sitio esos segundos.
static func root(target: Node3D, seconds: float) -> void:
	if target.is_down():
		return
	var mine := _give(target)
	mine._root_left = maxf(mine._root_left, seconds * target.yielding())
	mine._tie()


## A qué parte de su velocidad anda.
static func pace_of(target: Node3D) -> float:
	var had := on(target)
	if had == null:
		return 1.0
	return 0.0 if had._root_left > 0.0 else had._chilled()


## A qué velocidad ataca. Las raíces no se lo impiden.
static func drag_of(target: Node3D) -> float:
	var had := on(target)
	return lerpf(1.0, had._chilled(), 0.6) if had else 1.0


func is_burning() -> bool:
	return _burn_left > 0.0


## Las dosis de veneno que lleva (0 = ninguna).
func doses() -> int:
	return _doses if _poison_left > 0.0 else 0


func is_rooted() -> bool:
	return _root_left > 0.0


func _chilled() -> float:
	return _pace if _chill_left > 0.0 else 1.0


func _process(delta: float) -> void:
	if _who.is_down():
		_clear()
		return
	if _burn_left > 0.0:
		_burn_left -= delta
		_burn_wait -= delta
		if _burn_wait <= 0.0:
			_burn_wait += float(_burn["tick"])
			if is_instance_valid(_combat):
				_combat.bleed(_who, _burn["mult"], EMBER)
				if _who.is_down():
					_clear()
					return
		if _burn_left <= 0.0:
			_flames.emitting = false
	if _poison_left > 0.0:
		_poison_left -= delta
		_poison_wait -= delta
		if _poison_wait <= 0.0:
			_poison_wait += float(_poison["tick"])
			if is_instance_valid(_poison_by):
				_poison_by.bleed(_who, float(_poison["mult"]) * _doses, VENOM)
				if _who.is_down():
					_clear()
					return
		if _poison_left <= 0.0:
			_fumes.emitting = false
	if _chill_left > 0.0:
		_chill_left -= delta
		if _chill_left <= 0.0:
			_freeze_over(false)
	if _root_left > 0.0:
		_root_left -= delta
		if _root_left <= 0.0:
			_untie()
	if _burn_left <= 0.0 and _poison_left <= 0.0 and _chill_left <= 0.0 and _root_left <= 0.0:
		_clear()


## Se acaba todo. Las últimas llamas terminan de subir.
func _clear() -> void:
	_burn_left = 0.0
	_poison_left = 0.0
	_chill_left = 0.0
	_root_left = 0.0
	_freeze_over(false)
	_untie()
	if _flames:
		_flames.emitting = false
	if _fumes:
		_fumes.emitting = false
	name = "MalesIdos"
	set_process(false)
	CombatFx._forget(self, 1.0)


## Una capa de hielo por encima del cuerpo y de lo que lleva puesto.
func _freeze_over(on_him: bool) -> void:
	for piece in _iced:
		if is_instance_valid(piece) and piece.material_overlay == _ice:
			piece.material_overlay = null
	_iced.clear()
	if _flakes:
		_flakes.emitting = on_him
	if not on_him:
		return
	for piece: MeshInstance3D in _who.find_children("*", "MeshInstance3D", true, false):
		if piece.material_overlay == null and piece.is_visible_in_tree() and not is_ancestor_of(piece):
			piece.material_overlay = ice()
			_iced.append(piece)
	if _flakes == null:
		_flakes = Spells.motes(FROST, 14, 1.0, Vector3(0.32, 0.7, 0.32) * _size, 0.07, -0.5)
		_flakes.position.y = 1.0 * _size
		add_child(_flakes)


static func ice() -> StandardMaterial3D:
	if _ice == null:
		_ice = StandardMaterial3D.new()
		_ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ice.albedo_color = Color(0.30, 0.62, 0.95, 0.30)
		_ice.roughness = 0.12
		_ice.emission_enabled = true
		_ice.emission = Color(0.03, 0.12, 0.24)
		_ice.rim_enabled = true
		_ice.rim = 0.5
	return _ice


## Raíces que le suben por las piernas.
func _tie() -> void:
	if _roots:
		return
	_roots = Node3D.new()
	add_child(_roots)
	for i in 5:
		var turn := TAU * i / 5.0 + randf() * 0.5
		var points := []
		for k in 6:
			var out := lerpf(0.46, 0.17, minf(k / 2.5, 1.0)) * _size
			points.append(Vector3(cos(turn + k * 0.75) * out, (k * 0.17 - 0.06) * _size, sin(turn + k * 0.75) * out))
		_roots.add_child(Forge.node(Forge.horn(points, 0.06 * _size, 7), Spells.bark()))
	_roots.scale = Vector3(1.0, 0.05, 1.0)
	_roots.create_tween().tween_property(_roots, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _untie() -> void:
	if _roots == null:
		return
	var tween := _roots.create_tween()
	tween.tween_property(_roots, "scale", Vector3(1.2, 0.02, 1.2), 0.25).set_ease(Tween.EASE_IN)
	tween.tween_callback(_roots.queue_free)
	_roots = null
