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
## Por dónde está el sol o la luna (altura y rumbo, en grados): bajo y al noroeste, así al salir de la Puerta Quemada el Árbol Madre
## se ve a contraluz.
const SUN := Vector2(-33.0, -122.0)
## Hacia dónde está la luna en el Bosque de los Muertos: baja y al fondo del camino, a un lado de la tumba.
const MOON := Vector3(0.84, 0.40, -0.36)
## Lo que tiene que pesar de más una zona nueva para avisar de que se ha entrado: así no avisa una y otra vez por la frontera.
const MARGIN := 0.2

var zone := 0
var _env := Environment.new()
var _sky := ProceduralSkyMaterial.new()
var _sun := DirectionalLight3D.new()
## Lo que pesa cada zona en lo que se ve ahora, y en el cielo que se pintó la última vez.
var _mood := PackedFloat32Array([1.0, 0.0, 0.0, 0.0, 0.0])
var _sky_mood := PackedFloat32Array()
## Bóveda que se ve; el cielo de Environment queda solo para los reflejos, que es caro de repintar.
var _dome := ShaderMaterial.new()
## La calidad con la que se montaron los efectos (Settings).
var _look := {}
## El agua de la ciénaga, que refleja lo que tiene encima.
var pool: ShaderMaterial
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
	_env.fog_depth_curve = 0.85
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.glow_enabled = true
	_env.glow_intensity = 0.4
	_env.glow_bloom = 0.0
	if Settings.is_rich():
		_env.tonemap_mode = Environment.TONE_MAPPER_AGX
		_env.tonemap_exposure = 1.12
		_env.adjustment_enabled = true
		_env.adjustment_saturation = 1.16
		_env.adjustment_contrast = 1.05
		_env.glow_intensity = 0.55
		_env.glow_bloom = 0.03
		_env.glow_hdr_threshold = 1.1
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		# Rincones, juntas y debajo de los aleros, más oscuros; y la luz que rebota de lo que está al sol.
		_env.ssao_radius = 1.6
		_env.ssao_intensity = 2.4
		_env.ssao_power = 1.4
		_env.ssil_radius = 5.0
		_env.ssil_intensity = 0.9
		_env.ssr_max_steps = 48
		_env.ssr_fade_in = 0.2
		# La niebla con volumen: en ella se dibujan los rayos entre las copas.
		_env.volumetric_fog_length = 130.0
		_env.volumetric_fog_detail_spread = 1.6
		_env.volumetric_fog_anisotropy = 0.5
		_env.volumetric_fog_ambient_inject = 0.12
		_env.volumetric_fog_sky_affect = 0.0
	else:
		_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var node := WorldEnvironment.new()
	node.environment = _env
	add_child(node)
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.2
	_sun.light_angular_distance = 0.6
	_sun.directional_shadow_blend_splits = true
	_sun.light_volumetric_fog_energy = 1.7
	add_child(_sun)
	_dome.shader = load("res://assets/shaders/cielo.gdshader")
	Terrain.dress(_dome)
	# Lo primero de todo: lo que flota va por delante.
	_dome.render_priority = Material.RENDER_PRIORITY_MIN
	var ball := SphereMesh.new()
	ball.radius = 1500.0
	ball.height = 3000.0
	var dome := MeshInstance3D.new()
	dome.mesh = ball
	dome.material_override = _dome
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Va con la cámara: que no se deje de dibujar nunca.
	dome.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	add_child(dome)
	jump()


## Hacia el sol o la luna. `dead`: lo dentro que se está del Bosque de los Muertos (0 a 1), donde la luna sale por otro lado.
static func to_light(dead := 0.0) -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(SUN.x), deg_to_rad(SUN.y), 0)).z.slerp(MOON.normalized(), smoothstep(0.0, 1.0, dead))


## Se pone al día de golpe (al empezar o al aparecer en otro sitio).
func jump() -> void:
	if follow:
		_mood = Terrain.shares(follow.global_position.x, follow.global_position.z)
		zone = Terrain.zone_at(follow.global_position)
	_paint()


func _process(delta: float) -> void:
	if _look != Settings.quality():
		_tune()
	if follow == null:
		return
	var here := follow.global_position
	var want := Terrain.shares(here.x, here.z)
	var now := Terrain.zone_at(here)
	if now != zone and want[now] > want[zone] + MARGIN:
		zone = now
		entered.emit(zone)
	if _gap(want, _mood) > 0.001:
		for i in _mood.size():
			_mood[i] = lerpf(_mood[i], want[i], 1.0 - exp(-delta * CATCH_UP))
		_paint()


## Los efectos de la calidad elegida.
func _tune() -> void:
	_look = Settings.quality()
	_sun.directional_shadow_max_distance = _look["shadows"]
	if Settings.is_rich():
		_env.ssao_enabled = _look["corners"]
		_env.ssil_enabled = _look["bounce"]
		_env.ssr_enabled = _look["mirrors"]
		if pool:
			# El agua es transparente y esos reflejos no la alcanzan: los busca su propio shader.
			pool.set_shader_parameter("mirror", 28 if _look["mirrors"] else (14 if _look["corners"] else 0))
		_env.volumetric_fog_enabled = _look["haze"]


static func _gap(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var most := 0.0
	for i in a.size():
		most = maxf(most, absf(a[i] - b[i]))
	return most


func _paint() -> void:
	var now := func(key: String) -> Variant: return Terrain.blend(_mood, key)
	_env.fog_light_color = now.call("fog")
	_env.fog_depth_begin = now.call("fog_from")
	_env.fog_depth_end = now.call("fog_to")
	_env.ambient_light_color = now.call("fill")
	_env.ambient_light_energy = now.call("fill_power")
	_env.volumetric_fog_density = now.call("haze")
	_env.volumetric_fog_albedo = (_env.fog_light_color as Color).lerp(Color.WHITE, 0.45)
	var way := to_light(_mood[3])
	_sun.basis = Basis.looking_at(-way)
	_dome.set_shader_parameter("to_light", way)
	_sun.light_color = now.call("sun")
	_sun.light_energy = now.call("sun_power")
	_dome.set_shader_parameter("top", now.call("sky"))
	_dome.set_shader_parameter("horizon", _env.fog_light_color)
	_dome.set_shader_parameter("cloud", now.call("cloud"))
	_dome.set_shader_parameter("light", _sun.light_color)
	for id: String in ["cover", "stars", "disc"]:
		_dome.set_shader_parameter(id, now.call(id))
	for material in shaded:
		material.set_shader_parameter("shade", now.call("shade"))
	if not _sky_mood.is_empty() and _gap(_mood, _sky_mood) < SKY_STEP:
		return
	_sky_mood = _mood.duplicate()
	_sky.sky_top_color = now.call("sky")
	# En el horizonte, el color de la niebla: las montañas lejanas se funden con él.
	_sky.sky_horizon_color = _env.fog_light_color
	_sky.ground_horizon_color = _env.fog_light_color
	_sky.ground_bottom_color = _env.fog_light_color
