class_name GameData
extends RefCounted
## Definiciones estáticas del juego. Para equilibrar números, edita solo este archivo.
## Los diccionarios conservan el orden de inserción: ese es el orden en la interfaz.

const RESOURCES := {
	"esporas": {"name": "Esporas", "color": Color("8dffb0")},
	"musgo": {"name": "Musgo", "color": Color("7fd36b")},
	"piedra": {"name": "Piedra", "color": Color("b8b2c8")},
	"esencia": {"name": "Esencia", "color": Color("e9a8ff")},
}

const TAP_BASE := 1.0

## Hongos cultivados: generadores pasivos de esporas.
## "zone": zona que debe estar desbloqueada (accesible) para poder comprarlos.
const MUSHROOMS := {
	"champinon_lunar": {
		"name": "Champiñón lunar",
		"desc": "Brilla bajo la luna y suelta esporas sin descanso.",
		"base_cost": {"esporas": 10.0},
		"growth": 1.15,
		"production": 0.5,
		"zone": "claro",
	},
	"seta_cantera": {
		"name": "Seta de la cantera",
		"desc": "Crece entre las rocas y se alimenta de minerales.",
		"base_cost": {"esporas": 400.0, "piedra": 5.0},
		"growth": 1.17,
		"production": 6.0,
		"zone": "cantera",
	},
}

## Gólems: ayudantes. Recolectan ("gather") o purifican ("purify").
## Los que tienen "fabricates" no se asignan: siempre fabrican otro gólem.
## Desbloqueo: "unlock_zone" (zona purificada) o "unlock_upgrade" (mejora comprada).
const GOLEMS := {
	"musgo": {
		"name": "Gólem de musgo",
		"desc": "Pequeño y paciente. Recoge esporas y arranca musgo.",
		"base_cost": {"esporas": 30.0},
		"growth": 1.18,
		"gather": {"esporas": 1.0, "musgo": 0.25},
		"purify": 1.0,
	},
	"piedra": {
		"name": "Gólem de piedra",
		"desc": "Lento pero incansable. Extrae piedra y aplasta la Marchitez.",
		"base_cost": {"esporas": 400.0, "musgo": 30.0},
		"growth": 1.2,
		"gather": {"esporas": 3.0, "piedra": 0.3},
		"purify": 5.0,
		"unlock_zone": "claro",
	},
	"fungico": {
		"name": "Gólem fúngico",
		"desc": "Un gólem vivo que da forma a gólems de musgo con sus esporas.",
		"base_cost": {"esporas": 2000.0, "musgo": 80.0, "piedra": 40.0},
		"growth": 1.25,
		"gather": {},
		"purify": 0.0,
		"fabricates": "musgo",
		"fabricate_rate": 0.05,
		"unlock_upgrade": "ritual_raiz",
	},
}

## Zonas, en orden. Solo se purifica la primera que no esté completa.
const ZONES := [
	{
		"id": "claro",
		"name": "Claro Musgoso",
		"desc": "Un claro tranquilo donde el musgo aún resiste a la Marchitez.",
		"blight": 150.0,
		"reward": {"esencia": 5.0},
		"unlock_text": "Desbloquea la Cantera de los Susurros y el gólem de piedra.",
	},
	{
		"id": "cantera",
		"name": "Cantera de los Susurros",
		"desc": "Rocas antiguas que murmuran secretos. La Marchitez es espesa aquí.",
		"blight": 15000.0,
		"reward": {"esencia": 25.0},
		"unlock_text": "Desbloquea la mejora Micelio profundo. Más zonas en la próxima versión.",
	},
]

## Mejoras de la Herbolaria (compra única).
## Efectos: tap_mult, tap_percent, mushroom_mult, golem_gather_mult (con target),
## purify_mult, global_mult, unlock (sin efecto numérico).
const UPGRADES := {
	"dedos_verdes": {
		"name": "Dedos verdes",
		"desc": "Cada toque da el doble de esporas.",
		"cost": {"esporas": 50.0},
		"effect": {"type": "tap_mult", "value": 2.0},
	},
	"abono_luciernaga": {
		"name": "Abono de luciérnaga",
		"desc": "Los hongos cultivados producen el doble.",
		"cost": {"esporas": 300.0},
		"effect": {"type": "mushroom_mult", "value": 2.0},
	},
	"savia_vigorizante": {
		"name": "Savia vigorizante",
		"desc": "Los gólems de musgo recolectan el doble.",
		"cost": {"esporas": 800.0, "musgo": 40.0},
		"effect": {"type": "golem_gather_mult", "target": "musgo", "value": 2.0},
	},
	"runas_purificacion": {
		"name": "Runas de purificación",
		"desc": "Los gólems purifican el doble de rápido.",
		"cost": {"esporas": 1500.0, "esencia": 5.0},
		"effect": {"type": "purify_mult", "value": 2.0},
		"requires_zone": "claro",
	},
	"ritual_raiz": {
		"name": "Ritual de la Raíz",
		"desc": "Enseña a tu micelio a crear el gólem fúngico.",
		"cost": {"esporas": 2500.0, "musgo": 100.0, "piedra": 50.0},
		"effect": {"type": "unlock"},
		"requires_zone": "claro",
	},
	"toque_resonante": {
		"name": "Toque resonante",
		"desc": "Cada toque suma además el 5 % de tus esporas por segundo.",
		"cost": {"esporas": 10000.0},
		"effect": {"type": "tap_percent", "value": 0.05},
	},
	"martillos_piedra": {
		"name": "Martillos de piedra",
		"desc": "Los gólems de piedra recolectan el doble.",
		"cost": {"esporas": 20000.0, "piedra": 200.0},
		"effect": {"type": "golem_gather_mult", "target": "piedra", "value": 2.0},
		"requires_zone": "claro",
	},
	"micelio_profundo": {
		"name": "Micelio profundo",
		"desc": "Toda la producción aumenta un 50 %.",
		"cost": {"esporas": 100000.0, "esencia": 20.0},
		"effect": {"type": "global_mult", "value": 1.5},
		"requires_zone": "cantera",
	},
}


static func zone_index(zone_id: String) -> int:
	for i in ZONES.size():
		if ZONES[i]["id"] == zone_id:
			return i
	return -1


static func resource_name(resource_id: String) -> String:
	return RESOURCES.get(resource_id, {}).get("name", resource_id)
