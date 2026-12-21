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
const MIRROR_CAMERA_DISTANCE := 1.4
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
	"mono": "Moño", "sombra": "De tres días",
	"mago": "De mago"}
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


static func item_value(item_type: int) -> float:
	return ITEM_TYPES[item_type]["value"]


static func patch_size(patch_id: String) -> Vector2:
	var def: Dictionary = PATCHES[patch_id]
	return Vector2(def["cols"] * def["spacing"], def["rows"] * def["spacing"])
