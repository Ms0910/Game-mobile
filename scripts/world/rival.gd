class_name Rival
extends CharacterBody3D
## Enemigo humano (GameData.ENEMIES): el rival para practicar y los del camino. El mismo cuerpo, la misma espada y los
## mismos tajos que el jugador, manejados por el juego. Espera en su sitio; si te acercas o le das, va a por ti. Si lo
## derribas, se levanta al rato y te deja en paz hasta que te alejes y vuelvas, o le pegues. Avisa antes de atacar con un
## destello de la hoja, y de tus tajos a veces se cubre o se aparta; el fuerte le rompe el bloqueo. Los que llevan arco pelean de
## lejos (_shoot), y puede no ser humano: «being», otra malla con los mismos huesos.

## Lo han derribado.
signal defeated
## El jefe: empieza a pelear, se enfurece y lo deja (vuelve a su sitio y se cura).
signal roused
signal raged
signal settled
## El jefe ha golpeado el suelo.
signal quaked

enum Mood { WAIT, FIGHT, BACK }

const LOOK := {"cuerpo": "masculino", "constitucion": "normal", "pelo": "guerrero", "barba": "corta", "pelo_n": 2, "piel_n": 3}
## Distancia a la que se para a pegar, y a la que da un tajo.
const GAP := 1.5
const STRIKE := 2.1
## Lo que clava al jugador el golpe al suelo (s).
const QUAKE_HOLD := 0.11
const PUSH_BRAKE := 26.0
## Con arco: lo que tarda en salir la flecha desde que fija el tiro (s), la parte de lo que vas a andar con la que cuenta, y lo más
## que aguanta sin soltar (s).
const SET_AIM := 0.22
const LEAD := 0.7
const HOLD_MOST := 4.0
## Si te acercas a menos de esta parte de la distancia que guarda, retrocede a trompicones: cuánto rato y cada cuánto (s).
const TOO_NEAR := 0.6
const FLEE := Vector2(1.2, 5.0)
## Dónde va la corona del jefe, desde el hueso de la cabeza.
const CROWN_AT := Vector3(0, 0.115, 0.0)

## Más lejos de esto (m) y en su sitio, ni se ve ni gasta; y aún más lejos, se le quita el cuerpo.
const FAR := 65.0
const GONE := 80.0
## Herido desde fuera de su zona («leash», o menos de estos metros antes de salir), con el arco o un hechizo, no se da por vencido:
## durante estos segundos va a por el jugador hasta esos metros más allá. Si no, volvería y se curaría entre golpe y golpe.
const GRUDGE := 7.0
const GRUDGE_NEAR := 1.0
const GRUDGE_FAR := 26.0
## Desde dónde se lee su nombre (m), y de qué color según lo que saca de nivel al jugador: más, parecido o mucho menos.
const PLATE_FROM := 13.0
const PLATE := {"hard": Color("ff8a70"), "even": Color("f4ecd8"), "easy": Color("9aa39a")}

## Quién es, sus números y su sitio. Se ponen antes de añadirlo al mundo.
var kind := "rival"
var data: Dictionary = GameData.RIVAL
var home := GameData.RIVAL_POS
## Su nivel, y la vida entera que tiene con él.
var level := 1
var full_health := float(GameData.RIVAL["health"])
var health := float(GameData.RIVAL["health"])
## De qué es, para cómo suena al darle (SwordSound).
var stuff := "cuerpo"
var mood := Mood.WAIT
## Cómo se defiende (ver GameData.ENEMIES).
var wits: Dictionary = GameData.RIVAL["wits"]
## A quién ataca.
var foe: Player
## Quieto y sin atacar (con una pantalla abierta).
var calm := false
## Lo que le queda de rencor (s).
var _grudge := 0.0
var combat: FighterCombat
## Los pone FighterCombat (como en Player).
var combat_face: Variant = null
var combat_slow := 1.0

var _hero: HeroModel
var _pivot: Node3D
var _bar: HealthBar
## Nombre y nivel, que se ven de cerca.
var _plate: Label3D
var _push := Vector3.ZERO
var _walk := Vector3.ZERO
var _shove := Vector3.ZERO
var _keep := Vector3.ZERO
## Segundos que le quedan tambaleándose: ni anda ni ataca.
var _reel := 0.0
var _rest := 0.0
var _swinging := 0.0
var _side := 1.0
## Avisado ya de este ataque.
var _warned := false
## Lo que va a hacer con el tajo que le tiran («», «bloqueo» o «esquiva») y lo que tarda en hacerlo; el último tajo que ha visto.
var _plan := ""
var _react := 0.0
var _seen := ""
## Segundos que le quedan cubierto, y apartándose (no le dan).
var _cover := 0.0
var _dodging := 0.0
var _down := 0.0
var _truce := false
## Con arco: a dónde va el tiro, lo que lleva tensando, lo que le queda retrocediendo y hasta que puede volver a hacerlo (s).
var _mark := Vector3.ZERO
var _drawing := 0.0
var _flee := 0.0
var _flee_wait := 0.0
## Jefe: segundos hasta el próximo golpe al suelo, su círculo y lo que tarda en caer; y si ya está furioso.
var _quake_wait := 0.0
var _danger: CombatFx.Danger
var _danger_time := 1.0
var raging := false


## `at_level`: 0, el suyo.
static func create(who: String, at: Vector3, against: Player, at_level := 0) -> Rival:
	var enemy := Rival.new()
	enemy.kind = who
	enemy.data = GameData.ENEMIES[who]
	enemy.level = at_level if at_level > 0 else int(enemy.data["level"])
	enemy.full_health = roundf(float(enemy.data["health"]) * enemy._grown(GameData.FOE_GROWTH.x))
	enemy.health = enemy.full_health
	enemy.wits = enemy.data["wits"]
	enemy.home = at
	enemy.position = at
	enemy.foe = against
	return enemy


## Lo que ha crecido un número suyo por estar a otro nivel que el de sus datos.
func _grown(rate: float) -> float:
	return (1.0 + rate * (level - 1)) / (1.0 + rate * (int(data["level"]) - 1))


func _ready() -> void:
	var size: float = data.get("size", 1.0)
	add_to_group(FighterCombat.FOES)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42 * size
	capsule.height = 1.5 * size
	shape.shape = capsule
	shape.position.y = 0.75 * size
	add_child(shape)
	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * Player.WORLD_SCALE * size
	# De cara al claro (el modelo mira a -Z).
	_pivot.rotation.y = PI
	add_child(_pivot)
	if foe == null or foe.global_position.distance_to(home) < FAR:
		_wake()
	_bar = HealthBar.new()
	_bar.position.y = 2.25 * size
	add_child(_bar)
	_plate = Props.label("%s  ·  Nv %d" % [data["name"], level], Vector3(0, 2.48 * size, 0), 34)
	_plate.visible = false
	add_child(_plate)


## El aspecto de un enemigo (su «look» en GameData.ENEMIES), como perfil de personaje.
static func profile_of(traits: Dictionary) -> CharacterProfile:
	var look := CharacterProfile.from_dict({"appearance": traits})
	look.appearance["color_pelo"] = CharacterProfile._color_key(GameData.HAIR_COLORS[traits["pelo_n"]]["color"])
	if traits.has("marca_n"):
		look.appearance["color_marca"] = CharacterProfile._color_key(GameData.MARK_COLORS[traits["marca_n"]]["color"])
	look.appearance["color_piel"] = CharacterProfile._color_key(GameData.SKIN_COLORS[traits["piel_n"]]["color"])
	return look


## Le pone lo que lleva un enemigo con esos datos.
static func dress(hero: HeroModel, who: Dictionary) -> void:
	var being: String = who.get("being", "")
	hero.become(being)
	hero.wear_gear({"armadura": "armadura" if being == "" else "", "arma": who.get("weapon", "espada")})


## Pelea de lejos, con el arco.
func is_archer() -> bool:
	return data.get("weapon", "") == "arco"


## Le pone el cuerpo. Pesa (unos 10 MB cada uno), así que solo lo tienen los que están cerca del jugador.
func _wake() -> void:
	if combat != null:
		return
	var traits: Dictionary = data.get("look", LOOK)
	var look := profile_of(traits)
	_hero = HeroModel.create(look.appearance)
	if _hero:
		_pivot.add_child(_hero)
		_hero.apply_profile(look)
		dress(_hero, data)
		if data.has("cloth"):
			_dye(data["cloth"])
		_hero.set_calm_mood("esfuerzo")
		combat = FighterCombat.new()
		add_child(combat)
		combat.setup(self, _hero, FighterCombat.HEROES)
		combat.can_parry = false
		combat.might = data.get("might", 1.0)
		combat.voice.who = traits["cuerpo"]
		# Cada uno tiene la suya; los más grandes, más grave.
		combat.voice.tone = lerpf(0.9, 1.06, absf(sin(home.z * 7.0))) / float(data.get("size", 1.0)) * float(data.get("tone", 1.0))
		combat.stows = not data.has("being")
		combat.steps.volume = -4.0
		_set_pace()
		if data.get("crown", false):
			_crown()


func _sleep() -> void:
	if combat == null:
		return
	combat.voice.queue_free()
	combat.queue_free()
	combat = null
	_hero.queue_free()
	_hero = null


## Su ritmo de pelea; furioso, más rápido.
func _set_pace() -> void:
	var haste: float = data["rage"]["tempo"] if raging else 1.0
	combat.windup = data["windup"] * haste
	combat.tempo = data["tempo"] * haste


## Corona de puntas, encendida.
func _crown() -> void:
	var head := _hero.get("_head") as Node3D
	if head == null:
		return
	var crown := Node3D.new()
	crown.name = "Corona"
	var metal := Props.mat(Color("3a2420"), 0.0)
	var ember := Props.mat(Color("ff5a26"), 2.2)
	crown.add_child(Props.ring(0.118, 0.016, Color("3a2420"), 0.0, 0.0))
	for i in 9:
		var spike := CylinderMesh.new()
		var tall := 0.10 if i % 2 == 0 else 0.065
		spike.top_radius = 0.0
		spike.bottom_radius = 0.014
		spike.height = tall
		spike.radial_segments = 5
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 9.0)
		var node := Props.mesh_node(spike, ember if i % 2 == 0 else metal, way * 0.112 + Vector3(0, tall * 0.5, 0), false)
		crown.add_child(node)
	head.add_child(crown)
	crown.position = CROWN_AT


## Tiñe la armadura, solo la suya.
func _dye(color: Color) -> void:
	var armor := _hero.find_child("Armadura", true, false) as MeshInstance3D
	if armor == null:
		return
	for i in armor.mesh.get_surface_count():
		var material := armor.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
		material.albedo_color = color
		armor.set_surface_override_material(i, material)


# --- Como blanco (igual que TrainingDummy y Player) -----------------------------------

func is_down() -> bool:
	return _down > 0.0


func center() -> Vector3:
	return global_position + Vector3(0, 1.2 * float(data.get("size", 1.0)), 0)


func nearest(a: Vector3, b: Vector3) -> Array:
	return FighterCombat.body_nearest(self, a, b, data.get("size", 1.0))


func stick(arrow: Node3D) -> void:
	arrow.queue_free()


func take_hit(amount: int, crit: bool, way: Vector3, at: Vector3, force := 1.0) -> bool:
	if is_down() or _dodging > 0.0:
		return false
	_truce = false
	_hold_grudge()
	_rouse()
	var hard := force >= FighterCombat.HEAVY or crit
	var part := combat.defend(way, at) if combat else 1.0
	if part < 1.0 and force < FighterCombat.HEAVY:
		# Lo para con la espada: le llega poco y apenas lo mueve.
		amount = maxi(1, roundi(amount * part))
		crit = false
		hard = false
		force *= 0.35
	else:
		# Se lo rompe: suena también el golpe.
		combat.stopped = ""
	health = maxf(health - amount, 0.0)
	CombatFx.number(get_parent(), at + Vector3(randf_range(-0.2, 0.2), 0.35, 0), amount, crit)
	CombatFx.burst(get_parent(), at, Color("ffd9a0"), 14 if crit else 8, 2.4)
	if not hard:
		force /= float(data.get("weight", 1.0))
	if _hero:
		_hero.flinch(way, force * (1.4 if crit else 1.0))
	_push = Vector3(way.x, 0, way.z).normalized() * force * (3.0 if hard else 2.2)
	if health <= 0.0:
		_fall()
		return true
	if combat and combat.stopped == "":
		combat.voice.say("dolor")
	_check_rage()
	if hard:
		# Un golpe fuerte le corta lo que esté haciendo y lo hace tambalearse unos pasos.
		_stumble()
	return true


## Pierde vida poco a poco (Ailments, y los hechizos que duran): no lo mueve ni le corta lo que hace.
func suffer(amount: int, color: Color) -> bool:
	if is_down():
		return false
	_truce = false
	_hold_grudge()
	_rouse()
	health = maxf(health - amount, 0.0)
	CombatFx.number(get_parent(), center() + Vector3(randf_range(-0.3, 0.3), 0.5, 0), amount, false, color)
	if health <= 0.0:
		_fall()
	else:
		_check_rage()
	return true


## Lo que le hacen el frío, las raíces y el vórtice (1 = todo). Con el jefe pueden poco.
func yielding() -> float:
	return 0.35 if data.get("boss", false) else 1.0 / maxf(float(data.get("weight", 1.0)), 1.0)


func _check_rage() -> void:
	if data.has("rage") and not raging and health <= full_health * float(data["rage"]["at"]):
		raging = true
		_quake_wait = 1.5
		if _danger == null:
			_set_pace()
		raged.emit()


## Le han dado desde el borde de su zona o desde fuera.
func _hold_grudge() -> void:
	if foe != null and foe.global_position.distance_to(home) > float(data["leash"]) - GRUDGE_NEAR:
		_grudge = GRUDGE


## Va a por el jugador.
func _rouse() -> void:
	if mood == Mood.FIGHT:
		return
	mood = Mood.FIGHT
	_quake_wait = 4.0
	roused.emit()


## Se tambalea: suelta lo que estuviera haciendo y no ataca en un rato.
func _stumble() -> void:
	_drop_danger()
	_uncover()
	_reel = data["stagger"]
	_flee = 0.0
	combat.stagger(_reel)
	_swinging = 0.0
	_rest = maxf(_rest, 0.7)


func _uncover() -> void:
	_plan = ""
	_cover = 0.0
	combat.guard(false)


## Le han parado el tajo del todo: sale rebotado.
func recoil(way: Vector3) -> void:
	_stumble()
	_push = Vector3(way.x, 0, way.z).normalized() * 5.0
	_hero.flinch(way, 1.8)


func _fall() -> void:
	_down = data["down_time"]
	raging = false
	_drop_danger()
	mood = Mood.WAIT
	_uncover()
	combat.interrupt()
	combat.voice.say("caida")
	_swinging = 0.0
	if _hero:
		_hero.fall()
	defeated.emit()


# --- Como luchador (lo que pide FighterCombat) ----------------------------------------

func can_fight() -> bool:
	return not is_down() and not (_hero and _hero.is_lying())


func roll_damage(mult: float) -> Dictionary:
	var crit := randf() * 100.0 < float(data["crit"])
	var spread := randf_range(1.0 - GameData.DAMAGE_SPREAD, 1.0 + GameData.DAMAGE_SPREAD)
	return {"amount": maxi(1, roundi(data["attack"] * _grown(GameData.FOE_GROWTH.y) * mult * spread * (GameData.CRIT_MULT if crit else 1.0))), "crit": crit}


func push(speed: Vector3) -> void:
	_push = speed


## Se queda clavado por un golpe.
func freeze(time: float, shove := Vector3.ZERO) -> void:
	if combat:
		combat.freeze(time, shove)


func model() -> HeroModel:
	return _hero


# --- Qué hace ---------------------------------------------------------------------------

## En cada fotograma, como Player.
func _process(delta: float) -> void:
	if combat and combat.is_frozen():
		return
	if mood == Mood.WAIT and not is_down() and foe != null:
		var away := foe.global_position.distance_to(global_position)
		if away > FAR:
			visible = false
			if away > GONE:
				_sleep()
			return
	visible = true
	_wake()
	var walk := Vector3.ZERO
	_dodging = maxf(_dodging - delta, 0.0)
	if is_down():
		_down -= delta
		if _down <= 0.0:
			health = full_health
			_truce = true
			if _hero:
				_hero.get_up()
	elif _reel > 0.0:
		_reel -= delta
	elif can_fight() and foe != null:
		walk = _think(delta)
	var full: float = data["speed"]
	if _hero:
		full *= _hero.lurch()
	full *= Ailments.pace_of(self)
	if combat:
		combat.drag = Ailments.drag_of(self)
	_walk = _walk.lerp(walk * full * combat_slow, 1.0 - exp(-delta * Player.PICK_UP))
	if walk == Vector3.ZERO and _walk.length() < 0.08:
		_walk = Vector3.ZERO
	_shove = _shove.lerp(_push, 1.0 - exp(-delta * Player.SHOVE_RATE))
	_keep = combat.keep_off(_walk + _shove, delta) if combat else Vector3.ZERO
	velocity = _walk + _shove + _keep
	_push = _push.move_toward(Vector3.ZERO, delta * PUSH_BRAKE)
	var before := position
	move_and_slide()
	position = Terrain.walk(before, position)
	if can_fight():
		_face(delta, walk)
	if _hero:
		_hero.travel = walk * full * combat_slow + _shove + _keep
		_hero.animate(delta, _walk.length() / GameData.PLAYER_SPEED)
	_plate.visible = not is_down() and not (mood == Mood.FIGHT and data.get("boss", false)) and foe != null and foe.global_position.distance_to(global_position) < PLATE_FROM
	if _plate.visible:
		var gap := level - Game.level
		_plate.modulate = PLATE["hard" if gap >= 3 else "easy" if gap < -int(GameData.XP["fair"]) else "even"]
	# La vida del jefe va en la pantalla (Hud.set_boss).
	if not data.get("boss", false):
		_bar.show_part(health / full_health)


func _face(delta: float, walk: Vector3) -> void:
	var to := walk
	if combat_face != null:
		to = combat_face - global_position
	elif mood == Mood.FIGHT:
		to = foe.global_position - global_position
	elif walk.length() < 0.05:
		to = Vector3(0, 0, 1)
	if Vector2(to.x, to.z).length() > 0.05:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * float(data.get("turn", 9.0))))


## Decide y devuelve hacia dónde anda (longitud 0 a 1).
func _think(delta: float) -> Vector3:
	var to := foe.global_position - global_position
	to.y = 0.0
	var distance := to.length()
	var from_post := foe.global_position.distance_to(home)
	if _hero:
		_hero.look_at_point(foe.face_position() if distance < maxf(9.0, data["see"]) and not foe.is_down() else null)
	if _truce and distance > float(data["see"]) + 1.5:
		_truce = false
	if mood != Mood.FIGHT and not _truce and not calm and not foe.is_down() and distance < float(data["see"]):
		_rouse()
		_rest = 0.5
	_grudge -= delta
	if mood == Mood.FIGHT and (foe.is_down() or from_post > float(data["leash"]) + (GRUDGE_FAR if _grudge > 0.0 else 0.0)):
		_truce = foe.is_down()
		_swinging = 0.0
		_flee = 0.0
		_uncover()
		_drop_danger()
		_let_be()
		mood = Mood.BACK
		raging = false
		_set_pace()
		settled.emit()
	match mood:
		Mood.FIGHT:
			return _fight(delta, to, distance)
		Mood.BACK:
			var way := home - global_position
			way.y = 0.0
			if way.length() < 0.25:
				mood = Mood.WAIT
				health = full_health
				combat.stop()
				return Vector3.ZERO
			return way.normalized() * minf(1.0, way.length()) * 0.75
	return Vector3.ZERO


func _fight(delta: float, to: Vector3, distance: float) -> Vector3:
	combat.aim = foe.center()
	if calm:
		_uncover()
		_drop_danger()
		_let_be()
		return Vector3.ZERO
	if data.has("quake") and _pound(delta, distance):
		return Vector3.ZERO
	if _defend(delta, to, distance):
		return Vector3.ZERO
	if is_archer():
		return _shoot(delta, to, distance)
	if _swinging > 0.0:
		# Mientras mantiene «pulsado», encadena tajos.
		_swinging -= delta
		if not _warned and combat.is_winding():
			_warned = true
			combat.warn()
		if _swinging <= 0.0:
			combat.release()
			var rest: Vector2 = data["rest"]
			_rest = randf_range(rest.x, rest.y) * (float(data["rage"]["rest"]) if raging else 1.0)
			_side = -_side
		return to.normalized() if distance > GAP else Vector3.ZERO
	if combat.is_attacking():
		return Vector3.ZERO
	_rest -= delta
	if distance > STRIKE:
		return to.normalized()
	if _rest <= 0.0:
		var swings: Vector2i = data["swings"]
		_swinging = randi_range(swings.x, swings.y) * 0.62 - 0.3
		_warned = false
		combat.press()
		return Vector3.ZERO
	# Entre ataques, da vueltas alrededor sin perder la distancia.
	var around := to.normalized().cross(Vector3.UP) * _side * 0.4
	return around - to.normalized() * 0.35 if distance < GAP else around


## Deja de atacar. El arco lo destensa sin que salga la flecha.
func _let_be() -> void:
	if not is_archer():
		combat.release()
	elif combat.is_attacking():
		_swinging = 0.0
		combat.interrupt()


## Con el arco: guarda las distancias («keep»), tensa, avisa con un destello cuando ya no puede más y suelta al poco («hold»). El
## tiro va a donde vas a estar, pero lo fija un instante antes de soltar: cambiando de rumbo entonces, no da. Si te le echas encima,
## retrocede a trompicones sin dejar de mirarte y vuelve a tensar.
func _shoot(delta: float, to: Vector3, distance: float) -> Vector3:
	var keep: Vector2 = data["keep"]
	var away := -to.normalized()
	_flee_wait -= delta
	if _swinging > 0.0:
		_drawing += delta
		if combat.pull() >= 1.0:
			if not _warned:
				_warned = true
				combat.warn()
			_swinging -= delta
		if _swinging > SET_AIM:
			var flight: float = distance / (GameData.ATTACKS["arco"]["speed"] as Vector2).y
			_mark = foe.center() + Vector3(foe.velocity.x, 0, foe.velocity.z) * flight * LEAD
		combat.aim = _mark
		if _swinging <= 0.0:
			combat.release()
			var rest: Vector2 = data["rest"]
			_rest = randf_range(rest.x, rest.y)
			_side = -_side
		elif _drawing > HOLD_MOST:
			# Algo le ha quitado el tiro.
			_let_be()
			_swinging = 0.0
		return away if distance < keep.x else away.cross(Vector3.UP) * _side * 0.5
	if combat.is_attacking():
		combat.aim = _mark
		return Vector3.ZERO
	_rest -= delta
	if _flee > 0.0:
		_flee -= delta
		return (away + away.cross(Vector3.UP) * _side * 0.4).normalized()
	if distance < keep.x * TOO_NEAR and _flee_wait <= 0.0:
		_flee = FLEE.x
		_flee_wait = FLEE.y
		_rest = minf(_rest, 0.0)
		return away
	if distance > keep.y:
		return -away
	if _rest <= 0.0:
		var hold: Vector2 = data["hold"]
		_swinging = SET_AIM + randf_range(hold.x, hold.y)
		_drawing = 0.0
		_warned = false
		_mark = foe.center()
		combat.press()
	return Vector3.ZERO


## El jefe golpea el suelo: carga el tajo de arriba abajo mientras se llena un círculo rojo y, al caer, da a todo lo que haya
## dentro que no esté saltando ni esquivando. Devuelve true mientras está en ello.
func _pound(delta: float, distance: float) -> bool:
	var quake: Dictionary = data["quake"]
	if _danger == null:
		_quake_wait -= delta
		if _quake_wait > 0.0 or distance > float(quake["reach"]) * 0.8 or _swinging > 0.0 or _cover > 0.0 or not combat.slam(quake["warn"]):
			return false
		_danger = CombatFx.Danger.new(quake["reach"])
		add_child(_danger)
		_danger_time = combat.time_to_cut()
		combat.warn()
		return true
	var left := combat.time_to_cut()
	if left == INF:
		_drop_danger()
		return false
	_danger.fill(1.0 - left / _danger_time)
	if left > 0.0:
		return true
	_drop_danger()
	CombatFx.quake(get_parent(), global_position, quake["reach"])
	quaked.emit()
	if distance < float(quake["reach"]) and not foe.is_jumping():
		var way := foe.global_position - global_position
		if foe.take_hit(roll_damage(quake["mult"])["amount"], false, way.normalized(), foe.center(), FighterCombat.HEAVY):
			foe.freeze(QUAKE_HOLD, way.normalized() * FighterCombat.HEAVY)
	return true


func _drop_danger() -> void:
	if _danger == null:
		return
	_danger.queue_free()
	_danger = null
	_quake_wait = data["quake"]["every"]
	_set_pace()


## Se defiende de los tajos del jugador. Devuelve true mientras está en ello.
func _defend(delta: float, to: Vector3, distance: float) -> bool:
	var swing: String = foe.model().combat().move() if foe.combat and foe.combat.is_winding() else ""
	if swing != _seen:
		_seen = swing
		if swing != "" and distance < STRIKE + 0.4 and (_cover > 0.0 or not combat.is_attacking()) and _swinging <= 0.0:
			_choose()
	if _plan != "":
		_react -= delta
		if _react <= 0.0:
			if _plan == "esquiva":
				_step_aside(to)
			else:
				_cover = wits["hold"]
				combat.guard(true)
			_plan = ""
	if _cover <= 0.0:
		return false
	_cover -= delta
	if _cover <= 0.0:
		_uncover()
		# Aprovecha para contestar.
		_rest = minf(_rest, 0.25)
	return true


## Qué hace con el tajo que ve venir. Ya cubierto, sigue cubierto.
func _choose() -> void:
	var react: Vector2 = wits["react"]
	_react = randf_range(react.x, react.y)
	var luck := randf()
	if _cover > 0.0 or luck < float(wits["block"]):
		_plan = "bloqueo"
	elif luck < float(wits["block"]) + float(wits["dodge"]):
		_plan = "esquiva"


func _step_aside(to: Vector3) -> void:
	_side = -_side
	_dodging = GameData.DEFENSE["dodge"]["safe"]
	_reel = _dodging
	# Hacia atrás y a un lado.
	combat.dodge((to.normalized().cross(Vector3.UP) * _side * 0.6 - to.normalized()).normalized())
