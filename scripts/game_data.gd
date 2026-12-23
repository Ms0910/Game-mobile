class_name GameData
extends RefCounted
## Contenido y números del juego. Para equilibrar o mover cosas del mapa, edita solo este archivo.
## Coordenadas en metros sobre el suelo (x, 0, z). El norte es -z.

# --- Jugador ----------------------------------------------------------------

const PLAYER_SPAWN := Vector3(0.5, 0, 1.5)
const PLAYER_SPEED := 5.0
const PLAYER_CAPACITY := 8
const PLAYER_HARVEST_INTERVAL := 0.2
const DEPOSIT_INTERVAL := 0.07

# --- Tipos de espora que se cargan ------------------------------------------

const ITEM_TYPES := [
	{"name": "Espora verde", "value": 1.0, "color": Color("3ee07a")},
	{"name": "Espora azul", "value": 3.0, "color": Color("3a9cff")},
]

# --- Parcelas de hongos -------------------------------------------------------
## "requires": círculo rúnico que hay que completar para poder cosecharla.

const PATCHES := {
	"claro": {
		"name": "Hongos lunares",
		"center": Vector3(-4.5, 0, -2.5),
		"cols": 3,
		"rows": 4,
		"spacing": 1.0,
		"regrow": 6.0,
		"item": 0,
		"cap_color": Color("b04fd8"),
	},
	"bosquecillo": {
		"name": "Hongos de rocío",
		"center": Vector3(0, 0, -14.5),
		"cols": 4,
		"rows": 3,
		"spacing": 1.0,
		"regrow": 8.0,
		"item": 1,
		"cap_color": Color("3f7fd8"),
		"requires": "purificar",
	},
}

# --- Altar de esporas -------------------------------------------------------
## Recibe esporas, las transforma en esencia y la deja en un montón para recoger.

const ALTAR_POS := Vector3(3.2, 0, -4.2)
const ALTAR_DEPOSIT_OFFSET := Vector3(0, 0, 2.2)
const ALTAR_PILE_OFFSET := Vector3(2.4, 0, 0.6)
const ALTAR_PROCESS_TIME := 0.35

# --- Círculos rúnicos ---------------------------------------------------------
## Te paras encima y vas pagando esencia. Al completarlo se desbloquea algo.
## "requires": círculos que deben estar completos para que aparezca.
## "repeatable": se puede completar varias veces (el coste crece con "growth").

const PADS := {
	"herbolaria": {
		"name": "Herbolaria",
		"pos": Vector3(-1.5, 0, 5.0),
		"cost": 20.0,
		"requires": [],
		"message": "¡La Herbolaria abre sus puertas! Entra para comprar mejoras.",
	},
	"invocacion": {
		"name": "Invocar gólem",
		"pos": Vector3(3.5, 0, 5.0),
		"cost": 40.0,
		"growth": 1.7,
		"repeatable": true,
		"max": 6,
		"requires": ["herbolaria"],
		"message": "¡Un gólem de musgo despierta! Cosechará y llevará esporas por ti.",
	},
	"purificar": {
		"name": "Purificar el bosquecillo",
		"pos": Vector3(0, 0, -8.0),
		"cost": 150.0,
		"requires": ["herbolaria"],
		"message": "¡La Marchitez retrocede! Los hongos de rocío valen el triple.",
	},
	"gruta": {
		"name": "Gruta de Cristal",
		"pos": Vector3(0, 0, -19.5),
		"cost": 0.0,
		"coming_soon": true,
		"requires": ["purificar"],
	},
}

# --- Edificios y zonas -------------------------------------------------------

const HERBOLARIA_POS := Vector3(-5.0, 0, 6.0)
const SHOP_ZONE_OFFSET := Vector3(1.6, 0, -1.6)
const SHOP_ZONE_RADIUS := 1.1
const SUMMON_SPAWN := Vector3(3.5, 0, 6.5)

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

## Zona cubierta por la Marchitez hasta completar FOG_PAD (rectángulo en x/z).
const FOG_RECT := Rect2(-9.5, -21.5, 19.0, 12.3)
const FOG_PAD := "purificar"

## Límites del mapa.
const BOUNDS := Rect2(-9.5, -21.5, 19.0, 31.0)

# --- Gólems -----------------------------------------------------------------

const GOLEM_SPEED := 2.6
const GOLEM_CAPACITY := 4
const GOLEM_HARVEST_INTERVAL := 0.6
const GOLEM_DEPOSIT_INTERVAL := 0.15

# --- Mejoras de la Herbolaria (por niveles) -----------------------------------

const UPGRADES := {
	"capacidad": {
		"name": "Cesta de mimbre",
		"desc": "Llevas +2 esporas a la vez.",
		"cost": 15.0, "growth": 1.75, "max": 10,
	},
	"velocidad": {
		"name": "Botas de musgo",
		"desc": "Te mueves un 10 % más rápido.",
		"cost": 25.0, "growth": 1.7, "max": 8,
	},
	"crecimiento": {
		"name": "Abono de luciérnaga",
		"desc": "Los hongos vuelven a crecer un 12 % antes.",
		"cost": 35.0, "growth": 1.8, "max": 8,
	},
	"valor": {
		"name": "Runas del altar",
		"desc": "Cada espora da un 25 % más de esencia.",
		"cost": 60.0, "growth": 2.0, "max": 10,
	},
	"golem_capacidad": {
		"name": "Brazos de piedra",
		"desc": "Los gólems llevan +2 esporas.",
		"cost": 80.0, "growth": 1.8, "max": 8,
		"requires_golems": true,
	},
	"golem_velocidad": {
		"name": "Savia vigorizante",
		"desc": "Los gólems caminan un 15 % más rápido.",
		"cost": 80.0, "growth": 1.8, "max": 8,
		"requires_golems": true,
	},
}


# --- Equipo del personaje -----------------------------------------------------------
## Lo que se pone el personaje (no confundir con ITEM_TYPES, las esporas que se cargan).
## La lógica (mochila, equipar, guardado) está en scripts/equipment.gd.

## Huecos de equipo, en el orden en que salen en la pantalla del personaje. «side» dice en
## qué columna van, a la izquierda o a la derecha del personaje.
const GEAR_SLOTS := {
	"cabeza": {"name": "Cabeza", "side": "left"},
	"collar": {"name": "Collar", "side": "left"},
	"espalda": {"name": "Capa / alas", "side": "left"},
	"armadura": {"name": "Armadura", "side": "left"},
	"arma": {"name": "Arma", "side": "right"},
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

## Estadísticas del personaje. «base»: valor sin equipo ni mejoras. «percent»: se enseña
## con %. Las de «Bosque» ya cambian el juego (Game.carry_capacity, player_speed y
## value_mult); las de «Combate» se ven en la pantalla del personaje, listas para cuando
## haya combate.
const STATS := {
	"vida": {"name": "Vida", "group": "Combate", "base": 100},
	"ataque": {"name": "Ataque", "group": "Combate", "base": 5},
	"defensa": {"name": "Defensa", "group": "Combate", "base": 0},
	"critico": {"name": "Crítico", "group": "Combate", "base": 5, "percent": true},
	"carga": {"name": "Carga", "group": "Bosque", "base": PLAYER_CAPACITY},
	"velocidad": {"name": "Velocidad", "group": "Bosque", "base": 0, "percent": true},
	"esencia": {"name": "Esencia por espora", "group": "Bosque", "base": 0, "percent": true},
}

## Objetos de equipo. «stats»: lo que suma cada uno (en % las que tienen «percent»).
## «model»: .glb que se le pondrá al personaje cuando exista ("" = solo se ve en la
## pantalla del personaje).
const GEAR := {
	"gorro_hongo": {"name": "Gorro de hongo", "slot": "cabeza", "rarity": "comun",
		"stats": {"defensa": 2, "vida": 10}, "desc": "Blandito, pero aguanta algún golpe.", "model": ""},
	"yelmo_corteza": {"name": "Yelmo de corteza", "slot": "cabeza", "rarity": "rara",
		"stats": {"defensa": 6, "vida": 30}, "desc": "Tallado en la corteza de un roble milenario.", "model": ""},
	"colgante_bellota": {"name": "Colgante de bellota", "slot": "collar", "rarity": "comun",
		"stats": {"esencia": 5}, "desc": "Huele a otoño y a buena suerte.", "model": ""},
	"amuleto_lunar": {"name": "Amuleto lunar", "slot": "collar", "rarity": "rara",
		"stats": {"esencia": 12, "vida": 10}, "desc": "Brilla más cuanto más llena está la luna.", "model": ""},
	"capa_hojas": {"name": "Capa de hojas", "slot": "espalda", "rarity": "comun",
		"stats": {"velocidad": 4, "defensa": 1}, "desc": "Hojas cosidas con hilo de araña.", "model": ""},
	"alas_polilla": {"name": "Alas de polilla", "slot": "espalda", "rarity": "epica",
		"stats": {"velocidad": 15, "critico": 2}, "desc": "No vuelan, pero casi.", "model": ""},
	"armadura_iniciado": {"name": "Armadura de iniciado", "slot": "armadura", "rarity": "comun",
		"stats": {"defensa": 5, "vida": 10}, "desc": "Cuero curtido, rodilleras y buenas botas. Con esto se empieza.", "model": "armadura"},
	"tunica_musgo": {"name": "Túnica de musgo", "slot": "armadura", "rarity": "comun",
		"stats": {"defensa": 4, "vida": 20}, "desc": "Abriga y se arregla sola con la lluvia.", "model": ""},
	"coraza_quitina": {"name": "Coraza de quitina", "slot": "armadura", "rarity": "rara",
		"stats": {"defensa": 10, "vida": 50}, "desc": "Hecha con caparazones de escarabajo.", "model": ""},
	"anillo_raiz": {"name": "Anillo de raíz", "slot": "anillo", "rarity": "comun",
		"stats": {"critico": 3}, "desc": "Una raíz fina que se enrosca en el dedo.", "model": ""},
	"anillo_ambar": {"name": "Anillo de ámbar", "slot": "anillo", "rarity": "epica",
		"stats": {"critico": 6, "ataque": 3}, "desc": "Guarda dentro una espora de otra era.", "model": ""},
	"saquito_esporas": {"name": "Saquito de esporas", "slot": "abalorio", "rarity": "comun",
		"stats": {"carga": 1}, "desc": "Cabe una espora más. Solo una.", "model": ""},
	"farolillo_luciernaga": {"name": "Farolillo de luciérnaga", "slot": "abalorio", "rarity": "rara",
		"stats": {"carga": 2, "esencia": 5}, "desc": "Su luz hace que las esporas rindan más.", "model": ""},
	"espada_iniciado": {"name": "Espadón de iniciado", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 5}, "desc": "A dos manos. Mellado, pero corta.", "model": "espada"},
	"arco_iniciado": {"name": "Arco de iniciado", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 3, "critico": 3}, "desc": "Madera oscura y una cuerda recién encerada.", "model": "arco"},
	"varita_iniciado": {"name": "Varita de iniciado", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 3, "esencia": 3}, "desc": "Raíz trenzada alrededor de un cristal verde.", "model": "varita"},
	"rama_nudosa": {"name": "Rama nudosa", "slot": "arma", "rarity": "comun",
		"stats": {"ataque": 4}, "desc": "La encontraste en el claro. Sirve.", "model": ""},
	"baston_micelio": {"name": "Bastón de micelio", "slot": "arma", "rarity": "rara",
		"stats": {"ataque": 9, "critico": 2}, "desc": "Hilos de hongo trenzados y endurecidos.", "model": ""},
	"hoz_cristal": {"name": "Hoz de cristal", "slot": "arma", "rarity": "legendaria",
		"stats": {"ataque": 16, "critico": 5, "velocidad": 5}, "desc": "Forjada en la Gruta de Cristal.", "model": ""},
}

## Con lo que empieza una partida nueva: «equipped» ya puesto, «bag» en la mochila.
const STARTER_GEAR := {
	"equipped": ["espada_iniciado", "armadura_iniciado"],
	"bag": ["arco_iniciado", "varita_iniciado", "rama_nudosa", "tunica_musgo",
		"gorro_hongo", "colgante_bellota", "capa_hojas", "anillo_raiz", "saquito_esporas"],
}


static func item_value(item_type: int) -> float:
	return ITEM_TYPES[item_type]["value"]


static func patch_size(patch_id: String) -> Vector2:
	var def: Dictionary = PATCHES[patch_id]
	return Vector2(def["cols"] * def["spacing"], def["rows"] * def["spacing"])
