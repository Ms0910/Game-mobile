class_name SkillCore
extends PanelContainer
## El centro de la barra: las casillas de las habilidades, en dos grupos con sitio en medio para la cabeza del dragón, y debajo la
## experiencia. Los números del teclado (Controls.SKILLS) las usan, estén como estén las alas.

signal used(id: String, on: bool)
## Han hecho clic en esa casilla con el libro de hechizos abierto.
signal picked(place: int)

## Sitio que se deja para la cabeza.
const GAP := 116.0
## Lo que mide el dibujo del marco, lo que se deja a cada lado al estirarlo, y lo que separa el contenido del borde.
const ART_SIZE := Vector2(792, 128)
const ART_END := 120.0
const PADDING := {"left": 38, "right": 38, "top": 17, "bottom": 20}

var slots: Array[SkillSlot] = []
var experience: ExperienceBar


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var room := StyleBoxEmpty.new()
	for side: String in PADDING:
		room.set("content_margin_" + side, PADDING[side])
	add_theme_stylebox_override("panel", room)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	box.add_child(row)
	var count := Game.skill_bar.size()
	for i in count:
		if i == ceili(count / 2.0):
			var gap := Control.new()
			gap.custom_minimum_size.x = GAP
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(gap)
		var slot := SkillSlot.new(i, Game.skill_bar[i])
		slot.used.connect(used.emit)
		slot.picked.connect(picked.emit)
		slots.append(slot)
		row.add_child(slot)
	experience = ExperienceBar.new()
	box.add_child(experience)


func _ready() -> void:
	Game.skills_changed.connect(_refresh)


## Pone lo que diga Game.skill_bar.
func _refresh() -> void:
	for slot in slots:
		if slot.id != Game.skill_bar[slot.place]:
			slot.put(Game.skill_bar[slot.place])


## Cómo está una habilidad: ver Player.skill_state.
func set_state(id: String, state: Dictionary) -> void:
	for slot in slots:
		if slot.id == id:
			slot.set_state(state)


## El marco, con las puntas enteras y el medio estirado si hace falta.
func _draw() -> void:
	var art := ActionBar.art("nucleo")
	var fine := art.get_width() / ART_SIZE.x
	var middle := size.x - ART_END * 2.0
	var from := 0.0
	var at := 0.0
	for part: Array in [[ART_END, ART_END], [ART_SIZE.x - ART_END * 2.0, middle], [ART_END, ART_END]]:
		draw_texture_rect_region(art, Rect2(at, 0.0, part[1], size.y), Rect2(from * fine, 0.0, part[0] * fine, art.get_height()))
		from += part[0]
		at += part[1]


func _unhandled_input(event: InputEvent) -> void:
	# Con el libro abierto, los números son suyos: ponen el hechizo elegido.
	if SkillSlot.editing:
		return
	for slot in slots:
		if event.is_action_pressed(Controls.SKILLS[slot.place]):
			slot.hold(true)
			get_viewport().set_input_as_handled()
			return


## Soltar cuenta siempre, aunque mientras tanto se haya abierto una pantalla.
func _input(event: InputEvent) -> void:
	for slot in slots:
		if slot.is_held() and event.is_action_released(Controls.SKILLS[slot.place]):
			slot.hold(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for slot in slots:
			slot.hold(false)
