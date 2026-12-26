class_name Player
extends CharacterBody3D
## El personaje del jugador. Se mueve con WASD, las flechas o un mando (ver Controls), pelea (FighterCombat) y
## recibe golpes. En el agua, donde no hace pie, nada: entonces ni pelea ni salta.
##
## Modelo: HeroModel (el elegido en HeroModel.CURRENT) si está en el proyecto; si no, SpiritModel, uno provisional
## hecho con formas simples.

## Le han quitado vida, y lo han derribado.
signal hurt(amount: int)
## Ha parado un golpe justo a tiempo.
signal parried
## Ha esquivado un golpe que le habría dado.
signal avoided
signal downed
## Ha recogido un botín: sus objetos, y si no le caben.
signal looted(items: Array[String])
signal bag_full
## Ha usado ese poder.
signal spell_cast(id: String)

## Disparando con el arco o la varita coge velocidad casi al instante: ahí son los pasos y el tronco (HeroStride) los que lo suavizan.
const PICK_UP_AIMING := 60.0
## Lo que se frena un empujón (m/s²).
const PUSH_BRAKE := 28.0
## Si se pide esquivar un poco antes de poder, se hace en cuanto se puede (s).
const DODGE_EARLY := 0.25
## Y lo mismo con saltar, y con los poderes.
const JUMP_EARLY := 0.2
const SPELL_EARLY := 0.45
const DRAW_EARLY := 1.6
## Paso de luz: el trozo con el que se prueba el camino (m), y lo que tarda en poder darle un golpe (s).
const BLINK_STEP := 0.25
const BLINK_SAFE := 0.3
## Al esquivar no pierde la cara a un enemigo que esté a menos de esto (m), durante estos segundos.
const DODGE_WATCH := Vector2(5.0, 0.42)
## Lo más deprisa que se da la vuelta (radianes por segundo).
const TURN_MOST := 11.0
## Nadando: lo que tarda en coger velocidad (BodyMotion.step) y en darse la vuelta, y lo más deprisa que gira (radianes por segundo).
const SWIM_PICK_UP := 3.0
const SWIM_TURN := 5.0
const SWIM_TURN_MOST := 3.6
## Al ir a por un botín: a cuánto de su sitio (m) y de cara (radianes) ya se agacha, y los segundos que lo intenta.
const LOOT_NEAR := 0.07
const LOOT_FACING := 0.25
const LOOT_PATIENCE := 3.5
## Escala en el mundo.
const WORLD_SCALE := 1.45

## Dirección de entrada en pantalla (x derecha, y abajo), de longitud 0..1. La pone
## el mundo cada fotograma, desde el teclado o el mando.
var move_input := Vector2.ZERO
## Giro de la cámara (tercera persona) alrededor del eje Y: «arriba» en el mando es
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
var energy := 1.0
## Lo que aún para la égida (o la corteza del guerrero), de cuánto era, los segundos que le quedan y de qué poder es.
var ward := 0.0
var ward_full := 0.0
var ward_time := 0.0
var ward_id := "egida"
## Los poderes que lo mejoran un rato («boost» y «crit»), y los segundos que le quedan a cada uno.
var boons := {}
## De qué es, para cómo suena al darle (SwordSound).
var stuff := "cuerpo"
## Segundos que le quedan en el suelo, y sin curarse desde el último golpe.
var _down := 0.0
var _heal_wait := 0.0
## Velocidad a la que quiere andar. La que lleva, y los empujones, en _motion.
var _going := Vector3.ZERO
var _motion: BodyMotion
var _swimming := false
var _water: WaterFx
## Segundos que le quedan de esquivar, y hasta que pueda otra vez.
var _dodging := 0.0
var _dodge_wait := 0.0
## Lo que queda de una esquiva pedida antes de tiempo, y a quién mira mientras esquiva y cuánto le queda (s).
var _dodge_asked := 0.0
## Lo que queda de un salto pedido antes de tiempo, y a qué parte de su velocidad iba al despegar.
var _jump_asked := 0.0
var _jump_slow := 1.0
var _airborne := false
## Segundos que le faltan a cada poder para poder repetirse; y el que se ha pedido antes de tiempo, dónde y lo que le queda (s).
var _spell_wait := {}
var _spell_asked := ""
var _spell_at := Vector3.ZERO
var _spell_left := 0.0
var _ward_look: Spells.Ward
var _watched: Node3D
var _watching := 0.0
## Hacia dónde empujaba el último golpe.
var hit_way := Vector3.ZERO
## El botín al que va o que está cogiendo, si lo tiene ya en la mano, y lo que lleva intentándolo.
var _loot: LootDrop
var _loot_held := false
var _loot_time := 0.0
var _pivot: Node3D
var _hero: HeroModel
var _spirit: SpiritModel


func _ready() -> void:
	Controls.setup()
	add_to_group(FighterCombat.HEROES)
	health = max_health()
	energy = Game.max_energy()
	# Antes que el mundo, para que la cámara siga al sitio donde está en este fotograma.
	process_priority = -1
	_motion = BodyMotion.give(self, 1.0, PUSH_BRAKE)
	_motion.swims = true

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
		combat.voice.who = Game.character.appearance["cuerpo"]
		combat.spell_out.connect(_spend)
		combat.weapon_hit.connect(func(power: float):
			var back: Vector2 = Game.class_data()["energy"]["hit"]
			energy = minf(energy + lerpf(back.x, back.y, power), Game.max_energy()))
		_apply_bolt_rank()
		_hero.loot_taken.connect(_on_loot_taken)
		_hero.loot_stashed.connect(_on_loot_stashed)
		Game.bolt_rank_changed.connect(_apply_bolt_rank)
	else:
		_spirit = SpiritModel.new()
		_pivot.add_child(_spirit)
	_water = WaterFx.give(self, _hero)


func _apply_bolt_rank() -> void:
	combat.rank = Game.bolt_rank


## Se mueve en cada fotograma y no en los pasos de física (60 por segundo): en un monitor de otra frecuencia, el cuerpo se
## quedaría quieto en algunos fotogramas y se vería a tirones.
func _process(delta: float) -> void:
	if combat and combat.is_frozen():
		return
	_recover(delta)
	_dodging = maxf(_dodging - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_watching -= delta
	_mind_spells(delta)
	if _dodge_asked > 0.0:
		_dodge_asked -= delta
		if _can_dodge():
			dodge()
	if _jump_asked > 0.0:
		_jump_asked -= delta
		if _can_jump():
			jump()
	var input := Vector2.ZERO if is_stunned() else move_input
	var right := Vector3(cos(camera_yaw), 0, -sin(camera_yaw))
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var direction := right * input.x - forward * input.y
	if _loot != null:
		direction = _go_loot(delta, direction)
	# Si ataca en el aire no se frena: sigue con el impulso que llevaba.
	_going = direction * Game.player_speed() * (maxf(_jump_slow, combat_slow) if is_jumping() else combat_slow * _motion.pace())
	var pick_up := PICK_UP_AIMING if combat and combat.is_shooting() else BodyMotion.PICK_UP
	if is_swimming():
		_going = direction * Game.player_speed() * GameData.SWIM_SPEED / GameData.PLAYER_SPEED
		pick_up = SWIM_PICK_UP
	_motion.floats = not is_stunned()
	_motion.step(_going, delta, not is_stunned(), combat, pick_up)
	_mind_water()
	_water.step(_motion, delta, _is_airborne())

	if is_stunned():
		pass
	elif combat_face != null:
		var at: Vector3 = combat_face - global_position
		if Vector2(at.x, at.z).length() > 0.05:
			_turn(atan2(-at.x, -at.z), 18.0, delta)
	elif _watching > 0.0 and is_instance_valid(_watched):
		var foe := _watched.global_position - global_position
		_turn(atan2(-foe.x, -foe.z), 18.0, delta)
	elif _loot != null:
		var item := _loot_way()
		if item.length() > 0.05:
			_turn(atan2(-item.x, -item.z), 14.0, delta)
	elif direction.length() > 0.05:
		_turn(atan2(-direction.x, -direction.z), SWIM_TURN if is_swimming() else 14.0, delta)
	elif face_target != null:
		var to: Vector3 = face_target - global_position
		_turn(atan2(-to.x, -to.z), 6.0, delta)
	# El empujón del tajo no cuenta como andar, ni lo que se aparta.
	_animate(delta, (velocity.length() if _motion.drift().is_zero_approx() else _motion.walk.length()) / maxf(Game.player_speed(), 0.01))


func _turn(to: float, rate: float, delta: float) -> void:
	var left := angle_difference(_pivot.rotation.y, to)
	var most := SWIM_TURN_MOST if is_swimming() else TURN_MOST
	_pivot.rotation.y += clampf(left * (1.0 - exp(-delta * rate)), -most * delta, most * delta)


## Empujón que se va frenando (el paso de cada tajo).
func push(speed: Vector3) -> void:
	_motion.push = speed


## Se queda clavado por un golpe.
func freeze(time: float, shove := Vector3.ZERO) -> void:
	if combat:
		combat.freeze(time, shove)


## No hace pie y no está en el aire: nada.
func is_swimming() -> bool:
	return _swimming


## Se echa a nadar donde no hace pie, y se pone de pie donde sí. Al caer de un salto, cuando toca el agua.
func _mind_water() -> void:
	var now := _motion.swimming and not is_stunned() and (_swimming or not _is_airborne())
	if now and not _swimming:
		_loot = null
		_spell_asked = ""
		_dodge_asked = 0.0
		_jump_asked = 0.0
		if combat:
			combat.stash()
		_water.plunge(1.0 if _airborne else clampf(_motion.walk.length() / GameData.PLAYER_SPEED, 0.2, 0.7))
	_swimming = now
	if _hero:
		_hero.swim(_swimming, _motion.water)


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
	return not is_stunned() and not is_swimming() and not (_hero and _hero.is_picking())


func roll_damage(mult: float) -> Dictionary:
	var crit := 0.0
	for id: String in boons:
		mult *= 1.0 + float(GameData.SPELLS[id].get("boost", 0.0))
		crit += float(GameData.SPELLS[id].get("crit", 0.0))
	return Game.attack_damage(mult, crit)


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
	hit_way = way * force
	if _dodging > 0.0:
		avoided.emit()
		return false
	var part := combat.defend(way, at, force) if combat else 1.0
	if part < 1.0:
		return _hold_off(amount, part, way, at, force)
	var lost := _soak(Game.damage_taken(amount), at)
	if lost <= 0:
		# Se lo ha llevado entero la égida: ni lo mueve.
		return true
	health = maxf(health - lost, 0.0)
	_heal_wait = GameData.PLAYER_HEAL_AFTER
	CombatFx.number(get_parent(), at + Vector3(0, 0.35, 0), lost, crit, Color("ff8a80"))
	CombatFx.burst(get_parent(), at, Color("ff9d80"), 8, 2.2)
	push(Vector3(way.x, 0, way.z).normalized() * force * 1.8)
	_leave_loot()
	if _hero:
		_hero.flinch(way, force)
	hurt.emit(lost)
	if combat and health > 0.0:
		combat.voice.say("dolor")
	_faint()
	return true


## Sin vida, se cae.
func _faint() -> void:
	if health <= 0.0:
		_down = GameData.PLAYER_DOWN_TIME
		_spell_asked = ""
		_drop_ward()
		boons.clear()
		if combat:
			combat.interrupt()
			combat.voice.say("caida")
		if _hero:
			_hero.fall()
		downed.emit()


## Ha parado el golpe con la espada: le llega poco, o nada, y apenas lo mueve.
func _hold_off(amount: int, part: float, way: Vector3, at: Vector3, force: float) -> bool:
	var flat := Vector3(way.x, 0, way.z).normalized()
	push(flat * (2.2 * force if part > 0.0 else 0.8))
	_hero.flinch(way, 0.33 * force if part > 0.0 else 0.15)
	if part > 0.0:
		var lost := _soak(maxi(1, roundi(Game.damage_taken(amount) * part)), at)
		if lost <= 0:
			return true
		health = maxf(health - lost, 0.0)
		_heal_wait = GameData.PLAYER_HEAL_AFTER
		CombatFx.number(get_parent(), at + Vector3(0, 0.35, 0), lost, false, Color("c9c2d6"))
		_faint()
	else:
		parried.emit()
	return true


## Un tajo suyo ha chocado con una parada: sale rebotado.
func recoil(way: Vector3) -> void:
	combat.stagger(0.4)
	push(Vector3(way.x, 0, way.z).normalized() * 5.0)
	_hero.flinch(way, 1.8)


func _can_dodge() -> bool:
	return _hero != null and combat != null and can_fight() and not is_jumping() and not combat.is_frozen() and _dodge_wait <= 0.0 \
			and not (_hero.combat() != null and _hero.combat().cutting)


## Cómo está una habilidad de la barra (GameData.SKILLS y SPELLS): los segundos que le faltan para poder repetirse («wait») de los que tarda
## («every»), si se puede usar («usable») y si está en marcha («active»).
func skill_state(id: String) -> Dictionary:
	var arms := _hero.combat() if _hero else null
	match id:
		"ataque":
			return {"usable": arms != null and can_fight(), "active": arms != null and arms.is_busy()}
		"bloqueo":
			return {"usable": is_armed() and Game.has_move(id) and can_fight(), "active": combat != null and combat.is_guarding()}
		"esquiva":
			return {"wait": _dodge_wait, "every": GameData.DEFENSE["dodge"]["every"], "usable": can_fight() and not is_jumping(), "active": is_dodging()}
		"salto":
			return {"usable": _hero != null and can_fight(), "active": is_jumping()}
		"arma":
			return {"usable": is_armed() and Game.has_move(id) and can_fight()}
	if GameData.SPELLS.has(id):
		var spell: Dictionary = GameData.SPELLS[id]
		return {"wait": spell_wait(id), "every": spell["every"], "usable": is_armed() and can_fight() and energy >= float(spell["cost"]) and Game.knows_spell(id),
			"active": (combat != null and combat.casting() == id) or (id == ward_id and ward > 0.0) or boons.has(id)}
	return {}


# --- Poderes ------------------------------------------------------------------------

## Lleva un arma. Es siempre de su clase (Equipment.equip).
func is_armed() -> bool:
	return _hero != null and _hero.combat() != null


func spell_wait(id: String) -> float:
	return _spell_wait.get(id, 0.0)


## Por qué no puede usar ese poder ahora ("" si puede).
func spell_trouble(id: String) -> String:
	var spell: Dictionary = GameData.SPELLS[id]
	if spell["class"] != Game.hero_class:
		return "«%s» es cosa de %ss" % [spell["name"], str(GameData.CLASSES[spell["class"]]["name"]).to_lower()]
	if not Game.knows_spell(id):
		return "Aprenderás «%s» en el nivel %d" % [spell["name"], spell["level"]]
	if not is_armed():
		return "Sin arma no puedes: póntela en tu ficha (tecla C)"
	if spell_wait(id) > 0.0:
		return "«%s» aún no está listo" % spell["name"]
	if energy < float(spell["cost"]):
		return "No te queda energía para «%s»" % spell["name"]
	return ""


## Usa un poder del libro; los del suelo, en `at`. Devuelve false si no puede; si solo le falta acabar el gesto de antes, sale
## entonces.
func cast(id: String, at := Vector3.ZERO) -> bool:
	if spell_trouble(id) != "" or not can_fight():
		return false
	_spell_asked = ""
	if GameData.SPELLS[id]["move"] == "":
		match id:
			"paso": _blink(id)
			"corzo": _leap_back(id)
			_: _embolden(id)
		return true
	combat.spot = at
	_loot = null
	if combat.cast(id):
		return true
	_spell_asked = id
	_spell_at = at
	_spell_left = SPELL_EARLY if combat.is_drawn() else DRAW_EARLY
	return false


## Ha salido: cuesta energía y empieza a recargarse.
func _spend(id: String) -> void:
	var spell: Dictionary = GameData.SPELLS[id]
	energy = maxf(energy - float(spell["cost"]), 0.0)
	_spell_wait[id] = float(spell["every"])
	spell_cast.emit(id)


func _mind_spells(delta: float) -> void:
	for id: String in _spell_wait:
		_spell_wait[id] = maxf(float(_spell_wait[id]) - delta, 0.0)
	energy = Game.max_energy() if is_down() else minf(energy + float(Game.class_data()["energy"]["regen"]) * delta, Game.max_energy())
	if _spell_asked != "":
		_spell_left -= delta
		if _spell_left <= 0.0:
			_spell_asked = ""
		else:
			var left := _spell_left
			cast(_spell_asked, _spell_at)
			_spell_left = left
	if ward > 0.0:
		ward_time -= delta
		if ward_time <= 0.0:
			_drop_ward()
	for id: String in boons.keys():
		boons[id] -= delta
		if boons[id] <= 0.0:
			boons.erase(id)


## Los que hacen lo suyo sin gesto y lo mejoran un rato.
func _embolden(id: String) -> void:
	_spend(id)
	Spells.launch(id, combat, center())


## Le pone un poder de los que lo mejoran: pega más fuerte o acierta más críticos (roll_damage) mientras dure.
func hearten(id: String) -> void:
	boons[id] = float(GameData.SPELLS[id]["time"])
	Spells.aura(self, id)


## Se aparta unos metros de un salto, de espaldas a lo que apunta (o hacia donde va), sin que le den, y deja lo suyo donde estaba.
func _leap_back(id: String) -> void:
	var spell: Dictionary = GameData.SPELLS[id]
	var way := _going.normalized()
	if way == Vector3.ZERO:
		way = Vector3(sin(_pivot.rotation.y), 0, cos(_pivot.rotation.y))
	_loot = null
	_spend(id)
	combat.spot = global_position
	Spells.launch(id, combat, center())
	combat.interrupt()
	_watched = combat.nearest_foe(DODGE_WATCH.x * 2.0)
	_watching = DODGE_WATCH.y
	_hero.play_jump()
	push(way * sqrt(2.0 * PUSH_BRAKE * float(spell["leap"])))
	_dodging = maxf(_dodging, GameData.DEFENSE["dodge"]["safe"] * 1.5)


## Se lanza hacia `way` esos metros. Mientras tanto no le dan.
func charge(way: Vector3, far: float) -> void:
	var speed := sqrt(2.0 * PUSH_BRAKE * far)
	push(way * speed)
	_dodging = maxf(_dodging, speed / PUSH_BRAKE)


## Desaparece y sale unos metros más allá, hacia donde anda o hacia donde mira. No atraviesa lo que no se puede andar, pero sí a los
## enemigos.
func _blink(id: String) -> void:
	var spell: Dictionary = GameData.SPELLS[id]
	var way := _going.normalized()
	if way == Vector3.ZERO:
		way = -Vector3(sin(_pivot.rotation.y), 0, cos(_pivot.rotation.y))
	var from := global_position
	BodyMotion.set_solid(self, false)
	for i in roundi(float(spell["range"]) / BLINK_STEP):
		var before := position
		move_and_collide(way * BLINK_STEP)
		position = Terrain.walk(before, position, true)
	BodyMotion.set_solid(self, true)
	_loot = null
	_dodging = maxf(_dodging, BLINK_SAFE)
	_spend(id)
	Spells.blink(combat, from, global_position)


## Recupera vida con un poder.
func mend(amount: int) -> void:
	if is_down() or health >= max_health():
		return
	health = minf(health + amount, max_health())
	CombatFx.number(get_parent(), center() + Vector3(0, 0.7, 0), amount, false, Spells.LEAF)


## Le pone la égida, o lo que le proteja de ese poder.
func shield(amount: float, seconds: float, id := "egida") -> void:
	ward_id = id
	ward = amount
	ward_full = amount
	ward_time = seconds
	if _ward_look == null:
		_ward_look = Spells.Ward.new()
		add_child(_ward_look)
	_ward_look.raise(ward_color())


func ward_color() -> Color:
	return GameData.SPELLS[ward_id]["color"]


## Lo que pasa de un golpe después de la égida.
func _soak(lost: int, at: Vector3) -> int:
	if ward <= 0.0:
		return lost
	var held := mini(lost, ceili(ward))
	ward -= held
	CombatFx.number(get_parent(), at + Vector3(0, 0.35, 0), held, false, ward_color())
	_ward_look.ripple(at)
	if ward <= 0.0:
		_drop_ward()
		Spells.shatter(combat, ward_id)
	return lost - held


func _drop_ward() -> void:
	ward = 0.0
	if _ward_look:
		_ward_look.lower()


## Paso rápido hacia donde anda (o hacia atrás si está quieto): mientras dura no le dan. Devuelve false si no puede; si le
## falta muy poco para poder, lo hace entonces.
func dodge() -> bool:
	var data: Dictionary = GameData.DEFENSE["dodge"]
	if not _can_dodge():
		_dodge_asked = DODGE_EARLY
		return false
	_dodge_asked = 0.0
	var way := _going.normalized()
	if way == Vector3.ZERO:
		way = Vector3(sin(_pivot.rotation.y), 0, cos(_pivot.rotation.y))
	_dodging = data["safe"]
	_dodge_wait = data["every"]
	_watched = combat.nearest_foe(DODGE_WATCH.x)
	_watching = DODGE_WATCH.y
	_loot = null
	combat.dodge(way, _motion.walk.length() > HeroDodge.RUNNING)
	return true


func is_dodging() -> bool:
	return _dodging > 0.0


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


# --- Botín -------------------------------------------------------------------------

## Va a por ese botín y lo recoge: guarda el arma, se pone a su distancia, se agacha y se lo guarda. Echar a andar antes
## de agacharse lo deja. Devuelve false si no puede.
func collect(drop: LootDrop) -> bool:
	if _loot != null or drop == null or not drop.is_ready() or is_stunned() or is_swimming():
		return false
	if Game.equipment.items.size() + drop.items.size() > Equipment.MAX_ITEMS:
		bag_full.emit()
		return false
	_loot = drop
	_loot_held = false
	_loot_time = 0.0
	return true


func is_collecting() -> bool:
	return _loot != null


## Lo que mira mientras lo recoge.
func loot_point() -> Vector3:
	return _loot.neck()


func _loot_way() -> Vector3:
	var to := _loot.global_position - global_position
	return Vector3(to.x, 0, to.z) if not _loot_held else Vector3.ZERO


## Hacia dónde anda mientras va a por el botín. `wish` es lo que pide el jugador.
func _go_loot(delta: float, wish: Vector3) -> Vector3:
	if not is_instance_valid(_loot) or _loot.is_queued_for_deletion():
		_loot = null
		return wish
	if _hero and _hero.is_picking():
		if wish.length() > 0.1:
			_hero.hurry_pick_up()
		return Vector3.ZERO if _hero.is_planted() else wish
	if _loot_held:
		# Se ha cortado con el botín ya en la mano.
		_on_loot_stashed()
		return wish
	_loot_time += delta
	if wish.length() > 0.3 or _loot_time > LOOT_PATIENCE or is_stunned():
		_loot = null
		return wish
	if is_jumping() or (combat and combat.is_attacking()):
		return Vector3.ZERO
	var armed := combat != null and combat.is_drawn() and _hero.combat().kind != "varita"
	if armed:
		combat.toggle()
	var to := _loot_way()
	var off := to.length() - (_hero.pickup_distance() if _hero else 0.5)
	if absf(off) > LOOT_NEAR:
		return to.normalized() * clampf(off * 3.0, -0.35, 1.0) if to.length() > 0.02 else Vector3(sin(_pivot.rotation.y), 0, cos(_pivot.rotation.y)) * 0.35
	var facing := absf(angle_difference(_pivot.rotation.y, atan2(-to.x, -to.z)))
	if facing > LOOT_FACING or armed or _motion.walk.length() > 0.6:
		return Vector3.ZERO
	if _hero == null or not _hero.pick_up(_loot.neck()):
		# Este modelo no sabe agacharse: se lo lleva sin más.
		_on_loot_taken()
		model().play_pickup()
		_on_loot_stashed()
	return Vector3.ZERO


func _on_loot_taken() -> void:
	if not is_instance_valid(_loot):
		return
	_loot_held = true
	var hand := _hero.pickup_hand() if _hero else null
	if hand:
		_loot.hold(hand)
	for id in _loot.items:
		Game.add_gear(id, _loot.level)
	Game.save_game()
	looted.emit(_loot.items)


func _on_loot_stashed() -> void:
	if is_instance_valid(_loot):
		_loot.stash()
	_loot = null


## Un golpe lo corta: lo que ya tiene en la mano es suyo; lo que no, se queda en el suelo.
func _leave_loot() -> void:
	if _loot == null:
		return
	if _hero:
		_hero.cancel_pick_up()
	if _loot_held:
		_on_loot_stashed()
	_loot = null


# --- Reacciones (las llama el mundo) --------------------------------------------

## Ni en el aire, ni esquivando, ni con la hoja a medio tajo.
func _can_jump() -> bool:
	return _hero != null and can_fight() and not is_jumping() and _dodging <= 0.0 \
			and not (combat != null and (combat.is_frozen() or (_hero.combat() != null and _hero.combat().cutting)))


## Salta (Espacio o botón A), también en guardia o atacando. Devuelve false si no puede; si le falta muy poco para poder, lo
## hace entonces.
func jump() -> bool:
	if not _can_jump():
		_jump_asked = JUMP_EARLY
		return false
	_jump_asked = 0.0
	_jump_slow = combat_slow
	_loot = null
	return _hero.play_jump()


func _is_airborne() -> bool:
	return _hero != null and _hero.body_lift() > 0.01


func is_jumping() -> bool:
	return _hero != null and _hero.is_jumping()


## Mira a un punto del mundo (null: a nada en concreto).
func look_at_point(point: Variant) -> void:
	if _hero:
		_hero.look_at_point(point)


## Pone el aspecto del personaje (el de la creación, o el que se cambie en el Espejo).
func _apply_appearance() -> void:
	_hero.apply_profile(Game.character)
	if combat:
		combat.voice.who = Game.character.appearance["cuerpo"]


## Le pone encima lo que lleva equipado.
func _apply_gear() -> void:
	var models := {}
	var looks := {}
	for slot: String in GameData.GEAR_SLOTS:
		models[slot] = Game.equipment.equipped_def(slot).get("model", "")
		looks[slot] = Game.equipment.id_of(Game.equipment.equipped_uid(slot))
	_hero.wear_gear(models, looks)


## Centro de la cara en el mundo (para que la cámara del Espejo la encuadre).
func face_position() -> Vector3:
	return _hero.face_center() if _hero else global_position + Vector3(0, 1.2, 0)


## Modelo en uso: HeroModel o SpiritModel.
func model() -> Node3D:
	return _hero if _hero else _spirit


func _animate(delta: float, speed01: float) -> void:
	if _hero:
		_land()
		# Las piernas pisan contando con la velocidad que va a llevar.
		_hero.travel = _going + _motion.drift()
		_hero.animate(delta, speed01)
	else:
		_spirit.animate(delta, speed01)


## Al caer de un salto levanta algo de polvo.
func _land() -> void:
	var up := _is_airborne()
	if _airborne and not up and _motion.deep > WaterFx.SHALLOW:
		if not is_swimming():
			_water.plunge(0.4)
	elif _airborne and not up:
		CombatFx.burst(get_parent(), global_position + Vector3(0, 0.06, 0), Color("a08a68"), 8, 1.4)
	_airborne = up
