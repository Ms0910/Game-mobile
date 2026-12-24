class_name Campfire
extends Node3D
## Hoguera del camino (GameData.CAMPFIRES): apagada, unos troncos entre piedras; encendida, llamas, brasas y luz.

const FLAME := Color(1.0, 0.55, 0.22)
## Alcance de la luz (m), su fuerza y hasta dónde se ve.
const REACH := 9.0
const POWER := 2.6
const SEEN := 70.0

var lit := false
var _fire: Node3D
var _light: OmniLight3D
var _embers: ShaderMaterial
var _strength := 0.0

static var _stone: ArrayMesh


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	if _stone == null:
		_stone = Forge.lathe([Vector2(0.0, -0.10), Vector2(0.13, -0.08), Vector2(0.17, 0.02), Vector2(0.12, 0.11), Vector2(0.0, 0.14)], 9)
	var rock := Forge.material({"base": Color("6b665f"), "second": Color("3a3632"), "pattern": 7, "size": 9.0, "rough": 0.95, "depth": 0.8})
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.1, 0.1)
		var stone := Forge.node(_stone, rock, Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62), Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		stone.scale = Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.7, 1.15), rng.randf_range(0.8, 1.1))
		add_child(stone)
	var ash := Forge.material({"base": Color("2b2624"), "second": Color("4a4340"), "pattern": 7, "size": 7.0, "rough": 1.0})
	add_child(Forge.node(Forge.lathe([Vector2(0.60, 0.0), Vector2(0.42, 0.05), Vector2(0.0, 0.09)], 20), ash))
	_embers = Forge.material({"base": Color("3b2a20"), "second": Color("17100c"), "pattern": 1, "size": 16.0, "rough": 0.95, "glow": Color("ff5a1c"), "glow_power": 0.0})
	for i in 6:
		var a := TAU * i / 6.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a))
		add_child(Forge.node(Forge.tube(PackedVector3Array([out * 0.46 + Vector3(0, 0.04, 0), out * 0.02 + Vector3(0, 0.46 + 0.05 * (i % 2), 0)]), PackedFloat32Array([0.062, 0.045]), 7), _embers))
	Forge.fuse(self, SEEN * 2.0)
	_fire = Node3D.new()
	_fire.visible = false
	add_child(_fire)
	for i in 3:
		var flame := MeshInstance3D.new()
		flame.mesh = QuadMesh.new()
		var look := ShaderMaterial.new()
		look.shader = load("res://assets/shaders/fuego.gdshader")
		Terrain.dress(look)
		flame.material_override = look
		flame.position = [Vector3(0, 0.12, 0), Vector3(0.16, 0.08, 0.10), Vector3(-0.15, 0.06, -0.08)][i]
		flame.scale = Vector3.ONE * [1.35, 0.85, 0.75][i]
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# El shader la pone de cara a la cámara: su caja no coincide con lo que ocupa.
		flame.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 3, 2))
		_fire.add_child(flame)
	var sparks := GearLook.motes(Color(1.0, 0.5, 0.16), 22, Vector3(0.22, 0.05, 0.22), Vector3(0, 0.45, 0), 0.9)
	sparks.scale_amount_max = 1.4
	_fire.add_child(sparks)
	_light = OmniLight3D.new()
	_light.position.y = 0.95
	_light.light_color = FLAME
	_light.omni_range = REACH
	_light.light_energy = 0.0
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = SEEN * 0.6
	_light.distance_fade_length = SEEN * 0.3
	_light.visible = false
	add_child(_light)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round := CylinderShape3D.new()
	round.radius = 0.62
	round.height = 2.0
	shape.shape = round
	body.add_child(shape)
	add_child(body)


## La enciende (de golpe si ya lo estaba al empezar).
func ignite(at_once := false) -> void:
	if lit:
		return
	lit = true
	_fire.visible = true
	_light.visible = true
	if at_once:
		_grow(1.0)
		return
	CombatFx.burst(self, global_position + Vector3(0, 0.4, 0), Color("ffb25a"), 40, 2.6, 2.5, 0.04)
	var tween := create_tween()
	tween.tween_method(_grow, 0.05, 1.0, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _grow(part: float) -> void:
	_strength = part
	_fire.scale = Vector3.ONE * maxf(part, 0.05)
	_embers.set_shader_parameter("glow_power", 2.4 * part)


func _process(_delta: float) -> void:
	if not lit:
		return
	var time := Time.get_ticks_msec() / 1000.0
	_light.light_energy = POWER * _strength * (1.0 + 0.10 * sin(time * 9.0 + position.x) + 0.07 * sin(time * 14.7 + position.z))
