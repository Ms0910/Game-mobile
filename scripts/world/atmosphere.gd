class_name Atmosphere
extends Node3D
## Cielo, niebla y luz del mapa: cambian poco a poco de una zona a la siguiente (GameData.ZONES), cada vez más oscuros.

## Se ha entrado en otra zona (su número en GameData.ZONES).
signal entered(zone: int)

## A quién sigue.
var follow: Node3D
## Lo que tarda en ponerse al día (cuánto se acerca por segundo), y desde qué cambio se vuelve a pintar el cielo, que es caro.
const CATCH_UP := 0.8
const SKY_STEP := 0.02
## Hasta dónde se ven las sombras.
const SHADOWS := 110.0
## Por dónde está el sol o la luna (altura y rumbo, en grados).
const SUN := Vector2(-48.0, 35.0)

var zone := 0
var _env := Environment.new()
var _sky := ProceduralSkyMaterial.new()
var _sun := DirectionalLight3D.new()
var _mood := 0.0
var _sky_mood := -1.0
## Bóveda que se ve; el cielo de Environment queda solo para los reflejos, que es caro de repintar.
var _dome := ShaderMaterial.new()
## Materiales a los que les da la sombra de las nubes.
var shaded: Array[ShaderMaterial] = []


func _ready() -> void:
	_sky.sun_angle_max = 6.0
	_sky.sun_curve = 0.3
	var sky := Sky.new()
	sky.sky_material = _sky
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_sky_affect = 0.0
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.4
	_env.glow_bloom = 0.0
	var node := WorldEnvironment.new()
	node.environment = _env
	add_child(node)
	_sun.rotation = Vector3(deg_to_rad(SUN.x), deg_to_rad(SUN.y), 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = SHADOWS
	add_child(_sun)
	_dome.shader = load("res://assets/shaders/cielo.gdshader")
	Terrain.dress(_dome)
	# Lo primero de todo: lo que flota va por delante.
	_dome.render_priority = Material.RENDER_PRIORITY_MIN
	_dome.set_shader_parameter("to_light", to_light())
	var ball := SphereMesh.new()
	ball.radius = 500.0
	ball.height = 1000.0
	var dome := MeshInstance3D.new()
	dome.mesh = ball
	dome.material_override = _dome
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Va con la cámara: que no se deje de dibujar nunca.
	dome.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(dome)
	jump()


## Hacia el sol o la luna.
static func to_light() -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(SUN.x), deg_to_rad(SUN.y), 0)).z


## Se pone al día de golpe (al empezar o al aparecer en otro sitio).
func jump() -> void:
	if follow:
		_mood = Terrain.zone_at(follow.global_position)
		zone = roundi(_mood)
	_paint()


func _process(delta: float) -> void:
	if follow == null:
		return
	var want := Terrain.zone_at(follow.global_position)
	# Con margen, para que no avise una y otra vez al andar por la frontera.
	if absf(want - zone) > 0.6:
		zone = roundi(want)
		entered.emit(zone)
	if absf(want - _mood) > 0.001:
		_mood = lerpf(_mood, want, 1.0 - exp(-delta * CATCH_UP))
		_paint()


func _paint() -> void:
	var a: Dictionary = GameData.ZONES[floori(_mood)]
	var b: Dictionary = GameData.ZONES[ceili(_mood)]
	var k := _mood - floorf(_mood)
	_env.fog_light_color = a["fog"].lerp(b["fog"], k)
	_env.fog_depth_begin = lerpf(a["fog_from"], b["fog_from"], k)
	_env.fog_depth_end = lerpf(a["fog_to"], b["fog_to"], k)
	_env.ambient_light_color = a["fill"].lerp(b["fill"], k)
	_env.ambient_light_energy = lerpf(a["fill_power"], b["fill_power"], k)
	_sun.light_color = a["sun"].lerp(b["sun"], k)
	_sun.light_energy = lerpf(a["sun_power"], b["sun_power"], k)
	_dome.set_shader_parameter("top", a["sky"].lerp(b["sky"], k))
	_dome.set_shader_parameter("horizon", _env.fog_light_color)
	_dome.set_shader_parameter("cloud", a["cloud"].lerp(b["cloud"], k))
	_dome.set_shader_parameter("light", _sun.light_color)
	for id: String in ["cover", "stars", "disc"]:
		_dome.set_shader_parameter(id, lerpf(a[id], b[id], k))
	for material in shaded:
		material.set_shader_parameter("shade", lerpf(a["shade"], b["shade"], k))
	if absf(_mood - _sky_mood) < SKY_STEP:
		return
	_sky_mood = _mood
	_sky.sky_top_color = a["sky"].lerp(b["sky"], k)
	# En el horizonte, el color de la niebla: las montañas lejanas se funden con él.
	_sky.sky_horizon_color = _env.fog_light_color
	_sky.ground_horizon_color = _env.fog_light_color
	_sky.ground_bottom_color = _env.fog_light_color
