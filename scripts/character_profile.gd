class_name CharacterProfile
extends RefCounted
## El personaje del jugador: nombre, clase y aspecto. Solo datos, nada visual, para poder
## validarlo y probarlo sin pantalla. Lo guarda Game (scripts/game_state.gd) dentro de la
## partida; la pantalla de creación y el Espejo editan una instancia y HeroModel la dibuja
## con HeroModel.apply_profile.
##
## En disco va como un diccionario JSON (to_dict / from_dict):
##   {"name": "Brumo", "class": "guerrero", "created_at": 1766300000, "appearance": {"pelo": "ondulado", ...}}
## from_dict acepta datos de versiones viejas o editados a mano: lo que no sea válido
## vuelve al valor por defecto.

const NAME_MIN := 2
const NAME_MAX := 16
## Letras de cualquier idioma (con tildes y ñ), números, espacios, guiones y apóstrofos;
## empieza y acaba por letra o número.
const NAME_PATTERN := "^[\\p{L}\\p{N}]([\\p{L}\\p{N} '\\-]*[\\p{L}\\p{N}])?$"

## Rasgos del aspecto. La complexión va la primera: el peinado y la barba dependen de ella.
## Los colores van en hexadecimal (Color.to_html sin alfa), el resto es la clave del estilo.
const APPEARANCE_KEYS := ["cuerpo", "constitucion", "pelo", "color_pelo", "color_piel", "cejas", "ojos", "color_ojos", "nariz",
	"boca", "barba", "orejas", "pecas", "marca", "color_marca", "cicatriz"]
const COLOR_KEYS := ["color_pelo", "color_piel", "color_ojos", "color_marca"]

## Sílabas para el nombre al azar (suenan a bosque y a hongo).
const NAME_START := ["Bru", "Mi", "Lu", "Fen", "Ama", "Sil", "Ro", "Tor", "Ve", "Nim", "Ca", "Mus",
	"El", "Ori", "Pe", "Sa", "Yu", "Za"]
const NAME_MIDDLE := ["", "", "", "li", "re", "ni", "ma", "lo", "ve"]
const NAME_END := ["mo", "ra", "nia", "go", "lio", "na", "rel", "via", "do", "sel", "ta", "ven", "mus", "ris"]

static var _name_regex: RegEx

var name := ""
## Su clase (GameData.CLASSES).
var hero_class := GameData.DEFAULT_CLASS
## Momento en que se creó (Unix, en segundos). 0 = aún no ha pasado por la pantalla de
## creación.
var created_at := 0
var appearance: Dictionary = {}
## Peinado y barba que llevaba con cada complexión, para recuperarlos al volver a ella. No se
## guarda en la partida.
var _worn := {}


func _init() -> void:
	appearance = default_appearance()


func is_created() -> bool:
	return created_at > 0


func duplicate_profile() -> CharacterProfile:
	var copy := CharacterProfile.new()
	copy.name = name
	copy.hero_class = hero_class
	copy.created_at = created_at
	copy.appearance = appearance.duplicate()
	return copy


# --- Nombre ---------------------------------------------------------------------

## Limpia lo que escribe el jugador: quita espacios de los extremos y deja uno solo entre
## palabras, sin pasar de NAME_MAX letras.
static func sanitize_name(text: String) -> String:
	var words := text.strip_edges().split(" ", false)
	var clean := " ".join(words)
	return clean.substr(0, NAME_MAX).strip_edges()


## Por qué no vale un nombre ("" si vale). Mira el nombre ya limpio (sanitize_name).
static func name_error(text: String) -> String:
	var clean := sanitize_name(text)
	if clean.length() < NAME_MIN:
		return "El nombre necesita al menos %d letras." % NAME_MIN
	if _name_regex == null:
		_name_regex = RegEx.create_from_string(NAME_PATTERN)
	if _name_regex.search(clean) == null:
		return "Usa solo letras, números, espacios, guiones o apóstrofos."
	return ""


static func is_valid_name(text: String) -> bool:
	return name_error(text) == ""


static func random_name(rng: RandomNumberGenerator) -> String:
	return NAME_START[rng.randi() % NAME_START.size()] + NAME_MIDDLE[rng.randi() % NAME_MIDDLE.size()] \
		+ NAME_END[rng.randi() % NAME_END.size()]


# --- Aspecto ----------------------------------------------------------------------

static func default_appearance() -> Dictionary:
	return {
		"cuerpo": BodyShape.STYLES[0],
		"constitucion": BodyShape.BUILDS[0],
		"pelo": HeroModel.DEFAULT_HAIR,
		"color_pelo": _color_key(GameData.HAIR_COLORS[0]["color"]),
		"color_piel": _color_key(GameData.SKIN_COLORS[0]["color"]),
		"cejas": HeroModel.DEFAULT_FACE["cejas"],
		"ojos": HeroModel.DEFAULT_FACE["ojos"],
		"color_ojos": _color_key(GameData.EYE_COLORS[0]["color"]),
		"nariz": HeroModel.DEFAULT_FACE["nariz"],
		"boca": HeroModel.DEFAULT_FACE["boca"],
		"barba": HeroModel.DEFAULT_FACE["barba"],
		"orejas": HeroModel.DEFAULT_FACE["orejas"],
		"pecas": HeroModel.DEFAULT_FACE["pecas"],
		"marca": HeroModel.DEFAULT_FACE["marca"],
		"color_marca": _color_key(GameData.MARK_COLORS[0]["color"]),
		"cicatriz": HeroModel.DEFAULT_FACE["cicatriz"],
	}


## Todos los valores que existen de cada rasgo, en el orden en que se recorren con ◀ ▶. Los
## que puede llevar un personaje según su complexión son los de choices.
static func options(key: String) -> Array:
	match key:
		"cuerpo":
			return BodyShape.STYLES
		"constitucion":
			return BodyShape.BUILDS
		"pelo":
			return HeroModel.hair_names()
		"cejas":
			return HeroModel.BROW_STYLES
		"ojos":
			return HeroModel.EYE_STYLES
		"boca":
			return HeroModel.MOUTH_STYLES
		"nariz":
			return HeroModel.NOSE_STYLES
		"orejas":
			return HeroModel.EAR_STYLES
		"barba":
			return HeroModel.BEARD_STYLES
		"pecas":
			return HeroModel.FRECKLES.keys()
		"marca":
			return HeroModel.MARK_STYLES
		"cicatriz":
			return HeroModel.SCAR_STYLES
		"color_pelo", "color_piel", "color_ojos", "color_marca":
			return _color_presets(key).map(func(c): return _color_key(c["color"]))
	return []


## Valores que puede tomar un rasgo con la complexión que lleva: los peinados son los de su
## complexión (HeroModel.HAIRS_BY_BODY) y sin barba si no le toca (HeroModel.BEARDED_BODIES).
func choices(key: String) -> Array:
	var body: String = appearance.get("cuerpo", BodyShape.STYLES[0])
	if key == "pelo":
		var hairs: Array = HeroModel.HAIRS_BY_BODY.get(body, [])
		return options(key).filter(func(hair): return hairs.has(hair))
	if key == "barba" and not HeroModel.BEARDED_BODIES.has(body):
		return [HeroModel.DEFAULT_FACE["barba"]]
	return options(key)


## Pone un rasgo. Devuelve false si la clave o el valor no existen, o si no son de su
## complexión.
func set_trait(key: String, value: String) -> bool:
	if not choices(key).has(value):
		return false
	var before: String = appearance.get(key, "")
	appearance[key] = value
	if key == "cuerpo":
		_follow_body(before)
	return true


## Pasa al valor siguiente (step = 1) o anterior (step = -1) de un rasgo.
func cycle(key: String, step: int) -> void:
	var values := choices(key)
	if values.is_empty():
		return
	var before: String = appearance.get(key, "")
	var index := values.find(before)
	appearance[key] = values[wrapi(index + step, 0, values.size())]
	if key == "cuerpo":
		_follow_body(before)


## Al cambiar de complexión, el peinado y la barba pasan a ser de la nueva: los que llevaba la
## última vez que la tuvo (así ir y volver con ◀ ▶ no los pierde) o, si no, los de por defecto.
func _follow_body(before: String) -> void:
	var now: String = appearance["cuerpo"]
	if before == now:
		return
	_worn[before] = {"pelo": appearance.get("pelo", ""), "barba": appearance.get("barba", "")}
	var worn: Dictionary = _worn.get(now, {"pelo": HeroModel.BODY_HAIRS.get(now, ""),
		"barba": HeroModel.DEFAULT_FACE["barba"]})
	for key in worn:
		var values := choices(key)
		appearance[key] = worn[key] if values.has(worn[key]) else values[0]


## Un aspecto al azar entre los valores de su complexión. La barba sale menos (la mitad de las
## veces, ninguna), para que no la lleven casi todos.
func randomize_appearance(rng: RandomNumberGenerator) -> void:
	# La complexión es el primer rasgo: los demás dependen de ella.
	for key in APPEARANCE_KEYS:
		var values := choices(key)
		appearance[key] = values[rng.randi() % values.size()]
	if rng.randf() < 0.5:
		appearance["barba"] = HeroModel.DEFAULT_FACE["barba"]


## Nombre para enseñar del valor de un rasgo («Ondulado», «Caoba»…).
func label(key: String) -> String:
	var value: String = appearance.get(key, "")
	for preset in _color_presets(key):
		if _color_key(preset["color"]) == value:
			return preset["name"]
	return GameData.STYLE_NAMES.get(value, value.capitalize())


func color(key: String) -> Color:
	return Color.html(appearance.get(key, "ffffff"))


# --- Guardado ---------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"name": name, "class": hero_class, "created_at": created_at, "appearance": appearance.duplicate()}


## Lee un diccionario guardado. Nunca falla: lo que falte o no valga se queda por defecto.
## Un nombre que no vale deja el perfil sin crear, para que se vuelva a pedir.
static func from_dict(data: Variant) -> CharacterProfile:
	var profile := CharacterProfile.new()
	if typeof(data) != TYPE_DICTIONARY:
		return profile
	var saved_name := sanitize_name(str(data.get("name", "")))
	if is_valid_name(saved_name):
		profile.name = saved_name
		profile.created_at = maxi(int(data.get("created_at", 0)), 0)
	var who := str(data.get("class", ""))
	if GameData.CLASSES.has(who):
		profile.hero_class = who
	profile.load_appearance(data.get("appearance", {}))
	return profile


## Copia los rasgos válidos de un diccionario guardado; los demás se quedan como estaban. Un
## peinado o una barba que no son de su complexión (de partidas de antes de que dependieran de
## ella) tampoco valen: se queda con los de por defecto de la suya.
func load_appearance(saved: Variant) -> void:
	if typeof(saved) != TYPE_DICTIONARY:
		return
	for key in APPEARANCE_KEYS:
		if saved.has(key):
			var value := str(saved[key])
			if key == "pelo" and not options(key).has(value):
				value = HeroModel.RETIRED_HAIRS.get(value, value)
			set_trait(key, value)


static func _color_presets(key: String) -> Array:
	match key:
		"color_pelo":
			return GameData.HAIR_COLORS
		"color_piel":
			return GameData.SKIN_COLORS
		"color_ojos":
			return GameData.EYE_COLORS
		"color_marca":
			# Sin marca que poner (el modelo anterior), tampoco hay color que elegir.
			return GameData.MARK_COLORS if HeroModel.MARK_STYLES.size() > 1 else GameData.MARK_COLORS.slice(0, 1)
	return []


static func _color_key(c: Color) -> String:
	return c.to_html(false)
