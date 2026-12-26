class_name GameData
extends RefCounted
## Contenido y números del juego. Para equilibrar o mover cosas del mapa, edita solo este archivo.
## Coordenadas en metros sobre el suelo (x, 0, z). El norte es -z.

# --- Jugador ----------------------------------------------------------------

const PLAYER_SPAWN := Vector3(0.5, 0, 1.5)
const PLAYER_SPEED := 5.0
## Y nadando.
const SWIM_SPEED := 3.2
## Segundos sin recibir golpes para empezar a curarse, parte de la vida que recupera por segundo, y lo que tarda en
## levantarse cuando lo derriban.
const PLAYER_HEAL_AFTER := 5.0
const PLAYER_HEAL_RATE := 0.08
const PLAYER_DOWN_TIME := 3.0

# --- Clases ---------------------------------------------------------------------------
## Se elige al crear el personaje y se guarda con él. La clase decide sus estadísticas, el arma que puede llevar (can_wear) y sus
## poderes (powers_of): cambiar de arma no los cambia.
## - «weapon»: el «model» de las armas que puede llevar (GEAR), y «wields», cómo se llaman.
## - «stats»: con lo que empieza; y «growth», lo que sube cada una con cada nivel.
## - «energy»: lo que gastan los poderes. «base» y lo que sube con cada nivel («level»); «regen», la que vuelve por segundo; y «hit», la que
##   devuelve cada golpe del arma que da a alguien, del más flojo al más fuerte.
## - «moves»: sus movimientos (SKILLS). «bar»: lo que hay en cada casilla de la barra al empezar, de la tecla 1 a la 0 ("" = libre).
## - «gear»: con lo que empieza: «equipped» ya puesto, «bag» en la mochila.
## - «rates»: de 1 a 5, para compararlas al crear el personaje. «role» y «text», lo que se cuenta de ella; «hint», cómo ataca; «book», cómo
##   se llama su libro; y «words», lo que cambia en los diálogos, donde pone {arma}, {parar}, {guardia} o {romper}.
const CLASSES := {
	"guerrero": {
		"name": "Guerrero", "weapon": "espada", "wields": "espadas", "color": Color("ff9a5c"), "emblem": "clase_guerrero",
		"role": "Cuerpo a cuerpo · resiste y arrolla",
		"text": "Pelea de cerca con un espadón a dos manos. Es quien más golpes aguanta, y el único que puede pararlos con el arma.",
		"rates": {"Vida": 5, "Defensa": 5, "Daño": 4, "Alcance": 1, "Energía": 2},
		"stats": {"vida": 130, "ataque": 5, "defensa": 4, "critico": 5, "velocidad": 0},
		"growth": {"vida": 12.0, "ataque": 1.0},
		"energy": {"base": 80.0, "level": 3.0, "regen": 4.0, "hit": Vector2(6.0, 11.0)},
		"moves": ["ataque", "bloqueo", "esquiva", "salto", "arma"],
		"bar": ["ataque", "bloqueo", "esquiva", "salto", "arma", "sismo", "", "", "", ""],
		"gear": {"equipped": ["espada_iniciado", "armadura_iniciado"],
			"bag": ["rama_nudosa", "tunica_musgo", "gorro_hongo", "colgante_bellota", "capa_hojas", "anillo_raiz", "saquito_esporas"]},
		"hint": "Clic izquierdo para atacar · mantén para encadenar tajos · V bloquea · X guarda el arma",
		"book": "Artes de la espada",
		"words": {"arma": "esa espada", "parar": "o levanta la espada con V justo cuando baje el golpe",
			"guardia": "el tercer tajo, el fuerte, les abre la guardia", "romper": "el tajo fuerte rompe su bloqueo"},
	},
	"arquero": {
		"name": "Arquero", "weapon": "arco", "wields": "arcos", "color": Color("9bdc6a"), "emblem": "clase_arquero",
		"role": "A distancia · veloz y certero",
		"text": "Tensa el arco y dispara de lejos. Es quien más corre y quien más críticos acierta, pero de cerca lo pasa mal.",
		"rates": {"Vida": 3, "Defensa": 2, "Daño": 4, "Alcance": 5, "Energía": 3},
		"stats": {"vida": 100, "ataque": 6, "defensa": 1, "critico": 12, "velocidad": 8},
		"growth": {"vida": 9.0, "ataque": 1.0},
		"energy": {"base": 90.0, "level": 3.5, "regen": 4.5, "hit": Vector2(4.0, 12.0)},
		"moves": ["ataque", "esquiva", "salto", "arma"],
		"bar": ["ataque", "esquiva", "salto", "arma", "perforante", "", "", "", "", ""],
		"gear": {"equipped": ["arco_iniciado", "armadura_iniciado", "capa_hojas"],
			"bag": ["tunica_musgo", "gorro_hongo", "colgante_bellota", "anillo_raiz", "saquito_esporas"]},
		"hint": "Mantén el clic izquierdo para tensar el arco y suelta para disparar · X guarda el arma",
		"book": "Cuaderno de caza",
		"words": {"arma": "ese arco", "parar": "en cuanto veas brillar la hoja",
			"guardia": "una flecha normal no pasa, pero una perforante les abre la guardia", "romper": "la flecha perforante rompe su bloqueo"},
	},
	"hechicero": {
		"name": "Hechicero", "weapon": "varita", "wields": "varitas y bastones", "color": Color("7cc4ff"), "emblem": "clase_hechicero",
		"role": "Magia · mucho poder, poco aguante",
		"text": "Lanza rayos con la varita y conoce los hechizos del bosque. Tiene energía de sobra, pero aguanta muy pocos golpes.",
		"rates": {"Vida": 2, "Defensa": 1, "Daño": 5, "Alcance": 4, "Energía": 5},
		"stats": {"vida": 85, "ataque": 5, "defensa": 0, "critico": 6, "velocidad": 3},
		"growth": {"vida": 8.0, "ataque": 1.0},
		"energy": {"base": 110.0, "level": 4.5, "regen": 5.0, "hit": Vector2(4.0, 12.0)},
		"moves": ["ataque", "esquiva", "salto"],
		"bar": ["ataque", "esquiva", "salto", "brasa", "", "", "", "", "", ""],
		"gear": {"equipped": ["varita_iniciado", "tunica_aprendiz"],
			"bag": ["armadura_iniciado", "gorro_hongo", "colgante_bellota", "capa_hojas", "anillo_raiz", "saquito_esporas"]},
		"hint": "Clic izquierdo para lanzar un rayo · mantén para cargarlo",
		"book": "Libro de hechizos",
		"words": {"arma": "esa varita", "parar": "en cuanto veas brillar la hoja",
			"guardia": "un rayo normal no pasa, pero cargado del todo les abre la guardia", "romper": "el rayo cargado rompe su bloqueo"},
	},
}
const DEFAULT_CLASS := "guerrero"


## Los datos de una clase (la de por defecto, si no existe).
static func class_of(who: String) -> Dictionary:
	return CLASSES.get(who, CLASSES[DEFAULT_CLASS])


## La clase que lleva esa arma (su «model»), "" si ninguna.
static func class_for(model: String) -> String:
	for who: String in CLASSES:
		if CLASSES[who]["weapon"] == model:
			return who
	return ""


## Si alguien de esa clase se puede poner ese objeto. Solo las armas son de una clase; lo demás es para todos.
static func can_wear(who: String, id: String) -> bool:
	var gear: Dictionary = GEAR.get(id, {})
	return not gear.is_empty() and (gear["slot"] != "arma" or gear["model"] == class_of(who)["weapon"])


## Lo mismo, para quien lo recibe: el arma de su clase que hace pareja con esa («set»). Lo que ya se puede poner se queda como es.
static func suited(who: String, id: String) -> String:
	if can_wear(who, id) or not GEAR.has(id):
		return id
	for other: String in GEAR:
		if GEAR[other].get("set", "") == GEAR[id]["set"] and can_wear(who, other):
			return other
	return id


## Los poderes de una clase, por el nivel con el que se aprenden.
static func powers_of(who: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in SPELLS:
		if SPELLS[id]["class"] == who:
			out.append(id)
	return out


# --- Espejo: personalizar el aspecto ----------------------------------------------
## Te paras en el círculo y se abre el panel para cambiar pelo, piel, cejas, ojos, nariz,
## boca, barba y orejas. La cámara
## se pone delante del personaje (en la dirección MIRROR_CAMERA_DIR desde el círculo).
const MIRROR_POS := Vector3(4.8, 0, 1.2)
const MIRROR_RADIUS := 1.0
const MIRROR_CAMERA_DIR := Vector3(-1.0, 0.0, 0.35)
## Colores que se pueden elegir en el espejo.
const HAIR_COLORS := [
	{"name": "Caoba", "color": Color(0.44, 0.17, 0.09)},
	{"name": "Castaño", "color": Color(0.33, 0.21, 0.13)},
	{"name": "Negro", "color": Color(0.09, 0.07, 0.07)},
	{"name": "Rubio", "color": Color(0.86, 0.64, 0.32)},
	{"name": "Pelirrojo", "color": Color(0.80, 0.30, 0.10)},
	{"name": "Rosa", "color": Color(0.90, 0.46, 0.62)},
	{"name": "Azul", "color": Color(0.26, 0.42, 0.78)},
	{"name": "Canoso", "color": Color(0.62, 0.60, 0.57)},
	{"name": "Blanco", "color": Color(0.90, 0.88, 0.84)},
]
## Nombres para enseñar de los estilos que no son su clave con mayúscula (las claves van
## sin tildes).
const STYLE_NAMES := {"caidos": "Caídos", "picara": "Pícara", "boton": "Botón", "elfo": "De elfo",
	"mono": "Moño", "monos": "Dos moños", "trenza_lateral": "Trenza al hombro", "corona": "Corona trenzada",
	"sombra": "De tres días",
	"mago": "De mago", "aguilena": "Aguileña", "ceja": "En la ceja"}
## Colores de piel: el tono medio que tendrá (HeroModel.set_skin_color). El primero es el
## de la textura tal cual; la textura solo se puede oscurecer, no aclarar.
const SKIN_COLORS := [
	{"name": "Clara", "color": Color(0.99, 0.77, 0.65)},
	{"name": "Rosada", "color": Color(0.97, 0.70, 0.62)},
	{"name": "Dorada", "color": Color(0.92, 0.70, 0.50)},
	{"name": "Trigueña", "color": Color(0.82, 0.58, 0.42)},
	{"name": "Morena", "color": Color(0.66, 0.43, 0.29)},
	{"name": "Oscura", "color": Color(0.46, 0.29, 0.19)},
	{"name": "Muy oscura", "color": Color(0.31, 0.19, 0.13)},
	{"name": "Verde élfico", "color": Color(0.62, 0.78, 0.52)},
	{"name": "Azul", "color": Color(0.52, 0.64, 0.86)},
	{"name": "Lavanda", "color": Color(0.76, 0.64, 0.88)},
]
const EYE_COLORS := [
	{"name": "Marrón", "color": Color(0.40, 0.22, 0.10)},
	{"name": "Avellana", "color": Color(0.55, 0.40, 0.15)},
	{"name": "Verde", "color": Color(0.20, 0.50, 0.30)},
	{"name": "Azul", "color": Color(0.20, 0.45, 0.80)},
	{"name": "Gris", "color": Color(0.45, 0.50, 0.55)},
	{"name": "Violeta", "color": Color(0.50, 0.30, 0.70)},
]
## Luz de la marca del micelio.
const MARK_COLORS := [
	{"name": "Turquesa", "color": Color(0.44, 0.84, 0.75)},
	{"name": "Ámbar", "color": Color(0.95, 0.62, 0.25)},
	{"name": "Violeta", "color": Color(0.66, 0.46, 0.92)},
	{"name": "Carmesí", "color": Color(0.90, 0.24, 0.26)},
	{"name": "Hueso", "color": Color(0.86, 0.84, 0.74)},
]

## Límites del mapa (x y z). El norte es -z.
const BOUNDS := Rect2(-935.0, -1005.0, 1870.0, 1870.0)
## El patio de la ciudad donde se empieza, junto a la Puerta Quemada: llano y sin árboles.
const CLEARING := Rect2(-9.5, -21.5, 19.0, 31.0)
## Zonas: la 0 es la ciudad con el claro que la rodea; las demás salen de sus puertas, cada una por su lado (Terrain.OUT). «levels»: de
## qué nivel son sus enemigos.
## Ambiente: color de la niebla y dónde empieza y acaba (m), cielo (en el horizonte es la niebla), luz de relleno y su fuerza,
## y color y fuerza del sol o la luna.
## Cielo: cuánto lo tapan las nubes («cover») y su color, cuánto se ven las estrellas, tamaño del sol o la luna («disc») y
## cuánto oscurece el suelo la sombra de las nubes («shade»). Color de la niebla baja («mist») y lo
## espesa que es la que tiene volumen («haze»).
const ZONES := [
	{"name": "Ciudad del Alba", "levels": Vector2i(1, 5),
		"fog": Color("b9b6ae"), "fog_from": 80.0, "fog_to": 1500.0, "sky": Color("4f86c0"),
		"fill": Color("a4b2d0"), "fill_power": 0.62, "sun": Color("ffd09a"), "sun_power": 1.75,
		"cover": 0.42, "cloud": Color("fff6e6"), "stars": 0.0, "disc": 0.045, "shade": 0.42, "mist": Color("d8dccf"), "haze": 0.0016},
	{"name": "Bosque Viejo", "levels": Vector2i(6, 10),
		"fog": Color("71836f"), "fog_from": 25.0, "fog_to": 560.0, "sky": Color("4c6474"),
		"fill": Color("7f9a90"), "fill_power": 1.23, "sun": Color("f2dda6"), "sun_power": 1.45,
		"cover": 0.70, "cloud": Color("b9c4b8"), "stars": 0.0, "disc": 0.04, "shade": 0.30, "mist": Color("a7b49c"), "haze": 0.009},
	{"name": "Ciénaga de la Niebla", "levels": Vector2i(11, 15),
		"fog": Color("7d9690"), "fog_from": 18.0, "fog_to": 380.0, "sky": Color("4f8088"),
		"fill": Color("9db8b8"), "fill_power": 1.15, "sun": Color("ffdf9e"), "sun_power": 1.75,
		"cover": 0.70, "cloud": Color("d3d2bd"), "stars": 0.0, "disc": 0.05, "shade": 0.0, "mist": Color("8fa8a0"), "haze": 0.0068},
	{"name": "Bosque de los Muertos", "levels": Vector2i(16, 20),
		"fog": Color("262535"), "fog_from": 10.0, "fog_to": 230.0, "sky": Color("12101f"),
		"fill": Color("6d6a8c"), "fill_power": 0.75, "sun": Color("c3c8ea"), "sun_power": 0.85,
		"cover": 0.34, "cloud": Color("5a5a80"), "stars": 1.0, "disc": 0.075, "shade": 0.30, "mist": Color("5a5a80"), "haze": 0.012},
	{"name": "Tierra Quemada", "levels": Vector2i(21, 25),
		"fog": Color("301614"), "fog_from": 14.0, "fog_to": 300.0, "sky": Color("120606"),
		"fill": Color("80666a"), "fill_power": 0.95, "sun": Color("ffa880"), "sun_power": 0.8,
		"cover": 0.80, "cloud": Color("7a2a1a"), "stars": 0.0, "disc": 0.06, "shade": 0.0, "mist": Color("3a1c18"), "haze": 0.010},
]
## Sitios llanos del mapa: el cementerio, la explanada del final y, apartado del camino, un lugar en cada zona. «trail»: les llega una
## senda. «ring» y «middle»: lo que tienen alrededor y en el centro (de Scenery.KINDS): qué, cuántos, a qué distancia y de qué tamaño.
const PLACES := [
	{"name": "Cementerio", "at": Vector2(605.7, -47.9), "radius": 25.0},
	{"name": "Fin del camino", "at": Vector2(23.1, 692.1), "radius": 32.0},
	{"name": "Laguna del Alba", "at": Vector2(14.0, -262.0), "radius": 7.0, "trail": true},
	{"name": "Círculo de Piedra", "at": Vector2(5.0, -640.0), "radius": 15.0, "trail": true,
		"ring": [["setas", 14, 5.5, 1.1]]},
	{"name": "Isla del Sauce", "at": Vector2(-613.0, -117.3), "radius": 15.0, "trail": true,
		"ring": [["setas", 8, 5.0, 1.6], ["roca", 5, 13.0, 1.0]], "middle": [["sauce", 1, 0.0, 1.75]]},
	{"name": "Árbol de los Cuervos", "at": Vector2(487.0, -186.5), "radius": 16.0, "trail": true,
		"ring": [["cruz", 11, 10.0, 1.2], ["setas", 7, 4.5, 1.5]], "middle": [["seco_viejo", 1, 0.0, 1.9]]},
	{"name": "Boca del Fuego", "at": Vector2(-98.6, 511.5), "radius": 17.0, "trail": true,
		"ring": [["brasero", 6, 9.0, 1.25], ["roca", 9, 15.0, 1.9]], "middle": [["roca", 1, 0.0, 2.4]]},
	{"name": "Santuario de la Raíz", "at": Vector2(-26.8, -932.0), "radius": 19.0},
	{"name": "Último Muelle", "at": Vector2(-862.0, -113.7), "radius": 8.0},
]

# --- Equipo del personaje -----------------------------------------------------------
## Las estelas del micelio, que se leen con la tecla de acción. «road»: brazo, metros desde el centro de la ciudad y a qué lado del camino; o
## «at», si ya hay otra cosa ahí. «text»: sus páginas.
const MEMORIES := [
	{"title": "Al pie de la princesa", "at": Vector2(0.0, -49.6), "wide": 1.2, "text": [
		"«Liria, hija de la ciudad. Pidió una semilla en vez de una corona, y la plantó donde hoy da sombra.»",
		"Alguien ha añadido debajo, con un cuchillo: «El frío se la llevó. El fuego no nos la devolvió.»"]},
	{"title": "Estela de la puerta norte", "road": [1, 152.0, -7.5], "text": [
		"«Caminante: el bosque recuerda a quien lo pisa despacio. Deja pan en el primer tocón y nadie te seguirá.»"]},
	{"title": "El último parte", "road": [1, 286.0, -10.5], "text": [
		"«Séptimo día. No llegan víveres ni órdenes. De noche las raíces suenan como si alguien arrastrara un arado bajo el suelo.»",
		"«Octavo día. Las hemos visto. No atacan: cierran el paso. Dejamos las capas y volvemos a pie. Que el rey venga a cortarlas si quiere.»"]},
	{"title": "Donde empieza la raíz", "road": [1, 352.0, 7.0], "text": [
		"«Cuando ardió el Corazón, el bosque levantó lo que tenía enterrado. No es una trampa. Es una mano que se cierra sobre lo que le queda.»"]},
	{"title": "La lección de Liria", "road": [1, 552.0, -9.0], "text": [
		"«Aquí vino siete primaveras la hija del rey. Ponía la oreja en la tierra y decía los nombres de los que dormían debajo. No se equivocó nunca.»"]},
	{"title": "El puente viejo", "road": [1, 738.0, -9.5], "text": [
		"«La guardia quiso tirarlo para que nadie llegara al santuario. El río se llevó las hachas, y a dos hombres los devolvió en la orilla, dormidos y secos.»"]},
	{"title": "La semilla", "road": [1, 848.0, -8.5], "text": [
		"«Una semilla para que el rey la quemara. Otra para que creciera en la plaza. Y otra que guarda la que no duerme, por si las dos primeras fallan.»",
		"La luz de las manos de piedra late despacio, a la vez que la marca que llevas en la tuya."]},
	{"title": "Marca de la crecida", "road": [2, 396.0, 7.5], "text": [
		"«Primer invierno sin Corazón: el agua, por el tobillo. Segundo: por la mesa. Tercero: nos vamos a la ciudad. Dejamos las camas hechas.»"]},
	{"title": "Los que nos quedamos", "road": [2, 472.0, -6.8], "text": [
		"«La ciudad está llena y aquí nacieron mis hijos. Hemos puesto las casas sobre patas, como las garzas. Si el agua sube otro palmo, les pondremos otro palmo.»",
		"Más abajo, en letra de niño: «Mi cama se fue flotando. Cada tarde pasa a verme.»"]},
	{"title": "Bajo el Gran Mangle", "road": [2, 492.0, 8.0], "text": [
		"«No lo plantó nadie. Nació la noche en que se paró el Corazón, y en un invierno ya daba sombra a la torre. Sujeta lo que puede: si lo cortan, el camino va detrás.»"]},
	{"title": "La campana", "road": [2, 566.0, 7.5], "text": [
		"«Tocó una hora entera para avisar de la crecida. El campanero no bajó. Todavía toca cuando alguien va a perderse; si la oyes, vuelve al camino.»"]},
	{"title": "El sauce de los nombres", "at": Vector2(-604.0, -112.0), "text": [
		"«Un farolillo por cada vecino que no llegó a la ciudad. Los colgamos nosotros. Quien los enciende cada noche, no lo sabemos.»",
		"Hay uno más pequeño que los demás. El papel dice: «Liria».", ]},
	{"title": "La que sostenía el suelo", "road": [2, 682.0, 7.0], "text": [
		"«Dormía debajo del pueblo desde antes de que hubiera pueblo, y las raíces la arropaban. Sin raíces se despertó, y tuvo frío, y se volvió a dormir de otra manera.»",
		"«El suelo no se hundió por el agua. Se hundió porque ella ya no estaba.»"]},
	{"title": "El Barquero", "road": [2, 796.0, 7.0], "text": [
		"«Lleva a la otra orilla a quien lo espera en el muelle. No pide moneda: pide que le digas un nombre, y que lo digas bien.»",
		"«Al rey no lo quiso llevar. Tres noches esperó aquí, con la corona en la mano, y no supo decir el de su hija sin llorar.»"]},
	{"title": "Los que velan", "road": [3, 372.0, 9.5], "text": [
		"«Antes el micelio los recogía y soñaban con el bosque. Ahora se despiertan y no saben por qué tienen frío. Si puedes, no los odies.»"]},
	{"title": "La orden del rey", "road": [4, 236.0, 8.0], "text": [
		"«Por orden de la corona, que arda hasta que no quede invierno.»",
		"Debajo, con otra letra: «Y ardió. Y sigue siendo invierno.»"]},
]
## Lo que se pone el personaje.
## La lógica (mochila, equipar, guardado) está en scripts/equipment.gd.

## Huecos de equipo, en el orden en que salen en la pantalla del personaje. «side» dice en
## qué lado del personaje van: a la izquierda, a la derecha o debajo.
const GEAR_SLOTS := {
	"cabeza": {"name": "Cabeza", "side": "left"},
	"collar": {"name": "Collar", "side": "left"},
	"espalda": {"name": "Capa / alas", "side": "left"},
	"armadura": {"name": "Armadura", "side": "right"},
	"arma": {"name": "Arma", "side": "bottom"},
	"anillo": {"name": "Anillo", "side": "right"},
	"abalorio": {"name": "Abalorio", "side": "right"},
}

## Rarezas, de menos a más rara.
const RARITIES := {
	"comun": {"name": "Común", "color": Color("c9c3d6")},
	"poco_comun": {"name": "Poco común", "color": Color("7be07a")},
	"rara": {"name": "Rara", "color": Color("5aa9ff")},
	"epica": {"name": "Épica", "color": Color("c77dff")},
	"legendaria": {"name": "Legendaria", "color": Color("ffb347")},
}

## Estadísticas del personaje. Con cuánto se empieza y lo que suben depende de la clase (CLASSES). «percent»: se enseña con %;
## «extra»: es lo que se suma a lo normal, y va con su signo. Ataque y Crítico deciden el daño que se hace (Game.attack_damage); Defensa, el que se recibe
## (Game.damage_taken).
const STATS := {
	"vida": {"name": "Vida", "group": "Combate"},
	"ataque": {"name": "Ataque", "group": "Combate"},
	"defensa": {"name": "Defensa", "group": "Combate"},
	"critico": {"name": "Crítico", "group": "Combate", "percent": true},
	"velocidad": {"name": "Velocidad", "group": "Movimiento", "percent": true, "extra": true},
}

## Defenderse. Bloquear con la espada («block»): parte del daño que pasa, y de un golpe fuerte; por delante, hasta qué lado para (coseno del ángulo);
## y a qué velocidad se anda. «parry»: los primeros segundos del bloqueo paran el golpe del todo y hacen tambalearse al que
## pega; y lo que hay que esperar desde el anterior para que vuelva a contar. «dodge»: rapidez del paso (m/s), segundos en los
## que no le dan, y cada cuánto se puede.
const DEFENSE := {
	"block": {"pass": 0.2, "heavy": 0.5, "front": 0.2, "slow": 0.45},
	"parry": {"time": 0.28, "again": 0.7},
	"dodge": {"speed": 10.0, "safe": 0.32, "every": 0.75},
}

## Ataques por arma (campo «model» del objeto). «mult»: parte del Ataque que quitan; «slow»: a qué velocidad se anda
## mientras tanto. Espada: un valor por tajo, con
## lo fuerte que empuja (hacia dónde, en SwordMoves) y lo que se quedan clavados los dos al dar («bite», s). Arco: de poco tensado a tensado del todo.
## Varita: del rayo de un toque al cargado, que estalla con ese alcance («reach», m); «range», hasta dónde llega el rayo (m);
## «charge», segundos hasta cargarlo.
const ATTACKS := {
	"espada": {"slow": 0.3, "swings": [
		{"mult": 1.0, "force": 1.35, "bite": 0.06}, {"mult": 1.0, "force": 1.35, "bite": 0.06}, {"mult": 1.8, "force": 2.4, "bite": 0.11}]},
	"arco": {"slow": 0.45, "mult": Vector2(0.7, 2.3), "speed": Vector2(15.0, 30.0), "min_pull": 0.35},
	"varita": {"slow": 0.45, "mult": Vector2(1.0, 2.6), "range": 24.0, "charge": 0.9, "reach": 1.7},
}
## Rangos del rayo de la varita, del primero al último. Cómo se ve cada uno, en MagicBolt.RANKS.
const BOLT_RANKS: Array[String] = ["Chispa", "Centella", "Relámpago", "Tormenta", "Ira del cielo"]
## Los poderes de cada clase («class»), por el nivel con el que se aprenden: ocho cada una, a los mismos niveles, y el arquero uno
## más, la flecha venenosa. Cómo se ven y qué hacen,
## en scripts/world: los del guerrero en sword_powers.gd, los del arquero en bow_powers.gd y los del hechicero en spells.gd.
## - «cost»: energía; «every»: segundos hasta poder repetirlo; «mult»: veces el Ataque que quita.
## - «how»: cómo se apunta. «mira», a donde se apunta; «suelo», se mantiene la tecla para poner el círculo y sale al soltarla;
##   «propio», alrededor de quien lo lanza.
## - «range», hasta dónde llega (m); «reach», el radio de lo que abarca (m); «time», lo que dura (s); «tick», cada cuánto hiere (s).
## - «move»: el gesto (SwordMoves.POWERS o WandMoves; con el arco, siempre «tensar»); "" = sale al momento, sin gesto. «force»: lo que
##   empuja (1.5 o más hace tambalearse y rompe los bloqueos).
## - «boost» y «crit»: lo que suben el daño (parte) y el crítico (puntos) mientras dura («time»). «heal»: vida que devuelve cada enemigo, en
##   parte de la del jugador.
## - «poison»: el veneno que deja: «mult» por dosis cada «tick» (s), durante «time» (s); hasta «doses» dosis.
## - «school» y «color»: de qué es. «icon»: su emblema en assets/textures/barra. «lore»: lo que cuenta el libro.
const SPELLS := {
	# --- Guerrero
	"sismo": {"class": "guerrero", "name": "Golpe sísmico", "icon": "sismo", "level": 1, "school": "Tierra", "color": Color("e8a860"), "how": "propio",
		"move": "machaque", "cost": 20.0, "every": 5.0, "mult": 1.7, "force": 1.8, "reach": 3.0, "ahead": 1.9,
		"text": "Descargas el espadón contra el suelo. La sacudida hiere a los que tengas delante y los hace tambalearse.",
		"lore": "La tierra también sabe devolver los golpes."},
	"grito": {"class": "guerrero", "name": "Grito de guerra", "icon": "grito", "level": 2, "school": "Coraje", "color": Color("ff6a4a"), "how": "propio",
		"move": "clamor", "cost": 25.0, "every": 20.0, "boost": 0.3, "time": 8.0, "reach": 6.0, "chill": {"pace": 0.7, "time": 3.0},
		"text": "Un rugido que te enciende: durante 8 segundos pegas un 30 % más fuerte. A los que lo oyen de cerca les tiemblan las piernas.",
		"lore": "No hace falta tener razón. Hace falta que se oiga."},
	"roble": {"class": "guerrero", "name": "Piel de roble", "icon": "roble", "level": 4, "school": "Corteza", "color": Color("d9b45c"), "how": "propio",
		"move": "clamor", "cost": 30.0, "every": 18.0, "mult": 1.0, "force": 1.8, "reach": 3.0, "ward": 0.35, "time": 8.0,
		"text": "Una corteza dorada para por ti los golpes hasta el 35 % de tu vida. Si la rompen, las astillas hieren a los que estén cerca.",
		"lore": "Mil inviernos de pie enseñan a encajar."},
	"embestida": {"class": "guerrero", "name": "Embestida", "icon": "embestida", "level": 6, "school": "Acero", "color": Color("ffd27a"), "how": "mira",
		"move": "estocada", "cost": 25.0, "every": 8.0, "mult": 1.6, "force": 1.8, "range": 7.0, "reach": 1.3,
		"text": "Te lanzas con la espada por delante, 7 metros hacia donde apuntas. Hieres y apartas a todos los que cruces, y mientras no te dan.",
		"lore": "El camino más corto suele tener a alguien en medio."},
	"torbellino": {"class": "guerrero", "name": "Torbellino", "icon": "torbellino", "level": 9, "school": "Viento", "color": Color("cfe6f2"), "how": "propio",
		"move": "girar", "cost": 40.0, "every": 14.0, "mult": 0.55, "force": 0.6, "reach": 2.9, "time": 2.1, "tick": 0.3,
		"text": "Giras con el espadón extendido durante 2 segundos y puedes andar mientras tanto. Hiere una y otra vez a los que tengas alrededor.",
		"lore": "Lo difícil no es empezar a dar vueltas."},
	"onda": {"class": "guerrero", "name": "Media luna", "icon": "onda", "level": 12, "school": "Acero", "color": Color("a8ecff"), "how": "mira",
		"move": "segar", "cost": 30.0, "every": 7.0, "mult": 1.7, "force": 1.2, "range": 16.0, "reach": 1.5, "speed": 19.0,
		"text": "Un tajo tan rápido que sigue solo: una media luna de aire que atraviesa a todos los que haya en su camino.",
		"lore": "Se oye después de haber pasado."},
	"reto": {"class": "guerrero", "name": "Desafío", "icon": "reto", "level": 15, "school": "Coraje", "color": Color("ff4f3a"), "how": "propio",
		"move": "clamor", "cost": 40.0, "every": 20.0, "mult": 0.6, "force": 0.2, "reach": 9.0, "gap": 1.7, "heal": 0.08, "chill": {"pace": 0.5, "time": 4.0},
		"text": "Llamas a todos a la vez y los arrastras hasta tu espada, lentos y aturdidos. Recuperas un 8 % de tu vida por cada uno que acuda.",
		"lore": "Uno contra uno es de cobardes. De los otros."},
	"montana": {"class": "guerrero", "name": "Ira de la montaña", "icon": "montana", "level": 19, "school": "Tierra", "color": Color("ffb050"), "how": "propio",
		"move": "machaque", "cost": 70.0, "every": 30.0, "mult": 1.9, "force": 1.9, "reach": 8.5, "waves": 3, "time": 1.2,
		"text": "Clavas la espada y la roca despierta: tres anillos de piedra que brotan a tu alrededor, cada uno más ancho que el anterior.",
		"lore": "Antes de ser bosque, esto fue montaña. Y no lo ha olvidado."},
	# --- Arquero
	"perforante": {"class": "arquero", "name": "Flecha perforante", "icon": "perforante", "level": 1, "school": "Caza", "color": Color("ffe08a"), "how": "mira",
		"move": "tensar", "cost": 20.0, "every": 4.0, "mult": 2.9, "force": 1.6, "range": 30.0, "reach": 0.5, "speed": 38.0,
		"text": "Una flecha que no se para en nadie: atraviesa a todos los que haya en línea y rompe cualquier bloqueo.",
		"lore": "Apunta al segundo. El primero solo está en medio."},
	"helada": {"class": "arquero", "name": "Flecha de escarcha", "icon": "helada", "level": 2, "school": "Hielo", "color": Color("8fdcff"), "how": "mira",
		"move": "tensar", "cost": 25.0, "every": 9.0, "mult": 1.4, "force": 0.9, "range": 28.0, "reach": 2.6, "speed": 30.0,
		"chill": {"pace": 0.4, "time": 4.0},
		"text": "Donde da brota el hielo. Hiere a los que pille y los deja lentos 4 segundos, también al atacar.",
		"lore": "Quien corre detrás de ti también tiene pies."},
	"veneno": {"class": "arquero", "name": "Flecha venenosa", "icon": "veneno", "level": 3, "school": "Veneno", "color": Color("8fe04a"), "how": "mira",
		"move": "tensar", "cost": 18.0, "every": 3.5, "mult": 0.9, "force": 0.6, "range": 30.0, "speed": 32.0,
		"poison": {"mult": 0.15, "tick": 0.8, "time": 8.0, "doses": 3},
		"text": "Envenena 8 segundos. Cada flecha más suma otra dosis, hasta tres, y el veneno vuelve a empezar. Si la paran con el arma, no envenena.",
		"lore": "El sombrero más bonito del bosque es el que nadie se lleva a la boca."},
	"corzo": {"class": "arquero", "name": "Salto del corzo", "icon": "corzo", "level": 4, "school": "Bosque", "color": Color("9be36a"), "how": "propio",
		"move": "", "cost": 25.0, "every": 10.0, "mult": 0.3, "force": 0.2, "reach": 3.0, "leap": 6.0, "time": 3.0, "tick": 0.5, "root": 2.0, "leech": 0.0,
		"text": "Saltas 6 metros hacia atrás sin que te den. Donde estabas brotan zarzas que atrapan a quien te seguía.",
		"lore": "El corzo no huye. Elige dónde estar."},
	"abanico": {"class": "arquero", "name": "Abanico de flechas", "icon": "abanico", "level": 6, "school": "Caza", "color": Color("ffc46a"), "how": "mira",
		"move": "tensar", "cost": 30.0, "every": 7.0, "mult": 1.2, "force": 1.0, "range": 16.0, "reach": 0.4, "speed": 28.0, "arrows": 5, "spread": 38.0,
		"text": "Cinco flechas de una vez, abiertas en abanico. De cerca, varias pueden dar al mismo.",
		"lore": "Contar los blancos es de quien tiene pocas flechas."},
	"halcon": {"class": "arquero", "name": "Ojo del halcón", "icon": "halcon", "level": 9, "school": "Caza", "color": Color("ffd24a"), "how": "propio",
		"move": "", "cost": 30.0, "every": 22.0, "crit": 35.0, "boost": 0.1, "time": 8.0,
		"text": "Durante 8 segundos ves dónde duele: tus críticos salen un 35 % más de las veces y pegas un 10 % más fuerte.",
		"lore": "Desde arriba todos tienen un hueco en la armadura."},
	"ascua": {"class": "arquero", "name": "Flecha de brasa", "icon": "ascua", "level": 12, "school": "Fuego", "color": Color("ff8a3c"), "how": "mira",
		"move": "tensar", "cost": 35.0, "every": 9.0, "mult": 2.0, "force": 1.7, "range": 30.0, "reach": 3.2, "speed": 32.0,
		"burn": {"mult": 0.25, "tick": 0.5, "time": 3.0},
		"text": "Estalla donde da. Hiere a todos los que haya cerca y los deja ardiendo 3 segundos.",
		"lore": "La punta lleva un trocito de la hoguera de anoche."},
	"zarzal": {"class": "arquero", "name": "Zarzal", "icon": "zarzal", "level": 15, "school": "Bosque", "color": Color("7ccf5a"), "how": "suelo",
		"move": "tensar", "cost": 45.0, "every": 16.0, "mult": 0.45, "force": 0.2, "range": 22.0, "reach": 4.2, "time": 5.0, "tick": 0.5, "root": 2.5, "leech": 0.0,
		"text": "Una flecha con semilla: donde señales crece un zarzal que atrapa a los enemigos y los hiere mientras sigan dentro.",
		"lore": "El bosque crece deprisa cuando se lo piden bien."},
	"lluvia": {"class": "arquero", "name": "Lluvia de flechas", "icon": "lluvia", "level": 19, "school": "Cielo", "color": Color("ffe9b0"), "how": "suelo",
		"move": "tensar", "cost": 75.0, "every": 30.0, "mult": 0.85, "force": 0.8, "range": 26.0, "reach": 5.5, "arrows": 30, "time": 3.0, "blast": 1.3,
		"text": "Disparas al cielo y el cielo contesta: treinta flechas caen durante 3 segundos sobre la zona que señales.",
		"lore": "Nadie mira hacia arriba hasta que es tarde."},
	# --- Hechicero
	"brasa": {"class": "hechicero", "name": "Orbe de brasa", "icon": "brasa", "level": 1, "school": "Fuego", "color": Color("ff8a3c"), "how": "mira", "move": "hechizo4",
		"cost": 20.0, "every": 4.0, "mult": 1.7, "force": 1.6, "range": 26.0, "reach": 2.8, "speed": 19.0,
		"burn": {"mult": 0.2, "tick": 0.5, "time": 3.0},
		"text": "Lanza un orbe que estalla al chocar. Hiere a todos los que pille y los deja ardiendo 3 segundos.",
		"lore": "Un ascua del primer invierno, que nunca se dejó apagar."},
	"escarcha": {"class": "hechicero", "name": "Nova de escarcha", "icon": "escarcha", "level": 2, "school": "Hielo", "color": Color("8fdcff"), "how": "propio", "move": "invocar",
		"cost": 30.0, "every": 10.0, "mult": 1.2, "force": 1.0, "reach": 5.0,
		"chill": {"pace": 0.4, "time": 4.0},
		"text": "El hielo brota a tu alrededor. Hiere a los que te rodean y los deja lentos 4 segundos, también al atacar.",
		"lore": "El bosque recuerda el frío, y a veces lo presta."},
	"egida": {"class": "hechicero", "name": "Égida lunar", "icon": "egida", "level": 4, "school": "Luz", "color": Color("a9c8ff"), "how": "propio", "move": "alzar",
		"cost": 35.0, "every": 18.0, "mult": 1.0, "force": 1.8, "reach": 3.4, "ward": 0.35, "time": 8.0,
		"text": "Una esfera de luz para por ti los golpes hasta el 35 % de tu vida. Si la rompen, estalla y echa atrás a los que estén cerca.",
		"lore": "Media luna en la mano, la otra media en el cielo."},
	"cadena": {"class": "hechicero", "name": "Cadena de centellas", "icon": "cadena", "level": 6, "school": "Rayo", "color": Color("5fd0ff"), "how": "mira", "move": "hechizo2",
		"cost": 35.0, "every": 8.0, "mult": 1.6, "force": 0.9, "range": 22.0, "reach": 7.0, "jumps": 5, "fade": 0.85,
		"text": "Un rayo que salta de un enemigo a otro, hasta cinco. Cada salto quita un poco menos.",
		"lore": "A la centella le gusta la compañía."},
	"raices": {"class": "hechicero", "name": "Abrazo del micelio", "icon": "raices", "level": 9, "school": "Micelio", "color": Color("9be36a"), "how": "suelo", "move": "hechizo3",
		"cost": 45.0, "every": 15.0, "mult": 0.35, "force": 0.2, "range": 16.0, "reach": 3.8, "time": 5.0, "tick": 0.5, "root": 2.5, "leech": 0.3,
		"text": "Raíces que brotan donde señales: atrapan a los enemigos, los hieren mientras sigan dentro y te devuelven parte de esa vida.",
		"lore": "Todo lo que cae al suelo del bosque acaba siendo bosque."},
	"paso": {"class": "hechicero", "name": "Paso de luz", "icon": "paso", "level": 12, "school": "Luz", "color": Color("ffe9a0"), "how": "propio", "move": "",
		"cost": 25.0, "every": 7.0, "mult": 1.0, "force": 1.0, "range": 8.0, "reach": 2.4,
		"text": "Apareces 8 metros más allá, hacia donde vayas, aunque haya enemigos en medio. Donde estabas queda un fogonazo que hiere.",
		"lore": "No es correr deprisa. Es que el camino se encoja."},
	"vortice": {"class": "hechicero", "name": "Vórtice umbrío", "icon": "vortice", "level": 15, "school": "Sombra", "color": Color("b57aff"), "how": "suelo", "move": "hechizo4",
		"cost": 55.0, "every": 20.0, "mult": 0.3, "last": 2.2, "force": 1.9, "range": 18.0, "reach": 6.0, "time": 3.0, "tick": 0.4, "pull": 5.5,
		"text": "Abre un vacío que arrastra a los enemigos hacia el centro y los hiere. A los 3 segundos se cierra de golpe.",
		"lore": "Hay huecos entre las raíces a los que nadie se asoma dos veces."},
	"estrellas": {"class": "hechicero", "name": "Lluvia de estrellas", "icon": "estrellas", "level": 19, "school": "Cielo", "color": Color("ffb4f0"), "how": "suelo", "move": "invocar",
		"cost": 80.0, "every": 32.0, "mult": 1.5, "force": 1.6, "range": 22.0, "reach": 6.0, "count": 12, "time": 3.2, "blast": 2.4,
		"text": "Doce estrellas caen sobre la zona que señales, una detrás de otra. Cada una estalla donde da.",
		"lore": "El cielo también suelta sus frutos cuando están maduros."},
}

## Lo que multiplican los críticos, y lo que varía cada golpe hacia arriba y hacia abajo.
const CRIT_MULT := 2.0
const DAMAGE_SPREAD := 0.15
## Cada punto de Defensa cuenta como un 4 % más de vida: con 25, los golpes quitan la mitad.
const DEFENSE_SCALE := 4.0

# --- Barra de habilidades ----------------------------------------------------------------

## Los movimientos, que con los poderes (SPELLS) es lo que se puede poner en la barra; cuáles tiene cada clase y con qué empieza la barra, en
## CLASSES. Lo que ponga el jugador va en Game.skill_bar. «icon»: su dibujo en assets/textures/barra ("" = el arma que se lleva); «key»: con qué otras
## teclas se hace. Lo que hace cada una está en World._use_skill, y cuándo se puede, en Player.skill_state.
const SKILLS := {
	"ataque": {"name": "Atacar", "icon": "", "key": "clic izquierdo o J", "text": "Golpea o dispara con tu arma. Mantén para tensar el arco, cargar la varita o encadenar tajos."},
	"bloqueo": {"name": "Bloquear", "icon": "bloqueo", "key": "V", "text": "Mantén para parar los golpes con la espada. Justo a tiempo, los paras del todo."},
	"esquiva": {"name": "Esquivar", "icon": "esquiva", "key": "Mayús", "text": "Un paso rápido hacia donde vas. Mientras dura, no te dan."},
	"salto": {"name": "Saltar", "icon": "salto", "key": "Espacio", "text": "Salta. En el aire también se puede atacar."},
	"arma": {"name": "Sacar o guardar el arma", "icon": "arma", "key": "X", "text": "Desenvaina, o deja el arma a la espalda."},
}
## Los accesos de las alas, de izquierda a derecha, y en cuál van. Los que no están «ready» salen apagados. Lo que abre cada uno
## está en Hud.open_system.
const SYSTEMS := {
	"inventario": {"name": "Inventario", "side": "left", "ready": true, "key": "", "text": "Lo que llevas en la mochila."},
	"personaje": {"name": "Personaje", "side": "left", "ready": true, "key": "Tecla C", "text": "Tu ficha entera: equipo, atributos y mochila."},
	"equipo": {"name": "Equipo", "side": "left", "ready": true, "key": "", "text": "Lo que llevas puesto y tus atributos."},
	"talentos": {"name": "Talentos", "side": "left", "ready": false, "key": "", "text": "Ramas para mejorar a tu personaje."},
	"menu": {"name": "Menú", "side": "left", "ready": true, "key": "Tecla Esc", "text": "La partida, las teclas y las opciones."},
	"hechizos": {"name": "Libro de poderes", "side": "right", "ready": true, "key": "Tecla H", "text": "Los poderes de tu clase, y lo que va en cada casilla de la barra."},
	"misiones": {"name": "Misiones", "side": "right", "ready": true, "key": "", "text": "Lo que tienes entre manos y lo que te darán."},
	"grupo": {"name": "Grupo", "side": "right", "ready": false, "key": "", "text": "Juntarte con otros para pelear."},
	"amigos": {"name": "Amigos", "side": "right", "ready": false, "key": "", "text": "La gente a la que conoces."},
	"opciones": {"name": "Configuración", "side": "right", "ready": true, "key": "", "text": "Sonido, imagen y cámara."},
}


## Una habilidad de la barra: de SKILLS o de SPELLS ({} si no existe).
static func skill(id: String) -> Dictionary:
	return SPELLS.get(id, SKILLS.get(id, {}))


# --- Niveles ---------------------------------------------------------------------------

## Nivel más alto (el de los enemigos del final). Lo que sube cada estadística con cada uno, en CLASSES.
const MAX_LEVEL := 25
## Experiencia. «next»: la que hace falta para pasar del 1 al 2, y lo que sube en cada nivel. «kill»: la que da un enemigo
## de nivel 0 y lo que sube por nivel (por «worth» del enemigo). Los que están más de «fair» niveles por debajo dan «low» veces menos.
const XP := {"next": Vector2(80.0, 40.0), "kill": Vector2(15.0, 5.0), "fair": 4, "low": 0.2}
## Cada cuántos niveles sube de rango el rayo de la varita.
const LEVELS_PER_BOLT := 5
## Lo que crecen la vida y el ataque de un enemigo por cada nivel, contando desde el 1.
const FOE_GROWTH := Vector2(0.2, 0.25)
## Lo que crecen la vida y el ataque que da un objeto por cada nivel suyo (el del enemigo que lo suelta). Lo demás no cambia.
const GEAR_GROWTH := 0.04
const GEAR_GROWS := ["vida", "ataque"]

# --- Contra quién se practica --------------------------------------------------------

## Muñeco de práctica: no se mueve ni ataca.
const DUMMY_POS := Vector3(-5.6, 0, 2.0)
## Rival humano, con espada: ataca al que se le acerca. «see»: a qué distancia empieza; «leash»: hasta dónde persigue,
## desde su sitio; «rest»: segundos entre ataques; «swings»: tajos seguidos; «windup»: a qué ritmo prepara el golpe
## (1 = como el jugador; menos da más tiempo para apartarse). «wits», cómo se defiende de cada tajo que le tiran: probabilidad
## de bloquearlo y de apartarse, lo que tarda en reaccionar (s, de mínimo a máximo) y lo que sigue cubierto después (s). El
## tajo fuerte le rompe el bloqueo.
const RIVAL_POS := Vector3(0, 0, -9.0)
const RIVAL := {
	"name": "Rival", "fallen": "al rival", "level": 1,
	"health": 140, "attack": 9, "crit": 5.0, "speed": 3.3,
	"see": 5.5, "leash": 11.0, "rest": Vector2(0.7, 1.6), "swings": Vector2i(1, 3), "windup": 0.38, "tempo": 0.85,
	"down_time": 4.0, "stagger": 0.6,
	"wits": {"block": 0.35, "dodge": 0.18, "react": Vector2(0.04, 0.12), "hold": 0.45},
}

## Todos los enemigos, con lo mismo que RIVAL y, si hace falta: «look», su aspecto (como el del personaje; «pelo_n» y «piel_n»,
## el número del color en HAIR_COLORS y SKIN_COLORS); «size», su tamaño; «might», lo que multiplica la fuerza de sus golpes (con
## 1.5 o más, un bloqueo solo para la mitad); y «weight», lo que cuesta moverlo con un tajo normal. «name» y «fallen»: cómo se
## llama, y a quién se ha derribado, para el aviso. «level»: de qué nivel son esos números (con otro, crecen: FOE_GROWTH); y
## «worth», las veces que vale su experiencia. «cloth»: de qué color se le tiñe la armadura. Su botín va en LOOT con el mismo
## nombre. «being»: si no es una persona, qué es (assets/models/enemigos). «weapon»: «arco» para los que pelean de lejos, con «keep»,
## entre qué distancias se queda (m), y «hold», lo que aguanta con el arco tensado, ya avisando, antes de fijar el tiro (s); «tone»:
## cuánto cambia su voz; «turn», lo deprisa que se gira.
const ENEMIES := {
	"rival": RIVAL,
	# Rápida y débil: encadena tajos flojos, casi sin aviso, y se aparta mucho.
	"salteadora": {
		"name": "Salteadora", "fallen": "a la salteadora", "level": 2, "worth": 0.8,
		"health": 75, "attack": 5, "crit": 10.0, "speed": 4.4,
		"see": 7.0, "leash": 13.0, "rest": Vector2(0.45, 1.0), "swings": Vector2i(2, 4), "windup": 0.55, "tempo": 1.2,
		"down_time": 12.0, "stagger": 0.75,
		"wits": {"block": 0.06, "dodge": 0.42, "react": Vector2(0.02, 0.08), "hold": 0.3},
		"look": {"cuerpo": "femenino", "constitucion": "normal", "pelo": "amazona", "pelo_n": 4, "piel_n": 0},
		"size": 0.94, "might": 0.7,
	},
	# Lento y fuerte: un solo golpe, que se ve venir, y que conviene esquivar o parar a tiempo.
	"bruto": {
		"name": "Bruto", "fallen": "al bruto", "level": 4, "worth": 1.6,
		"health": 260, "attack": 19, "crit": 5.0, "speed": 2.2,
		"see": 6.0, "leash": 11.0, "rest": Vector2(1.1, 2.0), "swings": Vector2i(1, 1), "windup": 0.24, "tempo": 0.72,
		"down_time": 12.0, "stagger": 0.45,
		"wits": {"block": 0.12, "dodge": 0.0, "react": Vector2(0.08, 0.16), "hold": 0.5},
		"look": {"cuerpo": "masculino", "constitucion": "grande", "pelo": "degradado", "barba": "larga", "pelo_n": 7, "piel_n": 5},
		"size": 1.17, "might": 1.7, "weight": 2.5,
	},
	# Bosque Viejo. Se cubre casi siempre: hay que romperle la guardia con el tajo fuerte, o pegarle cuando ataca.
	"vigia": {
		"name": "Vigía", "fallen": "al vigía", "level": 1, "worth": 1.1,
		"health": 135, "attack": 9, "crit": 5.0, "speed": 3.0,
		"see": 6.5, "leash": 12.0, "rest": Vector2(0.45, 0.9), "swings": Vector2i(2, 3), "windup": 0.4, "tempo": 0.95,
		"down_time": 25.0, "stagger": 0.9,
		"wits": {"block": 0.72, "dodge": 0.04, "react": Vector2(0.02, 0.08), "hold": 0.7},
		"look": {"cuerpo": "masculino", "constitucion": "normal", "pelo": "vikingo", "barba": "completa", "pelo_n": 1, "piel_n": 2},
		"cloth": Color(0.72, 0.80, 0.50),
	},
	# Ciénaga. Corre tanto como tú, te ve de lejos y es difícil acertarle; pero aguanta poco.
	"acechadora": {
		"name": "Acechadora", "fallen": "a la acechadora", "level": 1, "worth": 1.0,
		"health": 90, "attack": 7, "crit": 14.0, "speed": 4.9,
		"see": 9.0, "leash": 16.0, "rest": Vector2(0.4, 0.9), "swings": Vector2i(2, 3), "windup": 0.52, "tempo": 1.2,
		"down_time": 25.0, "stagger": 0.8,
		"wits": {"block": 0.0, "dodge": 0.5, "react": Vector2(0.02, 0.08), "hold": 0.3},
		"look": {"cuerpo": "femenino", "constitucion": "normal", "pelo": "trenza_lateral", "pelo_n": 2, "piel_n": 7, "orejas": "elfo",
			"cejas": "elfo", "marca": "leve", "marca_n": 0},
		"size": 0.97, "cloth": Color(0.45, 0.75, 0.68),
	},
	# Bosque de los Muertos. No se cubre ni se cansa: encadena tajos y casi no se tambalea.
	"caido": {
		"name": "Caído", "fallen": "al caído", "level": 1, "worth": 1.2,
		"health": 175, "attack": 9, "crit": 5.0, "speed": 2.7,
		"see": 6.5, "leash": 13.0, "rest": Vector2(0.3, 0.7), "swings": Vector2i(3, 5), "windup": 0.3, "tempo": 0.8,
		"down_time": 25.0, "stagger": 0.35,
		"wits": {"block": 0.0, "dodge": 0.0, "react": Vector2(0.08, 0.16), "hold": 0.3},
		"look": {"cuerpo": "masculino", "constitucion": "normal", "pelo": "calvo", "barba": "ninguna", "pelo_n": 8, "piel_n": 9,
			"ojos": "caidos", "marca": "extendida", "marca_n": 2},
		"weight": 1.6, "cloth": Color(0.55, 0.55, 0.95),
	},
	# Bosque de los Muertos. Un esqueleto: lento y torpe, pero dispara de lejos y no se aparta de nada.
	"arquero": {
		"name": "Arquero de Hueso", "fallen": "al arquero de hueso", "level": 1, "worth": 1.2,
		"being": "esqueleto", "weapon": "arco", "keep": Vector2(7.0, 12.0), "hold": Vector2(0.25, 0.6),
		"health": 105, "attack": 5.5, "crit": 8.0, "speed": 2.4, "turn": 4.0,
		"see": 13.0, "leash": 22.0, "rest": Vector2(0.5, 1.1), "swings": Vector2i(1, 1), "windup": 1.0, "tempo": 0.8,
		"down_time": 25.0, "stagger": 0.9,
		"wits": {"block": 0.0, "dodge": 0.0, "react": Vector2(0.03, 0.1), "hold": 0.3},
		"look": {"cuerpo": "masculino", "constitucion": "normal", "pelo": "calvo", "barba": "ninguna", "pelo_n": 8, "piel_n": 9},
		"weight": 0.8, "tone": 0.76,
	},
	# Tierra Quemada. Fuerte y rápido a la vez: sus golpes atraviesan medio bloqueo.
	"quemado": {
		"name": "Quemado", "fallen": "al quemado", "level": 1, "worth": 1.5,
		"health": 160, "attack": 10, "crit": 8.0, "speed": 3.9,
		"see": 8.0, "leash": 15.0, "rest": Vector2(0.5, 1.0), "swings": Vector2i(2, 4), "windup": 0.4, "tempo": 0.95,
		"down_time": 25.0, "stagger": 0.5,
		"wits": {"block": 0.12, "dodge": 0.18, "react": Vector2(0.03, 0.1), "hold": 0.4},
		"look": {"cuerpo": "masculino", "constitucion": "grande", "pelo": "mohicano", "barba": "corta", "pelo_n": 4, "piel_n": 6,
			"cicatriz": "ceja", "marca": "extendida", "marca_n": 3},
		"size": 1.07, "might": 1.5, "weight": 1.7, "cloth": Color(0.75, 0.28, 0.22),
	},
	# El jefe, al final del camino. «quake»: cada cuántos segundos golpea el suelo, lo que tarda (avisa con un círculo rojo),
	# hasta dónde llega y las veces que vale su ataque; se evita saliendo, saltando o esquivando. «rage»: con esa parte de la vida se
	# enfurece: va más deprisa, descansa menos y llama a otros.
	"rey": {
		"name": "Rey de Ceniza", "fallen": "al Rey de Ceniza", "level": 1, "worth": 8.0, "boss": true, "crown": true,
		"health": 420, "attack": 7, "crit": 5.0, "speed": 3.1,
		"see": 13.0, "leash": 26.0, "rest": Vector2(0.7, 1.3), "swings": Vector2i(2, 4), "windup": 0.34, "tempo": 0.85,
		"down_time": 90.0, "stagger": 0.25,
		"wits": {"block": 0.2, "dodge": 0.0, "react": Vector2(0.03, 0.1), "hold": 0.45},
		"quake": {"every": 8.0, "warn": 1.25, "reach": 4.6, "mult": 2.0},
		"rage": {"at": 0.5, "tempo": 1.2, "rest": 0.55, "call": "caido", "count": 2, "level": 8},
		"look": {"cuerpo": "masculino", "constitucion": "grande", "pelo": "bohemio", "barba": "mago", "pelo_n": 8, "piel_n": 6,
			"marca": "extendida", "marca_n": 3},
		"size": 1.36, "might": 1.8, "weight": 5.0, "cloth": Color(0.42, 0.20, 0.18),
	},
}
## Dónde está cada uno, camino a camino: quién, en qué brazo (Terrain.OUT), a cuántos metros del centro de la ciudad, a cuántos a la derecha
## del camino y de qué nivel. Los que van a menos
## de unos 8 m atacan juntos. Al entrar en una zona hay un rato sin nadie. Los que están lejos del camino guardan los sitios
## apartados (PLACES).
const ENEMY_SPOTS := [
	["salteadora", 1, 172.0, 1.0, 2], ["salteadora", 1, 186.0, 35.3, 4], ["salteadora", 1, 198.0, 38.2, 4],
	["salteadora", 1, 212.0, -1.0, 2], ["bruto", 1, 244.0, -1.0, 3], ["vigia", 1, 276.0, 0.0, 4], ["salteadora", 1, 296.0, -1.0, 5],
	["bruto", 1, 326.0, 1.0, 5], ["vigia", 1, 450.0, -1.0, 6], ["salteadora", 1, 490.0, 1.0, 6], ["vigia", 1, 516.0, -47.0, 8], ["bruto", 1, 531.0, -57.0, 8], ["vigia", 1, 537.0, 1.0, 7],
	["vigia", 1, 598.0, 0.0, 7], ["bruto", 1, 646.0, 1.0, 8],
	["vigia", 1, 694.0, -1.0, 9], ["salteadora", 1, 736.0, 1.5, 10], ["salteadora", 1, 740.0, -1.5, 9], ["vigia", 1, 814.0, 0.0, 10],
	["vigia", 1, 838.0, -2.0, 10], ["bruto", 1, 842.0, 1.5, 10],
	["salteadora", 2, 196.0, 1.0, 3], ["vigia", 2, 236.0, -1.0, 4], ["bruto", 2, 276.0, 1.0, 5], ["acechadora", 2, 434.0, 1.0, 11],
	["bruto", 2, 481.0, 0.0, 12], ["acechadora", 2, 529.0, -1.0, 12], ["vigia", 2, 577.0, 1.0, 13], ["acechadora", 2, 628.0, -1.0, 13],
	["acechadora", 2, 658.0, 73.0, 14], ["bruto", 2, 670.0, 73.0, 14], ["acechadora", 2, 689.0, 1.5, 14], ["acechadora", 2, 693.0, -1.5, 13],
	["bruto", 2, 739.0, 0.0, 15], ["acechadora", 2, 783.0, 1.0, 15], ["vigia", 2, 818.0, 0.0, 15], ["bruto", 2, 836.0, 0.5, 15],
	["vigia", 3, 196.0, 1.0, 3], ["salteadora", 3, 238.0, -1.0, 4], ["salteadora", 3, 278.0, 1.0, 5], ["caido", 3, 429.0, 1.0, 16],
	["caido", 3, 440.0, -59.0, 17], ["arquero", 3, 451.0, -71.0, 17], ["acechadora", 3, 500.0, -1.0, 17], ["caido", 3, 554.0, 0.0, 17],
	["caido", 3, 609.0, 1.5, 18], ["caido", 3, 613.0, -1.5, 18], ["arquero", 3, 651.0, 1.0, 18], ["bruto", 3, 695.0, 0.0, 19],
	["arquero", 3, 703.0, -1.5, 19], ["caido", 3, 741.0, -1.0, 19], ["caido", 3, 783.0, 1.0, 20], ["arquero", 3, 792.0, -1.0, 20],
	["bruto", 4, 196.0, 0.0, 3], ["vigia", 4, 238.0, 1.0, 4], ["salteadora", 4, 282.0, -1.0, 5], ["vigia", 4, 320.0, 1.0, 5],
	["quemado", 4, 470.0, 1.0, 21], ["caido", 4, 516.0, -1.0, 22], ["quemado", 4, 524.0, 60.0, 23], ["quemado", 4, 541.0, 66.0, 23],
	["quemado", 4, 567.0, 0.0, 22], ["quemado", 4, 605.0, 0.0, 23], ["arquero", 4, 613.0, 1.5, 23], ["bruto", 4, 653.0, 1.0, 24],
]
## El jefe, en la explanada del final del camino, y su nivel.
const BOSS := ["rey", Vector3(23.1, 0, 692.1), 25]

# --- Hogueras --------------------------------------------------------------------------

## Sitios donde descansar. La primera arde siempre; las demás, desde que se encienden. Al caer se despierta en la última en la
## que se descansó, y se puede ir de una encendida a otra. «at»: dónde (x y z); «clear»: metros sin árboles alrededor.
const CAMPFIRES := [
	{"name": "Patio de la Puerta Quemada", "at": Vector2(13.0, -4.0), "clear": 11.0},
	{"name": "Linde del Bosque Viejo", "at": Vector2(-28.4, -430.0), "clear": 4.5},
	{"name": "Orilla de la Ciénaga", "at": Vector2(-390.3, -56.2), "clear": 4.5},
	{"name": "Puerta de los Muertos", "at": Vector2(331.6, -181.8), "clear": 4.5},
	{"name": "Hoguera de los Quemados", "at": Vector2(-94.8, 347.7), "clear": 4.5},
	{"name": "Última hoguera", "at": Vector2(13.0, 639.6), "clear": 4.5},
]

# --- Monedas ---------------------------------------------------------------------------

## «kill»: las que da un enemigo de nivel 0 y las que suben por nivel (por su «worth»); «vary», cuánto cambian de una vez a otra;
## «mission»: por cada punto de experiencia de la misión.
const COINS := {"kill": Vector2(3.0, 1.0), "vary": 0.2, "mission": 0.25}
## El mercader. «count»: cuántas cosas trae; las cambia cuando se sube de nivel o se cumple una misión. «price»: lo que vale cada
## rareza a nivel 1, y «grow», lo que sube por nivel; «sell»: qué parte paga él. «chances»: desde cada nivel, las papeletas de
## cada rareza. «never»: lo que no vende. Las armas son siempre de la clase del jugador.
const SHOP := {
	"count": 8, "price": {"comun": 8, "poco_comun": 16, "rara": 30, "epica": 80, "legendaria": 220}, "grow": 0.12, "sell": 0.25,
	"chances": {1: {"comun": 5, "rara": 2}, 6: {"comun": 2, "rara": 6, "epica": 1}, 12: {"rara": 5, "epica": 4},
		18: {"rara": 2, "epica": 6, "legendaria": 1}},
	"never": ["espadon_rey", "arco_rey", "cetro_rey", "corona_rey", "espada_iniciado", "arco_iniciado", "varita_iniciado", "armadura_iniciado", "tunica_aprendiz", "rama_nudosa"],
}

# --- Personajes ------------------------------------------------------------------------

## Los que dan las misiones y cuentan la historia. «look» y «size», como los enemigos; «wears», lo que llevan puesto.
## «stands»: desde qué misión (por su número en MISSIONS) está en qué hoguera, y a qué distancia de ella (x y z). «idle»: lo que
## dice cuando no tiene nada que encargar, desde qué misión (manda la última que toque). {nombre} es el del jugador, y lo que va entre
## llaves como {arma} sale de su clase (Game.speak).
const PEOPLE := {
	"enebro": {
		"name": "Abuela Enebro", "shop": false, "size": 0.93,
		"look": {"cuerpo": "femenino", "constitucion": "normal", "pelo": "corona", "pelo_n": 8, "piel_n": 3},
		"wears": {"armadura": "tunica_musgo", "espalda": "capa_hojas"},
		"stands": [[0, 0, Vector2(-1.5, -1.5)]],
		"idle": [
			[0, ["Bajo la hierba hay un hilo blanco que lo une todo: el micelio. Por él se acuerda el bosque de cada uno de nosotros.",
				"Si caes ahí fuera, él te traerá de vuelta a la última hoguera en la que hayas descansado. Contigo ya lo ha hecho una vez."]],
			[4, ["El invierno en que murió su hija, el rey juró que nadie volvería a pasar frío. Y prendió fuego al Corazón de Raíz.",
				"Desde entonces arde todo por debajo, muy despacio. El bosque no se queja, pero yo lo oigo."]],
			[8, ["Los muertos no descansan porque el micelio, allí fuera, ya no puede recogerlos. No les guardes rencor."]],
			[13, ["¿Lo notas? El suelo está fresco otra vez. Hacía siete inviernos que no olía a tierra mojada.",
				"El rey se levantará, porque el fuego tarda en morir. Pero ahora hay quien guarde el camino."]],
		],
	},
	"fresno": {
		"name": "Fresno", "shop": false, "size": 1.05,
		"look": {"cuerpo": "masculino", "constitucion": "grande", "pelo": "guerrero", "barba": "larga", "pelo_n": 7, "piel_n": 2, "cicatriz": "ceja"},
		"wears": {"armadura": "armadura_iniciado", "arma": "espadon_vigia"},
		"stands": [[0, 0, Vector2(-2.6, 1.7)], [10, 4, Vector2(-1.4, -1.6)], [12, 5, Vector2(-1.7, -1.3)]],
		"idle": [
			[0, ["Serví al rey veinte años. Cuando empezó a arder el sur, dejé la capa colgada de un árbol y eché a andar.",
				"Practica con el muñeco si quieres. Ese, al menos, no se ríe."]],
			[4, ["Los brutos avisan siempre antes de pegar. Los que dan miedo son los que no avisan."]],
			[10, ["No iba a quedarme en la ciudad mientras tú venías hasta aquí."]],
			[13, ["Le vi la cara al caer. Parecía que por fin había entrado en calor."]],
		],
	},
	"tomillo": {
		"name": "Tomillo", "shop": true, "size": 0.97,
		"look": {"cuerpo": "masculino", "constitucion": "normal", "pelo": "bohemio", "barba": "corta", "pelo_n": 4, "piel_n": 1},
		"wears": {"armadura": "tunica_musgo", "cabeza": "gorro_hongo", "abalorio": "saquito_esporas"},
		"stands": [[0, 0, Vector2(1.0, -4.2)]],
		"idle": [
			[0, ["¡Pasa, pasa! Compro lo que te sobre y vendo lo que te falte. Cuando subas de nivel tendré cosas mejores."]],
			[13, ["¡Pero si es quien guarda el camino! Para ti, el mismo precio de siempre. Que uno tiene que comer."]],
		],
	},
	"zarza": {
		"name": "Zarza", "shop": false, "size": 0.98,
		"look": {"cuerpo": "femenino", "constitucion": "normal", "pelo": "trenza_lateral", "pelo_n": 2, "piel_n": 5},
		"wears": {"armadura": "armadura_iniciado", "espalda": "capa_hojas", "arma": "arco_vigia"},
		"stands": [[0, 1, Vector2(-1.7, -1.0)]],
		"idle": [
			[0, ["Cazaba en este bosque antes de que lo cerraran. No hagas ruido y apártate de las torres."]],
			[7, ["Desde que rompiste la guardia han vuelto los ciervos. Te debo una cena."]],
		],
	},
	"junco": {
		"name": "Junco", "shop": false, "size": 1.0,
		"look": {"cuerpo": "masculino", "constitucion": "normal", "pelo": "calvo", "barba": "larga", "pelo_n": 8, "piel_n": 4},
		"wears": {"armadura": "tunica_musgo", "collar": "colgante_bellota", "abalorio": "farolillo_luciernaga"},
		"stands": [[0, 2, Vector2(-1.6, -1.2)]],
		"idle": [
			[0, ["Antes llevaba gente de una orilla a otra. Ahora la barca está en el fondo y yo, casi."]],
			[8, ["Esta mañana he pescado algo. Tenía tres ojos, pero algo es algo."]],
		],
	},
	"vela": {
		"name": "Vela", "shop": false, "size": 0.95,
		"look": {"cuerpo": "femenino", "constitucion": "normal", "pelo": "lisa", "pelo_n": 2, "piel_n": 0},
		"wears": {"armadura": "tunica_musgo", "espalda": "capa_cuervo", "abalorio": "farolillo_luciernaga"},
		"stands": [[0, 3, Vector2(1.6, -1.3)]],
		"idle": [
			[0, ["Enciendo una vela por cada uno que se levanta. Ya casi no me quedan."]],
			[10, ["Esta noche solo he encendido una. Era por gusto."]],
		],
	},
}

# --- Misiones ---------------------------------------------------------------------------

## Una detrás de otra. «do»: «derribar» (a «who»; "" vale cualquiera), «evitar» (esquivar o parar a tiempo un golpe) o «llegar» (a la
## zona «zone»); «count»: cuántas veces; «xp» y «item»: lo que da al cumplirla (el objeto, del nivel que tenga el jugador).
## Si es un arma, se da la que hace pareja con ella para la clase del jugador (suited).
## «from»: quién la encarga (PEOPLE), y «say», lo que dice; las que no lo tienen empiezan solas al cumplir la anterior.
const MISSIONS := [
	{"name": "Primer duelo", "text": "Derriba al rival del patio", "do": "derribar", "who": "rival", "count": 1, "xp": 40,
		"from": "enebro", "say": [
			"Por fin abres los ojos, {nombre}. Te encontré junto a la Puerta Quemada, con la cara en la hierba y {arma} debajo.",
			"No recuerdas nada, ¿verdad? El bosque te ha traído de vuelta, y no lo hace con cualquiera.",
			"Las manos se acuerdan antes que la cabeza. Hay un espadachín en el patio que busca pelea: dásela, y vuelve de una pieza."]},
	{"name": "Buenos reflejos", "text": "Evita golpes en el último momento", "do": "evitar", "count": 3, "xp": 50, "item": "farolillo_luciernaga",
		"from": "fresno", "say": [
			"Te he visto pelear. Pegas bien, pero encajas mejor de lo que esquivas, y eso se paga.",
			"Apártate con Mayúsculas {parar}. Hazlo tres veces y hablamos."]},
	{"name": "Manos rápidas", "text": "Derriba salteadoras en el camino", "do": "derribar", "who": "salteadora", "count": 2, "xp": 80,
		"from": "tomillo", "say": [
			"¡Eh! Tú sabes usar eso, ¿no? Iba yo tan tranquilo por el camino y me han dejado sin mula y sin queso.",
			"Son salteadoras. Pegan flojo, pero muy seguido. Tumba a un par y te haré sitio en la tienda."]},
	{"name": "Cosa de brutos", "text": "Derriba a un bruto", "do": "derribar", "who": "bruto", "count": 1, "xp": 100, "item": "yelmo_corteza"},
	{"name": "Hacia el norte", "text": "Sigue el camino hasta el Bosque Viejo", "do": "llegar", "zone": 1, "count": 1, "xp": 120,
		"from": "enebro", "say": [
			"Siéntate un momento. Hace siete inviernos el rey prendió fuego al Corazón de Raíz, más allá de la Puerta Quemada, y todavía arde.",
			"Se está comiendo el bosque por debajo. Los que siguen con él se han vuelto ceniza, y los muertos ya no encuentran descanso.",
			"Alguien tiene que ir a apagarlo, pero hoy no pasarías de la primera brasa. Empieza por la puerta del norte: cruza la plaza del Árbol, sigue el camino hasta el Bosque Viejo y busca a Zarza junto al fuego.",
			"Y lee las estelas que encuentres. El micelio escribe en la piedra lo que no quiere olvidar."]},
	{"name": "Romper la guardia", "text": "Derriba vigías: {romper}", "do": "derribar", "who": "vigia", "count": 3, "xp": 300, "item": "espadon_vigia",
		"from": "zarza", "say": [
			"Alto ahí. ¿Te manda Enebro? Entonces te creo. No mucha gente sale por gusto.",
			"El rey dejó vigías en todo el bosque para que nadie pase. Se tapan bien: {guardia}.",
			"Quita de en medio a tres y podrás seguir."]},
	{"name": "Entre la niebla", "text": "Sal por la puerta del oeste y llega a la Ciénaga de la Niebla", "do": "llegar", "zone": 2, "count": 1, "xp": 300},
	{"name": "Ojos en el agua", "text": "Derriba acechadoras", "do": "derribar", "who": "acechadora", "count": 4, "xp": 650, "item": "capa_cuervo",
		"from": "junco", "say": [
			"Habla bajo. Aquí el agua escucha.",
			"Las acechadoras me hundieron la barca y se llevaron a mi hermano. Son rápidas y dan muchos tajos seguidos, así que no te quedes donde pisas.",
			"Si limpias la orilla, te doy una capa que ya no me abriga."]},
	{"name": "Donde nadie descansa", "text": "Sal por la puerta del este y llega al Bosque de los Muertos", "do": "llegar", "zone": 3, "count": 1, "xp": 500},
	{"name": "Descansad en paz", "text": "Derriba caídos", "do": "derribar", "who": "caido", "count": 5, "xp": 1100, "item": "collar_colmillos",
		"from": "vela", "say": [
			"Yo los enterré a todos. Me sé sus nombres. Y ahora cavan hacia arriba.",
			"El fuego del rey ha quemado los hilos que los recogían. No son malos: es que no pueden dormir.",
			"Acuéstalos tú. Con cinco habrá silencio esta noche.",
			"Es raro. Te miro y juraría que hay una lápida con tu cara. Será la luz."]},
	{"name": "El aire quema", "text": "Sal por la Puerta Quemada, al sur, y llega a la Tierra Quemada", "do": "llegar", "zone": 4, "count": 1, "xp": 800},
	{"name": "La guardia del rey", "text": "Derriba quemados", "do": "derribar", "who": "quemado", "count": 3, "xp": 1500, "item": "coraza_ceniza",
		"from": "fresno", "say": [
			"Llegas tarde. Llevo dos noches calentándome las manos en el sitio que más odio del mundo.",
			"Esos de ahí delante eran mis compañeros. Los quemados. No quisieron marcharse, y el fuego se les metió dentro.",
			"Yo no puedo levantar la espada contra ellos. Hazlo tú, y hazlo rápido."]},
	{"name": "El Rey de Ceniza", "text": "Vence al rey, al final del camino", "do": "derribar", "who": "rey", "count": 1, "xp": 2500, "item": "corona_rey",
		"from": "fresno", "say": [
			"Antes de que sigas tengo que contarte algo. Te conocí en cuanto te vi en el patio, y me callé.",
			"Eras de la guardia, {nombre}. La noche del fuego, solo tú te pusiste delante del rey y le dijiste que no. Te vi caer.",
			"El bosque ha tardado siete inviernos en devolverte. Ahora ya sabes para qué.",
			"Cuando el suelo se ponga rojo, salta o sal de ahí. Y dile de mi parte que ya puede descansar."]},
]
## La que queda al acabarlas todas, que se repite.
const LAST_MISSION := {"name": "Guardián del camino", "text": "Derriba enemigos", "do": "derribar", "who": "", "count": 12, "xp": 1000, "item": "yelmo_ceniza"}

## Botín que suelta cada enemigo al morir (LootDrop.spawn). «chance»: probabilidad de que suelte algo; «count»: cuántos
## objetos, de mínimo a máximo; «items»: qué puede tocar y con cuántas papeletas (los raros, con pocas). Las armas salen siempre de la
## clase del jugador: las de otra se cambian por la suya que hace pareja (suited).
const LOOT := {
	"rival": {"chance": 1.0, "count": Vector2i(1, 1), "items": {
		"saquito_esporas": 12, "anillo_raiz": 12, "colgante_bellota": 12,
		"yelmo_corteza": 12, "amuleto_lunar": 12, "coraza_quitina": 10, "farolillo_luciernaga": 12, "baston_micelio": 8,
		"alas_polilla": 4, "anillo_ambar": 4,
		"hoz_cristal": 2}},
	"salteadora": {"chance": 0.6, "count": Vector2i(1, 1), "items": {
		"saquito_esporas": 12, "anillo_raiz": 14, "colgante_bellota": 12, "amuleto_lunar": 10, "farolillo_luciernaga": 12,
		"alas_polilla": 4, "anillo_ambar": 5}},
	"bruto": {"chance": 1.0, "count": Vector2i(1, 2), "items": {
		"yelmo_corteza": 14, "coraza_quitina": 14, "baston_micelio": 10, "amuleto_lunar": 8, "alas_polilla": 5, "anillo_ambar": 5,
		"hoz_cristal": 5}},
	"vigia": {"chance": 0.8, "count": Vector2i(1, 1), "items": {
		"espadon_vigia": 14, "arco_vigia": 14, "yelmo_corteza": 12, "coraza_quitina": 12, "capa_cuervo": 12, "anillo_ambar": 5}},
	"acechadora": {"chance": 0.8, "count": Vector2i(1, 1), "items": {
		"arco_vigia": 10, "baston_micelio": 10, "capa_cuervo": 14, "farolillo_luciernaga": 12, "arco_sombra": 6, "varita_tormenta": 6,
		"alas_polilla": 8, "collar_colmillos": 6}},
	"caido": {"chance": 0.85, "count": Vector2i(1, 1), "items": {
		"espadon_vigia": 10, "amuleto_lunar": 12, "coraza_quitina": 10, "collar_colmillos": 8, "yelmo_ceniza": 8, "arco_sombra": 6,
		"varita_tormenta": 6, "espadon_ceniza": 6, "anillo_ambar": 8}},
	"arquero": {"chance": 0.85, "count": Vector2i(1, 1), "items": {
		"arco_sombra": 12, "arco_vigia": 12, "capa_cuervo": 12, "collar_colmillos": 10, "amuleto_lunar": 10, "anillo_ambar": 8,
		"alas_polilla": 6}},
	"quemado": {"chance": 1.0, "count": Vector2i(1, 1), "items": {
		"espadon_ceniza": 12, "yelmo_ceniza": 12, "coraza_ceniza": 12, "arco_sombra": 10, "varita_tormenta": 10, "collar_colmillos": 10,
		"anillo_ambar": 8, "hoz_cristal": 4}},
	"rey": {"chance": 1.0, "count": Vector2i(2, 2), "items": {"espadon_rey": 10, "hoz_cristal": 10, "coraza_ceniza": 6, "varita_tormenta": 6,
		"arco_sombra": 6}},
}

## Objetos de equipo. «stats»: lo que suma cada uno a nivel 1 (en % las que tienen «percent»); con más nivel, más (GEAR_GROWTH).
## «model»: .glb que se le pondrá al personaje cuando exista ("" = solo se ve en la
## pantalla del personaje). En las armas, además, dice de qué clase son («weapon» en CLASSES), y «set», con cuáles hacen pareja: hay una por
## clase, igual de buena.
const GEAR := {
	"gorro_hongo": {"name": "Gorro de hongo", "slot": "cabeza", "rarity": "comun",
		"stats": {"defensa": 2, "vida": 10}, "desc": "Blandito, pero aguanta algún golpe.", "model": ""},
	"yelmo_corteza": {"name": "Yelmo de corteza", "slot": "cabeza", "rarity": "rara",
		"stats": {"defensa": 6, "vida": 30}, "desc": "Tallado en la corteza de un roble milenario.", "model": ""},
	"colgante_bellota": {"name": "Colgante de bellota", "slot": "collar", "rarity": "comun",
		"stats": {"vida": 10}, "desc": "Huele a otoño y a buena suerte.", "model": ""},
	"amuleto_lunar": {"name": "Amuleto lunar", "slot": "collar", "rarity": "rara",
		"stats": {"vida": 25, "critico": 2}, "desc": "Brilla más cuanto más llena está la luna.", "model": ""},
	"capa_hojas": {"name": "Capa de hojas", "slot": "espalda", "rarity": "comun",
		"stats": {"velocidad": 4, "defensa": 1}, "desc": "Hojas cosidas con hilo de araña.", "model": ""},
	"alas_polilla": {"name": "Alas de polilla", "slot": "espalda", "rarity": "epica",
		"stats": {"velocidad": 15, "critico": 2}, "desc": "No vuelan, pero casi.", "model": ""},
	"armadura_iniciado": {"name": "Armadura de iniciado", "slot": "armadura", "rarity": "comun",
		"stats": {"defensa": 5, "vida": 10}, "desc": "Cuero curtido, rodilleras y buenas botas. Con esto se empieza.", "model": "armadura"},
	"tunica_aprendiz": {"name": "Túnica de aprendiz", "slot": "armadura", "rarity": "comun",
		"stats": {"defensa": 3, "vida": 20, "critico": 1}, "desc": "Teñida con arándanos. Con esto empieza quien estudia magia.", "model": "armadura"},
	"tunica_musgo": {"name": "Túnica de musgo", "slot": "armadura", "rarity": "comun",
		"stats": {"defensa": 4, "vida": 20}, "desc": "Abriga y se arregla sola con la lluvia.", "model": "armadura"},
	"coraza_quitina": {"name": "Coraza de quitina", "slot": "armadura", "rarity": "rara",
		"stats": {"defensa": 10, "vida": 50}, "desc": "Hecha con caparazones de escarabajo.", "model": "armadura"},
	"anillo_raiz": {"name": "Anillo de raíz", "slot": "anillo", "rarity": "comun",
		"stats": {"critico": 3}, "desc": "Una raíz fina que se enrosca en el dedo.", "model": ""},
	"anillo_ambar": {"name": "Anillo de ámbar", "slot": "anillo", "rarity": "epica",
		"stats": {"critico": 6, "ataque": 3}, "desc": "Guarda dentro una espora de otra era.", "model": ""},
	"saquito_esporas": {"name": "Saquito de hierbas", "slot": "abalorio", "rarity": "comun",
		"stats": {"vida": 8}, "desc": "Hierbas secas para las heridas.", "model": ""},
	"farolillo_luciernaga": {"name": "Farolillo de luciérnaga", "slot": "abalorio", "rarity": "rara",
		"stats": {"critico": 3, "vida": 15}, "desc": "Su luz descubre los puntos débiles.", "model": ""},
	"espada_iniciado": {"name": "Espadón de iniciado", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 5}, "desc": "A dos manos. Mellado, pero corta.", "model": "espada", "set": "iniciado"},
	"arco_iniciado": {"name": "Arco de iniciado", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 3, "critico": 3}, "desc": "Madera oscura y una cuerda recién encerada.", "model": "arco", "set": "iniciado"},
	"varita_iniciado": {"name": "Varita de iniciado", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 4}, "desc": "Raíz trenzada alrededor de un cristal verde.", "model": "varita", "set": "iniciado"},
	"rama_nudosa": {"name": "Rama nudosa", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 4}, "desc": "La encontraste en el patio. Sirve.", "model": "espada", "set": "iniciado"},
	"baston_micelio": {"name": "Bastón de micelio", "slot": "arma", "rarity": "rara",
		"stats": {"ataque": 9, "critico": 2}, "desc": "Hilos de hongo trenzados y endurecidos. Lanza rayos como una varita.", "model": "varita", "set": "vigia"},
	"hoz_cristal": {"name": "Hoja de cristal", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 16, "critico": 5, "velocidad": 5}, "desc": "Forjada en la Gruta de Cristal.", "model": "espada", "set": "cristal"},
	"arco_cristal": {"name": "Arco de cristal", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 14, "critico": 9, "velocidad": 5}, "desc": "Al tensarlo, canta.", "model": "arco", "set": "cristal"},
	"varita_cristal": {"name": "Varita de cristal", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 16, "critico": 5, "velocidad": 5}, "desc": "La luz entra por un lado y sale enfadada por el otro.", "model": "varita", "set": "cristal"},
	"espadon_vigia": {"name": "Espadón del vigía", "slot": "arma", "rarity": "rara",
		"stats": {"ataque": 9, "vida": 10}, "desc": "Lleva una muesca por cada noche de guardia.", "model": "espada", "set": "vigia"},
	"espadon_ceniza": {"name": "Espadón de ceniza", "slot": "arma", "rarity": "epica",
		"stats": {"ataque": 13, "critico": 3}, "desc": "Todavía está tibio.", "model": "espada", "set": "noche"},
	"arco_vigia": {"name": "Arco del vigía", "slot": "arma", "rarity": "rara",
		"stats": {"ataque": 7, "critico": 5}, "desc": "Tejo viejo. No falla quien sabe esperar.", "model": "arco", "set": "vigia"},
	"arco_sombra": {"name": "Arco de sombra", "slot": "arma", "rarity": "epica",
		"stats": {"ataque": 11, "critico": 8}, "desc": "La cuerda no hace ruido.", "model": "arco", "set": "noche"},
	"varita_tormenta": {"name": "Varita de tormenta", "slot": "arma", "rarity": "epica",
		"stats": {"ataque": 13, "critico": 3}, "desc": "Huele a lluvia antes de cada rayo.", "model": "varita", "set": "noche"},
	"capa_cuervo": {"name": "Capa de cuervo", "slot": "espalda", "rarity": "rara",
		"stats": {"velocidad": 8, "defensa": 3}, "desc": "Plumas negras que no se mojan.", "model": ""},
	"collar_colmillos": {"name": "Collar de colmillos", "slot": "collar", "rarity": "epica",
		"stats": {"vida": 40, "critico": 4}, "desc": "Mejor no preguntar de quién son.", "model": ""},
	"yelmo_ceniza": {"name": "Yelmo de ceniza", "slot": "cabeza", "rarity": "epica",
		"stats": {"defensa": 10, "vida": 50}, "desc": "El fuego ya no puede con él.", "model": ""},
	"espadon_rey": {"name": "Espadón del rey", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 18, "critico": 5, "vida": 20}, "desc": "Quien lo empuña ya no vuelve a tener frío.", "model": "espada", "set": "rey"},
	"arco_rey": {"name": "Arco del rey", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 16, "critico": 9, "vida": 20}, "desc": "Con él cazaba cuando aún había ciervos.", "model": "arco", "set": "rey"},
	"cetro_rey": {"name": "Cetro del rey", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 18, "critico": 5, "vida": 20}, "desc": "Dentro arde un trozo del Corazón de Raíz.", "model": "varita", "set": "rey"},
	"corona_rey": {"name": "Corona de ceniza", "slot": "cabeza", "rarity": "legendaria",
		"stats": {"defensa": 14, "vida": 90, "critico": 4}, "desc": "Pesa menos de lo que parece.", "model": ""},
	"coraza_ceniza": {"name": "Coraza de ceniza", "slot": "armadura", "rarity": "epica",
		"stats": {"defensa": 16, "vida": 80}, "desc": "Negra por fuera, caliente por dentro.", "model": "armadura"},
}
