extends SceneTree
## crear_pelo.gd — Genera en Godot (sin Blender) los peinados nuevos del protagonista.
##
## Uso, desde la raíz del repositorio:
##
##     godot --headless --path . -s res://art/pelo/crear_pelo.gd -- <estilo> [<estilo>…]
##     godot --headless --path . -s res://art/pelo/crear_pelo.gd -- todos
##     godot --headless --path . -s res://art/pelo/crear_pelo.gd -- barbas
##     godot --headless --path . -s res://art/pelo/crear_pelo.gd -- barba_corta
##
## «todos» hace los peinados y las barbas; «barbas», solo las barbas (ver «Barbas», al final).
## Cada peinado sale como assets/models/pelo/pelo_<estilo>.glb, en las coordenadas del OBJ
## en T-pose (metros, Y arriba, la cara mira a +Z), como los de crear_pelo.py (Blender). La
## cabeza se mide en la malla del personaje que usa el juego (HeroModel), así que encaja
## exacta. Después hay que abrir el proyecto (o `godot --headless --path . --import`) para
## que Godot importe los .glb.
##
## Es el mismo método que crear_pelo.py: casquete pegado a la cabeza por encima de la línea
## del pelo, mechones como tejas que nacen dentro de él, fila de mechones cortos en la línea
## del pelo y relleno de huecos. Además:
## - Pelo que cae (largo, melena): al pasar por la parte más ancha de la cabeza, el mechón
##   deja de seguir la piel y cae recto, por fuera de todo lo que tenga debajo (orejas,
##   mejillas, hombros). Debajo va una cortina por las dos caras para que no se vea a
##   través entre los mechones.
## - Pelo recogido (coleta, moño): los mechones se peinan hacia la goma en vez de salir de
##   la coronilla; la coleta y el moño son mechones alrededor de un eje o de una bola. La
##   goma es otra malla («Goma») con su propio color.
## - Afro: casquete inflado con bultos de rizos (más oscuro entre rizos).
## - Rapado y cresta: mechones diminutos pegados a la cabeza; la cresta añade una fila de
##   pinchos por el centro.
## El color de vértice es gris (oscuro en la raíz, claro en la punta) y el juego lo
## multiplica por el color del pelo.

const OUT_PATH := "res://assets/models/pelo/pelo_%s.glb"
## UV de lo que no es un mechón (casquetes, cortina, afro): assets/shaders/pelo.gdshader no le
## dibuja hebras sino rizos.
const CAP_UV := Vector2(0.0, -1.0)
const ALL_STYLES := ["rapado", "largo", "ondas", "flequillo", "melena", "coleta", "coletas", "trenza", "mono",
	"monos", "afro", "cresta"]

const HEAD_CENTER := Vector3(0.0, 0.73, -0.008)
## Remolino de la coronilla: de aquí sale el pelo en todas direcciones.
const WHORL := Vector3(0.03, 0.945, -0.10)
## Rejilla para buscar triángulos de la malla, y mapa esférico de la cabeza (radio y normal
## de la piel en cada dirección desde HEAD_CENTER).
const CELL := 0.03
const MAP_A := 160
const MAP_T := 96
const MAP_T_MAX := 2.6
## Tabla de la caída: para cada ángulo alrededor de la cabeza y altura, hasta dónde llega
## (en horizontal) lo que hay debajo del pelo que cae.
const DRAPE_A := 96
const DRAPE_Y0 := 0.12
const DRAPE_DY := 0.01
const DRAPE_ROWS := 87

const BASE := {
	"seed": 7,
	# Línea del pelo: altura (y) según el ángulo alrededor de la cabeza (0 = frente, π = nuca).
	"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.665], [1.42, 0.690],
		[1.95, 0.685], [2.35, 0.590], [PI, 0.530]],
	# Cuánto pueden pasar los mechones por debajo de la línea del pelo.
	"overhang": [[0.00, 0.080], [0.60, 0.060], [0.95, 0.025], [1.15, 0.030], [1.42, 0.015],
		[1.95, 0.015], [2.35, 0.030], [PI, 0.035]],
	"locks": 80, "sides": 5, "ring_gap": 0.035, "min_rings": 6,
	"cap_lift_edge": 0.003, "cap_lift_in": 0.016, "cap_blend": 0.050,
	"layer_min": 0.002, "layer_max": 0.012, "crown_locks": 7,
	"fill_gap": 0.03, "fill_tries": 2500, "root_gap": 0.034,
	"length": [0.15, 0.26], "width": [0.065, 0.085], "flat": [0.24, 0.30],
	"volume": 0.0, "volume_ramp": 0.10, "curl_out": 0.0, "curl_side": 0.0,
	"underside": 0.35, "tip_sharpness": 3.0, "edge_locks": true,
	"edge_spacing": 0.034, "edge_length": [0.05, 0.08], "edge_width": [0.040, 0.052],
	# Gris del pelo en la raíz (en la punta, 1) y del casquete.
	"shade_root": 0.62, "shade_cap": 0.50,
	# Hacia dónde se peina: "corona" (sale del remolino) o "goma" (va hacia la goma).
	"flow": "corona",
	# Flequillo peinado de lado (negativo, hacia la derecha del personaje) o raya en x.
	"sweep": -0.55, "part": null,
	# Pelo que cae: desde qué ángulo (0 = frente), hasta qué altura según el ángulo, cuánto
	# se ondula de lado y cuánto se meten (curl_in) las puntas hacia el cuello.
	"drape": false, "drape_from": 1.2, "hem": [[0.0, 0.40], [PI, 0.40]],
	"sway": 0.0, "curl_in": 0.0, "curtain_from": 1.35,
	# Variación de gris entre mechones (el más oscuro).
	"tint": 0.86,
}

## Peinados. Cada uno cambia algunos de los valores de BASE.
const STYLES := {
	# Rapado al uno: mechones diminutos pegados a la cabeza.
	"rapado": {
		"seed": 3, "locks": 220, "sides": 4, "min_rings": 4, "ring_gap": 0.02,
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.0035, "cap_blend": 0.03,
		"layer_min": 0.0002, "layer_max": 0.0006, "crown_locks": 0, "root_gap": 0.018,
		"length": [0.040, 0.060], "width": [0.034, 0.044], "flat": [0.07, 0.09],
		"edge_spacing": 0.022, "edge_length": [0.025, 0.035], "edge_width": [0.024, 0.030],
		"fill_gap": 0.02, "fill_tries": 3000, "underside": 0.2, "shade_root": 0.84,
		"shade_cap": 0.70, "sweep": 0.0, "tint": 0.94,
		"overhang": [[0.00, 0.006], [PI, 0.006]],
	},
	# Largo hasta media espalda, con raya al lado y mechones que enmarcan la cara.
	"largo": {
		"seed": 21, "locks": 70, "sides": 5, "ring_gap": 0.045, "length": [0.30, 0.42],
		"width": [0.095, 0.120], "flat": [0.30, 0.36], "underside": 0.6, "tip_sharpness": 2.4,
		"volume": 0.024, "volume_ramp": 0.10, "curl_side": 0.006, "layer_max": 0.014,
		"edge_spacing": 0.042, "fill_gap": 0.034, "sweep": 0.0, "part": 0.055,
		"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.680],
			[1.42, 0.712], [1.95, 0.705], [2.35, 0.590], [PI, 0.530]],
		"overhang": [[0.00, 0.040], [0.60, 0.060], [0.95, 0.040], [1.15, 0.045],
			[1.42, 0.010], [1.95, 0.010], [2.35, 0.040], [PI, 0.040]],
		"drape": true, "drape_from": 0.85, "sway": 0.010, "curl_in": 0.012,
		"hem": [[0.0, 0.44], [0.9, 0.42], [1.35, 0.38], [1.75, 0.33], [2.3, 0.24], [PI, 0.19]],
	},
	# Largo con ondas: como el largo, con más volumen, raya al lado y los mechones que ondulan
	# al caer.
	"ondas": {
		"seed": 31, "locks": 74, "sides": 5, "ring_gap": 0.027, "length": [0.30, 0.42],
		"width": [0.095, 0.120], "flat": [0.32, 0.38], "underside": 0.6, "tip_sharpness": 2.2,
		"volume": 0.030, "volume_ramp": 0.10, "curl_side": 0.014, "curl_out": 0.006,
		"layer_max": 0.015, "edge_spacing": 0.042, "fill_gap": 0.034, "sweep": 0.0, "part": 0.075,
		"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.680],
			[1.42, 0.712], [1.95, 0.705], [2.35, 0.590], [PI, 0.530]],
		"overhang": [[0.00, 0.045], [0.60, 0.065], [0.95, 0.040], [1.15, 0.045],
			[1.42, 0.010], [1.95, 0.010], [2.35, 0.040], [PI, 0.040]],
		"drape": true, "drape_from": 0.85, "sway": 0.026, "waves": true, "wave_freq": 21.0, "curl_in": 0.016,
		"hem": [[0.0, 0.43], [0.9, 0.41], [1.35, 0.37], [1.75, 0.32], [2.3, 0.24], [PI, 0.20]],
	},
	# Largo y liso con flequillo recto hasta las cejas.
	"flequillo": {
		"seed": 27, "locks": 75, "sides": 5, "ring_gap": 0.04, "length": [0.30, 0.42],
		"width": [0.095, 0.120], "flat": [0.30, 0.36], "underside": 0.6, "tip_sharpness": 2.4,
		"volume": 0.024, "volume_ramp": 0.10, "curl_side": 0.004, "layer_max": 0.014,
		"edge_spacing": 0.042, "fill_gap": 0.034, "sweep": -0.08,
		"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.680],
			[1.42, 0.712], [1.95, 0.705], [2.35, 0.590], [PI, 0.530]],
		"overhang": [[0.00, 0.110], [0.45, 0.105], [0.70, 0.080], [0.95, 0.045],
			[1.15, 0.045], [1.42, 0.010], [1.95, 0.010], [2.35, 0.040], [PI, 0.040]],
		"drape": true, "drape_from": 0.80, "sway": 0.008, "curl_in": 0.012,
		"hem": [[0.0, 0.44], [0.9, 0.42], [1.35, 0.37], [1.75, 0.32], [2.3, 0.24], [PI, 0.19]],
	},
	# Melena corta hasta la barbilla, con flequillo recto y las puntas metidas hacia dentro.
	"melena": {
		"seed": 5, "locks": 75, "sides": 5, "ring_gap": 0.04, "length": [0.24, 0.34],
		"width": [0.095, 0.120], "flat": [0.32, 0.38], "underside": 0.6, "tip_sharpness": 2.4,
		"volume": 0.026, "volume_ramp": 0.10, "layer_max": 0.014, "edge_spacing": 0.042,
		"fill_gap": 0.034, "sweep": -0.12,
		"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.680],
			[1.42, 0.712], [1.95, 0.705], [2.35, 0.590], [PI, 0.530]],
		"overhang": [[0.00, 0.110], [0.45, 0.105], [0.70, 0.080], [0.95, 0.050],
			[1.42, 0.010], [1.95, 0.010], [2.35, 0.040], [PI, 0.040]],
		"drape": true, "drape_from": 0.80, "sway": 0.004, "curl_in": 0.030,
		"hem": [[0.0, 0.50], [0.8, 0.49], [1.3, 0.47], [2.0, 0.445], [PI, 0.43]],
	},
	# Coleta alta en la nuca: todo el pelo peinado hacia atrás hasta la goma.
	"coleta": {
		"seed": 9, "locks": 70, "sides": 5, "flow": "goma", "goma": Vector3(0.0, 0.70, -0.5),
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.25, 0.40], "width": [0.080, 0.100], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.038, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "tail": 0.36,
	},
	# Dos coletas, una a cada lado por encima y detrás de las orejas, con raya en medio.
	"coletas": {
		"seed": 37, "locks": 76, "sides": 5, "flow": "goma",
		"gomas": [Vector3(0.40, 0.80, -0.22), Vector3(-0.40, 0.80, -0.22)],
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.22, 0.34], "width": [0.075, 0.095], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.036, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "tail": 0.30, "tail_radius": 0.072,
	},
	# Trenza: peinado hacia atrás hasta la nuca, de donde baja una trenza de tres mechones.
	"trenza": {
		"seed": 41, "locks": 70, "sides": 5, "flow": "goma", "goma": Vector3(0.0, 0.62, -0.5),
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.25, 0.40], "width": [0.080, 0.100], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.038, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "braid": 0.38,
	},
	# Moño en lo alto de la cabeza, un poco hacia atrás.
	"mono": {
		"seed": 13, "locks": 70, "sides": 5, "flow": "goma", "goma": Vector3(0.0, 1.02, -0.32),
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.25, 0.40], "width": [0.080, 0.100], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.038, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "bun": 0.072,
	},
	# Dos moños pequeños en lo alto, uno a cada lado, con raya en medio.
	"monos": {
		"seed": 43, "locks": 74, "sides": 5, "flow": "goma",
		"gomas": [Vector3(0.30, 1.05, -0.12), Vector3(-0.30, 1.05, -0.12)],
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.22, 0.36], "width": [0.075, 0.095], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.036, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "bun": 0.068,
	},
	# Afro: masa redonda de rizos.
	"afro": {
		"seed": 17, "locks": 0, "crown_locks": 0, "edge_locks": false, "fill_tries": 0,
		"afro": 0.31, "afro_center": Vector3(0.0, 0.80, -0.03), "afro_bump": 0.035,
		"afro_ramp": 0.085, "cap_lift_in": 0.010,
		"hairline": [[0.00, 0.795], [0.55, 0.785], [0.90, 0.730], [1.15, 0.670],
			[1.42, 0.700], [1.95, 0.690], [2.35, 0.585], [PI, 0.525]],
	},
	# Cresta: los lados rapados y una fila de pinchos de la frente a la nuca.
	"cresta": {
		"seed": 4, "locks": 220, "sides": 4, "min_rings": 4, "ring_gap": 0.02,
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.0035, "cap_blend": 0.03,
		"layer_min": 0.0002, "layer_max": 0.0006, "crown_locks": 0, "root_gap": 0.018,
		"length": [0.040, 0.060], "width": [0.034, 0.044], "flat": [0.07, 0.09],
		"edge_spacing": 0.022, "edge_length": [0.025, 0.035], "edge_width": [0.024, 0.030],
		"fill_gap": 0.02, "fill_tries": 3000, "underside": 0.2, "shade_root": 0.84, "tint": 0.94,
		"shade_cap": 0.70, "sweep": 0.0, "spikes": 15,
		"overhang": [[0.00, 0.006], [PI, 0.006]],
	},
}

var S := {}
var rng := RandomNumberGenerator.new()

# Malla de la cabeza (en coordenadas del OBJ).
var _tris := PackedVector3Array()
var _tri_normals := PackedVector3Array()
var _grid := {}
var _map_c := HEAD_CENTER
var _map_tmax := MAP_T_MAX
var _map_r := PackedFloat32Array()
var _map_n := PackedVector3Array()
var _head_map := {}
var _beard_map := {}
# Vértices del cuerpo (coordenadas del OBJ) y su rejilla, para que cada vértice de la barba
# sepa qué vértice de la piel tiene debajo (el juego copia sus pesos de hueso).
var _body_verts := PackedVector3Array()
var _vert_grid := {}
var _skin_refs := false
var _drape_raw := PackedFloat32Array()
var _drape_run := PackedFloat32Array()
var _drape := PackedFloat32Array()

# Malla en construcción: el pelo y la goma.
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _idx := PackedInt32Array()
var _ref := PackedVector2Array()
var _band := {}

# Estado de cada peinado.
var _goma := Vector3.ZERO
## Todas las gomas del peinado (las coletas y los dos moños llevan dos): [punto, normal].
## Cada mechón se peina hacia la más cercana; _goma y _goma_n son la que se está haciendo.
var _gomas := []
var _goma_n := Vector3.ZERO
var _cap_tris := []
var _cap_areas := PackedFloat32Array()
var _cap_total := 0.0
var _cap_edge := []
var _covered := {}


func _initialize() -> void:
	var styles := OS.get_cmdline_user_args()
	if styles.is_empty() or styles[0] == "todos":
		styles = PackedStringArray(ALL_STYLES)
		for beard in ALL_BEARDS:
			styles.append("barba_" + beard)
	elif styles[0] == "barbas":
		styles = PackedStringArray()
		for beard in ALL_BEARDS:
			styles.append("barba_" + beard)
	for style in styles:
		if not STYLES.has(style) and not BEARD_STYLES.has(style.trim_prefix("barba_")):
			push_error("Peinado desconocido: %s (hay: %s y barba_%s)" % [style, ", ".join(ALL_STYLES),
				", barba_".join(ALL_BEARDS)])
			quit(1)
			return
	var hero := HeroModel.create()
	root.add_child(hero)
	await process_frame
	var t0 := Time.get_ticks_msec()
	_load_head(hero)
	print("cabeza medida en %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for style in styles:
		t0 = Time.get_ticks_msec()
		if style.begins_with("barba_"):
			_make_beard(style.trim_prefix("barba_"))
		else:
			_make(style)
		print("%s: %.1f s" % [style, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


# --- Cabeza ------------------------------------------------------------------------------

func _load_head(hero: HeroModel) -> void:
	var body: MeshInstance3D = hero.call("_skinned_mesh")
	var s: float = body.get_aabb().size.y / HeroModel.HAIR_SOURCE_HEIGHT
	var arrays := body.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_body_verts.resize(verts.size())
	for i in verts.size():
		var q := verts[i] / s
		_body_verts[i] = q
		if q.y > 0.15:
			var key := Vector3i((q / VERT_CELL).floor())
			if not _vert_grid.has(key):
				_vert_grid[key] = []
			_vert_grid[key].append(i)
	for i in range(0, index.size(), 3):
		var a := verts[index[i]] / s
		var b := verts[index[i + 1]] / s
		var c := verts[index[i + 2]] / s
		if (a.y + b.y + c.y) / 3.0 < 0.26:
			continue
		var t := _tris.size() / 3
		_tris.append_array([a, b, c])
		_tri_normals.append_array([normals[index[i]], normals[index[i + 1]], normals[index[i + 2]]])
		var lo := a.min(b).min(c) - Vector3.ONE * CELL * 0.5
		var hi := a.max(b).max(c) + Vector3.ONE * CELL * 0.5
		for x in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
			for y in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
				for z in range(floori(lo.z / CELL), floori(hi.z / CELL) + 1):
					var key := Vector3i(x, y, z)
					if not _grid.has(key):
						_grid[key] = []
					_grid[key].append(t)
	# Mapa esférico de la cabeza: el primer choque desde el centro (el cráneo, no la oreja).
	# El de la barba sale de la altura de la boca, para ver bien la barbilla por debajo.
	_head_map = _build_map(HEAD_CENTER, MAP_T_MAX, 0.12)
	_beard_map = _build_map(BEARD_CENTER, BEARD_T_MAX, 0.06)
	_use_map(_head_map)
	# Tabla de la caída: lo más lejos que llega el cuerpo en horizontal (orejas incluidas;
	# por debajo de los hombros, sin los brazos).
	_drape_raw.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		var a := TAU * k / DRAPE_A - PI
		var dir := Vector3(sin(a), 0.0, cos(a))
		for r in DRAPE_ROWS:
			var y := DRAPE_Y0 + r * DRAPE_DY
			var o := Vector3(HEAD_CENTER.x, y, HEAD_CENTER.z)
			var hit := _raycast(o, dir, 0.0, 0.34 if y > 0.37 else 0.21, true)
			_drape_raw[k * DRAPE_ROWS + r] = maxf(hit[0], 0.0)
	# Cae recto: en cada altura, lo más ancho de lo que hay por encima. Después se suaviza.
	var run := _drape_run
	run.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		var m := 0.0
		for r in range(DRAPE_ROWS - 1, -1, -1):
			m = maxf(m, _drape_raw[k * DRAPE_ROWS + r])
			run[k * DRAPE_ROWS + r] = m
	_drape_run = run
	# Lo que asoma más abajo (orejas, mejillas) ya lo aparta un poco antes, como el pelo de
	# verdad, en vez de dar un escalón.
	var ahead := PackedFloat32Array()
	ahead.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		for r in DRAPE_ROWS:
			var m := 0.0
			for d in 11:
				m = maxf(m, run[k * DRAPE_ROWS + maxi(r - d, 0)] - 0.6 * d * DRAPE_DY)
			ahead[k * DRAPE_ROWS + r] = m
	_drape.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		for r in DRAPE_ROWS:
			var sum := 0.0
			var n := 0
			for dk in range(-1, 2):
				for dr in range(-4, 5):
					var rr := clampi(r + dr, 0, DRAPE_ROWS - 1)
					sum += ahead[posmod(k + dk, DRAPE_A) * DRAPE_ROWS + rr]
					n += 1
			_drape[k * DRAPE_ROWS + r] = maxf(sum / n, ahead[k * DRAPE_ROWS + r] - 0.004)
	# Y sigue sin estrecharse hacia abajo.
	for k in DRAPE_A:
		for r in range(DRAPE_ROWS - 2, -1, -1):
			_drape[k * DRAPE_ROWS + r] = maxf(_drape[k * DRAPE_ROWS + r], _drape[k * DRAPE_ROWS + r + 1])


func _build_map(center: Vector3, t_max: float, t0: float) -> Dictionary:
	var r := PackedFloat32Array()
	var n := PackedVector3Array()
	r.resize(MAP_T * MAP_A)
	n.resize(MAP_T * MAP_A)
	for i in MAP_T:
		var th := t_max * i / (MAP_T - 1)
		for j in MAP_A:
			var a := TAU * j / MAP_A - PI
			var dir := Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a))
			var hit := _raycast(center, dir, t0, 0.45, false)
			r[i * MAP_A + j] = hit[0] if hit[0] > 0.0 else 0.45
			n[i * MAP_A + j] = hit[1] if hit[0] > 0.0 else dir
	return {"c": center, "tmax": t_max, "r": r, "n": n}


## Índice del vértice del cuerpo más cercano a p (-1 si no hay ninguno a menos de 15 cm).
func _nearest_body_vertex(p: Vector3) -> int:
	var key := Vector3i((p / VERT_CELL).floor())
	var best := -1
	var best_d := INF
	for ring in 8:
		for dx in range(-ring, ring + 1):
			for dy in range(-ring, ring + 1):
				for dz in range(-ring, ring + 1):
					if maxi(absi(dx), maxi(absi(dy), absi(dz))) != ring:
						continue
					var list = _vert_grid.get(key + Vector3i(dx, dy, dz))
					if list == null:
						continue
					for i: int in list:
						var d := _body_verts[i].distance_squared_to(p)
						if d < best_d:
							best_d = d
							best = i
		# Lo que quede más allá de este anillo está más lejos que lo encontrado.
		if best >= 0 and sqrt(best_d) < ring * VERT_CELL:
			break
	return best


func _use_map(m: Dictionary) -> void:
	_map_c = m["c"]
	_map_tmax = m["tmax"]
	_map_r = m["r"]
	_map_n = m["n"]


## [t, normal] del choque más cercano (o el más lejano, si last) de o + d·t con la malla,
## para t entre t0 y t1. t = -1 si no choca.
func _raycast(o: Vector3, d: Vector3, t0: float, t1: float, last: bool) -> Array:
	var best := -1.0
	var best_n := Vector3.ZERO
	var t := t0
	var prev := Vector3i(1 << 20, 0, 0)
	while t <= t1 + CELL * 0.5:
		var p := o + d * t
		var key := Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))
		t += CELL * 0.5
		if key == prev or not _grid.has(key):
			prev = key
			continue
		prev = key
		for tri: int in _grid[key]:
			var a := _tris[tri * 3]
			var e1 := _tris[tri * 3 + 1] - a
			var e2 := _tris[tri * 3 + 2] - a
			var pv := d.cross(e2)
			var det := e1.dot(pv)
			if absf(det) < 1e-12:
				continue
			var inv := 1.0 / det
			var sv := o - a
			var u := sv.dot(pv) * inv
			if u < 0.0 or u > 1.0:
				continue
			var q := sv.cross(e1)
			var v := d.dot(q) * inv
			if v < 0.0 or u + v > 1.0:
				continue
			var th := e2.dot(q) * inv
			if th < t0 or th > t1:
				continue
			if best < 0.0 or (th > best if last else th < best):
				best = th
				var n := (_tri_normals[tri * 3] * (1.0 - u - v) + _tri_normals[tri * 3 + 1] * u
					+ _tri_normals[tri * 3 + 2] * v).normalized()
				best_n = n if n.dot(d) > 0.0 else -n
		if best > 0.0 and not last and best < t - CELL:
			break
	return [best, best_n]


## Punto de la piel en la dirección de p desde el centro del mapa en uso, y su normal.
func _surface(p: Vector3) -> Array:
	var dir := (p - _map_c).normalized()
	var th := acos(clampf(dir.y, -1.0, 1.0))
	var a := atan2(dir.x, dir.z)
	var fi := clampf(th / _map_tmax * (MAP_T - 1), 0.0, MAP_T - 1.001)
	var fj := (a + PI) / TAU * MAP_A
	var i0 := floori(fi)
	var j0 := floori(fj)
	var ti := fi - i0
	var tj := fj - j0
	var ja := posmod(j0, MAP_A)
	var jb := posmod(j0 + 1, MAP_A)
	var r := lerpf(lerpf(_map_r[i0 * MAP_A + ja], _map_r[i0 * MAP_A + jb], tj),
		lerpf(_map_r[(i0 + 1) * MAP_A + ja], _map_r[(i0 + 1) * MAP_A + jb], tj), ti)
	var n := (_map_n[i0 * MAP_A + ja] * (1 - ti) * (1 - tj) + _map_n[i0 * MAP_A + jb] * (1 - ti) * tj
		+ _map_n[(i0 + 1) * MAP_A + ja] * ti * (1 - tj) + _map_n[(i0 + 1) * MAP_A + jb] * ti * tj)
	return [_map_c + dir * r, n.normalized()]


## Radio (horizontal, desde el eje de la cabeza) por el que cae el pelo en el ángulo a y la
## altura y; exact: sin suavizar (lo más ancho del cuerpo por encima de y).
func _drape_r(a: float, y: float, exact := false) -> float:
	var table := _drape_run if exact else _drape
	var fk := (a + PI) / TAU * DRAPE_A
	var fr := clampf((y - DRAPE_Y0) / DRAPE_DY, 0.0, DRAPE_ROWS - 1.001)
	var k0 := floori(fk)
	var r0 := floori(fr)
	var tk := fk - k0
	var tr := fr - r0
	var ka := posmod(k0, DRAPE_A) * DRAPE_ROWS
	var kb := posmod(k0 + 1, DRAPE_A) * DRAPE_ROWS
	return lerpf(lerpf(table[ka + r0], table[ka + r0 + 1], tr), lerpf(table[kb + r0], table[kb + r0 + 1], tr), tk)


func _angle(p: Vector3) -> float:
	return atan2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z)


static func _interp(table: Array, x: float) -> float:
	x = absf(x)
	for i in table.size() - 1:
		var x0: float = table[i][0]
		var x1: float = table[i + 1][0]
		if x <= x1:
			var t := (x - x0) / (x1 - x0)
			t = t * t * (3.0 - 2.0 * t)
			return lerpf(table[i][1], table[i + 1][1], t)
	return table[-1][1]


static func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _hairline(p: Vector3) -> float:
	return _interp(S["hairline"], _angle(p))


func _volume(p: Vector3) -> float:
	if S["volume"] <= 0.0:
		return 0.0
	return S["volume"] * _smooth((p.y - _hairline(p) + 0.015) / S["volume_ramp"])


## ¿Pasa el pelo por aquí a caer recto? (Por debajo de lo más ancho de la cabeza.)
func _drapes(p: Vector3) -> bool:
	if not _drape_side(p) or p.y > 0.80:
		return false
	var rr := Vector2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z).length()
	return rr < _drape_r(_angle(p), p.y, true) - 0.004


## ¿Es un lado de la cabeza por el que cae el pelo?
func _drape_side(p: Vector3) -> bool:
	return S["drape"] and absf(_angle(p)) >= S["drape_from"]


# --- Malla -------------------------------------------------------------------------------

func _vert(p: Vector3, shade: float, uv: Vector2, alpha := 1.0) -> int:
	_v.append(p)
	_c.append(Color(shade, shade, shade, alpha))
	_uv.append(uv)
	return _v.size() - 1


## Triángulo con la cara de delante mirando hacia fuera de `inside` (en Godot, las caras de
## delante van en el sentido de las agujas del reloj).
func _tri(a: int, b: int, c: int, inside: Vector3) -> void:
	var out := (_v[a] + _v[b] + _v[c]) / 3.0 - inside
	if (_v[b] - _v[a]).cross(_v[c] - _v[a]).dot(out) > 0.0:
		_idx.append_array([a, c, b])
	else:
		_idx.append_array([a, b, c])


## Tubo de sección como una hoja (lomo arriba, más plano por debajo) por los centros dados;
## normals: hacia dónde queda «arriba» en cada anillo; widths: el ancho en cada anillo. El
## último anillo es la punta.
func _tube(centers: Array, normals: Array, widths: Array, flat: float, underside: float,
		tint: float, sides: int, shade_root: float, tip := true) -> void:
	var count := centers.size()
	var rings := []
	for i in count:
		var c: Vector3 = centers[i]
		var t: Vector3 = (centers[mini(i + 1, count - 1)] - centers[maxi(i - 1, 0)]).normalized()
		var b: Vector3 = t.cross(normals[i]).normalized()
		var nn := b.cross(t).normalized()
		var s := float(i) / (count - 1)
		var shade := (shade_root + (1.0 - shade_root) * pow(s, 0.7)) * tint
		if tip and i == count - 1:
			rings.append([_vert(c, shade, Vector2(0.5, s))])
			continue
		var w: float = widths[i]
		var ring := []
		for k in sides:
			var ang := TAU * k / sides
			var up := sin(ang)
			var off := b * cos(ang) * w * 0.5 + nn * up * w * flat * 0.5 * (1.0 if up > 0.0 else underside)
			ring.append(_vert(c + off, shade, Vector2(float(k) / sides, s)))
		rings.append(ring)
	for i in count - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var mid: Vector3 = (centers[i] + centers[i + 1]) * 0.5
		for k in sides:
			var k2 := (k + 1) % sides
			if r1.size() == 1:
				_tri(r0[k], r0[k2], r1[0], mid)
			else:
				_tri(r0[k], r0[k2], r1[k2], mid)
				_tri(r0[k], r1[k2], r1[k], mid)


## Rejilla de puntos (filas × columnas, las columnas cerradas en anillo si wrap) como
## superficie; inside: punto por dentro; double: también la cara de dentro, más oscura.
## strands: con UV de mechón (hebras de arriba abajo) en vez de rizos, para la cortina del pelo
## que cae: así, lo que asome entre los mechones parece pelo liso y no una mancha de rizos.
func _sheet(points: Array, shades: Array, inside: Vector3, wrap: bool, double := false, strands := false) -> void:
	for side in (2 if double else 1):
		var ids := []
		for r in points.size():
			var row := []
			for c in points[r].size():
				var shade: float = shades[r][c] * (0.85 if side == 1 else 1.0)
				var uv := Vector2(float(c) / maxi(points[r].size() - 1, 1) * 14.0, float(r) / maxi(points.size() - 1, 1)) \
						if strands else CAP_UV
				row.append(_vert(points[r][c], shade, uv))
			ids.append(row)
		for r in points.size() - 1:
			var cols: int = points[r].size()
			for c in (cols if wrap else cols - 1):
				var c2 := (c + 1) % cols
				var a: int = ids[r][c]
				var b: int = ids[r][c2]
				var d: int = ids[r + 1][c]
				var e: int = ids[r + 1][c2]
				var p0: Vector3 = (_v[a] + _v[e]) * 0.5
				var into := inside if side == 0 else p0 * 2.0 - inside
				_tri(a, b, e, into)
				_tri(a, e, d, into)


func _reset() -> void:
	_v = PackedVector3Array()
	_c = PackedColorArray()
	_uv = PackedVector2Array()
	_idx = PackedInt32Array()
	_ref = PackedVector2Array()
	_covered = {}


func _take_mesh() -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(_v.size())
	for i in range(0, _idx.size(), 3):
		var a := _v[_idx[i]]
		var n := -(_v[_idx[i + 1]] - a).cross(_v[_idx[i + 2]] - a)
		for k in 3:
			normals[_idx[i + k]] += n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 1e-12 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	if _skin_refs:
		# UV2: vértice de la piel que tiene debajo (índice = x + 256·y).
		_ref.resize(_v.size())
		for i in _v.size():
			var b := maxi(_nearest_body_vertex(_v[i]), 0)
			_ref[i] = Vector2(b % 256, b / 256)
		arrays[Mesh.ARRAY_TEX_UV2] = _ref
	arrays[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	print("  %d vértices, %d triángulos" % [_v.size(), _idx.size() / 3])
	_reset()
	return mesh


# --- Peinado -----------------------------------------------------------------------------

func _make(style: String) -> void:
	_use_map(_head_map)
	S = BASE.duplicate(true)
	S.merge(STYLES[style], true)
	rng.seed = S["seed"]
	_reset()
	_gomas = []
	if S["flow"] == "goma":
		for at in (S["gomas"] if S.has("gomas") else [S["goma"]]):
			_gomas.append(_surface(at))
		_goma = _gomas[0][0]
		_goma_n = _gomas[0][1]
	_build_cap()
	if S["locks"] > 0:
		_scalp_locks()
	for g in _gomas:
		_goma = g[0]
		_goma_n = g[1]
		if S.has("tail"):
			_ponytail()
		if S.has("bun"):
			_bun()
		if S.has("braid"):
			_braid()
	if S.has("spikes"):
		_spikes()
	if S["drape"]:
		_curtain()
	var hair_mesh := _take_mesh()
	var scene := Node3D.new()
	scene.name = "Pelo_" + style
	var hair := MeshInstance3D.new()
	hair.name = "Pelo"
	hair.mesh = hair_mesh
	var mat := StandardMaterial3D.new()
	mat.resource_name = "Pelo"
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.75
	hair_mesh.surface_set_material(0, mat)
	scene.add_child(hair)
	hair.owner = scene
	if not _band.is_empty():
		_v = _band["v"]
		_c = _band["c"]
		_uv = _band["uv"]
		_idx = _band["idx"]
		_band = {}
		var band_mesh := _take_mesh()
		var band_mat := StandardMaterial3D.new()
		band_mat.resource_name = "Goma"
		band_mat.albedo_color = Color(0.86, 0.22, 0.36)
		band_mat.roughness = 0.5
		band_mesh.surface_set_material(0, band_mat)
		var band := MeshInstance3D.new()
		band.name = "Goma"
		band.mesh = band_mesh
		scene.add_child(band)
		band.owner = scene
	_export(scene, OUT_PATH % style)


func _export(scene: Node3D, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(scene, state)
	if err == OK:
		err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("No se pudo exportar %s (%d)" % [path, err])
	else:
		print("  exportado ", path)
	scene.free()


## Casquete: la piel por encima de la línea del pelo, separada poco en el borde y más hacia
## dentro. Es una rejilla por ángulo alrededor de la cabeza (columnas) y distancia desde la
## coronilla hasta la línea del pelo (filas).
func _build_cap() -> void:
	var cols := 120 if not S.has("afro") else 180
	var rows := 30 if not S.has("afro") else 56
	var grid := []  # [fila][columna] = punto de la piel
	var normals := []
	for r in rows + 1:
		grid.append([])
		normals.append([])
	for k in cols:
		var a := TAU * k / cols - PI
		# Ángulo desde arriba en el que la piel baja hasta la línea del pelo.
		var lo := 0.2
		var hi := 2.5
		for _i in 30:
			var mid := (lo + hi) * 0.5
			var p: Vector3 = _surface(HEAD_CENTER + Vector3(sin(mid) * sin(a), cos(mid), sin(mid) * cos(a)))[0]
			if p.y > _hairline(p):
				lo = mid
			else:
				hi = mid
		for r in rows + 1:
			var th := lo * float(r) / rows
			var sn := _surface(HEAD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))
			grid[r].append(sn[0])
			normals[r].append(sn[1])
	# Distancia de cada punto al borde, bajando por su columna.
	var dist := []
	for r in rows + 1:
		dist.append([])
		dist[r].resize(cols)
	for k in cols:
		dist[rows][k] = 0.0
		for r in range(rows - 1, -1, -1):
			dist[r][k] = dist[r + 1][k] + (grid[r][k] - grid[r + 1][k]).length()
	_cap_edge = []
	for k in cols:
		_cap_edge.append(grid[rows][k])
	# Triángulos de la piel para repartir raíces.
	_cap_tris = []
	_cap_areas = PackedFloat32Array()
	_cap_total = 0.0
	for r in rows:
		for k in cols:
			var k2 := (k + 1) % cols
			for tri in [[grid[r][k], grid[r][k2], grid[r + 1][k2]], [grid[r][k], grid[r + 1][k2], grid[r + 1][k]]]:
				var area: float = 0.5 * (tri[1] - tri[0]).cross(tri[2] - tri[0]).length()
				if area > 1e-9:
					_cap_tris.append(tri)
					_cap_areas.append(area)
					_cap_total += area
	# Bultos del afro: rizos repartidos por direcciones.
	# Bultos del afro: rizos grandes y, encima, otros pequeños, por direcciones desde su centro.
	var curls := []
	var small := []
	if S.has("afro"):
		for list in [[curls, 170, 0.15, 0.23], [small, 420, 0.06, 0.10]]:
			while list[0].size() < list[1]:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				if d.length() > 0.05 and d.length() <= 1.0:
					list[0].append([d.normalized(), rng.randf_range(list[2], list[3])])
	var points := []
	var shades := []
	for r in rows + 1:
		points.append([])
		shades.append([])
		for k in cols:
			var t := _smooth(dist[r][k] / S["cap_blend"])
			var p: Vector3 = grid[r][k]
			var n: Vector3 = normals[r][k]
			var lift: float = S["cap_lift_edge"] + (S["cap_lift_in"] - S["cap_lift_edge"]) * t + _volume(p) * 0.85 * t
			var shade: float = S["shade_cap"] + 0.10 * t
			if S.has("afro"):
				# Hasta una esfera alrededor de la cabeza, con bultos de rizos.
				var ca: Vector3 = S["afro_center"]
				var dir := (p - ca).normalized()
				var bump := 0.0
				var bump2 := 0.0
				for curl in curls:
					var ang: float = acos(clampf(dir.dot(curl[0]), -1.0, 1.0))
					bump = maxf(bump, 1.0 - pow(ang / curl[1], 2.0))
				for curl in small:
					var ang: float = acos(clampf(dir.dot(curl[0]), -1.0, 1.0))
					bump2 = maxf(bump2, 1.0 - pow(ang / curl[1], 2.0))
				var b := bump * 0.7 + bump2 * 0.3
				var ramp := _smooth(dist[r][k] / S["afro_ramp"])
				var out := maxf(0.0, (ca + dir * S["afro"] - p).dot(n))
				lift += (out + S["afro_bump"] * (b - 0.6)) * ramp
				shade = lerpf(0.40, 1.0, b) * lerpf(0.7, 1.0, ramp)
			points[r].append(p + n * lift)
			shades[r].append(shade)
	# La fila de la coronilla es un solo punto: la rejilla la trata como una tira degenerada.
	_sheet(points, shades, HEAD_CENTER, true)


func _random_cap_point() -> Vector3:
	var x := rng.randf() * _cap_total
	var acc := 0.0
	var tri: Array = _cap_tris[-1]
	for i in _cap_areas.size():
		acc += _cap_areas[i]
		if acc >= x:
			tri = _cap_tris[i]
			break
	var u := rng.randf()
	var v := rng.randf()
	if u + v > 1.0:
		u = 1.0 - u
		v = 1.0 - v
	return _surface(tri[0] + (tri[1] - tri[0]) * u + (tri[2] - tri[0]) * v)[0]


## Dirección del pelo en p, pegada a la superficie.
func _flow(p: Vector3, n: Vector3) -> Vector3:
	var d: Vector3
	if S["flow"] == "goma":
		d = _nearest_goma(p) - p
	else:
		var r := p - WHORL
		d = r.normalized()
		# Cerca de la coronilla gira en espiral (remolino) en vez de salir en estrella.
		d += n.cross(r).normalized() * 1.1 * maxf(0.0, 1.0 - r.length() / 0.16)
		var front := maxf(0.0, cos(_angle(p)))
		if S["part"] is float:
			# Raya: el pelo de delante se aparta a cada lado de ella.
			d += Vector3(signf(p.x - S["part"]) * 0.9, 0, 0.0) * front * front
		else:
			# El flequillo se peina un poco hacia un lado.
			d += Vector3(S["sweep"], 0, 0) * front * front
		# Hacia abajo cuanto más lejos de la coronilla.
		d += Vector3(0, -0.6, 0) * maxf(0.0, (WHORL.y - p.y) / 0.3)
	d -= n * d.dot(n)
	if d.length() < 1e-6:
		d = Vector3(0, 0, 1) - n * n.z
	return d.normalized()


## La goma más cercana a p.
func _nearest_goma(p: Vector3) -> Vector3:
	var best: Vector3 = _gomas[0][0]
	for g in _gomas:
		if p.distance_to(g[0]) < p.distance_to(best):
			best = g[0]
	return best


func _stops(p: Vector3) -> bool:
	if S["flow"] == "goma" and p.distance_to(_nearest_goma(p)) < 0.03:
		return true
	return p.y < _hairline(p) - _interp(S["overhang"], _angle(p))


## Camino de un mechón por la piel: [puntos, normales, índice desde el que cae recto o -1].
func _grow(root: Vector3, length: float, jitter_amount: float) -> Array:
	var pts := [root]
	var nrm := [_surface(root)[1]]
	var p := root
	var travelled := 0.0
	var step := 0.008
	var jitter := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * jitter_amount
	while travelled < length:
		var sn := _surface(p)
		var loc: Vector3 = sn[0]
		var n: Vector3 = sn[1]
		var d := _flow(loc, n) + jitter - n * jitter.dot(n)
		p = loc + d.normalized() * step
		travelled += step
		var sn2 := _surface(p)
		if _stops(sn2[0]):
			# Donde el pelo cae, al llegar al borde cae recto desde ahí.
			if _drape_side(sn2[0]) and pts.size() > 1:
				return [pts, nrm, pts.size() - 1]
			break
		pts.append(sn2[0])
		nrm.append(sn2[1])
		if _drapes(sn2[0]):
			return [pts, nrm, pts.size() - 1]
	return [pts, nrm, -1]


func _resample(pts: Array, count: int) -> Array:
	var lengths := [0.0]
	for i in pts.size() - 1:
		lengths.append(lengths[-1] + (pts[i + 1] - pts[i]).length())
	var total: float = lengths[-1]
	var out := []
	var j := 0
	for i in count:
		var target := total * i / (count - 1)
		while j < pts.size() - 2 and lengths[j + 1] < target:
			j += 1
		var seg: float = lengths[j + 1] - lengths[j]
		var t: float = 0.0 if seg < 1e-9 else (target - lengths[j]) / seg
		out.append(pts[j].lerp(pts[j + 1], t))
	return out


func _layer_for(root: Vector3) -> float:
	var t: float
	if S["flow"] == "goma":
		# Hacia la goma: encima el que viene de más lejos.
		t = 1.0 - minf(1.0, root.distance_to(_nearest_goma(root)) / 0.45)
	else:
		t = minf(1.0, (root - WHORL).length() / 0.42)
	return S["layer_min"] + (S["layer_max"] - S["layer_min"]) * (1.0 - t)


## Un mechón: tira aplanada que se afila hacia la punta. Devuelve false si no cabe.
## tuck: 0..1, cuánto baja la punta hacia la piel (los de la línea del pelo).
## tuft: cuánto se levanta la punta de la cabeza (mechones de punta).
## root_lift: altura de la raíz sobre la piel (por defecto, dentro del casquete);
## root_width: ancho de la raíz (fracción del ancho del mechón).
func _lock(root: Vector3, length: float, width: float, flatness: float, tuck: float,
		layer: float, jitter_amount: float, tuft := 0.0, root_lift := -1.0, root_width := 0.55) -> bool:
	var grown := _grow(root, length, jitter_amount)
	var raw: Array = grown[0]
	var raw_n: Array = grown[1]
	var drape_at: int = grown[2]
	if drape_at >= 0:
		# Desde aquí cae recto hasta el bajo, con una onda suave de lado.
		var start: Vector3 = raw[drape_at]
		var a0 := _angle(start)
		var hem := _interp(S["hem"], a0) + rng.randf_range(-0.015, 0.015)
		# Ondas: con «waves», todos los mechones ondulan a la vez (en fase con la altura, como
		# un pelo ondulado de verdad) y más seguido; si no, cada uno a su aire y suave.
		var waves: bool = S.get("waves", false)
		var phase := rng.randf_range(-0.35, 0.35) if waves else rng.randf() * TAU
		var amp: float = S["sway"] * (rng.randf_range(0.85, 1.0) if waves else rng.randf_range(0.5, 1.0))
		var freq: float = S.get("wave_freq", 9.0)
		var y := start.y - 0.012
		while y > hem:
			var along := -y if waves else start.y - y
			# Las ondas empiezan suaves donde el pelo empieza a caer.
			var grow := _smooth((start.y - y) / 0.08) if waves else 1.0
			var a := a0 + amp * grow * sin(phase + along * freq) / 0.25
			var r := _drape_r(a, y)
			if waves:
				# Y hacia fuera y vuelta (nunca hacia dentro: ahí está el cuerpo).
				r += amp * 0.7 * grow * (0.5 + 0.5 * cos(phase + along * freq))
			raw.append(Vector3(HEAD_CENTER.x + sin(a) * r, y, HEAD_CENTER.z + cos(a) * r))
			raw_n.append(Vector3(sin(a), 0.0, cos(a)))
			y -= 0.012
	if raw.size() < 4:
		return false
	for i in range(1, raw.size()):
		var key := Vector3i((raw[i] / S["fill_gap"]).floor())
		_covered[key] = true
	# Altura de cada punto sobre la piel.
	var lengths := [0.0]
	for i in raw.size() - 1:
		lengths.append(lengths[-1] + (raw[i + 1] - raw[i]).length())
	var total: float = lengths[-1]
	var vol_drape := _volume(raw[drape_at]) if drape_at >= 0 else 0.0
	var centers := []
	for i in raw.size():
		var s: float = lengths[i] / total
		var loc: Vector3 = raw[i]
		var n: Vector3 = raw_n[i]
		var draped := drape_at >= 0 and i >= drape_at
		var below := 0.0 if draped else maxf(0.0, _hairline(loc) - loc.y)
		var base: float = S["cap_lift_in"] * 0.55 - (S["cap_lift_in"] * 0.55 - 0.0025) * tuck * pow(s, 1.5)
		var rise := _smooth(s / 0.25) if drape_at < 0 else _smooth(lengths[i] / 0.06)
		var lift: float = base + layer * rise + 0.15 * below + (vol_drape if draped else _volume(loc))
		var flare := clampf((s - 0.45) / 0.55, 0.0, 1.0)
		lift += S["curl_out"] * flare * flare * (1.0 - tuck) + tuft * pow(s, 1.4)
		if draped:
			lift -= S["curl_in"] * _smooth((s - 0.82) / 0.18)
		if root_lift >= 0.0:
			lift = lerpf(root_lift, lift, _smooth(s / 0.2))
		elif i == 0:
			lift = S["cap_lift_in"] * 0.4 + _volume(loc) * 0.6
		centers.append(loc + n * lift)
	var count := maxi(S["min_rings"], int(total / S["ring_gap"]) + 1)
	var ring_c := _resample(centers, count)
	var ring_n := _resample(raw_n, count)
	for i in count:
		ring_n[i] = (ring_n[i] as Vector3).normalized()
	# Onda de lado: el mechón se curva hacia un lado y la punta vuelve un poco.
	if S["curl_side"] > 0.0:
		var wave := (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(0.6, 1.0)
		for i in range(1, count):
			var s := float(i) / (count - 1)
			var t: Vector3 = (ring_c[mini(i + 1, count - 1)] - ring_c[i - 1]).normalized()
			var side: Vector3 = t.cross(ring_n[i]).normalized()
			ring_c[i] += side * wave * S["curl_side"] * sin(PI * s * 1.25)
	var widths := []
	for i in count:
		var s := float(i) / (count - 1)
		widths.append(width * pow(1.0 - pow(s, S["tip_sharpness"]), 0.7) * lerpf(root_width, 1.0, _smooth(s / 0.15)))
	_tube(ring_c, ring_n, widths, flatness, S["underside"], rng.randf_range(S["tint"], 1.0),
		S["sides"], S["shade_root"])
	return true


func _scalp_locks() -> void:
	# Raíces repartidas por toda la cabeza, separadas entre sí.
	var roots := []
	var tries := 0
	while roots.size() < S["locks"] and tries < S["locks"] * 400:
		tries += 1
		var p := _random_cap_point()
		# Pocas pegadas al borde, salvo en el flequillo: para eso está la fila del borde.
		if p.y - _hairline(p) < 0.03 and (cos(_angle(p)) < 0.7 or S["flow"] == "goma"):
			continue
		# En el pelo que cae, nada que nazca por debajo de lo más ancho (lo tapa la cortina).
		if _drapes(p):
			continue
		var ok := true
		for q in roots:
			if p.distance_to(q) < S["root_gap"]:
				ok = false
				break
		if ok:
			roots.append(p)
	var made := 0
	# Peinado hacia atrás: la raíz mira a la frente, así que va afilada y metida.
	var pulled: bool = S["flow"] == "goma"
	var root_lift: float = S["cap_lift_in"] * 0.5 if pulled else -1.0
	var root_width := 0.25 if pulled else 0.55
	for p in roots:
		made += int(_lock(p, rng.randf_range(S["length"][0], S["length"][1]),
			rng.randf_range(S["width"][0], S["width"][1]), rng.randf_range(S["flat"][0], S["flat"][1]),
			0.0, _layer_for(p), 0.12, 0.0, root_lift, root_width))
	# Remolino de la coronilla.
	for k in S["crown_locks"]:
		var ang: float = TAU * k / S["crown_locks"]
		var sn := _surface(WHORL)
		var tangent: Vector3 = (sn[1] as Vector3).cross(Vector3.RIGHT).normalized()
		var root_p: Vector3 = _surface(sn[0] + tangent.rotated(sn[1], ang) * 0.018)[0]
		made += int(_lock(root_p, rng.randf_range(0.11, 0.15) * (2.0 if S["drape"] else 1.0),
			rng.randf_range(0.060, 0.075), rng.randf_range(0.24, 0.30), 0.0, S["layer_max"] + 0.003, 0.05))
	# Fila de la línea del pelo: mechones cortos que tapan el borde del casquete.
	if S["edge_locks"]:
		var pts := []
		for p in _cap_edge:
			var far := true
			for q in pts:
				if p.distance_to(q) < S["edge_spacing"]:
					far = false
					break
			if far:
				pts.append(p)
		for p in pts:
			var sn := _surface(p)
			if pulled:
				# Peinado hacia atrás: nace justo en la línea del pelo, metido en la piel.
				var root_p: Vector3 = _surface(sn[0] + _flow(sn[0], sn[1]) * 0.006)[0]
				made += int(_lock(root_p, rng.randf_range(S["edge_length"][0], S["edge_length"][1]),
					rng.randf_range(S["edge_width"][0], S["edge_width"][1]), rng.randf_range(0.20, 0.24),
					0.0, S["layer_min"] * 0.5, 0.06, 0.0, 0.0008, 0.15))
				continue
			var root_p: Vector3 = _surface(sn[0] - _flow(sn[0], sn[1]) * 0.035)[0]
			made += int(_lock(root_p, rng.randf_range(S["edge_length"][0], S["edge_length"][1]),
				rng.randf_range(S["edge_width"][0], S["edge_width"][1]), rng.randf_range(0.20, 0.24),
				1.0, S["layer_min"] * 0.5, 0.10))
	# Huecos: donde el casquete quede a la vista, otro mechón que nazca un poco más arriba.
	var filled := 0
	for _i in S["fill_tries"]:
		var p := _random_cap_point()
		if p.y - _hairline(p) < 0.015 or _drapes(p):
			continue
		if _covered.has(Vector3i((p / S["fill_gap"]).floor())):
			continue
		var sn := _surface(p)
		var root_p: Vector3 = _surface(p - _flow(sn[0], sn[1]) * 0.035)[0]
		if _lock(root_p, rng.randf_range(S["length"][0], S["length"][1]) * 0.7,
				rng.randf_range(S["width"][0] * 0.92, S["width"][1] * 0.94),
				rng.randf_range(S["flat"][0], S["flat"][1]), 0.0, _layer_for(root_p), 0.10, 0.0,
				root_lift, root_width):
			made += 1
			filled += 1
	print("  mechones: %d (huecos rellenados: %d)" % [made, filled])


## Cortina por debajo del pelo que cae, por las dos caras: tapa los huecos entre mechones.
func _curtain() -> void:
	var cols := 72
	var from: float = S["curtain_from"]
	var points := []
	var shades := []
	var rows := 24
	var lift: float = S["cap_lift_in"] * 0.9 + S["volume"] * 0.85
	for r in rows + 1:
		points.append([])
		shades.append([])
	for c in cols + 1:
		# De un lado al otro pasando por la nuca.
		var a := from + (TAU - 2.0 * from) * c / cols
		a = wrapf(a, -PI, PI)
		var top := _drape_top(a) + 0.03
		var hem := _interp(S["hem"], a) + 0.03
		# En los bordes de los lados se mete un poco, para que lo tapen los mechones.
		var edge := 1.0 - _smooth(minf(c, cols - c) / 6.0)
		for r in rows + 1:
			var y := lerpf(top, hem, float(r) / rows)
			var rad := _drape_r(a, y) + lift - 0.02 * edge
			if r == rows:
				rad -= S["curl_in"] * 0.6
			points[r].append(Vector3(HEAD_CENTER.x + sin(a) * rad, y, HEAD_CENTER.z + cos(a) * rad))
			shades[r].append(0.78)
	_sheet(points, shades, Vector3(HEAD_CENTER.x, 0.5, HEAD_CENTER.z), false, true, true)
	# Mechones por encima de toda la cortina, en dos capas, para que no se vea.
	var made := 0
	for layer in 2:
		var a := from + 0.09 * layer
		while a < TAU - from:
			var aa := wrapf(a + rng.randf_range(-0.03, 0.03), -PI, PI)
			var th := _drape_elevation(aa) - 0.22
			var root_p: Vector3 = _surface(HEAD_CENTER + Vector3(sin(th) * sin(aa), cos(th), sin(th) * cos(aa)))[0]
			made += int(_lock(root_p, 0.25, rng.randf_range(S["width"][0], S["width"][1]) * 1.1,
				rng.randf_range(S["flat"][0], S["flat"][1]), 0.0, S["layer_min"] + 0.002 * layer, 0.02))
			a += 0.13
	print("  mechones de la cortina: %d" % made)


## Ángulo desde arriba (en el mapa de la cabeza) en el que el pelo empieza a caer recto.
func _drape_elevation(a: float) -> float:
	var th := 1.0
	while th < 2.4:
		var p: Vector3 = _surface(HEAD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))[0]
		var rr := Vector2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z).length()
		if rr < _drape_r(a, p.y, true) - 0.004 or p.y < _hairline(p) - _interp(S["overhang"], a):
			return th
		th += 0.01
	return th


## Altura a la que el pelo empieza a caer recto en el ángulo a.
func _drape_top(a: float) -> float:
	var th := _drape_elevation(a)
	return (_surface(HEAD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))[0] as Vector3).y


## Anillo (toro) alrededor de `axis` en `center`, en la malla de la goma.
func _band_ring(center: Vector3, axis: Vector3, radius: float, thick: float) -> void:
	var save := [_v, _c, _uv, _idx]
	if _band.is_empty():
		_band = {"v": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "idx": PackedInt32Array()}
	_v = _band["v"]
	_c = _band["c"]
	_uv = _band["uv"]
	_idx = _band["idx"]
	var b1 := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var b2 := axis.cross(b1).normalized()
	var segs := 20
	var around := 8
	var ids := []
	for i in segs:
		var ang := TAU * i / segs
		var dir := b1 * cos(ang) + b2 * sin(ang)
		var ring := []
		for k in around:
			var ph := TAU * k / around
			ring.append(_vert(center + dir * (radius + cos(ph) * thick) + axis * sin(ph) * thick * 1.4, 1.0, Vector2.ZERO))
		ids.append(ring)
	for i in segs:
		var i2 := (i + 1) % segs
		var ang := TAU * (i + 0.5) / segs
		var inner := center + (b1 * cos(ang) + b2 * sin(ang)) * radius
		for k in around:
			var k2 := (k + 1) % around
			_tri(ids[i][k], ids[i2][k], ids[i2][k2], inner)
			_tri(ids[i][k], ids[i2][k2], ids[i][k2], inner)
	_band = {"v": _v, "c": _c, "uv": _uv, "idx": _idx}
	_v = save[0]
	_c = save[1]
	_uv = save[2]
	_idx = save[3]


## Marco a lo largo de una curva (transporte paralelo).
static func _frames(axis: Array, first: Vector3) -> Array:
	var out := []
	var b := first
	for i in axis.size():
		var t: Vector3 = (axis[mini(i + 1, axis.size() - 1)] - axis[maxi(i - 1, 0)]).normalized()
		b = (b - t * b.dot(t)).normalized()
		out.append([t, b, t.cross(b).normalized()])
	return out


func _bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t


## Coleta: mechones alrededor de un eje que sale de la goma hacia atrás y cae.
func _ponytail() -> void:
	var length: float = S["tail"]
	var tail_r: float = S.get("tail_radius", 0.068)
	var base := _goma + _goma_n * 0.012
	var out := Vector3(_goma_n.x, 0.0, _goma_n.z).normalized()
	var p1 := base + (_goma_n + Vector3.UP * 0.35).normalized() * 0.09
	var p2 := base + out * 0.12 + Vector3.DOWN * 0.10
	var p3 := base + out * 0.08 + Vector3.DOWN * length
	var steps := 24
	var axis := []
	for i in steps + 1:
		axis.append(_bezier(base, p1, p2, p3, float(i) / steps))
	var frames := _frames(axis, Vector3.RIGHT)
	var radius := func(s: float) -> float:
		return lerpf(0.030, tail_r, _smooth(s / 0.25)) * (1.0 - 0.72 * _smooth((s - 0.55) / 0.45))
	# Alma de la coleta (para que no se vea a través) y mechones alrededor.
	var core_c := []
	var core_n := []
	var core_w := []
	for i in axis.size():
		var s := float(i) / steps
		core_c.append(axis[i])
		core_n.append(frames[i][1])
		core_w.append(radius.call(s) * 1.5)
	_tube(core_c, core_n, core_w, 1.0, 1.0, 0.85, 8, 0.5)
	var locks := 16
	for l in locks:
		var ph := TAU * l / locks + rng.randf_range(-0.15, 0.15)
		var twist := rng.randf_range(0.5, 0.9)
		var tint := rng.randf_range(0.86, 1.0)
		var end := steps - rng.randi_range(0, 3)
		var cs := []
		var ns := []
		var ws := []
		for i in end + 1:
			var s := float(i) / steps
			var ang := ph + twist * s * PI
			var radial: Vector3 = frames[i][1] * cos(ang) + frames[i][2] * sin(ang)
			cs.append(axis[i] + radial * radius.call(s) * 0.62)
			ns.append(radial)
			ws.append(TAU * radius.call(s) / locks * 2.1 * (1.0 - pow(float(i) / end, 3.0) * 0.6))
		_tube(cs, ns, ws, 0.4, 0.6, tint, 5, 0.6)
	_band_ring(base + _goma_n * 0.004, _goma_n, 0.028, 0.009)


## Moño: una bola con mechones enrollados alrededor, sobre la goma.
func _bun() -> void:
	var radius: float = S["bun"]
	var center := _goma + _goma_n * radius * 0.75
	# Bola de dentro.
	var points := []
	var shades := []
	var b1 := _goma_n.cross(Vector3.RIGHT).normalized()
	var b2 := _goma_n.cross(b1).normalized()
	for r in 13:
		var th := PI * r / 12
		points.append([])
		shades.append([])
		for c in 20:
			var ph := TAU * c / 20
			var dir := _goma_n * cos(th) + (b1 * cos(ph) + b2 * sin(ph)) * sin(th)
			points[r].append(center + dir * radius * 0.9)
			shades[r].append(0.55)
	_sheet(points, shades, center, true)
	# Mechones enrollados: arcos sobre la bola en planos distintos.
	for l in 11:
		var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := axis.cross(u)
		var span := rng.randf_range(1.3, 1.7) * PI
		var start := rng.randf() * TAU
		var cs := []
		var ns := []
		var ws := []
		var count := 22
		for i in count:
			var s := float(i) / (count - 1)
			var ang := start + span * s
			var dir := u * cos(ang) + w * sin(ang)
			var lift := 1.0 + 0.10 * sin(PI * s)
			cs.append(center + dir * radius * lift)
			ns.append(dir)
			ws.append(0.060 * pow(sin(PI * clampf(s * 1.08, 0.0, 1.0)), 0.5) + 0.004)
		_tube(cs, ns, ws, 0.35, 0.5, rng.randf_range(0.86, 1.0), 5, 0.75)
	_band_ring(_goma + _goma_n * 0.012, _goma_n, radius * 0.55, 0.010)


## Trenza: tres mechones que se cruzan alrededor de un eje que sale de la goma y baja por la
## espalda. Cada uno sigue la curva de una trenza de verdad (de lado sin(t), hacia fuera
## sin(2t) / 2, y los tres desfasados un tercio de vuelta), así que pasan por encima y por
## debajo uno del otro por turnos. Acaba en otra goma y un mechón suelto que se abre.
func _braid() -> void:
	var length: float = S["braid"]
	var base := _goma + _goma_n * 0.010
	var out := Vector3(_goma_n.x, 0.0, _goma_n.z).normalized()
	var p1 := base + _goma_n * 0.05
	# Baja pegada a la espalda (sin tocarla), no hacia fuera como la coleta.
	var p2 := base + out * 0.02 + Vector3.DOWN * 0.12
	var p3 := base - out * 0.04 + Vector3.DOWN * length
	var steps := 90
	var axis := []
	for i in steps + 1:
		axis.append(_bezier(base, p1, p2, p3, float(i) / steps))
	var frames := _frames(axis, Vector3.RIGHT)
	# Cruces de cada mechón a lo largo de la trenza, y ancho de la trenza (se estrecha).
	var crossings := 8.0
	var width := func(s: float) -> float:
		return lerpf(0.060, 0.040, s) * lerpf(0.75, 1.0, _smooth(s / 0.12))
	# Alma más oscura, para que no se vea a través entre los mechones.
	var core_c := []
	var core_n := []
	var core_w := []
	for i in axis.size():
		core_c.append(axis[i])
		core_n.append(frames[i][2])
		core_w.append(width.call(float(i) / steps) * 1.15)
	_tube(core_c, core_n, core_w, 0.8, 0.8, 0.70, 8, 0.45, false)
	for k in 3:
		var phase := TAU * k / 3.0
		var tint := rng.randf_range(0.90, 1.0)
		var cs := []
		var ns := []
		var ws := []
		for i in axis.size():
			var s := float(i) / steps
			var t := s * crossings * PI + phase
			var w: float = width.call(s)
			var side: Vector3 = frames[i][1]
			var depth: Vector3 = frames[i][2]
			cs.append(axis[i] + side * sin(t) * w * 0.62 + depth * sin(2.0 * t) * w * 0.30)
			ns.append((depth * cos(2.0 * t) + side * 0.3 * sin(t)).normalized())
			# Cada vuelta se abulta un poco en el centro, como un mechón trenzado.
			ws.append(w * (0.80 + 0.10 * cos(2.0 * t)))
		_tube(cs, ns, ws, 0.55, 0.75, tint, 6, 0.62, false)
	# Gomas: arriba, contra la cabeza, y abajo.
	_band_ring(base + _goma_n * 0.004, _goma_n, 0.030, 0.009)
	var end: Vector3 = axis[-1]
	var tangent: Vector3 = frames[-1][0]
	_band_ring(end, tangent, width.call(1.0) * 0.75, 0.007)
	# Mechón suelto del final, que se abre un poco.
	for l in 10:
		var ph := TAU * l / 10 + rng.randf_range(-0.2, 0.2)
		var radial: Vector3 = frames[-1][1] * cos(ph) + frames[-1][2] * sin(ph)
		var len := rng.randf_range(0.070, 0.100)
		var cs := []
		var ns := []
		var ws := []
		for i in 7:
			var s := i / 6.0
			cs.append(end - tangent * 0.008 + radial * width.call(1.0) * (0.35 + 0.55 * s) + tangent * len * s)
			ns.append(radial)
			ws.append(0.030 * (1.0 - 0.6 * s))
		_tube(cs, ns, ws, 0.4, 0.6, rng.randf_range(0.88, 1.0), 5, 0.75)


## Cresta: pinchos por el centro de la cabeza, de la frente a la nuca, echados hacia atrás.
func _spikes() -> void:
	var count: int = S["spikes"]
	for i in count:
		var s := float(i) / (count - 1)
		# De la frente (arriba y delante) a la nuca, por la línea del centro.
		var th := lerpf(0.95, -1.75, s)
		var x := 0.012 * (1.0 if i % 2 == 0 else -1.0)
		var sn := _surface(HEAD_CENTER + Vector3(x, cos(th), sin(th)))
		var root_p: Vector3 = sn[0]
		var n: Vector3 = sn[1]
		var back := Vector3(0, -sin(th), cos(th)) * -1.0
		back = (back - n * back.dot(n)).normalized()
		var length := lerpf(0.10, 0.17, sin(PI * clampf(s * 1.1, 0.0, 1.0))) * rng.randf_range(0.9, 1.05)
		var dir := (n * 0.85 + back * 0.55).normalized()
		var cs := []
		var ns := []
		var ws := []
		var rings := 7
		for k in rings:
			var t := float(k) / (rings - 1)
			# Se curva un poco hacia atrás al subir.
			var p := root_p - n * 0.01 + dir * length * t + back * length * 0.25 * t * t
			cs.append(p)
			ns.append(Vector3.RIGHT)
			ws.append(lerpf(0.075, 0.0, pow(t, 1.3)) + 0.004)
		_tube(cs, ns, ws, 0.45, 0.45, rng.randf_range(0.88, 1.0), 6, 0.6)


# --- Barbas ------------------------------------------------------------------------------
# Cada barba sale como assets/models/barba/barba_<estilo>.glb, con dos mallas:
# - «Barba»: casquete pegado a la mandíbula (separado 2,5 mm en el borde, por encima de la
#   lámina de la cara, y más hacia dentro) con mechones cortos que caen hacia abajo. Deja un
#   hueco para la boca.
# - «Sombra»: piel sin afeitar, semitransparente y con grano (alfa en el color de vértice),
#   por debajo de la lámina de la cara. En la barba de tres días es todo; en las demás
#   asoma un poco por el borde, así que la barba no acaba en un corte.

const BEARD_OUT := "res://assets/models/barba/barba_%s.glb"
const ALL_BEARDS := ["sombra", "bigote", "perilla", "corta", "completa", "larga", "mago"]
## Centro del mapa de la barba: dentro de la cabeza, a la altura de la boca, desde donde se
## ven la cara de abajo, la mandíbula y la parte de debajo de la barbilla.
const BEARD_CENTER := Vector3(0.0, 0.56, -0.02)
const BEARD_T_MAX := 2.9
## Celda de la rejilla de vértices del cuerpo.
const VERT_CELL := 0.02
## Boca (la que dibuja cara.gdshader): altura del centro, y medio ancho y medio alto del
## hueco que deja la barba.
const MOUTH_Y := 0.508
const MOUTH_HOLE := Vector2(0.034, 0.016)
## Línea de arriba de la barba en las mejillas: altura según el ángulo (0 = centro de la
## cara): baja desde el bigote hasta las comisuras y sube hasta las patillas.
const BEARD_TOP := [[0.0, 0.541], [0.10, 0.538], [0.18, 0.528], [0.30, 0.514], [0.50, 0.524],
	[0.75, 0.550], [1.00, 0.580], [1.25, 0.615], [1.45, 0.640]]

const BEARD_BASE := {
	"seed": 31,
	# Dónde crece: "completa" (bigote, mejillas, mandíbula y barbilla), "perilla" (bigote y
	# barbilla unidos alrededor de la boca) o "bigote".
	"region": "completa",
	# Si la región incluye la franja de encima del labio. Si no, el bigote son los mechones
	# curvados de _mustache() (mustache = true), que quedan más limpios.
	"band": true,
	# Casquete: separación de la piel en el borde y hacia dentro (con la barba, el volumen).
	"shell": true, "lift_edge": 0.0025, "lift_in": 0.006,
	# Mechones: cuántos, largo, ancho, grosor (fracción del ancho), altura sobre el casquete.
	"locks": 150, "length": [0.030, 0.050], "width": [0.024, 0.032], "flat": [0.14, 0.18],
	"layer": [0.0004, 0.0016], "root_gap": 0.012, "shade_root": 0.72, "tint": 0.9,
	"shade_cap": 0.6,
	# Cuánto siguen cayendo por debajo de la mandíbula.
	"hang": 0.0,
	# Sombra: opacidad y cuánto pasa del borde de la barba.
	"stubble": 0.32, "fringe": 0.006,
	# Barba que cuelga de la barbilla: largo (0 = no hay) y ancho arriba.
	# Barba que cuelga de la barbilla: largo (0 = no hay), ancho arriba, cuántos mechones,
	# cuánto ondula de lado y cuánto se adelanta la punta.
	"long": 0.0, "long_width": 0.11, "long_locks": 90, "wave": 0.0, "tip_curl": 0.0,
	# Bigote de mechones finos curvados (además de lo que crezca en la región).
	"mustache": false,
	# Bigote que baja por los lados de la boca hasta la barba (el de mago).
	"droop": false,
}

const BEARD_STYLES := {
	# De tres días: solo la sombra.
	"sombra": {"shell": false, "locks": 0, "stubble": 0.62, "fringe": 0.0},
	"bigote": {"seed": 32, "region": "bigote", "shell": false, "locks": 0, "mustache": true,
		"stubble": 0.0},
	"perilla": {
		"seed": 33, "region": "perilla", "locks": 90, "lift_in": 0.008, "root_gap": 0.008,
		"band": false, "mustache": true,
		"length": [0.030, 0.050], "width": [0.020, 0.028], "flat": [0.22, 0.30],
		"layer": [0.0006, 0.0024], "hang": 0.012, "stubble": 0.25, "fringe": 0.004,
	},
	"corta": {"band": false, "mustache": true},
	"completa": {
		"seed": 35, "locks": 190, "lift_in": 0.013, "root_gap": 0.013,
		"band": false, "mustache": true,
		"length": [0.050, 0.080], "width": [0.032, 0.042], "flat": [0.26, 0.32],
		"layer": [0.0010, 0.0040], "hang": 0.028, "shade_root": 0.62,
	},
	"larga": {
		"seed": 36, "locks": 190, "lift_in": 0.013, "root_gap": 0.013,
		"band": false, "mustache": true,
		"length": [0.050, 0.080], "width": [0.032, 0.042], "flat": [0.26, 0.32],
		"layer": [0.0010, 0.0040], "hang": 0.028, "shade_root": 0.62,
		"long": 0.19, "long_width": 0.13, "long_locks": 100, "wave": 0.008, "tip_curl": 0.005,
	},
	# De mago: muy larga (hasta la barriga), ondulada, con la punta hacia delante y un bigote
	# que cae hasta ella.
	"mago": {
		"seed": 37, "locks": 200, "lift_in": 0.015, "root_gap": 0.013,
		"band": false,
		"length": [0.060, 0.090], "width": [0.034, 0.044], "flat": [0.26, 0.32],
		"layer": [0.0010, 0.0040], "hang": 0.035, "shade_root": 0.62,
		"long": 0.40, "long_width": 0.17, "long_locks": 105, "wave": 0.022, "tip_curl": 0.03,
		"mustache": true, "droop": true,
	},
}

var B := {}


static func _edge(d: float, w: float) -> float:
	return _smooth(d / w + 0.5)


## Cuánta barba hay en el punto p de la piel (0 a 1, con el borde suave); grow aparta el
## borde hacia fuera (para la sombra).
func _beard_mask(p: Vector3, grow := 0.0) -> float:
	var a := _angle(p)
	var rr := Vector2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z).length()
	var x := absf(p.x)
	var front := _edge(p.z - 0.10, 0.03)
	var m: float
	match B["region"]:
		"completa":
			m = _edge(_interp(BEARD_TOP, a) + grow - p.y, 0.008) * _edge(1.40 + grow * 4.0 - absf(a), 0.05)
		"perilla":
			# Barbilla y, a los lados de la boca, hasta donde acaba el bigote.
			var side := 0.016 * _edge(MOUTH_Y + 0.010 - p.y, 0.008)
			m = _edge(0.042 + side + grow - x, 0.008) * _edge(0.541 + grow - p.y, 0.006) * front
		_:
			var low := 0.511 - 0.014 * pow(minf(x / 0.046, 1.0), 2.0)
			m = _edge(0.046 + grow - x, 0.008) * _edge(0.541 + grow - p.y, 0.006) \
				* _edge(p.y - low + grow, 0.005) * front
	# Sin la franja de encima del labio, si el bigote va aparte.
	if not B["band"]:
		m *= 1.0 - front * _edge(0.050 - x, 0.012) * _edge(p.y - (MOUTH_Y + 0.006), 0.006) \
			* _edge(0.560 - p.y, 0.01)
	# Ni el cuello ni la boca.
	m *= _edge(rr - 0.088 + grow, 0.012) * _edge(p.y - 0.385 + grow, 0.010)
	var e := Vector2(x / MOUTH_HOLE.x, (p.y - MOUTH_Y) / MOUTH_HOLE.y).length()
	m *= 1.0 - (1.0 - _edge(e - 1.0, 0.35)) * front
	return m


func _make_beard(style: String) -> void:
	_use_map(_beard_map)
	B = BEARD_BASE.duplicate(true)
	B.merge(BEARD_STYLES[style], true)
	rng.seed = B["seed"]
	_reset()
	# Rejilla sobre la piel: ángulo alrededor (columnas) y desde arriba (filas).
	var cols := 170
	var rows := 90
	var pts := []
	var nrm := []
	var mask := []
	var fringe := []
	for r in rows + 1:
		var th := lerpf(1.25, 2.85, float(r) / rows)
		var prow := []
		var nrow := []
		var mrow := PackedFloat32Array()
		var frow := PackedFloat32Array()
		for c in cols + 1:
			var a := lerpf(-1.6, 1.6, float(c) / cols)
			var sn := _surface(BEARD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))
			prow.append(sn[0])
			nrow.append(sn[1])
			mrow.append(_beard_mask(sn[0]))
			frow.append(_beard_mask(sn[0], B["fringe"]))
		pts.append(prow)
		nrm.append(nrow)
		mask.append(mrow)
		fringe.append(frow)
	var inside := BEARD_CENTER
	_skin_refs = true
	# Sombra (su propia malla, semitransparente). Con la mitad de puntos basta: el grano fino
	# lo dibuja su shader.
	var sid := {}
	for r in range(0, rows, 2):
		for c in range(0, cols, 2):
			var q := [[r, c], [r, c + 2], [r + 2, c + 2], [r + 2, c]]
			var any := false
			for k in q:
				any = any or fringe[k[0]][k[1]] > 0.02
			if not any or B["stubble"] <= 0.0:
				continue
			var ids := []
			for k in q:
				var key: int = k[0] * (cols + 1) + k[1]
				if not sid.has(key):
					var p: Vector3 = pts[k[0]][k[1]]
					var n: Vector3 = nrm[k[0]][k[1]]
					# Grano: cada vértice con su propia opacidad.
					var grain := rng.randf_range(0.65, 1.0)
					sid[key] = _vert(p + n * 0.0012, 0.85, Vector2.ZERO, B["stubble"] * fringe[k[0]][k[1]] * grain)
				ids.append(sid[key])
			_tri(ids[0], ids[1], ids[2], inside)
			_tri(ids[0], ids[2], ids[3], inside)
	var stubble_mesh := _take_mesh() if not _idx.is_empty() else null
	# Casquete de la barba.
	var roots := []
	if B["shell"]:
		# Los puntos de fuera junto a uno de dentro se llevan hasta el borde (donde la máscara
		# vale ISO), así el borde no sale en escalera.
		var iso := 0.45
		var vid := {}
		for r in rows:
			for c in cols:
				var q := [[r, c], [r, c + 1], [r + 1, c + 1], [r + 1, c]]
				var count_in := 0
				for k in q:
					count_in += int(mask[k[0]][k[1]] >= iso)
				if count_in == 0:
					continue
				var ids := []
				for k in q:
					var key: int = k[0] * (cols + 1) + k[1]
					if not vid.has(key):
						var p: Vector3 = pts[k[0]][k[1]]
						var n: Vector3 = nrm[k[0]][k[1]]
						var m: float = mask[k[0]][k[1]]
						if m < iso:
							var best := [-1.0, p, n]
							for d in [[0, 1], [0, -1], [1, 0], [-1, 0], [1, 1], [1, -1], [-1, 1], [-1, -1]]:
								var rr: int = k[0] + d[0]
								var cc: int = k[1] + d[1]
								if rr < 0 or rr > rows or cc < 0 or cc > cols:
									continue
								if mask[rr][cc] >= iso and mask[rr][cc] > best[0]:
									best = [mask[rr][cc], pts[rr][cc], nrm[rr][cc]]
							if best[0] > 0.0:
								var t_iso := clampf((iso - m) / (best[0] - m), 0.0, 1.0)
								p = p.lerp(best[1], t_iso)
								n = n.lerp(best[2], t_iso).normalized()
								m = iso
						var t := _smooth((m - iso) / (1.0 - iso))
						var lift: float = B["lift_edge"] + (B["lift_in"] - B["lift_edge"]) * t
						vid[key] = _vert(p + n * lift, B["shade_cap"] + 0.15 * t, CAP_UV)
					ids.append(vid[key])
				_tri(ids[0], ids[1], ids[2], inside)
				_tri(ids[0], ids[2], ids[3], inside)
				var p0: Vector3 = pts[r][c]
				if mask[r][c] > 0.6:
					roots.append(p0)
	# Mechones, separados entre sí.
	for i in range(roots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = roots[i]
		roots[i] = roots[j]
		roots[j] = tmp
	var chosen := []
	var taken := {}
	var gap: float = B["root_gap"]
	for p in roots:
		if chosen.size() >= B["locks"]:
			break
		var key := Vector3i((p / gap).floor())
		var ok := true
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					var other = taken.get(key + Vector3i(dx, dy, dz))
					if other != null and (other as Vector3).distance_to(p) < gap:
						ok = false
		if ok:
			taken[key] = p
			chosen.append(p)
	var made := 0
	for p in chosen:
		made += int(_beard_lock(p))
	if B["mustache"]:
		_mustache()
	if B["long"] > 0.0:
		_long_beard(pts, nrm, mask)
	print("  mechones de barba: %d" % made)
	var scene := Node3D.new()
	scene.name = "Barba_" + style
	if not _idx.is_empty():
		var beard_mesh := _take_mesh()
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Barba"
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.8
		beard_mesh.surface_set_material(0, mat)
		var beard := MeshInstance3D.new()
		beard.name = "Barba"
		beard.mesh = beard_mesh
		scene.add_child(beard)
		beard.owner = scene
	if stubble_mesh != null:
		var smat := StandardMaterial3D.new()
		smat.resource_name = "Sombra"
		smat.vertex_color_use_as_albedo = true
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		stubble_mesh.surface_set_material(0, smat)
		var stubble := MeshInstance3D.new()
		stubble.name = "Sombra"
		stubble.mesh = stubble_mesh
		scene.add_child(stubble)
		stubble.owner = scene
	_skin_refs = false
	_export(scene, BEARD_OUT % style)


## Dirección de la barba: hacia abajo; el bigote, hacia los lados.
func _beard_flow(p: Vector3, n: Vector3) -> Vector3:
	var d := Vector3(0.0, -1.0, -0.15)
	if p.y > MOUTH_Y and absf(p.x) < 0.05 and p.z > 0.12:
		d = Vector3(signf(p.x) * 1.0, -0.6, 0.0)
	d -= n * d.dot(n)
	if d.length() < 1e-6:
		d = Vector3(0, 0, -1) - n * n.dot(Vector3(0, 0, -1))
	return d.normalized()


func _beard_lock(root: Vector3) -> bool:
	var length := rng.randf_range(B["length"][0], B["length"][1])
	var width := rng.randf_range(B["width"][0], B["width"][1])
	var flat := rng.randf_range(B["flat"][0], B["flat"][1])
	var layer := rng.randf_range(B["layer"][0], B["layer"][1])
	var jitter := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.15
	var pts := [root]
	var nrm := [_surface(root)[1]]
	var masks := [1.0]
	var p := root
	var travelled := 0.0
	var step := 0.004
	var hanging := 0.0
	while travelled < length:
		if hanging > 0.0:
			# Por debajo de la mandíbula sigue cayendo, sin piel debajo.
			p += Vector3(0.0, -step, step * 0.25)
			pts.append(p)
			nrm.append(nrm[-1])
			masks.append(masks[-1])
			hanging += step
			travelled += step
			if hanging > B["hang"]:
				break
			continue
		var sn := _surface(p)
		var d := _beard_flow(sn[0], sn[1]) + jitter
		p = (sn[0] as Vector3) + d.normalized() * step
		travelled += step
		var sn2 := _surface(p)
		var m := _beard_mask(sn2[0])
		if m < 0.45:
			if B["hang"] > 0.0 and (sn2[0] as Vector3).y < 0.47 and pts.size() > 2:
				hanging = step
				p = pts[-1]
				continue
			break
		p = sn2[0]
		pts.append(p)
		nrm.append(sn2[1])
		masks.append(m)
	if pts.size() < 4:
		return false
	var centers := []
	var lengths := [0.0]
	for i in pts.size() - 1:
		lengths.append(lengths[-1] + (pts[i + 1] - pts[i]).length())
	var total: float = lengths[-1]
	for i in pts.size():
		var s: float = lengths[i] / total
		var t := _smooth((masks[i] - 0.45) / 0.55)
		var lift: float = (B["lift_edge"] + (B["lift_in"] - B["lift_edge"]) * t) * 0.85 + layer * _smooth(s / 0.25)
		if i == 0:
			lift = B["lift_in"] * 0.4
		centers.append(pts[i] + nrm[i] * lift)
	var count := maxi(4, int(total / 0.012) + 1)
	var ring_c := _resample(centers, count)
	var ring_n := _resample(nrm, count)
	var widths := []
	for i in count:
		var s := float(i) / (count - 1)
		ring_n[i] = (ring_n[i] as Vector3).normalized()
		widths.append(width * pow(1.0 - pow(s, 2.5), 0.7) * lerpf(0.4, 1.0, _smooth(s / 0.2)))
	_tube(ring_c, ring_n, widths, flat, 0.3, rng.randf_range(B["tint"], 1.0), 4, B["shade_root"])
	return true


## Punto de la cara en (x, y), mirando desde dentro de la cabeza hacia delante, y su normal.
func _face_point(x: float, y: float) -> Array:
	var o := Vector3(x, y, 0.02)
	var hit := _raycast(o, Vector3(0, 0, 1), 0.0, 0.35, false)
	if hit[0] < 0.0:
		return _surface(Vector3(x, y, 0.3))
	return [o + Vector3(0, 0, hit[0]), hit[1]]


## Bigote: mechones finos que van de una comisura a la otra por encima del labio, de una
## pieza (sin raya en medio), más gruesos en el centro y en punta a los lados. Con "droop"
## (el de mago), al pasar la comisura siguen bajando por los lados de la boca hasta la
## barba. Van por encima de la barba, si la hay.
func _mustache() -> void:
	var droop: bool = B["droop"]
	var over: float = B["lift_in"] * 0.8 if B["shell"] else 0.0
	var strands := 9 if droop else 7
	for k in strands:
		var t := float(k) / (strands - 1)
		var cs := []
		var ns := []
		var ws := []
		var half := 18 if droop else 12
		var tips := [rng.randf_range(-0.002, 0.002), rng.randf_range(-0.002, 0.002)]
		for i in half * 2 - 1:
			# u de -1 (punta izquierda) a 1 (punta derecha); s = lo lejos que está del centro.
			var u := float(i) / (half - 1) - 1.0
			var s := absf(u)
			var side := signf(u)
			var tip: float = tips[0 if u < 0.0 else 1]
			var x: float
			var y: float
			if droop:
				x = side * lerpf(0.0, 0.058 + 0.006 * t, _smooth(s / 0.55))
				y = lerpf(lerpf(0.541, 0.514, t), 0.507, _smooth(s / 0.45)) - 0.075 * _smooth((s - 0.35) / 0.65) + tip * s
			else:
				x = side * lerpf(0.0, 0.056 - 0.006 * t, s)
				y = lerpf(lerpf(0.541, 0.517, t), 0.502 + tip, pow(s, 1.7))
			var fp := _face_point(x, y)
			var lift: float = 0.0028 + over + lerpf(0.003, 0.007, sin(PI * t)) * (1.0 - 0.6 * s)
			cs.append((fp[0] as Vector3) + (fp[1] as Vector3) * lift)
			ns.append(fp[1])
			ws.append(lerpf(0.013 if droop else 0.012, 0.0025, pow(s, 1.4)))
		var tint := rng.randf_range(0.88, 1.0)
		var first := _v.size()
		_tube(cs, ns, ws, 0.6, 0.6, tint, 5, 0.72)
		# El tubo va de punta a punta: la «raíz» (más oscura, UV.y = 0) es el centro.
		for i in range(first, _v.size()):
			var a := absf(_uv[i].y * 2.0 - 1.0)
			_uv[i].y = a
			var shade := (0.72 + 0.28 * pow(a, 0.7)) * tint
			_c[i] = Color(shade, shade, shade, 1.0)


## Lo más adelante que llega el cuerpo a la altura y (pecho y barriga), en z.
func _body_front(y: float) -> float:
	var k := DRAPE_A / 2 * DRAPE_ROWS
	var fr := clampf((y - DRAPE_Y0) / DRAPE_DY, 0.0, DRAPE_ROWS - 1.001)
	var r0 := floori(fr)
	return HEAD_CENTER.z + lerpf(_drape_raw[k + r0], _drape_raw[k + r0 + 1], fr - r0)


## Barba larga: dos capas de mechones que salen de la parte de abajo de la barba (mandíbula
## y barbilla) y bajan juntándose en punta, ondulando todos a la vez, por delante de un alma
## más oscura. Nunca se acerca al pecho a menos de 3,5 cm.
func _long_beard(pts: Array, nrm: Array, mask: Array) -> void:
	var length: float = B["long"]
	var width: float = B["long_width"]
	var wave: float = B["wave"]
	var chin: Vector3 = _surface(BEARD_CENTER + Vector3(0.0, -0.62, 0.78))[0]
	var tip := Vector3(0.0, chin.y - length, chin.z + 0.03 + B["tip_curl"])
	var phase := rng.randf() * TAU
	# Onda común: hacia un lado y otro, más cuanto más abajo.
	var sway := func(y: float) -> float:
		var d := (chin.y - y) / length
		return wave * sin(phase + d * TAU * 1.2) * _smooth(d / 0.3)
	var clear := func(p: Vector3) -> Vector3:
		p.x += sway.call(p.y)
		if p.y < 0.385:
			p.z = maxf(p.z, _body_front(p.y) + 0.035)
		return p
	var steps := 20
	var core_c := []
	var core_n := []
	var core_w := []
	for i in steps + 1:
		var s := float(i) / steps
		var c: Vector3 = _bezier(chin + Vector3(0, 0.015, -0.03), chin + Vector3(0, -0.06, 0.0),
			tip + Vector3(0, length * 0.4, -0.01), tip, s)
		core_c.append(clear.call(c))
		core_n.append(Vector3(0, 0, 1))
		core_w.append(width * 0.85 * pow(1.0 - s, 0.85) + 0.004)
	_tube(core_c, core_n, core_w, 0.35, 1.0, 0.8, 8, 0.45)
	# Raíces por la parte de abajo de la barba, separadas entre sí.
	var roots := []
	for r in pts.size():
		for c in pts[r].size():
			var p: Vector3 = pts[r][c]
			if mask[r][c] > 0.6 and p.y < 0.47 and p.z > -0.01 and absf(p.x) < 0.14:
				roots.append([p, nrm[r][c]])
	for i in range(roots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = roots[i]
		roots[i] = roots[j]
		roots[j] = tmp
	var chosen := []
	for rn in roots:
		if chosen.size() >= B["long_locks"]:
			break
		var far := true
		for q in chosen:
			if (q[0] as Vector3).distance_to(rn[0]) < 0.012:
				far = false
				break
		if far:
			chosen.append(rn)
	for rn in chosen:
		var p: Vector3 = rn[0]
		var n: Vector3 = rn[1]
		var side := clampf(p.x / 0.14, -1.0, 1.0)
		# Los de delante, encima: un poco más separados del alma.
		var front := clampf((p.z - 0.05) / 0.15, 0.0, 1.0)
		var start: Vector3 = p + n * B["lift_in"] * 0.6
		# Los de los lados acaban más arriba: la barba sale en pico.
		var reach := 1.0 - absf(side) * 0.45 - rng.randf_range(0.0, 0.22)
		var end := Vector3(tip.x + side * 0.02, chin.y - length * reach, tip.z - absf(side) * 0.012)
		end.z += lerpf(-0.012, 0.012, front)
		var c1: Vector3 = start + n * 0.025 + Vector3(0, -0.035, 0.012)
		var c2 := end + Vector3(side * width * 0.35 * (1.0 - reach * 0.5), length * reach * 0.45, 0.012 * front)
		var cs := []
		var ns := []
		var ws := []
		var count := maxi(10, int(length * reach / 0.024))
		var w0 := rng.randf_range(0.026, 0.036) * (1.0 + 0.3 * front)
		var twist := rng.randf_range(-0.008, 0.008)
		var fwd := Vector3(side * 0.6, 0.0, 1.0).normalized()
		for i in count:
			var s := float(i) / (count - 1)
			var q: Vector3 = _bezier(start, c1, c2, end, s)
			q.x += twist * sin(s * PI * 3.0)
			q.z += 0.006 * front * _smooth(s / 0.3)
			cs.append(clear.call(q) if s > 0.05 else q)
			ns.append(n.lerp(fwd, _smooth(s / 0.4)).normalized())
			ws.append(w0 * pow(1.0 - pow(s, 2.2), 0.7) * lerpf(0.5, 1.0, _smooth(s / 0.15)))
		_tube(cs, ns, ws, 0.35, 0.5, rng.randf_range(0.86, 1.0), 5, 0.6)
