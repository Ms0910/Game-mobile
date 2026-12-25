class_name ExperienceBar
extends Control
## La experiencia hacia el nivel siguiente, en su canal de bronce con una muesca cada décima parte.

const SIZE := Vector2(716, 23)
## El canal dentro del dibujo (partes de su tamaño).
const CANAL := Rect2(18.0 / 728.0, 8.0 / 24.0, 692.0 / 728.0, 8.0 / 24.0)
const FILL_TIME := 0.45

var _look := ShaderMaterial.new()
var _level: Label
var _count: Label
var _tween: Tween
var _shown_level := 0
## Lo llena que está dibujada, de 0 a 1.
var _part := 0.0:
	set(value):
		_part = value
		_look.set_shader_parameter("part", value)


func _init() -> void:
	custom_minimum_size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var canal := ColorRect.new()
	canal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canal.anchor_left = CANAL.position.x
	canal.anchor_top = CANAL.position.y
	canal.anchor_right = CANAL.end.x
	canal.anchor_bottom = CANAL.end.y
	# Se mete un poco por debajo del aro.
	canal.offset_top = -1.0
	canal.offset_bottom = 1.0
	_look.shader = preload("res://assets/shaders/experiencia.gdshader")
	canal.material = _look
	canal.show_behind_parent = true
	add_child(canal)
	_level = _text(HORIZONTAL_ALIGNMENT_LEFT)
	_count = _text(HORIZONTAL_ALIGNMENT_RIGHT)


func _ready() -> void:
	resized.connect(func(): _look.set_shader_parameter("size", size * CANAL.size))
	Game.experience_changed.connect(refresh)
	refresh()
	# De entrada, ya llena.
	if _tween:
		_tween.kill()
	_part = part()


## La parte del nivel que se lleva (1 en el último).
static func part() -> float:
	var needed := Game.experience_needed()
	return clampf(Game.experience / float(needed), 0.0, 1.0) if needed > 0 else 1.0


func refresh() -> void:
	var needed := Game.experience_needed()
	_level.text = "Nivel %d" % Game.level
	_count.text = "%d / %d" % [Game.experience, needed] if needed > 0 else "Nivel máximo"
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if Game.level > _shown_level and _shown_level > 0:
		# Sube de nivel: se llena, y empieza otra vez.
		_tween.tween_property(self, "_part", 1.0, FILL_TIME * 0.5)
		_tween.tween_property(self, "_part", 0.0, 0.0)
	_shown_level = Game.level
	_tween.tween_property(self, "_part", part(), FILL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func about() -> Array:
	var needed := Game.experience_needed()
	return ["Nivel %d" % Game.level, "", "Te faltan %d de experiencia para el nivel %d." % [needed - Game.experience, Game.level + 1] if needed > 0 else "Es el nivel máximo."]


func _draw() -> void:
	draw_texture_rect(ActionBar.art("experiencia"), Rect2(Vector2.ZERO, size), false)


func _text(side: HorizontalAlignment) -> Label:
	var label := IronTheme.label("", 16, IronTheme.TEXT, true)
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.95))
	label.add_theme_constant_override("outline_size", 5)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 28.0
	label.offset_right = -28.0
	add_child(label)
	return label
