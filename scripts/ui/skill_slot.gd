class_name SkillSlot
extends Button
## Casilla de una habilidad: su icono, su número, lo que le falta para poder repetirla y si ahora se puede usar. Se mantiene
## pulsada con el ratón o con su número. Vacía, no hace nada.

signal used(id: String, on: bool)
## Con el libro de poderes abierto, han hecho clic en ella.
signal picked(place: int)

const SIDE := 60.0
## El hueco del marco, y el lado del dibujo entero (px del dibujo).
const HOLE := 44.0 / 64.0
const KEY_SIZE := 17
## Los fondos: de la habilidad, y de la casilla vacía.
const BACK := Color("2b2119")
const EMPTY := Color("120f0d")
const MAGIC := Color("6fe0a0")

## Con el libro de poderes abierto: las casillas no se usan, se cambian. Se arrastra de una a otra; fuera de la barra, se quita.
static var editing := false

## Habilidad que hay (GameData.SKILLS o SPELLS), "" si ninguna, y su sitio en la barra, desde 0.
var id := ""
var place := 0

var _icon: Texture2D
var _held := false
var _wait := 0.0
var _every := 0.0
var _usable := true
var _active := false
## Destello al volver a estar lista, de 1 a 0.
var _flash := 0.0
var _flash_tween: Tween
## Se la están llevando.
var _dragged := false

static var _fade: GradientTexture2D


func _init(at: int, skill := "") -> void:
	place = at
	custom_minimum_size = Vector2.ONE * SIDE
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(hold.bind(true))
	button_up.connect(hold.bind(false))
	put(skill)


func _ready() -> void:
	Game.equipment_changed.connect(_find_icon)


## Pone otra habilidad en la casilla ("" la vacía).
func put(skill: String) -> void:
	hold(false)
	id = skill
	set_state({})
	_find_icon()


## Pulsa o suelta la casilla.
func hold(on: bool) -> void:
	if on and editing:
		picked.emit(place)
		return
	if on == _held or (on and id == ""):
		return
	_held = on
	queue_redraw()
	used.emit(id, on)


func is_held() -> bool:
	return _held


## `state`: los segundos que faltan («wait») de los que tarda en volver («every»), si se puede usar («usable») y si está en marcha
## («active»). Lo que no venga, como si nada.
func set_state(state: Dictionary) -> void:
	var wait: float = state.get("wait", 0.0)
	var usable: bool = state.get("usable", true)
	var active: bool = state.get("active", false)
	_every = state.get("every", 0.0)
	if wait <= 0.0 and _wait > 0.0:
		_shine()
	if wait == _wait and usable == _usable and active == _active:
		return
	_wait = wait
	_usable = usable
	_active = active
	queue_redraw()


## Lo que le falta para poder usarse otra vez, de 1 a 0.
func cooldown() -> float:
	return clampf(_wait / _every, 0.0, 1.0) if _every > 0.0 else 0.0


func is_usable() -> bool:
	return _usable


## El texto de su tarjeta.
func about() -> Array:
	if id == "":
		return ["Casilla libre", "Tecla %s" % key_text(), "Pon aquí una habilidad desde tu libro de poderes (tecla H)."]
	var data := GameData.skill(id)
	if editing:
		return [data["name"], "Tecla %s" % key_text(), "Arrástrala a otra casilla para cambiarla de sitio. Clic derecho: la quita."]
	if GameData.SPELLS.has(id):
		return [data["name"], "Tecla %s  ·  %d de energía  ·  %s s" % [key_text(), data["cost"], SpellBook.number(data["every"])], data["text"]]
	return [data["name"], "Tecla %s  ·  %s" % [key_text(), data["key"]], data["text"]]


func key_text() -> String:
	return str((place + 1) % 10)


func _find_icon() -> void:
	_icon = null
	if id != "":
		_icon = icon_of(id)
	queue_redraw()


## El dibujo de una habilidad. Atacar enseña el arma que se lleva o, sin ella, la primera de su clase.
static func icon_of(skill: String) -> Texture2D:
	var piece: String = GameData.skill(skill)["icon"]
	if piece != "":
		return ActionBar.art(piece)
	var arm := Game.equipment.id_of(Game.equipment.equipped_uid("arma"))
	return ItemSlot.icon_of(arm if arm != "" else Game.class_data()["gear"]["equipped"][0])


# --- Cambiarla de sitio, con el libro abierto --------------------------------------------

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if editing and id != "" and click and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		Game.set_skill(place, "")


func _get_drag_data(_at: Vector2) -> Variant:
	if not editing or id == "":
		return null
	_dragged = true
	set_drag_preview(ghost(id))
	return {"skill": id}


func _can_drop_data(_at: Vector2, what: Variant) -> bool:
	return editing and what is Dictionary and what.has("skill")


func _drop_data(_at: Vector2, what: Variant) -> void:
	Game.set_skill(place, what["skill"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _dragged:
		_dragged = false
		if not is_drag_successful():
			Game.set_skill(place, "")


## Lo que se ve en el puntero al arrastrarla.
static func ghost(skill: String) -> Control:
	var holder := Control.new()
	var picture := TextureRect.new()
	picture.texture = icon_of(skill)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.size = Vector2.ONE * 46.0
	picture.position = -picture.size * 0.5
	picture.modulate = Color(1.2, 1.2, 1.2, 0.9)
	holder.add_child(picture)
	return holder


func _shine() -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(to: float):
		_flash = to
		queue_redraw(), 1.0, 0.0, 0.35).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var inside := Rect2(Vector2.ZERO, size).grow(-size.x * (1.0 - HOLE) * 0.5)
	draw_rect(inside.grow(1.0), Color.BLACK)
	draw_texture_rect(_back(), inside, false, BACK * 1.6 if id != "" else EMPTY * 1.6)
	if _icon:
		var shade := Color(1.3, 1.27, 1.2) if _usable else Color(0.32, 0.30, 0.30)
		draw_texture_rect(_icon, inside.grow(-1.0 if _held else 1.0), false, shade)
	if _active:
		draw_rect(inside, Color(MAGIC, 0.16))
		draw_rect(inside.grow(-1.0), Color(MAGIC, 0.7), false, 2.0)
	if cooldown() > 0.0:
		draw_colored_polygon(_pie(inside, cooldown()), Color(0.02, 0.02, 0.03, 0.72))
		if _wait >= 1.0:
			_write(str(ceili(_wait)), inside.get_center() + Vector2(0, 8), 22, IronTheme.TEXT)
	if _held:
		draw_rect(inside, Color(0, 0, 0, 0.25))
	elif is_hovered() and (id != "" or editing):
		draw_rect(inside, Color(1.0, 0.92, 0.7, 0.14))
	if _flash > 0.0:
		draw_rect(inside, Color(1.0, 0.93, 0.75, _flash * 0.5))
	draw_texture_rect(ActionBar.art("casilla"), Rect2(Vector2.ZERO, size), false)
	_write(key_text(), Vector2(inside.position.x + 8.0, inside.position.y + 15.0), KEY_SIZE, IronTheme.GOLD if id != "" else IronTheme.DIM.darkened(0.3))


## Escribe centrado en `at`, con borde.
func _write(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var font := IronTheme.font(true)
	at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## El trozo de `box` que queda por pasar, como la aguja de un reloj desde las doce.
static func _pie(box: Rect2, part: float) -> PackedVector2Array:
	var middle := box.get_center()
	var half := box.size * 0.5
	var points := PackedVector2Array([middle])
	var from := 1.0 - minf(part, 0.999)
	var corners: Array[float] = [0.125, 0.375, 0.625, 0.875]
	var turns: Array[float] = [from]
	for corner in corners:
		if corner > from:
			turns.append(corner)
	turns.append(1.0)
	for turn in turns:
		var way := Vector2.UP.rotated(turn * TAU)
		points.append(middle + way * minf(half.x / maxf(absf(way.x), 0.0001), half.y / maxf(absf(way.y), 0.0001)))
	return points


## Fondo que se apaga hacia los lados.
static func _back() -> Texture2D:
	if _fade == null:
		var tones := Gradient.new()
		tones.colors = PackedColorArray([Color.WHITE, Color(0.28, 0.28, 0.28)])
		_fade = GradientTexture2D.new()
		_fade.gradient = tones
		_fade.fill = GradientTexture2D.FILL_RADIAL
		_fade.fill_from = Vector2(0.5, 0.42)
		_fade.fill_to = Vector2(1.0, 1.0)
	return _fade
