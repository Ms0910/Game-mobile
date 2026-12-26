class_name WaterFx
extends Node3D
## Lo que hace el agua alrededor de quien se mete en ella: ondas que se abren a su paso, salpicaduras al caer y en cada brazada, espuma
## donde baten los pies, gotas al salir, y cómo suena. Vale para cualquiera que ande con BodyMotion: se crea con `give` (y su cuerpo, si nada) y se
## llama a `step` en cada fotograma. Las pisadas en el agua son de Footsteps. Los sonidos los hace art/sonidos/nado.js.

const PATH := "res://assets/sounds/agua/%s_%d.ogg"
## Cuántos hay de cada sonido, y su volumen (dB).
const SOUNDS := {"brazada": [4, -9.0], "zambullida": [2, -3.0], "flote": [3, -14.0], "salida": [2, -8.0]}
const VARY := 0.07
## Lo que cubre para que haga ondas (m).
const SHALLOW := 0.1
## Ondas: cuántas a la vez, cada cuántos metros sale una andando y cada cuántos segundos quieto, lo que duran (s) y de qué ancho a qué
## ancho van (m).
const RINGS := 14
const EVERY := Vector2(0.75, 1.15)
const LAST := 1.7
const WIDE := Vector2(0.45, 2.7)
const FAINT := 0.2
## Por encima del agua, para que no se confunda con ella (m).
const ABOVE := 0.015
## Lo que sigue goteando al salir (s).
const DRY := 3.5
## Más lejos de la cámara que esto no se molesta (m).
const REACH := 45.0
const FOAM := Color(0.86, 0.93, 0.95)

var _body: CharacterBody3D
var _rings: MultiMeshInstance3D
var _foam: CPUParticles3D
var _kick: CPUParticles3D
var _drip: CPUParticles3D
## Por cada onda: [dónde, lo que lleva, lo fuerte que es].
var _open := []
var _from := Vector3.ZERO
var _wait := 0.0
var _wet := 0.0
var _swam := false
var _level := 0.0
var _last := 0

static var _ring_look: StandardMaterial3D
static var _drop_look: StandardMaterial3D
static var _foam_look: StandardMaterial3D


static func give(body: CharacterBody3D, hero: HeroModel = null) -> WaterFx:
	var fx := WaterFx.new()
	fx._body = body
	fx.top_level = true
	body.add_child(fx)
	if hero:
		hero.dipped.connect(fx._on_dipped)
	return fx


## Un fotograma. `airborne`: está saltando, y no toca el agua.
func step(motion: BodyMotion, delta: float, airborne := false) -> void:
	var here := motion.deep > SHALLOW and not airborne
	if not here and _open.is_empty() and _wet <= 0.0:
		return
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(_body.global_position) > REACH:
		return
	if _rings == null:
		_build()
	var at := _body.global_position
	if here:
		_level = motion.water
		at.y = _level
		_wait += delta
		var gone := Vector2(at.x - _from.x, at.z - _from.z).length()
		if gone > EVERY.x or _wait > EVERY.y:
			ring(at, clampf(0.45 + motion.walk.length() * 0.2, 0.0, 1.0))
			_from = at
			if motion.swimming and _wait > EVERY.y:
				_sound("flote", at)
			_wait = 0.0
	_splash_foam(motion, here)
	_grow(delta)
	_dry(motion, here, delta)


## Una onda que se abre desde ahí.
func ring(at: Vector3, force := 1.0) -> void:
	if _open.size() >= RINGS:
		_open.pop_front()
	_open.append([at, 0.0, force])


## Cae al agua, o se echa a nadar: cuanto más fuerte (0 a 1), más levanta.
func plunge(force: float) -> void:
	var at := Vector3(_body.global_position.x, _level, _body.global_position.z)
	ring(at, 1.0)
	drops(_body.get_parent(), at, roundi(lerpf(20, 80, force)), lerpf(1.6, 4.2, force), 0.3)
	_sound("zambullida", at, lerpf(-9.0, 0.0, force))


## Gotas que saltan de la superficie y caen.
static func drops(parent: Node, at: Vector3, count: int, speed: float, wide := 0.1) -> void:
	var p := _spray(count, speed, wide)
	p.one_shot = true
	p.explosiveness = 0.9
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	CombatFx._forget(p, p.lifetime * 1.6)


## Una de cada, para que WarmUp las prepare.
static func show_all(parent: Node, at: Vector3) -> void:
	drops(parent, at, 6, 1.0)
	var fx := WaterFx.new()
	fx.top_level = true
	parent.add_child(fx)
	fx._build()
	fx._foam.emitting = true
	fx._kick.emitting = true
	fx.ring(at)
	fx._grow(0.3)


# --- Por dentro -------------------------------------------------------------------

func _build() -> void:
	_from = _body.global_position if _body else Vector3.ZERO
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	flat.material = _ring_material()
	many.mesh = flat
	many.instance_count = RINGS
	many.visible_instance_count = 0
	_rings = MultiMeshInstance3D.new()
	_rings.multimesh = many
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rings)
	# Espuma: copos grandes y tenues, tumbados en el agua, que se abren y se quedan donde salen; y gotas que saltan de ellos.
	_foam = _spray(34, 0.35, 0.2)
	_foam.lifetime = 1.2
	_foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_foam.emission_box_extents = Vector3(0.24, 0.0, 0.24)
	_foam.direction = Vector3.RIGHT
	_foam.spread = 180.0
	_foam.flatness = 1.0
	_foam.gravity = Vector3.ZERO
	_foam.color = Color(FOAM, 0.4)
	var flake := PlaneMesh.new()
	flake.size = Vector2.ONE * 0.42
	flake.material = _foam_material()
	_foam.mesh = flake
	add_child(_foam)
	_kick = _spray(20, 1.7, 0.16)
	_kick.lifetime = 0.42
	add_child(_kick)
	_drip = _spray(12, 0.15, 0.24)
	_drip.lifetime = 0.5
	add_child(_drip)


## Las ondas crecen deprisa al principio y se apagan.
func _grow(delta: float) -> void:
	for one: Array in _open:
		one[1] += delta
	while not _open.is_empty() and float(_open[0][1]) >= LAST:
		_open.pop_front()
	var many := _rings.multimesh
	many.visible_instance_count = _open.size()
	for i in _open.size():
		var t := float(_open[i][1]) / LAST
		var size := lerpf(WIDE.x, WIDE.y, 1.0 - pow(1.0 - t, 2.0)) * lerpf(0.6, 1.0, _open[i][2])
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, 1, size)), (_open[i][0] as Vector3) + Vector3.UP * (ABOVE + i * 0.0005) - _rings.global_position))
		many.set_instance_color(i, Color(FOAM, FAINT * float(_open[i][2]) * smoothstep(0.0, 0.1, t) * pow(1.0 - t, 1.5)))


## A crol, la espuma de los pies.
func _splash_foam(motion: BodyMotion, here: bool) -> void:
	var going := motion.walk
	_foam.emitting = here and motion.swimming and going.length() > 1.4
	_kick.emitting = _foam.emitting
	if _foam.emitting:
		_foam.global_position = Vector3(_body.global_position.x, _level + ABOVE, _body.global_position.z) - going.normalized() * 1.0
		_kick.global_position = _foam.global_position


## Al salir, gotea un rato.
func _dry(motion: BodyMotion, here: bool, delta: float) -> void:
	if motion.swimming:
		_wet = DRY
	elif _swam:
		_sound("salida", _body.global_position + Vector3.UP)
	_swam = motion.swimming
	_wet = maxf(_wet - delta, 0.0)
	_drip.emitting = _wet > 0.0 and not motion.swimming
	_drip.global_position = _body.global_position + Vector3(0, 0.95, 0)


func _on_dipped(at: Vector3) -> void:
	if _rings == null:
		return
	ring(at, 0.55)
	drops(_body.get_parent(), at, 14, 1.9, 0.07)
	_sound("brazada", at)


func _sound(what: String, at: Vector3, more := 0.0) -> void:
	var many: int = SOUNDS[what][0]
	_last = (_last + randi_range(1, maxi(many - 1, 1))) % many
	Sound.play(_body.get_parent(), at, Sound.stream(PATH % [what, _last + 1]), float(SOUNDS[what][1]) + more, VARY)


static func _spray(count: int, speed: float, wide: float, size := 0.034) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = 0.35 + speed * 0.13
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = wide
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	p.color = Color(FOAM, 0.8)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	var drop := QuadMesh.new()
	drop.size = Vector2.ONE * size
	drop.material = _drop_material()
	p.mesh = drop
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _ring_material() -> StandardMaterial3D:
	if _ring_look == null:
		_ring_look = _look([0.0, 0.5, 0.82, 0.92, 1.0], [0.0, 0.08, 1.0, 0.25, 0.0])
	return _ring_look


static func _foam_material() -> StandardMaterial3D:
	if _foam_look == null:
		_foam_look = _look([0.0, 0.45, 1.0], [1.0, 0.6, 0.0])
	return _foam_look


static func _drop_material() -> StandardMaterial3D:
	if _drop_look == null:
		_drop_look = _look([0.0, 0.45, 1.0], [1.0, 0.8, 0.0])
		_drop_look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		# Sin esto, las que aún no han salido se verían, negras y enteras.
		_drop_look.billboard_keep_scale = true
		# Que a contraluz no se queden oscuras.
		_drop_look.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return _drop_look


## Blanco, redondo, con lo que tapa a cada distancia del centro.
static func _look(at: Array, cover: Array) -> StandardMaterial3D:
	var tones := Gradient.new()
	tones.offsets = PackedFloat32Array(at)
	var colors := PackedColorArray()
	for one: float in cover:
		colors.append(Color(1, 1, 1, one))
	tones.colors = colors
	var picture := GradientTexture2D.new()
	picture.gradient = tones
	picture.width = 128
	picture.height = 128
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	var look := StandardMaterial3D.new()
	look.albedo_texture = picture
	look.vertex_color_use_as_albedo = true
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Por delante del agua, que también es transparente.
	look.render_priority = 1
	return look
