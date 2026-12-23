class_name Projectile
extends Node3D
## Flecha o hechizo en el aire. Avanza solo y mira en cada tramo si ha dado a algo del grupo de blancos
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
## 0: flecha; si no, hechizo que explota con ese alcance (m).
var blast := 0.0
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


## Bola de luz con estela. `power` (0 a 1) la hace mayor.
static func spell(speed: Vector3, power: float, reach: float) -> Projectile:
	var p := Projectile.new()
	p.velocity = speed
	p.radius = lerpf(0.10, 0.24, power)
	p.blast = reach
	p.add_child(Props.sphere(p.radius * 0.6, Color("d8fff6"), Vector3.ZERO, 1.6))
	p.add_child(Props.sphere(p.radius, Color(CombatFx.MAGIC, 0.45), Vector3.ZERO, 1.5))
	(p.get_child(-1) as MeshInstance3D).material_override = Props.mat(Color(CombatFx.MAGIC, 0.4), 1.5, true)
	for child: MeshInstance3D in p.get_children():
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = CombatFx.MAGIC
	light.light_energy = 1.2 + power * 1.8
	light.omni_range = 3.0 + power * 2.0
	p.add_child(light)
	var trail := CPUParticles3D.new()
	trail.amount = 26
	trail.lifetime = 0.4
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = p.radius * 0.6
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_max = 0.5
	trail.spread = 180.0
	trail.scale_amount_curve = CombatFx._fade()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * p.radius * 0.45
	mesh.material = Props.mat(CombatFx.MAGIC, 2.0)
	trail.mesh = mesh
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(trail)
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
	if to.y <= 0.02:
		_land()


func _hit(target: Node3D, at: Vector3) -> void:
	_stuck = true
	struck.emit(target, at)
	if blast > 0.0:
		CombatFx.blast(get_parent(), at, maxf(blast, 0.45))
		queue_free()
		return
	# Entra un poco más y se queda.
	global_position += velocity.normalized() * 0.10
	set_physics_process(false)
	target.stick(self)


func _land() -> void:
	_stuck = true
	global_position.y = 0.03
	if blast > 0.0:
		CombatFx.blast(get_parent(), global_position, maxf(blast, 0.45))
		struck.emit(null, global_position)
		queue_free()
		return
	_life = GROUND_TIME
