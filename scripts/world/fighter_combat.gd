class_name FighterCombat
extends Node
## Cómo pelea alguien con el cuerpo del protagonista: qué pasa al pulsar, mantener y soltar el ataque según el arma.
## Lo usan el jugador (Player) y el rival (Rival). Las animaciones son de HeroCombat; aquí se decide cuál toca, a
## quién da y cuánto quita (GameData.ATTACKS y roll_damage del que pelea).
## - Espada: tres tajos encadenados. Quitan vida cuando la hoja toca.
## - Arco: se tensa al mantener y dispara al soltar; cuanto más tensado, más fuerte.
## - Varita: un toque lanza un rayo (MagicBolt), con un gesto distinto cada vez (WandMoves.SPELLS); manteniendo se carga, y
##   el rayo sale más fuerte; del todo, cambia de tono y estalla.
## - Poderes de su clase (cast), con el arma de esa clase: aquí está el gesto y cuándo sale; lo que hace cada uno, en Spells.launch.

## Ha dado a algo: cuánto y si ha sido crítico.
signal landed(amount: int, crit: bool)
## Un rayo de los grandes ha caído: cuánto tiembla la vista.
signal thunder(force: float)
## Ha dado un golpe que empuja hacia `way` con esa fuerza: hacia dónde da el tirón la vista.
signal struck(way: Vector3, force: float)
## Pide un aviso en pantalla.
signal notice(text: String)
## Ha salido ese poder (GameData.SPELLS), y un golpe normal del arma ha dado a alguien, así de fuerte (0 a 1): uno por tajo o disparo.
signal spell_out(id: String)
signal weapon_hit(power: float)

## Grupos de a quién se ataca: contra los que lucha el jugador, y el jugador.
const FOES := &"blancos"
const HEROES := &"jugador"
## Eje del cuerpo de cualquiera de ellos (m) y su radio, para saber qué le da.
const BODY_FROM := Vector3(0, 0.35, 0)
const BODY_TO := Vector3(0, 1.75, 0)
const RADIUS := 0.32

const SWINGS := ["tajo1", "tajo2", "tajo3"]
## Segundos sin atacar para guardar el arma, y para volver al primer tajo.
const STOW_AFTER := 7.0
## Lo que tiene delante el pie con el que descarga el tajo fuerte (m).
const STOMP := 0.75
const COMBO_TIME := 0.9
## Hoja de la espada (m desde la empuñadura) y punta de la varita.
const BLADE := Vector2(0.18, 1.10)
const WAND_TIP := 0.34
## Poderes con el arco: hasta dónde se tensa para que salgan (0 a 1), y lo que adelanta tensarlo con prisa.
const POWER_PULL := 0.85
## Torbellino: vueltas por segundo, y a qué parte de su velocidad anda mientras.
const SPIN_RATE := 2.3
const SPIN_SLOW := 0.8
## Varita: hasta cuándo cuenta como un toque (s), cuánto se prepara como poco y la estela de la punta.
const TAP := 0.30
const TAP_LEAST := 0.08
const WAND_TRAIL := Vector2(0.12, 0.24)
## Espada: hasta dónde busca a quién pegar, y a qué distancia quiere quedar.
const MELEE_RANGE := 3.6
const MELEE_GAP := 1.45
## Al pegar no se le echa encima: por cada metro que falta hasta MELEE_GAP, lo deprisa que puede acercarse (m/s), y si ya
## está más cerca, lo deprisa que recupera el sitio, como mucho a KEEP_BACK. Y la rapidez con la que lo corrige.
const KEEP_OFF := 9.0
const KEEP_BACK := 2.6
const KEEP_RATE := 24.0
## Al dar, los dos se quedan clavados un instante («bite» del tajo): lo que lo alarga un crítico, lo que dura (s) el golpe que
## derriba y una parada, y la parte que queda si lo bloquean. Un disparo solo clava al que lo recibe (s, de flojo a fuerte).
const CRIT_HOLD := 1.4
const LAST_HOLD := 0.16
const PARRY_HOLD := 0.13
const BLOCK_HOLD := 0.7
const SHOT_HOLD := Vector2(0.03, 0.08)
## Mientras, al que lo recibe lo sacude: lo que se mueve (m) por la fuerza, como mucho, y las veces por segundo.
const SHIVER := Vector2(0.018, 0.05)
const SHIVER_RATE := 26.0
## El golpeado empieza a ceder antes de quedarse clavado (s): así se le ve encajándolo, y no la pose de antes.
const GIVE := 0.034
## Al esquivar, lo que tarda en poder atacar (s): lo que se pulse antes sale entonces.
const DODGE_POISE := 0.22
## Lo que siguen los pasos de guardia después de que ya le puedan dar (s): quieto, y si va corriendo, que entonces vuelve antes
## a la carrera.
const DODGE_REEL := Vector2(0.1, -0.06)
## Desde qué fuerza un golpe es de los que hacen tambalearse.
const HEAVY := 1.5

## Quién pelea: Player o Rival. Tienen can_fight, roll_damage, push, combat_face y combat_slow.
var body: CharacterBody3D
## Grupo al que ataca.
var foes := FOES
## A dónde apunta (lo pone el mundo mientras se ataca).
var aim := Vector3.ZERO
## Dónde caen los poderes que se ponen en el suelo.
var spot := Vector3.ZERO
## Lo que le frena el frío al moverse y atacar (1 = nada).
var drag := 1.0

var _hero: HeroModel
var _held := false
var _wanted := false
var _next := 0
var _since := 0.0
var _swing := {}
var _struck: Array[Node3D] = []
## El golpe de ahora ya ha dado a alguien (weapon_hit).
var _scored := false
## Lo que se corrige la velocidad del cuerpo para no pegarse al que ataca (m/s).
var _keep := Vector3.ZERO
## El tajo de ahora ya ha silbado.
var _heard := false
## Ya ha crujido el arco al tensarlo.
var _creaked := false
## Y ha levantado el polvo del pisotón (el fuerte).
var _stomped := true
## Mantiene pulsado bloquear; cómo ha parado el último golpe que ha recibido («», «bloqueo» o «parada»); y segundos desde que
## empezó a bloquear por última vez.
var _guarding := false
## Acaba de pulsarlo: corta el tajo que aún se está cargando. Si ataca con el bloqueo ya puesto, el tajo sale y luego vuelve.
var _cut_in := false
var stopped := ""
var _since_guard := 9.0
## Este bloqueo ha llegado a tiempo de ser una parada (no vale machacar el botón).
var _fresh_guard := false
## A qué ritmo prepara cada golpe y se mueve (1 = el del jugador), y lo que multiplica la fuerza de sus tajos.
var windup := 1.0
var tempo := 1.0
var might := 1.0
## Sabe parar un golpe del todo si bloquea justo a tiempo.
var can_parry := true
## Guarda el arma cuando lleva un rato sin pelear.
var stows := true
## Rango del rayo (GameData.BOLT_RANKS), desde 1. Lo pone quien pelea.
var rank := 1
var _power := 0.0
var _trail: CombatFx.Trail
## Lo que falta por dibujar de la estela este fotograma: [segundos, si la deja, base y punta en el arma].
var _streak := []
## Cargando la varita: destello, luz y descargas alrededor del cristal.
var _glow: Node3D
var _arcs: MagicBolt.Strips
var _loaded := false
var _hum: MagicSound.Hum
var _linked: HeroCombat
## El poder que está lanzando ("" = ninguno), y si ya ha salido y solo queda acabar el gesto.
var _spell := ""
var _spell_gone := false
## Segundos que le quedan girando sobre sí mismo, y lo que lleva girado (radianes).
var _spinning := 0.0
var _spun := 0.0
## Segundos que le quedan clavado por un golpe, los que eran y hacia dónde lo sacude (m).
var _frozen := 0.0
var _frozen_for := 0.0
var _shiver := Vector3.ZERO
## Lo que falta para que se quede clavado.
var _giving := 0.0
## Segundos hasta que puede atacar tras esquivar.
var _poise := 0.0
## La voz y las pisadas de quien pelea.
var voice := Voice.new()
var steps := Footsteps.new()


func setup(fighter: CharacterBody3D, hero: HeroModel, against := FOES) -> void:
	body = fighter
	foes = against
	_hero = hero
	_trail = CombatFx.Trail.new()
	add_child(_trail)
	_glow = Node3D.new()
	_glow.top_level = true
	_glow.add_child(MagicBolt.star_node())
	var light := OmniLight3D.new()
	light.omni_range = 3.0
	_glow.add_child(light)
	_arcs = MagicBolt.Strips.new()
	_glow.add_child(_arcs)
	_glow.visible = false
	add_child(_glow)
	_hum = MagicSound.Hum.new()
	add_child(_hum)
	body.add_child(voice)
	add_child(steps)
	steps.setup(body, hero)


func _combat() -> HeroCombat:
	var c := _hero.combat() if _hero else null
	if c != null and c != _linked:
		# Al cambiar de cuerpo hay otro esqueleto.
		_linked = c
		c.fired.connect(_on_fired)
		c.grabbed.connect(_on_grabbed)
		c.get_skeleton().skeleton_updated.connect(_draw_streak)
	if c != null:
		c.windup = windup * drag
		c.tempo = tempo * drag
	return c


## Lo cerca que pasa el segmento a-b del cuerpo de `who`: [punto del cuerpo, distancia, punto del segmento].
static func body_nearest(who: Node3D, a: Vector3, b: Vector3, size := 1.0) -> Array:
	var points := Geometry3D.get_closest_points_between_segments(a, b, who.global_transform * (BODY_FROM * size), who.global_transform * (BODY_TO * size))
	return [points[1], points[0].distance_to(points[1]), points[0]]


## Se queda clavado esos segundos, él y todo lo que lleva encima. Si es el golpeado, `shove` es lo que lo empuja, y tiembla.
func freeze(time: float, shove := Vector3.ZERO) -> void:
	# Si ya estaba clavado, no vuelve a ceder.
	var give := GIVE if shove != Vector3.ZERO and _frozen <= 0.0 else 0.0
	time += give
	if time <= _frozen or _hero == null:
		return
	_giving = give
	_frozen = time
	_frozen_for = time
	_shiver = _flat(shove) * minf(shove.length() * SHIVER.x, SHIVER.y)
	if _giving <= 0.0:
		_hero.process_mode = Node.PROCESS_MODE_DISABLED


func is_frozen() -> bool:
	return _frozen > 0.0 and _giving <= 0.0


## Devuelve true mientras siga clavado.
func _hold_still(delta: float) -> bool:
	if _frozen <= 0.0:
		return false
	_frozen -= delta
	if _giving > 0.0:
		_giving -= delta
		if _giving > 0.0 or _frozen <= 0.0:
			return false
		_hero.process_mode = Node.PROCESS_MODE_DISABLED
	if _frozen > 0.0:
		var left := _frozen / _frozen_for
		_hero.global_position = _hero.get_parent_node_3d().global_position + _shiver * left * cos((_frozen_for - _frozen) * TAU * SHIVER_RATE)
		return true
	_hero.position = Vector3.ZERO
	_hero.process_mode = Node.PROCESS_MODE_INHERIT
	return false


func is_attacking() -> bool:
	var c := _combat()
	return c != null and c.is_busy()


## Atacando con el arco o la varita.
func is_shooting() -> bool:
	var c := _combat()
	return c != null and c.kind != "espada" and c.is_busy()


func is_drawn() -> bool:
	var c := _combat()
	return c != null and c.drawn


## Pulsa atacar.
func press() -> void:
	var c := _combat()
	if c == null:
		notice.emit("No llevas ningún arma: póntela en tu ficha (tecla C) para atacar")
		return
	if not body.can_fight():
		return
	_held = true
	_wanted = true
	_since = 0.0


func release() -> void:
	_held = false


## Empieza a bloquear con la espada, o deja de hacerlo.
func guard(on: bool) -> void:
	var c := _combat()
	if on and (c == null or c.kind != "espada"):
		notice.emit("Solo se puede bloquear con la espada")
		return
	_guarding = on
	_cut_in = on
	if on:
		_held = false
		_wanted = false


func is_guarding() -> bool:
	var c := _combat()
	return c != null and c.move() == "bloqueo"


## Le llega un golpe que empuja hacia `way` con fuerza `force`: la parte del daño que pasa (1 si no lo para).
func defend(way: Vector3, at: Vector3, force := 1.0) -> float:
	stopped = ""
	if not is_guarding() or not body.can_fight():
		return 1.0
	var c := _combat()
	var data: Dictionary = GameData.DEFENSE
	if _flat(c.get_skeleton().global_basis.z).dot(-_flat(way)) < float(data["block"]["front"]):
		return 1.0
	stopped = "parada" if can_parry and _fresh_guard and c.time() < float(data["parry"]["time"]) else "bloqueo"
	var blade := _hero.weapon_node().global_transform * Vector3(0, 0.6, 0)
	var spot := at.lerp(blade, 0.7)
	SwordSound.clash(body.get_parent(), spot, stopped == "parada")
	CombatFx.burst(body.get_parent(), spot, Color("fff2c4"), 26 if stopped == "parada" else 14, 4.2, 2.5, 0.022)
	return 0.0 if stopped == "parada" else float(data["block"]["heavy" if force >= HEAVY else "pass"])


## Paso rápido hacia `way`, para apartarse. Enseguida puede contestar, con el tajo que sale de ese lado.
## `running`: al acabar sigue corriendo.
func dodge(way: Vector3, running := false) -> void:
	var data: Dictionary = GameData.DEFENSE["dodge"]
	stagger(float(data["safe"]) + (DODGE_REEL.y if running else DODGE_REEL.x))
	body.push(way * float(data["speed"]))
	_hero.dodge(way, float(data["speed"]), body.PUSH_BRAKE)
	_poise = DODGE_POISE
	_since = 0.0
	_next = 1 if way.dot(_hero.global_basis.x) > 0.3 else 0
	SwordSound.dodge(body.get_parent(), body.center())
	CombatFx.burst(body.get_parent(), body.global_position + Vector3(0, 0.08, 0), Color("a08a68"), 10, 1.6)


## Tira un tajo que todavía no ha cortado: aún se está a tiempo de defenderse.
func is_winding() -> bool:
	var c := _combat()
	return c != null and c.move() in SWINGS and c.time() < float(c._data(c.move())["cut"][0])


## Lo tensado que tiene el arco (0 a 1).
func pull() -> float:
	var c := _combat()
	return c.pull if c != null and c.move() == "tensar" else 0.0


## Avisa de que va a atacar: la hoja destella; con el arco, la punta de la flecha.
func warn() -> void:
	var weapon := _hero.weapon_node()
	if weapon == null:
		return
	CombatFx.glint(weapon, Vector3(-0.06, HeroCombat.REST, 0) if weapon is Bow else Vector3(0, BLADE.y * 0.85, 0))
	SwordSound.warn(body.get_parent(), weapon.global_position)


## Usa un poder: empieza el gesto, y sale a la mitad. Devuelve false si ahora no puede, o si no lleva el arma de la clase que lo tiene.
func cast(id: String) -> bool:
	var c := _combat()
	if c == null or c.kind != GameData.CLASSES[GameData.SPELLS[id]["class"]]["weapon"] or not body.can_fight():
		return false
	if not c.drawn:
		# Primero la saca; quien lo pide lo vuelve a intentar.
		if not c.is_busy():
			c.grab("sacar")
		return false
	# Con el arco a medio tensar, la flecha que sale ya es la del poder.
	var drawing := c.move() == "tensar" and _spell == ""
	if _poise > 0.0 or not (c.can_chain() or c.move() == "cargar" or drawing):
		return false
	_held = false
	_wanted = false
	_since = 0.0
	_power = 0.0
	_spell = id
	_spell_gone = false
	if not drawing:
		_creaked = false
		c.play(GameData.SPELLS[id]["move"])
	return true


## Da vueltas sobre sí mismo esos segundos, con la espada extendida.
func spin(seconds: float) -> void:
	_spinning = seconds


func is_spinning() -> bool:
	return _spinning > 0.0


## Las vueltas, y al acabar se queda como estaba, por donde menos falte.
func _turn_around(c: HeroCombat, delta: float) -> void:
	if _spinning > 0.0:
		_spinning -= delta
		_spun = wrapf(_spun + delta * TAU * SPIN_RATE, -PI, PI)
		if _spinning <= 0.0 and c != null and c.move() == "girar":
			c.play("guardia")
	elif _spun != 0.0:
		_spun = move_toward(_spun, 0.0, delta * TAU * SPIN_RATE)
	else:
		return
	_hero.rotation.y = _spun


## El poder que está preparando ("" = ninguno).
func casting() -> String:
	return "" if _spell_gone else _spell


## Un golpe le corta el ataque (o se cae): baja los brazos sin guardar el arma.
func interrupt() -> void:
	_spell = ""
	_spinning = 0.0
	_held = false
	_wanted = false
	_next = 0
	var c := _combat()
	if c != null:
		c.let_go()


## Lo deja todo y se cuelga el arma a la espalda, sin poder negarse (al echarse a nadar). La varita se queda en la mano.
func stash() -> void:
	interrupt()
	_guarding = false
	var c := _combat()
	if c != null and c.drawn and c.kind != "varita":
		c.grab("guardar")


## Guarda el arma, o la saca.
func toggle() -> void:
	var c := _combat()
	if c == null or c.is_busy() or c.kind == "varita" or not body.can_fight():
		return
	_since = 0.0
	_wanted = false
	c.grab("guardar" if c.drawn else "sacar")


## Deja de atacar y guarda el arma (al abrir una pantalla).
func stop() -> void:
	_guarding = false
	_held = false
	_wanted = false
	var c := _combat()
	if c == null:
		return
	if c.move() == "tensar" or c.move() == "cargar":
		c.reset()
	elif c.move() == "duelo":
		c.let_go()
	if c.drawn and stows and c.kind != "varita" and not c.is_busy():
		c.grab("guardar")


func _process(delta: float) -> void:
	if _hold_still(delta):
		return
	_poise -= delta
	var c := _combat()
	_turn_around(c, delta)
	if c == null:
		_calm()
		_trail.step(delta, false, Vector3.ZERO, Vector3.ZERO)
		return
	_since += delta
	_since_guard += delta
	if not body.can_fight():
		_calm()
		_trail.step(delta, false, Vector3.ZERO, Vector3.ZERO)
		body.combat_face = null
		body.combat_slow = 1.0
		return
	# Con el botón mantenido, la espada sigue encadenando tajos.
	var wants := (_wanted or (_held and c.kind == "espada")) and _poise <= 0.0
	if wants and not c.drawn and not c.is_busy():
		c.grab("sacar")
	elif wants and c.drawn and c.can_chain():
		_begin(c)
	elif _guarding and not c.drawn and not c.is_busy() and c.kind == "espada":
		c.grab("sacar")
	elif _guarding and c.kind == "espada" and c.drawn and c.move() != "bloqueo" and c.reeling <= 0.0 and _can_guard(c):
		_fresh_guard = _since_guard > float(GameData.DEFENSE["parry"]["again"])
		_since_guard = 0.0
		_cut_in = false
		c.play("bloqueo")
	elif c.move() == "bloqueo" and not _guarding:
		c.play("guardia")
	elif c.move() in SWINGS and c.can_chain() and body is Player and (body as Player).move_input.length() > 0.1:
		# Ya ha golpeado y quiere andar: no hace falta acabar de recogerse.
		c.play("guardia")
	if c.kind == "arco" and c.move() == "tensar":
		_power = c.pull
		if not _creaked and c.pull > 0.02:
			_creaked = true
			BowSound.draw(body.get_parent(), _hero.weapon_node().global_position)
		if not _held and c.pull >= (float(GameData.ATTACKS["arco"]["min_pull"]) if _spell == "" else POWER_PULL):
			c.play("soltar")
	elif c.kind == "varita" and c.move() == "cargar":
		var full: float = GameData.ATTACKS["varita"]["charge"]
		_power = clampf((c.time() - 0.2) / full, 0.0, 1.0)
		if not _held and c.time() >= TAP:
			c.play("lanzar")
			_next = 0
		elif not _held and c.time() >= TAP_LEAST:
			c.play(WandMoves.SPELLS[_next % WandMoves.SPELLS.size()])
			_next = (_next + 1) % WandMoves.SPELLS.size()
	if c.is_busy() or is_guarding():
		_since = 0.0
	elif c.drawn and stows and c.kind != "varita" and _since > STOW_AFTER and not _hero.is_jumping():
		c.grab("guardar")
	if _since > COMBO_TIME:
		_next = 0
	if _spell != "" and not c.is_busy():
		_spell = ""
	_steer(c)
	_blade(c, delta)
	_charge_glow(c)


## Se puede poner a bloquear: en guardia, acabado un tajo o si aún no ha empezado a cortar.
func _can_guard(c: HeroCombat) -> bool:
	return not c.is_busy() or c.can_chain() or (_cut_in and c.move() in SWINGS and c.time() < float(c._data(c.move())["cut"][0]) - 0.04)


## Golpe de arriba abajo cargado más o menos durante `seconds` (el del jefe contra el suelo). Devuelve false si ahora no puede.
func slam(seconds: float) -> bool:
	var c := _combat()
	if c == null or not c.drawn or c.kind != "espada" or c.is_busy() or not body.can_fight():
		return false
	_held = false
	windup = float(c._data("tajo3")["cut"][0]) / seconds
	c.windup = windup
	_begin(c, 2)
	return true


## Segundos que le faltan al tajo para empezar a cortar (0 si ya corta; INF si no está dando ninguno).
func time_to_cut() -> float:
	var c := _combat()
	if c == null or not c.move() in SWINGS:
		return INF
	return maxf(float(c._data(c.move())["cut"][0]) - c.time(), 0.0) / (windup * drag)


## `swing`: qué tajo; -1, el que toca.
func _begin(c: HeroCombat, swing := -1) -> void:
	_wanted = false
	_cut_in = false
	_spell = ""
	_spinning = 0.0
	_scored = false
	match c.kind:
		"espada":
			# Corriendo lleva la espada sobre el hombro derecho, que es donde se carga el primero.
			_next = swing if swing >= 0 else 0 if c.is_running() else _next % SWINGS.size()
			c.play(SWINGS[_next])
			_swing = GameData.ATTACKS["espada"]["swings"][_next].duplicate()
			_swing["way"] = c.sword["ways"][_next]
			_next = (_next + 1) % SWINGS.size()
			_struck.clear()
			_heard = false
			_lunge()
		"arco":
			_creaked = false
			c.play("tensar")
		"varita":
			_power = 0.0
			c.play("cargar")


## Un paso hacia el blanco si queda algo lejos.
func _lunge() -> void:
	var target := _near()
	if target == null:
		return
	var gap := _flat_length(target.global_position - body.global_position) - MELEE_GAP
	if gap > 0.05:
		body.push(_flat(target.global_position - body.global_position) * minf(gap * 6.0, 9.0))


## Lo que hay que sumar a la velocidad del cuerpo mientras pega con la espada: frena al llegar a distancia de tajo y da un
## paso atrás si se ha metido encima. La piden Player y Rival en cada fotograma.
func keep_off(speed: Vector3, delta: float) -> Vector3:
	var c := _combat()
	var want := Vector3.ZERO
	var target := _near() if c != null and c.kind == "espada" and c.move() in SWINGS else null
	if target != null:
		var to := target.global_position - body.global_position
		var most := maxf((_flat_length(to) - MELEE_GAP) * KEEP_OFF, -KEEP_BACK)
		want = _flat(to) * minf(most - speed.dot(_flat(to)), 0.0)
	_keep = _keep.lerp(want, 1.0 - exp(-delta * KEEP_RATE))
	if want == Vector3.ZERO and _keep.length() < 0.02:
		_keep = Vector3.ZERO
	return _keep


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized()


static func _flat_length(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Un golpe fuerte le corta lo que hace y lo echa atrás: vuelve a la guardia dando pasos durante ese tiempo (s).
func stagger(time: float) -> void:
	interrupt()
	var c := _combat()
	if c != null and c.kind == "espada" and c.drawn:
		c.play("guardia")
		c.reeling = time


## A quién se pega con la espada: el más cercano, si no queda detrás de donde se apunta.
func _near() -> Node3D:
	return nearest_foe(MELEE_RANGE, true)


## El enemigo en pie más cercano, a menos de `reach` (m). `ahead`: no cuenta el que queda detrás de donde se apunta.
func nearest_foe(reach: float, ahead := false) -> Node3D:
	var best: Node3D = null
	var best_distance := reach
	for target: Node3D in get_tree().get_nodes_in_group(foes):
		var to := target.global_position - body.global_position
		var distance := _flat_length(to)
		if target.is_down() or distance >= best_distance:
			continue
		if ahead and _flat(to).dot(_flat(aim - body.global_position)) < -0.2 and distance > 1.8:
			continue
		best = target
		best_distance = distance
	return best


## Gira al jugador hacia lo que ataca y lo frena mientras lo hace.
func _steer(c: HeroCombat) -> void:
	if not c.is_busy() or not c.drawn:
		body.combat_face = null
		body.combat_slow = 1.0
		return
	var to := aim
	if c.kind == "espada" and not (_spell != "" and GameData.SPELLS[_spell]["how"] == "mira"):
		var target := _near()
		if target:
			to = target.global_position
	elif _spell != "" and GameData.SPELLS[_spell]["how"] == "suelo":
		# Con el arco se dispara hacia arriba, para que caiga.
		to = spot + Vector3(0, 1.2 if c.kind != "arco" else 1.2 + _flat_length(spot - body.global_position) * 0.6 + 2.0, 0)
	# Guardando el arma no ataca a nadie: sigue mirando hacia donde iba.
	body.combat_face = null if c.is_stowing() else to
	body.combat_slow = GameData.DEFENSE["block"]["slow"] if c.move() == "bloqueo" else SPIN_SLOW if is_spinning() else GameData.ATTACKS[c.kind]["slow"]
	var from := body.global_position + Vector3(0, 1.75, 0)
	c.aim_pitch = clampf(atan2(to.y - from.y, maxf(_flat_length(to - from), 0.5)), -0.7, 0.8)


# --- Espada -------------------------------------------------------------------------

func _blade(c: HeroCombat, delta: float) -> void:
	var weapon := _hero.weapon_node()
	var wand := c.kind == "varita"
	_trail.life = WAND_TRAIL.y if wand else CombatFx.Trail.LIFE
	_trail.tint = Color(_magic(), 0.85) if wand or _spell != "" else Color(0.85, 0.93, 1.0, 0.42)
	if wand and weapon != null and weapon.is_inside_tree():
		_streak = [delta, c.is_casting(), Vector3(0, WAND_TIP - WAND_TRAIL.x, 0), Vector3(0, WAND_TIP, 0)]
		return
	if c.kind != "espada" or weapon == null or not weapon.is_inside_tree():
		_trail.step(delta, false, Vector3.ZERO, Vector3.ZERO)
		return
	var place := weapon.global_transform
	var base := place * Vector3(0, BLADE.x, 0)
	var tip := place * Vector3(0, BLADE.y, 0)
	_streak = [delta, c.cutting or is_spinning(), Vector3(0, BLADE.x, 0), Vector3(0, BLADE.y, 0)]
	if not _heard and c.move() in SWINGS and c.time() >= float(c._data(c.move())["cut"][0]) - SwordSound.LEAD:
		_heard = true
		_stomped = not _is_heavy()
		SwordSound.swing(body.get_parent(), tip, _is_heavy())
		voice.say("fuerte" if _is_heavy() else "golpe")
	if not _stomped and c.cutting and not _hero.is_jumping():
		# Descarga todo el peso sobre el pie de delante.
		_stomped = true
		var ahead := c.get_skeleton().global_basis.z.normalized() * STOMP
		CombatFx.burst(body.get_parent(), body.global_position + ahead + Vector3(0, 0.06, 0), Color("a08a68"), 14, 2.0)
	if not c.cutting or not c.move() in SWINGS:
		# Con un poder, quien hiere es él y no la hoja.
		return
	# En el aire la hoja va más alta, pero cuenta como si pegara desde el suelo: si no, pasaría por encima de la cabeza.
	var lift := Vector3.UP * _hero.body_lift() * _hero.get_parent_node_3d().global_basis.get_scale().y
	for target: Node3D in get_tree().get_nodes_in_group(foes):
		if target in _struck or target.is_down():
			continue
		var near: Array = target.nearest(base - lift, tip - lift)
		if near[1] <= RADIUS + 0.12:
			_struck.append(target)
			var way: Vector3 = _flat(target.global_position - body.global_position)
			var cut: Vector2 = _swing["way"]
			way += way.cross(Vector3.UP) * cut.x + Vector3.UP * cut.y
			if _damage(target, float(_swing["mult"]), way, near[2], float(_swing["force"]) * might, float(_swing["bite"]), true):
				_score(1.0 if _is_heavy() else 0.0)
				if not _shielded(target):
					SwordSound.hit(body.get_parent(), near[2], target.stuff, _is_heavy())
				elif target.combat.stopped == "parada":
					body.recoil(-way)
					return


## Un golpe normal ha dado: cuenta uno por tajo o disparo, aunque dé a varios.
func _score(power: float) -> void:
	if not _scored:
		_scored = true
		weapon_hit.emit(power)


## Ha parado el último golpe, del todo o en parte.
static func _shielded(target: Node3D) -> bool:
	var shield: FighterCombat = target.get("combat")
	return shield != null and shield.stopped != ""


## El último tajo del combo, el fuerte.
func _is_heavy() -> bool:
	return float(_swing["force"]) * might >= HEAVY


func _on_grabbed() -> void:
	var c := _combat()
	if c != null and c.kind == "espada" and body.is_inside_tree():
		SwordSound.sheath(body.get_parent(), body.global_position + Vector3(0, 1.4, 0), "sacar" if c.drawn else "guardar")


## La estela se dibuja con el esqueleto ya puesto; antes, el arma aún está donde el fotograma anterior y la estela iría suelta.
func _draw_streak() -> void:
	var weapon := _hero.weapon_node() if _hero else null
	if _streak.is_empty() or weapon == null or not weapon.is_inside_tree():
		return
	# El arma va en un BoneAttachment3D, que puede no haberse movido todavía: se mira el hueso.
	var skeleton := _linked.get_skeleton()
	var hand := (weapon.get_parent() as BoneAttachment3D).bone_idx
	var place := skeleton.global_transform * skeleton.get_bone_global_pose(hand) * weapon.transform
	_trail.step(_streak[0], _streak[1], place * (_streak[2] as Vector3), place * (_streak[3] as Vector3))
	_streak = []


# --- Disparos -----------------------------------------------------------------------

func _on_fired() -> void:
	var c := _combat()
	var weapon := _hero.weapon_node()
	if c == null or weapon == null or not weapon.is_inside_tree():
		return
	if _spell != "":
		if not _spell_gone:
			_spell_gone = true
			var id := _spell
			spell_out.emit(id)
			Spells.launch(id, self, weapon.global_transform * _tip(c))
	elif c.kind == "arco":
		_shoot_arrow(weapon, _power)
	elif c.kind == "varita":
		_cast_bolt(weapon, _power)


## De qué punto del arma salen los poderes: la punta de la varita, la de la espada o la flecha puesta en el arco.
static func _tip(c: HeroCombat) -> Vector3:
	return {"varita": Vector3(0, WAND_TIP, 0), "espada": Vector3(0, BLADE.y * 0.9, 0)}.get(c.kind, Vector3(-0.1, HeroCombat.REST, 0))


func _shoot_arrow(weapon: Node3D, power: float) -> void:
	var data: Dictionary = GameData.ATTACKS["arco"]
	var from := weapon.global_position
	var speed := lerpf(data["speed"].x, data["speed"].y, power)
	# Apunta algo más alto lo que va a caer por el camino.
	var flight := from.distance_to(aim) / speed
	var way := (aim + Vector3(0, 0.5 * Projectile.ARROW_FALL * flight * flight, 0) - from).normalized()
	var shot := Projectile.arrow(way * speed, weapon.global_basis.get_scale().x)
	var mult := lerpf(data["mult"].x, data["mult"].y, power)
	shot.struck.connect(func(target: Node3D, at: Vector3):
		if target and _damage(target, mult, way, at, 0.5 + power * 0.7, lerpf(SHOT_HOLD.x, SHOT_HOLD.y, power)):
			weapon_hit.emit(power)
			if not _shielded(target):
				BowSound.hit(target.get_parent(), at, target.stuff))
	shot.foes = foes
	body.get_parent().add_child(shot)
	shot.global_position = from
	shot.behind = behind(from)
	shot._face()
	BowSound.loose(body.get_parent(), from, power)


## El eje del cuerpo a la altura de `tip`, la punta del arma: desde ahí se miran los obstáculos de un disparo (LineOfFire.first).
func behind(tip: Vector3) -> Vector3:
	return Vector3(body.global_position.x, tip.y, body.global_position.z)


## El rayo da a uno; cargado del todo estalla y da también a los de alrededor.
func _cast_bolt(weapon: Node3D, power: float) -> void:
	var data: Dictionary = GameData.ATTACKS["varita"]
	var tip := Vector3(0, WAND_TIP, 0)
	var way := (aim - weapon.global_transform * tip).normalized()
	var reach: float = data["reach"] if power >= 1.0 else 0.0
	var mult := lerpf(data["mult"].x, data["mult"].y, power)
	var bolt := MagicBolt.cast(body.get_parent(), weapon, tip, aim, data["range"], foes, power, reach, rank, behind(weapon.global_transform * tip))
	MagicSound.strike(body.get_parent(), weapon.global_transform * tip, rank, reach > 0.0)
	bolt.struck.connect(func(target: Node3D, at: Vector3):
		if rank >= 4:
			thunder.emit((0.03 if reach <= 0.0 else 0.07) * (rank - 3))
		for other: Node3D in get_tree().get_nodes_in_group(foes):
			if other == target or (reach > 0.0 and other.nearest(at, at)[1] <= reach + RADIUS):
				_damage(other, mult, way, at, 0.7 + power * 1.1, lerpf(SHOT_HOLD.x, SHOT_HOLD.y, power))
		if target:
			weapon_hit.emit(power))


## Hiere a todos los que haya a menos de `reach` metros de `at`, y los empuja hacia fuera. Devuelve a quiénes.
func blast(at: Vector3, reach: float, mult: float, force: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for target in around(at, reach):
		if hurt(target, mult, force, at):
			out.append(target)
	return out


## Los que siguen en pie a menos de `reach` metros de `at`.
func around(at: Vector3, reach: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for target: Node3D in get_tree().get_nodes_in_group(foes):
		if not target.is_down() and target.nearest(at, at)[1] <= reach + RADIUS:
			out.append(target)
	return out


## Hiere a uno con un poder que le llega desde `from`.
func hurt(target: Node3D, mult: float, force: float, from: Vector3) -> bool:
	var way := _flat(target.global_position - from)
	return _damage(target, mult, way, target.nearest(from, from)[0], force, lerpf(SHOT_HOLD.x, SHOT_HOLD.y, clampf(force * 0.5, 0.0, 1.0)))


## Herida pequeña de las que siguen quitando vida (arder, las raíces): ni empuja ni se para con la espada. Devuelve cuánto.
func bleed(target: Node3D, mult: float, color: Color) -> int:
	var amount: int = body.roll_damage(mult)["amount"]
	return amount if target.suffer(amount, color) else 0


## `hold`: lo que se queda clavado el que lo recibe (s), y `both`, también el que pega.
func _damage(target: Node3D, mult: float, way: Vector3, at: Vector3, force: float, hold: float, both := false) -> bool:
	var hit: Dictionary = body.roll_damage(mult)
	if not target.take_hit(hit["amount"], hit["crit"], way, at, force):
		return false
	if target.is_down():
		hold = LAST_HOLD
	elif _shielded(target):
		hold = PARRY_HOLD if target.combat.stopped == "parada" else hold * BLOCK_HOLD
	elif hit["crit"]:
		hold *= CRIT_HOLD
	target.freeze(hold, way * force)
	if both:
		freeze(hold)
	landed.emit(hit["amount"], hit["crit"])
	struck.emit(way, force * (CRIT_HOLD if hit["crit"] else 1.0))
	return true


# --- El arma chisporrotea al cargar la varita o preparar un poder ------------------------

## El color del arma: el del poder que lanza o, con la varita, el de su rango, que cambia de tono al cargarse del todo.
func _magic() -> Color:
	if _spell != "":
		return GameData.SPELLS[_spell]["color"]
	return MagicBolt.color_of(rank, _power >= 1.0)


func _charge_glow(c: HeroCombat) -> void:
	var weapon := _hero.weapon_node()
	var spell := casting()
	if (spell == "" and (c.kind != "varita" or c.move() != "cargar")) or weapon == null or not c.is_busy():
		_calm()
		return
	var power := _power if spell == "" or c.kind == "arco" else clampf(c.time() / float(c._data(c.move())["fire"]), 0.0, 1.0)
	_glow.visible = true
	var now := Time.get_ticks_msec() * 0.001
	var tip: Vector3 = weapon.global_transform * _tip(c)
	_glow.global_position = tip
	if spell == "":
		_hum.charge(rank, power, tip)
	var look := MagicBolt.look_of(rank)
	var size := sqrt(look["size"]) if c.kind == "varita" else 1.0
	var star := _glow.get_child(0) as MeshInstance3D
	star.scale = Vector3.ONE * lerpf(0.12, 0.42, power) * size * (1.0 + 0.10 * sin(now * 23.0))
	(star.material_override as ShaderMaterial).set_shader_parameter("turn", now * 0.9)
	(star.material_override as ShaderMaterial).set_shader_parameter("strength", lerpf(0.45, 0.95, power))
	(star.material_override as ShaderMaterial).set_shader_parameter("tint", _magic())
	(_glow.get_child(1) as OmniLight3D).light_energy = 0.6 + power * 2.0
	(_glow.get_child(1) as OmniLight3D).light_color = _magic()
	# Descargas que bajan por la varita y saltan alrededor, más cuanto más cargada. Empiezan a 1 m: al principio la cinta es
	# más fina, y estas son muy cortas.
	_arcs.begin(int(now / MagicBolt.FLICKER))
	var low: Vector3 = weapon.global_transform * (Vector3(0, WAND_TIP * 0.35, 0) if c.kind == "varita" else _tip(c) * Vector3(1, 0.3, 1))
	# Las descargas son cosa de la magia: con la espada y el arco, solo el brillo.
	for i in int(lerpf(0.0, 3.0 + 1.5 * rank, power)) if c.kind == "varita" else 0:
		var out := _arcs.any().normalized() * lerpf(0.10, 0.24, power) * size
		_arcs.ink = _magic() if i % 4 < 2 or spell != "" else look["second"]
		if i % 2 == 0:
			_arcs.line(tip, tip + out, 0.022, 0.05, 0.9, true, 1.0)
		else:
			_arcs.line(tip, low.lerp(tip, _arcs.dice.randf() * 0.6) + out * 0.25, 0.018, 0.05, 0.8, false, 1.0)
	if _power > 0.6 and c.kind == "varita":
		# De los rangos altos se escapan descargas al suelo, alrededor de los pies.
		for i in (rank - 3) * 2:
			var turn := _arcs.dice.randf() * TAU
			_arcs.ink = _magic() if i % 2 == 0 else look["second"]
			_arcs.line(tip, Vector3(body.global_position.x, 0.05, body.global_position.z) + Vector3(cos(turn), 0, sin(turn)) * _arcs.dice.randf_range(0.7, 1.5), 0.04, 0.22, 0.9)
	_arcs.finish()
	if _power >= 1.0 and not _loaded and c.kind == "varita":
		# Ya está: cambia de tono, y un destello y un anillo avisan de que se puede soltar.
		_loaded = true
		MagicSound.ready(body.get_parent(), tip, rank)
		var eye := get_viewport().get_camera_3d()
		MagicBolt.wave(body.get_parent(), tip, (tip - eye.global_position).normalized() if eye else Vector3.FORWARD, 0.42 * size, 0.40, 9.0, _magic())
		MagicBolt.star(body.get_parent(), tip, 0.8 * size, 0.25, _magic())


func _calm() -> void:
	_loaded = false
	_glow.visible = false
	_hum.hush()
