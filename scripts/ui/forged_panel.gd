class_name ForgedPanel
extends PanelContainer
## Panel de piedra con el canto de bronce (assets/shaders/marco.gdshader).


## `padding`: lo que se separa el contenido del borde; `edge`, lo ancho del canto; `plate`, las placas de las esquinas.
func _init(padding := 22, edge := 9.0, plate := 20.0) -> void:
	var room := StyleBoxEmpty.new()
	room.set_content_margin_all(padding)
	add_theme_stylebox_override("panel", room)
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/marco.gdshader")
	look.set_shader_parameter("edge", edge)
	look.set_shader_parameter("plate", plate)
	material = look


## Se vuelve a dibujar cada vez que cambia de tamaño.
func _draw() -> void:
	(material as ShaderMaterial).set_shader_parameter("size", size)
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
