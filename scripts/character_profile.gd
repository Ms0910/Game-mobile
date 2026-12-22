class_name CharacterProfile
extends RefCounted
## El personaje del jugador: nombre y aspecto. Solo datos, nada visual, para poder
## validarlo y probarlo sin pantalla. Lo guarda Game (scripts/game_state.gd) dentro de la
## partida; la pantalla de creación y el Espejo editan una instancia y HeroModel la dibuja
## con HeroModel.apply_profile.
##
## En disco va como un diccionario JSON (to_dict / from_dict):
##   {"name": "Brumo", "created_at": 1766300000, "appearance": {"pelo": "ondulado", ...}}
## from_dict acepta datos de versiones viejas o editados a mano: lo que no sea válido
## vuelve al valor por defecto.

const NAME_MIN := 2
const NAME_MAX := 16
## Letras de cualquier idioma (con tildes y ñ), números, espacios, guiones y apóstrofos;
## empieza y acaba por letra o número.
const NAME_PATTERN := "^[\\p{L}\\p{N}]([\\p{L}\\p{N} '\\-]*[\\p{L}\\p{N}])?$"

## Rasgos del aspecto, en el orden en que salen en el editor. Los colores van en
## hexadecimal (Color.to_html sin alfa), el resto es la clave del estilo.
const APPEARANCE_KEYS := ["cuerpo", "constitucion", "pelo", "color_pelo", "color_piel", "cejas", "ojos", "color_ojos", "nariz",
	"boca", "barba", "orejas"]
const COLOR_KEYS := ["color_pelo", "color_piel", "color_ojos"]

## Sílabas para el nombre al azar (suenan a bosque y a hongo).
const NAME_START := ["Bru", "Mi", "Lu", "Fen", "Ama", "Sil", "Ro", "Tor", "Ve", "Nim", "Ca", "Mus",
	"El", "Ori", "Pe", "Sa", "Yu", "Za"]
const NAME_MIDDLE := ["", "", "", "li", "re", "ni", "ma", "lo", "ve"]
const NAME_END := ["mo", "ra", "nia", "go", "lio", "na", "rel", "via", "do", "sel", "ta", "ven", "mus", "ris"]

static var _name_regex: RegEx

var name := ""
## Momento en que se creó (Unix, en segundos). 0 = aún no ha pasado por la pantalla de
## creación.
var created_at := 0
var appearance: Dictionary = {}


func _init() -> void:
	appearance = default_appearance()


func is_created() -> bool:
	return created_at > 0


func duplicate_profile() -> CharacterProfile:
	var copy := CharacterProfile.new()
	copy.name = name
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
	}


## Valores que puede tomar cada rasgo, en el orden en que se recorren con ◀ ▶.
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
		"color_pelo", "color_piel", "color_ojos":
			return _color_presets(key).map(func(c): return _color_key(c["color"]))
	return []


## Pone un rasgo. Devuelve false si la clave o el valor no existen.
func set_trait(key: String, value: String) -> bool:
	if not options(key).has(value):
		return false
	var before: String = appearance.get(key, "")
	appearance[key] = value
	if key == "cuerpo":
		_follow_body(before)
	return true


## Pasa al valor siguiente (step = 1) o anterior (step = -1) de un rasgo.
func cycle(key: String, step: int) -> void:
	var values := options(key)
	if values.is_empty():
		return
	var before: String = appearance.get(key, "")
	var index := values.find(before)
	appearance[key] = values[wrapi(index + step, 0, values.size())]
	if key == "cuerpo":
		_follow_body(before)


## Al cambiar de complexión, si se llevaba el peinado de la otra (HeroModel.BODY_HAIRS), se
## pone el de la nueva; un peinado elegido a mano se queda.
func _follow_body(before: String) -> void:
	var now: String = appearance["cuerpo"]
	if before == now or appearance.get("pelo", "") != HeroModel.BODY_HAIRS.get(before, ""):
		return
	var hair: String = HeroModel.BODY_HAIRS.get(now, "")
	if options("pelo").has(hair):
		appearance["pelo"] = hair


## Un aspecto al azar entre todos los valores posibles. La barba sale menos (la mitad de
## las veces, ninguna; con el cuerpo femenino, casi nunca), para que no la lleven casi todos.
func randomize_appearance(rng: RandomNumberGenerator) -> void:
	for key in APPEARANCE_KEYS:
		var values := options(key)
		appearance[key] = values[rng.randi() % values.size()]
	if rng.randf() < (0.95 if appearance["cuerpo"] == "femenino" else 0.5):
		appearance["barba"] = "ninguna"
	# Con el cuerpo femenino, casi siempre un peinado largo o recogido.
	if appearance["cuerpo"] == "femenino" and rng.randf() < 0.8:
		appearance["pelo"] = HeroModel.FEMININE_HAIRS[rng.randi() % HeroModel.FEMININE_HAIRS.size()]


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
	return {"name": name, "created_at": created_at, "appearance": appearance.duplicate()}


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
	profile.load_appearance(data.get("appearance", {}))
	return profile


## Copia los rasgos válidos de un diccionario guardado; los demás se quedan como estaban.
func load_appearance(saved: Variant) -> void:
	if typeof(saved) != TYPE_DICTIONARY:
		return
	for key in APPEARANCE_KEYS:
		if saved.has(key):
			set_trait(key, str(saved[key]))


static func _color_presets(key: String) -> Array:
	match key:
		"color_pelo":
			return GameData.HAIR_COLORS
		"color_piel":
			return GameData.SKIN_COLORS
		"color_ojos":
			return GameData.EYE_COLORS
	return []


static func _color_key(c: Color) -> String:
	return c.to_html(false)
