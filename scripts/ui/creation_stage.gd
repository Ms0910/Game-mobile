class_name CreationStage
extends Node3D
## El sitio donde se crea el personaje: un claro del bosque al anochecer, con una hoguera a su lado. El personaje está de pie en el
## centro, mirando a -Z, vestido y armado como la clase que se elija (wear), y enseña un gesto suyo al elegirla.

const MOON := Color("9dbcff")
## La niebla, y el cielo en el horizonte: el fondo se funde con él.
const FOG := Color("3a4568")
## Dónde está la hoguera: detrás de él y a su izquierda, que en la pantalla es la izquierda.
const FIRE := Vector3(2.0, 0.0, 2.0)
## El claro: radio sin hierba en el centro, y hasta dónde llega la hierba (m).
const BARE := 0.85
const MEADOW := 13.0
const TUFTS := 1500
## Árboles, matas y piedras de alrededor (modelos de Scenery.KINDS): cuál, dónde (de lado y al fondo) y de qué tamaño.
const AROUND := [
	["pino", -5.6, 7.4, 1.25], ["hojas", 6.4, 8.2, 1.1], ["pino_alto", -9.6, 11.5, 1.1], ["pino", 2.6, 12.5, 1.3],
	["pino_alto", 10.8, 13.5, 1.15], ["hojas", -2.8, 15.5, 1.15], ["pino", -14.0, 15.0, 1.3], ["pino", 7.0, 18.0, 1.35],
	["hojas", -8.0, 20.0, 1.2], ["pino_alto", 1.0, 22.0, 1.2], ["pino_alto", -16.5, 22.0, 1.2], ["pino", 14.0, 21.0, 1.3],
	["hojas", 18.0, 17.0, 1.2], ["pino_alto", 6.0, 27.0, 1.2], ["pino", -5.0, 27.0, 1.3], ["arbusto", -3.6, 5.6, 0.9],
	["arbusto", 4.8, 6.2, 0.8], ["enebro", 0.6, 8.0, 1.0], ["arbusto", -7.6, 8.6, 1.1], ["enebro", 8.4, 9.4, 1.1],
	["roca", -2.3, 2.9, 0.55], ["roca", -3.1, 3.5, 0.9], ["roca", 3.6, 3.4, 0.75], ["setas", -1.9, 2.1, 0.8],
	["setas", 3.0, 2.4, 0.9], ["setas", -2.9, 2.5, 1.1],
]
## El gesto con el que se presenta cada clase, por su arma; con el arco, los segundos que lo mantiene tenso.
const SHOW := {"espada": "clamor", "arco": "tensar", "varita": "alzar"}
const AIMING := 1.5

var hero: HeroModel
var pivot: Node3D

var _spirit: SpiritModel
var _ring: StandardMaterial3D
var _rim: OmniLight3D
var _motes: CPUParticles3D
## Se quiere el arma en la mano; y el gesto que falta por hacer en cuanto la tenga.
var _armed := false
var _show := ""
var _aimed := 0.0
var _glad := false


func _ready() -> void:
	_build_sky()
	_build_lights()
	_build_ground()
	for one: Array in AROUND:
		_plant(one[0], Vector3(one[1], 0, one[2]), one[3])
	var fire := Campfire.new()
	fire.position = FIRE
	add_child(fire)
	fire.ignite(true)
	_ring = Props.mat(Color.WHITE, 1.6, true).duplicate()
	for one: Array in [[1.02, 0.035], [0.90, 0.012]]:
		var ring := Props.ring(one[0], one[1], Color.WHITE, 0.03)
		ring.material_override = _ring
		add_child(ring)
	_motes = GearLook.motes(Color.WHITE, 26, Vector3(1.8, 0.9, 0.7), Vector3(0, 1.2, 1.3), 0.10)
	add_child(_motes)
	pivot = Node3D.new()
	pivot.scale = Vector3.ONE * Player.WORLD_SCALE
	add_child(pivot)
	hero = HeroModel.create()
	if hero:
		pivot.add_child(hero)
	else:
		_spirit = SpiritModel.new()
		pivot.add_child(_spirit)


# --- API ----------------------------------------------------------------------------------

func apply_look(profile: CharacterProfile) -> void:
	if hero:
		hero.apply_profile(profile)


## Lo viste con el equipo con el que empieza esa clase, y pone de su color el círculo y el contraluz.
func wear(who: String) -> void:
	var tint: Color = GameData.CLASSES[who]["color"]
	_ring.albedo_color = Color(tint, 0.85)
	_ring.emission = tint
	_rim.light_color = tint
	((_motes.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = tint
	if hero == null:
		return
	var models := {}
	var looks := {}
	for id: String in GameData.CLASSES[who]["gear"]["equipped"]:
		var slot: String = GameData.GEAR[id]["slot"]
		models[slot] = GameData.GEAR[id].get("model", "")
		looks[slot] = id
	hero.wear_gear(models, looks)
	_aimed = 0.0


## Con el arma en la mano o a la espalda (la varita va siempre en la mano).
func hold(armed: bool) -> void:
	_armed = armed
	if not armed:
		_show = ""


## Hace el gesto de su clase en cuanto tenga el arma en la mano.
func present() -> void:
	_armed = true
	var fight := hero.combat() if hero else null
	_show = SHOW.get(fight.kind, "") if fight else ""


## Salta de alegría, y ya no vuelve a tocar el arma.
func celebrate() -> void:
	_glad = true
	var fight := hero.combat() if hero else null
	if fight:
		fight.let_go()
	(hero if hero else _spirit).call("play_celebrate")


## El centro de la cara, en el mundo.
func face() -> Vector3:
	return hero.face_center() if hero else global_position + Vector3(0, 1.4, 0)


func tick(delta: float, eye: Vector3) -> void:
	if hero == null:
		_spirit.animate(delta, 0.0)
		return
	hero.look_at_point(eye)
	hero.animate(delta, 0.0)
	_handle_weapon(delta)


func _handle_weapon(delta: float) -> void:
	var fight := hero.combat()
	if fight == null or fight.kind == "" or _glad:
		return
	if _aimed > 0.0:
		_aimed -= delta
		if _aimed <= 0.0 and fight.move() == "tensar":
			fight.play("soltar")
		return
	if fight.is_busy():
		return
	if fight.kind != "varita" and fight.drawn != _armed:
		fight.let_go()
		fight.grab("sacar" if _armed else "guardar")
	elif _show != "" and _armed:
		fight.play(_show)
		_aimed = AIMING if _show == "tensar" else 0.0
		_show = ""
	elif fight.kind == "espada" and fight.drawn and fight.move() == "":
		fight.play("guardia")


# --- El sitio -----------------------------------------------------------------------------

func _build_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = FOG
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = FOG
	env.fog_depth_begin = 5.0
	env.fog_depth_end = 36.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f8fc0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.0
	var around := WorldEnvironment.new()
	around.environment = env
	add_child(around)
	# La misma bóveda que en el mapa (Atmosphere), al caer la noche.
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/cielo.gdshader")
	Terrain.dress(look)
	look.render_priority = Material.RENDER_PRIORITY_MIN
	for value: Array in [["top", Color("141a38")], ["horizon", FOG], ["cloud", Color("6a6f96")], ["light", MOON], ["cover", 0.45], ["stars", 1.0],
			["disc", 0.05], ["to_light", Vector3(-0.42, 0.40, 0.82).normalized()]]:
		look.set_shader_parameter(value[0], value[1])
	var ball := SphereMesh.new()
	ball.radius = 100.0
	ball.height = 200.0
	var dome := MeshInstance3D.new()
	dome.mesh = ball
	dome.material_override = look
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(dome)


func _build_lights() -> void:
	# De frente y del lado de la hoguera, cálida: la cara y el equipo, bien alumbrados.
	var key := DirectionalLight3D.new()
	key.light_color = Color("ffe6c4")
	key.light_energy = 1.0
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 14.0
	add_child(key)
	key.look_at_from_position(Vector3(1.6, 2.3, -2.6), Vector3.ZERO)
	# Por detrás, la luna: separa la silueta del fondo.
	var moon := DirectionalLight3D.new()
	moon.light_color = MOON
	moon.light_energy = 0.9
	add_child(moon)
	moon.look_at_from_position(Vector3(-1.4, 1.8, 2.4), Vector3.ZERO)
	# Y el color de su clase, desde abajo y por el otro lado.
	_rim = OmniLight3D.new()
	_rim.position = Vector3(-1.1, 1.0, 1.3)
	_rim.light_energy = 1.5
	_rim.omni_range = 3.2
	add_child(_rim)


func _build_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(90, 90)
	var look := StandardMaterial3D.new()
	# La capa de hojarasca del suelo del mapa (suelo.gdshader).
	look.albedo_texture = _layer("suelo_color", 1)
	look.albedo_color = Color(0.50, 0.58, 0.48)
	look.normal_enabled = true
	look.normal_texture = _layer("suelo_relieve", 1)
	look.uv1_scale = Vector3.ONE * mesh.size.x / 3.2
	look.roughness = 0.95
	look.metallic_specular = 0.2
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(Props.mesh_node(mesh, look, Vector3(0, 0, 14)))
	_sow()


static func _layer(sheet: String, index: int) -> Texture2D:
	return ImageTexture.create_from_image((load("res://assets/textures/suelo/%s.webp" % sheet) as TextureLayered).get_layer_data(index))


## Hierba alrededor del claro, siempre la misma.
func _sow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array[Transform3D] = []
	for i in TUFTS:
		var at := Vector3(rng.randf_range(-MEADOW, MEADOW), 0, rng.randf_range(-1.2, MEADOW * 1.4))
		var size := rng.randf_range(0.6, 1.15)
		var turn := rng.randf() * TAU
		# Más rala cuanto más cerca del centro.
		if at.length() < BARE + rng.randf() * 1.3 or at.distance_to(FIRE) < 0.95 + rng.randf() * 0.4:
			continue
		spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(size, size * rng.randf_range(0.6, 1.0), size)), at))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = load("res://assets/models/plantas/hierba.res")
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_color(i, Color(0.44, 0.56, 0.40) * rng.randf_range(0.7, 1.1))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Una copia del material: al del mapa le pone Scenery las luces pintadas en el suelo.
	var look: ShaderMaterial = load("res://assets/models/plantas/hierba.tres").duplicate()
	look.set_shader_parameter("near_only", 0.0)
	node.material_override = look
	add_child(node)


func _plant(id: String, at: Vector3, size: float) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	# Las hojas toman el tono del color de cada copia.
	many.use_colors = true
	many.mesh = load(Scenery.DIR + Scenery.KINDS[id]["path"] + ".res")
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D(Basis(Vector3.UP, at.x * 1.7 + at.z).scaled(Vector3.ONE * size), Vector3.ZERO))
	many.set_instance_color(0, Color(0.50, 0.62, 0.62))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = at
	add_child(node)
