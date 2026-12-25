class_name ActionBar
extends Control
## La barra de abajo: en el centro, las habilidades y la experiencia (SkillCore), que no se mueven nunca; a los lados, dos alas de
## dragón con los accesos a las pantallas (ActionWing); y en medio, la cabeza (DragonToggle), que al pulsarla las pliega o las
## despliega.
##
## Aquí no se hace nada de lo que se pide: solo se avisa. Lo que hay en cada casilla está en Game.skill_bar (GameData.SKILLS y SPELLS), y se cambia
## en el libro de hechizos (SpellBook); los accesos, en GameData.SYSTEMS.
## El arte se hace con art/barra/crear_barra.py.

## Han pulsado (`on`) o soltado una habilidad, con el ratón o con su número.
signal skill_used(id: String, on: bool)
## Han pulsado un acceso de las alas.
signal system_asked(id: String)

const ART := "res://assets/textures/barra/%s.png"
## Tamaño al que se ve: 1 = el de los dibujos. Las demás medidas de la barra van sin contar esto.
const SCALE := 0.72
## Lo que ocupa en la pantalla desde el borde de abajo, con la cabeza.
const HEIGHT := 186.0 * SCALE
const BELOW := 4.0
## Segundos que tardan las alas en abrirse o cerrarse del todo, y lo que tardan como poco si se corta a medias.
const FOLD_TIME := 0.32
const FOLD_LEAST := 0.14
const HEAD := Vector2(164, 160)
## Lo que sube la cabeza sobre el borde de abajo del marco.
const HEAD_UP := 24.0
## Lo que se meten las alas por detrás del marco.
const TUCK := 34.0

## Si las alas están desplegadas, o yendo hacia ello. Manda sobre las dos.
var unfolded := true
## Lo abiertas que están ahora: de 0 (plegadas) a 1.
var spread := 1.0:
	set(value):
		spread = clampf(value, 0.0, 1.0)
		for wing in _wings:
			wing.spread = spread

var core: SkillCore
var dragon: DragonToggle

var _wings: Array[ActionWing] = []
var _tween: Tween
var _card: ItemCard

## Las imágenes ya cargadas.
static var _art := {}


static func art(piece: String) -> Texture2D:
	if not _art.has(piece):
		_art[piece] = load(ART % piece)
	return _art[piece]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Abajo y en el centro, con el ancho del marco: las alas salen de él hacia los lados.
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_top = -BELOW
	offset_bottom = -BELOW
	# Encoge hacia el borde de abajo, sin dejar de estar centrada.
	scale = Vector2.ONE * SCALE
	resized.connect(func(): pivot_offset = Vector2(size.x * 0.5, size.y))


func _ready() -> void:
	core = SkillCore.new()
	for side: float in [-1.0, 1.0]:
		var wing := ActionWing.new(side)
		wing.asked.connect(system_asked.emit)
		_wings.append(wing)
		add_child(wing)
	# Encima de las alas, que se pliegan por detrás.
	add_child(core)
	core.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = core.get_combined_minimum_size()
	for wing in _wings:
		wing.attach(TUCK)
	core.used.connect(skill_used.emit)

	dragon = DragonToggle.new()
	add_child(dragon)
	dragon.anchor_left = 0.5
	dragon.anchor_right = 0.5
	dragon.anchor_top = 1.0
	dragon.anchor_bottom = 1.0
	dragon.offset_left = -HEAD.x * 0.5
	dragon.offset_right = HEAD.x * 0.5
	dragon.offset_top = -HEAD_UP - HEAD.y
	dragon.offset_bottom = -HEAD_UP
	dragon.pressed.connect(toggle)

	_card = ItemCard.new()
	_card.above = true
	# Las tarjetas, a su tamaño de siempre.
	_card.top_level = true
	add_child(_card)
	for slot in core.slots:
		_tell(slot, slot.about)
	for wing in _wings:
		for button in wing.buttons:
			_tell(button, button.about)
	_tell(core.experience, core.experience.about)
	_tell(dragon, func() -> Array: return ["Plegar las alas" if unfolded else "Desplegar las alas", "", "Las habilidades se quedan siempre a la vista."])


## Pliega las alas, o las despliega. Se puede pulsar a medio camino: siguen desde donde están.
func toggle() -> void:
	set_unfolded(not unfolded)


func set_unfolded(on: bool) -> void:
	if on == unfolded:
		return
	unfolded = on
	for wing in _wings:
		wing.live = on
	if _tween:
		_tween.kill()
	var goal := 1.0 if on else 0.0
	_tween = create_tween()
	_tween.tween_property(self, "spread", goal, maxf(FOLD_TIME * absf(goal - spread), FOLD_LEAST)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Marca el acceso de la pantalla que está abierta ("" = ninguna).
func mark(id: String) -> void:
	for wing in _wings:
		for button in wing.buttons:
			button.lit = button.id == id


## El acceso de una pantalla.
func button(id: String) -> WingButton:
	for wing in _wings:
		for one in wing.buttons:
			if one.id == id:
				return one
	return null


## Si ese punto de la pantalla cae encima de las casillas, la cabeza o un acceso.
func covers(at: Vector2) -> bool:
	if core.get_global_rect().has_point(at) or dragon.get_global_rect().has_point(at):
		return true
	return unfolded and _wings.any(func(wing: ActionWing) -> bool:
		return wing.buttons.any(func(one: WingButton) -> bool: return one.get_global_rect().has_point(at)))


func wings() -> Array[ActionWing]:
	return _wings


## Tarjeta con lo que diga `about` ([título, debajo, texto]) al pasar el ratón.
func _tell(on: Control, about: Callable) -> void:
	on.mouse_entered.connect(func():
		var text: Array = about.call()
		if not text.is_empty():
			_card.show_text(text[0], text[1], text[2], on))
	on.mouse_exited.connect(func(): _card.visible = false)
