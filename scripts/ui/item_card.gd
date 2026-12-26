class_name ItemCard
extends ForgedPanel
## Tarjeta que sale al pasar el ratón por un objeto (lo que da y en qué cambia lo que se lleva puesto) o por una estadística.

const WIDTH := 280.0
const GAP := 10.0

## Sale encima de lo que explica, y no al lado.
var above := false

var _title: Label
var _sub: Label
var _body: RichTextLabel


func _init() -> void:
	super(13, 3.0, 0.0)
	(material as ShaderMaterial).set_shader_parameter("alpha", 1.0)


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	custom_minimum_size = Vector2(WIDTH, 0)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	_title = IronTheme.label("", IronTheme.SIZE - 2, IronTheme.TEXT, true)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)
	_sub = IronTheme.label("", IronTheme.SMALL - 3, IronTheme.DIM)
	box.add_child(_sub)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_font_override("normal_font", IronTheme.font())
	_body.add_theme_font_override("italics_font", IronTheme.font())
	_body.add_theme_font_size_override("normal_font_size", IronTheme.SMALL - 2)
	_body.add_theme_font_size_override("italics_font_size", IronTheme.SMALL - 3)
	_body.add_theme_color_override("default_color", IronTheme.TEXT)
	box.add_child(_body)


## Un objeto que se tiene.
func show_item(uid: int, beside: Control) -> void:
	var gear: Equipment = Game.equipment
	var def := gear.def_of(uid)
	if def.is_empty():
		visible = false
		return
	var worn := gear.is_equipped(uid)
	var rarity: Dictionary = GameData.RARITIES[def["rarity"]]
	var lines: Array[String] = []
	var stats := gear.stats_of(uid)
	for stat: String in stats:
		lines.append(CharacterPanel.stat_change(stat, float(stats[stat])))
	var other := gear.equipped_def(def["slot"])
	var no := Game.refusal(gear.id_of(uid))
	if no != "":
		lines.append("")
		lines.append(_tint(owner_text(gear.id_of(uid)), IronTheme.WORSE))
	elif not worn:
		lines.append("")
		lines.append(_tint("Si te lo pones%s:" % ("" if other.is_empty() else " en vez de «%s»" % other["name"]), IronTheme.DIM))
		var diff := gear.compare(uid)
		for stat: String in diff:
			lines.append(_tint(CharacterPanel.stat_change(stat, diff[stat]), IronTheme.BETTER if diff[stat] > 0.0 else IronTheme.WORSE))
		if diff.is_empty():
			lines.append("Te quedas igual")
	lines.append("")
	lines.append("[i]%s[/i]" % _tint("«%s»" % def["desc"], IronTheme.GOLD))
	lines.append(_tint("La puedes vender o tirar" if no != "" else "Clic derecho: %s" % ("quitártelo" if worn else "ponértelo"), IronTheme.DIM))
	show_text(def["name"], "%s · %s · Nivel %d" % [GameData.GEAR_SLOTS[def["slot"]]["name"], rarity["name"], gear.level_of(uid)], "\n".join(lines),
		beside, rarity["color"])


## Para quién es un arma: «Solo para arqueros» ("" si es para todos).
static func owner_text(id: String) -> String:
	var who := GameData.class_for(GameData.GEAR[id]["model"]) if GameData.GEAR[id]["slot"] == "arma" else ""
	return "Solo para %ss" % str(GameData.CLASSES[who]["name"]).to_lower() if who != "" else ""


func show_text(title: String, sub: String, body: String, beside: Control, color := IronTheme.GOLD) -> void:
	_title.text = title
	_title.add_theme_color_override("font_color", color)
	_sub.text = sub
	_sub.visible = sub != ""
	_body.text = body
	visible = true
	reset_size()
	_place(beside)
	# El alto del texto no se sabe hasta que se coloca.
	await get_tree().process_frame
	if visible and is_instance_valid(beside):
		reset_size()
		_place(beside)


## Al lado de `beside`: a su derecha o, si no cabe, a su izquierda. O encima, si se ha pedido (`above`).
func _place(beside: Control) -> void:
	var view := get_viewport_rect().size
	var at := beside.get_global_rect()
	if above:
		global_position = Vector2(clampf(at.get_center().x - size.x * 0.5, GAP, view.x - size.x - GAP), maxf(at.position.y - size.y - GAP, GAP))
		return
	var x := at.end.x + GAP
	if x + size.x > view.x - GAP:
		x = at.position.x - size.x - GAP
	global_position = Vector2(maxf(x, GAP), clampf(at.position.y, GAP, maxf(view.y - size.y - GAP, GAP)))


static func _tint(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]
