extends "res://tests/spells_test.gd"
## Los poderes del guerrero y del arquero, contra enemigos de verdad: que cada uno haga lo suyo, que el arma devuelva energía y que cada clase
## solo use los suyos. Con nombres detrás de «--», solo esas partes. Las herramientas y los del hechicero, en spells_test.gd.
##   godot --headless --path . --fixed-fps 60 -s res://tests/powers_test.gd
##   godot --headless --path . --fixed-fps 60 -s res://tests/powers_test.gd -- espada1 arco2


func _init() -> void:
	parts = {
		"espada1": ["as_warrior", "test_sword_energy", "test_slam", "test_shout", "test_bark"],
		"espada2": ["as_warrior", "test_rush", "test_whirl", "test_crescent"],
		"espada3": ["as_warrior", "test_challenge", "test_mountain"],
		"arco1": ["as_archer", "test_bow_energy", "test_piercing", "test_ice_arrow", "test_leap"],
		"arco2": ["as_archer", "test_fan", "test_eye", "test_fire_arrow"],
		"arco3": ["as_archer", "test_thicket", "test_rain", "test_interrupted"],
		"arco4": ["as_archer", "test_venom", "test_venom_stopped"],
	}
	hero_class = "guerrero"


func as_warrior() -> void:
	become("guerrero")
	await wait(0.6)


func as_archer() -> void:
	become("arquero")
	await wait(0.6)


func _hurt(foe: Node) -> bool:
	return foe.health < foe.full_health


func _fill() -> void:
	player._spell_wait.clear()
	player.energy = game.max_energy()


# --- Guerrero --------------------------------------------------------------------------------

func test_sword_energy() -> void:
	var one := _foe(player.global_position + Vector3(-0.4, 0, -1.7))
	var two := _foe(player.global_position + Vector3(0.6, 0, -1.7))
	_still(one)
	_still(two)
	await wait(0.3)
	player.energy = 10.0
	world.set_process(false)
	player.combat.aim = one.center()
	player.combat.press()
	await wait(0.05)
	player.combat.release()
	await wait(0.5)
	world.set_process(true)
	check(_hurt(one) or _hurt(two), "el tajo da")
	check(player.energy > 15.0 and player.energy < 21.0, "un tajo que da devuelve energía una sola vez, aunque dé a dos (%.1f)" % player.energy)


func test_slam() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0.4, 0, -2.4))
	var behind := _foe(here + Vector3(0, 0, 4.5))
	_still(one)
	_still(behind)
	await wait(0.3)
	check(await _cast("sismo", one.global_position), "el golpe sísmico sale")
	await wait(0.1)
	check(_hurt(one) and not _hurt(behind), "hiere a los de delante y no a los de detrás")
	check(player.combat.casting() == "" and player.spell_wait("sismo") > 4.0, "y tarda en volver")
	await wait(1.4)
	check(player.combat._combat().move() == "guardia", "después vuelve a la guardia")


func test_shout() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var foe := _foe(player.global_position + Vector3(0, 0, -4))
	_still(foe)
	await wait(0.3)
	check(await _cast("grito", foe.global_position), "el grito sale")
	check(player.boons.has("grito") and player.get_node_or_null("Aura_grito") != null, "se nota en él")
	check(ailments.pace_of(foe) < 1.0, "y a los de cerca les tiemblan las piernas")
	var plain := 0.0
	var loud := 0.0
	for i in 400:
		loud += player.roll_damage(1.0)["amount"]
	player.boons.clear()
	for i in 400:
		plain += player.roll_damage(1.0)["amount"]
	check(loud > plain * 1.15, "pega más fuerte (%.1f contra %.1f)" % [loud / 400.0, plain / 400.0])
	_fill()
	check(await _cast("grito"), "otra vez")
	await wait(8.2)
	check(player.boons.is_empty(), "a los 8 segundos se le pasa")


func test_bark() -> void:
	check(await _cast("roble"), "la corteza sale")
	var full: float = player.max_health()
	check(player.ward > full * 0.3 and player.ward_id == "roble", "protege un 35 % de la vida")
	check(player.skill_state("roble")["active"], "la barra la enseña en marcha")
	var foe := _foe(player.global_position + Vector3(0, 0, -2))
	_still(foe)
	await wait(0.2)
	player.take_hit(ceili(full * 0.8), false, Vector3.BACK, player.center())
	check(player.ward == 0.0 and _hurt(foe), "al romperse, las astillas hieren a los de cerca")


func test_rush() -> void:
	var from: Vector3 = player.global_position
	var one := _foe(from + Vector3(0.2, 0, -3))
	var two := _foe(from + Vector3(-0.3, 0, -5.5))
	var aside := _foe(from + Vector3(5, 0, -3))
	for foe in [one, two, aside]:
		_still(foe)
	await wait(0.3)
	from = player.global_position
	check(await _cast("embestida", two.global_position), "la embestida sale")
	check(player._dodging > 0.0, "mientras tanto no le dan")
	await wait(1.0)
	var gone: float = from.distance_to(player.global_position)
	check(gone > 5.5 and gone < 8.5, "avanza unos 7 m, a través de los enemigos (%.1f)" % gone)
	check(_hurt(one) and _hurt(two) and not _hurt(aside), "hiere a los que cruza y no a los de los lados")
	check(player.get_collision_exceptions().is_empty() and player._dodging <= 0.0, "después vuelve a ser como antes")


func test_whirl() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -2), "rival", 25)
	var two := _foe(here + Vector3(0, 0, 2), "rival", 25)
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("torbellino", one.global_position), "el torbellino sale")
	await wait(0.4)
	var once: float = one.health
	check(player.combat.is_spinning() and _hurt(one) and _hurt(two), "hiere por delante y por detrás")
	await wait(0.8)
	check(one.health < once, "una y otra vez")
	await wait(1.6)
	check(not player.combat.is_spinning() and absf(player._hero.rotation.y) < 0.01, "se para, y mira a donde miraba")
	check(player.combat._combat().move() in ["guardia", ""], "y vuelve a la guardia")


func test_crescent() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -5))
	var two := _foe(here + Vector3(0.5, 0, -11))
	var far := _foe(here + Vector3(0, 0, -20))
	for foe in [one, two, far]:
		_still(foe)
	await wait(0.3)
	check(await _cast("onda", one.global_position), "la media luna sale")
	await wait(1.2)
	check(_hurt(one) and _hurt(two), "atraviesa a uno y llega al otro")
	check(not _hurt(far), "pero no más allá de su alcance")


func test_challenge() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(4, 0, -5), "rival", 25)
	var two := _foe(here + Vector3(-6, 0, 2), "rival", 25)
	_still(one)
	_still(two)
	await wait(0.3)
	player.health = player.max_health() * 0.5
	var had: float = player.health
	check(await _cast("reto", one.global_position), "el desafío sale")
	await wait(0.9)
	for foe in [one, two]:
		var gap: float = Vector2(foe.global_position.x - player.global_position.x, foe.global_position.z - player.global_position.z).length()
		check(gap < 3.0, "lo trae hasta la espada (%.1f m)" % gap)
	check(player.health > had + player.max_health() * 0.14, "y recupera vida por cada uno")


func test_mountain() -> void:
	var here: Vector3 = player.global_position
	var near := _foe(here + Vector3(0, 0, -2), "rival", 25)
	var far := _foe(here + Vector3(7, 0, 1), "rival", 25)
	var out := _foe(here + Vector3(-11, 0, 0), "rival", 25)
	for foe in [near, far, out]:
		_still(foe)
	await wait(0.3)
	check(await _cast("montana", near.global_position), "la ira de la montaña sale")
	await wait(0.1)
	check(_hurt(near) and not _hurt(far), "el primer anillo solo da a los de cerca")
	await wait(1.4)
	check(_hurt(far) and not _hurt(out), "y el último llega lejos, pero no a todas partes")


# --- Arquero ---------------------------------------------------------------------------------------

func test_bow_energy() -> void:
	var foe := _foe(player.global_position + Vector3(0, 0, -7))
	_still(foe)
	await wait(0.3)
	player.energy = 10.0
	world.set_process(false)
	player.combat.aim = foe.center()
	player.combat.press()
	await wait(1.4)
	player.combat.release()
	await until(func() -> bool: return _hurt(foe), 1.5)
	world.set_process(true)
	check(_hurt(foe), "la flecha da")
	check(player.energy > 10.0 + 1.4 * 4.5 + 8.0, "y a tope devuelve bastante energía (%.1f)" % player.energy)


func test_piercing() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -6))
	var two := _foe(here + Vector3(0, 0, -11))
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("perforante", one.global_position), "la perforante sale")
	await wait(0.8)
	check(_hurt(one) and _hurt(two), "atraviesa al primero y da al segundo")
	check(player.combat._combat().move() != "soltar" or player.combat.casting() == "", "y ya está libre")


func test_ice_arrow() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -8))
	var two := _foe(here + Vector3(1.5, 0, -8.5))
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("helada", one.global_position), "la de escarcha sale")
	await until(func() -> bool: return _hurt(one), 1.5)
	await wait(0.1)
	check(_hurt(one) and _hurt(two), "brota el hielo y hiere a los dos")
	check(ailments.pace_of(one) < 0.8 and ailments.pace_of(two) < 0.8, "los deja lentos")


func test_leap() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var from: Vector3 = player.global_position
	var foe := _foe(from + Vector3(0, 0, -1.6))
	_still(foe)
	player._pivot.rotation.y = 0.0
	await wait(0.3)
	from = player.global_position
	check(player.cast("corzo"), "sale al momento")
	check(player._dodging > 0.0, "y no le dan")
	await wait(0.9)
	var gone: float = from.distance_to(player.global_position)
	check(gone > 4.5 and gone < 7.5 and player.global_position.z > from.z, "cae unos 6 m por detrás (%.1f)" % gone)
	check(ailments.pace_of(foe) == 0.0 and _hurt(foe), "y las zarzas atrapan al que estaba encima")


func test_fan() -> void:
	var here: Vector3 = player.global_position
	for x: float in [-2.2, 0.0, 2.2]:
		_still(_foe(here + Vector3(x, 0, -6.5)))
	await wait(0.3)
	check(await _cast("abanico", foes[1].global_position), "el abanico sale")
	await wait(0.8)
	var hit := foes.filter(_hurt).size()
	check(hit == 3, "da a los tres que están abiertos (%d)" % hit)


func test_eye() -> void:
	check(player.cast("halcon"), "el ojo del halcón sale al momento")
	var crits := 0
	for i in 600:
		crits += 1 if player.roll_damage(1.0)["crit"] else 0
	player.boons.clear()
	var plain := 0
	for i in 600:
		plain += 1 if player.roll_damage(1.0)["crit"] else 0
	check(crits > plain + 120, "acierta muchos más críticos (%d contra %d de 600)" % [crits, plain])


func test_fire_arrow() -> void:
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -8), "rival", 25)
	var two := _foe(here + Vector3(1.6, 0, -9), "rival", 25)
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("ascua", one.global_position), "la de brasa sale")
	await until(func() -> bool: return _hurt(one), 1.5)
	check(_hurt(one) and _hurt(two), "estalla y da a los dos")
	var left: float = two.health
	await wait(1.6)
	check(two.health < left, "y los deja ardiendo")


## Cada flecha suma una dosis, hasta tres, y el veneno vuelve a empezar; solo a quien le da.
func test_venom() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var poison: Dictionary = GameData.SPELLS["veneno"]["poison"]
	var here: Vector3 = player.global_position
	var one := _foe(here + Vector3(0, 0, -8), "rival", 25)
	var two := _foe(here + Vector3(1.6, 0, -9), "rival", 25)
	_still(one)
	_still(two)
	for foe in [one, two]:
		foe.full_health = 100000
		foe.health = 100000
	await wait(0.3)
	check(await _cast("veneno", one.global_position), "la venenosa sale")
	await until(func() -> bool: return _hurt(one), 1.5)
	check(_hurt(one) and not _hurt(two), "solo da a uno")
	var ill: Node = ailments.on(one)
	check(ill != null and ill.doses() == 1, "y le deja una dosis")
	var left: float = one.health
	await wait(float(poison["tick"]) * 2.5)
	var lost: float = left - one.health
	check(lost > 0.0, "el veneno le va quitando vida (%d)" % lost)
	for want: int in [2, 3, 3]:
		player._spell_wait.clear()
		player.energy = game.max_energy()
		ill._poison_left = 4.0
		check(await _cast("veneno", one.global_position), "sale otra")
		await until(func() -> bool: return ill._poison_left > 5.0, 2.0)
		check(ill.doses() == want and ill._poison_left > float(poison["time"]) - 0.5, "van %d dosis y vuelve a empezar" % want)
	left = one.health
	await wait(float(poison["tick"]) * 2.5)
	check(left - one.health > lost * 1.8, "con tres quita bastante más (%d contra %d)" % [left - one.health, lost])
	await wait(float(poison["time"]))
	left = one.health
	check(ailments.on(one) == null, "a los 8 segundos se le pasa")
	await wait(1.5)
	check(one.health == left, "y deja de quitarle vida")


## Si la para con la espada, le llega el golpe pero no el veneno.
func test_venom_stopped() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var foe := _foe(player.global_position + Vector3(0, 0, -8), "rival", 25)
	_still(foe)
	await wait(0.3)
	# Parado y mirando a quien dispara, con la espada por delante.
	foe.set_process(false)
	foe.set_physics_process(false)
	foe.combat.guard(true)
	await until(func() -> bool: return foe.combat.is_guarding(), 1.5)
	check(foe.combat.is_guarding(), "el rival se cubre")
	check(await _cast("veneno", foe.global_position), "la venenosa sale")
	await until(func() -> bool: return _hurt(foe) or foe.combat.stopped != "", 1.5)
	check(foe.combat.stopped != "", "la para con la espada (%s)" % foe.combat.stopped)
	check(ailments.on(foe) == null, "y no se envenena")


func test_thicket() -> void:
	var ailments: Script = load("res://scripts/world/ailments.gd")
	var at: Vector3 = player.global_position + Vector3(0, 0, -10)
	var foe := _foe(at, "rival", 25)
	_still(foe)
	await wait(0.3)
	var had: float = player.health
	check(await _cast("zarzal", at), "la semilla sale")
	await wait(1.0)
	check(ailments.pace_of(foe) == 0.0 and _hurt(foe), "crece el zarzal, lo atrapa y lo hiere")
	check(player.health <= had, "sin devolver vida: eso es del hechicero")


func test_rain() -> void:
	var at: Vector3 = player.global_position + Vector3(0, 0, -10)
	var one := _foe(at + Vector3(1, 0, 0), "rival", 25)
	var two := _foe(at + Vector3(-3, 0, 1), "rival", 25)
	_still(one)
	_still(two)
	await wait(0.3)
	check(await _cast("lluvia", at), "la lluvia sale")
	await wait(4.4)
	check(_hurt(one) and _hurt(two), "las flechas dan a los que están dentro")
	check(player.health == player.max_health(), "y no a quien las dispara")
	await wait(2.6)
	check(world.get_children().filter(func(node: Node) -> bool: return node.get_script() == null and node.name.begins_with("Rain")).is_empty(), "y no queda nada")


## Si le cortan el gesto, no sale ni se gasta; y la flecha normal sigue siendo normal.
func test_interrupted() -> void:
	var foe := _foe(player.global_position + Vector3(0, 0, -7))
	_still(foe)
	await wait(0.3)
	player.combat.aim = foe.center()
	player.cast("perforante", foe.global_position)
	await wait(0.2)
	player.combat.interrupt()
	await wait(1.2)
	check(player.spell_wait("perforante") == 0.0 and not _hurt(foe), "cortado a medias, ni sale ni se gasta")
	player.combat.press()
	await wait(0.4)
	check(player.combat.casting() == "", "tensar después es un tiro normal")
	player.combat.stop()
