class_name Villager
extends Node3D
## Un personaje con el que se habla (GameData.PEOPLE). Está de pie junto a su hoguera y mira a quien se le acerca. Encima, una
## señal si tiene algo que encargar. Su cuerpo pesa, así que solo lo tiene cuando el jugador anda cerca.

## Desde qué distancia (m) tiene cuerpo, mira al jugador y se le ve el nombre.
const FAR := 60.0
const LOOK := 7.0
const PLATE := 14.0

var id := ""
var data: Dictionary
var watch: Node3D
## Hacia dónde mira cuando no hay nadie.
var rest_turn := 0.0
## Tiene una misión que dar.
var has_news := false

var _pivot: Node3D
var _hero: HeroModel
var _plate: Label3D
var _mark: Label3D
var _time := 0.0


static func create(who: String, watched: Node3D) -> Villager:
	var one := Villager.new()
	one.id = who
	one.data = GameData.PEOPLE[who]
	one.watch = watched
	return one


func _ready() -> void:
	var size: float = data["size"]
	_pivot = Node3D.new()
	_pivot.scale = Vector3.ONE * Player.WORLD_SCALE * size
	_pivot.rotation.y = rest_turn
	add_child(_pivot)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4 * size
	capsule.height = 1.6 * size
	shape.shape = capsule
	shape.position.y = 0.8 * size
	body.add_child(shape)
	add_child(body)
	_plate = Props.label(data["name"], Vector3(0, 2.02 * size, 0), 27, Color("b9f5c8"))
	add_child(_plate)
	_mark = Props.label("!", Vector3(0, 2.38 * size, 0), 96, Color("ffd24a"))
	add_child(_mark)
	_plate.visible = false
	_mark.visible = false


func head() -> Vector3:
	return _hero.face_center() if _hero else global_position + Vector3(0, 1.6, 0)


func _wake() -> void:
	if _hero != null:
		return
	_hero = HeroModel.create()
	if _hero == null:
		return
	_pivot.add_child(_hero)
	_hero.apply_profile(profile(data["look"]))
	var wears: Dictionary = data["wears"]
	var models := {}
	for slot: String in GameData.GEAR_SLOTS:
		models[slot] = Equipment.definition(wears.get(slot, "")).get("model", "")
	_hero.wear_gear(models, wears)


static func profile(traits: Dictionary) -> CharacterProfile:
	var look := CharacterProfile.from_dict({"appearance": traits})
	look.appearance["color_pelo"] = CharacterProfile._color_key(GameData.HAIR_COLORS[traits["pelo_n"]]["color"])
	look.appearance["color_piel"] = CharacterProfile._color_key(GameData.SKIN_COLORS[traits["piel_n"]]["color"])
	return look


func _process(delta: float) -> void:
	var away := watch.global_position.distance_to(global_position)
	visible = away < FAR
	if not visible:
		if _hero:
			_hero.queue_free()
			_hero = null
		return
	_wake()
	_time += delta
	_plate.visible = away < PLATE
	_mark.visible = has_news
	_mark.position.y = 2.38 * float(data["size"]) + 0.06 * sin(_time * 2.4)
	var turn := rest_turn
	if away < LOOK:
		var to := watch.global_position - global_position
		turn = atan2(-to.x, -to.z)
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, turn, 1.0 - exp(-delta * 4.0))
	if _hero:
		_hero.look_at_point(watch.face_position() if away < LOOK else null)
		_hero.animate(delta, 0.0)
