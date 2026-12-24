class_name CombatFx
extends RefCounted
## Efectos del combate, sin lógica: chispas, números de daño y estela de la espada. Cada uno se borra
## solo. El rayo de la varita está en MagicBolt.

const MAGIC := Color("4ff0d2")


## Trocitos que saltan.
static func burst(parent: Node, at: Vector3, color: Color, count := 10, speed := 2.5, glow := 0.0, size := 0.035) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.local_coords = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.55
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -7.0 if glow <= 0.0 else -1.0, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _fade()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	mesh.material = Props.mat(color, glow)
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	_forget(p, 1.0)


static func _fade() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	return curve


static func _forget(node: Node, seconds: float) -> void:
	var tween := node.create_tween()
	tween.tween_interval(seconds)
	tween.tween_callback(node.queue_free)


## Círculo rojo en el suelo que avisa de un golpe que va a caer ahí. Se llena con Danger.fill hasta que cae.
class Danger extends Node3D:
	var _disc: MeshInstance3D

	func _init(reach: float) -> void:
		position.y = 0.07
		add_child(Props.ring(reach, 0.12, Color("ff3b20"), 0.0, 2.0))
		var mesh := CylinderMesh.new()
		mesh.top_radius = reach
		mesh.bottom_radius = reach
		mesh.height = 0.02
		mesh.radial_segments = 40
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(1.0, 0.16, 0.06, 0.36)
		_disc = Props.mesh_node(mesh, paint, Vector3.ZERO, false)
		add_child(_disc)
		fill(0.0)

	func fill(part: float) -> void:
		var size := maxf(clampf(part, 0.0, 1.0), 0.02)
		_disc.scale = Vector3(size, 1.0, size)


## El suelo salta: polvo y piedras alrededor, hasta `reach` metros.
static func quake(parent: Node, at: Vector3, reach: float) -> void:
	for i in 10:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.0)
		burst(parent, at + way * reach * 0.62 + Vector3(0, 0.1, 0), Color("7a5a44"), 9, 3.6, 0.0, 0.07)
	burst(parent, at + Vector3(0, 0.2, 0), Color("ff7a3a"), 26, 5.0, 2.5, 0.05)


## Sube de nivel: un anillo de luz que se abre en el suelo y chispas que suben alrededor de `who`.
static func rise(who: Node3D, color := Color("ffe08a")) -> void:
	var ring := Props.ring(1.0, 0.12, color, 0.08, 2.5)
	who.add_child(ring)
	ring.scale = Vector3(0.2, 0.3, 0.2)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(2.4, 0.3, 2.4), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(ring, "transparency", 1.0, 0.7).set_ease(Tween.EASE_IN)
	tween.tween_callback(ring.queue_free)
	for i in 3:
		burst(who, who.global_position + Vector3(0, 0.3 + i * 0.6, 0), color, 16, 2.6, 2.5, 0.03)


## Destello de cuatro puntas en la hoja, para avisar de un ataque. Va con el arma (`holder`), en `at`.
static func glint(holder: Node3D, at: Vector3, color := Color("fff0b8")) -> void:
	var star := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var way := Vector3.UP.rotated(Vector3.BACK, i * PI * 0.5)
		var side := way.cross(Vector3.BACK) * 0.055
		for point: Vector3 in [way * (0.42 if i % 2 == 0 else 0.3), side, -side]:
			mesh.surface_add_vertex(point)
	mesh.surface_end()
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	skin.billboard_keep_scale = true
	skin.no_depth_test = true
	skin.albedo_color = color
	star.mesh = mesh
	star.material_override = skin
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(star)
	star.position = at
	star.scale = Vector3.ONE * 0.1
	var tween := star.create_tween()
	tween.tween_property(star, "scale", Vector3.ONE, 0.09).set_ease(Tween.EASE_OUT)
	tween.tween_property(star, "scale", Vector3.ONE * 0.05, 0.24).set_ease(Tween.EASE_IN)
	tween.tween_callback(star.queue_free)


## El daño, que sube y se borra. Los críticos, más grandes y dorados.
static func number(parent: Node, at: Vector3, amount: int, crit: bool, color := Color.WHITE) -> void:
	var label := Props.label(("%d!" if crit else "%d") % amount, Vector3.ZERO, 74 if crit else 50, Color("ffcf4a") if crit and color == Color.WHITE else color)
	parent.add_child(label)
	label.global_position = at
	label.scale = Vector3.ONE * 0.4
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "global_position", at + Vector3(0, 0.75, 0), 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.25)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.25)
	tween.tween_callback(label.queue_free)


## Estela que deja la hoja o la punta de la varita: une dónde han estado su base y su punta en las últimas centésimas.
class Trail extends MeshInstance3D:
	const LIFE := 0.13
	## Trozos en los que se parte lo que recorre la hoja en un fotograma: rápida, gira mucho y se verían las esquinas.
	const PIECES := 5
	## Lo que dura y de qué color es en la punta.
	var life := LIFE
	var tint := Color(0.85, 0.93, 1.0, 0.42)
	var _points: Array[Array] = []
	var _time := 0.0

	func _init() -> void:
		mesh = ImmediateMesh.new()
		top_level = true
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		material_override = m

	func step(delta: float, on: bool, base: Vector3, tip: Vector3) -> void:
		_time += delta
		if on:
			_points.append([_time, base, tip])
		while not _points.is_empty() and _points[0][0] < _time - life:
			_points.pop_front()
		var im := mesh as ImmediateMesh
		im.clear_surfaces()
		if _points.size() < 2:
			return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var last := _points.size() - 1
		for i in last:
			for j in PIECES:
				_edge(im, i, float(j) / PIECES)
		_edge(im, last - 1, 1.0)
		im.surface_end()

	## Un corte de la cinta, entre los puntos i e i + 1, por una curva que pasa por todos.
	func _edge(im: ImmediateMesh, i: int, k: float) -> void:
		var a: Array = _points[maxi(i - 1, 0)]
		var b: Array = _points[i]
		var c: Array = _points[i + 1]
		var d: Array = _points[mini(i + 2, _points.size() - 1)]
		var base := (b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], k)
		var tip := (b[2] as Vector3).cubic_interpolate(c[2], a[2], d[2], k)
		var alpha := clampf(1.0 - (_time - lerpf(b[0], c[0], k)) / life, 0.0, 1.0)
		# Se estrecha hacia la cola.
		im.surface_set_color(Color(tint, alpha * tint.a * 0.12))
		im.surface_add_vertex(base.lerp(tip, lerpf(0.75, 0.25, alpha)))
		im.surface_set_color(Color(tint, alpha * tint.a))
		im.surface_add_vertex(tip)
