extends Control
## Fondo animado: degradado nocturno, siluetas de árboles y esporas flotando.
## Arte provisional dibujado por código; se sustituirá por ilustraciones.

const SPORE_COUNT := 40

var _spores: Array[Dictionary] = []
var _trees: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in SPORE_COUNT:
		_spores.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"speed": rng.randf_range(0.01, 0.035),
			"size": rng.randf_range(1.5, 4.0),
			"phase": rng.randf() * TAU,
			"green": rng.randf() < 0.6,
		})
	for i in 9:
		_trees.append({
			"x": rng.randf(),
			"w": rng.randf_range(0.10, 0.2),
			"h": rng.randf_range(0.18, 0.34),
			"shade": rng.randf_range(0.0, 1.0),
		})


func _process(delta: float) -> void:
	_time += delta
	for s in _spores:
		s["y"] -= s["speed"] * delta
		if s["y"] < -0.02:
			s["y"] = 1.02
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var bands := 24
	for i in bands:
		var t := float(i) / bands
		var c := UITheme.BG_TOP.lerp(UITheme.BG_BOTTOM, t)
		draw_rect(Rect2(0, h * t, w, h / bands + 1.0), c)

	# Luna.
	draw_circle(Vector2(w * 0.82, h * 0.08), 46.0, Color(0.95, 0.9, 1.0, 0.06))
	draw_circle(Vector2(w * 0.82, h * 0.08), 30.0, Color(0.95, 0.92, 1.0, 0.16))

	# Siluetas de árboles al fondo (triángulos apilados).
	for tree in _trees:
		var base_x: float = tree["x"] * w
		var tw: float = tree["w"] * w
		var th: float = tree["h"] * h
		var col := Color(0.04, 0.09, 0.07, 0.55 + 0.3 * tree["shade"])
		for layer in 3:
			var lw := tw * (1.0 - layer * 0.22)
			var top := h - th * (0.45 + layer * 0.28)
			var bottom := h - th * (0.1 + layer * 0.25)
			draw_colored_polygon(PackedVector2Array([
				Vector2(base_x - lw * 0.5, bottom),
				Vector2(base_x + lw * 0.5, bottom),
				Vector2(base_x, top),
			]), col)
		draw_rect(Rect2(base_x - tw * 0.05, h - th * 0.12, tw * 0.1, th * 0.12), col)

	for s in _spores:
		var px: float = s["x"] * w + sin(_time * 0.8 + s["phase"]) * 12.0
		var py: float = s["y"] * h
		var alpha := 0.35 + 0.35 * sin(_time * 2.0 + s["phase"])
		var base_col: Color = UITheme.GLOW if s["green"] else UITheme.ACCENT_LIGHT
		draw_circle(Vector2(px, py), s["size"] * 2.5, Color(base_col, alpha * 0.18))
		draw_circle(Vector2(px, py), s["size"], Color(base_col, alpha))
