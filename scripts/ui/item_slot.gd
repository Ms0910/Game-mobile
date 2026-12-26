class_name ItemSlot
extends Button
## Casilla cuadrada con el icono de un objeto y el canto del color de su rareza. Vacía, enseña la silueta de lo que va en ella.
## Los iconos los hace art/iconos/crear_iconos.gd.

## Han pedido usarlo (clic derecho o doble clic): ponérselo o quitárselo.
signal used

const ICONS := "res://assets/textures/iconos/%s.png"
## Por debajo de este lado, el canto y el número son más finos.
const SMALL_SIDE := 70.0
## Lo que se enseña, oscuro, en cada hueco vacío (en el del arma, la primera de su clase).
const GHOSTS := {"cabeza": "yelmo_ceniza", "collar": "colgante_bellota", "espalda": "capa_hojas", "armadura": "armadura_iniciado",
	"arma": "", "anillo": "anillo_ambar", "abalorio": "saquito_esporas"}

## Objeto que hay (0: ninguno) y hueco del equipo que es ("" en la mochila).
var uid := 0
var slot := ""
var chosen := false

var _id := ""
var _level := 0
var _edge := 3.0
var _digits := 16

static var _glows := {}
## Los iconos ya cargados: si no los guardara nadie, se borrarían antes de dibujarse.
static var _icons := {}


func _init(side := 76.0, gear_slot := "") -> void:
	slot = gear_slot
	custom_minimum_size = Vector2.ONE * side
	if side < SMALL_SIDE:
		_edge = 2.0
		_digits = 13 if side > 44.0 else 12
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## El icono de un objeto (null si aún no se ha hecho).
static func icon_of(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load(ICONS % id) if ResourceLoader.exists(ICONS % id) else null
	return _icons[id]


func put(item: Dictionary, is_chosen := false) -> void:
	uid = item.get("uid", 0)
	_id = item.get("id", "")
	_level = item.get("level", 0)
	chosen = is_chosen
	queue_redraw()


func item_id() -> String:
	return _id


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or uid == 0:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT or (click.button_index == MOUSE_BUTTON_LEFT and click.double_click):
		accept_event()
		used.emit()


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	var inside := all.grow(-_edge)
	draw_rect(all, Color(0, 0, 0, 0.85))
	var border := Color("4a3b27")
	if _id != "":
		var def := Equipment.definition(_id)
		var color: Color = GameData.RARITIES[def["rarity"]]["color"]
		border = color.darkened(0.2)
		draw_texture_rect(_glow(def["rarity"], color), inside, false)
		var picture := icon_of(_id)
		var foreign := uid != 0 and not Game.equipment.can_wear(uid)
		if picture:
			draw_texture_rect(picture, inside.grow(-_edge), false, Color(0.55, 0.40, 0.40) if foreign else Color.WHITE)
		else:
			draw_string(IronTheme.font(true), Vector2(_edge, size.y * 0.6), def["name"].left(6), HORIZONTAL_ALIGNMENT_CENTER, size.x - _edge * 2.0, 15, color)
		var number := str(_level)
		var at := Vector2(size.x - _edge - 4.0 - number.length() * _digits * 0.53, size.y - _edge - 4.0)
		draw_string_outline(IronTheme.font(true), at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, _digits, 6, Color(0, 0, 0, 0.9))
		draw_string(IronTheme.font(true), at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, _digits, IronTheme.TEXT)
		if foreign:
			# No es para su clase: tachado, arriba a la derecha.
			var spot := Vector2(size.x - _edge - 10.0, _edge + 10.0)
			draw_circle(spot, 7.0, Color(0, 0, 0, 0.8), true, -1.0, true)
			draw_circle(spot, 6.0, IronTheme.WORSE, false, 2.0, true)
			draw_line(spot + Vector2(-4, -4), spot + Vector2(4, 4), IronTheme.WORSE, 2.0, true)
	else:
		draw_rect(inside, Color("14110f"))
		if slot != "":
			var ghost := icon_of(GHOSTS[slot] if slot != "arma" else Game.class_data()["gear"]["equipped"][0])
			if ghost:
				draw_texture_rect(ghost, inside.grow(-8.0), false, Color(0.16, 0.14, 0.12, 0.75))
	# El canto, y una sombra por dentro para que se vea hundida.
	draw_rect(inside.grow(-1.0), Color(0, 0, 0, 0.45), false, 3.0)
	draw_rect(all.grow(-_edge * 0.5), border, false, _edge)
	if chosen:
		draw_rect(all.grow(-1.0), IronTheme.GOLD, false, 3.0)
		draw_rect(inside.grow(-1.0), Color(IronTheme.GOLD, 0.35), false, 3.0)
	if is_hovered() and (uid != 0 or slot != ""):
		draw_rect(inside, Color(1.0, 0.92, 0.7, 0.13))


## Fondo: un resplandor del color de la rareza que se apaga hacia los lados.
static func _glow(rarity: String, color: Color) -> Texture2D:
	if not _glows.has(rarity):
		var fade := Gradient.new()
		fade.colors = PackedColorArray([color.darkened(0.58), color.darkened(0.86)])
		var spot := GradientTexture2D.new()
		spot.gradient = fade
		spot.fill = GradientTexture2D.FILL_RADIAL
		spot.fill_from = Vector2(0.5, 0.45)
		spot.fill_to = Vector2(1.0, 1.0)
		_glows[rarity] = spot
	return _glows[rarity]
