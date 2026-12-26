class_name Grass
extends RefCounted
## Las mallas de la hierba: una mata de briznas de verdad, con dos detalles (de cerca y de lejos), y otra de flores. Dónde va cada
## una lo decide Scenery; el viento y lo demás, assets/shaders/hierba.gdshader.

## Desde qué distancia se cambia por la de lejos (m).
const NEAR := 20.0
## Lo que abarca una mata, y lo que mide una brizna (alto y ancho).
const WIDE := 0.46
const BLADE := Vector2(0.42, 0.014)

static var look: ShaderMaterial
static var _made := {}


## «cerca», «lejos», «flores» o «espadanas».
static func mesh(kind: String) -> Mesh:
	if look == null:
		look = ShaderMaterial.new()
		look.shader = load("res://assets/shaders/hierba.gdshader")
	if not _made.has(kind):
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"cerca":
				for i in 24:
					_blade(tool, rng, _spread(rng, i, 24), 3, 1.0)
			"lejos":
				for i in 9:
					_blade(tool, rng, _spread(rng, i, 9), 1, 2.5)
			"flores":
				for i in 5:
					_flower(tool, rng, _spread(rng, i, 5))
			"espadanas":
				for i in 15:
					_blade(tool, rng, _spread(rng, i, 15) * 0.8, 4, 1.5, 4.2)
				for i in 4:
					_cattail(tool, rng, _spread(rng, i, 4) * 0.7)
		tool.set_material(look)
		_made[kind] = tool.commit()
	return _made[kind]


static func _spread(rng: RandomNumberGenerator, i: int, of: int) -> Vector2:
	return Vector2.from_angle(i * 2.4 + rng.randf()) * sqrt((i + rng.randf()) / of) * WIDE


static func _blade(tool: SurfaceTool, rng: RandomNumberGenerator, root: Vector2, parts: int, thick: float, high := 1.0) -> void:
	var turn := rng.randf() * TAU
	var side := Vector3(cos(turn), 0, sin(turn))
	var front := Vector3(-side.z, 0, side.x)
	var tall := BLADE.x * rng.randf_range(0.55, 1.25) * high
	var lean := rng.randf_range(0.10, 0.55 / high + 0.12) * tall
	var wide := BLADE.y * thick * rng.randf_range(0.8, 1.3)
	var dice := rng.randf()
	var put := func(part: float, way: float) -> void:
		tool.set_normal((front + side * way * 0.5).normalized())
		tool.set_uv(Vector2(way, part))
		tool.set_uv2(root)
		tool.set_color(Color(1, 1, 1, dice))
		tool.add_vertex(Vector3(root.x, 0, root.y) + front * lean * part * part + Vector3.UP * tall * part * (1.0 - 0.12 * part) + side * wide * way * (1.0 - part * part))
	for k in parts:
		var a := float(k) / parts
		var b := float(k + 1) / parts
		put.call(a, -1.0)
		put.call(a, 1.0)
		put.call(b, 0.0 if k == parts - 1 else 1.0)
		if k < parts - 1:
			put.call(a, -1.0)
			put.call(b, 1.0)
			put.call(b, -1.0)


## El tallo de una espadaña con su puro marrón (UV.y mayor que 2: lo pinta hierba.gdshader).
static func _cattail(tool: SurfaceTool, rng: RandomNumberGenerator, root: Vector2) -> void:
	var tall := rng.randf_range(1.35, 2.0)
	var dice := rng.randf()
	var foot := Vector3(root.x, 0, root.y)
	var ring := func(y: float, r: float, k: int, kind: float) -> void:
		var a := TAU * k / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		tool.set_normal(out)
		tool.set_uv(Vector2(0.6, kind if kind > 2.0 else y / tall))
		tool.set_uv2(root)
		tool.set_color(Color(1, 1, 1, dice))
		tool.add_vertex(foot + out * r + Vector3.UP * y)
	for part: Array in [[0.0, 0.008, tall, 0.005, 0.0], [tall, 0.012, tall + 0.02, 0.026, 2.5], [tall + 0.02, 0.026, tall + 0.22, 0.026, 2.5], [tall + 0.22, 0.026, tall + 0.25, 0.006, 2.5], [tall + 0.25, 0.005, tall + 0.38, 0.001, 2.2]]:
		for k in 5:
			for one: Array in [[0, k], [1, k], [0, k + 1], [0, k + 1], [1, k], [1, k + 1]]:
				ring.call(part[one[0] * 2], part[one[0] * 2 + 1], one[1], part[4])


## Tallo y corola: seis pétalos en un disco que mira hacia arriba, algo vencido.
static func _flower(tool: SurfaceTool, rng: RandomNumberGenerator, root: Vector2) -> void:
	var tall := rng.randf_range(0.26, 0.46)
	var dice := rng.randf()
	var turn := rng.randf() * TAU
	var tilt := Vector3(cos(turn), 0, sin(turn)) * 0.45
	var up := (Vector3.UP + tilt).normalized()
	var right := up.cross(Vector3.FORWARD).normalized()
	var ahead := right.cross(up)
	var foot := Vector3(root.x, 0, root.y)
	var put := func(at: Vector3, uv: Vector2, normal: Vector3) -> void:
		tool.set_normal(normal)
		tool.set_uv(uv)
		tool.set_uv2(root)
		tool.set_color(Color(1, 1, 1, dice))
		tool.add_vertex(foot + at)
	var top := Vector3.UP * tall
	put.call(-right * 0.004, Vector2(-1, 0), ahead)
	put.call(right * 0.004, Vector2(1, 0), ahead)
	put.call(top, Vector2(0, 1), ahead)
	var size := rng.randf_range(0.022, 0.034)
	for i in 6:
		var a := TAU * i / 6.0
		var middle := (right * cos(a) + ahead * sin(a)) * size
		var across := (right * -sin(a) + ahead * cos(a)) * size * 0.42
		put.call(top + up * 0.004, Vector2(0.0, 1.1), up)
		put.call(top + middle * 0.75 + across + up * 0.010, Vector2(1.0, 1.1), up)
		put.call(top + middle + up * 0.006, Vector2(1.0, 1.1), up)
		put.call(top + up * 0.004, Vector2(0.0, 1.1), up)
		put.call(top + middle + up * 0.006, Vector2(1.0, 1.1), up)
		put.call(top + middle * 0.75 - across + up * 0.010, Vector2(1.0, 1.1), up)
