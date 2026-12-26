class_name LineOfFire
extends RefCounted
## Qué encuentra primero algo que va recto: un blanco, un obstáculo o el suelo. Lo usan las flechas, el rayo, el orbe y la cadena, y
## los arqueros para saber si te ven. Un arma o un hechizo nuevo que dispare solo tiene que llamar a `first`.
##
## Los obstáculos los busca Godot (intersect_ray): para que algo pare los disparos basta con que su cuerpo esté en Layers.SHOTS. El
## suelo no tiene cuerpo, se le pregunta a Terrain; y a los blancos, a ellos (`nearest`), que cuentan por su eje y no por lo que chocan.

enum { NOTHING, TARGET, WALL, GROUND }


class Hit:
	## NOTHING, TARGET, WALL o GROUND.
	var what := NOTHING
	## Dónde, y a cuántos metros de la salida.
	var at := Vector3.ZERO
	var far := 0.0
	## Hacia dónde mira lo que ha parado el disparo.
	var normal := Vector3.UP
	var target: Node3D


## El primer obstáculo entre dos puntos, como lo da intersect_ray (vacío si no hay).
static func wall(who: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	return who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.SHOTS))


## Si no hay ningún obstáculo entre dos puntos. No mira el suelo.
static func is_clear(who: Node3D, from: Vector3, to: Vector3) -> bool:
	return wall(who, from, to).is_empty()


## Lo primero que hay desde `from` hacia `way`, hasta `far` metros. `who`: cualquiera del mundo. `foes`: el grupo de los blancos, y
## `wide`, a cuánto del eje de su cuerpo les da. `skin`: el radio del cuerpo, si tiene que dar en la superficie y no pasar hasta lo más
## cerca del eje. `above`: a qué altura cuenta como suelo. `behind`: desde dónde se miran los obstáculos, si no es desde la salida; con el
## cuerpo del que dispara, pegado a un tronco no lo atraviesa aunque el arma asome por dentro.
static func first(who: Node3D, from: Vector3, way: Vector3, far: float, foes: StringName, wide: float, skin := 0.0, above := 0.03,
		behind := Vector3.INF) -> Hit:
	var hit := Hit.new()
	hit.far = far
	var ground := Terrain.hit(from, way, far, above)
	if ground < far:
		hit.what = GROUND
		hit.far = ground
	var solid := wall(who, from if behind == Vector3.INF else behind, from + way * hit.far)
	if not solid.is_empty():
		hit.what = WALL
		hit.far = maxf((solid["position"] - from).dot(way), 0.0)
		hit.normal = solid["normal"]
	var end := from + way * hit.far
	for target: Node3D in who.get_tree().get_nodes_in_group(foes):
		if target.is_down():
			continue
		var near: Array = target.nearest(from, end)
		var off: float = near[1]
		if off > wide:
			continue
		var gone := maxf((near[2] - from).dot(way) - sqrt(maxf(skin * skin - off * off, 0.0)), 0.0)
		if gone > hit.far:
			continue
		# A lo ancho podría alcanzar a uno que está detrás del obstáculo.
		if hit.what == WALL and off > FighterCombat.RADIUS and not is_clear(who, from, near[0]):
			continue
		hit.what = TARGET
		hit.far = gone
		hit.target = target
	hit.at = from + way * hit.far
	if hit.what == GROUND:
		hit.normal = Terrain.normal(hit.at.x, hit.at.z)
	elif hit.what == TARGET:
		hit.normal = -way
	return hit
