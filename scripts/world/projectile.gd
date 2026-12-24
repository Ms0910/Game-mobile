class_name Projectile
extends Node3D
## Flecha en el aire. Avanza sola y mira en cada tramo si ha dado a algo del grupo de blancos
## (`foes`) o al suelo. Lo crea FighterCombat.

## Ha dado a ese blanco en ese punto.
signal struck(target: Node3D, at: Vector3)

const LIFE := 3.0
const ARROW_FALL := 5.0
## Lo que se queda clavada en el suelo.
const GROUND_TIME := 6.0

var velocity := Vector3.ZERO
var gravity := 0.0
## Grupo de los que puede herir.
var foes := FighterCombat.FOES
var radius := 0.05
var _life := LIFE
var _stuck := false


static func arrow(speed: Vector3, size: float) -> Projectile:
	var p := Projectile.new()
	p.velocity = speed
	p.gravity = ARROW_FALL
	var model := Bow.arrow()
	model.scale = Vector3.ONE * size
	# El origen, en la punta: es la que choca.
	model.position.z = (Bow.ARROW - 0.10) * size
	p.add_child(model)
	return p


func _ready() -> void:
	_face()


func _face() -> void:
	if velocity.length() > 0.01:
		var up := Vector3.UP if absf(velocity.normalized().y) < 0.99 else Vector3.RIGHT
		global_basis = Basis.looking_at(velocity, up)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _stuck:
		return
	velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta
	for target: Node3D in get_tree().get_nodes_in_group(foes):
		if target.is_down():
			continue
		var near: Array = target.nearest(from, to)
		if near[1] <= FighterCombat.RADIUS * 0.75 + radius:
			global_position = near[2]
			_hit(target, near[2])
			return
	global_position = to
	_face()
	if to.y <= Terrain.height(to.x, to.z) + 0.02:
		_land()


func _hit(target: Node3D, at: Vector3) -> void:
	_stuck = true
	struck.emit(target, at)
	# Entra un poco más y se queda.
	global_position += velocity.normalized() * 0.10
	set_physics_process(false)
	target.stick(self)


func _land() -> void:
	_stuck = true
	BowSound.hit(get_parent(), global_position, "suelo")
	global_position = Terrain.on_ground(global_position, 0.03)
	_life = GROUND_TIME
