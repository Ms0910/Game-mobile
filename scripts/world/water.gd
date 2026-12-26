class_name Water
extends RefCounted
## El agua del mapa, sea la que sea: el río, la laguna (River) y la ciénaga (Terrain.WATER). Dice a qué altura está y cuánto cubre.
## Quien quiera saber si algo se moja, flota o salpica pregunta aquí.
##
## `at` es el sitio de los pies: por encima del puente no hay agua, y por debajo sí.

## La zona que tiene el agua de la ciénaga.
const SWAMP := 2


## Altura del agua en ese sitio; si está seco, -INF.
static func level(at: Vector3) -> float:
	var bed := Terrain.floor_at(at)
	var river := River.at(at.x, at.z)
	if river.x < 1.0 and river.y > bed:
		return river.y
	if bed < Terrain.WATER and Terrain.share(at.x, at.z, SWAMP) > 0.3:
		return Terrain.WATER
	return -INF


## Lo que cubre (m); si está seco, 0.
static func depth(at: Vector3) -> float:
	var top := level(at)
	return top - Terrain.floor_at(at) if top > -INF else 0.0
