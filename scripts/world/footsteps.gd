class_name Footsteps
extends Node
## Las pisadas. Mira los pies del esqueleto ya puesto y suena cuando uno toca el suelo, así que cuadra con cualquier
## animación: andar, correr, los pasos de la pelea y caer de un salto. Cada suelo suena a lo suyo. Los sonidos los hace
## art/sonidos/pasos.js.

const PATH := "res://assets/sounds/pasos/%s_%d.ogg"
const MANY := 4
## Lo que se pisa en cada zona fuera del camino.
const GROUNDS := ["hierba", "hojas", "barro", "hojas", "ceniza"]
## Un pie está en el aire si se separa esto del suelo, y pisa al bajar de esto otro (m, con el personaje a su tamaño).
const UP := 0.075
const DOWN := 0.035
## Lo menos que pasa entre dos pisadas del mismo pie (s).
const APART := 0.16
## Volumen (dB) despacio y corriendo, lo que se añade al caer de un salto, y segundos en el aire desde los que es un salto.
const VOLUME := Vector2(-11.0, -3.0)
const LAND := 4.0
const JUMPED := 0.28
const VARY := 0.08
## Más lejos de la cámara que esto no se oyen (m).
const REACH := 26.0

## De quién son.
var body: CharacterBody3D
var hero: HeroModel
## Volumen que se suma (los de los enemigos van algo más bajos).
var volume := 0.0

var _skeleton: Skeleton3D
var _feet: Array[Foot] = []
var _air := 0.0
var _last := 0


class Foot:
	var ankle := -1
	var toe := -1
	## Alturas del tobillo y de la punta con el pie plano.
	var rest := Vector2.ZERO
	var up := false
	var wait := 0.0


## Lo que se pisa ahí: «agua», «tierra» en el camino o lo de su zona.
static func ground_at(p: Vector3) -> String:
	if Terrain.height(p.x, p.z) < Terrain.WATER - 0.03 and roundi(Terrain.zone_at(p)) in [1, 2]:
		return "agua"
	if Stream.wet(p.x, p.z):
		return "agua"
	return "tierra" if Terrain.paint(p.x, p.z).r > 0.4 else GROUNDS[roundi(Terrain.zone_at(p))]


func setup(who: CharacterBody3D, model: HeroModel) -> void:
	body = who
	hero = model


func _process(delta: float) -> void:
	# Al cambiar de cuerpo hay otro esqueleto.
	var now: Skeleton3D = hero.get("_skeleton") if is_instance_valid(hero) else null
	if now != _skeleton:
		_skeleton = now
		_feet.clear()
		if now != null:
			_link()
	for foot in _feet:
		foot.wait -= delta
	_air = _air + delta if not _feet.is_empty() and _feet.all(func(foot: Foot) -> bool: return foot.up) else 0.0


func _link() -> void:
	for side: String in ["Left", "Right"]:
		var foot := Foot.new()
		foot.ankle = _skeleton.find_bone("mixamorig_%sFoot" % side)
		foot.toe = _skeleton.find_bone("mixamorig_%sToeBase" % side)
		if foot.ankle < 0 or foot.toe < 0:
			_feet.clear()
			return
		foot.rest = Vector2(_skeleton.get_bone_global_rest(foot.ankle).origin.y, _skeleton.get_bone_global_rest(foot.toe).origin.y)
		_feet.append(foot)
	_skeleton.skeleton_updated.connect(_watch.bind(_skeleton))


func _watch(from: Skeleton3D) -> void:
	if from != _skeleton or not from.is_inside_tree() or hero.is_lying():
		return
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(body.global_position) > REACH:
		return
	var place := _skeleton.global_transform
	var size := place.basis.get_scale().y
	for foot in _feet:
		var ankle := place * _skeleton.get_bone_global_pose(foot.ankle).origin
		var toe := place * _skeleton.get_bone_global_pose(foot.toe).origin
		var high := minf(ankle.y - foot.rest.x * size, toe.y - foot.rest.y * size) - Terrain.height(toe.x, toe.z)
		if high > UP:
			foot.up = true
		elif foot.up and high < DOWN:
			foot.up = false
			if foot.wait <= 0.0:
				foot.wait = APART
				_step(toe)


func _step(at: Vector3) -> void:
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	var loud := lerpf(VOLUME.x, VOLUME.y, clampf(speed / GameData.PLAYER_SPEED, 0.0, 1.0)) + volume
	if _air > JUMPED:
		loud += LAND
	_last = (_last + randi_range(1, MANY - 1)) % MANY
	Sound.play(body.get_parent(), at, Sound.stream(PATH % [ground_at(at), _last + 1]), loud, VARY)
