class_name Player
extends CharacterBody3D
## El personaje del jugador. Se mueve con WASD, las flechas o un mando (ver Controls), pelea (FighterCombat) y
## recibe golpes.
##
## Modelo: HeroModel (el elegido en HeroModel.CURRENT) si está en el proyecto; si no, SpiritModel, uno provisional
## hecho con formas simples.

## Le han quitado vida, y lo han derribado.
signal hurt(amount: int)
signal downed

## Escala en el mundo.
const WORLD_SCALE := 1.45

## Dirección de entrada en pantalla (x derecha, y abajo), de longitud 0..1. La pone
## el mundo cada fotograma, desde el joystick táctil o el teclado/mando.
var move_input := Vector2.ZERO
## Giro de la cámara (tercera persona) alrededor del eje Y: «arriba» en el joystick es
## alejarse de la cámara. Lo actualiza el mundo cada fotograma.
var camera_yaw := 0.0
## Punto hacia el que se gira el personaje cuando está quieto (null = no se gira). Lo usa
## el Espejo para que mire a la cámara.
var face_target: Variant = null

## Lo que mira mientras ataca (manda sobre todo lo demás; null = nada) y a qué parte de su velocidad va.
var combat_face: Variant = null
var combat_slow := 1.0

var combat: FighterCombat
var health := 1.0
## Segundos que le quedan en el suelo, y sin curarse desde el último golpe.
var _down := 0.0
var _heal_wait := 0.0
var _push := Vector3.ZERO
var _pivot: Node3D
var _hero: HeroModel
var _spirit: SpiritModel


func _ready() -> void:
	Controls.setup()
	add_to_group(FighterCombat.HEROES)
	health = max_health()
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.5
	shape.shape = capsule
	shape.position = Vector3(0, 0.75, 0)
	add_child(shape)

	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * WORLD_SCALE
	_pivot.rotation.y = camera_yaw  # empieza de espaldas a la cámara (el modelo mira a -z)
	add_child(_pivot)
	_hero = HeroModel.create()
	if _hero:
		_pivot.add_child(_hero)
		_apply_appearance()
		Game.appearance_changed.connect(_apply_appearance)
		_apply_gear()
		Game.equipment_changed.connect(_apply_gear)
		combat = FighterCombat.new()
		add_child(combat)
		combat.setup(self, _hero)
		_apply_bolt_rank()
		Game.bolt_rank_changed.connect(_apply_bolt_rank)
	else:
		_spirit = SpiritModel.new()
		_pivot.add_child(_spirit)


func _apply_bolt_rank() -> void:
	combat.rank = Game.bolt_rank


func _physics_process(delta: float) -> void:
	_recover(delta)
	var input := Vector2.ZERO if is_stunned() else move_input
	var right := Vector3(cos(camera_yaw), 0, -sin(camera_yaw))
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var direction := right * input.x - forward * input.y
	var pushed := _push
	velocity = direction * Game.player_speed() * combat_slow + pushed
	_push = _push.move_toward(Vector3.ZERO, delta * 28.0)
	move_and_slide()
	position.y = 0.0

	if is_stunned():
		pass
	elif combat_face != null:
		var at: Vector3 = combat_face - global_position
		if Vector2(at.x, at.z).length() > 0.05:
			_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-at.x, -at.z), minf(1.0, delta * 18.0))
	elif direction.length() > 0.05:
		var target_angle := atan2(-direction.x, -direction.z)
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, target_angle, minf(1.0, delta * 14.0))
	elif face_target != null:
		var to: Vector3 = face_target - global_position
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 6.0))
	# El empujón del tajo no cuenta como andar.
	_animate(delta, (velocity.length() if pushed.is_zero_approx() else direction.length() * Game.player_speed() * combat_slow) / maxf(Game.player_speed(), 0.01))


## Empujón que se va frenando (el paso de cada tajo).
func push(speed: Vector3) -> void:
	_push = speed


func is_moving() -> bool:
	return velocity.length() > 0.1


# --- Golpes ----------------------------------------------------------------------

func max_health() -> float:
	return Game.stat_value("vida")


func is_down() -> bool:
	return _down > 0.0


## En el suelo o levantándose: ni anda ni ataca, y no le pueden pegar.
func is_stunned() -> bool:
	return is_down() or (_hero != null and _hero.is_lying())


func can_fight() -> bool:
	return not is_stunned() and not is_jumping()


func roll_damage(mult: float) -> Dictionary:
	return Game.attack_damage(mult)


func center() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func nearest(a: Vector3, b: Vector3) -> Array:
	return FighterCombat.body_nearest(self, a, b)


func stick(arrow: Node3D) -> void:
	arrow.queue_free()


## Recibe un golpe de `amount`, que su Defensa rebaja. Devuelve false si ya está en el suelo.
func take_hit(amount: int, crit: bool, way: Vector3, at: Vector3, force := 1.0) -> bool:
	if is_stunned():
		return false
	var lost := Game.damage_taken(amount)
	health = maxf(health - lost, 0.0)
	_heal_wait = GameData.PLAYER_HEAL_AFTER
	CombatFx.number(get_parent(), at + Vector3(0, 0.35, 0), lost, crit, Color("ff8a80"))
	CombatFx.burst(get_parent(), at, Color("ff9d80"), 8, 2.2)
	push(Vector3(way.x, 0, way.z).normalized() * force * 1.8)
	if _hero:
		_hero.flinch(way, force)
	hurt.emit(lost)
	if health <= 0.0:
		_down = GameData.PLAYER_DOWN_TIME
		if combat:
			combat.interrupt()
		if _hero:
			_hero.fall()
		downed.emit()
	return true


## En el suelo espera a levantarse; de pie, se cura si hace rato que no le pegan.
func _recover(delta: float) -> void:
	if is_down():
		_down -= delta
		if _down <= 0.0:
			health = max_health()
			if _hero:
				_hero.get_up()
		return
	_heal_wait -= delta
	if _heal_wait <= 0.0:
		health += max_health() * GameData.PLAYER_HEAL_RATE * delta
	health = minf(health, max_health())


# --- Reacciones (las llama el mundo) --------------------------------------------

## Salta (Espacio o botón A). Devuelve false si ya estaba saltando o el modelo no
## sabe saltar.
func jump() -> bool:
	return _hero.play_jump() if _hero and can_fight() else false


func is_jumping() -> bool:
	return _hero != null and _hero.is_jumping()


## Mira a un punto del mundo (null: a nada en concreto).
func look_at_point(point: Variant) -> void:
	if _hero:
		_hero.look_at_point(point)


func celebrate() -> void:
	if _hero:
		_hero.play_celebrate()
	else:
		_spirit.play_celebrate()


## Pone el aspecto del personaje (el de la creación, o el que se cambie en el Espejo).
func _apply_appearance() -> void:
	_hero.apply_profile(Game.character)


## Le pone encima lo que lleva equipado (lo que tenga modelo).
func _apply_gear() -> void:
	var models := {}
	for slot in GameData.GEAR_SLOTS:
		models[slot] = Game.equipment.equipped_def(slot).get("model", "")
	_hero.wear_gear(models)


## Centro de la cara en el mundo (para que la cámara del Espejo la encuadre).
func face_position() -> Vector3:
	return _hero.face_center() if _hero else global_position + Vector3(0, 1.2, 0)


## Modelo en uso: HeroModel o SpiritModel.
func model() -> Node3D:
	return _hero if _hero else _spirit


func _animate(delta: float, speed01: float) -> void:
	if _hero:
		_hero.travel = velocity
		_hero.animate(delta, speed01)
	else:
		_spirit.animate(delta, speed01)
