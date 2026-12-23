class_name CombatFx
extends RefCounted
## Efectos del combate, sin lógica: chispas, números de daño, explosión del hechizo y estela de la espada. Cada
## uno se borra solo.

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


## Bola de luz que crece y se apaga, con sus chispas.
static func blast(parent: Node, at: Vector3, radius: float) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(MAGIC, 0.38)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var node := Props.mesh_node(ball, m, Vector3.ZERO, false)
	parent.add_child(node)
	node.global_position = at
	node.scale = Vector3.ONE * radius * 0.2
	var light := OmniLight3D.new()
	light.light_color = MAGIC
	light.light_energy = 3.0 * radius
	light.omni_range = radius * 4.0
	node.add_child(light)
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * radius, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(m, "albedo_color:a", 0.0, 0.28)
	tween.parallel().tween_property(light, "light_energy", 0.0, 0.28)
	tween.tween_callback(node.queue_free)
	burst(parent, at, MAGIC, int(14 + radius * 16), 2.5 + radius * 2.0, 2.0, 0.04)


## Estela que deja la hoja o la punta de la varita: une dónde han estado su base y su punta en las últimas centésimas.
class Trail extends MeshInstance3D:
	const LIFE := 0.13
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
		for i in _points.size():
			var a := clampf(1.0 - (_time - _points[i][0]) / life, 0.0, 1.0)
			im.surface_set_color(Color(tint, a * tint.a * 0.12))
			im.surface_add_vertex((_points[i][1] as Vector3).lerp(_points[i][2], 0.25))
			im.surface_set_color(Color(tint, a * tint.a))
			im.surface_add_vertex(_points[i][2])
		im.surface_end()
