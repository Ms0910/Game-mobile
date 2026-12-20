extends Control
## El hongo ancestral que se toca para ganar esporas.
## Dibujado por código como marcador de posición hasta tener el arte final.

signal tapped(at_position: Vector2)

var _time := 0.0
var _squish := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 330)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_squish = 1.0
		tapped.emit(event.position)
		accept_event()


func _process(delta: float) -> void:
	_time += delta
	_squish = move_toward(_squish, 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.55)
	var scale_base := minf(size.x, size.y) / 330.0
	var pulse := 1.0 + 0.02 * sin(_time * 2.2)
	var sx := scale_base * pulse * (1.0 + 0.10 * _squish)
	var sy := scale_base * pulse * (1.0 - 0.12 * _squish)

	# Halo mágico.
	for i in 4:
		var r := (150.0 - i * 28.0) * scale_base * pulse
		draw_circle(center, r, Color(UITheme.ACCENT, 0.05 + i * 0.03))

	# Pie.
	var stem_w := 62.0 * sx
	var stem_h := 120.0 * sy
	var stem_top := center.y - 10.0 * sy
	_draw_ellipse(Vector2(center.x, stem_top + stem_h), Vector2(stem_w * 0.75, 12.0 * sy), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(center.x - stem_w * 0.5, stem_top, stem_w, stem_h), Color("e9dfc8"))
	_draw_ellipse(Vector2(center.x, stem_top + stem_h), Vector2(stem_w * 0.5, 10.0 * sy), Color("d5c8ac"))
	# Ojos amables del espíritu.
	var eye_y := stem_top + stem_h * 0.42
	var blink := 0.15 if fmod(_time, 4.0) < 0.12 else 1.0
	_draw_ellipse(Vector2(center.x - 13.0 * sx, eye_y), Vector2(5.0 * sx, 7.0 * sy * blink), Color("2a1e4d"))
	_draw_ellipse(Vector2(center.x + 13.0 * sx, eye_y), Vector2(5.0 * sx, 7.0 * sy * blink), Color("2a1e4d"))

	# Sombrero.
	var cap_center := Vector2(center.x, center.y - 10.0 * sy)
	var cap_radius := Vector2(130.0 * sx, 95.0 * sy)
	var cap_points := PackedVector2Array()
	for i in 33:
		var angle := PI + PI * float(i) / 32.0
		cap_points.append(cap_center + Vector2(cos(angle) * cap_radius.x, sin(angle) * cap_radius.y))
	cap_points.append(cap_center + Vector2(cap_radius.x * 0.95, 14.0 * sy))
	cap_points.append(cap_center + Vector2(-cap_radius.x * 0.95, 14.0 * sy))
	draw_colored_polygon(cap_points, UITheme.ACCENT)
	_draw_ellipse(cap_center + Vector2(0, 8.0 * sy), Vector2(cap_radius.x * 0.95, 12.0 * sy), UITheme.ACCENT.darkened(0.35))
	# Brillo del sombrero.
	_draw_ellipse(cap_center + Vector2(-40.0 * sx, -55.0 * sy), Vector2(38.0 * sx, 14.0 * sy), Color(1, 1, 1, 0.12))

	# Manchas bioluminiscentes.
	var glow := 0.75 + 0.25 * sin(_time * 3.0)
	var spots := [Vector2(-60, -40), Vector2(-10, -70), Vector2(45, -45), Vector2(90, -15), Vector2(-95, -10), Vector2(15, -25)]
	var sizes := [14.0, 11.0, 15.0, 9.0, 8.0, 7.0]
	for i in spots.size():
		var p: Vector2 = cap_center + Vector2(spots[i].x * sx, spots[i].y * sy)
		draw_circle(p, sizes[i] * 1.8 * scale_base, Color(UITheme.GLOW, 0.15 * glow))
		draw_circle(p, sizes[i] * scale_base, Color("f3d9ff").lerp(UITheme.GLOW, 0.3 * glow))


func _draw_ellipse(c: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * float(i) / 24.0
		points.append(c + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
