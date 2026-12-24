class_name Rival
extends CharacterBody3D
## Rival humano para practicar: el mismo cuerpo, la misma espada y los mismos tajos que el jugador, manejados por el
## juego. Espera en su sitio; si te acercas o le das, va a por ti. Si lo derribas, se levanta al rato y te deja en paz
## hasta que te alejes y vuelvas, o le pegues. Sus números están en GameData.RIVAL.

## Lo han derribado.
signal defeated

enum Mood { WAIT, FIGHT, BACK }

const LOOK := {"cuerpo": "masculino", "constitucion": "normal", "pelo": "guerrero", "barba": "corta"}
## Distancia a la que se para a pegar, y a la que da un tajo.
const GAP := 1.5
const STRIKE := 2.1
const GRAVITY_PUSH := 26.0

var health := float(GameData.RIVAL["health"])
## De qué es, para cómo suena al darle (SwordSound).
var stuff := "cuerpo"
var mood := Mood.WAIT
## A quién ataca.
var foe: Player
## Quieto y sin atacar (con una pantalla abierta).
var calm := false
var combat: FighterCombat
## Los pone FighterCombat (como en Player).
var combat_face: Variant = null
var combat_slow := 1.0

var _hero: HeroModel
var _pivot: Node3D
var _bar: HealthBar
var _push := Vector3.ZERO
var _walk := Vector3.ZERO
var _shove := Vector3.ZERO
var _keep := Vector3.ZERO
## Segundos que le quedan tambaleándose: ni anda ni ataca.
var _reel := 0.0
var _rest := 0.0
var _swinging := 0.0
var _side := 1.0
var _down := 0.0
var _truce := false


func _ready() -> void:
	add_to_group(FighterCombat.FOES)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.5
	shape.shape = capsule
	shape.position.y = 0.75
	add_child(shape)
	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * Player.WORLD_SCALE
	# De cara al claro (el modelo mira a -Z).
	_pivot.rotation.y = PI
	add_child(_pivot)
	_hero = HeroModel.create()
	if _hero:
		_pivot.add_child(_hero)
		var look := CharacterProfile.from_dict({"appearance": LOOK})
		look.appearance["color_pelo"] = CharacterProfile._color_key(GameData.HAIR_COLORS[2]["color"])
		look.appearance["color_piel"] = CharacterProfile._color_key(GameData.SKIN_COLORS[3]["color"])
		_hero.apply_profile(look)
		_hero.wear_gear({"armadura": "armadura", "arma": "espada"})
		_hero.set_calm_mood("esfuerzo")
		combat = FighterCombat.new()
		add_child(combat)
		combat.setup(self, _hero, FighterCombat.HEROES)
	_bar = HealthBar.new()
	_bar.position.y = 2.25
	add_child(_bar)


# --- Como blanco (igual que TrainingDummy y Player) -----------------------------------

func is_down() -> bool:
	return _down > 0.0


func center() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func nearest(a: Vector3, b: Vector3) -> Array:
	return FighterCombat.body_nearest(self, a, b)


func stick(arrow: Node3D) -> void:
	arrow.queue_free()


func take_hit(amount: int, crit: bool, way: Vector3, at: Vector3, force := 1.0) -> bool:
	if is_down():
		return false
	health = maxf(health - amount, 0.0)
	CombatFx.number(get_parent(), at + Vector3(randf_range(-0.2, 0.2), 0.35, 0), amount, crit)
	CombatFx.burst(get_parent(), at, Color("ffd9a0"), 14 if crit else 8, 2.4)
	_truce = false
	mood = Mood.FIGHT
	if _hero:
		_hero.flinch(way, force * (1.4 if crit else 1.0))
	var hard := force >= FighterCombat.HEAVY or crit
	_push = Vector3(way.x, 0, way.z).normalized() * force * (3.0 if hard else 2.2)
	if health <= 0.0:
		_fall()
	elif hard:
		# Un golpe fuerte le corta lo que esté haciendo y lo hace tambalearse unos pasos.
		_reel = GameData.RIVAL["stagger"]
		combat.stagger(_reel)
		_swinging = 0.0
		_rest = maxf(_rest, 0.7)
	return true


## Le han parado el tajo del todo: sale rebotado.
func recoil(way: Vector3) -> void:
	_reel = GameData.RIVAL["stagger"]
	combat.stagger(_reel)
	_swinging = 0.0
	_rest = maxf(_rest, 0.7)
	_push = Vector3(way.x, 0, way.z).normalized() * 5.0
	_hero.flinch(way, 1.8)


func _fall() -> void:
	_down = GameData.RIVAL["down_time"]
	mood = Mood.WAIT
	combat.interrupt()
	_swinging = 0.0
	if _hero:
		_hero.fall()
	defeated.emit()


# --- Como luchador (lo que pide FighterCombat) ----------------------------------------

func can_fight() -> bool:
	return not is_down() and not (_hero and _hero.is_lying())


func roll_damage(mult: float) -> Dictionary:
	var crit := randf() * 100.0 < float(GameData.RIVAL["crit"])
	var spread := randf_range(1.0 - GameData.DAMAGE_SPREAD, 1.0 + GameData.DAMAGE_SPREAD)
	return {"amount": maxi(1, roundi(GameData.RIVAL["attack"] * mult * spread * (GameData.CRIT_MULT if crit else 1.0))), "crit": crit}


func push(speed: Vector3) -> void:
	_push = speed


func model() -> HeroModel:
	return _hero


# --- Qué hace ---------------------------------------------------------------------------

## En cada fotograma, como Player.
func _process(delta: float) -> void:
	var data := GameData.RIVAL
	var walk := Vector3.ZERO
	if is_down():
		_down -= delta
		if _down <= 0.0:
			health = data["health"]
			_truce = true
			if _hero:
				_hero.get_up()
	elif _reel > 0.0:
		_reel -= delta
	elif can_fight() and foe != null:
		walk = _think(delta)
	var full: float = data["speed"]
	_walk = _walk.lerp(walk * full * combat_slow, 1.0 - exp(-delta * Player.PICK_UP))
	if walk == Vector3.ZERO and _walk.length() < 0.08:
		_walk = Vector3.ZERO
	_shove = _shove.lerp(_push, 1.0 - exp(-delta * Player.SHOVE_RATE))
	_keep = combat.keep_off(_walk + _shove, delta) if combat else Vector3.ZERO
	velocity = _walk + _shove + _keep
	_push = _push.move_toward(Vector3.ZERO, delta * GRAVITY_PUSH)
	var before := position
	move_and_slide()
	position = Terrain.walk(before, position)
	if can_fight():
		_face(delta, walk)
	if _hero:
		_hero.travel = walk * full * combat_slow + _shove + _keep
		_hero.animate(delta, _walk.length() / GameData.PLAYER_SPEED)
	_bar.show_part(health / float(data["health"]))


func _face(delta: float, walk: Vector3) -> void:
	var to := walk
	if combat_face != null:
		to = combat_face - global_position
	elif mood == Mood.FIGHT:
		to = foe.global_position - global_position
	elif walk.length() < 0.05:
		to = Vector3(0, 0, 1)
	if Vector2(to.x, to.z).length() > 0.05:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 9.0))


## Decide y devuelve hacia dónde anda (longitud 0 a 1).
func _think(delta: float) -> Vector3:
	var data := GameData.RIVAL
	var to := foe.global_position - global_position
	to.y = 0.0
	var distance := to.length()
	var from_post := foe.global_position.distance_to(GameData.RIVAL_POS)
	if _hero:
		_hero.look_at_point(foe.face_position() if distance < 9.0 and not foe.is_down() else null)
	if _truce and distance > float(data["see"]) + 1.5:
		_truce = false
	if mood != Mood.FIGHT and not _truce and not calm and not foe.is_down() and distance < float(data["see"]):
		mood = Mood.FIGHT
		_rest = 0.5
	if mood == Mood.FIGHT and (foe.is_down() or from_post > float(data["leash"])):
		_truce = foe.is_down()
		_swinging = 0.0
		combat.release()
		mood = Mood.BACK
	match mood:
		Mood.FIGHT:
			return _fight(delta, to, distance)
		Mood.BACK:
			var home := GameData.RIVAL_POS - global_position
			home.y = 0.0
			if home.length() < 0.25:
				mood = Mood.WAIT
				health = data["health"]
				combat.stop()
				return Vector3.ZERO
			return home.normalized() * minf(1.0, home.length()) * 0.75
	return Vector3.ZERO


func _fight(delta: float, to: Vector3, distance: float) -> Vector3:
	combat.aim = foe.center()
	if calm:
		combat.release()
		return Vector3.ZERO
	if _swinging > 0.0:
		# Mientras mantiene «pulsado», encadena tajos.
		_swinging -= delta
		if _swinging <= 0.0:
			combat.release()
			var rest: Vector2 = GameData.RIVAL["rest"]
			_rest = randf_range(rest.x, rest.y)
			_side = -_side
		return to.normalized() if distance > GAP else Vector3.ZERO
	if combat.is_attacking():
		return Vector3.ZERO
	_rest -= delta
	if distance > STRIKE:
		return to.normalized()
	if _rest <= 0.0:
		var swings: Vector2i = GameData.RIVAL["swings"]
		_swinging = randi_range(swings.x, swings.y) * 0.62 - 0.3
		combat.press()
		return Vector3.ZERO
	# Entre ataques, da vueltas alrededor sin perder la distancia.
	var around := to.normalized().cross(Vector3.UP) * _side * 0.4
	return around - to.normalized() * 0.35 if distance < GAP else around
