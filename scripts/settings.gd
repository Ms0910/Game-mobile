class_name Settings
extends RefCounted
## Las opciones del jugador: volumen, calidad, cámara y pantalla. No van con la partida, sino en su propio archivo, y valen
## para todas. Las lee Game al empezar; la pantalla que las cambia es OptionsPanel.

const PATH := "user://ajustes.cfg"
## Lo que se puede cambiar, con lo que vale de entrada. Los volúmenes, de 0 a 1; `calidad` es una de QUALITY.
const DEFAULTS := {"general": 0.8, "musica": 0.8, "efectos": 0.8, "ambiente": 0.8, "voces": 0.8, "calidad": 2, "camara": 1.0, "completa": false}
## A qué bus manda cada volumen.
const BUSES := {"general": &"Master", "musica": &"Musica", "efectos": &"Efectos", "ambiente": &"Ambiente", "voces": &"Voces"}
## El volumen que deja los sonidos como están hechos; por encima, suben un poco.
const EVEN := 0.8
const CAMERA := Vector2(0.3, 2.0)
## `scale`: resolución del mundo (la interfaz va siempre entera). `shadows`: hasta dónde se ven las sombras (m), `atlas` su
## detalle y `soft` lo suave del borde. `grass`: hasta dónde hay hierba (m), y `tufts`, cuántas matas por parcela. `trees`: hasta dónde
## se ven los árboles (m). `coarse`: con cuántos puntos de error se simplifica lo lejano. `lights`: cuántas luces de verdad a la vez. Solo con Forward+: `corners`, sombra en los rincones; `bounce`, la
## luz que rebota; `mirrors`, reflejos en el agua y los charcos, y `haze`, niebla con volumen y rayos de sol.
const QUALITY := [
	{"name": "Baja", "scale": 0.7, "smooth": Viewport.MSAA_DISABLED, "shadows": 70.0, "atlas": 2048, "soft": RenderingServer.SHADOW_QUALITY_HARD, "grass": 22.0, "tufts": 90,
		"trees": 260.0, "coarse": 4.0, "lights": 4, "corners": false, "bounce": false, "mirrors": false, "haze": false},
	{"name": "Media", "scale": 1.0, "smooth": Viewport.MSAA_2X, "shadows": 140.0, "atlas": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "grass": 38.0, "tufts": 170,
		"trees": 420.0, "coarse": 2.0, "lights": 8, "corners": true, "bounce": false, "mirrors": false, "haze": true},
	{"name": "Alta", "scale": 1.0, "smooth": Viewport.MSAA_4X, "shadows": 220.0, "atlas": 8192, "soft": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "grass": 60.0, "tufts": 340,
		"trees": 640.0, "coarse": 1.0, "lights": 12, "corners": true, "bounce": true, "mirrors": true, "haze": true},
]

static var _now := DEFAULTS.duplicate()


static func value(id: String) -> Variant:
	return _now[id]


static func quality() -> Dictionary:
	return QUALITY[_now["calidad"]]


## Si dibuja Forward+ (Vulkan, D3D12 o Metal), que tiene los efectos caros. Con OpenGL, en equipos viejos, el juego va sin ellos.
static func is_rich() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## Cambia una opción y la aplica. No la guarda: eso, al cerrar la pantalla (save).
static func change(id: String, to: Variant) -> void:
	_now[id] = _checked(id, to)
	_apply(id)


## Lo que venga, dentro de lo que vale.
static func _checked(id: String, to: Variant) -> Variant:
	match id:
		"calidad":
			return clampi(int(to), 0, QUALITY.size() - 1)
		"camara":
			return clampf(float(to), CAMERA.x, CAMERA.y)
		"completa":
			return bool(to)
	return clampf(float(to), 0.0, 1.0)


static func load_from(path := PATH) -> void:
	var file := ConfigFile.new()
	_now = DEFAULTS.duplicate()
	if file.load(path) == OK:
		for id: String in DEFAULTS:
			var found: Variant = file.get_value("opciones", id, DEFAULTS[id])
			if typeof(found) in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
				_now[id] = _checked(id, found)
	for id: String in DEFAULTS:
		_apply(id)


static func save(path := PATH) -> void:
	var file := ConfigFile.new()
	for id: String in _now:
		file.set_value("opciones", id, _now[id])
	var err := file.save(path)
	if err != OK:
		push_warning("No se pudieron guardar las opciones: %s" % error_string(err))


static func _apply(id: String) -> void:
	if BUSES.has(id):
		var bus := AudioServer.get_bus_index(BUSES[id])
		AudioServer.set_bus_mute(bus, _now[id] <= 0.0)
		# Al cuadrado: así el oído nota parecido cada paso de la barra.
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pow(float(_now[id]) / EVEN, 2.0), 0.0001)))
	elif id == "calidad":
		var look := quality()
		var view := (Engine.get_main_loop() as SceneTree).root
		view.scaling_3d_scale = look["scale"]
		view.msaa_3d = look["smooth"]
		view.mesh_lod_threshold = look["coarse"]
		RenderingServer.directional_shadow_atlas_set_size(look["atlas"], true)
		RenderingServer.directional_soft_shadow_filter_set_quality(look["soft"])
	elif id == "completa":
		var full: bool = _now[id]
		if full != is_fullscreen():
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
