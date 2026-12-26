class_name BodyMotion
extends Node
## Cómo se mueve por el mapa un cuerpo que anda (CharacterBody3D): coge y pierde velocidad poco a poco, lo empujan, choca con lo que
## haya y pisa el suelo de Terrain. Lo llevan Player y Rival; cualquier otro que ande solo tiene que crearlo con `give` y llamar a `step`
## en cada fotograma.
## Si se mete en el agua va más despacio (`pace`) y, si sabe nadar (`swims`), flota donde no hace pie (`swimming`).
## `add_capsule` y `set_solid` valen también para los que no andan (el muñeco, la gente con la que se habla).

## Rapidez con la que coge y pierde velocidad al andar, y con la que entra un empujón: sin esto arranca y frena en seco.
const PICK_UP := 16.0
const SHOVE_RATE := 32.0
## Lo deprisa que se aparta de quien tiene encima al levantarse (m/s).
const MAKE_ROOM := 2.5
## Lo que cubre para que empiece a costar andar y para que cueste del todo (m), y a qué parte de su velocidad va entonces.
const WADE := Vector2(0.3, 1.2)
const WADE_PACE := 0.5
## Lo que cubre para ponerse a nadar, y para volver a hacer pie (m). Distintos, para que en el borde no dude.
const SWIM_FROM := 1.22
const SWIM_TO := 1.05
## Flotando, lo que quedan los pies por debajo del agua si estuviera de pie (m), y la rapidez con la que sale a flote.
const FLOAT := 1.4
const RISE := 7.0
## Lo deprisa que se hunde si no se mantiene a flote (m/s).
const SINK := 0.7
## Lo más deprisa que sube o baja quien sabe nadar, para no dar saltos donde el agua cae (m/s), y lo que tiene que hacer pie para dejar de nadar (s).
const DROP := 9.0
const FOOTING := 0.1

## Lo que se frena un empujón (m/s²).
var brake := 28.0
## Velocidad que lleva andando, la del empujón, que entra poco a poco hacia `push`, y lo que se aparta para no quedar encima
## (FighterCombat.keep_off).
var walk := Vector3.ZERO
var shove := Vector3.ZERO
var push := Vector3.ZERO
var keep := Vector3.ZERO
## Si sabe nadar, y si se mantiene a flote (sin sentido, no).
var swims := false
var floats := true
## Si no hace pie, a qué altura está el agua (-INF, en seco) y lo que cubre.
var swimming := false
var water := -INF
var deep := 0.0
var _body: CharacterBody3D
var _size := 1.0
var _footing := 0.0


## Se lo pone a `body`, con su cápsula y sus capas de luchador. `size`: su tamaño, 1 = una persona.
static func give(body: CharacterBody3D, size: float, push_brake: float) -> BodyMotion:
	var motion := BodyMotion.new()
	motion._body = body
	motion.brake = push_brake
	motion._size = size
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_capsule(body, 0.42 * size, 1.5 * size)
	set_solid(body, true)
	body.add_child(motion)
	return motion


## Le pone una cápsula de pie en el suelo.
static func add_capsule(body: CollisionObject3D, radius: float, height: float) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = height * 0.5
	body.add_child(shape)


## Si estorba a los demás que pelean, y ellos a él: caído, no. Con las paredes choca siempre. Si tiene a alguien encima al levantarse,
## espera a tener sitio: si no, Godot los separaría de golpe.
static func set_solid(body: CollisionObject3D, on: bool) -> void:
	var layer := Layers.FIGHTERS if on else 0
	if body.collision_layer != layer and not (on and body.is_inside_tree() and who_is_in(body) != null):
		body.collision_layer = layer
		body.collision_mask = Layers.WALLS | layer


## Otro luchador que ocupa su mismo sitio, o null.
static func who_is_in(body: CollisionObject3D) -> Node3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body.shape_owner_get_shape(0, 0)
	query.transform = body.global_transform * body.shape_owner_get_transform(0)
	query.collision_mask = Layers.FIGHTERS
	query.exclude = [body.get_rid()]
	var found := body.get_world_3d().direct_space_state.intersect_shape(query, 1)
	return null if found.is_empty() else found[0]["collider"]


## Un fotograma. `going`: la velocidad a la que quiere andar; `standing`: si está en pie, y estorba; `combat`, si pelea.
func step(going: Vector3, delta: float, standing := true, combat: FighterCombat = null, pick_up := PICK_UP) -> void:
	set_solid(_body, standing)
	walk = walk.lerp(going, 1.0 - exp(-delta * pick_up))
	if going == Vector3.ZERO and walk.length() < 0.08:
		walk = Vector3.ZERO
	shove = shove.lerp(push, 1.0 - exp(-delta * SHOVE_RATE))
	if push == Vector3.ZERO and shove.length() < 0.02:
		shove = Vector3.ZERO
	keep = combat.keep_off(walk + shove, delta) if combat else Vector3.ZERO
	if standing and _body.collision_layer == 0:
		keep += _way_out() * MAKE_ROOM
	_body.velocity = walk + shove + keep
	push = push.move_toward(Vector3.ZERO, delta * brake)
	var before := _body.position
	_body.move_and_slide()
	_body.position = _stand(before, Terrain.walk(before, _body.position, swims), delta)


## A qué altura va: pisando el fondo o, donde no hace pie, flotando.
func _stand(before: Vector3, at: Vector3, delta: float) -> Vector3:
	water = Water.level(at)
	deep = maxf(water - at.y, 0.0)
	if not swims:
		return at
	_footing = 0.0 if deep > SWIM_TO * _size else _footing + delta
	swimming = deep > SWIM_FROM * _size or (swimming and deep > 0.0 and _footing < FOOTING)
	if not floats:
		at.y = maxf(at.y, before.y - SINK * delta)
	elif water - FLOAT * _size > at.y:
		at.y = maxf(at.y, lerpf(before.y, water - FLOAT * _size, 1.0 - exp(-delta * RISE)))
	if deep > 0.0 or before.y > at.y + DROP * delta:
		at.y = clampf(at.y, before.y - DROP * delta, before.y + DROP * delta)
	return at


## A qué parte de su velocidad puede andar con lo que le cubre.
func pace() -> float:
	return lerpf(1.0, WADE_PACE, smoothstep(WADE.x * _size, WADE.y * _size, deep))


## Hacia dónde se aparta de quien ocupa su sitio.
func _way_out() -> Vector3:
	var other := who_is_in(_body)
	if other == null:
		return Vector3.ZERO
	var way := _body.global_position - other.global_position
	way.y = 0.0
	return way.normalized() if way.length() > 0.01 else Vector3.RIGHT


## Lo que lo mueve sin andar.
func drift() -> Vector3:
	return shove + keep
